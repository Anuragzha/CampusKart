# CampusKart

CampusKart is a cross-platform campus peer-to-peer marketplace built for university students and faculty (BUEST). It pairs two Flutter applications—a **Student Marketplace App** and a dedicated **Admin Moderation Console**—with **Firebase** (`Auth`, `Cloud Firestore`, `Firebase Storage`) and a stateless **FastAPI + Groq LPU** AI microservice.

All transactions occur in person at verified campus meetup spots using cash or UPI; no in-app payment gateway or courier shipping is required.

---

## System Architecture

```text
Flutter Client Layer
  ├── Student App (lib/main.dart)           -> Browse, Sell, Watchlist, Real-time Chat
  └── Admin Console (lib/main_admin.dart)   -> Overview KPIs, Moderation, Users, Reports, Meetup Spots
        │
        ├── Firebase Ecosystem
        │     ├── Firebase Auth             -> Student & Moderator accounts
        │     ├── Cloud Firestore           -> users, listings (compressed inline images), chats/messages, reports, meetup_spots, moderation_logs
        │     └── Firebase Hosting          -> Multi-site Web portals (iPhone-framed Student App + Admin Console)
        │
        └── FastAPI AI Microservice (backend/)
              └── Groq LPU Inference        -> Descriptions, smart replies, INR price suggestions, moderation, chat summaries
```

### Security & Secret Handling

- Client builds **never** embed `GROQ_API_KEY` or server-only admin secrets.
- `backend/.env`, `.env`, `google-services.json`, `GoogleService-Info.plist`, `lib/firebase_options.dart`, and signing keystores are excluded from version control via `.gitignore`.
- Use [lib/firebase_options.example.dart](lib/firebase_options.example.dart) and [backend/.env.example](backend/.env.example) as templates, or run `flutterfire configure` locally to generate credentials.
- Pass optional admin backend keys at build/run time using `--dart-define=CAMPUSKART_ADMIN_KEY=<key>` when `ADMIN_API_KEY` is configured on the server.

---

## Applications & Features

### 1. Student Marketplace App (`lib/main.dart`)

- **Authentication & Onboarding**: Email/password login, BUEST student registration (with roll number and hostel zone), password reset dialog, auto-created `/users/{uid}` profiles, and an offline **Quick Demo Access** preview mode.
- **Marketplace Feed & Search**: Responsive multi-column grid (mobile `<600px`, tablet `600–899px`, desktop `>=900px`), live keyword search across titles/descriptions/specs, category pills, and INR (`₹`) price sorting (`Newest`, `Low to High`, `High to Low`).
- **Listing Lifecycle & Watchlist**: Full `active`, `reserved`, and `sold` status management in **My Listings**, plus persisted Watchlist bookmarks synced to `users/{uid}.favorites`.
- **AI-Assisted Listing Creation**: Up to 4 photos picked from device, compressed client-side (`<= 120 KB`, max `800px`), and stored directly in Cloud Firestore as Base64 Data URLs (no paid storage bucket required), alongside AI copy enhancer, INR price range suggester, and automatic contact/phone-number sanitization.
- **iPhone-Framed Desktop Web View**: On desktop/tablet browsers, the Student Web App renders inside a centered iPhone bezel over a deep `#0B1F3A` backdrop (`PhoneWebFrame`), while staying full-screen on mobile viewports.
- **Real-Time Buyer–Seller Chat**: 1-to-1 messaging threads (`All`, `Buying`, `Selling`) with unread counters, one-tap AI smart-reply chips, AI deal summary sheet, and an interactive Campus Meetup proposal modal.

### 2. Admin Moderation Console (`lib/main_admin.dart`)

- **Dedicated Entry Point**: Run independently via `flutter run -t lib/main_admin.dart` with a responsive navigation rail on desktop/tablet and bottom navigation bar on mobile.
- **Overview Dashboard**: Active listings count, flagged queue count, pending reports, completed campus deal volume (INR), category breakdown, and live FastAPI health/analytics check.
- **Listing Moderation Queue**: AI risk classification (`low`, `medium`, `high`), phone-number/policy flag inspection, and `Approve`, `Request Edit`, or `Remove` actions synced to Firestore and `moderation_logs`.
- **Students & Verification**: Searchable BUEST student directory with verification badge and suspension toggles.
- **Reports & Safe Meetup Spots**: Resolve buyer/seller reports and manage verified campus meetup zones (Central Library, Cafeteria Block, Block A/B Hostel Gates, Admin Block Courtyard, CSE Block Atrium).

