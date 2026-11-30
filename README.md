# SmartCook – AI-Powered Recipe Generator

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Firebase](https://img.shields.io/badge/Firebase-Auth%20%7C%20Firestore%20%7C%20App%20Check-FFCA28?logo=firebase&logoColor=black)](https://firebase.google.com)
[![Gemini AI](https://img.shields.io/badge/Gemini%20AI-gemini--3.5--flash--lite-8E75B2?logo=googlegemini&logoColor=white)](https://firebase.google.com/docs/ai-logic)
[![Release](https://img.shields.io/badge/Android%20APK-v0.1.0-3DDC84?logo=android&logoColor=white)](https://github.com/TharunUdara/SmartCook/releases/tag/v0.1.0)

> **Try SmartCook on Android:** Download **`SmartCook-v0.1.0.apk`** directly from the [v0.1.0 GitHub Release](https://github.com/TharunUdara/SmartCook/releases/tag/v0.1.0) to install and test the app on your device.

## 1. Project Overview
**SmartCook** is a dark-themed, AI-powered Flutter mobile application that helps home cooks discover recipes, generate personalized meals from ingredients they already have, and synchronize favorite recipes in the cloud.

Built with **Flutter**, **Material Design 3**, **Riverpod**, **Firebase**, and **Firebase AI Logic (Gemini)**, SmartCook demonstrates clean feature-first architecture, structured AI JSON parsing, cloud security rules, and automated testing.

---

## 2. Problem Statement
Home cooks frequently face two everyday challenges:
1. **Food waste & decision fatigue** — having a handful of ingredients in the fridge without knowing what meal to prepare.
2. **Cluttered recipe apps** — traditional recipe sites bury instructions under ads and lack interactive cooking workflows or cloud-synced personal collections.

---

## 3. Project Objectives
- Generate practical, structured recipes from user-provided ingredients using **Gemini** via **Firebase AI Logic (`firebase_ai`)**.
- Provide an uncluttered, dark-mode **Material 3** cooking interface optimized for mobile use.
- Enforce user-scoped cloud persistence using **Firebase Authentication** and **Cloud Firestore** security rules.
- Maintain clean separation of concerns with **Riverpod** state management and **GoRouter** navigation.
- Validate reliability with unit, model, and widget tests.

---

## 4. Main Features
- **Liquid Glass UI & Navigation**: Dark culinary theme with translucent Liquid Glass surfaces, compact floating pill bottom navigation (`Home`, `Generate`, `Saved`), and a branded splash & header experience.
- **Home Discovery**: SmartCook branding, dynamic personalized welcome header, unified live search across saved and discover recipes, food category filtering (`Breakfast`, `Lunch`, `Dinner`, `Desserts`, `Snacks`), infinite-loop featured carousel, and popular recipes list.
- **AI Ingredient Input**: Add/remove ingredient chips, quick-add suggested ingredients, empty/duplicate input validation, servings stepper, dietary preference selector, excluded ingredients, and loading/retry states.
- **Interactive Recipe Results & Focus Cooking Mode**: Structured recipe view with prep/cook/total time, difficulty badge, pantry match summary, dynamic servings adjuster (scales ingredient quantities), checkable ingredients list, step-by-step instructions with a live progress bar, and a dedicated **Focus Cooking Mode** featuring built-in step timers.
- **Cloud-Synced Saved Recipes**: Real-time Firestore synchronization under `users/{userId}/savedRecipes/{recipeId}`, duplicate prevention, filter/sort & search controls, remove action, and empty/error states.
- **Authentication & Avatars**: Email/password registration & login, guest (anonymous) mode, and customizable pre-made chef profile avatars.

---

## 5. Technology Stack
| Layer | Technology |
| --- | --- |
| **Frontend** | Flutter, Dart, Material Design 3, Google Fonts (`Plus Jakarta Sans`) |
| **State Management** | Riverpod (`flutter_riverpod`) |
| **Navigation** | GoRouter (`go_router`) |
| **AI Integration** | Firebase AI Logic (`firebase_ai`) with `gemini-3.5-flash-lite` & JSON Schema |
| **Backend & Auth** | Firebase Core, Firebase Authentication, Cloud Firestore, Firebase App Check |
| **Testing** | `flutter_test` (unit, JSON parsing, validation, and widget tests) |

---

## 6. Screenshots
<div align="center">
  <table>
    <tr>
      <td align="center">
        <img src="docs/screenshots/home_screen.png" width="210" alt="Home &amp; Discovery" /><br />
        <sub><strong>Home &amp; Discovery</strong></sub>
      </td>
      <td align="center">
        <img src="docs/screenshots/generate_screen.png" width="210" alt="Pantry &amp; AI Preferences" /><br />
        <sub><strong>Pantry &amp; AI Preferences</strong></sub>
      </td>
      <td align="center">
        <img src="docs/screenshots/recipe_results_screen.png" width="210" alt="AI Recipe Result" /><br />
        <sub><strong>AI Recipe Result</strong></sub>
      </td>
      <td align="center">
        <img src="docs/screenshots/cooking_instructions_screen.png" width="210" alt="Step-by-Step Instructions" /><br />
        <sub><strong>Step-by-Step Instructions</strong></sub>
      </td>
    </tr>
    <tr>
      <td align="center">
        <img src="docs/screenshots/cooking_mode_screen.png" width="210" alt="Focus Cooking Mode &amp; Timer" /><br />
        <sub><strong>Focus Cooking Mode &amp; Timer</strong></sub>
      </td>
      <td align="center">
        <img src="docs/screenshots/saved_recipes_screen.png" width="210" alt="Cloud Saved Library" /><br />
        <sub><strong>Cloud Saved Library</strong></sub>
      </td>
      <td align="center">
        <img src="docs/screenshots/auth_screen.png" width="210" alt="Authentication &amp; Guest Mode" /><br />
        <sub><strong>Authentication &amp; Guest Mode</strong></sub>
      </td>
      <td align="center">
        <img src="docs/screenshots/profile_screen.png" width="210" alt="Chef Profile &amp; Avatars" /><br />
        <sub><strong>Chef Profile &amp; Avatars</strong></sub>
      </td>
    </tr>
  </table>
</div>

---

## 7. Application Architecture
SmartCook uses a **feature-first architecture** separating UI, Riverpod state, domain models, and external services:

```text
lib/
├── core/
│   ├── constants/        # Color palette & app constants
│   ├── errors/           # Typed domain & service exceptions
│   ├── theme/            # Material 3 dark theme
│   └── utils/            # Validators & curated sample recipes
├── models/               # Recipe, Ingredient, UserProfile
├── features/
│   ├── authentication/   # Auth screen & Riverpod auth controller
│   ├── home/             # Home screen & search/category providers
│   ├── ingredients/      # Ingredient input screen & validation state
│   ├── recipes/          # Recipe results screen & AI generation state
│   └── saved/            # Saved recipes grid & Firestore sync providers
├── routing/              # GoRouter configuration & bottom nav shell
├── services/             # FirebaseService, AuthService, FirestoreService, GeminiService
└── shared/widgets/       # Reusable cards, badges, images, empty/error views
```

---

## 8. Firebase Setup Instructions
1. Create a project in the [Firebase Console](https://console.firebase.google.com/).
2. Enable **Authentication** (Email/Password and Anonymous sign-in providers).
3. Enable **Cloud Firestore** and deploy `firestore.rules`:
   ```bash
   firebase deploy --only firestore:rules
   ```
4. Install FlutterFire CLI and connect your project (generates `lib/firebase_options.dart` and native config files, which are excluded from Git):
   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```
   `lib/main.dart` initializes Firebase via `FirebaseService.initialize(options: DefaultFirebaseOptions.currentPlatform)` and guards against duplicate initialization.
5. **Firebase App Check (Local Android Debug Setup)**:
   - `FirebaseService` activates `AndroidDebugProvider()` exclusively in `kDebugMode`.
   - Run the app on an Android emulator/device and check `flutter logs` / Android Logcat for:
     ```text
     DebugAppCheckProvider: Enter this debug secret into the allow list in the Firebase Console for your project: <UUID>
     ```
   - Open **Firebase Console → App Check → Apps**, select your Android app, click **Manage debug tokens**, and paste that UUID.
   - Never commit debug tokens to source control. For release builds, configure **Play Integrity** (Android) and **App Attest / DeviceCheck** (Apple).

See [`lib/firebase_options.dart.example`](lib/firebase_options.dart.example) and [`.env.example`](.env.example) for reference.

---

## 9. Gemini Integration Instructions
SmartCook uses **Firebase AI Logic (`firebase_ai`)** instead of embedding raw API keys in client code:
1. In the Firebase Console, navigate to **Build → AI Logic** and enable the Gemini Developer API.
2. Ensure **Firebase App Check** is configured to protect AI endpoints from unauthorized traffic.
3. [`GeminiService`](lib/services/gemini_service.dart) requests structured JSON output using `GenerationConfig(responseMimeType: 'application/json', responseSchema: ...)` with `gemini-3.5-flash-lite` and parses responses into [`Recipe`](lib/models/recipe.dart).

Android release builds enable R8 and resource shrinking. The current release signing config uses the debug key for local testing only; configure a private release keystore before distributing a build, and never commit signing credentials.

---

## 10. Installation Instructions
```bash
git clone https://github.com/TharunUdara/SmartCook.git
cd SmartCook
flutter pub get
```

---

## 11. Running the Application
```bash
flutter run
```
> **Note:** Curated sample recipes on the Home screen are explicitly labeled **Sample** (`isSampleData: true`) so you can explore the UI immediately, while live AI generation and cloud saving require completing the Firebase setup above.

---

## 12. Testing Instructions
Run static analysis and the automated test suite:
```bash
flutter analyze
flutter test
```
Tests cover:
- `Recipe` JSON parsing, malformed response error handling, and ingredient servings scaling (`test/models/recipe_model_test.dart`)
- Ingredient, email, password, and display name validation (`test/utils/validators_test.dart`)
- Bottom navigation, Home filtering, Ingredient Input validation & AI error retry UI, Recipe Results step progression, and Saved Recipes states (`test/widgets/smartcook_widget_test.dart`)

---

## 13. Known Limitations
- Live AI recipe generation, Firebase Authentication, and Firestore cloud sync require a connected Firebase project via `flutterfire configure`.
- AI-generated recipes use bundled food photography matched by dish keywords rather than dynamically generated food images.
- AI-generated cooking times and ingredient quantities are estimates and are not independently verified.

---

## 14. Future Improvements
- Nutritional macro breakdown (calories, protein, carbs, fats) per serving.
- Pantry inventory persistence across sessions.
- Meal planning calendar & grocery list export.
