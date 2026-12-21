# VENTA ESPORTS

Flutter + Firebase starter for a competitive esports tournament app.

## Current milestone
- Premium dark esports home screen
- Tournament cards and categories
- Bottom navigation: Home, Tournaments, Wallet, Profile
- Demo UI only: wallet balance and tournament entries are sample data

## Next steps
1. Install Flutter SDK and create the Android platform project (`flutter create .`).
2. Configure Firebase for the generated Android package using FlutterFire CLI.
3. Add Firebase Auth and Firestore repositories with secure rules.
4. Add server-side tournament registration and wallet ledger.
5. Integrate PhonePe only after merchant approval, using a trusted backend and verified payment callbacks.

## Run
```bash
flutter pub get
flutter create .
flutter run
```

Do not use client-side wallet updates as real-money payment confirmation. Never commit Firebase service-account keys, gateway secrets, or private credentials.
