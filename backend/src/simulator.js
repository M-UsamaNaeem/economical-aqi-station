'use strict';

/**
 * Simulates live ESP32 Wi-Fi nodes pushing sensor JSON over HTTP POST
 * to the Node.js + SQLite backend every 5 seconds.
 *
 * Usage:
 *   node src/simulator.js
 *   API_URL=http://localhost:4000 INTERVAL_MS=5000 node src/simulator.js
 */

const API_URL = process.env.API_URL || 'http://localhost:4000';
const INTERVAL_MS = Number(process.env.INTERVAL_MS || 5000);

const VIRTUAL_NODES = [
  { id: 'NODE-LHR-01', key: 'esp32-key-gulberg-01', pm25: 192, pm10: 278, temp: 18.0, hum: 76 },
  { id: 'NODE-LHR-02', key: 'esp32-key-kotlakhpat-02', pm25: 286, pm10: 382, temp: 19.2, hum: 71 },
  { id: 'NODE-LHR-03', key: 'esp32-key-sundar-03', pm25: 254, pm10: 344, temp: 18.6, hum: 73 },
  { id: 'NODE-LHR-04', key: 'esp32-key-thokar-04', pm25: 228, pm10: 315, temp: 18.4, hum: 74 },
  { id: 'NODE-LHR-05', key: 'esp32-key-dha5-05', pm25: 118, pm10: 168, temp: 17.5, hum: 72 },
];

function jitter(val, pct = 0.06) {
  const delta = (Math.random() * 2 - 1) * val * pct;
  return Number(Math.max(1, val + delta).toFixed(1));
}

async function pushTick() {
  for (const node of VIRTUAL_NODES) {
    const payload = {
      node_id: node.id,
      api_key: node.key,
      pm25: jitter(node.pm25, 0.08),
      pm10: jitter(node.pm10, 0.08),
      temperature: jitter(node.temp, 0.03),
      humidity: Math.min(98, jitter(node.hum, 0.04)),
      co_ppm: Number((1.5 + Math.random() * 4.5).toFixed(2)),
      no2_ppb: Number((22 + Math.random() * 45).toFixed(1)),
      voc_index: Math.round(120 + Math.random() * 140),
    };

    try {
      const resp = await fetch(`${API_URL}/api/ingest`, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          'X-API-Key': node.key,
        },
        body: JSON.stringify(payload),
      });
      const json = await resp.json();
      console.log(
        `[${new Date().toLocaleTimeString()}] ${node.id} -> AQI ${json.aqi} (${json.category}) | PM2.5: ${payload.pm25} | Temp: ${payload.temperature}°C`
      );
    } catch (err) {
      console.error(`[${node.id}] Failed to post to ${API_URL}: ${err.message}`);
    }
  }
}

console.log(`Starting ESP32 Wi-Fi Simulator -> ${API_URL}/api/ingest every ${INTERVAL_MS}ms`);
pushTick();
setInterval(pushTick, INTERVAL_MS);
