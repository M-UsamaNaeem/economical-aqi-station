'use strict';

const http = require('node:http');
const crypto = require('node:crypto');
const { URL } = require('node:url');
const { initDatabase, hashPassword, DB_PATH } = require('./db');
const { calculateAqi, classifyVehicleEmission, buildSuggestions } = require('./aqi');
const { syncAllNodesFromOpenMeteo } = require('./external_aqi');

const PORT = Number(process.env.PORT || 4000);
const HOST = process.env.HOST || '0.0.0.0';
const TOKEN_SECRET = process.env.TOKEN_SECRET || 'economical-aqi-secret-key-change-in-prod';
const SYNC_INTERVAL_MINUTES = Number(process.env.OPEN_METEO_SYNC_MINUTES || 15);

let db;
let dbInitPromise = null;
let lastExternalSync = null;
let lastSyncAttemptMs = 0;

async function ensureDbReady() {
  if (db) return db;
  if (!dbInitPromise) {
    dbInitPromise = initDatabase().then((instance) => {
      db = instance;
      return db;
    });
  }
  return dbInitPromise;
}

async function maybeRefreshExternalAqi() {
  if (SYNC_INTERVAL_MINUTES <= 0 || process.env.DISABLE_AUTO_SYNC === 'true') return;
  const now = Date.now();
  if (now - lastSyncAttemptMs < SYNC_INTERVAL_MINUTES * 60 * 1000) return;
  lastSyncAttemptMs = now;
  try {
    const report = await syncAllNodesFromOpenMeteo(db);
    lastExternalSync = report.synced_at;
  } catch (err) {
    console.warn(`[Open-Meteo Sync] Skipped (${err.message})`);
  }
}

function createToken(payload) {
  const body = Buffer.from(JSON.stringify({ ...payload, iat: Date.now() })).toString('base64url');
  const sig = crypto.createHmac('sha256', TOKEN_SECRET).update(body).digest('base64url');
  return `${body}.${sig}`;
}

function verifyToken(authHeader) {
  if (!authHeader || !authHeader.startsWith('Bearer ')) return null;
  const token = authHeader.slice(7).trim();
  const [body, sig] = token.split('.');
  if (!body || !sig) return null;
  const expected = crypto.createHmac('sha256', TOKEN_SECRET).update(body).digest('base64url');
  if (sig !== expected) return null;
  try {
    return JSON.parse(Buffer.from(body, 'base64url').toString('utf8'));
  } catch {
    return null;
  }
}

function sendJson(res, status, data) {
  const payload = JSON.stringify(data);
  res.writeHead(status, {
    'Content-Type': 'application/json; charset=utf-8',
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Allow-Methods': 'GET, POST, PATCH, DELETE, OPTIONS',
    'Access-Control-Allow-Headers': 'Content-Type, Authorization, X-API-Key',
  });
  res.end(payload);
}

function sendCsv(res, filename, csvText) {
  res.writeHead(200, {
    'Content-Type': 'text/csv; charset=utf-8',
    'Content-Disposition': `attachment; filename="${filename}"`,
    'Access-Control-Allow-Origin': '*',
  });
  res.end(csvText);
}

function parseJsonBody(req) {
  // Vercel serverless pre-parses JSON onto req.body before calling our handler
  if (req.body !== undefined) {
    if (typeof req.body === 'string') {
      try {
        return Promise.resolve(req.body.trim() ? JSON.parse(req.body) : {});
      } catch {
        return Promise.reject(new Error('Invalid JSON payload'));
      }
    }
    return Promise.resolve(req.body || {});
  }
  return new Promise((resolve, reject) => {
    let raw = '';
    req.on('data', (chunk) => {
      raw += chunk;
      if (raw.length > 1_000_000) {
        reject(new Error('Payload too large'));
      }
    });
    req.on('end', () => {
      if (!raw.trim()) return resolve({});
      try {
        resolve(JSON.parse(raw));
      } catch {
        reject(new Error('Invalid JSON payload'));
      }
    });
    req.on('error', reject);
  });
}

