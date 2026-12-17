# Smart Expense Tracker

A production-ready personal finance application built with **Flutter**, **Riverpod**, **Firebase Auth**, **Cloud Firestore**, **Drift (SQLite)**, and **fl_chart** — supporting **Android**, **Web**, and **Desktop**.

## Key Features

- **Unified Authentication (Email or Phone Number + Password):** Sign up or sign in with either an email address or a phone number and password. Your entire transaction history, monthly budgets, and preferences automatically sync to Cloud Firestore and restore across any device.
- **Guest / Demo Mode:** Try the full app immediately with local persistence (Drift SQLite on native, SharedPreferences on Web) without creating an account.
- **Real-Time Budget Limit Alerts:** Set monthly category spending limits and receive instant native notifications + in-app alerts whenever an expense crosses your budget limit.
- **Dashboard & Monthly Analytics:** Track net balance, savings rate, weekly spending bar charts, category donut breakdown (Monthly & All-Time), search, and category filters.
- **Responsive Light & Dark Fintech Theme:** Built with `Plus Jakarta Sans` typography, semantic theme tokens (`AppThemeColors`), and adaptive layouts for mobile and web.

## Architecture

- **State Management:** `flutter_riverpod` (`NotifierProvider`)
- **Cloud Backend:** Firebase Auth + Cloud Firestore (`users/{uid}/transactions`, `users/{uid}/budgets`, `users/{uid}`) with offline persistence enabled and strict user-scoped `firestore.rules`
- **Local Offline Storage:** Drift (SQLite) on Android/Desktop, SharedPreferences JSON store on Web Guest Mode
- **Notifications:** `flutter_local_notifications` (Android & Windows daily reminders + instant budget limit alerts, with Web-safe in-app alerts)

---

## Going Live (Firebase + Web Hosting + Android APK)

### 1. Create & Link Your Firebase Project
1. Go to the [Firebase Console](https://console.firebase.google.com/) and create a new project (e.g., `smart-expense-tracker`).
2. In **Build → Authentication → Sign-in method**, enable **Email/Password** (this powers both Email + Password and Phone Number + Password login on the free Spark plan).
3. In **Build → Firestore Database**, click **Create database** in Production mode.
4. Install the Firebase & FlutterFire CLIs and configure your app:
   ```bash
   npm install -g firebase-tools
   dart pub global activate flutterfire_cli
   firebase login
   flutterfire configure
   ```
   Select **Android** and **Web** when prompted. This automatically replaces `lib/firebase_options.dart` and adds `android/app/google-services.json`, activating live cloud login & sync with zero extra code changes.

### 2. Deploy Firestore Security Rules
```bash
firebase deploy --only firestore:rules
```

### 3. Deploy Live Web App (Portfolio Link)
```bash
flutter build web --release
firebase deploy --only hosting
```
Firebase Hosting will output your live public HTTPS URL (e.g. `https://<your-project-id>.web.app`) that anyone can open from your portfolio.

### 4. Build Android Release (APK / Google Play AAB)
1. Update `applicationId` in `android/app/build.gradle.kts` from `com.example.expense_tracker` to your own unique package ID (e.g., `com.shafin.smart_expense_tracker`) before publishing to Google Play.
2. Configure a release keystore in `android/app/build.gradle.kts` (see [Flutter Android deployment docs](https://docs.flutter.dev/deployment/android)).
3. Build the release APK or Play Store App Bundle:
   ```bash
   # Shareable Android APK
   flutter build apk --release

   # Google Play Store bundle
   flutter build appbundle --release
   ```

## Local Development & Testing

```bash
flutter pub get
flutter analyze
flutter test
flutter run -d chrome   # Run on Web
flutter run             # Run on connected Android device/emulator
```
