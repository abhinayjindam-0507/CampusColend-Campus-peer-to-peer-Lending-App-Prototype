import { Router, Request, Response } from 'express';
import crypto from 'crypto';
import { calculateHaversine, db } from '../db';

const router = Router();
const DEMO_HMAC_SECRET = 'CAMPUS_COLEND_MVSR_HMAC_SECRET_2451_24_735_070';
const envHmacSecret = process.env.HMAC_SECRET?.trim();

if (process.env.NODE_ENV === 'production' && (!envHmacSecret || envHmacSecret === 'CHANGE_ME_TO_A_STRONG_RANDOM_SECRET')) {
  throw new Error('HMAC_SECRET environment variable must be set to a strong secret in production.');
}
if (!envHmacSecret) {
  console.warn('[CampusColend Security] Using demo HMAC_SECRET for local development. Set HMAC_SECRET in .env before deploying.');
}
const HMAC_SECRET = envHmacSecret || DEMO_HMAC_SECRET;

function canonicalSigningString(
  rentalId: string,
  itemId: string,
  role: string,
  timeBucket: number
): string {
  return `CAMPUS_COLEND_V1|${rentalId}|${itemId}|${role}|${timeBucket}|MVSR_NETWORK_VERIFIED`;
}

function signBucket(
  rentalId: string,
  itemId: string,
  role: string,
  timeBucket: number
): string {
  return crypto
    .createHmac('sha256', HMAC_SECRET)
    .update(canonicalSigningString(rentalId, itemId, role, timeBucket))
    .digest('hex');
}

function safeCompareHexPrefix(expectedHex: string, candidate: string): boolean {
  const a = Buffer.from(expectedHex.slice(0, 10).toUpperCase(), 'utf8');
  const b = Buffer.from(candidate.slice(0, 10).toUpperCase(), 'utf8');
  if (a.length !== b.length) return false;
  return crypto.timingSafeEqual(a, b);
}

// POST /api/handshake/generate-token
router.post('/generate-token', (req: Request, res: Response) => {
  const { rentalId, itemId, role } = req.body ?? {};
  if (!rentalId || !itemId) {
    return res.status(400).json({ error: 'rentalId and itemId are required.' });
  }

  const peerRole = typeof role === 'string' && role.trim() ? role.trim().toUpperCase() : 'LENDER';
  const now = Math.floor(Date.now() / 1000);
  const timeBucket = Math.floor(now / 60);
  const secondsRemaining = 60 - (now % 60);

  const rawToken = signBucket(String(rentalId), String(itemId), peerRole, timeBucket);
  const shortCode = rawToken.substring(0, 10).toUpperCase();

  const payload = {
    p: 'CAMPUS_COLEND_V1',
    rid: String(rentalId),
    iid: String(itemId),
    role: peerRole,
    tb: timeBucket,
    ts: now,
    net: 'MVSR_NETWORK_VERIFIED',
    sig: shortCode,
  };

  return res.json({
    token: shortCode,
    rawToken,
    timeBucket,
    secondsRemaining,
    payload,
  });
});

// POST /api/handshake/verify-token - Strictly validates payload signature + 60s window (±1 bucket)
router.post('/verify-token', (req: Request, res: Response) => {
  const { token, payload, expectedItemId } = req.body ?? {};
  let parsed: Record<string, unknown>;

  try {
    parsed = typeof payload === 'string' ? JSON.parse(payload) : payload;
  } catch {
    return res.status(400).json({ valid: false, error: 'Malformed QR payload JSON.' });
  }

  if (!parsed || typeof parsed !== 'object') {
    return res.status(400).json({ valid: false, error: 'payload is required.' });
  }

  const rid = String(parsed.rid || '');
  const iid = String(parsed.iid || '');
  const role = String(parsed.role || '');
  const tb = Number(parsed.tb);
  const sig = String(token || parsed.sig || '').toUpperCase();

  if (parsed.p !== 'CAMPUS_COLEND_V1' || !rid || !iid || !role || !Number.isInteger(tb) || sig.length < 10) {
    return res.status(400).json({ valid: false, error: 'Incomplete or unrecognized handshake token.' });
  }

  if (expectedItemId && iid !== String(expectedItemId)) {
    return res.status(400).json({ valid: false, error: `Item mismatch: expected ${expectedItemId}, got ${iid}.` });
  }

  const currentBucket = Math.floor(Date.now() / 1000 / 60);
  if (Math.abs(currentBucket - tb) > 1) {
    return res.status(400).json({ valid: false, error: 'Token expired (> 60s window).' });
  }

  const expectedHex = signBucket(rid, iid, role, tb);
  if (!safeCompareHexPrefix(expectedHex, sig)) {
    return res.status(401).json({ valid: false, error: 'Invalid HMAC signature — possible tampering.' });
  }

  return res.json({
    valid: true,
    rentalId: rid,
    itemId: iid,
    role,
    message: 'Handshake token verified successfully within 60s window.',
    verifiedAt: new Date().toISOString(),
  });
});