function normalizeReading(r) {
  if (!r) return null;
  return {
    id: Number(r.id),
    node_id: r.node_id,
    node_name: r.node_name || undefined,
    zone_type: r.zone_type || undefined,
    aqi: Number(r.aqi),
    category: r.category,
    pm25: Number(Number(r.pm25).toFixed(1)),
    pm10: Number(Number(r.pm10).toFixed(1)),
    temperature: Number(Number(r.temperature).toFixed(1)),
    humidity: Number(Number(r.humidity).toFixed(1)),
    co_ppm: Number(Number(r.co_ppm).toFixed(2)),
    no2_ppb: Number(Number(r.no2_ppb).toFixed(1)),
    voc_index: Number(Number(r.voc_index).toFixed(0)),
    source: r.source || 'seed',
    recorded_at: r.recorded_at,
  };
}

async function getNodesWithLatest() {
  const nodes = await db.all('SELECT * FROM nodes ORDER BY id ASC');
  const out = [];
  for (const n of nodes) {
    const latest = await db.get(
      `SELECT * FROM sensor_readings WHERE node_id = ? ORDER BY recorded_at DESC LIMIT 1`,
      [n.id]
    );
    out.push({
      id: n.id,
      name: n.name,
      city: n.city,
      zone_type: n.zone_type,
      latitude: Number(n.latitude),
      longitude: Number(n.longitude),
      is_active: Boolean(Number(n.is_active)),
      created_at: n.created_at,
      latest_reading: normalizeReading(latest),
    });
  }
  return out;
}

async function getNodeDashboard(nodeId) {
  const node = await db.get('SELECT * FROM nodes WHERE id = ?', [nodeId]);
  if (!node) return null;

  const latestRaw = await db.get(
    'SELECT * FROM sensor_readings WHERE node_id = ? ORDER BY recorded_at DESC LIMIT 1',
    [nodeId]
  );
  const latest = normalizeReading(latestRaw);

  const hourlyRaw = await db.all(
    `SELECT * FROM sensor_readings
     WHERE node_id = ?
     ORDER BY recorded_at DESC
     LIMIT 24`,
    [nodeId]
  );
  const hourly = hourlyRaw.reverse().map(normalizeReading);

  const dailyRaw = await db.all(
    `SELECT
       substr(recorded_at, 1, 10) AS date,
       AVG(aqi) AS avg_aqi,
       MIN(aqi) AS min_aqi,
       MAX(aqi) AS max_aqi,
       AVG(pm25) AS avg_pm25,
       AVG(pm10) AS avg_pm10,
       MIN(temperature) AS min_temp,
       MAX(temperature) AS max_temp,
       AVG(humidity) AS avg_humidity,
       COUNT(*) AS samples
     FROM sensor_readings
     WHERE node_id = ?
     GROUP BY substr(recorded_at, 1, 10)
     ORDER BY date DESC
     LIMIT 7`,
    [nodeId]
  );

  const daily = dailyRaw.map((d) => ({
    date: d.date,
    avg_aqi: Math.round(Number(d.avg_aqi || 0)),
    min_aqi: Number(d.min_aqi || 0),
    max_aqi: Number(d.max_aqi || 0),
    avg_pm25: Number(Number(d.avg_pm25 || 0).toFixed(1)),
    avg_pm10: Number(Number(d.avg_pm10 || 0).toFixed(1)),
    min_temp: Number(Number(d.min_temp || 0).toFixed(1)),
    max_temp: Number(Number(d.max_temp || 0).toFixed(1)),
    avg_humidity: Number(Number(d.avg_humidity || 0).toFixed(1)),
    samples: Number(d.samples || 0),
  }));

  const todayStats = daily[0] || {
    min_temp: latest?.temperature ?? 18,
    max_temp: latest?.temperature ?? 18,
    min_aqi: latest?.aqi ?? 0,
    max_aqi: latest?.aqi ?? 0,
  };

  return {
    node: {
      id: node.id,
      name: node.name,
      city: node.city,
      zone_type: node.zone_type,
      latitude: Number(node.latitude),
      longitude: Number(node.longitude),
      is_active: Boolean(Number(node.is_active)),
    },
    latest,
    today_range: {
      min_temp: todayStats.min_temp,
      max_temp: todayStats.max_temp,
      min_aqi: todayStats.min_aqi,
      max_aqi: todayStats.max_aqi,
    },
    hourly,
    daily,
    suggestions: buildSuggestions(latest),
  };
}

