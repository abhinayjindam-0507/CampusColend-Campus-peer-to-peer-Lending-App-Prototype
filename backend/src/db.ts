import fs from 'fs';
import path from 'path';
import { DatabaseSync } from 'node:sqlite';

export const MAX_MEMBERS = Number(process.env.MAX_MEMBERS || 5000);

export const DEPARTMENTS = [
  { code: 'CSE', name: 'Computer Science & Engineering', rollCode: '733' },
  { code: 'IT', name: 'Information Technology', rollCode: '737' },
  { code: 'ECE', name: 'Electronics & Communication Engg.', rollCode: '735' },
  { code: 'EEE', name: 'Electrical & Electronics Engg.', rollCode: '734' },
  { code: 'MECH', name: 'Mechanical Engineering', rollCode: '736' },
  { code: 'CIVIL', name: 'Civil Engineering', rollCode: '732' },
  { code: 'CSD', name: 'CSE (Data Science)', rollCode: '749' },
  { code: 'CSM', name: 'CSE (AI & Machine Learning)', rollCode: '748' },
] as const;

export const DEPT_NAME_MAP: Record<string, string> = Object.fromEntries(
  DEPARTMENTS.map((d) => [d.code, d.name])
);

const FIRST_NAMES = [
  'Aarav', 'Aditi', 'Akhil', 'Ananya', 'Arjun', 'Bhavana', 'Chaitanya', 'Deepika',
  'Divya', 'Gautam', 'Harika', 'Harsha', 'Ishaan', 'Karthik', 'Kavya', 'Keerthi',
  'Lakshmi', 'Manasa', 'Nikhil', 'Nitya', 'Pooja', 'Pranav', 'Priya', 'Rahul',
  'Rohan', 'Sai', 'Sandeep', 'Sanjana', 'Shashank', 'Shivani', 'Siddharth', 'Sneha',
  'Sravani', 'Srikar', 'Srinivas', 'Sushma', 'Tanvi', 'Tejas', 'Varun', 'Vikram',
];

const LAST_NAMES = [
  'Reddy', 'Rao', 'Sharma', 'Verma', 'Nair', 'Patel', 'Kumar', 'Goud',
  'Murthy', 'Kulkarni', 'Choudhary', 'Desai', 'Iyer', 'Joshi', 'Menon', 'Naidu',
  'Prasad', 'Raju', 'Sastry', 'Singh', 'Varma', 'Babu', 'Gupta', 'Mittal',
];

const dbPath =
  process.env.DB_PATH || path.join(__dirname, '..', 'data', 'campuscolend.sqlite');

if (dbPath !== ':memory:') {
  fs.mkdirSync(path.dirname(dbPath), { recursive: true });
}

export const db = new DatabaseSync(dbPath);

export function calculateHaversine(
  lat1: number,
  lon1: number,
  lat2: number,
  lon2: number
): number {
  const R = 6371000;
  const dLat = ((lat2 - lat1) * Math.PI) / 180;
  const dLon = ((lon2 - lon1) * Math.PI) / 180;
  const a =
    Math.sin(dLat / 2) * Math.sin(dLat / 2) +
    Math.cos((lat1 * Math.PI) / 180) *
      Math.cos((lat2 * Math.PI) / 180) *
      Math.sin(dLon / 2) *
      Math.sin(dLon / 2);
  const c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
  return R * c;
}

