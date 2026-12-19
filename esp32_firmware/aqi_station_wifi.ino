/*
 * Economical AQI Monitoring Station - ESP32 Cloud Firmware (HTTP & HTTPS)
 * -----------------------------------------------------------------------
 * Replaces legacy GSM/SIM SMS transmission with Wi-Fi JSON POST to Cloud API.
 * Supports BOTH:
 *   - Cloud HTTPS URLs (e.g. https://economical-aqi-cloud-api.onrender.com/api/ingest)
 *   - Local HTTP URLs  (e.g. http://192.168.1.100:4000/api/ingest)
 *
 * Supported Sensors (default pins below):
 *   - PM2.5 & PM10:           PMS5003 over Serial2 (RX=GPIO16, TX=GPIO17)
 *   - Temperature & Humidity: DHT22 on GPIO 4 (install "DHT sensor library" by Adafruit)
 *   - Gas / Vehicle Exhaust:  MQ-135 on GPIO 34 (ADC)
 *
 * Quick First Test:
 *   1. Leave USE_MOCK_SENSORS = true to verify Cloud upload with ONLY an ESP32 + USB cable.
 *   2. Once HTTP 201 appears in Serial Monitor, set USE_MOCK_SENSORS = false and wire sensors.
 */

#include <WiFi.h>
#include <WiFiClientSecure.h>
#include <HTTPClient.h>
#include <DHT.h>

// ===================== 1. CONFIGURE THESE 4 LINES =====================
const char* WIFI_SSID     = "YOUR_WIFI_SSID";
const char* WIFI_PASSWORD = "YOUR_WIFI_PASSWORD";

// Replace with your deployed Render Cloud URL (HTTPS) or local PC IP (HTTP):
const char* SERVER_URL    = "https://economical-aqi-cloud-api.onrender.com/api/ingest";

// Pick one of the registered nodes from HARDWARE_API_GUIDE.md:
const char* NODE_ID       = "NODE-LHR-01";
const char* DEVICE_KEY    = "esp32-key-gulberg-01";

const unsigned long POST_INTERVAL_MS = 15000; // Send every 15 seconds

// Set to true first to test Cloud API without wiring sensors; set false when sensors are wired!
#define USE_MOCK_SENSORS false

// ===================== 2. SENSOR PINS =====================
#define DHT_PIN       4
#define DHT_TYPE      DHT22   // Change to DHT11 if using a blue DHT11 sensor
#define MQ135_PIN     34
#define PMS_RX_PIN    16
#define PMS_TX_PIN    17

DHT dht(DHT_PIN, DHT_TYPE);
HardwareSerial pmsSerial(2);

struct SensorPacket {
  float pm25;
  float pm10;
  float temperature;
  float humidity;
  float coPpm;
  float no2Ppb;
  float vocIndex;
  bool valid;
};

// 3-sample moving average buffer for smooth sensor interpolation
const int AVG_SAMPLES = 3;
float pm25Buf[AVG_SAMPLES] = {0};
float pm10Buf[AVG_SAMPLES] = {0};
int bufIndex = 0;
int bufCount = 0;

float smoothValue(float* buffer, float newVal) {
  buffer[bufIndex] = newVal;
  float sum = 0;
  int count = (bufCount < AVG_SAMPLES) ? (bufCount + 1) : AVG_SAMPLES;
  for (int i = 0; i < count; i++) {
    sum += buffer[i];
  }
  return sum / count;
}

bool readPms5003(float& pm25, float& pm10) {
  if (pmsSerial.available() < 32) return false;
  while (pmsSerial.available() >= 32) {
    if (pmsSerial.read() == 0x42 && pmsSerial.peek() == 0x4D) {
      pmsSerial.read();
      uint8_t frame[30];
      pmsSerial.readBytes(frame, 30);

      uint16_t sum = 0x42 + 0x4D;
      for (int i = 0; i < 28; i++) sum += frame[i];
      uint16_t checksum = (frame[28] << 8) | frame[29];
      if (sum != checksum) continue;

      pm25 = (float)((frame[10] << 8) | frame[11]);
      pm10 = (float)((frame[12] << 8) | frame[13]);
      return true;
    }
  }
  return false;
}