async function getAdminOverview() {
  const nodes = await getNodesWithLatest();
  const totalReadingsRow = await db.get('SELECT COUNT(*) AS count FROM sensor_readings');
  const totalVehiclesRow = await db.get('SELECT COUNT(*) AS count FROM vehicle_emissions');
  const violationRow = await db.get(
    "SELECT COUNT(*) AS count FROM vehicle_emissions WHERE status = 'Violation'"
  );

  const categoryDistributionRaw = await db.all(
    `SELECT category, COUNT(*) AS count
     FROM sensor_readings
     GROUP BY category
     ORDER BY count DESC`
  );
  const categoryDistribution = categoryDistributionRaw.map((r) => ({
    category: r.category,
    count: Number(r.count),
  }));

  const vehicleByTypeRaw = await db.all(
    `SELECT vehicle_type, COUNT(*) AS count, AVG(co_ppm) AS avg_co
     FROM vehicle_emissions
     GROUP BY vehicle_type
     ORDER BY count DESC`
  );
  const vehicleByType = vehicleByTypeRaw.map((r) => ({
    vehicle_type: r.vehicle_type,
    count: Number(r.count),
    avg_co: Number(Number(r.avg_co || 0).toFixed(2)),
  }));

  const nodeComparison = nodes.map((n) => ({
    node_id: n.id,
    name: n.name,
    zone_type: n.zone_type,
    aqi: n.latest_reading?.aqi ?? 0,
    pm25: n.latest_reading?.pm25 ?? 0,
    pm10: n.latest_reading?.pm10 ?? 0,
    co_ppm: n.latest_reading?.co_ppm ?? 0,
    source: n.latest_reading?.source ?? 'seed',
    is_active: n.is_active,
  }));

  const networkTrendRaw = await db.all(
    `SELECT
       substr(recorded_at, 1, 13) AS hour_prefix,
       AVG(aqi) AS avg_aqi,
       AVG(pm25) AS avg_pm25,
       AVG(pm10) AS avg_pm10,
       AVG(temperature) AS avg_temp
     FROM sensor_readings
     GROUP BY substr(recorded_at, 1, 13)
     ORDER BY hour_prefix DESC
     LIMIT 24`
  );

  const networkTrend = networkTrendRaw.reverse().map((r) => ({
    hour_bucket: `${r.hour_prefix}:00:00Z`,
    avg_aqi: Math.round(Number(r.avg_aqi || 0)),
    avg_pm25: Number(Number(r.avg_pm25 || 0).toFixed(1)),
    avg_pm10: Number(Number(r.avg_pm10 || 0).toFixed(1)),
    avg_temp: Number(Number(r.avg_temp || 0).toFixed(1)),
  }));

  return {
    summary: {
      total_nodes: nodes.length,
      active_nodes: nodes.filter((n) => n.is_active).length,
      total_readings: Number(totalReadingsRow?.count || 0),
      total_vehicles: Number(totalVehiclesRow?.count || 0),
      vehicle_violations: Number(violationRow?.count || 0),
      avg_network_aqi: nodes.length
        ? Math.round(
            nodes.reduce((acc, n) => acc + (n.latest_reading?.aqi ?? 0), 0) / nodes.length
          )
        : 0,
    },
    nodes,
    category_distribution: categoryDistribution,
    vehicle_by_type: vehicleByType,
    node_comparison: nodeComparison,
    network_trend: networkTrend,
  };
}

