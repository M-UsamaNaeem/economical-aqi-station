# Hardware Team Handover Guide — ESP32 to Cloud API

Share this file along with `aqi_station_wifi.ino` to the person building the ESP32 hardware.

---

## 1. Cloud Ingestion API Endpoint

Send an HTTP/HTTPS `POST` request every **15–30 seconds** with JSON body:

- **URL:** `https://economical-aqi-station.vercel.app/api/ingest`
  *(Live API info spec: `https://economical-aqi-station.vercel.app/api/hardware/info`)*
- **Method:** `POST`
- **Headers:**
  - `Content-Type: application/json`
  - `X-API-Key: <node_api_key>`

### JSON Payload Format

```json
{
  "node_id": "NODE-LHR-01",
  "api_key": "esp32-key-gulberg-01",
  "pm25": 145.2,
  "pm10": 212.5,
  "temperature": 22.4,
  "humidity": 64.0,
  "co_ppm": 3.1,
  "no2_ppb": 42.0,
  "voc_index": 185
}
```

- **Required fields:** `node_id`, `pm25`
- **Recommended fields:** `pm10`, `temperature`, `humidity`, `co_ppm`, `no2_ppb`, `voc_index`
- **Optional GPS fields (for movable/SIM stations):** `"latitude": 31.5105, "longitude": 74.3487`
- **AQI calculation:** You do **NOT** need to calculate AQI on the ESP32 — the Cloud Server calculates the official US EPA AQI automatically from `pm25` and `pm10`!

### Success Response (`HTTP 201 Created`)

```json
{
  "message": "Reading ingested successfully",
  "id": 382,
  "node_id": "NODE-LHR-01",
  "aqi": 197,
  "category": "Unhealthy",
  "source": "esp32",
  "recorded_at": "2026-12-20T10:15:00.000Z"
}
```

> **Automatic Priority:** As soon as your ESP32 posts a reading for a node, the mobile app immediately displays the **"ESP32 Hardware Live"** badge and prioritizes your real hardware readings over the fallback public Open-Meteo AQI API.

---

## 2. Pre-Registered Node IDs & API Keys

| Node ID | Area / Industry | API Key (`X-API-Key`) |
| :--- | :--- | :--- |
| `NODE-LHR-01` | Gulberg III (Commercial) | `esp32-key-gulberg-01` |
| `NODE-LHR-02` | Kot Lakhpat Industrial | `esp32-key-kotlakhpat-02` |
| `NODE-LHR-03` | Sundar Industrial Estate | `esp32-key-sundar-03` |
| `NODE-LHR-04` | Thokar Niaz Baig (Highway) | `esp32-key-thokar-04` |
| `NODE-LHR-05` | DHA Phase 5 (Residential) | `esp32-key-dha5-05` |

*(More nodes can be registered anytime from the Admin Panel inside the mobile app.)*

---

## 3. Optional: Roadside Vehicle Emission Endpoint

If a roadside sensor/camera logs vehicle exhaust data directly:

- **URL:** `POST https://economical-aqi-station.vercel.app/api/ingest/vehicle`
- **JSON Body:**
```json
{
  "node_id": "NODE-LHR-04",
  "vehicle_number": "LEA-4821",
  "vehicle_type": "Truck",
  "co_ppm": 10.4,
  "pm25_spike": 215.0,
  "smoke_opacity": 68.0,
  "notes": "Detected at roadside checkpoint"
}
```

---

## 4. ESP32 Wiring Reference (Default Pins in `aqi_station_wifi.ino`)

| Sensor | Function | ESP32 Pin | Power |
| :--- | :--- | :--- | :--- |
| **PMS5003** | PM2.5 & PM10 | TX → `GPIO 16`, RX → `GPIO 17` | `5V` + `GND` |
| **DHT22** *(or DHT11)* | Temp & Humidity | Data → `GPIO 4` | `3.3V` + `GND` |
| **MQ-135** *(or MQ-7)* | CO / Air Gas | AOUT → `GPIO 34` (ADC) | `5V` + `GND` |

---

## 5. How to Upload & Test in 3 Minutes

1. Open `aqi_station_wifi.ino` in **Arduino IDE**.
2. Install **ESP32** board package (Boards Manager) and **DHT sensor library** by Adafruit (Library Manager).
3. Edit `WIFI_SSID`, `WIFI_PASSWORD`, `SERVER_URL`, `NODE_ID`, and `DEVICE_KEY`.
4. For your very first test (even before wiring sensors), set `#define USE_MOCK_SENSORS true`, upload to ESP32, and open Serial Monitor (`115200` baud).
5. Look for `HTTP 201` — then open the **EcoAQI Mobile App** and watch your live ESP32 data appear!
6. Once verified, change `#define USE_MOCK_SENSORS false`, wire your sensors, and re-upload.

### Quick Terminal Test (Before Uploading to ESP32)
Test the Cloud API directly from any PC using `curl`:

```bash
curl -X POST https://economical-aqi-station.vercel.app/api/ingest \
  -H "Content-Type: application/json" \
  -H "X-API-Key: esp32-key-gulberg-01" \
  -d "{\"node_id\":\"NODE-LHR-01\",\"pm25\":142.5,\"pm10\":210.0,\"temperature\":21.4,\"humidity\":62.0,\"co_ppm\":3.2}"
```
