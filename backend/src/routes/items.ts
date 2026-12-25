import { Router, Request, Response } from 'express';
import { calculateHaversine, db } from '../db';

const router = Router();

function formatItem(row: Record<string, unknown>) {
  const dist = Number(row.distance_meters ?? 120);
  return {
    id: row.id,
    title: row.title,
    description: row.description,
    category: row.category,
    pricePerDay: Number(row.price_per_day),
    depositAmount: Number(row.deposit_amount),
    zeroDeposit: row.zero_deposit === 1,
    distance: `${Math.round(dist)}m away`,
    distanceMeters: dist,
    trustScore: Number(row.trust_score),
    safeHub: row.safe_hub,
    ownerName: row.owner_name,
    ownerRollNo: row.owner_roll_no,
    ownerDepartment: row.owner_department,
    serialNumber: row.serial_number,
    isAvailable: row.is_available === 1,
  };
}

// GET /api/items - discovery feed with pagination, category and search
router.get('/', (req: Request, res: Response) => {
  const category = typeof req.query.category === 'string' ? req.query.category.trim() : '';
  const search = typeof req.query.search === 'string' ? req.query.search.trim() : '';
  const page = Math.max(1, Number(req.query.page) || 1);
  const limit = Math.min(100, Math.max(1, Number(req.query.limit) || 50));
  const offset = (page - 1) * limit;

  const where: string[] = ['is_available = 1'];
  const params: Array<string | number> = [];

  if (category && category !== 'All') {
    if (category === 'Zero Deposit') {
      where.push('zero_deposit = 1');
    } else {
      where.push('LOWER(category) = LOWER(?)');
      params.push(category);
    }
  }
  if (search) {
    where.push('(LOWER(title) LIKE LOWER(?) OR LOWER(description) LIKE LOWER(?) OR LOWER(category) LIKE LOWER(?))');
    const pat = `%${search}%`;
    params.push(pat, pat, pat);
  }

  const clause = `WHERE ${where.join(' AND ')}`;
  const total = Number(
    (db.prepare(`SELECT COUNT(*) as c FROM items ${clause}`).get(...params) as { c: number }).c
  );
  const rows = db
    .prepare(`SELECT * FROM items ${clause} ORDER BY created_at DESC LIMIT ? OFFSET ?`)
    .all(...params, limit, offset);

  return res.json({
    total,
    page,
    limit,
    items: rows.map(formatItem),
  });
});

// POST /api/items - Create a new campus gear listing
router.post('/', (req: Request, res: Response) => {
  const {
    title,
    description,
    category,
    pricePerDay,
    depositAmount,
    zeroDeposit,
    safeHub,
    ownerName,
    ownerRollNo,
    ownerDepartment,
  } = req.body ?? {};

  if (!title || typeof title !== 'string' || !title.trim()) {
    return res.status(400).json({ error: 'Item title is required.' });
  }

  const id = `CC-${Date.now().toString().slice(-6)}`;
  const serialNumber = `MVSR-DEV-${Date.now().toString().slice(-6)}`;
  const isZero = Boolean(zeroDeposit);
  const price = Math.max(0, Number(pricePerDay) || 50);
  const deposit = isZero ? 0 : Math.max(0, Number(depositAmount) || 0);
  const createdAt = new Date().toISOString();

  db.prepare(
    `INSERT INTO items
     (id, title, description, category, price_per_day, deposit_amount, zero_deposit, distance_meters, trust_score, safe_hub, owner_name, owner_roll_no, owner_department, serial_number, is_available, created_at)
     VALUES (?, ?, ?, ?, ?, ?, ?, 45, 99, ?, ?, ?, ?, ?, 1, ?)`
  ).run(
    id,
    title.trim(),
    (typeof description === 'string' && description.trim()) ? description.trim() : 'Verified academic equipment available on MVSR CampusColend.',
    (typeof category === 'string' && category.trim()) ? category.trim() : 'Calculators',
    price,
    deposit,
    isZero ? 1 : 0,
    (typeof safeHub === 'string' && safeHub.trim()) ? safeHub.trim() : 'Central Library Safe Hub',
    (typeof ownerName === 'string' && ownerName.trim()) ? ownerName.trim() : 'Jindam Abhinay (ECE 3rd Yr)',
    (typeof ownerRollNo === 'string' && ownerRollNo.trim()) ? ownerRollNo.trim() : '2451-24-735-070',
    (typeof ownerDepartment === 'string' && ownerDepartment.trim()) ? ownerDepartment.trim() : 'ECE Department',
    serialNumber,
    createdAt
  );

  const created = db.prepare('SELECT * FROM items WHERE id = ?').get(id)!;
  return res.status(201).json({
    status: 'ITEM_LISTED',
    item: formatItem(created),
  });
});

