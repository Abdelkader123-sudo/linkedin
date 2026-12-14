import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'auth_service.dart';
import 'locale_controller.dart';

// ---------------------------------------------------------------------------
// Palette harmonisée : papier chaud, vert forêt, vert action, laiton (accent)
// ---------------------------------------------------------------------------
const Color _surface = Color(0xFFFFFEFB);
const Color _surfaceDouce = Color(0xFFFAF7F0);
const Color _encre = Color(0xFF121E18);
const Color _secondaire = Color(0xFF49564D);
const Color _vert = Color(0xFF1B6849);
const Color _vertVif = Color(0xFF247D59);
const Color _vertSombre = Color(0xFF0B231A);
const Color _vertMoyen = Color(0xFF153E30);
const Color _laiton = Color(0xFFD2AE63);
const Color _bordure = Color(0xFFD9D6C9);
const Color _rouge = Color(0xFFA82A2A);

const double _rayon = 12;

class NouveauClientPage extends StatefulWidget {
  const NouveauClientPage({super.key, required this.versApplication});

  final Widget Function() versApplication;

  @override
  State<NouveauClientPage> createState() => _NouveauClientPageState();
}

class _NouveauClientPageState extends State<NouveauClientPage> {
  final _formKey = GlobalKey<FormState>();
  final _code = TextEditingController();
  final _nom = TextEditingController();
  final _motDePasse = TextEditingController();
  final _confirmation = TextEditingController();

  bool _envoi = false;
  bool _masquerMdp = true;
  bool _masquerConfirmation = true;
  String? _erreur;

  bool get _ar => Localizations.localeOf(context).languageCode == 'ar';
  String _t(String fr, String ar) => _ar ? ar : fr;
  double _esp(double valeur) => _ar ? 0 : valeur;

