import { Router, Request, Response } from 'express';
import { db } from '../db';

const router = Router();

// GET /api/escrow/active/list - List currently active rentals
router.get('/active/list', (_req: Request, res: Response) => {
  const rows = db
    .prepare("SELECT * FROM rentals WHERE status = 'ACTIVE_CUSTODY' ORDER BY start_time DESC")
    .all();
  return res.json({ total: rows.length, rentals: rows });
});

// GET /api/escrow/:rentalId - Fetch escrow record
router.get('/:rentalId', (req: Request, res: Response) => {
  const row = db
    .prepare('SELECT * FROM escrow_ledger WHERE rental_id = ?')
    .get(String(req.params.rentalId));
  if (!row) {
    return res.status(404).json({ error: 'Rental escrow record not found.' });
  }
  return res.json({ record: row });
});

// POST /api/escrow/lock
router.post('/lock', (req: Request, res: Response) => {
  const { rentalId, borrowerRollNo, amount } = req.body ?? {};

  if (!rentalId || amount === undefined) {
    return res.status(400).json({ error: 'rentalId and amount are required.' });
  }

  const amt = Math.max(0, Number(amount));
  const upiTxnId = `UPI-MVSR-${Date.now().toString().slice(-6)}`;
  const lockedAt = new Date().toISOString();
  const bRoll = typeof borrowerRollNo === 'string' && borrowerRollNo.trim()
    ? borrowerRollNo.trim()
    : '2451-24-735-070';

  db.prepare(
    `INSERT OR REPLACE INTO escrow_ledger
     (rental_id, borrower_roll_no, amount, status, upi_txn_id, locked_at)
     VALUES (?, ?, ?, 'LOCKED', ?, ?)`
  ).run(String(rentalId), bRoll, amt, upiTxnId, lockedAt);

  return res.json({
    status: 'ESCROW_LOCKED',
    record: {
      rentalId: String(rentalId),
      borrowerRollNo: bRoll,
      amount: amt,
      status: 'LOCKED',
      upiTxnId,
      lockedAt,
    },
    message: `₹${amt} security deposit locked in CampusColend escrow.`,
  });
});

// POST /api/escrow/release - Atomically release escrow & mark rental completed
router.post('/release', (req: Request, res: Response) => {
  const { rentalId } = req.body ?? {};
  if (!rentalId) {
    return res.status(400).json({ error: 'rentalId is required.' });
  }

  const record = db
    .prepare('SELECT * FROM escrow_ledger WHERE rental_id = ?')
    .get(String(rentalId)) as Record<string, unknown> | undefined;

  if (!record) {
    return res.status(404).json({ error: 'Rental escrow record not found.' });
  }

  const releasedAt = new Date().toISOString();
  const upiRefundTxnId = `UPI-REFUND-${Date.now().toString().slice(-6)}`;

  db.exec('BEGIN TRANSACTION;');
  try {
    db.prepare(
      `UPDATE escrow_ledger
       SET status = 'RELEASED', upi_refund_txn_id = ?, released_at = ?
       WHERE rental_id = ?`
    ).run(upiRefundTxnId, releasedAt, String(rentalId));

    db.prepare(
      `UPDATE rentals SET status = 'COMPLETED', returned_at = ? WHERE rental_id = ?`
    ).run(releasedAt, String(rentalId));

    db.exec('COMMIT;');
  } catch (err) {
    db.exec('ROLLBACK;');
    throw err;
  }

  const amount = Number(record.amount || 0);
  return res.json({
    status: 'ESCROW_RELEASED',
    refundAmount: amount,
    upiRefundTxnId,
    record: {
      rentalId: String(rentalId),
      borrowerRollNo: record.borrower_roll_no,
      amount,
      status: 'RELEASED',
      upiTxnId: record.upi_txn_id,
      upiRefundTxnId,
      lockedAt: record.locked_at,
      releasedAt,
    },
    message: `Security deposit of ₹${amount} released instantly to student borrower UPI account.`,
  });
});

export default router;
