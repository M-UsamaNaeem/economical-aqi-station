'use strict';

const fs = require('node:fs');
const path = require('node:path');
const crypto = require('node:crypto');
const { calculateAqi, classifyVehicleEmission } = require('./aqi');

const DATA_DIR = path.join(__dirname, '..', 'data');
const DB_PATH = path.join(DATA_DIR, 'aqi_station.sqlite');

function hashPassword(password, salt = 'aqi_station_salt_v1') {
  return crypto.scryptSync(password, salt, 32).toString('hex');
}

function toPgPlaceholders(sql) {
  let idx = 0;
  return sql.replace(/\?/g, () => `$${++idx}`);
}

class DualDatabase {
  constructor({ engine, sqlite, pgPool }) {
    this.engine = engine; // 'postgres' | 'sqlite'
    this._sqlite = sqlite || null;
    this._pgPool = pgPool || null;
  }

  get label() {
    return this.engine === 'postgres' ? 'PostgreSQL (Cloud)' : 'SQLite (Local)';
  }

  async exec(sql) {
    if (this.engine === 'postgres') {
      await this._pgPool.query(sql);
      return;
    }
    this._sqlite.exec(sql);
  }

  async all(sql, params = []) {
    if (this.engine === 'postgres') {
      const res = await this._pgPool.query(toPgPlaceholders(sql), params);
      return res.rows;
    }
    return this._sqlite.prepare(sql).all(...params);
  }

  async get(sql, params = []) {
    if (this.engine === 'postgres') {
      const res = await this._pgPool.query(toPgPlaceholders(sql), params);
      return res.rows[0] || null;
    }
    return this._sqlite.prepare(sql).get(...params) || null;
  }

  async run(sql, params = []) {
    if (this.engine === 'postgres') {
      const res = await this._pgPool.query(toPgPlaceholders(sql), params);
      return {
        rowCount: res.rowCount,
        rows: res.rows,
      };
    }
    const info = this._sqlite.prepare(sql).run(...params);
    return {
      rowCount: info.changes,
      lastInsertRowid: info.lastInsertRowid,
    };
  }

  async close() {
    if (this.engine === 'postgres' && this._pgPool) {
      await this._pgPool.end();
    } else if (this._sqlite) {
      this._sqlite.close();
    }
  }
}

