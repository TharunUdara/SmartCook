# SmartCook – AI-Powered Recipe Generator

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
- **Home Discovery**: SmartCook branding, personalized welcome header, live recipe search, food category filtering (`Breakfast`, `Lunch`, `Dinner`, `Desserts`, `Snacks`), featured carousel, and popular recipes list.
- **AI Ingredient Input**: Add/remove ingredient chips, quick-add suggested ingredients, empty/duplicate input validation, servings stepper, dietary preference selector, excluded ingredients, and loading/retry states.
- **Interactive Recipe Results**: Structured recipe view with prep/cook/total time, difficulty badge, dynamic servings adjuster (scales ingredient quantities), checkable ingredients list, and step-by-step cooking instructions with a live progress bar.
- **Cloud-Synced Saved Recipes**: Real-time Firestore synchronization under `users/{userId}/savedRecipes/{recipeId}`, duplicate prevention, search filtering, remove action, and empty/error states.
- **Authentication**: Email/password registration & login, guest (anonymous) mode, and profile management.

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
| Home | Ingredient Input | Recipe Results | Saved Recipes |
| :---: | :---: | :---: | :---: |
| ![Home](docs/screenshots/home_screen.png) | ![Ingredient Input](docs/screenshots/ingredient_input_screen.png) | ![Recipe Results](docs/screenshots/recipe_results_screen.png) | ![Saved Recipes](docs/screenshots/saved_recipes_screen.png) |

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
   - In debug builds, `FirebaseService` automatically activates `AndroidDebugProvider()`.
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
git clone <your-repo-url>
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
- Built-in step timers on the Recipe Results cooking mode.
- Pantry inventory persistence across sessions.
- Meal planning calendar & grocery list export.