export function initDatabase(): void {
  db.exec(`
    PRAGMA journal_mode = WAL;
    PRAGMA foreign_keys = ON;

    CREATE TABLE IF NOT EXISTS members (
      roll_number TEXT PRIMARY KEY,
      full_name TEXT NOT NULL,
      email TEXT NOT NULL UNIQUE,
      department TEXT NOT NULL,
      year INTEGER NOT NULL,
      trust_score INTEGER NOT NULL DEFAULT 95,
      total_borrows INTEGER NOT NULL DEFAULT 0,
      total_lends INTEGER NOT NULL DEFAULT 0,
      is_verified INTEGER NOT NULL DEFAULT 1,
      latitude REAL NOT NULL,
      longitude REAL NOT NULL,
      created_at TEXT NOT NULL
    );

    CREATE INDEX IF NOT EXISTS idx_members_dept_year ON members(department, year);
    CREATE INDEX IF NOT EXISTS idx_members_trust ON members(trust_score DESC);
    CREATE INDEX IF NOT EXISTS idx_members_name ON members(full_name);

    CREATE TABLE IF NOT EXISTS safe_hubs (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      building TEXT NOT NULL,
      latitude REAL NOT NULL,
      longitude REAL NOT NULL,
      radius_meters INTEGER NOT NULL DEFAULT 75,
      verified_staff TEXT NOT NULL
    );

    CREATE TABLE IF NOT EXISTS items (
      id TEXT PRIMARY KEY,
      title TEXT NOT NULL,
      description TEXT NOT NULL,
      category TEXT NOT NULL,
      price_per_day INTEGER NOT NULL,
      deposit_amount INTEGER NOT NULL DEFAULT 0,
      zero_deposit INTEGER NOT NULL DEFAULT 0,
      distance_meters REAL NOT NULL DEFAULT 120,
      trust_score INTEGER NOT NULL DEFAULT 99,
      safe_hub TEXT NOT NULL,
      owner_name TEXT NOT NULL,
      owner_roll_no TEXT NOT NULL,
      owner_department TEXT NOT NULL,
      serial_number TEXT NOT NULL UNIQUE,
      is_available INTEGER NOT NULL DEFAULT 1,
      created_at TEXT NOT NULL
    );

    CREATE INDEX IF NOT EXISTS idx_items_category ON items(category);

    CREATE TABLE IF NOT EXISTS item_requests (
      id TEXT PRIMARY KEY,
      title TEXT NOT NULL,
      description TEXT NOT NULL,
      category TEXT NOT NULL,
      max_budget_per_day INTEGER NOT NULL,
      urgency TEXT NOT NULL,
      requested_by_name TEXT NOT NULL,
      requested_by_roll_no TEXT NOT NULL,
      preferred_safe_hub TEXT NOT NULL,
      status TEXT NOT NULL DEFAULT 'OPEN',
      created_at TEXT NOT NULL
    );

    CREATE TABLE IF NOT EXISTS item_offers (
      id TEXT PRIMARY KEY,
      request_id TEXT NOT NULL,
      offered_by_name TEXT NOT NULL,
      offered_by_roll_no TEXT NOT NULL,
      offered_by_trust_score INTEGER NOT NULL DEFAULT 99,
      price_per_day INTEGER NOT NULL,
      item_notes TEXT NOT NULL,
      safe_hub TEXT NOT NULL,
      created_at TEXT NOT NULL,
      FOREIGN KEY (request_id) REFERENCES item_requests(id) ON DELETE CASCADE
    );

    CREATE INDEX IF NOT EXISTS idx_offers_request_id ON item_offers(request_id);

    CREATE TABLE IF NOT EXISTS rentals (
      rental_id TEXT PRIMARY KEY,
      item_id TEXT NOT NULL,
      item_title TEXT NOT NULL,
      borrower_name TEXT NOT NULL,
      borrower_roll_no TEXT NOT NULL,
      lender_name TEXT NOT NULL,
      lender_roll_no TEXT NOT NULL,
      status TEXT NOT NULL,
      start_time TEXT NOT NULL,
      duration_minutes INTEGER NOT NULL DEFAULT 252,
      daily_rate INTEGER NOT NULL,
      deposit_locked INTEGER NOT NULL DEFAULT 0,
      condition_hash TEXT NOT NULL,
      safe_hub_name TEXT NOT NULL,
      upi_txn_id TEXT NOT NULL,
      photo_count INTEGER NOT NULL DEFAULT 0,
      returned_at TEXT
    );

    CREATE TABLE IF NOT EXISTS escrow_ledger (
      rental_id TEXT PRIMARY KEY,
      borrower_roll_no TEXT NOT NULL,
      amount INTEGER NOT NULL,
      status TEXT NOT NULL,
      upi_txn_id TEXT NOT NULL,
      upi_refund_txn_id TEXT,
      locked_at TEXT NOT NULL,
      released_at TEXT
    );

    CREATE TABLE IF NOT EXISTS sos_alerts (
      id TEXT PRIMARY KEY,
      item_requirement TEXT NOT NULL,
      requester_roll_no TEXT,
      latitude REAL,
      longitude REAL,
      radius_meters INTEGER NOT NULL DEFAULT 500,
      peers_notified INTEGER NOT NULL,
      created_at TEXT NOT NULL
    );
  `);

  seedSafeHubs();
  seedMembersUpTo5000();
  seedItemsAndRequests();
}

function seedSafeHubs(): void {
  const count = (db.prepare('SELECT COUNT(*) as c FROM safe_hubs').get() as { c: number }).c;
  if (count > 0) return;

  const insert = db.prepare(`
    INSERT INTO safe_hubs (id, name, building, latitude, longitude, radius_meters, verified_staff)
    VALUES (?, ?, ?, ?, ?, ?, ?)
  `);

  const hubs = [
    ['HUB-LIB', 'Central Library Safe Hub', 'Main Library 1st Floor Desk', 17.3005, 78.5320, 75, 'Mr. N. Rao (Staff In-Charge)'],
    ['HUB-IT', 'IT Block Lobby Hub', 'IT Department Ground Floor', 17.3012, 78.5325, 75, 'K. Sunita (Lab Asst.)'],
    ['HUB-INNOV', 'Innovation Lab Desk', 'R&D Innovation Center', 17.3008, 78.5315, 75, 'Dr. V. Sharma (Faculty Lead)'],
    ['HUB-STUDENT', 'Student Center Hub', 'Campus Cafeteria & Activity Area', 17.3018, 78.5322, 75, 'Student Council Desk'],
  ] as const;

  for (const h of hubs) {
    insert.run(...h);
  }
}

