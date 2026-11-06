import express from 'express';
import cors from 'cors';
import authRoutes from './routes/auth';
import itemsRoutes from './routes/items';
import handshakeRoutes from './routes/handshake';
import escrowRoutes from './routes/escrow';

const app = express();
const PORT = process.env.PORT || 4000;

app.use(cors());
app.use(express.json());

// API Routes
app.use('/api/auth', authRoutes);
app.use('/api/items', itemsRoutes);
app.use('/api/handshake', handshakeRoutes);
app.use('/api/escrow', escrowRoutes);

// Health check endpoint
app.get('/api/health', (req, res) => {
  res.json({
    project: 'CampusColend — Micro-Trust P2P Network',
    developer: 'M. Anishka (Roll No: 2451-24-737-110)',
    network: 'MVSR Campus Network Verified',
    status: 'ONLINE',
    safeHubsActive: 4,
    geofenceMaxRadiusMeters: 75,
    timestamp: new Date().toISOString(),
  });
});

app.listen(PORT, () => {
  console.log(`[CampusColend Backend] Server running on http://localhost:${PORT}`);
  console.log(`[CampusColend Backend] Developer: M. Anishka | Roll No: 2451-24-737-110`);
  console.log(`[CampusColend Backend] Institutional Network: MVSR Verified`);
});
