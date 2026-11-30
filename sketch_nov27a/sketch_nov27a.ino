/*
 * Elderly Zero-Interaction Smartband Firmware (ESP32-C3 SuperMini)
 *
 * Implements Proposal & SRS armband requirements on the dual-I2C soldered build:
 * - Bus A (Wire, GPIO 6/7): MPU6050 (+/-8g fall & motion) + MAX30102 (simulated or real)
 * - Bus B (Wire, GPIO 5/4): DS3231 RTC (offline UTC timestamps + periodic NTP sync)
 * - 1-Wire (GPIO 1):        DS18B20 skin temperature (simulated or real)
 * - Buzzer (GPIO 10):       Find My Band alert (>15 min unworn & not charging)
 * - Transport:              MQTT over TLS (port 8883), QoS 1, Last Will (offline)
 * - Provisioning:           WiFiManager Captive Portal (no screen/buttons)
 * - Edge Processing:        Fall candidate state machine, worn/unworn fusion,
 *                           signal quality scoring (0-3), adaptive reporting + modem sleep
 */

#include <WiFi.h>
#include <WiFiClientSecure.h>
#include <WiFiManager.h>
#include <MQTT.h>
#include <ArduinoJson.h>
#include <Wire.h>
#include <RTClib.h>
#include <OneWire.h>
#include <DallasTemperature.h>
#include <MAX30105.h>
#include <heartRate.h>
#include <time.h>

// ============================================================================
// 1. CONFIGURATION (EDIT BEFORE FLASHING)
// ============================================================================

#define DEVICE_ID           "BAND-001"

// Set true for demo (shorter intervals), false for production specs
#define DEMO_MODE           true

// Simulation flags (set false when physical sensor is reconnected)
#define SIMULATE_MAX30102   true
#define SIMULATE_DS18B20    true

// WiFi Provisioning: true = Captive Portal ("ElderlyBand-BAND001"), false = static credentials below
#define USE_WIFI_MANAGER    false
const char* STATIC_SSID     = "Adelbertrus_";
const char* STATIC_PASS     = "abdiabcdefg";

// MQTT Cloud Broker (EMQX Cloud TLS Port 8883)
const char* MQTT_HOST       = "m669eff6.ala.asia-southeast1.emqxsl.com";
const int   MQTT_PORT       = 8883;
const char* MQTT_USER       = "uus";
const char* MQTT_PASS       = "6969kali";

// Optional: Set true and paste your broker's Root CA PEM for strict TLS cert verification
#define VERIFY_TLS_CERT     false
const char* ROOT_CA_PEM = R"EOF(
-----BEGIN CERTIFICATE-----
MIIDjjCCAnagAwIBAgIQAzrx5qcRqaC7KGSxHQn65TANBgkqhkiG9w0BAQsFADBh
MQswCQYDVQQGEwJVUzEVMBMGA1UEChMMRGlnaUNlcnQgSW5jMRkwFwYDVQQLExB3
d3cuZGlnaWNlcnQuY29tMSAwHgYDVQQDExdEaWdpQ2VydCBHbG9iYWwgUm9vdCBH
MjAeFw0xMzA4MDExMjAwMDBaFw0zODAxMTUxMjAwMDBaMGExCzAJBgNVBAYTAlVT
MRUwEwYDVQQKEwxEaWdpQ2VydCBJbmMxGTAXBgNVBAsTEHd3dy5kaWdpY2VydC5j
b20xIDAeBgNVBAMTF0RpZ2lDZXJ0IEdsb2JhbCBSb290IEcyMIIBIjANBgkqhkiG
9w0BAQEFAAOCAQ8AMIIBCgKCAQEAuzfNNNx7a8myaJCtSnX/RrohCgiN9RlUyfuI
2/Ou8jqJkTx65qsGGmvPrC3oXgkkRLpimn7Wo6h+4FR1IAWsULecYxpsMNzaHxmx
1x7e/dfgy5SDN67sH0NO3Xss0r0upS/kqbitOtSZpLYl6ZtrAGCSYP9PIUkY92eQ
q2EGnI/yuum06ZIya7XzV+hdG82MHauVBJVJ8zUtluNJbd134/tJS7SsVQepj5Wz
tCO7TG1F8PapspUwtP1MVYwnSlcUfIKdzXOS0xZKBgyMUNGPHgm+F6HmIcr9g+UQ
vIOlCsRnKPZzFBQ9RnbDhxSJITRNrw9FDKZJobq7nMWxM4MphQIDAQABo0IwQDAP
BgNVHRMBAf8EBTADAQH/MA4GA1UdDwEB/wQEAwIBhjAdBgNVHQ4EFgQUTiJUIBiV
5uNu5g/6+rkS7QYXjzkwDQYJKoZIhvcNAQELBQADggEBAGBnKJRvDkhj6zHd6mcY
1Yl9PMWLSn/pvtsrF9+wX3N3KjITOYFnQoQj8kVnNeyIv/iPsGEMNKSuIEyExtv4
NeF22d+mQrvHRAiGfzZ0JFrabA0UWTW98kndth/Jsw1HKj2ZL7tcu7XUIOGZX1NG
Fdtom/DzMNU+MeKNhJ7jitralj41E6Vf8PlwUHBHQRFXGU7Aj64GxJUTFy8bJZ91
8rGOmaFvE7FBcf6IKshPECBV1/MUReXgRPTqh5Uykw7+U0b6LJ3/iyK5S9kJRaTe
pLiaWN0bfVKfjllDiIGknibVb63dDcY3fe0Dkhvld1927jyNxF1WW6LZZm6zNTfl
MrY=
-----END CERTIFICATE-----
)EOF";

