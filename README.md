# VENTA ESPORTS

Flutter esports tournament app.

## Implemented in code
- Firebase email/password sign-in and account creation
- Auth state gate and sign-out
- Player profile with Game UID saved under the signed-in user's Firestore profile
- Free tournament registration stored in Cloud Firestore
- Duplicate registration prevention per player/tournament
- Live wallet balance display from Firestore (paise integer)
- Wallet transaction history stream
- Client-side wallet writes and paid tournament entry are deliberately blocked

## Firebase setup
1. In Firebase Console, enable Authentication > Email/Password.
2. Create the Firestore database.
3. Publish the latest repository `firestore.rules` in Firestore > Rules (including the player profile rule). Until these rules are published, Firestore actions may be denied.
4. Add the Android app using the exact application ID configured in `android/app/build.gradle`; the Firebase Android app package name and `google-services.json` must match exactly.
5. From a complete Flutter project checkout, run `flutter pub get`, then `flutter run`.

## Wallet and payment boundary
The app reads wallet summary from `users/{uid}/wallet/summary` with an integer `balancePaise`, and reads entries from `users/{uid}/transactions/{transactionId}`. The client cannot create or modify wallet balances or transactions. A trusted server must do that after payment verification. No top-up, cash-out, paid-entry, or real-money feature is enabled.

## Registration data
Free registration documents are written to `registrations/{uid}_{tournamentId}`. Only the signed-in owner can read their registration. The current sample open tournament is `weekly_showdown`; the second card is marked coming soon.

## Not launch-ready yet
- No payment gateway or trusted wallet-credit backend
- No admin dashboard / admin role management
- Tournament management, match room IDs/password release, results, leaderboard and notifications are not yet implemented
- Android scaffold and Firebase package configuration still need a real Flutter build/run test

Do not commit service-account credentials or payment gateway secrets. Do not launch paid-entry/prize tournaments until guardian, payment-provider, and applicable legal requirements are confirmed.
