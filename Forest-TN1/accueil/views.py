from django.shortcuts import render ,redirect

def accueil(request):
    if "user_id" in request.session :
        return render(request, "accueil/accueil.html")
    else :
        return redirect('login')

def propos(request):
    if "user_id" in request.session :
        return render(request,"accueil/propos.html")
    else :
        return redirect('login')