# Paw Rescue 🐾

**Crowdsourced Stray Animal Reporting and Rescue Monitoring System**
— ICT602 Mobile Technology Group Project

One Flutter/Dart codebase, two products:

| Platform | What it does |
|---|---|
| **Mobile app** (Android) | Login/signup (email or Google), live GPS location, report stray & distressed animals (injured, abandoned, trapped, lost pet, suspected cruelty, wildlife) with photo + auto date/time/coordinates, view all case markers on the map, case details, profile stats, About page |
| **Web system** (admin) | Dashboard stats, manage animal reports (full CRUD + status updates), shelters/rescue partners, users — with search & filter by animal type, category, date, status |

The map uses **OpenStreetMap** tiles (no API key) and the backend is **Firebase** (Auth + Firestore). Report photos are compressed and stored inline in Firestore as base64 — the app works entirely on the **free Spark plan** (no Firebase Storage / Blaze billing needed).

## 1. Firebase setup (one-time, ~10 minutes)

1. Go to the [Firebase console](https://console.firebase.google.com) → your project (e.g. `ict602-4e547`).
2. **Authentication** → Sign-in method → enable **Email/Password** and **Google**.
3. **Firestore Database** → Create database (production mode) → paste the contents of [`firestore.rules`](firestore.rules) into the *Rules* tab → Publish. *(No Storage setup needed — photos are stored inline in Firestore.)*
5. **Project settings → General → Your apps** → add a **Web app** (</> icon), any nickname. Copy the `firebaseConfig` values.
6. Open `lib/firebase_config.dart` and replace the `YOUR_*` placeholders:
   - `apiKey`, `authDomain`, `projectId`, `storageBucket`, `messagingSenderId`, `appId`.
   *(The Android app uses this same config via manual `FirebaseOptions`, so no `google-services.json` is needed.)*

### Google Sign-In on Android (optional but recommended)
In Firebase console → Authentication → Sign-in method → Google → *Web SDK configuration* → copy the **Web client ID**. Then in the Firebase console → Project settings → add an **Android app** with package name `com.example.pawrescue` and your debug SHA-1 (from the machine that runs the app). Google Sign-In falls back gracefully if not configured.

### Making yourself an admin
Sign up in the app once, then in the Firestore console edit your `users/{uid}` document and set `role` to `"admin"`. Sign in on a wide browser window (the web build) to get the **Admin Panel**.

## 2. Run

```bash
flutter pub get

# Android (emulator or device)
flutter run

# Web (admin panel + mobile UI)
flutter run -d chrome
```

> On the Android emulator with no GPS fix, the app automatically uses a demo
> location near Melaka (2.3115, 102.3218) so every screen stays demonstrable.

## 3. Project structure

```
lib/
├── main.dart               # app entry + Firebase init
├── firebase_config.dart    # ← paste your web config here
├── auth_gate.dart          # login gate + mobile shell (bottom nav)
├── theme.dart              # Paw Rescue design tokens
├── models.dart             # AppUser, AnimalCase, Shelter
├── services.dart           # Auth / Firestore services (photos inline base64)
├── location_service.dart   # GPS + emulator fallback
├── rescue_map.dart         # OpenStreetMap widget + markers
├── user_agent.dart         # user-agent string saved with each report
└── screens/
    ├── login_screen.dart        # login + register
    ├── home_screen.dart         # welcome + location + nearby cases
    ├── rescue_map_screen.dart   # full map + filters
    ├── report_screen.dart       # report submission
    ├── case_detail_screen.dart  # case details
    ├── profile_screen.dart      # profile + my reports
    ├── about_screen.dart        # developers + clickable URL
    └── admin/                   # web admin panel
        ├── admin_panel.dart
        ├── admin_dashboard.dart
        ├── admin_manage_cases.dart
        ├── admin_shelters.dart
        └── admin_users.dart
```

## 4. Rubric coverage

| Rubric | Where |
|---|---|
| Login & profile info | `login_screen.dart`, `profile_screen.dart` (real name, username, session via `authStateChanges`) |
| Basic map | `rescue_map.dart` (OpenStreetMap via `flutter_map`) |
| Current location + case markers | `home_screen.dart`, `rescue_map_screen.dart` (emoji markers colored by status) |
| Report submission | `report_screen.dart` (auto GPS/date/time, photo upload, saved to Firestore) |
| About page + clickable URL | `about_screen.dart` |
| Multi-screen UI, custom colors, app title, unique icon | `theme.dart`, app label `Paw Rescue`, `assets/icon.png` |
| Admin interface + search/filter | `admin_manage_cases.dart` (by type, category, date, status) |
| Admin CRUD | `admin_manage_cases.dart`, `admin_shelters.dart` (changes reflect live on mobile via Firestore streams) |

## 5. Credits

- Map data © [OpenStreetMap](https://www.openstreetmap.org/copyright) contributors
- Backend by Firebase
- © 2026 Paw Rescue Team · ICT602 Group Project
