# Design and Development of Economical AQI Monitoring Station

A complete Cloud-Ready IoT Air Quality Monitoring platform built with:
- **Cloud Node.js REST API (`backend/`)** — Runs on **PostgreSQL (Neon / Supabase)** in the cloud (`DATABASE_URL` env var) and falls back automatically to **SQLite** locally on your laptop. Automatically fetches **real live AQI & weather from Open-Meteo** (100% free, no API key) and seamlessly prioritizes live **ESP32 hardware** readings when your device comes online.
- **ESP32 Wi-Fi/Cloud Firmware (`esp32_firmware/`)** — Supports both **Cloud HTTPS** and local HTTP + ready-to-share **Hardware Teammate Guide** (`esp32_firmware/HARDWARE_API_GUIDE.md`).
- **Flutter Mobile & Web App (`flutter_app/`)** — Glassmorphic Lahore weather-style User UI + 4-tab Admin Panel (Multi-Node monitoring, Line/Bar/Pie Graphs, Past Data, Vehicle Emissions) + built-in live Open-Meteo fallback so any tester immediately sees real live Lahore AQI.

---

## 1. Deploy Your Cloud API Free in 5 Minutes (No Credit Card!)

### Step A: Create a Free Cloud PostgreSQL Database
Pick either **Neon** (fastest) or **Supabase**:
1. Go to [neon.tech](https://neon.tech) (or [supabase.com](https://supabase.com)) and sign in with GitHub/Google.
2. Create a free project (e.g. `eco-aqi-db`).
3. Copy the **PostgreSQL Connection String** (`postgresql://user:pass@host/neondb?sslmode=require`).

### Step B: Deploy `backend/` Free on Render
1. Push this project folder to a GitHub repository.
2. Go to [render.com](https://render.com) → **New +** → **Blueprint** (or **Web Service**) and connect your GitHub repo.
   - `render.yaml` is already included at the repo root!
   - If using Web Service manually: Root Directory = `backend`, Build Command = `npm install`, Start Command = `node src/server.js`.
3. In Render **Environment Variables**, add:
   - `DATABASE_URL` = *(paste your Neon/Supabase PostgreSQL connection string)*
4. Click **Deploy** — in ~1 minute you will get your public Cloud URL, e.g.:
   `https://economical-aqi-cloud-api.onrender.com`
5. Verify it in your browser by opening:
   - `https://<YOUR-RENDER-URL>/api/health` → shows `"database": "PostgreSQL (Cloud)"`
   - `https://<YOUR-RENDER-URL>/api/hardware/info` → shows the ESP32 ingestion endpoint & keys!

### Step C: Hand Off to Your Hardware Teammate
Send these two files to your hardware teammate:
- `esp32_firmware/aqi_station_wifi.ino`
- `esp32_firmware/HARDWARE_API_GUIDE.md`

Tell them to paste `https://<YOUR-RENDER-URL>/api/ingest` into `SERVER_URL`, enter their Wi-Fi SSID/password, and click **Upload** in Arduino IDE!

---

## 2. Run Locally on Your Laptop (SQLite Mode)

```powershell
cd backend
npm install
node src/server.js
```
*(Optional: in a second terminal, run `node src/simulator.js` to simulate live ESP32 stations.)*

---

## 3. Connect Your Flutter App to Your Cloud URL

- On any phone with the APK installed: tap the **Settings (gear)** icon (top-right) and enter `https://<YOUR-RENDER-URL>`, then tap **Save & Sync**.
- Or hardcode your permanent Render URL in `flutter_app/lib/data/api_aqi_repository.dart` (`_defaultBaseUrl()`) and rebuild the APK with `flutter build apk --debug`.
- **Default Admin Login:** `admin` / `admin123`
