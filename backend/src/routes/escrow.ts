import { Router, Request, Response } from 'express';

const router = Router();

interface EscrowRecord {
  rentalId: string;
  borrowerRollNo: string;
  amount: number;
  status: 'LOCKED' | 'RELEASED' | 'FORFEITED';
  upiTxnId: string;
  lockedAt: string;
  releasedAt?: string;
}

const escrowLedger: Map<string, EscrowRecord> = new Map();

// POST /api/escrow/lock
router.post('/lock', (req: Request, res: Response) => {
  const { rentalId, borrowerRollNo, amount } = req.body;

  if (!rentalId || amount === undefined) {
    return res.status(400).json({ error: 'rentalId and amount are required' });
  }

  const upiTxnId = `UPI-MVSR-${Date.now().toString().slice(-6)}`;
  const record: EscrowRecord = {
    rentalId,
    borrowerRollNo: borrowerRollNo || '2451-24-737-110',
    amount: Number(amount),
    status: 'LOCKED',
    upiTxnId,
    lockedAt: new Date().toISOString(),
  };

  escrowLedger.set(rentalId, record);

  return res.json({
    status: 'ESCROW_LOCKED',
    record,
    message: `₹${amount} security deposit successfully locked in CampusColend smart escrow.`,
  });
});

// POST /api/escrow/release
router.post('/release', (req: Request, res: Response) => {
  const { rentalId } = req.body;

  const record = escrowLedger.get(rentalId);
  if (!record) {
    return res.status(404).json({ error: 'Rental escrow record not found' });
  }

  record.status = 'RELEASED';
  record.releasedAt = new Date().toISOString();

  return res.json({
    status: 'ESCROW_RELEASED',
    refundAmount: record.amount,
    upiRefundTxnId: `UPI-REFUND-${Date.now().toString().slice(-6)}`,
    record,
    message: `Security deposit of ₹${record.amount} released instantly to student borrower UPI account.`,
  });
});

export default router;
