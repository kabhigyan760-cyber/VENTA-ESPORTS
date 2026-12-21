# VENTA ESPORTS

Flutter esports tournament app starter.

## Implemented in repository
- Premium dark esports home screen and bottom navigation
- Tournament cards (demo content)
- Wallet and player profile placeholder screens
- Email/password sign-in and account-creation screen (`lib/auth_screen.dart`)
- Firebase packages: Core, Auth and Firestore

## Required setup before running
1. Install Flutter SDK.
2. In the repository folder, run `flutter create .` to generate Android platform files.
3. Install FlutterFire CLI and run `flutterfire configure` for your Firebase project.
4. This generates `lib/firebase_options.dart`; initialize Firebase in `main.dart` using `DefaultFirebaseOptions.currentPlatform`.
5. Import and navigate to `AuthScreen` from the Profile screen.
6. Run `flutter pub get` and `flutter run`.

Firebase configuration is not yet added, and the auth screen is not yet wired into profile navigation. Do not commit service-account keys or payment gateway secrets.

## Security notes
- Wallet balance and tournament entry fees must be controlled by trusted backend code, not by the app client.
- Payment gateway confirmation must be verified server-side before wallet credit.
- Admin role must be checked server-side; hiding admin controls in UI is not security.
- Do not launch paid-entry/prize tournaments until guardian, payment-provider, and applicable legal requirements are confirmed.