// POST /api/handshake/verify-safe-hub
router.post('/verify-safe-hub', (req: Request, res: Response) => {
  const { userLat, userLng, hubId } = req.body ?? {};
  const lat = Number(userLat);
  const lng = Number(userLng);

  if (!Number.isFinite(lat) || !Number.isFinite(lng)) {
    return res.status(400).json({ error: 'Valid numeric userLat and userLng are required.' });
  }

  const hubs = db.prepare('SELECT * FROM safe_hubs').all() as Array<Record<string, unknown>>;
  let targetHub = hubs[0];
  let minDistance = Infinity;

  if (hubId) {
    const found = hubs.find((h) => h.id === hubId || h.name === hubId);
    if (found) {
      targetHub = found;
      minDistance = calculateHaversine(lat, lng, Number(found.latitude), Number(found.longitude));
    }
  }

  if (!Number.isFinite(minDistance)) {
    for (const h of hubs) {
      const dist = calculateHaversine(lat, lng, Number(h.latitude), Number(h.longitude));
      if (dist < minDistance) {
        minDistance = dist;
        targetHub = h;
      }
    }
  }

  const maxRadius = Number(targetHub.radius_meters);
  const isWithin = minDistance <= maxRadius;

  return res.json({
    hubId: targetHub.id,
    safeHub: targetHub.name,
    distanceMeters: Math.round(minDistance * 10) / 10,
    maxAllowedRadius: maxRadius,
    isWithinSafeHub: isWithin,
    status: isWithin ? 'VERIFIED_IN_SAFE_ZONE' : 'OUT_OF_BOUNDS',
  });
});

// POST /api/handshake/condition-audit
router.post('/condition-audit', (req: Request, res: Response) => {
  const { itemId, serialNumber, inspectionNotes, photoDigests } = req.body ?? {};
  const ts = Math.floor(Date.now() / 1000);
  const digestPart = Array.isArray(photoDigests) && photoDigests.length > 0
    ? photoDigests.join(',')
    : 'NO_PHOTO';
  const count = Array.isArray(photoDigests) ? photoDigests.length : 0;

  const hash = crypto
    .createHash('sha256')
    .update(`CONDITION_AUDIT::${itemId}::${serialNumber}::${inspectionNotes || ''}::${count}::${digestPart}::${ts}`)
    .digest('hex')
    .substring(0, 16)
    .toUpperCase();

  return res.json({
    conditionHash: hash,
    itemId,
    serialNumber,
    photoCount: count,
    timestamp: ts,
    status: 'INSPECTION_LOCKED',
  });
});

// POST /api/handshake/complete - Persists rental + locks escrow atomically
router.post('/complete', (req: Request, res: Response) => {
  const {
    rentalId,
    itemId,
    itemTitle,
    borrowerName,
    borrowerRollNo,
    lenderName,
    lenderRollNo,
    dailyRate,
    depositLocked,
    conditionHash,
    safeHubName,
    photoCount,
    durationMinutes,
  } = req.body ?? {};

  if (!itemId || !itemTitle) {
    return res.status(400).json({ error: 'itemId and itemTitle are required.' });
  }

  const rid = (typeof rentalId === 'string' && rentalId.trim())
    ? rentalId.trim()
    : `RENT-${Date.now().toString().slice(-6)}`;
  const upiTxnId = `UPI-MVSR-${Date.now().toString().slice(-6)}`;
  const startTime = new Date().toISOString();
  const deposit = Math.max(0, Number(depositLocked) || 0);
  const bRoll = borrowerRollNo || '2451-24-735-070';

  db.exec('BEGIN TRANSACTION;');
  try {
    db.prepare(
      `INSERT OR REPLACE INTO rentals
       (rental_id, item_id, item_title, borrower_name, borrower_roll_no, lender_name, lender_roll_no, status, start_time, duration_minutes, daily_rate, deposit_locked, condition_hash, safe_hub_name, upi_txn_id, photo_count)
       VALUES (?, ?, ?, ?, ?, ?, ?, 'ACTIVE_CUSTODY', ?, ?, ?, ?, ?, ?, ?, ?)`
    ).run(
      rid,
      String(itemId),
      String(itemTitle),
      borrowerName || 'Jindam Abhinay',
      bRoll,
      lenderName || 'Verified Peer',
      lenderRollNo || '2451-23-733-042',
      startTime,
      Math.max(15, Number(durationMinutes) || 252),
      Math.max(0, Number(dailyRate) || 0),
      deposit,
      conditionHash || 'PENDING',
      safeHubName || 'Central Library Safe Hub',
      upiTxnId,
      Math.max(0, Number(photoCount) || 0)
    );

    db.prepare(
      `INSERT OR REPLACE INTO escrow_ledger
       (rental_id, borrower_roll_no, amount, status, upi_txn_id, locked_at)
       VALUES (?, ?, ?, 'LOCKED', ?, ?)`
    ).run(rid, bRoll, deposit, upiTxnId, startTime);

    db.prepare('UPDATE members SET total_borrows = total_borrows + 1 WHERE roll_number = ?').run(bRoll);
    if (lenderRollNo) {
      db.prepare('UPDATE members SET total_lends = total_lends + 1 WHERE roll_number = ?').run(String(lenderRollNo));
    }

    db.exec('COMMIT;');
  } catch (err) {
    db.exec('ROLLBACK;');
    throw err;
  }

  return res.status(201).json({
    status: 'ACTIVE_CUSTODY',
    rentalId: rid,
    upiTxnId,
    startTime,
    depositLocked: deposit,
  });
});

export default router;