// Hardware Pinout (Matches Soldered Perfboard)
#define BUS_A_SDA           6
#define BUS_A_SCL           7
#define BUS_B_SDA           5
#define BUS_B_SCL           4
#define DS18B20_PIN         1
#define BUZZER_PIN          10
#define MPU_ADDR            0x68

// Battery/Charging Hardware Hooks (Future Li-Po + TP4056 stage)
#define HAS_BATTERY_ADC     false
#define BATTERY_ADC_PIN     0
#define CHARGING_SENSE_PIN  2

// ============================================================================
// 2. TIMING & CLINICAL THRESHOLDS (FROM PROPOSAL & SRS)
// ============================================================================

#if DEMO_MODE
  const unsigned long TELEMETRY_NORMAL_MS   = 10000;   // 10 s normal (demo)
  const unsigned long TELEMETRY_FAST_MS     = 5000;    // 5 s anomaly
  const unsigned long UNWORN_ALERT_SEC      = 15;      // 15 s unworn triggers Find My Band (demo)
  const unsigned long FALL_STILL_REQUIRED_S = 5;       // 5 s stillness after impact (demo)
#else
  const unsigned long TELEMETRY_NORMAL_MS   = 60000;   // 1 min normal (proposal: 1-5 min)
  const unsigned long TELEMETRY_FAST_MS     = 5000;    // 5 s anomaly (proposal: 5-10 s)
  const unsigned long UNWORN_ALERT_SEC      = 900;     // 15 min unworn (proposal/US-14)
  const unsigned long FALL_STILL_REQUIRED_S = 12;      // 12 s stillness after impact
#endif

const unsigned long MPU_SAMPLE_MS           = 20;      // 50 Hz edge sampling
const unsigned long TEMP_SAMPLE_MS          = 2000;    // Async DS18B20 conversion interval
const unsigned long NTP_SYNC_INTERVAL_MS    = 3600000; // Re-sync RTC via NTP every 1 hour

// Default Clinical Baseline (First 7 Days) for triggering fast telemetry mode
const int   BASELINE_BPM_MIN                = 60;
const int   BASELINE_BPM_MAX                = 100;
const int   BASELINE_SPO2_MIN               = 95;
const float BASELINE_TEMP_MIN               = 32.0f;
const float BASELINE_TEMP_MAX               = 35.0f;

// Edge Detection Thresholds (Calibrate during pilot testing)
const uint32_t IR_CONTACT_THRESHOLD         = 50000;
const float    FALL_IMPACT_G                = 2.6f;    // Sudden acceleration spike
const float    FALL_STILL_TOLERANCE_G       = 0.25f;   // |g - 1.0| tolerance for stillness
const float    FALL_MOVEMENT_CANCEL_G       = 0.50f;   // Active recovery cancels false alarm

// ============================================================================
// 3. OBJECTS & STATIC MQTT BUFFERS
// ============================================================================

WiFiClientSecure net;
MQTTClient mqtt(512);

MAX30105 particleSensor;
RTC_DS3231 rtc;
OneWire oneWire(DS18B20_PIN);
DallasTemperature tempSensor(&oneWire);

// Static buffers so MQTT LWT pointers remain valid for the lifetime of the sketch
static char TOPIC_TELEMETRY[64];
static char TOPIC_EVENT[64];
static char TOPIC_STATUS[64];
static char LWT_PAYLOAD[96];

// ============================================================================
// 4. GLOBAL STATE VARIABLES
// ============================================================================

uint32_t seqNumber = 0;

// Sensor readiness flags
bool hasRTC = false;
bool hasMPU = false;
bool hasMAX = false;
bool hasTemp = false;

// Vital signs & physical state
int      currentBPM       = 0;
int      lastValidBPM     = 76;
int      currentSpO2      = 0;
float    currentTempC     = 0.0f;
bool     tempValid        = false;
int      signalQuality    = 0;     // 0=no contact, 1=poor, 2=fair, 3=good
int      batteryPct       = 100;
bool     isCharging       = false;
bool     isWorn           = false;

// MAX30102 BPM & rolling SpO2 estimation
const byte RATE_SIZE = 4;
byte   rates[RATE_SIZE];
byte   rateSpot = 0;
long   lastBeatMs = 0;
float  dcRed = 0.0f, dcIr = 0.0f;
double sumSqAcRed = 0.0, sumSqAcIr = 0.0;
int    spo2SampleCount = 0;
uint32_t latestIR = 0;

