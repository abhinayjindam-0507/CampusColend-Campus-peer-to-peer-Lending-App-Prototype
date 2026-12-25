# CampusColend: Campus peer to peer Lending App (Prototype)

![Flutter](https://img.shields.io/badge/Flutter-Material%203-02569B?logo=flutter&logoColor=white)
![Node.js](https://img.shields.io/badge/Node.js-Express%20%2B%20TypeScript-339933?logo=nodedotjs&logoColor=white)
![Database](https://img.shields.io/badge/DB-SQLite%20WAL%20%7C%20PostGIS%20Schema-4169E1?logo=postgresql&logoColor=white)
![License](https://img.shields.io/badge/License-MIT-10B981)

**CampusColend** is a full-stack, hyper-local peer-to-peer campus equipment sharing platform designed for verified university networks (`@mvsr.edu.in` / `@mvsrec.edu.in`), engineered and benchmarked for **up to 5,000 campus members**.

It replaces informal WhatsApp borrowing with structured gear discovery, unlisted item requests & offers, TrustScores, designated Safe Hub GPS geofencing (`≤ 75m`), `60s` rotating `HMAC-SHA256` QR handshakes, raw image-byte `SHA-256` condition hashing, and an atomic escrow deposit ledger.

---

## Architecture

```mermaid
flowchart LR
    subgraph Client["Flutter App (lib/)"]
        Splash["Brand Splash"]
        Home["Discovery Feed · Requests · Live GPS Radar · SOS"]
        Tree["5,000-Member Working Tree\n(Campus → 8 Depts → 4 Yrs)"]
        HS["2-Role Secure Handover\n(60s QR · mobile_scanner · image_picker)"]
        Active["Active Custody & Escrow Return"]
    end

    subgraph API["Node.js + TypeScript API (backend/)"]
        Auth["/api/auth/verify-student"]
        Members["/api/members & /tree"]
        Items["/api/items, /requests, /offers, /urgent-sos"]
        Handshake["/api/handshake/*"]
        Escrow["/api/escrow/*"]
    end

    subgraph Storage["Storage"]
        SQLite["SQLite WAL (Local, Zero-Config)"]
        Cloud["PostgreSQL + PostGIS + Redis\n(Docker Compose Blueprint)"]
    end

    Client -->|"REST / JSON (Offline Fallback)"| API
    API --> SQLite
    API -. "Cloud scaling target" .-> Cloud
```

---

## Key Features

* **Brand-Only Daylight UI:** Clean Material 3 theme (`Bricolage Grotesque` + `DM Sans` + `Space Mono`) with an animated Infinity-Hand logo splash screen.
* **5,000-Member Campus Working Tree:** Expandable `MVSR Campus → 8 Departments → 4 Years → Members` tree with indexed SQL pagination (`25/page`), instant search, TrustScore aggregation, and a `MAX_MEMBERS=5000` capacity guard (`409 Conflict` when full). Includes an offline fallback directory.
* **Live GPS Safe Hub Geofencing (`≤ 75m`):** Uses `geolocator` with runtime permission checks, GPS accuracy (`±Xm`), device settings shortcuts, and Haversine proximity enforcement against 4 MVSR Safe Hubs (plus an explicit Demo Override toggle for indoor/off-campus testing).
* **Cryptographic 2-Role QR Handshake:**
  * *Lender:* Live 60-second rotating `HMAC-SHA256` QR code (`qr_flutter`) embedding its signature (`sig`).
  * *Borrower:* Live camera scanner (`mobile_scanner` with torch & camera flip) that validates protocol version, item ID match, 60s time bucket (`±1` drift), and timing-safe HMAC signature — rejecting expired, tampered, or mismatched codes.
* **Condition Audit Photos:** `image_picker` captures camera/gallery photos and hashes the actual raw **image bytes** with `SHA-256`.
* **Gear Lending, Requests, Offers & 500m SOS:** Search & filter items, list gear (**+ Lend**), raise unlisted requests (e.g., `iPhone 17 Pro Max`), submit peer offers, and trigger a **500m SOS** Haversine scan across all verified members.
* **In-App Server Config & Account Verification:** Configure a LAN IP or HTTPS API URL and test `/api/health` directly from **Profile → Server Setup**.

---

## Screenshots & Demo

> *Recommended after pushing:* Capture 4–5 screenshots (`splash.png`, `home.png`, `working-tree.png`, `handover-qr.png`, `active-custody.png`) into `docs/screenshots/` or embed a 30–60s screen-recorded demo GIF here.

```markdown
| Splash | Home & GPS Radar | 5,000-Member Tree | 60s QR Handshake |
| :---: | :---: | :---: | :---: |
| ![Splash](docs/screenshots/splash.png) | ![Home](docs/screenshots/home.png) | ![Tree](docs/screenshots/working-tree.png) | ![QR](docs/screenshots/handover-qr.png) |
```

---

## API Endpoints

| Group | Endpoints |
| :--- | :--- |
| **Health** | `GET /api/health` |
| **Auth** | `POST /api/auth/verify-student` |
| **Members Tree (5K)** | `GET /api/members/tree` · `GET /api/members?page=&limit=&q=&department=&year=` · `GET /api/members/:rollNo` |
| **Items & Requests** | `GET /api/items` · `POST /api/items` · `GET /api/items/requests` · `POST /api/items/requests` · `POST /api/items/requests/:id/offers` · `POST /api/items/urgent-sos` · `GET /api/items/safe-hubs` |
| **Handshake** | `POST /api/handshake/generate-token` · `POST /api/handshake/verify-token` · `POST /api/handshake/verify-safe-hub` · `POST /api/handshake/condition-audit` · `POST /api/handshake/complete` |
| **Escrow Ledger** | `GET /api/escrow/active/list` · `GET /api/escrow/:rentalId` · `POST /api/escrow/lock` · `POST /api/escrow/release` |

---

## Verified Checks & Local Benchmarks

* `flutter analyze` — **0 issues**
* `flutter test` — **6/6 passed** (MVSR domain/roll rules, rotating QR verify + tamper/wrong-item/expired reject, SHA-256 byte hash, Haversine `≤ 75m`, 5,000-member tree, pagination & search)
* `flutter build web --release` — **passed** (Wasm dry run succeeded)
* `cd backend && npm run verify` — **8/8 passed** against 5,000 seeded members:
  * `/api/health`: `7.8ms` (`5000/5000` members)
  * `/api/members/tree`: `2.9ms` (`8` departments)
  * `/api/members` filtered pagination: `1.6ms`
  * `/api/items/urgent-sos`: `5.7ms` (Haversine scan across `4,801` verified peers)
  * Tampered QR rejected (`401`), wrong-item QR rejected (`400`), capacity overflow blocked (`409`)

---

## Quick Start

### 1. Start the Backend (Zero-Config SQLite WAL)
```bash
cd backend
npm install
npm run build
npm start
# Health check: http://localhost:4000/api/health
```

Run the automated 5,000-member & security verification suite:
```bash
cd backend
npm run verify
```

### 2. Cloud Production Stack (PostgreSQL + PostGIS + Redis)
```bash
cp backend/.env.example backend/.env
# Set a strong random HMAC_SECRET and DATABASE_URL in backend/.env
docker compose up --build -d
```

### 3. Run / Build the Flutter App
```bash
flutter pub get
flutter analyze
flutter test

# Run on a physical Android phone connected to the same Wi-Fi:
flutter run --dart-define=API_BASE_URL=http://<YOUR_LAN_IP>:4000

# Build release web bundle:
flutter build web --release

# Build release Android APK (requires Android SDK cmdline-tools & accepted licenses):
flutter build apk --release --dart-define=API_BASE_URL=https://your-api-domain.com
```

---

## Security & Production Notes
* **HMAC Secret Guard:** In `NODE_ENV=production`, the backend refuses to start unless `HMAC_SECRET` is explicitly set to a strong secret in `.env`. The demo default is strictly for local/offline evaluation.
* **Before public rollout:** Move QR signing strictly server-side, disable `android:usesCleartextTraffic="true"` once behind HTTPS, configure a release Android keystore, and integrate real institutional OTP/SSO, a live UPI gateway (e.g., Razorpay), FCM push notifications, and cloud object storage for condition photos.

---

## Suggested GitHub Metadata
* **Description:** `Hyper-local campus P2P equipment sharing app (Flutter + Node.js/TypeScript + SQLite/PostGIS) with live GPS Safe Hub geofencing, 60s HMAC-SHA256 QR handshakes, SHA-256 photo hashing, and a 5,000-member working tree.`
* **Topics:** `flutter` `dart` `nodejs` `typescript` `express` `sqlite` `postgis` `geolocator` `qr-code` `hmac-sha256` `mobile-app` `campus`