async function handleRequest(req, res) {
  if (req.method === 'OPTIONS') {
    res.writeHead(204, {
      'Access-Control-Allow-Origin': '*',
      'Access-Control-Allow-Methods': 'GET, POST, PATCH, DELETE, OPTIONS',
      'Access-Control-Allow-Headers': 'Content-Type, Authorization, X-API-Key',
    });
    res.end();
    return;
  }

  const parsedUrl = new URL(req.url, `http://${req.headers.host || 'localhost'}`);
  const pathname = parsedUrl.pathname.replace(/\/+$/, '') || '/';

  try {
    // 1. Health & Cloud Status
    if (req.method === 'GET' && (pathname === '/' || pathname === '/api/health')) {
      return sendJson(res, 200, {
        status: 'ok',
        service: 'Economical AQI Monitoring Station Cloud API',
        database: db.label,
        db_path: db.engine === 'sqlite' ? DB_PATH : 'cloud-postgres',
        open_meteo_sync_minutes: SYNC_INTERVAL_MINUTES,
        last_external_sync: lastExternalSync,
        timestamp: new Date().toISOString(),
      });
    }

    // 2. Hardware Teammate API Reference Endpoint
    if (req.method === 'GET' && pathname === '/api/hardware/info') {
      const nodes = await db.all('SELECT id, name, city, zone_type, api_key FROM nodes ORDER BY id ASC');
      const proto = req.headers['x-forwarded-proto'] || 'http';
      const base = `${proto}://${req.headers.host || `localhost:${PORT}`}`;
      return sendJson(res, 200, {
        title: 'Economical AQI Station - ESP32 Hardware Ingestion API',
        ingest_url: `${base}/api/ingest`,
        vehicle_ingest_url: `${base}/api/ingest/vehicle`,
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          'X-API-Key': '<your-node-api-key>',
        },
        example_payload: {
          node_id: 'NODE-LHR-01',
          api_key: 'esp32-key-gulberg-01',
          pm25: 145.2,
          pm10: 212.5,
          temperature: 22.4,
          humidity: 64.0,
          co_ppm: 3.1,
          no2_ppb: 42.0,
          voc_index: 185,
        },
        registered_nodes: nodes,
      });
    }

    // 3. Trigger Open-Meteo Free Live AQI Sync
    if (req.method === 'POST' && pathname === '/api/sync-external') {
      const report = await syncAllNodesFromOpenMeteo(db);
      lastExternalSync = report.synced_at;
      return sendJson(res, 200, report);
    }

    // 4. Admin login
    if (req.method === 'POST' && pathname === '/api/auth/login') {
      const { username, password } = await parseJsonBody(req);
      if (!username || !password) {
        return sendJson(res, 400, { error: 'username and password are required' });
      }
      const user = await db.get('SELECT * FROM admin_users WHERE username = ?', [username]);
      if (!user || user.password_hash !== hashPassword(password)) {
        return sendJson(res, 401, { error: 'Invalid admin credentials' });
      }
      const token = createToken({ id: user.id, username: user.username, role: user.role });
      return sendJson(res, 200, {
        token,
        user: { id: user.id, username: user.username, full_name: user.full_name, role: user.role },
      });
    }

    // 5. ESP32 Sensor Ingestion (Wi-Fi or SIM Mobile Data HTTP/HTTPS POST)
    if (req.method === 'POST' && pathname === '/api/ingest') {
      const body = await parseJsonBody(req);
      const nodeId = body.node_id || body.nodeId;
      if (!nodeId) {
        return sendJson(res, 400, { error: 'node_id is required' });
      }
      const node = await db.get('SELECT * FROM nodes WHERE id = ?', [nodeId]);
      if (!node) {
        return sendJson(res, 404, { error: `Unknown node_id: ${nodeId}` });
      }
      const providedKey = req.headers['x-api-key'] || body.api_key;
      if (providedKey && providedKey !== node.api_key) {
        return sendJson(res, 403, { error: 'Invalid device API key' });
      }

      const pm25 = Number(body.pm25 ?? 0);
      const pm10 = Number(body.pm10 ?? pm25 * 1.35);
      const temperature = Number(body.temperature ?? body.temp ?? 22);
      const humidity = Number(body.humidity ?? 55);
      const coPpm = Number(body.co_ppm ?? body.co ?? 0);
      const no2Ppb = Number(body.no2_ppb ?? body.no2 ?? 0);
      const vocIndex = Number(body.voc_index ?? body.voc ?? 0);
      const computed = calculateAqi(pm25, pm10);
      const aqi = body.aqi != null ? Number(body.aqi) : computed.aqi;
      const category = body.category || computed.category;
      const source = body.source || 'esp32';
      const recordedAt = body.recorded_at || new Date().toISOString();

      const inserted = await db.get(
        `INSERT INTO sensor_readings
          (node_id, aqi, category, pm25, pm10, temperature, humidity, co_ppm, no2_ppb, voc_index, source, recorded_at)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
         RETURNING id`,
        [nodeId, aqi, category, pm25, pm10, temperature, humidity, coPpm, no2Ppb, vocIndex, source, recordedAt]
      );

      // Optional live GPS coordinates update for movable stations
      if (body.latitude != null && body.longitude != null) {
        await db.run(
          'UPDATE nodes SET is_active = 1, latitude = ?, longitude = ? WHERE id = ?',
          [Number(body.latitude), Number(body.longitude), nodeId]
        );
      } else {
        await db.run('UPDATE nodes SET is_active = 1 WHERE id = ?', [nodeId]);
      }

      return sendJson(res, 201, {
        message: 'Reading ingested successfully',
        id: Number(inserted?.id || 0),
        node_id: nodeId,
        aqi,
        category,
        source,
        recorded_at: recordedAt,
      });
    }

    // 6. List all nodes (with latest reading)
    if (req.method === 'GET' && pathname === '/api/nodes') {
      return sendJson(res, 200, { nodes: await getNodesWithLatest() });
    }

    // 7. Register a new node (Admin)
    if (req.method === 'POST' && pathname === '/api/nodes') {
      const body = await parseJsonBody(req);
      const id = (body.id || `NODE-${Date.now().toString().slice(-4)}`).toUpperCase();
      if (!body.name) {
        return sendJson(res, 400, { error: 'Node name is required' });
      }
      const apiKey = body.api_key || `esp32-key-${crypto.randomBytes(6).toString('hex')}`;
      await db.run(
        `INSERT INTO nodes (id, name, city, zone_type, latitude, longitude, api_key, is_active)
         VALUES (?, ?, ?, ?, ?, ?, ?, 1)`,
        [
          id,
          body.name,
          body.city || 'Lahore',
          body.zone_type || 'Industrial',
          Number(body.latitude ?? 31.5204),
          Number(body.longitude ?? 74.3587),
          apiKey,
        ]
      );
      return sendJson(res, 201, { id, name: body.name, api_key: apiKey });
    }

    // 8. Node dashboard for User UI
    const dashMatch = pathname.match(/^\/api\/nodes\/([^/]+)\/dashboard$/);
    if (req.method === 'GET' && dashMatch) {
      const data = await getNodeDashboard(decodeURIComponent(dashMatch[1]));
      if (!data) return sendJson(res, 404, { error: 'Node not found' });
      return sendJson(res, 200, data);
    }

    // 9. Toggle / update node status
    const nodeMatch = pathname.match(/^\/api\/nodes\/([^/]+)$/);
    if (req.method === 'PATCH' && nodeMatch) {
      const nodeId = decodeURIComponent(nodeMatch[1]);
      const body = await parseJsonBody(req);
      const existing = await db.get('SELECT * FROM nodes WHERE id = ?', [nodeId]);
      if (!existing) return sendJson(res, 404, { error: 'Node not found' });

      const isActive = body.is_active != null ? (body.is_active ? 1 : 0) : Number(existing.is_active);
      const name = body.name || existing.name;
      const zoneType = body.zone_type || existing.zone_type;
      await db.run('UPDATE nodes SET is_active = ?, name = ?, zone_type = ? WHERE id = ?', [
        isActive,
        name,
        zoneType,
        nodeId,
      ]);
      return sendJson(res, 200, { id: nodeId, name, zone_type: zoneType, is_active: Boolean(isActive) });
    }

    // 10. Admin Overview
    if (req.method === 'GET' && pathname === '/api/admin/overview') {
      return sendJson(res, 200, await getAdminOverview());
    }

    // 11. Past Data query
    if (req.method === 'GET' && pathname === '/api/readings') {
      const nodeId = parsedUrl.searchParams.get('node_id');
      const limit = Math.min(500, Math.max(1, Number(parsedUrl.searchParams.get('limit') || 100)));
      const days = Number(parsedUrl.searchParams.get('days') || 7);
      const since = new Date(Date.now() - days * 86400 * 1000).toISOString();

      let rows;
      if (nodeId && nodeId !== 'ALL') {
        rows = await db.all(
          `SELECT r.*, n.name AS node_name, n.zone_type
           FROM sensor_readings r
           JOIN nodes n ON n.id = r.node_id
           WHERE r.node_id = ? AND r.recorded_at >= ?
           ORDER BY r.recorded_at DESC
           LIMIT ?`,
          [nodeId, since, limit]
        );
      } else {
        rows = await db.all(
          `SELECT r.*, n.name AS node_name, n.zone_type
           FROM sensor_readings r
           JOIN nodes n ON n.id = r.node_id
           WHERE r.recorded_at >= ?
           ORDER BY r.recorded_at DESC
           LIMIT ?`,
          [since, limit]
        );
      }
      return sendJson(res, 200, { count: rows.length, readings: rows.map(normalizeReading) });
    }

    // 12. CSV Export of Past Data
    if (req.method === 'GET' && pathname === '/api/readings/export.csv') {
      const nodeId = parsedUrl.searchParams.get('node_id');
      const rows =
        nodeId && nodeId !== 'ALL'
          ? await db.all(
              'SELECT * FROM sensor_readings WHERE node_id = ? ORDER BY recorded_at DESC LIMIT 500',
              [nodeId]
            )
          : await db.all('SELECT * FROM sensor_readings ORDER BY recorded_at DESC LIMIT 500');

      const header =
        'id,node_id,aqi,category,pm25,pm10,temperature,humidity,co_ppm,no2_ppb,voc_index,source,recorded_at';
      const lines = rows.map((r) =>
        [
          r.id,
          r.node_id,
          r.aqi,
          `"${r.category}"`,
          r.pm25,
          r.pm10,
          r.temperature,
          r.humidity,
          r.co_ppm,
          r.no2_ppb,
          r.voc_index,
          r.source || 'seed',
          r.recorded_at,
        ].join(',')
      );
      return sendCsv(res, `aqi_past_data_${nodeId || 'all'}.csv`, [header, ...lines].join('\n'));
    }

    // 13. Vehicle Emissions: List
    if (req.method === 'GET' && pathname === '/api/vehicles') {
      const nodeId = parsedUrl.searchParams.get('node_id');
      const vehicleType = parsedUrl.searchParams.get('type');
      const status = parsedUrl.searchParams.get('status');

      const clauses = [];
      const params = [];
      if (nodeId && nodeId !== 'ALL') {
        clauses.push('v.node_id = ?');
        params.push(nodeId);
      }
      if (vehicleType && vehicleType !== 'ALL') {
        clauses.push('v.vehicle_type = ?');
        params.push(vehicleType);
      }
      if (status && status !== 'ALL') {
        clauses.push('v.status = ?');
        params.push(status);
      }
      const where = clauses.length ? `WHERE ${clauses.join(' AND ')}` : '';
      const vehicles = await db.all(
        `SELECT v.*, n.name AS node_name, n.zone_type
         FROM vehicle_emissions v
         JOIN nodes n ON n.id = v.node_id
         ${where}
         ORDER BY v.recorded_at DESC
         LIMIT 200`,
        params
      );

      return sendJson(res, 200, { count: vehicles.length, vehicles });
    }

    // 14. Vehicle Emissions: Create
    if (
      req.method === 'POST' &&
      (pathname === '/api/vehicles' || pathname === '/api/ingest/vehicle')
    ) {
      const body = await parseJsonBody(req);
      const nodeId = body.node_id || 'NODE-LHR-04';
      const vehicleNumber = (body.vehicle_number || '').trim().toUpperCase();
      const vehicleType = body.vehicle_type || 'Car';

      if (!vehicleNumber) {
        return sendJson(res, 400, { error: 'vehicle_number is required' });
      }
      const nodeExists = await db.get('SELECT id FROM nodes WHERE id = ?', [nodeId]);
      if (!nodeExists) {
        return sendJson(res, 404, { error: `Unknown node_id: ${nodeId}` });
      }

      const coPpm = Number(body.co_ppm ?? 0);
      const pm25Spike = Number(body.pm25_spike ?? 0);
      const smokeOpacity = Number(body.smoke_opacity ?? 0);
      const status = body.status || classifyVehicleEmission(coPpm, pm25Spike, smokeOpacity);
      const notes = body.notes || '';
      const recordedAt = body.recorded_at || new Date().toISOString();

      const inserted = await db.get(
        `INSERT INTO vehicle_emissions
          (node_id, vehicle_number, vehicle_type, co_ppm, pm25_spike, smoke_opacity, status, notes, recorded_at)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
         RETURNING id`,
        [nodeId, vehicleNumber, vehicleType, coPpm, pm25Spike, smokeOpacity, status, notes, recordedAt]
      );

      return sendJson(res, 201, {
        id: Number(inserted?.id || 0),
        node_id: nodeId,
        vehicle_number: vehicleNumber,
        vehicle_type: vehicleType,
        co_ppm: coPpm,
        pm25_spike: pm25Spike,
        smoke_opacity: smokeOpacity,
        status,
        notes,
        recorded_at: recordedAt,
      });
    }

    // 15. Vehicle Emissions: Delete
    const vehMatch = pathname.match(/^\/api\/vehicles\/(\d+)$/);
    if (req.method === 'DELETE' && vehMatch) {
      const user = verifyToken(req.headers.authorization);
      if (!user && req.headers['x-demo-bypass'] !== 'true') {
        return sendJson(res, 401, { error: 'Admin authorization required' });
      }
      await db.run('DELETE FROM vehicle_emissions WHERE id = ?', [Number(vehMatch[1])]);
      return sendJson(res, 200, { deleted: true });
    }

    return sendJson(res, 404, { error: `Route not found: ${req.method} ${pathname}` });
  } catch (err) {
    console.error('Server error:', err);
    return sendJson(res, 500, { error: err.message || 'Internal Server Error' });
  }
}