  @override
  void dispose() {
    _code.dispose();
    _nom.dispose();
    _motDePasse.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _creer() async {
    if (_envoi) return;
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();

    setState(() {
      _envoi = true;
      _erreur = null;
    });

    try {
      final auth = AuthService.instance;
      await auth.creerNouveauClient(
        codeActivation: _code.text.trim(),
        nom: _nom.text.trim(),
        motDePasse: _motDePasse.text,
      );

      if (!mounted) return;
      HapticFeedback.lightImpact();

      final numeroClient = auth.utilisateur?.numeroClient ?? '';
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          backgroundColor: _surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: _bordure),
          ),
          title: Text(
            _t('Compte éleveur créé', 'تم إنشاء حساب المربّي'),
            style: const TextStyle(
              color: _encre,
              fontWeight: FontWeight.w700,
              fontSize: 20,
            ),
          ),
          content: Text(
            _t(
              'Votre numéro client est $numeroClient. Conservez-le pour identifier votre espace sur le terrain.',
              'رقم العميل الخاص بك هو $numeroClient. احتفظ به لتعريف مساحتك.',
            ),
            style: const TextStyle(
              color: _secondaire,
              fontSize: 14.5,
              height: 1.45,
            ),
          ),
          actions: [
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: _vert,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(_rayon),
                ),
              ),
              onPressed: () => Navigator.of(context).pop(),
              child: Text(_t('Continuer', 'متابعة')),
            ),
          ],
        ),
      );

      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => widget.versApplication()),
        (_) => false,
      );
    } on ErreurApi catch (e) {
      if (!mounted) return;
      setState(() => _erreur = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _erreur = _t(
          'Une erreur inattendue s’est produite. Vérifiez votre connexion et réessayez.',
          'حدث خطأ غير متوقع. تحقق من الاتصال وأعد المحاولة.',
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _envoi = false);
      }
    }
  }

  Future<void> _scannerQr() async {
    HapticFeedback.selectionClick();
    final code = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const ScannerQrPage()),
    );
    if (!mounted || code == null) return;
    setState(() {
      _code.text = code;
      _erreur = null;
    });
  }

  Widget _champ({
    required String etiquette,
    required String indication,
    required TextEditingController controller,
    required String? Function(String?) validator,
    required IconData icon,
    bool secret = false,
    bool dernierChamp = false,
    Widget? suffix,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(bottom: 7),
            child: Text(
              etiquette,
              style: const TextStyle(
                color: _encre,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextFormField(
            controller: controller,
            obscureText: secret,
            enabled: !_envoi,
            textInputAction:
                dernierChamp ? TextInputAction.done : TextInputAction.next,
            onFieldSubmitted: dernierChamp ? (_) => _creer() : null,
            style: const TextStyle(
              color: _encre,
              fontSize: 15.5,
              fontWeight: FontWeight.w500,
            ),
            decoration: InputDecoration(
              hintText: indication,
              hintStyle: const TextStyle(color: _secondaire, fontSize: 14),
              prefixIcon: Icon(icon, color: _vert, size: 21),
              suffixIcon: suffix,
              filled: true,
              fillColor: _surfaceDouce,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 16,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(_rayon),
                borderSide: const BorderSide(color: _bordure),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(_rayon),
                borderSide: const BorderSide(color: _bordure),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(_rayon),
                borderSide: const BorderSide(color: _vert, width: 1.8),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(_rayon),
                borderSide: const BorderSide(color: _rouge),
              ),
              focusedErrorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(_rayon),
                borderSide: const BorderSide(color: _rouge, width: 1.8),
              ),
              errorStyle: const TextStyle(color: _rouge, fontSize: 12.5),
            ),
            validator: validator,
          ),
        ],
      ),
    );
  }

  Widget _boutonOeil(bool masque, VoidCallback onTap) => IconButton(
        tooltip: _t(
          masque ? 'Afficher le mot de passe' : 'Masquer le mot de passe',
          masque ? 'إظهار كلمة المرور' : 'إخفاء كلمة المرور',
        ),
        onPressed: _envoi ? null : onTap,
        icon: Icon(
          masque ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          color: _secondaire,
          size: 21,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final actifLangue = Localizations.localeOf(context).languageCode;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: _vertMoyen,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          onPressed: _envoi ? null : () => Navigator.of(context).maybePop(),
          icon: Icon(
            Directionality.of(context) == TextDirection.rtl
                ? Icons.arrow_forward_rounded
                : Icons.arrow_back_rounded,
          ),
        ),
        title: Text(
          _t('Nouvel éleveur', 'مربٍّ جديد'),
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          TextButton(
            onPressed: _envoi
                ? null
                : () => appLocaleController.changer(
                      actifLangue == 'fr' ? 'ar' : 'fr',
                    ),
            child: Text(
              actifLangue == 'fr' ? 'العربية' : 'Français',
              style: const TextStyle(
                color: _laiton,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // En-tête éditorial éleveur
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [_vertMoyen, _vertSombre],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: _laiton.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.09),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.16),
                              ),
                            ),
                            child: const Icon(
                              Icons.qr_code_2_rounded,
                              color: _laiton,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _t('ACTIVATION EXPLOITATION', 'تفعيل المزرعة'),
                                  style: TextStyle(
                                    color: _laiton,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: _esp(1.2),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _t(
                                    'Créer un espace éleveur',
                                    'إنشاء مساحة للمربّي',
                                  ),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  _t(
                                    'Scannez le QR d’activation à usage unique fourni par l’administrateur ou saisissez le code manuellement.',
                                    'امسح رمز QR التفعيل لمرة واحدة المقدّم من المسؤول أو أدخله يدوياً.',
                                  ),
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.78),
                                    fontSize: 13,
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    // Carte formulaire
                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: _surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: _bordure),
                        boxShadow: [
                          BoxShadow(
                            color: _vertSombre.withValues(alpha: 0.07),
                            blurRadius: 24,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _champ(
                            etiquette: _t('Code d’activation', 'رمز التفعيل'),
                            indication: _t(
                              'Scanner ou saisir le code',
                              'امسح أو أدخل الرمز',
                            ),
                            controller: _code,
                            icon: Icons.key_rounded,
                            validator: (v) => (v?.trim().isEmpty ?? true)
                                ? _t(
                                    'Le code d’activation est obligatoire.',
                                    'رمز التفعيل مطلوب.',
                                  )
                                : null,
                            suffix: IconButton(
                              tooltip: _t(
                                'Scanner le QR d’activation',
                                'مسح رمز QR للتفعيل',
                              ),
                              onPressed: _envoi ? null : _scannerQr,
                              icon: const Icon(
                                Icons.qr_code_scanner_rounded,
                                size: 24,
                                color: _vert,
                              ),
                            ),
                          ),
                          _champ(
                            etiquette: _t(
                              'Nom de l’éleveur ou de l’exploitation',
                              'اسم المربّي أو الضيعة',
                            ),
                            indication: _t(
                              'Ex. Ferme Ben Ali',
                              'مثال: مزرعة بن علي',
                            ),
                            controller: _nom,
                            icon: Icons.agriculture_outlined,
                            validator: (v) => (v?.trim().length ?? 0) < 2
                                ? _t(
                                    'Saisissez au moins 2 caractères.',
                                    'أدخل حرفين على الأقل.',
                                  )
                                : null,
                          ),
                          _champ(
                            etiquette: _t(
                              'Mot de passe (8 caractères minimum)',
                              'كلمة المرور (8 أحرف على الأقل)',
                            ),
                            indication: '••••••••',
                            controller: _motDePasse,
                            icon: Icons.lock_outline_rounded,
                            secret: _masquerMdp,
                            suffix: _boutonOeil(
                              _masquerMdp,
                              () => setState(() => _masquerMdp = !_masquerMdp),
                            ),
                            validator: (v) => (v?.length ?? 0) < 8
                                ? _t(
                                    'Le mot de passe doit contenir au moins 8 caractères.',
                                    'يجب أن تتكون كلمة المرور من 8 أحرف على الأقل.',
                                  )
                                : null,
                          ),
                          _champ(
                            etiquette: _t(
                              'Confirmer le mot de passe',
                              'تأكيد كلمة المرور',
                            ),
                            indication: '••••••••',
                            controller: _confirmation,
                            icon: Icons.lock_reset_rounded,
                            secret: _masquerConfirmation,
                            dernierChamp: true,
                            suffix: _boutonOeil(
                              _masquerConfirmation,
                              () => setState(
                                () => _masquerConfirmation =
                                    !_masquerConfirmation,
                              ),
                            ),
                            validator: (v) => v != _motDePasse.text
                                ? _t(
                                    'Les mots de passe ne correspondent pas.',
                                    'كلمتا المرور غير متطابقتين.',
                                  )
                                : null,
                          ),
                          if (_erreur != null)
                            Container(
                              width: double.infinity,
                              margin: const EdgeInsets.only(bottom: 16),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFDF1F0),
                                borderRadius: BorderRadius.circular(_rayon),
                                border: Border(
                                  left: const BorderSide(
                                    color: _rouge,
                                    width: 3.5,
                                  ),
                                  top: BorderSide(
                                    color: _rouge.withValues(alpha: 0.25),
                                  ),
                                  right: BorderSide(
                                    color: _rouge.withValues(alpha: 0.25),
                                  ),
                                  bottom: BorderSide(
                                    color: _rouge.withValues(alpha: 0.25),
                                  ),
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Icon(
                                    Icons.error_outline_rounded,
                                    color: _rouge,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      _erreur!,
                                      style: const TextStyle(
                                        color: _rouge,
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w500,
                                        height: 1.4,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          SizedBox(
                            height: 56,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(_rayon),
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [_vertVif, _vert],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: _vert.withValues(alpha: 0.24),
                                    blurRadius: 14,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: FilledButton(
                                style: FilledButton.styleFrom(
                                  backgroundColor: Colors.transparent,
                                  shadowColor: Colors.transparent,
                                  foregroundColor: Colors.white,
                                  disabledBackgroundColor: Colors.transparent,
                                  disabledForegroundColor:
                                      Colors.white.withValues(alpha: 0.8),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(_rayon),
                                  ),
                                  textStyle: TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: _esp(0.2),
                                  ),
                                ),
                                onPressed: _envoi ? null : _creer,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    if (_envoi) ...[
                                      const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                    ],
                                    Text(
                                      _envoi
                                          ? _t(
                                              'Création en cours…',
                                              'جارٍ الإنشاء…',
                                            )
                                          : _t(
                                              'Créer le compte',
                                              'إنشاء الحساب',
                                            ),
                                    ),
                                    if (!_envoi) ...[
                                      const SizedBox(width: 8),
                                      Icon(
                                        Directionality.of(context) ==
                                                TextDirection.rtl
                                            ? Icons.arrow_back_rounded
                                            : Icons.arrow_forward_rounded,
                                        size: 20,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.verified_user_outlined,
                                color: _vert,
                                size: 16,
                              ),
                              const SizedBox(width: 7),
                              Text(
                                _t(
                                  'Activation sécurisée à usage unique',
                                  'تفعيل آمن لمرة واحدة',
                                ),
                                style: const TextStyle(
                                  color: _secondaire,
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ScannerQrPage extends StatefulWidget {
  const ScannerQrPage({super.key});

  @override
  State<ScannerQrPage> createState() => _ScannerQrPageState();
}

class _ScannerQrPageState extends State<ScannerQrPage> {
  bool _codeLu = false;
  bool _torcheActive = false;
  late final MobileScannerController _controller;

  @override
  void initState() {
    super.initState();
    _controller = MobileScannerController(
      formats: const [BarcodeFormat.qrCode],
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _basculerTorche() async {
    await _controller.toggleTorch();
    if (mounted) {
      setState(() => _torcheActive = !_torcheActive);
    }
  }

  void _lireCode(BarcodeCapture capture) {
    if (_codeLu) return;
    final code = capture.barcodes
        .map((barcode) => barcode.rawValue?.trim())
        .whereType<String>()
        .firstWhere((valeur) => valeur.isNotEmpty, orElse: () => '');
    if (code.isEmpty) return;
    _codeLu = true;
    HapticFeedback.mediumImpact();
    Navigator.of(context).pop(code);
  }

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    String t(String fr, String sAr) => ar ? sAr : fr;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: _vertSombre,
        foregroundColor: Colors.white,
        title: Text(
          t('Scanner le QR d’activation', 'مسح رمز QR للتفعيل'),
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        ),
        actions: [
          IconButton(
            tooltip: t('Activer ou couper la lampe', 'تشغيل أو إطفاء المصباح'),
            onPressed: _basculerTorche,
            icon: Icon(
              _torcheActive
                  ? Icons.flashlight_on_rounded
                  : Icons.flashlight_off_rounded,
              color: _torcheActive ? _laiton : Colors.white,
            ),
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _lireCode,
            errorBuilder: (context, error) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  t(
                    'Impossible d’ouvrir la caméra. Vérifiez son autorisation ou saisissez le code manuellement.',
                    'تعذّر فتح الكاميرا. تحقق من الصلاحيات أو أدخل الرمز يدوياً.',
                  ),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 14.5),
                ),
              ),
            ),
          ),
          Center(
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                border: Border.all(color: _laiton, width: 2.5),
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            bottom: 36,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: _vertSombre.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
              ),
              child: Text(
                t(
                  'Placez le QR d’activation dans le cadre.',
                  'ضع رمز QR الخاص بالتفعيل داخل الإطار.',
                ),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}