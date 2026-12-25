import { Router, Request, Response } from 'express';
import { db, DEPT_NAME_MAP, DEPARTMENTS, MAX_MEMBERS } from '../db';

const router = Router();

// GET /api/members/tree - Aggregated MVSR Campus -> Department -> Year tree (supports 5,000 members)
router.get('/tree', (_req: Request, res: Response) => {
  const totals = db
    .prepare(
      `SELECT COUNT(*) as total,
              SUM(CASE WHEN is_verified = 1 THEN 1 ELSE 0 END) as verified,
              ROUND(AVG(trust_score), 1) as avg_trust
       FROM members`
    )
    .get() as { total: number; verified: number | null; avg_trust: number | null };

  const rows = db
    .prepare(
      `SELECT department, year,
              COUNT(*) as count,
              SUM(CASE WHEN is_verified = 1 THEN 1 ELSE 0 END) as verified_count,
              ROUND(AVG(trust_score), 1) as avg_trust
       FROM members
       GROUP BY department, year
       ORDER BY department ASC, year ASC`
    )
    .all() as Array<{
    department: string;
    year: number;
    count: number;
    verified_count: number;
    avg_trust: number;
  }>;

  const deptMap = new Map<
    string,
    {
      code: string;
      name: string;
      count: number;
      verifiedCount: number;
      trustSum: number;
      years: Array<{ year: number; count: number; verifiedCount: number; avgTrustScore: number }>;
    }
  >();

  for (const d of DEPARTMENTS) {
    deptMap.set(d.code, {
      code: d.code,
      name: d.name,
      count: 0,
      verifiedCount: 0,
      trustSum: 0,
      years: [],
    });
  }

  for (const row of rows) {
    let bucket = deptMap.get(row.department);
    if (!bucket) {
      bucket = {
        code: row.department,
        name: DEPT_NAME_MAP[row.department] || row.department,
        count: 0,
        verifiedCount: 0,
        trustSum: 0,
        years: [],
      };
      deptMap.set(row.department, bucket);
    }
    bucket.count += Number(row.count);
    bucket.verifiedCount += Number(row.verified_count || 0);
    bucket.trustSum += Number(row.avg_trust || 0) * Number(row.count);
    bucket.years.push({
      year: Number(row.year),
      count: Number(row.count),
      verifiedCount: Number(row.verified_count || 0),
      avgTrustScore: Number(row.avg_trust || 0),
    });
  }

  const departments = Array.from(deptMap.values()).map((d) => ({
    code: d.code,
    name: d.name,
    count: d.count,
    verifiedCount: d.verifiedCount,
    avgTrustScore: d.count > 0 ? Math.round((d.trustSum / d.count) * 10) / 10 : 0,
    years: d.years,
  }));

  const totalMembers = Number(totals.total || 0);

  return res.json({
    campusName: 'MVSR Engineering College',
    maxCapacity: MAX_MEMBERS,
    totalMembers,
    verifiedMembers: Number(totals.verified || 0),
    remainingSlots: Math.max(0, MAX_MEMBERS - totalMembers),
    avgTrustScore: Number(totals.avg_trust || 0),
    departments,
  });
});

// GET /api/members - Fast indexed pagination & search over up to 5,000 members
router.get('/', (req: Request, res: Response) => {
  const page = Math.max(1, Number(req.query.page) || 1);
  const limit = Math.min(100, Math.max(1, Number(req.query.limit) || 30));
  const offset = (page - 1) * limit;
  const q = typeof req.query.q === 'string' ? req.query.q.trim() : '';
  const department = typeof req.query.department === 'string' ? req.query.department.trim().toUpperCase() : '';
  const year = req.query.year ? Number(req.query.year) : 0;
  const minTrust = req.query.minTrust ? Number(req.query.minTrust) : 0;

  const where: string[] = [];
  const params: Array<string | number> = [];

  if (q) {
    where.push('(full_name LIKE ? OR roll_number LIKE ? OR email LIKE ?)');
    const pattern = `%${q}%`;
    params.push(pattern, pattern, pattern);
  }
  if (department && department !== 'ALL') {
    where.push('department = ?');
    params.push(department);
  }
  if (year >= 1 && year <= 4) {
    where.push('year = ?');
    params.push(year);
  }
  if (minTrust > 0) {
    where.push('trust_score >= ?');
    params.push(minTrust);
  }

  const whereClause = where.length > 0 ? `WHERE ${where.join(' AND ')}` : '';
  const total = Number(
    (
      db
        .prepare(`SELECT COUNT(*) as c FROM members ${whereClause}`)
        .get(...params) as { c: number }
    ).c
  );

  const items = db
    .prepare(
      `SELECT roll_number as rollNumber,
              full_name as fullName,
              email,
              department,
              year,
              trust_score as trustScore,
              total_borrows as totalBorrows,
              total_lends as totalLends,
              is_verified as isVerified,
              latitude,
              longitude
       FROM members
       ${whereClause}
       ORDER BY trust_score DESC, full_name ASC
       LIMIT ? OFFSET ?`
    )
    .all(...params, limit, offset);

  return res.json({
    members: items.map((m) => ({
      ...m,
      isVerified: m.isVerified === 1,
    })),
    total,
    page,
    limit,
    totalPages: Math.max(1, Math.ceil(total / limit)),
    maxCapacity: MAX_MEMBERS,
  });
});

// GET /api/members/:rollNo
router.get('/:rollNo', (req: Request, res: Response) => {
  const member = db
    .prepare(
      `SELECT roll_number as rollNumber,
              full_name as fullName,
              email,
              department,
              year,
              trust_score as trustScore,
              total_borrows as totalBorrows,
              total_lends as totalLends,
              is_verified as isVerified,
              latitude,
              longitude
       FROM members
       WHERE roll_number = ?`
    )
    .get(String(req.params.rollNo));

  if (!member) {
    return res.status(404).json({ error: 'Member not found.' });
  }

  return res.json({
    ...member,
    isVerified: member.isVerified === 1,
  });
});

export default router;