function deterministicRand(seed: number): number {
  const x = Math.sin(seed * 12.9898 + 78.233) * 43758.5453;
  return x - Math.floor(x);
}

function seedMembersUpTo5000(): void {
  const existing = (db.prepare('SELECT COUNT(*) as c FROM members').get() as { c: number }).c;
  if (existing >= MAX_MEMBERS) return;

  const nowIso = new Date().toISOString();
  const insert = db.prepare(`
    INSERT OR IGNORE INTO members
    (roll_number, full_name, email, department, year, trust_score, total_borrows, total_lends, is_verified, latitude, longitude, created_at)
    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
  `);

  db.exec('BEGIN TRANSACTION;');
  try {
    // Primary verified student & demo peers
    const anchors = [
      ['2451-24-735-070', 'Jindam Abhinay', 'jindam.abhinay@mvsr.edu.in', 'ECE', 3, 99, 28, 14, 17.30058, 78.53205],
      ['2451-23-733-042', 'Rohan K.', 'rohan.k@mvsr.edu.in', 'CSE', 3, 99, 19, 31, 17.30055, 78.53210],
      ['2451-24-737-018', 'Ananya S.', 'ananya.s@mvsr.edu.in', 'IT', 2, 99, 12, 24, 17.30125, 78.53245],
      ['2451-22-735-089', 'Karthik V.', 'karthik.v@mvsr.edu.in', 'ECE', 4, 98, 22, 18, 17.30082, 78.53152],
      ['2451-23-737-055', 'Sneha M.', 'sneha.m@mvsr.edu.in', 'IT', 3, 99, 16, 20, 17.30178, 78.53218],
      ['2451-23-734-031', 'Vikram P.', 'vikram.p@mvsr.edu.in', 'EEE', 3, 97, 14, 11, 17.30068, 78.53195],
      ['2451-23-735-021', 'Pooja R.', 'pooja.r@mvsr.edu.in', 'ECE', 3, 98, 9, 7, 17.30115, 78.53260],
      ['2451-23-733-108', 'Siddharth M.', 'siddharth.m@mvsr.edu.in', 'CSE', 3, 99, 15, 22, 17.30130, 78.53240],
    ] as const;

    for (const a of anchors) {
      insert.run(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], 1, a[8], a[9], nowIso);
    }

    const usedRolls = new Set<string>(anchors.map((a) => a[0]));
    let current = (db.prepare('SELECT COUNT(*) as c FROM members').get() as { c: number }).c;
    const yearToAdmission: Record<number, string> = { 1: '26', 2: '25', 3: '24', 4: '23' };

    let idx = 1;
    while (current < MAX_MEMBERS && idx < 20000) {
      const dept = DEPARTMENTS[idx % DEPARTMENTS.length];
      const year = ((Math.floor(idx / DEPARTMENTS.length)) % 4) + 1;
      const seq = 100 + Math.floor(idx / (DEPARTMENTS.length * 4));
      const seqStr = String(seq % 900 + 100).padStart(3, '0');
      const roll = `2451-${yearToAdmission[year]}-${dept.rollCode}-${seqStr}`;

      if (!usedRolls.has(roll)) {
        usedRolls.add(roll);
        const f = FIRST_NAMES[(idx * 7) % FIRST_NAMES.length];
        const l = LAST_NAMES[(idx * 11 + year) % LAST_NAMES.length];
        const fullName = `${f} ${l}`;
        const email = `${f.toLowerCase()}.${l.toLowerCase()}.${dept.code.toLowerCase()}${seq}@mvsr.edu.in`;
        const trust = 88 + Math.floor(deterministicRand(idx) * 12); // 88..99
        const borrows = Math.floor(deterministicRand(idx + 3) * 15);
        const lends = Math.floor(deterministicRand(idx + 9) * 12);
        const isVerified = idx % 25 === 0 ? 0 : 1; // ~96% verified
        // Spread realistically across MVSR campus (~700m x 700m)
        const lat = 17.2980 + deterministicRand(idx + 17) * 0.0062;
        const lng = 78.5290 + deterministicRand(idx + 29) * 0.0062;

        insert.run(
          roll,
          fullName,
          email,
          dept.code,
          year,
          trust,
          borrows,
          lends,
          isVerified,
          Number(lat.toFixed(6)),
          Number(lng.toFixed(6)),
          nowIso
        );
        current++;
      }
      idx++;
    }

    db.exec('COMMIT;');
  } catch (err) {
    db.exec('ROLLBACK;');
    throw err;
  }
}

