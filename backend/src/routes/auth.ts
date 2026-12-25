import { Router, Request, Response } from 'express';
import crypto from 'crypto';
import { db, MAX_MEMBERS } from '../db';

const router = Router();

// Validate MVSR Institutional Domain & Roll Number and register/update member (capped at MAX_MEMBERS)
router.post('/verify-student', (req: Request, res: Response) => {
  const { email, rollNumber, fullName, department, year } = req.body ?? {};

  if (!email || !rollNumber || typeof email !== 'string' || typeof rollNumber !== 'string') {
    return res.status(400).json({ error: 'Email and rollNumber are required.' });
  }

  const normalizedEmail = email.trim().toLowerCase();
  const normalizedRoll = rollNumber.trim();

  const isValidDomain =
    normalizedEmail.endsWith('@mvsr.edu.in') ||
    normalizedEmail.endsWith('@mvsrec.edu.in');

  const rollRegex = /^2451-\d{2}-\d{3}-\d{3}$/;
  const isValidRoll = rollRegex.test(normalizedRoll);

  if (!isValidDomain) {
    return res.status(403).json({
      verified: false,
      error: 'Access restricted: Only verified @mvsr.edu.in or @mvsrec.edu.in institutional accounts are permitted.',
    });
  }

  if (!isValidRoll) {
    return res.status(400).json({
      verified: false,
      error: 'Invalid student roll number format. Expected 2451-XX-XXX-XXX.',
    });
  }

  const existing = db
    .prepare('SELECT * FROM members WHERE roll_number = ?')
    .get(normalizedRoll) as Record<string, unknown> | undefined;

  if (!existing) {
    const total = Number(
      (db.prepare('SELECT COUNT(*) as c FROM members').get() as { c: number }).c
    );
    if (total >= MAX_MEMBERS) {
      return res.status(409).json({
        verified: false,
        error: `Campus network capacity reached (${MAX_MEMBERS} verified members). Please contact admin to expand capacity.`,
      });
    }

    const safeName = (typeof fullName === 'string' && fullName.trim()) ? fullName.trim() : 'MVSR Student';
    const safeDept = (typeof department === 'string' && department.trim()) ? department.trim().toUpperCase() : 'ECE';
    const safeYear = Math.min(4, Math.max(1, Number(year) || 3));

    db.prepare(
      `INSERT INTO members
       (roll_number, full_name, email, department, year, trust_score, total_borrows, total_lends, is_verified, latitude, longitude, created_at)
       VALUES (?, ?, ?, ?, ?, 95, 0, 0, 1, 17.30058, 78.53205, ?)`
    ).run(normalizedRoll, safeName, normalizedEmail, safeDept, safeYear, new Date().toISOString());
  }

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
              is_verified as isVerified
       FROM members
       WHERE roll_number = ?`
    )
    .get(normalizedRoll) as Record<string, unknown>;

  const sessionToken = crypto
    .createHash('sha256')
    .update(`${normalizedRoll}:${normalizedEmail}:${Date.now()}`)
    .digest('hex')
    .slice(0, 32);

  return res.json({
    verified: true,
    sessionToken,
    user: {
      fullName: member.fullName,
      rollNumber: member.rollNumber,
      email: member.email,
      department: member.department,
      year: member.year,
      institutionalNetwork: 'MVSR Campus Network Verified',
      trustScore: member.trustScore,
      totalBorrows: member.totalBorrows,
      totalLends: member.totalLends,
    },
    message: existing
      ? 'Welcome back! Institutional identity verified.'
      : 'New member registered and verified in MVSR Campus Network.',
  });
});

export default router;
