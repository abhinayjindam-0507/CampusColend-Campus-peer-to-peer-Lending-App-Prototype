import assert from 'assert';
import http from 'http';
import { app } from './index';

async function req(
  port: number,
  method: string,
  path: string,
  body?: unknown
): Promise<{ status: number; json: Record<string, unknown>; ms: number }> {
  const start = performance.now();
  return new Promise((resolve, reject) => {
    const payload = body ? JSON.stringify(body) : undefined;
    const r = http.request(
      {
        hostname: '127.0.0.1',
        port,
        path,
        method,
        headers: payload
          ? {
              'Content-Type': 'application/json',
              'Content-Length': Buffer.byteLength(payload),
            }
          : undefined,
      },
      (res) => {
        const chunks: Buffer[] = [];
        res.on('data', (c) => chunks.push(c));
        res.on('end', () => {
          const text = Buffer.concat(chunks).toString('utf8');
          resolve({
            status: res.statusCode || 0,
            json: text ? JSON.parse(text) : {},
            ms: Math.round((performance.now() - start) * 10) / 10,
          });
        });
      }
    );
    r.on('error', reject);
    if (payload) r.write(payload);
    r.end();
  });
}

async function run() {
  const server = app.listen(0, '127.0.0.1');
  await new Promise<void>((res) => server.once('listening', () => res()));
  const addr = server.address() as { port: number };
  const port = addr.port;

  try {
    // 1. Health check & 5,000 member verification
    const health = await req(port, 'GET', '/api/health');
    assert.strictEqual(health.status, 200);
    assert.strictEqual(health.json.memberCount, 5000, `Expected 5000 members, got ${health.json.memberCount}`);
    console.log(`PASS /api/health (${health.ms}ms): ${health.json.memberCount}/${health.json.maxCapacity} members`);

    // 2. Tree aggregation over 5,000 members
    const tree = await req(port, 'GET', '/api/members/tree');
    assert.strictEqual(tree.status, 200);
    assert.strictEqual(tree.json.totalMembers, 5000);
    const depts = tree.json.departments as Array<{ code: string; count: number }>;
    assert.strictEqual(depts.length, 8);
    console.log(`PASS /api/members/tree (${tree.ms}ms): ${depts.length} departments, avg trust ${tree.json.avgTrustScore}%`);

    // 3. Paginated search & filter
    const page1 = await req(port, 'GET', '/api/members?page=1&limit=25&department=ECE');
    assert.strictEqual(page1.status, 200);
    assert.strictEqual((page1.json.members as unknown[]).length, 25);
    const searchAbhinay = await req(port, 'GET', '/api/members?q=2451-24-735-070');
    assert.strictEqual(searchAbhinay.status, 200);
    assert.strictEqual((searchAbhinay.json.members as Array<{ fullName: string }>)[0].fullName, 'Jindam Abhinay');
    console.log(`PASS /api/members pagination & search (${page1.ms}ms, ECE total=${page1.json.total})`);

    // 4. Capacity cap enforced on new student registration
    const capRes = await req(port, 'POST', '/api/auth/verify-student', {
      email: 'new.person@mvsr.edu.in',
      rollNumber: '2451-26-799-999',
      fullName: 'Overflow Student',
    });
    assert.strictEqual(capRes.status, 409);
    const loginRes = await req(port, 'POST', '/api/auth/verify-student', {
      email: 'jindam.abhinay@mvsr.edu.in',
      rollNumber: '2451-24-735-070',
    });
    assert.strictEqual(loginRes.status, 200);
    assert.strictEqual(loginRes.json.verified, true);
    console.log(`PASS /api/auth/verify-student (existing OK, overflow blocked at 5000 cap)`);

    // 5. Real Haversine 500m SOS over 5,000 members
    const sos = await req(port, 'POST', '/api/items/urgent-sos', {
      itemRequirement: 'Casio Scientific Calculator',
      latitude: 17.30058,
      longitude: 78.53205,
      radiusMeters: 500,
    });
    assert.strictEqual(sos.status, 201);
    assert.ok(Number(sos.json.peersNotified) > 0, 'Expected matched peers > 0');
    console.log(`PASS /api/items/urgent-sos (${sos.ms}ms): matched ${sos.json.peersNotified}/${sos.json.totalMembersScanned} peers`);

    // 6. HMAC QR generate, valid verify, tampered reject, wrong-item reject
    const gen = await req(port, 'POST', '/api/handshake/generate-token', {
      rentalId: 'RENT-VERIFY-1',
      itemId: 'CC-101',
      role: 'LENDER',
    });
    assert.strictEqual(gen.status, 200);
    const okVerify = await req(port, 'POST', '/api/handshake/verify-token', {
      payload: gen.json.payload,
      token: gen.json.token,
      expectedItemId: 'CC-101',
    });
    assert.strictEqual(okVerify.status, 200);
    assert.strictEqual(okVerify.json.valid, true);
    const badVerify = await req(port, 'POST', '/api/handshake/verify-token', {
      payload: gen.json.payload,
      token: 'DEADBEEF00',
      expectedItemId: 'CC-101',
    });
    assert.strictEqual(badVerify.status, 401);
    const wrongItem = await req(port, 'POST', '/api/handshake/verify-token', {
      payload: gen.json.payload,
      token: gen.json.token,
      expectedItemId: 'CC-999',
    });
    assert.strictEqual(wrongItem.status, 400);
    console.log(`PASS /api/handshake/verify-token (valid OK, tampered 401, wrong-item 400)`);

    // 7. Safe Hub GPS verify
    const inHub = await req(port, 'POST', '/api/handshake/verify-safe-hub', {
      userLat: 17.30058,
      userLng: 78.53205,
      hubId: 'HUB-LIB',
    });
    assert.strictEqual(inHub.json.isWithinSafeHub, true);
    const outHub = await req(port, 'POST', '/api/handshake/verify-safe-hub', {
      userLat: 17.3050,
      userLng: 78.5380,
      hubId: 'HUB-LIB',
    });
    assert.strictEqual(outHub.json.isWithinSafeHub, false);
    console.log(`PASS /api/handshake/verify-safe-hub (inside=${inHub.json.distanceMeters}m, outside=${outHub.json.distanceMeters}m)`);

    // 8. Rental completion + Escrow lock & release
    const complete = await req(port, 'POST', '/api/handshake/complete', {
      rentalId: 'RENT-TEST-E2E',
      itemId: 'CC-101',
      itemTitle: 'Sony Alpha DSLR Kit',
      borrowerRollNo: '2451-24-735-070',
      lenderRollNo: '2451-23-733-042',
      dailyRate: 150,
      depositLocked: 200,
      conditionHash: 'TESTHASH12345678',
      safeHubName: 'Central Library Safe Hub',
      photoCount: 2,
    });
    assert.strictEqual(complete.status, 201);
    const rel = await req(port, 'POST', '/api/escrow/release', { rentalId: 'RENT-TEST-E2E' });
    assert.strictEqual(rel.status, 200);
    assert.strictEqual(rel.json.status, 'ESCROW_RELEASED');
    console.log(`PASS /api/handshake/complete + /api/escrow/release (₹${rel.json.refundAmount} released)`);

    console.log('ALL BACKEND CHECKS PASSED!');
  } finally {
    server.close();
  }
}

run().catch((err) => {
  console.error('VERIFY FAILED:', err);
  process.exit(1);
});
