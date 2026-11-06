import { Router, Request, Response } from 'express';
import crypto from 'crypto';

const router = Router();
const HMAC_SECRET = process.env.HMAC_SECRET || 'CAMPUS_COLEND_MVSR_HMAC_SECRET_2451_24_737_110';

const SAFE_HUBS = [
  { id: 'HUB-LIB', name: 'Central Library Safe Hub', lat: 17.3005, lng: 78.5320, radius: 75 },
  { id: 'HUB-IT', name: 'IT Block Lobby Hub', lat: 17.3012, lng: 78.5325, radius: 75 },
  { id: 'HUB-INNOV', name: 'Innovation Lab Desk', lat: 17.3008, lng: 78.5315, radius: 75 },
  { id: 'HUB-STUDENT', name: 'Student Center Hub', lat: 17.3018, lng: 78.5322, radius: 75 },
];

function calculateHaversine(lat1: number, lon1: number, lat2: number, lon2: number): number {
  const R = 6371000; // meters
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

// POST /api/handshake/generate-token
router.post('/generate-token', (req: Request, res: Response) => {
  const { rentalId, itemId, role } = req.body;
  const now = Math.floor(Date.now() / 1000);
  const timeBucket = Math.floor(now / 60);
  const secondsRemaining = 60 - (now % 60);

  const payload = {
    p: 'CAMPUS_COLEND_V1',
    rid: rentalId,
    iid: itemId,
    role: role || 'LENDER',
    tb: timeBucket,
    ts: now,
    net: 'MVSR_NETWORK_VERIFIED',
  };

  const payloadStr = JSON.stringify(payload);
  const hmac = crypto.createHmac('sha256', HMAC_SECRET);
  hmac.update(`${payloadStr}:${timeBucket}`);
  const rawToken = hmac.digest('hex');
  const shortCode = rawToken.substring(0, 10).toUpperCase();

  return res.json({
    token: shortCode,
    rawToken,
    timeBucket,
    secondsRemaining,
    payload,
  });
});

// POST /api/handshake/verify-token
router.post('/verify-token', (req: Request, res: Response) => {
  const { token, payload } = req.body;
  if (!token || !payload) {
    return res.status(400).json({ error: 'token and payload are required' });
  }

  const now = Math.floor(Date.now() / 1000);
  const currentBucket = Math.floor(now / 60);
  const payloadStr = typeof payload === 'string' ? payload : JSON.stringify(payload);

  for (const bucket of [currentBucket, currentBucket - 1]) {
    const hmac = crypto.createHmac('sha256', HMAC_SECRET);
    hmac.update(`${payloadStr}:${bucket}`);
    const digest = hmac.digest('hex').toUpperCase();

    if (digest.startsWith(token.toUpperCase())) {
      return res.json({
        valid: true,
        message: 'Handshake token verified successfully within 60s window.',
        verifiedAt: new Date().toISOString(),
      });
    }
  }

  return res.status(400).json({
    valid: false,
    error: 'Token expired or signature invalid.',
  });
});

// POST /api/handshake/verify-safe-hub
router.post('/verify-safe-hub', (req: Request, res: Response) => {
  const { userLat, userLng, hubId } = req.body;

  if (userLat === undefined || userLng === undefined) {
    return res.status(400).json({ error: 'userLat and userLng are required' });
  }

  const targetHub = SAFE_HUBS.find((h) => h.id === hubId) || SAFE_HUBS[0];
  const distance = calculateHaversine(userLat, userLng, targetHub.lat, targetHub.lng);
  const isWithin = distance <= targetHub.radius;

  return res.json({
    safeHub: targetHub.name,
    distanceMeters: Math.round(distance * 10) / 10,
    maxAllowedRadius: targetHub.radius,
    isWithinSafeHub: isWithin,
    status: isWithin ? 'VERIFIED_IN_SAFE_ZONE' : 'OUT_OF_BOUNDS',
  });
});

// POST /api/handshake/condition-audit
router.post('/condition-audit', (req: Request, res: Response) => {
  const { itemId, serialNumber, inspectionNotes } = req.body;
  const ts = Math.floor(Date.now() / 1000);
  const hash = crypto
    .createHash('sha256')
    .update(`CONDITION_AUDIT::${itemId}::${serialNumber}::${inspectionNotes}::${ts}`)
    .digest('hex')
    .substring(0, 16)
    .toUpperCase();

  return res.json({
    conditionHash: hash,
    itemId,
    serialNumber,
    timestamp: ts,
    status: 'INSPECTION_LOCKED',
  });
});

export default router;
