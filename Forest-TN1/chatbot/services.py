# chatbot/services.py
import json
import openai
from django.conf import settings

from .tools import tools, execute_tool

# --- Configuration du provider ---
# settings.LLM_PROVIDER doit valoir "ollama" ou "anthropic"
# settings.OLLAMA_MODEL doit valoir le nom du modèle Ollama installé (ex: "mistral:latest")

MAX_TOOL_ROUNDS = 4  # sécurité anti-boucle infinie si le modèle s'entête à appeler des outils


def _get_client_and_model():
    provider = getattr(settings, "LLM_PROVIDER", "ollama")
    if provider == "anthropic":
        # non utilisé ici, la partie Anthropic est gérée séparément plus bas
        return None, None
    client = openai.OpenAI(base_url="http://localhost:11434/v1", api_key="ollama")
    model_name = getattr(settings, "OLLAMA_MODEL", "qwen2.5:0.5b")
    return client, model_name


# ---------------------------------------------------------------------
# Version SIMPLE (sans outils) — gardée telle quelle, utilisée si besoin
# ---------------------------------------------------------------------

def stream_chat_response(messages: list[dict], system: str = ""):
    provider = getattr(settings, "LLM_PROVIDER", "ollama")
    if provider == "anthropic":
        yield from _stream_anthropic(messages, system)
    else:
        yield from _stream_ollama(messages, system)


def _stream_ollama(messages: list[dict], system: str = ""):
    client, model_name = _get_client_and_model()
    full_messages = [{"role": "system", "content": system}] + messages if system else messages
    try:
        stream = client.chat.completions.create(model=model_name, messages=full_messages, stream=True)
        for chunk in stream:
            delta = chunk.choices[0].delta.content
            if delta:
                yield delta
    except openai.APIConnectionError:
        yield "⚠️ Impossible de contacter Ollama. Vérifie qu'il est bien lancé (`ollama serve`)."
    except openai.NotFoundError:
        yield f"⚠️ Le modèle « {model_name} » n'est pas installé. Lance : ollama pull {model_name}"
    except Exception as e:
        yield f"⚠️ Erreur inattendue avec Ollama : {str(e)}"


def _stream_anthropic(messages: list[dict], system: str = ""):
    import anthropic
    api_key = getattr(settings, "ANTHROPIC_API_KEY", None)
    if not api_key:
        yield "⚠️ ANTHROPIC_API_KEY n'est pas configurée."
        return
    client = anthropic.Anthropic(api_key=api_key)
    try:
        with client.messages.stream(
            model="claude-sonnet-4-6", max_tokens=1024, system=system, messages=messages,
        ) as stream:
            for text in stream.text_stream:
                yield text
    except Exception as e:
        yield f"⚠️ Erreur Anthropic : {str(e)}"


def get_chat_response(messages: list[dict], system: str = "") -> str:
    return "".join(stream_chat_response(messages, system))


# ---------------------------------------------------------------------
# Version AGENT (avec tool use) — utilisée par le chat principal
# ---------------------------------------------------------------------

def stream_agent_response(messages: list[dict], system: str = "", context: dict | None = None):
    """
    Générateur : exécute la boucle agentique (le modèle peut appeler des
    outils plusieurs fois), puis stream le texte de la réponse finale.

    `context` : infos fiables côté serveur (ex: email de l'utilisateur
    connecté), jamais fournies par le modèle. Transmis à execute_tool.
    """
    provider = getattr(settings, "LLM_PROVIDER", "ollama")

    if provider == "anthropic":
        yield from _agent_anthropic(messages, system, context)
    else:
        yield from _agent_ollama(messages, system, context)


import re


def _build_tool_descriptions() -> str:
    """Construit une description texte lisible des outils, pour le prompt de décision."""
    lines = []
    for t in tools:
        fn = t["function"]
        params = fn["parameters"].get("properties", {})
        params_desc = ", ".join(
            f'{name} ({info.get("type", "string")}): {info.get("description", "")}'
            for name, info in params.items()
        ) or "aucun paramètre"
        lines.append(f'- {fn["name"]} : {fn["description"]} Paramètres : {params_desc}')
    return "\n".join(lines)


TOOL_DESCRIPTIONS = _build_tool_descriptions()


def _extract_json(text: str) -> dict | None:
    """Extrait le premier bloc JSON valide trouvé dans le texte (le modèle ajoute parfois du texte autour)."""
    match = re.search(r"\{.*\}", text, re.DOTALL)
    if not match:
        return None
    try:
        return json.loads(match.group(0))
    except json.JSONDecodeError:
        return None