// GET /api/items/requests - Fetch active campus item requests + offers
router.get('/requests', (_req: Request, res: Response) => {
  const reqRows = db
    .prepare('SELECT * FROM item_requests ORDER BY created_at DESC')
    .all() as Array<Record<string, unknown>>;
  const offerRows = db
    .prepare('SELECT * FROM item_offers ORDER BY created_at ASC')
    .all() as Array<Record<string, unknown>>;

  const offersByReq = new Map<string, Array<Record<string, unknown>>>();
  for (const o of offerRows) {
    const rid = String(o.request_id);
    if (!offersByReq.has(rid)) offersByReq.set(rid, []);
    offersByReq.get(rid)!.push({
      id: o.id,
      requestId: rid,
      offeredByName: o.offered_by_name,
      offeredByRollNo: o.offered_by_roll_no,
      offeredByTrustScore: Number(o.offered_by_trust_score),
      pricePerDay: Number(o.price_per_day),
      itemNotes: o.item_notes,
      safeHub: o.safe_hub,
      createdAt: o.created_at,
    });
  }

  const requests = reqRows.map((r) => ({
    id: r.id,
    title: r.title,
    description: r.description,
    category: r.category,
    maxBudgetPerDay: Number(r.max_budget_per_day),
    urgency: r.urgency,
    requestedByName: r.requested_by_name,
    requestedByRollNo: r.requested_by_roll_no,
    preferredSafeHub: r.preferred_safe_hub,
    status: r.status,
    createdAt: r.created_at,
    offers: offersByReq.get(String(r.id)) || [],
  }));

  return res.json({
    total: requests.length,
    requests,
  });
});

// POST /api/items/requests - Raise a new item request
router.post('/requests', (req: Request, res: Response) => {
  const {
    title,
    description,
    category,
    maxBudgetPerDay,
    urgency,
    preferredSafeHub,
    requestedByName,
    requestedByRollNo,
  } = req.body ?? {};

  if (!title || typeof title !== 'string' || !title.trim()) {
    return res.status(400).json({ error: 'Item title is required.' });
  }

  const id = `REQ-MVSR-${Date.now().toString().slice(-6)}`;
  const createdAt = new Date().toISOString();

  db.prepare(
    `INSERT INTO item_requests
     (id, title, description, category, max_budget_per_day, urgency, requested_by_name, requested_by_roll_no, preferred_safe_hub, status, created_at)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, 'OPEN', ?)`
  ).run(
    id,
    title.trim(),
    (typeof description === 'string' && description.trim()) ? description.trim() : 'Requested item for campus project',
    (typeof category === 'string' && category.trim()) ? category.trim() : 'Smartphones',
    Math.max(0, Number(maxBudgetPerDay) || 150),
    (typeof urgency === 'string' && urgency.trim()) ? urgency.trim() : 'Urgent (Today)',
    (typeof requestedByName === 'string' && requestedByName.trim()) ? requestedByName.trim() : 'Jindam Abhinay',
    (typeof requestedByRollNo === 'string' && requestedByRollNo.trim()) ? requestedByRollNo.trim() : '2451-24-735-070',
    (typeof preferredSafeHub === 'string' && preferredSafeHub.trim()) ? preferredSafeHub.trim() : 'Central Library Safe Hub',
    createdAt
  );

  return res.status(201).json({
    status: 'REQUEST_BROADCASTED',
    request: {
      id,
      title: title.trim(),
      description: description || 'Requested item for campus project',
      category: category || 'Smartphones',
      maxBudgetPerDay: Number(maxBudgetPerDay) || 150,
      urgency: urgency || 'Urgent (Today)',
      requestedByName: requestedByName || 'Jindam Abhinay',
      requestedByRollNo: requestedByRollNo || '2451-24-735-070',
      preferredSafeHub: preferredSafeHub || 'Central Library Safe Hub',
      status: 'OPEN',
      createdAt,
      offers: [],
    },
    message: `Request for "${title.trim()}" posted to MVSR campus peer network.`,
  });
});