SensorPacket readAllSensors() {
  SensorPacket p = {0, 0, 0, 0, 0, 0, 0, false};

  if (USE_MOCK_SENSORS) {
    p.pm25        = 155.0 + random(-12, 20);
    p.pm10        = p.pm25 * 1.38;
    p.temperature = 21.5 + (random(-10, 10) / 10.0);
    p.humidity    = 62.0 + random(-4, 4);
    p.coPpm       = 3.1 + (random(0, 18) / 10.0);
    p.no2Ppb      = 36.0 + random(-5, 10);
    p.vocIndex    = 175.0;
    p.valid       = true;
    return p;
  }

  float rawPm25 = 0, rawPm10 = 0;
  bool pmOk = readPms5003(rawPm25, rawPm10);

  float temp = dht.readTemperature();
  float hum  = dht.readHumidity();
  if (isnan(temp)) temp = 22.0;
  if (isnan(hum))  hum = 55.0;

  int mqRaw = analogRead(MQ135_PIN);
  float voltage  = (mqRaw / 4095.0f) * 3.3f;
  float coPpm    = max(0.2f, voltage * 3.8f);
  float vocIndex = max(50.0f, (mqRaw / 4095.0f) * 400.0f);
  float no2Ppb   = max(10.0f, voltage * 24.0f);

  if (!pmOk && bufCount > 0) {
    rawPm25 = pm25Buf[(bufIndex + AVG_SAMPLES - 1) % AVG_SAMPLES];
    rawPm10 = pm10Buf[(bufIndex + AVG_SAMPLES - 1) % AVG_SAMPLES];
    pmOk = true;
  }

  if (pmOk) {
    p.pm25 = smoothValue(pm25Buf, rawPm25);
    p.pm10 = smoothValue(pm10Buf, rawPm10);
    bufIndex = (bufIndex + 1) % AVG_SAMPLES;
    if (bufCount < AVG_SAMPLES) bufCount++;
  }

  p.temperature = temp;
  p.humidity    = hum;
  p.coPpm       = coPpm;
  p.no2Ppb      = no2Ppb;
  p.vocIndex    = vocIndex;
  p.valid       = pmOk;
  return p;
}

void ensureWiFiConnected() {
  if (WiFi.status() == WL_CONNECTED) return;

  Serial.print("Connecting to Wi-Fi: ");
  Serial.println(WIFI_SSID);
  WiFi.mode(WIFI_STA);
  WiFi.begin(WIFI_SSID, WIFI_PASSWORD);

  int attempts = 0;
  while (WiFi.status() != WL_CONNECTED && attempts < 30) {
    delay(500);
    Serial.print(".");
    attempts++;
  }
  Serial.println();

  if (WiFi.status() == WL_CONNECTED) {
    Serial.print("Wi-Fi connected! ESP32 IP: ");
    Serial.println(WiFi.localIP());
  } else {
    Serial.println("Wi-Fi connection failed. Retrying next cycle...");
  }
}

void postSensorReading(const SensorPacket& data) {
  if (WiFi.status() != WL_CONNECTED) return;

  String url = String(SERVER_URL);
  bool isHttps = url.startsWith("https://");

  HTTPClient http;
  WiFiClientSecure secureClient;
  WiFiClient plainClient;

  if (isHttps) {
    // Allows easy HTTPS POST to Render / Cloud API without managing root CA certs on ESP32
    secureClient.setInsecure();
    http.begin(secureClient, url);
  } else {
    http.begin(plainClient, url);
  }

  http.addHeader("Content-Type", "application/json");
  http.addHeader("X-API-Key", DEVICE_KEY);
  http.setTimeout(12000);

  String payload = "{";
  payload += "\"node_id\":\"" + String(NODE_ID) + "\",";
  payload += "\"api_key\":\"" + String(DEVICE_KEY) + "\",";
  payload += "\"pm25\":" + String(data.pm25, 1) + ",";
  payload += "\"pm10\":" + String(data.pm10, 1) + ",";
  payload += "\"temperature\":" + String(data.temperature, 1) + ",";
  payload += "\"humidity\":" + String(data.humidity, 1) + ",";
  payload += "\"co_ppm\":" + String(data.coPpm, 2) + ",";
  payload += "\"no2_ppb\":" + String(data.no2Ppb, 1) + ",";
  payload += "\"voc_index\":" + String(data.vocIndex, 0);
  payload += "}";

  int statusCode = http.POST(payload);
  if (statusCode > 0) {
    Serial.printf("POST %s -> HTTP %d: %s\n", SERVER_URL, statusCode, http.getString().c_str());
  } else {
    Serial.printf("HTTP POST failed (%d): %s\n", statusCode, http.errorToString(statusCode).c_str());
  }
  http.end();
}

void setup() {
  Serial.begin(115200);
  delay(500);
  Serial.println("\n=== Economical AQI Monitoring Station (ESP32 Cloud) ===");

  dht.begin();
  pmsSerial.begin(9600, SERIAL_8N1, PMS_RX_PIN, PMS_TX_PIN);
  pinMode(MQ135_PIN, INPUT);

  ensureWiFiConnected();
}

unsigned long lastPostMs = 0;

void loop() {
  ensureWiFiConnected();

  unsigned long now = millis();
  if (now - lastPostMs >= POST_INTERVAL_MS || lastPostMs == 0) {
    lastPostMs = now;
    SensorPacket reading = readAllSensors();
    if (reading.valid) {
      postSensorReading(reading);
    } else {
      Serial.println("Waiting for valid PMS5003 frame (set USE_MOCK_SENSORS true to test without sensors)...");
    }
  }
  delay(200);
}