def _agent_ollama(messages: list[dict], system: str = "", context: dict | None = None):
    """
    Approche en deux étapes, plus robuste avec des modèles qui gèrent mal
    le format tool_calls natif (comme Mistral via Ollama) :
    1) on demande une décision JSON simple (appeler un outil ou non)
    2) on répond en langage naturel, en streaming, avec le résultat si besoin
    """
    client, model_name = _get_client_and_model()

    last_user_message = messages[-1]["content"] if messages else ""

    decision_prompt = (
        "Tu es un routeur d'outils. Voici les outils disponibles :\n\n"
        f"{TOOL_DESCRIPTIONS}\n\n"
        "En te basant sur la dernière question de l'utilisateur, décide si un outil doit être appelé.\n"
        "Réponds UNIQUEMENT avec un objet JSON, sans aucun texte autour, sans explication, "
        "sous l'une de ces deux formes exactes :\n"
        '{"tool": "nom_de_loutil", "arguments": {"cle": "valeur"}}\n'
        'ou, si aucun outil n\'est nécessaire :\n'
        '{"tool": null}\n\n'
        f"Question de l'utilisateur : {last_user_message}"
    )

    tool_result_text = None

    try:
        decision_response = client.chat.completions.create(
            model=model_name,
            messages=[{"role": "user", "content": decision_prompt}],
            stream=False,
        )
        raw_decision = decision_response.choices[0].message.content or ""
        decision = _extract_json(raw_decision)

        # --- LOGS DE DIAGNOSTIC (temporaires, à retirer une fois le comportement stable) ---
        print(f"[AGENT DEBUG] Question : {last_user_message!r}")
        print(f"[AGENT DEBUG] Réponse brute du modèle (décision) : {raw_decision!r}")
        print(f"[AGENT DEBUG] JSON extrait : {decision!r}")

        if decision and decision.get("tool"):
            tool_name = decision["tool"]
            arguments = decision.get("arguments") or {}
            tool_result_text = execute_tool(tool_name, arguments, context)
            print(f"[AGENT DEBUG] Outil appelé : {tool_name} avec {arguments!r}")
            print(f"[AGENT DEBUG] Résultat de l'outil : {tool_result_text!r}")
        else:
            print("[AGENT DEBUG] Aucun outil sélectionné par le modèle.")

    except openai.APIConnectionError:
        yield "⚠️ Impossible de contacter Ollama. Vérifie qu'il est bien lancé (`ollama serve`)."
        return
    except Exception as e:
        print(f"[AGENT DEBUG] Exception à l'étape de décision : {e}")
        tool_result_text = None

    # --- Étape de réponse finale, en streaming ---
    if tool_result_text:
        final_system = (
            (system or "") +
            "\n\nVoici une donnée réelle récupérée pour répondre à la question de l'utilisateur : "
            f"{tool_result_text}\n\n"
            "CONSIGNES STRICTES :\n"
            "- Utilise UNIQUEMENT cette donnée pour répondre, reformulée de façon claire et naturelle.\n"
            "- N'invente JAMAIS d'information supplémentaire : pas de site web, pas de lien, pas de date, "
            "pas de contact, pas de nombre qui n'est pas explicitement dans la donnée ci-dessus.\n"
            "- N'invente JAMAIS de noms de personnes. Les seuls noms que tu as le droit de citer sont "
            "ceux qui apparaissent MOT POUR MOT dans la donnée ci-dessus. Si aucun nom n'y figure, "
            "ne cite aucun nom.\n"
            "- Si la donnée indique qu'il n'y a rien (aucun résultat, zéro), dis-le simplement en une phrase, "
            "sans ajouter d'excuse ou d'explication inventée sur pourquoi l'info manquerait.\n"
            "- Ne mentionne jamais que tu as utilisé un outil ou une fonction."
        )
    else:
        final_system = (
            (system or "") +
            "\n\nAucune donnée n'a été récupérée pour cette question. "
            "Tu n'as accès à AUCUNE liste de noms, d'utilisateurs, ou d'informations personnelles "
            "en ce moment. Il t'est FORMELLEMENT INTERDIT d'inventer des noms de personnes, des "
            "chiffres, des sites web, ou tout autre fait non vérifié. Si tu ne peux pas répondre "
            "avec une donnée réelle, dis simplement et honnêtement que tu ne disposes pas de cette "
            "information pour le moment."
        )

    full_messages = (
        [{"role": "system", "content": final_system}] + messages if final_system else messages
    )

    try:
        stream = client.chat.completions.create(model=model_name, messages=full_messages, stream=True)
        for chunk in stream:
            delta = chunk.choices[0].delta.content
            if delta:
                yield delta
    except Exception as e:
        yield f"⚠️ Erreur inattendue avec Ollama : {str(e)}"


def _agent_anthropic(messages: list[dict], system: str = "", context: dict | None = None):
    """Version agent avec l'API Claude (tool use natif, en streaming complet)."""
    import anthropic

    api_key = getattr(settings, "ANTHROPIC_API_KEY", None)
    if not api_key:
        yield "⚠️ ANTHROPIC_API_KEY n'est pas configurée."
        return

    client = anthropic.Anthropic(api_key=api_key)

    # Conversion du format d'outils OpenAI -> format Anthropic
    anthropic_tools = [
        {
            "name": t["function"]["name"],
            "description": t["function"]["description"],
            "input_schema": t["function"]["parameters"],
        }
        for t in tools
    ]

    working_messages = list(messages)

    try:
        for _ in range(MAX_TOOL_ROUNDS):
            response = client.messages.create(
                model="claude-sonnet-4-6",
                max_tokens=1024,
                system=system,
                messages=working_messages,
                tools=anthropic_tools,
            )

            if response.stop_reason != "tool_use":
                for block in response.content:
                    if block.type == "text":
                        yield block.text
                return

            working_messages.append({"role": "assistant", "content": response.content})

            tool_results = []
            for block in response.content:
                if block.type == "tool_use":
                    result = execute_tool(block.name, block.input, context)
                    tool_results.append({
                        "type": "tool_result",
                        "tool_use_id": block.id,
                        "content": result,
                    })
            working_messages.append({"role": "user", "content": tool_results})

        yield "⚠️ L'assistant a effectué trop d'appels d'outils sans conclure."

    except Exception as e:
        yield f"⚠️ Erreur inattendue de l'agent Anthropic : {str(e)}"