// POST /api/items/requests/:id/offers - Campus peer responds with an offer
router.post('/requests/:id/offers', (req: Request, res: Response) => {
  const { id } = req.params;
  const { pricePerDay, itemNotes, safeHub, offeredByName, offeredByRollNo, offeredByTrustScore } = req.body ?? {};

  const target = db
    .prepare('SELECT * FROM item_requests WHERE id = ?')
    .get(String(id)) as Record<string, unknown> | undefined;
  if (!target) {
    return res.status(404).json({ error: 'Request not found.' });
  }

  const offerId = `OFFER-${Date.now().toString().slice(-6)}`;
  const createdAt = new Date().toISOString();

  db.prepare(
    `INSERT INTO item_offers
     (id, request_id, offered_by_name, offered_by_roll_no, offered_by_trust_score, price_per_day, item_notes, safe_hub, created_at)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)`
  ).run(
    offerId,
    String(id),
    offeredByName || 'Siddharth M. (CSE 3rd Yr)',
    offeredByRollNo || '2451-23-733-108',
    Number(offeredByTrustScore) || 99,
    Math.max(0, Number(pricePerDay) || Number(target.max_budget_per_day)),
    itemNotes || 'I have this item available in top condition.',
    safeHub || String(target.preferred_safe_hub),
    createdAt
  );

  db.prepare("UPDATE item_requests SET status = 'OFFER_RECEIVED' WHERE id = ?").run(String(id));

  return res.status(201).json({
    status: 'OFFER_SUBMITTED',
    offer: {
      id: offerId,
      requestId: String(id),
      offeredByName: offeredByName || 'Siddharth M. (CSE 3rd Yr)',
      offeredByRollNo: offeredByRollNo || '2451-23-733-108',
      offeredByTrustScore: Number(offeredByTrustScore) || 99,
      pricePerDay: Math.max(0, Number(pricePerDay) || Number(target.max_budget_per_day)),
      itemNotes: itemNotes || 'I have this item available in top condition.',
      safeHub: safeHub || String(target.preferred_safe_hub),
      createdAt,
    },
    message: `Offer sent to ${target.requested_by_name} for "${target.title}".`,
  });
});

// POST /api/items/urgent-sos - Real Haversine 500m scan across all verified members (up to 5,000)
router.post('/urgent-sos', (req: Request, res: Response) => {
  const { itemRequirement, latitude, longitude, requesterRollNo, radiusMeters } = req.body ?? {};

  if (!itemRequirement || typeof itemRequirement !== 'string' || !itemRequirement.trim()) {
    return res.status(400).json({ error: 'itemRequirement is required.' });
  }

  const lat = Number(latitude);
  const lng = Number(longitude);
  const hasCoords = Number.isFinite(lat) && Number.isFinite(lng);
  const originLat = hasCoords ? lat : 17.30058;
  const originLng = hasCoords ? lng : 78.53205;
  const radius = Math.min(2000, Math.max(50, Number(radiusMeters) || 500));

  const verifiedPeers = db
    .prepare('SELECT roll_number, full_name, department, latitude, longitude FROM members WHERE is_verified = 1')
    .all() as Array<{ roll_number: string; full_name: string; department: string; latitude: number; longitude: number }>;

  let matchedCount = 0;
  const deptHits = new Map<string, number>();

  for (const peer of verifiedPeers) {
    const dist = calculateHaversine(originLat, originLng, peer.latitude, peer.longitude);
    if (dist <= radius) {
      matchedCount++;
      deptHits.set(peer.department, (deptHits.get(peer.department) || 0) + 1);
    }
  }

  const alertId = `SOS-${Date.now().toString().slice(-6)}`;
  const createdAt = new Date().toISOString();

  db.prepare(
    `INSERT INTO sos_alerts
     (id, item_requirement, requester_roll_no, latitude, longitude, radius_meters, peers_notified, created_at)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?)`
  ).run(
    alertId,
    itemRequirement.trim(),
    typeof requesterRollNo === 'string' ? requesterRollNo : null,
    originLat,
    originLng,
    radius,
    matchedCount,
    createdAt
  );

  return res.status(201).json({
    id: alertId,
    status: 'BROADCAST_SENT',
    radiusMeters: radius,
    usedLiveCoords: hasCoords,
    totalMembersScanned: verifiedPeers.length,
    peersNotified: matchedCount,
    departmentBreakdown: Object.fromEntries(deptHits),
    nearbyLocations: ['Central Library', 'IT Block', 'Innovation Center', 'Student Center'],
    message: `Urgent ${radius}m SOS for "${itemRequirement.trim()}" matched ${matchedCount} verified peers out of ${verifiedPeers.length}.`,
    timestamp: createdAt,
  });
});

// GET /api/items/safe-hubs - Return verified Safe Hubs from DB
router.get('/safe-hubs', (_req: Request, res: Response) => {
  const hubs = db.prepare('SELECT * FROM safe_hubs').all().map((h) => ({
    id: h.id,
    name: h.name,
    building: h.building,
    latitude: Number(h.latitude),
    longitude: Number(h.longitude),
    radiusMeters: Number(h.radius_meters),
    verifiedStaff: h.verified_staff,
  }));
  return res.json({ safeHubs: hubs });
});

export default router;