// Sensor Simulation state (MAX30102 & DS18B20)
bool          simWorn        = true;   // Default worn on boot for immediate telemetry demo
bool          simAnomaly     = false;  // Toggle via 'anom on' / 'anom off'
unsigned long lastSimMaxMs   = 0;
unsigned long lastSimTempMs  = 0;
float         simBpmFloat    = 76.0f;
float         simSpo2Float   = 98.0f;
float         simTempFloat   = 33.5f;

// MPU6050 motion & fall state machine
float currentAccelG = 1.0f;
float motionJitterG = 0.0f;        // Smoothed |accel - 1.0| for artifact scoring

enum FallState {
  FALL_IDLE,
  FALL_IMPACT_PEAK,
  FALL_CHECK_STILL,
  FALL_COOLDOWN
};
FallState     fallState          = FALL_IDLE;
unsigned long fallStateStartMs   = 0;
float         fallPeakG          = 0.0f;
int           fallPreBPM         = 0;

// Worn / Unworn & Find My Band state
unsigned long unwornStartMs      = 0;
bool          unwornEventSent    = false;
bool          findMyBandActive   = false;
unsigned long lastBeepCycleMs    = 0;
int           beepSubStep        = 0;
bool          buzzerActive       = false;

// Timing trackers
unsigned long lastMpuMs          = 0;
unsigned long lastTempReqMs      = 0;
bool          tempRequested      = false;
unsigned long lastTelemetryMs    = 0;
unsigned long lastMqttAttemptMs  = 0;
unsigned long lastNtpSyncMs      = 0;
unsigned long lastSerialLogMs    = 0;

// Offline Event Queue (preserves critical events during brief WiFi drops)
struct QueuedMessage {
  bool isEvent;
  char payload[256];
};
const int QUEUE_CAP = 8;
QueuedMessage msgQueue[QUEUE_CAP];
int queueHead = 0, queueTail = 0, queueCount = 0;

// ============================================================================
// 5. HELPER FUNCTIONS: I2C BUS SWITCHING, TIMESTAMP, QUEUE, MPU6050, BUZZER
// ============================================================================

void useBusA() {
  Wire.end();
  delay(5);
  Wire.begin(BUS_A_SDA, BUS_A_SCL);
  Wire.setClock(100000);
}

void useBusB() {
  Wire.end();
  delay(5);
  Wire.begin(BUS_B_SDA, BUS_B_SCL);
  Wire.setClock(100000);
}

void getIsoTimestamp(char* buf, size_t len) {
  if (hasRTC) {
    useBusB();
    DateTime now = rtc.now();
    useBusA();
    snprintf(buf, len, "%04d-%02d-%02dT%02d:%02d:%02dZ",
             now.year(), now.month(), now.day(),
             now.hour(), now.minute(), now.second());
    return;
  }
  struct tm timeinfo;
  if (getLocalTime(&timeinfo, 10)) {
    snprintf(buf, len, "%04d-%02d-%02dT%02d:%02d:%02dZ",
             timeinfo.tm_year + 1900, timeinfo.tm_mon + 1, timeinfo.tm_mday,
             timeinfo.tm_hour, timeinfo.tm_min, timeinfo.tm_sec);
    return;
  }
  snprintf(buf, len, "1970-01-01T00:00:00Z");
}

void syncRtcFromNtp() {
  if (WiFi.status() != WL_CONNECTED) return;
  configTime(0, 0, "pool.ntp.org", "time.nist.gov"); // UTC timestamps ("Z")
  struct tm timeinfo;
  if (getLocalTime(&timeinfo, 3000) && (timeinfo.tm_year + 1900 >= 2025)) {
    if (hasRTC) {
      useBusB();
      rtc.adjust(DateTime(
        timeinfo.tm_year + 1900, timeinfo.tm_mon + 1, timeinfo.tm_mday,
        timeinfo.tm_hour, timeinfo.tm_min, timeinfo.tm_sec
      ));
      useBusA();
    }
    lastNtpSyncMs = millis();
    Serial.println("[NTP] RTC synced to UTC.");
  }
}

void enqueueMessage(bool isEvent, const char* payload) {
  if (queueCount == QUEUE_CAP) {
    queueHead = (queueHead + 1) % QUEUE_CAP;
    queueCount--;
  }
  msgQueue[queueTail].isEvent = isEvent;
  strncpy(msgQueue[queueTail].payload, payload, sizeof(msgQueue[queueTail].payload) - 1);
  msgQueue[queueTail].payload[sizeof(msgQueue[queueTail].payload) - 1] = '\0';
  queueTail = (queueTail + 1) % QUEUE_CAP;
  queueCount++;
}

bool publishOrQueue(bool isEvent, const char* payload) {
  const char* topic = isEvent ? TOPIC_EVENT : TOPIC_TELEMETRY;
  if (mqtt.connected()) {
    if (mqtt.publish(topic, payload, false, 1)) {
      Serial.printf("[MQTT TX QoS1] %s -> %s\n", topic, payload);
      return true;
    }
  }
  Serial.printf("[MQTT OFFLINE] Queued %s\n", isEvent ? "event" : "telemetry");
  enqueueMessage(isEvent, payload);
  return false;
}

