'use strict';

const { calculateAqi, getAqiCategory } = require('./aqi');

/**
 * Free Real-Time AQI & Weather Sync powered by Open-Meteo (no API key required).
 * - Fetches live US AQI, PM2.5, PM10, CO, NO2, Temperature, and Humidity per node GPS.
 * - Automatically respects physical ESP32 hardware priority: if a node received an
 *   'esp32' reading within the last 20 minutes, Open-Meteo will NOT overwrite its latest slot.
 */

const HARDWARE_PRIORITY_MS = 20 * 60 * 1000;

async function fetchOpenMeteoForCoords(latitude, longitude) {
  const aqiUrl =
    `https://air-quality-api.open-meteo.com/v1/air-quality` +
    `?latitude=${encodeURIComponent(latitude)}&longitude=${encodeURIComponent(longitude)}` +
    `&current=us_aqi,pm10,pm2_5,carbon_monoxide,nitrogen_dioxide` +
    `&timezone=UTC`;

  const weatherUrl =
    `https://api.open-meteo.com/v1/forecast` +
    `?latitude=${encodeURIComponent(latitude)}&longitude=${encodeURIComponent(longitude)}` +
    `&current=temperature_2m,relative_humidity_2m` +
    `&timezone=UTC`;

  const [aqiResp, weatherResp] = await Promise.all([
    fetch(aqiUrl, { signal: AbortSignal.timeout(8000) }),
    fetch(weatherUrl, { signal: AbortSignal.timeout(8000) }),
  ]);

  if (!aqiResp.ok) {
    throw new Error(`Open-Meteo Air Quality HTTP ${aqiResp.status}`);
  }
  if (!weatherResp.ok) {
    throw new Error(`Open-Meteo Weather HTTP ${weatherResp.status}`);
  }

  const aqiJson = await aqiResp.json();
  const weatherJson = await weatherResp.json();

  const curAqi = aqiJson.current || {};
  const curWeather = weatherJson.current || {};

  const pm25 = Number((curAqi.pm2_5 ?? 0).toFixed(1));
  const pm10 = Number((curAqi.pm10 ?? pm25 * 1.35).toFixed(1));
  const computed = calculateAqi(pm25, pm10);
  const aqi =
    typeof curAqi.us_aqi === 'number' && curAqi.us_aqi > 0
      ? Math.round(curAqi.us_aqi)
      : computed.aqi;
  const category = getAqiCategory(aqi);

  // Convert Open-Meteo ug/m3 gas units to standard ppm (CO) and ppb (NO2)
  const coPpm = Number(((curAqi.carbon_monoxide ?? 0) / 1145.0).toFixed(2));
  const no2Ppb = Number(((curAqi.nitrogen_dioxide ?? 0) / 1.88).toFixed(1));
  const vocIndex = Number(Math.round(80 + pm25 * 0.9));
  const temperature = Number((curWeather.temperature_2m ?? 22.0).toFixed(1));
  const humidity = Number((curWeather.relative_humidity_2m ?? 55.0).toFixed(1));

  return {
    aqi,
    category,
    pm25,
    pm10,
    temperature,
    humidity,
    co_ppm: coPpm,
    no2_ppb: no2Ppb,
    voc_index: vocIndex,
    recorded_at: new Date().toISOString(),
  };
}

async function syncAllNodesFromOpenMeteo(db) {
  const nodes = await db.all('SELECT * FROM nodes WHERE is_active = 1 ORDER BY id ASC');
  const results = [];

  for (const node of nodes) {
    try {
      // Check if physical ESP32 hardware posted recently — never override live hardware!
      const latestHardware = await db.get(
        `SELECT recorded_at FROM sensor_readings
         WHERE node_id = ? AND source = 'esp32'
         ORDER BY recorded_at DESC
         LIMIT 1`,
        [node.id]
      );

      if (latestHardware) {
        const ageMs = Date.now() - new Date(latestHardware.recorded_at).getTime();
        if (ageMs < HARDWARE_PRIORITY_MS) {
          results.push({
            node_id: node.id,
            status: 'skipped_hardware_live',
            reason: 'Recent ESP32 hardware reading takes priority',
          });
          continue;
        }
      }

      const live = await fetchOpenMeteoForCoords(node.latitude, node.longitude);

      await db.run(
        `INSERT INTO sensor_readings
          (node_id, aqi, category, pm25, pm10, temperature, humidity, co_ppm, no2_ppb, voc_index, source, recorded_at)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'open-meteo', ?)`,
        [
          node.id,
          live.aqi,
          live.category,
          live.pm25,
          live.pm10,
          live.temperature,
          live.humidity,
          live.co_ppm,
          live.no2_ppb,
          live.voc_index,
          live.recorded_at,
        ]
      );

      results.push({
        node_id: node.id,
        name: node.name,
        status: 'synced',
        aqi: live.aqi,
        pm25: live.pm25,
        temperature: live.temperature,
      });
    } catch (err) {
      results.push({
        node_id: node.id,
        status: 'error',
        error: err.message,
      });
    }
  }

  return {
    synced_at: new Date().toISOString(),
    provider: 'Open-Meteo Free Air Quality & Weather API',
    results,
  };
}

module.exports = {
  fetchOpenMeteoForCoords,
  syncAllNodesFromOpenMeteo,
};