---

## FastAPI AI Microservice (`backend/`)

- `GET /health` & `GET /healthz` — Service health and Groq configuration status
- `POST /api/v1/ai/generate-description` — Generates enhanced title, structured description, and 3 tags
- `POST /api/v1/ai/smart-replies` — Generates 3 short buyer/seller negotiation replies
- `POST /api/v1/ai/price-suggest` — Suggests min, recommended, and max INR resale range with rationale
- `POST /api/v1/ai/moderate-listing` — Flags prohibited items, spam, and strips phone numbers/emails/social handles
- `POST /api/v1/ai/chat-summary` — Summarizes negotiation state, agreed price, and meetup spot
- `GET /api/v1/campus/meetup-spots` — Returns verified BUEST campus meetup spots and safety notes
- `GET /api/v1/admin/analytics` — Marketplace KPI summary (supports `X-Admin-Key` / `Bearer` hook)
- `POST /api/v1/admin/moderation-review` — Evaluates and records moderation actions

All AI endpoints include graceful deterministic fallbacks when `GROQ_API_KEY` is not set.

---

## Repository Structure

```text
assets/images/                  # CampusKart brand mark, wordmark, and hero emblem PNGs
backend/
  app/
    main.py                     # FastAPI app, Groq integration, sanitization, admin hooks
    schemas.py                  # Pydantic v2 request/response models
  tests/test_api.py             # Backend API test suite (14 tests)
  Dockerfile
  requirements.txt
lib/
  main.dart                     # Student app entry point
  main_admin.dart               # Admin console entry point
  firebase_options.example.dart # Template for FlutterFire configuration
  src/
    app.dart                    # Student MaterialApp.router
    admin_app.dart              # Admin MaterialApp.router
    core/
      constants/                # AppColors, AppStrings
      router/                   # app_router.dart, admin_router.dart
      services/                 # firebase_runtime.dart (live Firebase + demo mode toggle)
      theme/                    # AppTheme (Material 3, flat hairline surfaces, tabular INR)
      utils/                    # responsive.dart, formatters.dart
      widgets/                  # CampusBrandLogo, AppButton, PriceText, ConditionBadge, StatusBadge, etc.
    features/
      admin/                    # Overview, Moderation, Users, Reports, Meetup Spots
      auth/                     # Login & Registration + FirebaseAuthRepository
      chat/                     # Inbox, Chat, SmartReplyChips + FirestoreChatRepository
      listings/                 # Feed, Categories, Detail, Create, My Listings, StorageService, AiService
      main_shell/               # Responsive bottom dock & desktop top bar
      profile/                  # Verified profile, watchlist sheet, safety guide + FirestoreUserRepository
test/widget_test.dart           # End-to-end Student app widget & navigation flow test
firestore.rules                 # Security rules for users, listings, chats, messages, reports, meetup_spots, moderation_logs
firestore.indexes.json          # Composite Firestore query indexes
storage.rules                   # Firebase Storage upload limits and image content-type rules
firebase.json                   # Firestore, Storage, and Hosting configuration
```

---

## Getting Started

### 1. Configure Firebase (Once per Clone)

```powershell
# Install dependencies
flutter pub get

# Generate lib/firebase_options.dart and android/app/google-services.json
flutterfire configure --project=<your-firebase-project-id> --platforms=android,web

# Deploy Firestore rules, indexes, and Hosting portals
firebase deploy --only firestore:rules,firestore:indexes,hosting --project=<your-firebase-project-id>
```

In the Firebase Console, enable **Authentication -> Email/Password** and create the **Cloud Firestore** `(default)` database.

### Live Web Portals

- **Student App (iPhone-framed Web View)**: `https://campuskart-buest.web.app`
- **Admin Console**: `https://campuskart-buest-admin.web.app`
- **FastAPI AI Backend**: `https://campuskart-yf8h.onrender.com`

### 2. Run the Flutter Apps

```powershell
# Student App (Web / Android)
flutter run -d chrome
flutter run

# Admin Console App (Web / Desktop / Android)
flutter run -d chrome -t lib/main_admin.dart
flutter run -t lib/main_admin.dart

# Optional: pass admin backend key if ADMIN_API_KEY is enabled on server
flutter run -d chrome -t lib/main_admin.dart --dart-define=CAMPUSKART_ADMIN_KEY=your_admin_key
```

*(Note: Both apps also support offline preview via Demo Access when Firebase is unconfigured or offline.)*