void flushOfflineQueue() {
  while (queueCount > 0 && mqtt.connected()) {
    const char* topic = msgQueue[queueHead].isEvent ? TOPIC_EVENT : TOPIC_TELEMETRY;
    if (!mqtt.publish(topic, msgQueue[queueHead].payload, false, 1)) {
      break;
    }
    Serial.printf("[MQTT FLUSH] %s -> %s\n", topic, msgQueue[queueHead].payload);
    queueHead = (queueHead + 1) % QUEUE_CAP;
    queueCount--;
  }
}

bool initMPU6050() {
  Wire.beginTransmission(MPU_ADDR);
  Wire.write(0x6B); // PWR_MGMT_1
  Wire.write(0x00); // Wake up
  if (Wire.endTransmission() != 0) return false;

  // Set accelerometer range to +/-8g (ACCEL_CONFIG = 0x10 -> 4096 LSB/g)
  Wire.beginTransmission(MPU_ADDR);
  Wire.write(0x1C);
  Wire.write(0x10);
  Wire.endTransmission();

  return true;
}

float readMPUAccelG() {
  Wire.beginTransmission(MPU_ADDR);
  Wire.write(0x3B); // ACCEL_XOUT_H
  if (Wire.endTransmission(false) != 0) return 1.0f;

  if (Wire.requestFrom((uint8_t)MPU_ADDR, (uint8_t)6, (uint8_t)true) != 6) return 1.0f;
  int16_t ax = (Wire.read() << 8) | Wire.read();
  int16_t ay = (Wire.read() << 8) | Wire.read();
  int16_t az = (Wire.read() << 8) | Wire.read();

  float gx = ax / 4096.0f;
  float gy = ay / 4096.0f;
  float gz = az / 4096.0f;
  return sqrtf(gx * gx + gy * gy + gz * gz);
}

void updateBuzzer() {
  if (!findMyBandActive || isCharging || isWorn) {
    if (buzzerActive) {
      noTone(BUZZER_PIN);
      buzzerActive = false;
    }
    beepSubStep = 0;
    return;
  }

  // Non-blocking Find My Band double-beep pattern every 3 seconds
  unsigned long now = millis();
  if (beepSubStep == 0 && (now - lastBeepCycleMs >= 3000)) {
    tone(BUZZER_PIN, 2700, 150);
    buzzerActive = true;
    lastBeepCycleMs = now;
    beepSubStep = 1;
  } else if (beepSubStep == 1 && (now - lastBeepCycleMs >= 250)) {
    tone(BUZZER_PIN, 2700, 150);
    buzzerActive = true;
    beepSubStep = 0;
  }
}

void updatePowerStatus() {
#if HAS_BATTERY_ADC
  int raw = analogRead(BATTERY_ADC_PIN);
  float vbat = (raw / 4095.0f) * 3.3f * 2.0f;
  batteryPct = constrain((int)((vbat - 3.3f) / (4.2f - 3.3f) * 100.0f), 0, 100);
  isCharging = (digitalRead(CHARGING_SENSE_PIN) == LOW);
#endif
}

// ============================================================================
// 6. SENSOR PROCESSING: MAX30102, DS18B20 (SIMULATED/REAL), FALL, WORN STATE
// ============================================================================