function seedItemsAndRequests(): void {
  const itemCount = (db.prepare('SELECT COUNT(*) as c FROM items').get() as { c: number }).c;
  const nowIso = new Date().toISOString();

  if (itemCount === 0) {
    const insertItem = db.prepare(`
      INSERT INTO items
      (id, title, description, category, price_per_day, deposit_amount, zero_deposit, distance_meters, trust_score, safe_hub, owner_name, owner_roll_no, owner_department, serial_number, is_available, created_at)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 1, ?)
    `);

    const seedItems = [
      ['CC-101', 'Sony Alpha DSLR Kit', 'Includes 18-55mm lens, 64GB Extreme SD card, and battery charger. Ideal for college tech fest & media club.', 'Cameras', 150, 200, 0, 120, 99, 'Central Library Safe Hub', 'Rohan K. (CSE 3rd Yr)', '2451-23-733-042', 'Computer Science', 'SNY-A6400-8812'],
      ['CC-102', 'Casio Scientific Calc', 'Casio fx-991EX ClassWiz with 552 functions. Permitted for semester exams and lab evaluations.', 'Calculators', 40, 0, 1, 120, 99, 'IT Block Lobby Hub', 'Ananya S. (IT 2nd Yr)', '2451-24-737-018', 'Information Technology', 'CAS-FX991-0941'],
      ['CC-103', 'Raspberry Pi 5 IoT Kit', '8GB RAM model with camera module v3, breadboard, jumpers, and 64GB pre-flashed Raspbian OS.', 'Lab Kits', 120, 150, 0, 190, 98, 'Innovation Lab Desk', 'Karthik V. (ECE 4th Yr)', '2451-22-735-089', 'ECE Department', 'RPI5-8GB-9024'],
      ['CC-104', 'Apple USB-C 70W Adapter', 'Original Apple 70W fast charging power adapter with braided 2m USB-C cable for laptops & tablets.', 'Zero Deposit', 30, 0, 1, 60, 99, 'Student Center Hub', 'Sneha M. (IT 3rd Yr)', '2451-23-737-055', 'Information Technology', 'APL-70W-6621'],
      ['CC-105', 'Arduino Sensor Mega Kit', 'Complete 37 sensor modules including ultrasonic, DHT22, gyro, OLED display, and relay boards.', 'Lab Kits', 80, 50, 0, 140, 97, 'Central Library Safe Hub', 'Vikram P. (EEE 3rd Yr)', '2451-23-734-031', 'Electrical Engineering', 'ARD-MEGA-4412'],
    ] as const;

    for (const it of seedItems) {
      insertItem.run(...it, nowIso);
    }
  }

  const reqCount = (db.prepare('SELECT COUNT(*) as c FROM item_requests').get() as { c: number }).c;
  if (reqCount === 0) {
    const insertReq = db.prepare(`
      INSERT INTO item_requests
      (id, title, description, category, max_budget_per_day, urgency, requested_by_name, requested_by_roll_no, preferred_safe_hub, status, created_at)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
    `);
    insertReq.run(
      'REQ-MVSR-901',
      'iPhone 17 Pro Max',
      'Need for 1 day for iOS performance testing and camera benchmark project.',
      'Smartphones',
      250,
      'Urgent (Today)',
      'Jindam Abhinay',
      '2451-24-735-070',
      'Central Library Safe Hub',
      'OPEN',
      nowIso
    );
    insertReq.run(
      'REQ-MVSR-902',
      'TI-Nspire CX II CAS Calculator',
      'Required for advanced numerical method exam evaluation.',
      'Calculators',
      60,
      'Within 2 Days',
      'Pooja R. (ECE 3rd Yr)',
      '2451-23-735-021',
      'IT Block Lobby Hub',
      'OFFER_RECEIVED',
      nowIso
    );

    db.prepare(`
      INSERT INTO item_offers
      (id, request_id, offered_by_name, offered_by_roll_no, offered_by_trust_score, price_per_day, item_notes, safe_hub, created_at)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
    `).run(
      'OFFER-101',
      'REQ-MVSR-902',
      'Siddharth M. (CSE 3rd Yr)',
      '2451-23-733-108',
      99,
      50,
      'I have TI-Nspire CX II with full battery and manual.',
      'IT Block Lobby Hub',
      nowIso
    );
  }
}