async function initDatabase({ reset = false } = {}) {
  const databaseUrl = (process.env.DATABASE_URL || '').trim();
  let db;

  if (databaseUrl) {
    const { Pool } = require('pg');
    // Strip channel_binding query param if present (Neon adds it by default, and older pg clients reject it)
    const cleanUrl = databaseUrl.replace(/([?&])channel_binding=[^&]*(&?)/i, (m, p1, p2) =>
      p1 === '?' && p2 ? '?' : p2 ? p1 : ''
    );
    const useSsl =
      !cleanUrl.includes('localhost') &&
      !cleanUrl.includes('127.0.0.1') &&
      process.env.PGSSLMODE !== 'disable';

    const pgPool = new Pool({
      connectionString: cleanUrl,
      ssl: useSsl ? { rejectUnauthorized: false } : false,
      max: 10,
      idleTimeoutMillis: 30000,
    });
    db = new DualDatabase({ engine: 'postgres', pgPool });
    if (reset) {
      await db.exec(`
        DROP TABLE IF EXISTS vehicle_emissions;
        DROP TABLE IF EXISTS sensor_readings;
        DROP TABLE IF EXISTS nodes;
        DROP TABLE IF EXISTS admin_users;
      `);
    }
  } else {
    if (process.env.VERCEL) {
      throw new Error(
        'DATABASE_URL environment variable is not set on Vercel. Add your Neon PostgreSQL connection string in Vercel Project Settings -> Environment Variables.'
      );
    }
    const sqliteSpec = 'node:' + 'sqlite';
    const { DatabaseSync } = require(sqliteSpec);
    fs.mkdirSync(DATA_DIR, { recursive: true });
    if (reset && fs.existsSync(DB_PATH)) {
      fs.unlinkSync(DB_PATH);
    }
    const sqlite = new DatabaseSync(DB_PATH);
    sqlite.exec('PRAGMA journal_mode = WAL;');
    sqlite.exec('PRAGMA foreign_keys = ON;');
    db = new DualDatabase({ engine: 'sqlite', sqlite });
  }

  const isPg = db.engine === 'postgres';
  const autoId = isPg ? 'SERIAL PRIMARY KEY' : 'INTEGER PRIMARY KEY AUTOINCREMENT';
  const defaultCreated = isPg ? '(CURRENT_TIMESTAMP::TEXT)' : "(datetime('now'))";

  await db.exec(`
    CREATE TABLE IF NOT EXISTS nodes (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      city TEXT NOT NULL DEFAULT 'Lahore',
      zone_type TEXT NOT NULL DEFAULT 'Residential',
      latitude DOUBLE PRECISION NOT NULL DEFAULT 31.5204,
      longitude DOUBLE PRECISION NOT NULL DEFAULT 74.3587,
      api_key TEXT NOT NULL,
      is_active INTEGER NOT NULL DEFAULT 1,
      created_at TEXT NOT NULL DEFAULT ${defaultCreated}
    );

    CREATE TABLE IF NOT EXISTS sensor_readings (
      id ${autoId},
      node_id TEXT NOT NULL REFERENCES nodes(id) ON DELETE CASCADE,
      aqi INTEGER NOT NULL,
      category TEXT NOT NULL,
      pm25 DOUBLE PRECISION NOT NULL,
      pm10 DOUBLE PRECISION NOT NULL,
      temperature DOUBLE PRECISION NOT NULL,
      humidity DOUBLE PRECISION NOT NULL,
      co_ppm DOUBLE PRECISION NOT NULL DEFAULT 0,
      no2_ppb DOUBLE PRECISION NOT NULL DEFAULT 0,
      voc_index DOUBLE PRECISION NOT NULL DEFAULT 0,
      source TEXT NOT NULL DEFAULT 'seed',
      recorded_at TEXT NOT NULL
    );

    CREATE INDEX IF NOT EXISTS idx_readings_node_time
      ON sensor_readings(node_id, recorded_at DESC);

    CREATE TABLE IF NOT EXISTS vehicle_emissions (
      id ${autoId},
      node_id TEXT NOT NULL REFERENCES nodes(id) ON DELETE CASCADE,
      vehicle_number TEXT NOT NULL,
      vehicle_type TEXT NOT NULL,
      co_ppm DOUBLE PRECISION NOT NULL,
      pm25_spike DOUBLE PRECISION NOT NULL,
      smoke_opacity DOUBLE PRECISION NOT NULL DEFAULT 0,
      status TEXT NOT NULL,
      notes TEXT DEFAULT '',
      recorded_at TEXT NOT NULL
    );

    CREATE INDEX IF NOT EXISTS idx_vehicles_node_time
      ON vehicle_emissions(node_id, recorded_at DESC);

    CREATE TABLE IF NOT EXISTS admin_users (
      id ${autoId},
      username TEXT UNIQUE NOT NULL,
      password_hash TEXT NOT NULL,
      full_name TEXT NOT NULL,
      role TEXT NOT NULL DEFAULT 'admin',
      created_at TEXT NOT NULL DEFAULT ${defaultCreated}
    );
  `);

  // Safe migration for existing local SQLite databases created before `source` column existed
  if (!isPg) {
    const cols = await db.all('PRAGMA table_info(sensor_readings)');
    const hasSource = cols.some((c) => c.name === 'source');
    if (!hasSource) {
      await db.exec("ALTER TABLE sensor_readings ADD COLUMN source TEXT NOT NULL DEFAULT 'seed';");
    }
  } else {
    await db.exec(
      "ALTER TABLE sensor_readings ADD COLUMN IF NOT EXISTS source TEXT NOT NULL DEFAULT 'seed';"
    );
  }

  await seedIfEmpty(db);
  return db;
}