void pollMAX30102() {
#if SIMULATE_MAX30102
  unsigned long now = millis();
  if (now - lastSimMaxMs < 1000) return;
  lastSimMaxMs = now;

  if (!simWorn) {
    latestIR = 1200 + random(-200, 200);
    currentBPM = 0;
    currentSpO2 = 0;
    return;
  }

  // Realistic IR skin-contact value (drops slightly under heavy real MPU motion)
  long motionPenalty = (long)(motionJitterG * 25000.0f);
  latestIR = constrain(84000L - motionPenalty + random(-1500, 1500), 52000L, 95000L);

  // Target BPM & SpO2 respond to anomaly mode, real MPU6050 movement, and fall events
  float targetBpm  = simAnomaly ? 118.0f : (76.0f + min(motionJitterG * 22.0f, 18.0f));
  float targetSpo2 = simAnomaly ? 91.0f  : 98.0f;

  if (fallState == FALL_IMPACT_PEAK || fallState == FALL_CHECK_STILL || fallState == FALL_COOLDOWN) {
    targetBpm += 24.0f; // Stress response after impact
  }

  // Smooth physiological drift + small natural beat-to-beat variance
  simBpmFloat  = 0.70f * simBpmFloat  + 0.30f * targetBpm  + (random(-15, 16) / 10.0f);
  simSpo2Float = 0.80f * simSpo2Float + 0.20f * targetSpo2 + (random(-4, 5) / 10.0f);

  currentBPM  = constrain((int)roundf(simBpmFloat),  50, 165);
  currentSpO2 = constrain((int)roundf(simSpo2Float), 85, 100);
  if (currentBPM >= 40) lastValidBPM = currentBPM;

#else
  if (!hasMAX) return;

  particleSensor.check();
  while (particleSensor.available()) {
    uint32_t red = particleSensor.getFIFORed();
    uint32_t ir  = particleSensor.getFIFOIR();
    particleSensor.nextSample();

    latestIR = ir;

    if (ir < IR_CONTACT_THRESHOLD) {
      currentBPM = 0;
      currentSpO2 = 0;
      dcRed = 0;
      dcIr = 0;
      sumSqAcRed = 0;
      sumSqAcIr = 0;
      spo2SampleCount = 0;
      continue;
    }

    if (checkForBeat(ir)) {
      long delta = millis() - lastBeatMs;
      lastBeatMs = millis();

      float bpm = 60.0f / (delta / 1000.0f);
      if (bpm >= 40.0f && bpm <= 180.0f) {
        rates[rateSpot++] = (byte)bpm;
        rateSpot %= RATE_SIZE;

        int sum = 0;
        for (byte i = 0; i < RATE_SIZE; i++) sum += rates[i];
        currentBPM = sum / RATE_SIZE;
        if (currentBPM >= 40) lastValidBPM = currentBPM;
      }
    }

    if (dcRed == 0.0f) {
      dcRed = (float)red;
      dcIr  = (float)ir;
    } else {
      dcRed = 0.95f * dcRed + 0.05f * (float)red;
      dcIr  = 0.95f * dcIr  + 0.05f * (float)ir;
    }

    float acRed = (float)red - dcRed;
    float acIr  = (float)ir  - dcIr;
    sumSqAcRed += (double)(acRed * acRed);
    sumSqAcIr  += (double)(acIr * acIr);
    spo2SampleCount++;

    if (spo2SampleCount >= 25) {
      float rmsRed = sqrt(sumSqAcRed / spo2SampleCount);
      float rmsIr  = sqrt(sumSqAcIr  / spo2SampleCount);

      if (dcRed > 1000.0f && dcIr > 1000.0f && rmsIr > 1.0f) {
        float ratio = (rmsRed / dcRed) / (rmsIr / dcIr);
        int estSpO2 = (int)roundf(110.0f - 25.0f * ratio);
        currentSpO2 = constrain(estSpO2, 70, 100);
      }
      sumSqAcRed = 0.0;
      sumSqAcIr  = 0.0;
      spo2SampleCount = 0;
    }
  }
#endif
}

void pollDS18B20() {
#if SIMULATE_DS18B20
  unsigned long now = millis();
  if (now - lastSimTempMs < TEMP_SAMPLE_MS) return;
  lastSimTempMs = now;

  bool wornNow = (latestIR >= IR_CONTACT_THRESHOLD);
  float targetTemp = 29.0f; // Ambient cooling when unworn
  if (wornNow) {
    targetTemp = simAnomaly ? 36.4f : 33.5f; // Fever/elevated vs normal skin baseline (32-35C)
  }

  simTempFloat = 0.55f * simTempFloat + 0.45f * targetTemp + (random(-10, 11) / 100.0f);
  simTempFloat = constrain(simTempFloat, 27.0f, 38.5f);

  currentTempC = simTempFloat;
  tempValid = true;

#else
  if (!hasTemp) return;
  unsigned long now = millis();

  if (!tempRequested && (now - lastTempReqMs >= TEMP_SAMPLE_MS)) {
    tempSensor.requestTemperatures();
    lastTempReqMs = now;
    tempRequested = true;
  } else if (tempRequested && (now - lastTempReqMs >= 800)) {
    float t = tempSensor.getTempCByIndex(0);
    if (t > -50.0f && t < 85.0f) {
      currentTempC = t;
      tempValid = true;
    } else {
      tempValid = false;
    }
    tempRequested = false;
  }
#endif
}

void publishFallCandidateEvent(float peakG, unsigned long stillSec, int preBpm, int postBpm) {
  char ts[32];
  getIsoTimestamp(ts, sizeof(ts));

  JsonDocument doc;
  doc["device_id"]        = DEVICE_ID;
  doc["seq"]              = ++seqNumber;
  doc["ts"]               = ts;
  doc["event"]            = "fall_candidate";
  doc["peak_g"]           = roundf(peakG * 10.0f) / 10.0f;
  doc["still_duration_s"] = stillSec;
  doc["pre_bpm"]          = preBpm;
  doc["post_bpm"]         = postBpm;

  char payload[256];
  serializeJson(doc, payload, sizeof(payload));
  publishOrQueue(true, payload);

  tone(BUZZER_PIN, 2200, 120);
}

void publishBandRemovedEvent(unsigned long unwornSec) {
  char ts[32];
  getIsoTimestamp(ts, sizeof(ts));

  JsonDocument doc;
  doc["device_id"]         = DEVICE_ID;
  doc["seq"]               = ++seqNumber;
  doc["ts"]                = ts;
  doc["event"]             = "band_removed";
  doc["unworn_duration_s"] = unwornSec;
  doc["charging"]          = isCharging;

  char payload[256];
  serializeJson(doc, payload, sizeof(payload));
  publishOrQueue(true, payload);
}

