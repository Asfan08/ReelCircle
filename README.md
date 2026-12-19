# ReelCircle 🎬

**Watchlist, Mood Roulette and watch-party planner with offline sync**
CI6330 Mobile Application Development · Coursework 2 · Project area 4: Entertainment & Lifestyle

ReelCircle helps you decide *what* to watch and *who* to watch it with:

- **Watchlist**: track movies, series, anime and documentaries with mood tags, episode progress, star ratings and reviews. Includes search, status filters, sorting and swipe-to-delete with undo.
- **Mood Roulette**: choose how you feel and how much time you have, then spin a custom animated wheel that picks something from your unfinished titles. Works fully offline.
- **Watch parties**: plan movie nights with a date and time, location, guest list and a line-up taken from your watchlist. Includes a countdown and total runtime.
- **Offline-first sync**: everything is saved on the phone first and synced with a Node.js REST API whenever the server can be reached. Includes conflict handling.

```
reelcircle/
├── app/        Flutter app (Dart, Provider, MVVM, sqflite)
└── backend/    Node.js + Express REST API (PostgreSQL), deployed on Vercel
```

## Try it

- **Android APK (release build):** [Download from Google Drive](https://drive.google.com/file/d/1y4qLT1-ztcpP2yaPrqQc6BQfFMmtfw_q/view?usp=sharing)
  — enable *Install unknown apps* for your browser or Files app, then open the APK.
- **Live API:** https://reel-circle-ivory.vercel.app/api/health
- The app works without a connection; changes sync automatically when the network returns.
  The first request after a quiet period can take a few seconds while the server starts.

## Screenshots

| Dashboard | Watchlist | Title detail |
|:---:|:---:|:---:|
| <img src="docs/screenshots/dashboard.jpg" width="220" alt="Dashboard with statistics, continue watching and the Mood Roulette shortcut"> | <img src="docs/screenshots/watchlist.jpg" width="220" alt="Watchlist with mood icons, status and progress rings"> | <img src="docs/screenshots/title-detail.jpg" width="220" alt="Title detail with episode progress, status chips and star rating"> |

| Mood Roulette | Roulette result | Watch party |
|:---:|:---:|:---:|
| <img src="docs/screenshots/mood-roulette.jpg" width="220" alt="Mood Roulette with mood chips, time slider and wheel"> | <img src="docs/screenshots/roulette-result.jpg" width="220" alt="Roulette result sheet suggesting a title to watch"> | <img src="docs/screenshots/watch-party.jpg" width="220" alt="Watch party detail with countdown, guests and line-up"> |

| Offline outbox | Conflict resolved | Dark mode |
|:---:|:---:|:---:|
| <img src="docs/screenshots/offline-outbox.jpg" width="220" alt="Sync screen offline with four changes waiting in the outbox"> | <img src="docs/screenshots/conflict-resolved.jpg" width="220" alt="Sync screen after a conflict was resolved"> | <img src="docs/screenshots/dark-mode.jpg" width="220" alt="Dashboard in dark mode"> |

---

## 1. Architecture

```
┌──────────────────────── Flutter app ────────────────────────┐
│ Views (screens + custom widgets)                             │
│      │ context.watch / read                                  │
│ ViewModels (ChangeNotifier, Provider)                        │
│      │                                                       │
│ Repositories ──write──► SQLite (titles, parties)             │
│      │            └───► pending_ops (outbox)                 │
│      └─ requestSync()                                        │
│ SyncService ── push outbox / pull changes ──► ApiClient(http)│
└──────────────────────────────────────────────┬──────────────┘
                                               │ HTTPS + JSON, X-Device-Id
┌──────────── Node.js / Express API (Vercel) ──▼──────────────┐
│ routes → controllers (validation, conflicts) → repositories │
│                                       └──► PostgreSQL (Neon) │
└─────────────────────────────────────────────────────────────┘
```

| Layer | Folder | Responsibility |
|---|---|---|
| View | `app/lib/views`, `app/lib/widgets` | UI only. Reads ViewModels and forwards user actions. |
| ViewModel | `app/lib/viewmodels` | Screen state (filters, stats, roulette candidates) and actions. |
| Repository | `app/lib/data/repositories` | Single entry point for data. Writes locally, queues the change and requests sync. |
| Local data | `app/lib/data/local` | SQLite tables and the `pending_ops` outbox. |
| Remote data | `app/lib/data/remote` | HTTP client, typed errors and the CRUD endpoints. |
| Sync | `app/lib/data/sync` | Push/pull, conflict resolution and connectivity triggers. |
| Core | `app/lib/core` | Config, theme, enums, validators and exceptions. |

### Offline/online data flow
1. **Write**: the user saves something. The repository writes it to SQLite (so the UI updates instantly), adds a `create`, `update` or `delete` entry to the **outbox**, then calls `requestSync()`.
2. **Merge**: queued changes to the same record are merged. For example, create followed by update becomes one create, and create followed by delete means nothing needs sending.
3. **Push**: when the server answers `/api/health`, the outbox is replayed in order as `POST`, `PUT` or `DELETE`.
4. **Pull**: the app calls `GET /api/<resource>?since=<cursor>` to download only what changed since the last sync, including deletions (*tombstones*). Then it saves the new cursor.
5. **Conflicts**: every record carries `updatedAt`. If an edit is older than the server's copy, the server answers **409** with its copy. The newer version wins (*last write wins*) and replaces the local record. The count appears on the Sync screen.
6. **Triggers**: sync runs at start-up, 0.8 s after each local change, when the network comes back (`connectivity_plus`), every 30 s while changes are waiting, on pull-to-refresh, and from the "Sync now" button.

---

## 2. REST API

Base URL: `https://reel-circle-ivory.vercel.app/api`. Every request except `/health` needs an `X-Device-Id` header. The app generates one per install, so there is no login screen and each install sees only its own data.

| Method | Endpoint | Purpose | Success |
|---|---|---|---|
| GET | `/health` | Online check | 200 |
| GET | `/titles?since=&q=&status=` | List titles / delta sync | 200 `{items, serverTime}` |
| GET | `/titles/:id` | One title | 200 / 404 |
| POST | `/titles` | Create (client-generated UUID, idempotent) | 201 (200 if already exists) |
| PUT | `/titles/:id` | Update (creates the title if it's missing) | 200 / 201 / **409 conflict** |
| DELETE | `/titles/:id` | Soft delete | 204 |
| GET/POST/PUT/DELETE | `/parties...` | Same pattern for watch parties | |
| GET | `/stats` | Dashboard summary | 200 |

Errors always come back as JSON, for example `{"error": "Validation failed", "details": [{"field": "name", "message": "Name is required"}]}`:

- **400**: validation failed or malformed id
- **401**: missing device id
- **404**: not found
- **409**: conflict
- **500**: server error

---

## 3. Run it locally

### Backend

```bash
cd backend
cp .env.example .env
npm install
npm start
```

Configure `DATABASE_URL` in `.env` using the production
PostgreSQL connection string.

### Backend Automated Testing

The REST API includes 12 automated integration tests
implemented using Node.js Test Runner and Supertest.

A separate Neon PostgreSQL testing branch is used to
prevent automated tests from affecting production data.

1. Create a `.env.test` file inside the backend directory.
2. Configure `DATABASE_URL` with the isolated testing
   database connection string.
3. Ensure the hostname matches the approved testing
   endpoint in `test/api.test.js`.
4. Run the following command in a separate terminal:

```bash
cd backend
npm test
```

The test configuration prevents execution when the
testing database configuration is missing or the
database hostname does not match the approved endpoint.

Both `.env` and `.env.test` are excluded from Git
to protect database credentials.

**Verified testing results:**

- Backend integration tests: 12/12 passed.
- Flutter automated tests: 14/14 passed.
- Flutter static analysis: No issues found.
- Overall automated testing: 26/26 passed (100%).


### Flutter app
The repository holds `lib/`, `test/`, `pubspec.yaml` and the Android manifest. Generate the rest of the platform files once:

```bash
cd app
flutter create --org com.reelcircle --project-name reelcircle --platforms android,ios .
#   ^ adds the missing android/ios files without overwriting the existing ones
flutter pub get
flutter test
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000     # Android emulator → local API
```
If `flutter create` replaced `android/app/src/main/AndroidManifest.xml`, restore it from Git (`git checkout -- android/app/src/main/AndroidManifest.xml`). It holds the **INTERNET** permission that release builds need.

---

## 4. Deployment (Vercel + Neon)

The live API is at **https://reel-circle-ivory.vercel.app/api**.
Health check: https://reel-circle-ivory.vercel.app/api/health returns `{"status":"ok"}`.

1. **Database on Neon** (https://neon.tech): the production branch holds the app's data.
   A separate testing branch is used only by `npm test` (see *Backend Automated Testing*).
2. **API on Vercel** (https://vercel.com): this GitHub repository is imported as a Vercel
   project with `backend` as the root directory. `DATABASE_URL` (the Neon production
   connection string) is set under **Settings → Environment Variables**.
   Every push to `main` creates a new production deployment automatically.
3. **Build the release APK** against the live API:
   ```bash
   cd app
   flutter build apk --release --dart-define=API_BASE_URL=https://reel-circle-ivory.vercel.app
   # output: build/app/outputs/flutter-apk/app-release.apk
   ```
   Leave no `/` at the end of the URL. The app's **Sync** tab shows which server it is using.

---

## 5. Demo checklist (shows every marked feature)

1. Sync tab → **Load sample titles & party** → the badge goes Syncing → Synced.
2. Watchlist: search, status filter, sort, open a title, tap **+1 episode** and rate it.
3. Add a title with an empty name to show the validation messages, then save it properly.
4. Swipe to delete, then **Undo**.
5. Mood Roulette: pick a mood and a time, then spin. Tap **Start watching** to change the status.
6. Parties: create one (add guests, pick titles), view the countdown, mark it as done.
7. **Offline**: turn on airplane mode, then add, edit and delete a few things. The badge shows Offline with a pending count, and the Sync tab lists the outbox (POST / PUT / DELETE).
8. Turn airplane mode off. The changes upload automatically. Show the rows in the Neon SQL editor (`SELECT * FROM titles;`).
9. Briefly show the code: `sync_service.dart`, `pending_ops_dao.dart`, `crudController.js`.

---

## 6. Third-party packages

| Package | Why |
|---|---|
| provider | Simple, officially recommended `ChangeNotifier` state management that fits MVVM |
| http | Lightweight REST client |
| sqflite | Relational local storage; holds the offline copy and the outbox |
| connectivity_plus | Detects when the network returns so sync can start |
| shared_preferences | Device id, sync cursors and theme choice |
| uuid | Client-side IDs so records can be created offline without clashes |
| intl | Date and time formatting |
| express, pg, zod, helmet, cors, morgan | API framework, PostgreSQL driver, validation, security headers, CORS, logging |
| supertest | API integration tests |