async function seedIfEmpty(db) {
  const adminRow = await db.get('SELECT COUNT(*) AS count FROM admin_users');
  if (Number(adminRow?.count || 0) === 0) {
    await db.run(
      'INSERT INTO admin_users (username, password_hash, full_name, role) VALUES (?, ?, ?, ?) ON CONFLICT (username) DO NOTHING',
      ['admin', hashPassword('admin123'), 'Station Administrator', 'admin']
    );
  }

  const nodeRow = await db.get('SELECT COUNT(*) AS count FROM nodes');
  if (Number(nodeRow?.count || 0) > 0) {
    return;
  }

  const seedNodes = [
    {
      id: 'NODE-LHR-01',
      name: 'Gulberg III',
      city: 'Lahore',
      zone_type: 'Commercial',
      latitude: 31.5105,
      longitude: 74.3487,
      api_key: 'esp32-key-gulberg-01',
      basePm25: 192,
      basePm10: 278,
      baseTemp: 18.0,
      baseHum: 76.0,
    },
    {
      id: 'NODE-LHR-02',
      name: 'Kot Lakhpat Industrial',
      city: 'Lahore',
      zone_type: 'Industrial',
      latitude: 31.4648,
      longitude: 74.3316,
      api_key: 'esp32-key-kotlakhpat-02',
      basePm25: 286,
      basePm10: 382,
      baseTemp: 19.2,
      baseHum: 71.0,
    },
    {
      id: 'NODE-LHR-03',
      name: 'Sundar Industrial Estate',
      city: 'Lahore',
      zone_type: 'Industrial',
      latitude: 31.2921,
      longitude: 74.1811,
      api_key: 'esp32-key-sundar-03',
      basePm25: 254,
      basePm10: 344,
      baseTemp: 18.6,
      baseHum: 73.0,
    },
    {
      id: 'NODE-LHR-04',
      name: 'Thokar Niaz Baig',
      city: 'Lahore',
      zone_type: 'Highway',
      latitude: 31.4716,
      longitude: 74.2429,
      api_key: 'esp32-key-thokar-04',
      basePm25: 228,
      basePm10: 315,
      baseTemp: 18.4,
      baseHum: 74.0,
    },
    {
      id: 'NODE-LHR-05',
      name: 'DHA Phase 5',
      city: 'Lahore',
      zone_type: 'Residential',
      latitude: 31.4669,
      longitude: 74.4071,
      api_key: 'esp32-key-dha5-05',
      basePm25: 118,
      basePm10: 168,
      baseTemp: 17.5,
      baseHum: 72.0,
    },
  ];

  // Batch insert all 5 nodes in 1 query
  const nodePlaceholders = seedNodes.map(() => '(?, ?, ?, ?, ?, ?, ?, 1)').join(', ');
  const nodeParams = [];
  for (const n of seedNodes) {
    nodeParams.push(n.id, n.name, n.city, n.zone_type, n.latitude, n.longitude, n.api_key);
  }
  await db.run(
    `INSERT INTO nodes (id, name, city, zone_type, latitude, longitude, api_key, is_active)
     VALUES ${nodePlaceholders}
     ON CONFLICT (id) DO NOTHING`,
    nodeParams
  );

  // Batch insert baseline readings in 1 fast query (super fast on serverless PostgreSQL)
  const now = Date.now();
  const readingPlaceholders = [];
  const readingParams = [];

  for (const node of seedNodes) {
    for (let hoursAgo = 168; hoursAgo >= 0; hoursAgo--) {
      if (hoursAgo > 24 && hoursAgo % 12 !== 0) continue;
      if (hoursAgo <= 24 && hoursAgo > 0 && hoursAgo % 2 !== 0) continue;

      const ts = new Date(now - hoursAgo * 3600 * 1000);
      const hour = ts.getHours();
      const rushWave =
        Math.sin(((hour - 6) / 24) * Math.PI * 2) * 0.14 +
        Math.cos(((hour - 21) / 12) * Math.PI) * 0.1;
      const dayWave = Math.sin((hoursAgo / 36) * Math.PI) * 0.12;
      const jitter = Math.sin(hoursAgo * 13.7 + node.latitude) * 0.08;
      const factor = Math.max(0.45, 1 + rushWave + dayWave + jitter);

      const pm25 = Number((node.basePm25 * factor).toFixed(1));
      const pm10 = Number((node.basePm10 * factor).toFixed(1));
      const tempWave = -Math.cos(((hour - 14) / 24) * Math.PI * 2) * 5.2;
      const temperature = Number((node.baseTemp + tempWave + jitter * 4).toFixed(1));
      const humidity = Number(
        Math.min(96, Math.max(32, node.baseHum - tempWave * 2.1 + jitter * 12)).toFixed(1)
      );
      const coPpm = Number((1.8 + pm25 / 90 + Math.abs(jitter) * 3).toFixed(2));
      const no2Ppb = Number((18 + pm25 / 5.5 + Math.abs(jitter) * 20).toFixed(1));
      const vocIndex = Number((95 + pm25 * 0.85).toFixed(0));
      const { aqi, category } = calculateAqi(pm25, pm10);

      readingPlaceholders.push("(?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'seed', ?)");
      readingParams.push(
        node.id,
        aqi,
        category,
        pm25,
        pm10,
        temperature,
        humidity,
        coPpm,
        no2Ppb,
        vocIndex,
        ts.toISOString()
      );
    }
  }

  if (readingPlaceholders.length > 0) {
    await db.run(
      `INSERT INTO sensor_readings
        (node_id, aqi, category, pm25, pm10, temperature, humidity, co_ppm, no2_ppb, voc_index, source, recorded_at)
       VALUES ${readingPlaceholders.join(', ')}`,
      readingParams
    );
  }

  const seedVehicles = [
    ['NODE-LHR-04', 'LEA-4821', 'Truck', 11.4, 248.0, 74.0, 'Heavy diesel exhaust detected at toll plaza'],
    ['NODE-LHR-02', 'LEB-9910', 'Truck', 10.2, 224.5, 68.5, 'Industrial freight vehicle exceeding CO limit'],
    ['NODE-LHR-04', 'LHR-2045', 'Bus', 9.6, 195.0, 62.0, 'Visible black smoke on entry lane'],
    ['NODE-LHR-01', 'RIL-7731', 'Rickshaw', 7.4, 146.2, 48.0, '2-stroke engine elevated particulate spike'],
    ['NODE-LHR-01', 'LEG-5520', 'Car', 2.4, 42.0, 14.0, 'Within safe emission limits'],
    ['NODE-LHR-03', 'LES-3198', 'Truck', 12.1, 272.0, 79.0, 'Cargo carrier flagged near Sundar Gate 2'],
    ['NODE-LHR-05', 'LEC-1094', 'Car', 1.9, 34.5, 11.0, 'Clean petrol emission profile'],
    ['NODE-LHR-04', 'LEK-8824', 'Motorcycle', 5.8, 112.4, 38.5, 'Needs tuning - moderate CO spike'],
    ['NODE-LHR-02', 'LED-6402', 'Van', 6.5, 128.0, 44.0, 'Delivery van warning threshold'],
    ['NODE-LHR-01', 'LEM-7315', 'Rickshaw', 8.9, 178.0, 58.0, 'High smoke opacity near Liberty Chowk'],
    ['NODE-LHR-03', 'LEP-4419', 'Bus', 5.2, 98.5, 36.0, 'Staff shuttle moderate smoke reading'],
    ['NODE-LHR-05', 'LEH-2201', 'Motorcycle', 2.8, 52.0, 18.0, 'Normal emission'],
  ];

  const vehPlaceholders = seedVehicles.map(() => '(?, ?, ?, ?, ?, ?, ?, ?, ?)').join(', ');
  const vehParams = [];
  seedVehicles.forEach((v, idx) => {
    const [nodeId, plate, vType, co, pm25, opacity, notes] = v;
    const status = classifyVehicleEmission(co, pm25, opacity);
    const ts = new Date(now - (idx * 2.5 + 0.5) * 3600 * 1000).toISOString();
    vehParams.push(nodeId, plate, vType, co, pm25, opacity, status, notes, ts);
  });

  await db.run(
    `INSERT INTO vehicle_emissions
      (node_id, vehicle_number, vehicle_type, co_ppm, pm25_spike, smoke_opacity, status, notes, recorded_at)
     VALUES ${vehPlaceholders}`,
    vehParams
  );
}

if (require.main === module) {
  const reset = process.argv.includes('--reset');
  initDatabase({ reset })
    .then(async (db) => {
      console.log(`Database ready (${db.label})${reset ? ' [reset & reseeded]' : ''}`);
      await db.close();
    })
    .catch((err) => {
      console.error('Database init failed:', err);
      process.exit(1);
    });
}

module.exports = {
  initDatabase,
  hashPassword,
  DB_PATH,
};