void computeSignalQualityAndWorn() {
  bool irContact = (latestIR >= IR_CONTACT_THRESHOLD);

  bool prevWorn = isWorn;
  if (irContact) {
    isWorn = true;
    unwornStartMs = 0;
    unwornEventSent = false;
    findMyBandActive = false;
  } else {
    isWorn = false;
    if (prevWorn || unwornStartMs == 0) {
      unwornStartMs = millis();
    }
  }

  // Signal Quality Scale (0-3) per Proposal
  if (!irContact) {
    signalQuality = 0; // No skin contact
  } else if (motionJitterG > 0.35f || currentBPM == 0) {
    signalQuality = 1; // Poor (motion artifact or still locking onto pulse)
  } else if (motionJitterG > 0.15f || latestIR < 65000 || currentSpO2 == 0) {
    signalQuality = 2; // Fair
  } else {
    signalQuality = 3; // Good
  }

  // Unworn > threshold & NOT charging -> Find My Band buzzer + event
  if (!isWorn && !isCharging && unwornStartMs > 0) {
    unsigned long unwornSec = (millis() - unwornStartMs) / 1000;
    if (unwornSec >= UNWORN_ALERT_SEC) {
      findMyBandActive = true;
      if (!unwornEventSent) {
        unwornEventSent = true;
        publishBandRemovedEvent(unwornSec);
      }
    }
  } else if (isCharging) {
    // FR-ALR-05: Suppress Find My Band buzzer & band_removed event while charging
    findMyBandActive = false;
    unwornStartMs = 0;
    unwornEventSent = false;
  }
}

void pollMPUAndFallDetection() {
  if (!hasMPU) return;
  unsigned long now = millis();
  if (now - lastMpuMs < MPU_SAMPLE_MS) return;
  lastMpuMs = now;

  currentAccelG = readMPUAccelG();
  float deltaFrom1g = fabsf(currentAccelG - 1.0f);
  motionJitterG = 0.85f * motionJitterG + 0.15f * deltaFrom1g;

  switch (fallState) {
    case FALL_IDLE:
      if (currentAccelG >= FALL_IMPACT_G) {
        fallState = FALL_IMPACT_PEAK;
        fallStateStartMs = now;
        fallPeakG = currentAccelG;
        fallPreBPM = (currentBPM > 0) ? currentBPM : lastValidBPM;
        Serial.printf("[FALL] Impact spike detected: %.2fg\n", fallPeakG);
      }
      break;

    case FALL_IMPACT_PEAK:
      if (currentAccelG > fallPeakG) fallPeakG = currentAccelG;
      if (now - fallStateStartMs >= 1000) {
        fallState = FALL_CHECK_STILL;
        fallStateStartMs = now;
      }
      break;

    case FALL_CHECK_STILL:
      if (deltaFrom1g > FALL_MOVEMENT_CANCEL_G) {
        Serial.println("[FALL] Cancelled (wearer resumed active movement).");
        fallState = FALL_IDLE;
      } else if (deltaFrom1g <= FALL_STILL_TOLERANCE_G) {
        unsigned long stillSec = (now - fallStateStartMs) / 1000;
        if (stillSec >= FALL_STILL_REQUIRED_S) {
          int postBpm = (currentBPM > 0) ? currentBPM : lastValidBPM;
          publishFallCandidateEvent(fallPeakG, stillSec, fallPreBPM, postBpm);
          fallState = FALL_COOLDOWN;
          fallStateStartMs = now;
        }
      }
      break;

    case FALL_COOLDOWN:
      if (now - fallStateStartMs >= 15000) {
        fallState = FALL_IDLE;
      }
      break;
  }
}

// ============================================================================
// 7. ADAPTIVE TELEMETRY & MQTT MANAGEMENT
// ============================================================================

bool isVitalAnomaly() {
  if (fallState != FALL_IDLE) return true;
  if (signalQuality < 2) return false;

  bool bpmAbnormal  = (currentBPM > 0) && (currentBPM < BASELINE_BPM_MIN || currentBPM > BASELINE_BPM_MAX);
  bool spo2Abnormal = (currentSpO2 > 0) && (currentSpO2 < BASELINE_SPO2_MIN);
  bool tempAbnormal = tempValid && (currentTempC < BASELINE_TEMP_MIN || currentTempC > BASELINE_TEMP_MAX);

  return bpmAbnormal || spo2Abnormal || tempAbnormal;
}

