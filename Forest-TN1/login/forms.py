from django import forms

class LoginForm(forms.Form) :
    email=forms.EmailField(label='Email')
    cin=forms.CharField(label='Numéro du carte d\'indentité')
    password=forms.CharField(label='Mot de passe ', widget=forms.PasswordInput())