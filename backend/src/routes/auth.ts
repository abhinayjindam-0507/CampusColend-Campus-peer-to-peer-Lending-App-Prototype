import { Router, Request, Response } from 'express';

const router = Router();

// Validate MVSR Institutional Domain & Roll Number
router.post('/verify-student', (req: Request, res: Response) => {
  const { email, rollNumber, fullName, department } = req.body;

  if (!email || !rollNumber) {
    return res.status(400).json({ error: 'Email and rollNumber are required.' });
  }

  const isValidDomain = email.trim().toLowerCase().endsWith('@mvsr.edu.in') || 
                        email.trim().toLowerCase().endsWith('@mvsrec.edu.in');

  const rollRegex = /^2451-\d{2}-\d{3}-\d{3}$/;
  const isValidRoll = rollRegex.test(rollNumber.trim());

  if (!isValidDomain) {
    return res.status(403).json({
      verified: false,
      error: 'Access restricted: Only verified @mvsr.edu.in institutional accounts are permitted.',
    });
  }

  if (!isValidRoll) {
    return res.status(400).json({
      verified: false,
      error: 'Invalid student roll number format. Expected 2451-XX-XXX-XXX.',
    });
  }

  return res.json({
    verified: true,
    user: {
      fullName: fullName || 'M. Anishka',
      rollNumber: rollNumber.trim(),
      email: email.trim().toLowerCase(),
      department: department || 'ECE',
      institutionalNetwork: 'MVSR Campus Network Verified',
      trustScore: 99,
    },
    message: 'Institutional identity successfully verified. Micro-trust tier unlocked.',
  });
});

export default router;
