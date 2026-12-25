import express, { Request, Response, NextFunction } from 'express';
import cors from 'cors';
import dotenv from 'dotenv';
import { db, initDatabase, MAX_MEMBERS } from './db';
import authRoutes from './routes/auth';
import membersRoutes from './routes/members';
import itemsRoutes from './routes/items';
import handshakeRoutes from './routes/handshake';
import escrowRoutes from './routes/escrow';

dotenv.config();
initDatabase();

const app = express();
const PORT = Number(process.env.PORT || 4000);
const HOST = process.env.HOST || '0.0.0.0';

// Basic security headers for real-life deployment
app.use((_req: Request, res: Response, next: NextFunction) => {
  res.setHeader('X-Content-Type-Options', 'nosniff');
  res.setHeader('X-Frame-Options', 'DENY');
  res.setHeader('Referrer-Policy', 'strict-origin-when-cross-origin');
  next();
});

const allowedOrigins = process.env.CORS_ORIGINS
  ? process.env.CORS_ORIGINS.split(',').map((o) => o.trim())
  : true;

app.use(cors({ origin: allowedOrigins }));
app.use(express.json({ limit: '2mb' }));

// Lightweight sliding-window rate limiter (180 req/min per IP)
const rateBuckets = new Map<string, { count: number; resetAt: number }>();
app.use((req: Request, res: Response, next: NextFunction) => {
  const now = Date.now();
  const key = req.ip || 'unknown';
  let entry = rateBuckets.get(key);
  if (!entry || now > entry.resetAt) {
    entry = { count: 0, resetAt: now + 60_000 };
    rateBuckets.set(key, entry);
  }
  entry.count++;
  if (entry.count > 300) {
    return res.status(429).json({ error: 'Too many requests. Please slow down and try again.' });
  }
  next();
});

// API Routes
app.use('/api/auth', authRoutes);
app.use('/api/members', membersRoutes);
app.use('/api/items', itemsRoutes);
app.use('/api/handshake', handshakeRoutes);
app.use('/api/escrow', escrowRoutes);

// Health check endpoint
app.get('/api/health', (_req: Request, res: Response) => {
  const memberCount = Number(
    (db.prepare('SELECT COUNT(*) as c FROM members').get() as { c: number }).c
  );
  const itemCount = Number(
    (db.prepare('SELECT COUNT(*) as c FROM items').get() as { c: number }).c
  );
  const hubCount = Number(
    (db.prepare('SELECT COUNT(*) as c FROM safe_hubs').get() as { c: number }).c
  );
  const activeRentals = Number(
    (db.prepare("SELECT COUNT(*) as c FROM rentals WHERE status = 'ACTIVE_CUSTODY'").get() as { c: number }).c
  );

  res.json({
    project: 'CampusColend — Micro-Trust P2P Network',
    developer: 'Jindam Abhinay (Roll No: 2451-24-735-070)',
    network: 'MVSR Campus Network Verified',
    status: 'ONLINE',
    storage: 'SQLite WAL (Persistent, PostGIS schema ready for cloud)',
    memberCount,
    maxCapacity: MAX_MEMBERS,
    itemCount,
    safeHubsActive: hubCount,
    activeRentals,
    geofenceMaxRadiusMeters: 75,
    timestamp: new Date().toISOString(),
  });
});

// Global error handler
app.use((err: Error, _req: Request, res: Response, _next: NextFunction) => {
  console.error('[CampusColend Error]', err.message);
  res.status(500).json({ error: 'Internal server error.' });
});

export { app };

if (require.main === module) {
  app.listen(PORT, HOST, () => {
    const memberCount = Number(
      (db.prepare('SELECT COUNT(*) as c FROM members').get() as { c: number }).c
    );
    console.log(`[CampusColend Backend] Listening on http://${HOST}:${PORT}`);
    console.log(`[CampusColend Backend] Developer: Jindam Abhinay | Roll No: 2451-24-735-070`);
    console.log(`[CampusColend Backend] Members ready: ${memberCount} / ${MAX_MEMBERS} verified slots`);
  });
}