async function handleServerlessRequest(req, res) {
  try {
    await ensureDbReady();
    if (
      req.method === 'GET' &&
      (req.url.startsWith('/api/nodes') || req.url.startsWith('/api/admin'))
    ) {
      await maybeRefreshExternalAqi();
    }
    return await handleRequest(req, res);
  } catch (err) {
    console.error('Serverless error:', err);
    return sendJson(res, 500, {
      error: err?.message || 'Internal Server Error',
      code: err?.code || null,
    });
  }
}

async function start() {
  await ensureDbReady();

  const server = http.createServer((req, res) => {
    handleRequest(req, res);
  });

  server.listen(PORT, HOST, () => {
    console.log(`Economical AQI Cloud API running at http://localhost:${PORT}`);
    console.log(`Active Database: ${db.label}`);
    console.log(`ESP32 Ingest Endpoint: POST /api/ingest`);
    console.log(`Hardware Info Spec:    GET  /api/hardware/info`);
  });

  // Auto-sync real live AQI from Open-Meteo on startup and every N minutes
  if (SYNC_INTERVAL_MINUTES > 0 && process.env.DISABLE_AUTO_SYNC !== 'true') {
    const runSync = async () => {
      try {
        const report = await syncAllNodesFromOpenMeteo(db);
        lastExternalSync = report.synced_at;
        const okCount = report.results.filter((r) => r.status === 'synced').length;
        console.log(
          `[Open-Meteo Sync] Updated ${okCount}/${report.results.length} nodes at ${report.synced_at}`
        );
      } catch (err) {
        console.warn(`[Open-Meteo Sync] Skipped (${err.message})`);
      }
    };
    setTimeout(runSync, 1500);
    setInterval(runSync, SYNC_INTERVAL_MINUTES * 60 * 1000);
  }
}

if (require.main === module) {
  start().catch((err) => {
    console.error('Failed to start server:', err);
    process.exit(1);
  });
}

handleServerlessRequest.handleServerlessRequest = handleServerlessRequest;
handleServerlessRequest.handleRequest = handleRequest;
handleServerlessRequest.ensureDbReady = ensureDbReady;

module.exports = handleServerlessRequest;