### 3. Run the FastAPI Backend Locally (Optional)

```powershell
cd backend
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
copy .env.example .env
# Add your GROQ_API_KEY inside backend/.env
uvicorn app.main:app --reload --port 8000
```

---

## Verification & Tests

```powershell
# Flutter static analysis and widget tests
flutter analyze --no-pub
flutter test --no-pub

# FastAPI backend test suite
python backend/tests/test_api.py
```

---

## Screenshots & Live Preview

### Student Marketplace App (`campuskart-buest.web.app`)

<table>
  <tr>
    <td align="center" width="50%">
      <img src="Screenshot/01_student_login.png" alt="Student Sign In" width="100%" /><br />
      <sub><strong>1. BUEST Student Sign In</strong> — Live Firebase Auth</sub>
    </td>
    <td align="center" width="50%">
      <img src="Screenshot/02_student_register.png" alt="Create BUEST Account" width="100%" /><br />
      <sub><strong>2. Student Registration</strong> — Roll No, Branch, Sem &amp; Hostel</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="Screenshot/03_student_home_feed.png" alt="Marketplace Home Feed" width="100%" /><br />
      <sub><strong>3. Marketplace Home Feed</strong> — Live Search, Categories &amp; Photos</sub>
    </td>
    <td align="center" width="50%">
      <img src="Screenshot/04_listing_detail.png" alt="Listing Detail" width="100%" /><br />
      <sub><strong>4. Listing Detail View</strong> — Specs, Status, Seller Card &amp; CTAs</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="Screenshot/05_watchlist_screen.png" alt="Saved Watchlist" width="100%" /><br />
      <sub><strong>5. Saved Watchlist</strong> — Dedicated Favorites View</sub>
    </td>
    <td align="center" width="50%">
      <img src="Screenshot/06_create_listing.png" alt="Create Listing with AI Assist" width="100%" /><br />
      <sub><strong>6. AI-Assisted Create Listing</strong> — Copy Enhancer &amp; INR Price Suggest</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="Screenshot/07b_chats_inbox.png" alt="Chats Inbox" width="100%" /><br />
      <sub><strong>7. Chats Inbox</strong> — All, Buying &amp; Selling Filters</sub>
    </td>
    <td align="center" width="50%">
      <img src="Screenshot/07_chat_screen.png" alt="1-to-1 Chat & Smart Replies" width="100%" /><br />
      <sub><strong>8. 1-to-1 Chat Thread</strong> — AI Smart Replies, Deal Summary &amp; Seen Receipts</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="Screenshot/08_my_listings.png" alt="My Listings" width="100%" /><br />
      <sub><strong>9. Seller Inventory (My List)</strong> — Active, Reserved &amp; Sold Tabs</sub>
    </td>
    <td align="center" width="50%">
      <img src="Screenshot/10b_deal_history.png" alt="Deal History" width="100%" /><br />
      <sub><strong>10. Deal History</strong> — Role-Aware Order Lifecycle &amp; Peer Ratings</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="Screenshot/09_account_profile.png" alt="Account Profile" width="100%" /><br />
      <sub><strong>11. Verified Student Account</strong> — Live Stats &amp; Campus Helpdesk</sub>
    </td>
    <td align="center" width="50%">
      <img src="Screenshot/10_notifications_screen.png" alt="Alerts & Push Notifications" width="100%" /><br />
      <sub><strong>12. Alerts &amp; Push Notifications</strong> — Real-Time Unread &amp; Seen Alerts</sub>
    </td>
  </tr>
</table>

### Admin Trust Console & FastAPI AI Backend

<table>
  <tr>
    <td align="center" width="50%">
      <img src="Screenshot/11_admin_login.png" alt="Admin Console Login" width="100%" /><br />
      <sub><strong>BUEST Admin Trust Console</strong> — Role-Gated Moderator Sign-In</sub>
    </td>
    <td align="center" width="50%">
      <img src="Screenshot/12_fastapi_swagger_docs.png" alt="FastAPI Swagger Docs" width="100%" /><br />
      <sub><strong>CampusKart AI Backend (/docs)</strong> — FastAPI v1.1.0 OpenAPI Endpoints</sub>
    </td>
  </tr>
</table>

---

## Minor Project Team (BUEST)

- **Project Name:** CampusKart (Minor Project)
- **Team Leader:** Anurag Kumar Jha
- **Team Members:** Chandan Singh Bhandari, Manisha Kumari
- **Mentor (In Guidance of):** Ass. Prof. Mrs Shailja Sharma
