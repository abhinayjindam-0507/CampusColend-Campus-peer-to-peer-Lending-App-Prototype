import { Router, Request, Response } from 'express';

const router = Router();

interface Item {
  id: string;
  title: string;
  description: string;
  category: string;
  pricePerDay: number;
  depositAmount: number;
  zeroDeposit: boolean;
  distance: string;
  distanceMeters: number;
  trustScore: number;
  safeHub: string;
  ownerName: string;
  ownerRollNo: string;
  serialNumber: string;
}

const mockItems: Item[] = [
  {
    id: 'CC-101',
    title: 'Sony Alpha DSLR Kit',
    description: 'Includes 18-55mm lens, 64GB Extreme SD card, and battery charger.',
    category: 'Cameras',
    pricePerDay: 150,
    depositAmount: 200,
    zeroDeposit: false,
    distance: '120m away',
    distanceMeters: 120,
    trustScore: 99,
    safeHub: 'Central Library Safe Hub',
    ownerName: 'Rohan K. (CSE 3rd Yr)',
    ownerRollNo: '2451-23-733-042',
    serialNumber: 'SNY-A6400-8812',
  },
  {
    id: 'CC-102',
    title: 'Casio Scientific Calc',
    description: 'Casio fx-991EX ClassWiz with 552 functions.',
    category: 'Calculators',
    pricePerDay: 40,
    depositAmount: 0,
    zeroDeposit: true,
    distance: '120m away',
    distanceMeters: 120,
    trustScore: 99,
    safeHub: 'IT Block Lobby Hub',
    ownerName: 'Ananya S. (IT 2nd Yr)',
    ownerRollNo: '2451-24-737-018',
    serialNumber: 'CAS-FX991-0941',
  },
  {
    id: 'CC-103',
    title: 'Raspberry Pi 5 IoT Kit',
    description: '8GB RAM model with camera module v3, breadboard, jumpers, and Raspbian OS.',
    category: 'Lab Kits',
    pricePerDay: 120,
    depositAmount: 150,
    zeroDeposit: false,
    distance: '190m away',
    distanceMeters: 190,
    trustScore: 98,
    safeHub: 'Innovation Lab Desk',
    ownerName: 'Karthik V. (ECE 4th Yr)',
    ownerRollNo: '2451-22-735-089',
    serialNumber: 'RPI5-8GB-9024',
  },
  {
    id: 'CC-104',
    title: 'Apple USB-C 70W Adapter',
    description: 'Original Apple 70W fast charging power adapter with braided 2m cable.',
    category: 'Zero Deposit',
    pricePerDay: 30,
    depositAmount: 0,
    zeroDeposit: true,
    distance: '60m away',
    distanceMeters: 60,
    trustScore: 99,
    safeHub: 'Student Center Hub',
    ownerName: 'Sneha M. (IT 3rd Yr)',
    ownerRollNo: '2451-23-737-055',
    serialNumber: 'APL-70W-6621',
  },
];

// GET /api/items - discovery feed with optional category and search
router.get('/', (req: Request, res: Response) => {
  const { category, search } = req.query;

  let results = [...mockItems];

  if (category && typeof category === 'string' && category !== 'All') {
    if (category === 'Zero Deposit') {
      results = results.filter((item) => item.zeroDeposit);
    } else {
      results = results.filter((item) => item.category.toLowerCase() === category.toLowerCase());
    }
  }

  if (search && typeof search === 'string') {
    const q = search.toLowerCase();
    results = results.filter(
      (item) => item.title.toLowerCase().includes(q) || item.description.toLowerCase().includes(q)
    );
  }

  return res.json({
    total: results.length,
    items: results,
  });
});

// POST /api/items/urgent-sos - 500m "Need It Now" Urgent Broadcast
router.post('/urgent-sos', (req: Request, res: Response) => {
  const { itemRequirement, userLatitude, userLongitude } = req.body;

  if (!itemRequirement) {
    return res.status(400).json({ error: 'itemRequirement is required' });
  }

  return res.json({
    status: 'BROADCAST_SENT',
    radiusMeters: 500,
    peersNotified: 47,
    nearbyLocations: ['IT Block', 'Central Library', 'Cafeteria'],
    message: `Urgent SOS broadcast for "${itemRequirement}" dispatched to verified MVSR peers within 500m.`,
    timestamp: new Date().toISOString(),
  });
});

export default router;
