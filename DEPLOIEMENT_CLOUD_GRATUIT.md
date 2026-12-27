# Guide de mise en ligne gratuite (Firebase Spark + WhatsApp)

## 1. Envoyer l'application Android au gérant (WhatsApp)
```powershell
cd "C:\Users\nouss\.gemini\antigravity\scratch\salon_fidelite"
flutter build apk --release
```
Fichier généré : `build\app\outputs\flutter-apk\app-release.apk`
- Envoie ce fichier sur WhatsApp en tant que **Document** (ou via un lien Google Drive).
- Sur le téléphone du gérant : ouvrir → autoriser *« Installer des applis inconnues »* → installer → entrer le **PIN gérant** défini par le Super Admin (`Jordan`).

## 2. Déployer la page QR client gratuitement (`web_qr/`)
Option A — **Netlify Drop (1 minute, sans commande)** :
1. Va sur https://app.netlify.com/drop
2. Glisse-dépose le dossier `web_qr/`.
3. Utilise le lien obtenu comme **QR code fixe** du salon :
   ```text
   https://ton-site.netlify.app/?salon=Royal+Cut+Studio&sector=Coiffure&color=2B211B&pts=10&seuil=50&visites=3&parrain=10
   ```

Option B — **Firebase Hosting + Firestore (Plan gratuit Spark)** :
1. Crée un projet gratuit sur https://console.firebase.google.com
2. Active **Authentication** (e-mail/mot de passe) et **Cloud Firestore** (en mode production).
3. Copie `web_qr/firebase-config.example.js` vers `web_qr/firebase-config.js` et mets tes clés Web.
4. Déploie les règles, les index et la page web :
   ```powershell
   npx -y firebase-tools@latest login
   npx -y firebase-tools@latest use --add
   npx -y firebase-tools@latest deploy --only hosting,firestore
   ```
5. (Pour la synchro temps réel dans l'app Flutter) :
   ```powershell
   dart pub global activate flutterfire_cli
   flutterfire configure
   flutter pub add firebase_core firebase_auth cloud_firestore
   ```

## 3. Rôles & Sécurité (`firestore.rules`)
- **Super Admin** (`custom claim role == 'super_admin'`) : crée les salons, change nom / logo / couleur / secteur / licence.
- **Gérant Salon** (`managerUid`) : gère uniquement `rules` (fidélité), `services` (prix FCFA), `clients`, `sales` (immutables) et `expenses`. Impossible de modifier le branding ou d'accéder à un autre salon.
- **Client QR web** : lit uniquement `salons/{salonId}/public/branding` sans devoir créer de compte.

> **Sécurité production :** Ne laisse jamais le mot de passe Super Admin en dur dans le code client. Crée le compte Super Admin dans **Firebase Auth** avec un mot de passe fort et le custom claim `role: "super_admin"`.
