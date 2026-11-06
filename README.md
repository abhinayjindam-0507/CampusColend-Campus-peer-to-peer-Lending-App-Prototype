# CampusColend — Micro-Trust P2P Network

**CampusColend** is a hyper-local, zero-clutter peer-to-peer equipment sharing mobile platform engineered specifically for verified campus sub-networks.

### Developer Identity
- **Lead Developer:** M. Anishka
- **Roll Number:** 2451-24-737-110
- **Institutional Enclave:** MVSR Engineering College Campus Network Verified (`@mvsr.edu.in`)

---

## 1. System Architecture & 4-Phase Implementation

```
┌──────────────────────────────────────────────────────────────────────────────────┐
│                         CampusColend System Topology                             │
├──────────────────────────────────────────────────────────────────────────────────┤
│                                                                                  │
│   FLUTTER CLIENT (Daylight UI)                      SECURITY ENGINE              │
│   ┌─────────────────────────────┐                  ┌───────────────────────────┐ │
│   │ • Bricolage + DM Sans       │                  │ • HMAC-SHA256 60s QR      │ │
│   │ • 2-Role Handover Modal     │ ◄──────────────► │ • Haversine Geofence ≤75m │ │
│   │ • 500m "Need It Now" SOS    │                  │ • SHA-256 Condition Audit │ │
│   │ • Live Active Borrow Pill   │                  │ • TrustScore Algorithm    │ │
│   └─────────────────────────────┘                  └───────────────────────────┘ │
│                 │                                                │               │
│                 ▼                                                ▼               │
│   EXPRESS & PRISMA BACKEND                          DATABASE & CACHE             │
│   ┌─────────────────────────────┐                  ┌───────────────────────────┐ │
│   │ • MVSR Domain Verification  │ ◄──────────────► │ • PostgreSQL + PostGIS    │ │
│   │ • UPI Escrow Hold & Release │                  │ • Redis Dynamic Sessions  │ │
│   │ • PostGIS Radius Queries    │                  │ • 4 Campus Safe Hubs      │ │
│   └─────────────────────────────┘                  └───────────────────────────┘ │
└──────────────────────────────────────────────────────────────────────────────────┘
```

### Phase 1: Frontend Foundation, Daylight Palette & Animated Splash
- **Clean Daylight Design System:** Soft Alabaster (`#F8FAFC`), Pure White (`#FFFFFF`), Royal Indigo (`#4338CA`), Mint Emerald (`#10B981`), Deep Indigo Navy (`#283082`), Urgent Coral (`#E11D48`).
- **Typography Pairing:**
  - `Bricolage Grotesque`: Bold display headings and brand titles
  - `DM Sans`: Clean, ergonomic body copy and controls
  - `Space Mono`: Cryptographic tokens, roll numbers, countdown timers
- **Animated Splash Screen:** Custom canvas painter `DaylightInfinityHandLogoPainter` rendering the interlocking Infinity-Chain, Trust Spark, and Supporting Hand with developer credits (`M. Anishka | 2451-24-737-110`).

### Phase 2: Discovery Feed & 500m "Need It Now" SOS
- Reactive category filtering: `All`, `Calculators`, `Cameras`, `Lab Kits`, `Zero Deposit`, `Adapters`.
- Real-time search across equipment title, model, and department.
- Approved horizontal product cards with TrustScore badge (`99% Verified`), daily rates (`₹150/day`), and Safe Hub distance indicator.
- 1-Tap **"Need It Now" Urgent SOS**: Pings active peers within a 500-meter radius for immediate exam or lab emergencies.
- Persistent **Active Borrow Pill**: Displays live remaining custody time (`04h 12m left`), opening the digital custody audit sheet on tap.

### Phase 3: Automated 2-Role Dynamic Cryptographic Handshake
- **Role 1 — "I am Lending (Show 60s QR)":**
  - Live rotating QR code generated using `qr_flutter`.
  - Computes `HMAC-SHA256` token rotated every 60 seconds with circular countdown.
- **Role 2 — "I am Borrowing (Scan Peer's Phone)":**
  - Simulated high-tech camera viewfinder with laser scanning line and reticle.
- **GPS Safe Hub Proximity Verifier:**
  - Haversine geodesic distance calculation:
    $$d = 2R \arcsin\left(\sqrt{\sin^2\left(\frac{\Delta \phi}{2}\right) + \cos(\phi_1)\cos(\phi_2)\sin^2\left(\frac{\Delta \lambda}{2}\right)}\right)$$
  - Validates students are physically present within $\le 75\text{ meters}$ of a verified Campus Safe Hub (`Central Library`, `IT Block Lobby`, `Innovation Lab Desk`, `Student Center`).
- **Condition Audit Lock:** Item serial number and physical condition hashed via `SHA-256` to ensure dispute-free return custody.

### Phase 4: Node.js / TypeScript Backend & UPI Escrow Settlement
- Complete Express TypeScript backend in `backend/`.
- Prisma database schema (`backend/prisma/schema.prisma`) configured for PostgreSQL with PostGIS extensions.
- REST Endpoints:
  - `POST /api/auth/verify-student`: Enforces `@mvsr.edu.in` domain and roll number format `2451-XX-XXX-XXX`.
  - `GET /api/items`: Discovery feed with search and filtering.
  - `POST /api/items/urgent-sos`: Dispatches 500m hyper-local emergency broadcast.
  - `POST /api/handshake/generate-token`: 60-second rotating HMAC-SHA256 dynamic token.
  - `POST /api/handshake/verify-token`: Verifies token signature with time-drift grace window.
  - `POST /api/handshake/verify-safe-hub`: Validates coordinates against $\le 75$m geofence.
  - `POST /api/escrow/lock` & `POST /api/escrow/release`: UPI deposit lock and instant release.

---

## 2. How to Run the Application

### Running Flutter Frontend
```bash
# Verify analysis has 0 errors
flutter analyze

# Run on macOS desktop or connected device
flutter run -d macos
```

### Running Node.js Backend
```bash
cd backend
npm install
npm run dev
```