void publishTelemetry() {
  char ts[32];
  getIsoTimestamp(ts, sizeof(ts));

  JsonDocument doc;
  doc["device_id"]      = DEVICE_ID;
  doc["seq"]            = ++seqNumber;
  doc["ts"]             = ts;
  doc["bpm"]            = currentBPM;
  doc["spo2"]           = currentSpO2;
  doc["temp"]           = tempValid ? (roundf(currentTempC * 10.0f) / 10.0f) : 0.0f;
  doc["signal_quality"] = signalQuality;
  doc["battery"]        = batteryPct;
  doc["charging"]       = isCharging;
  doc["worn"]           = isWorn;

  char payload[256];
  serializeJson(doc, payload, sizeof(payload));
  publishOrQueue(false, payload);
}

void connectMQTT() {
  if (WiFi.status() != WL_CONNECTED || mqtt.connected()) return;

  unsigned long now = millis();
  if (now - lastMqttAttemptMs < 5000) return;
  lastMqttAttemptMs = now;

  Serial.print("[MQTT] Connecting TLS...");
  if (mqtt.connect(DEVICE_ID, MQTT_USER, MQTT_PASS)) {
    Serial.println(" connected.");

    char ts[32];
    getIsoTimestamp(ts, sizeof(ts));
    JsonDocument statusDoc;
    statusDoc["device_id"] = DEVICE_ID;
    statusDoc["status"]    = "online";
    statusDoc["ts"]        = ts;

    char onlinePayload[128];
    serializeJson(statusDoc, onlinePayload, sizeof(onlinePayload));
    mqtt.publish(TOPIC_STATUS, onlinePayload, true, 1);

    flushOfflineQueue();
  } else {
    Serial.printf(" failed (err=%d)\n", mqtt.lastError());
  }
}

void setupWiFi() {
#if USE_WIFI_MANAGER
  WiFiManager wm;
  wm.setConfigPortalTimeout(120);
  char apName[32];
  snprintf(apName, sizeof(apName), "ElderlyBand-%s", DEVICE_ID);
  Serial.printf("[WiFi] AutoConnect / Portal AP: %s\n", apName);
  wm.autoConnect(apName);
#else
  WiFi.mode(WIFI_STA);
  WiFi.begin(STATIC_SSID, STATIC_PASS);
  unsigned long start = millis();
  while (WiFi.status() != WL_CONNECTED && millis() - start < 15000) {
    delay(250);
  }
#endif

  if (WiFi.status() == WL_CONNECTED) {
    WiFi.setSleep(true);
    Serial.printf("[WiFi] Connected, IP: %s\n", WiFi.localIP().toString().c_str());
    syncRtcFromNtp();
  } else {
    Serial.println("[WiFi] Offline mode (RTC + edge alerts still active).");
  }
}

// ============================================================================
// 8. SERIAL DEMO COMMANDS (FOR TESTING ALL PROPOSAL SCENARIOS)
// ============================================================================

void handleSerialCommands() {
  if (!Serial.available()) return;
  String cmd = Serial.readStringUntil('\n');
  cmd.trim();
  cmd.toLowerCase();

  if (cmd == "charge on") {
    isCharging = true;
    Serial.println("[SIM] Charging = TRUE (Find My Band buzzer suppressed)");
  } else if (cmd == "charge off") {
    isCharging = false;
    Serial.println("[SIM] Charging = FALSE");
  } else if (cmd == "worn on") {
    simWorn = true;
    Serial.println("[SIM] Worn = TRUE (BPM/SpO2 & skin temp active)");
  } else if (cmd == "worn off") {
    simWorn = false;
    Serial.println("[SIM] Worn = FALSE (Unworn timer started, temp cooling)");
  } else if (cmd == "anom on") {
    simAnomaly = true;
    Serial.println("[SIM] Vital Anomaly = TRUE (High BPM / Low SpO2 / High Temp -> FAST 5s mode)");
  } else if (cmd == "anom off") {
    simAnomaly = false;
    Serial.println("[SIM] Vital Anomaly = FALSE (Back to normal baseline)");
  } else if (cmd == "fall") {
    Serial.println("[SIM] Triggering simulated fall_candidate event");
    publishFallCandidateEvent(3.4f, FALL_STILL_REQUIRED_S,
                              lastValidBPM > 0 ? lastValidBPM : 76,
                              currentBPM > 0 ? currentBPM + 22 : 104);
  } else if (cmd == "resetwifi") {
    Serial.println("[WiFi] Clearing saved credentials & restarting...");
    WiFiManager wm;
    wm.resetSettings();
    delay(500);
    ESP.restart();
  } else if (cmd == "status") {
    char ts[32];
    getIsoTimestamp(ts, sizeof(ts));
    Serial.printf("[%s] Worn:%d Chg:%d BPM:%d SpO2:%d Temp:%.1fC SQ:%d G:%.2f MQTT:%d\n",
                  ts, isWorn, isCharging, currentBPM, currentSpO2, currentTempC,
                  signalQuality, currentAccelG, mqtt.connected());
  }
}

// ============================================================================
// 9. SETUP & MAIN LOOP
// ============================================================================

void setup() {
  Serial.begin(115200);
  delay(1500);
  Serial.println("\n=== Elderly Smartband Firmware Boot ===");

  randomSeed(esp_random());

  pinMode(BUZZER_PIN, OUTPUT);
  tone(BUZZER_PIN, 2400, 120); // Single boot chirp

#if HAS_BATTERY_ADC
  pinMode(CHARGING_SENSE_PIN, INPUT_PULLUP);
#endif

  // 1. Bus A: MPU6050 (Real) + MAX30102 (Simulated or Real)
  Wire.begin(BUS_A_SDA, BUS_A_SCL);
  Wire.setClock(100000);

  hasMPU = initMPU6050();
  Serial.println(hasMPU ? "[OK] MPU6050 +/-8g (Bus A)" : "[WARN] MPU6050 not found");

#if SIMULATE_MAX30102
  hasMAX = true;
  latestIR = 84000;
  currentBPM = 76;
  currentSpO2 = 98;
  Serial.println("[OK] MAX30102 Red+IR (Simulated, linked to MPU6050 motion)");
#else
  hasMAX = particleSensor.begin(Wire, I2C_SPEED_STANDARD);
  if (hasMAX) {
    particleSensor.setup(60, 4, 2, 100, 411, 4096);
    Serial.println("[OK] MAX30102 Red+IR (Bus A)");
  } else {
    Serial.println("[WARN] MAX30102 not found");
  }
#endif

  // 2. Bus B: DS3231 RTC, then return Wire to Bus A
  useBusB();
  hasRTC = rtc.begin(&Wire);
  if (hasRTC) {
    if (rtc.lostPower()) rtc.adjust(DateTime(F(__DATE__), F(__TIME__)));
    Serial.println("[OK] DS3231 RTC (Bus B)");
  } else {
    Serial.println("[WARN] DS3231 RTC not found on Bus B");
  }
  useBusA();

  // 3. DS18B20 (Simulated or Real GPIO 1)
#if SIMULATE_DS18B20
  hasTemp = true;
  currentTempC = simTempFloat;
  tempValid = true;
  Serial.println("[OK] DS18B20 Skin Temp (Simulated, linked to worn/anomaly state)");
#else
  tempSensor.begin();
  tempSensor.setWaitForConversion(false);
  hasTemp = (tempSensor.getDeviceCount() > 0);
  Serial.printf("[%s] DS18B20 (GPIO %d)\n", hasTemp ? "OK" : "WARN", DS18B20_PIN);
#endif

  // Prepare MQTT Topics & Last Will (Static Buffers)
  snprintf(TOPIC_TELEMETRY, sizeof(TOPIC_TELEMETRY), "lansia/%s/telemetry", DEVICE_ID);
  snprintf(TOPIC_EVENT,     sizeof(TOPIC_EVENT),     "lansia/%s/event",     DEVICE_ID);
  snprintf(TOPIC_STATUS,    sizeof(TOPIC_STATUS),    "lansia/%s/status",    DEVICE_ID);
  snprintf(LWT_PAYLOAD,     sizeof(LWT_PAYLOAD),
           "{\"device_id\":\"%s\",\"status\":\"offline\"}", DEVICE_ID);

  // Connect WiFi & Sync RTC
  setupWiFi();

  // Configure TLS + MQTT (Port 8883, QoS 1 LWT)
#if VERIFY_TLS_CERT
  net.setCACert(ROOT_CA_PEM);
#else
  net.setInsecure();
#endif

  mqtt.begin(MQTT_HOST, MQTT_PORT, net);
  mqtt.setKeepAlive(30);
  mqtt.setWill(TOPIC_STATUS, LWT_PAYLOAD, true, 1);

  connectMQTT();
  Serial.println("Commands: status | worn on/off | anom on/off | charge on/off | fall | resetwifi");
}

void loop() {
  // 1. Keep MQTT & NTP alive
  if (WiFi.status() == WL_CONNECTED) {
    connectMQTT();
    mqtt.loop();
    if (millis() - lastNtpSyncMs >= NTP_SYNC_INTERVAL_MS) {
      syncRtcFromNtp();
    }
  }

  // 2. Continuous non-blocking edge sensing
  pollMAX30102();
  pollDS18B20();
  pollMPUAndFallDetection();
  updatePowerStatus();
  computeSignalQualityAndWorn();
  updateBuzzer();

  // 3. Adaptive telemetry reporting (Fast 5s on anomaly, Normal 10s demo / 60s prod)
  unsigned long interval = isVitalAnomaly() ? TELEMETRY_FAST_MS : TELEMETRY_NORMAL_MS;
  if (millis() - lastTelemetryMs >= interval) {
    lastTelemetryMs = millis();
    publishTelemetry();
  }

  // 4. Local debug console & Serial test commands
  handleSerialCommands();
  if (millis() - lastSerialLogMs >= 2000) {
    lastSerialLogMs = millis();
    Serial.printf("Worn:%d | SQ:%d | BPM:%d | SpO2:%d%% | Temp:%.2fC | Accel:%.2fg | Mode:%s\n",
                  isWorn, signalQuality, currentBPM, currentSpO2,
                  currentTempC, currentAccelG,
                  isVitalAnomaly() ? "FAST(5s)" : "NORMAL");
  }
}