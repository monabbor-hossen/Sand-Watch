#include <Arduino.h>
#include <WiFi.h>
#include <WebServer.h>
#include <BLEDevice.h>
#include <BLEServer.h>
#include <BLEUtils.h>
#include <BLE2902.h>
#include <ArduinoJson.h>
#include <LittleFS.h>
#include <Adafruit_NeoPixel.h>
#include <Adafruit_MPU6050.h>
#include "DHT.h"

// ==========================================
// Hardware Configuration
// ==========================================
#define PIN_NEOPIXEL 4
#define NUMPIXELS 42
#define I2C_SDA 23
#define I2C_SCL 22
#define PIN_DHT 13
#define DHTTYPE DHT11

Adafruit_NeoPixel pixels(NUMPIXELS, PIN_NEOPIXEL, NEO_GRB + NEO_KHZ800);
Adafruit_MPU6050 mpu;
DHT dht(PIN_DHT, DHTTYPE);

// ==========================================
// Device Identity & State
// ==========================================
String deviceId = "HG-"; 
String deviceName = "Smart Hourglass";

enum TimerState { IDLE, RUNNING, PAUSED, COMPLETED };
TimerState currentTimerState = IDLE;

unsigned long totalTimerMs = 0;
unsigned long remainingTimerMs = 0;
unsigned long lastTickTime = 0;

float currentTemp = 0.0;
float currentHum = 0.0;
bool isFlipped = false;

// LED Settings & Animation State
uint32_t colorSand = pixels.Color(205, 80, 0);   // Hex #cd5000 (Copper Orange)
uint32_t colorMoving = pixels.Color(255, 150, 0); 
uint32_t colorOff = pixels.Color(0, 0, 0);
uint8_t brightness = 65; // Percentage

int currentGrain = 0;
int currentStep = 0;
unsigned long lastStepTime = 0;

// ==========================================
// Sand Animation Arrays
// ==========================================
const int topErosionNormal[21] = {
    38, 39, 37, 40, 33, 36, 41, 34, 32, 28, 29, 35, 31, 27, 30, 25, 26, 24, 22, 23, 21
};

const int dropPathsNormal[21][7] = {
    {20, 18, 16, 12, 8, 2, -1}, {20, 19, 16, 13, 8, 3, -1}, {20, 18, 16, 12, 8, -1, -1},
    {20, 19, 16, 12, 9, 1, -1}, {20, 18, 16, 13, 7, 4, -1}, {20, 19, 16, 12, 9, -1, -1},
    {20, 18, 16, 13, 7, -1, -1}, {20, 19, 16, 12, -1, -1, -1}, {20, 18, 16, 13, -1, -1, -1},
    {20, 19, 16, -1, -1, -1, -1}, {20, 18, 17, 11, 10, 0, -1}, {20, 19, 15, 14, 6, 5, -1},
    {20, 18, 17, 11, 10, -1, -1}, {20, 19, 15, 14, 6, -1, -1}, {20, 18, 17, 11, -1, -1, -1},
    {20, 19, 15, 14, -1, -1, -1}, {20, 18, 17, -1, -1, -1, -1}, {20, 19, 15, -1, -1, -1, -1},
    {20, 18, -1, -1, -1, -1, -1}, {20, 19, -1, -1, -1, -1, -1}, {20, -1, -1, -1, -1, -1, -1}
};

const int topErosionFlipped[21] = {
    2, 3, 1, 4, 8, 0, 5, 9, 7, 12, 13, 10, 6, 11, 14, 16, 17, 15, 18, 19, 20
};

const int dropPathsFlipped[21][7] = {
    {21, 22, 25, 28, 33, 38, -1}, {21, 23, 25, 29, 33, 39, -1}, {21, 22, 25, 28, 33, -1, -1},
    {21, 23, 25, 28, 34, 37, -1}, {21, 22, 25, 29, 32, 40, -1}, {21, 23, 25, 28, 34, -1, -1},
    {21, 22, 25, 29, 32, -1, -1}, {21, 23, 25, 28, -1, -1, -1}, {21, 22, 25, 29, -1, -1, -1},
    {21, 23, 25, -1, -1, -1, -1}, {21, 22, 26, 27, 35, 36, -1}, {21, 23, 24, 30, 31, 41, -1},
    {21, 22, 26, 27, 35, -1, -1}, {21, 23, 24, 30, 31, -1, -1}, {21, 22, 26, 27, -1, -1, -1},
    {21, 23, 24, 30, -1, -1, -1}, {21, 22, 26, -1, -1, -1, -1}, {21, 23, 24, -1, -1, -1, -1},
    {21, 22, -1, -1, -1, -1, -1}, {21, 23, -1, -1, -1, -1, -1}, {21, -1, -1, -1, -1, -1, -1}
};

// ==========================================
// Network & BLE Globals
// ==========================================
WebServer server(80);
BLECharacteristic* pCharacteristic = NULL;
bool bleConnected = false;

// ==========================================
// Function Prototypes
// ==========================================
void handleCommand(String jsonPayload);
void sendAcknowledgment(String commandId, String status, String message);
void drawStaticEnvironment();
void updateAnimation();
void playAlarm();

// ==========================================
// JSON Command Parser 
// ==========================================
void handleCommand(String jsonPayload) {
    StaticJsonDocument<512> doc;
    DeserializationError error = deserializeJson(doc, jsonPayload);

    if (error) {
        Serial.println(F("JSON Parse Failed"));
        return;
    }

    String commandId = doc["commandId"] | "unknown";
    String targetDevice = doc["deviceId"] | "";
    String command = doc["command"] | "";

    if (targetDevice != deviceId && targetDevice != "") {
        return; // Ignore commands meant for other devices
    }

    if (command == "set_timer") {
        long durationSec = doc["payload"]["durationSeconds"] | 0;
        bool autoStart = doc["payload"]["autoStart"] | false;
        
        totalTimerMs = durationSec * 1000;
        remainingTimerMs = totalTimerMs;
        currentTimerState = autoStart ? RUNNING : PAUSED;
        currentGrain = 0;
        currentStep = 0;
        lastTickTime = millis();
        
        drawStaticEnvironment();
        sendAcknowledgment(commandId, "accepted", "Timer set");
    } 
    else if (command == "start") {
        if (remainingTimerMs > 0) {
            currentTimerState = RUNNING;
            lastTickTime = millis();
            sendAcknowledgment(commandId, "accepted", "Timer started");
        }
    }
    else if (command == "pause") {
        currentTimerState = PAUSED;
        sendAcknowledgment(commandId, "accepted", "Timer paused");
    }
    else if (command == "reset") {
        remainingTimerMs = totalTimerMs;
        currentTimerState = PAUSED;
        currentGrain = 0;
        currentStep = 0;
        drawStaticEnvironment();
        sendAcknowledgment(commandId, "accepted", "Timer reset");
    }
    else if (command == "set_settings") {
        brightness = doc["payload"]["brightness"] | brightness;
        pixels.setBrightness((brightness * 255) / 100);
        pixels.show();
        sendAcknowledgment(commandId, "accepted", "Settings updated");
    }
}

void sendAcknowledgment(String commandId, String status, String message = "") {
    StaticJsonDocument<256> doc;
    doc["commandId"] = commandId;
    doc["deviceId"] = deviceId;
    doc["status"] = status;
    if (message != "") doc["message"] = message;

    String response;
    serializeJson(doc, response);
    
    if (bleConnected && pCharacteristic != NULL) {
        pCharacteristic->setValue(response.c_str());
        pCharacteristic->notify();
    }
}

void broadcastTelemetry() {
    StaticJsonDocument<256> doc;
    doc["deviceId"] = deviceId;
    doc["state"] = (currentTimerState == RUNNING) ? "running" : 
                   (currentTimerState == PAUSED) ? "paused" : 
                   (currentTimerState == COMPLETED) ? "completed" : "idle";
    doc["remainingMs"] = remainingTimerMs;
    doc["temp"] = currentTemp;
    doc["hum"] = currentHum;
    doc["isFlipped"] = isFlipped;

    String telemetry;
    serializeJson(doc, telemetry);
    
    if (bleConnected && pCharacteristic != NULL) {
        pCharacteristic->setValue(telemetry.c_str());
        pCharacteristic->notify();
    }
}

// ==========================================
// BLE Callbacks (Fixed for Core 3.x)
// ==========================================
class ServerCallbacks: public BLEServerCallbacks {
    void onConnect(BLEServer* pServer) { bleConnected = true; }
    void onDisconnect(BLEServer* pServer) { 
        bleConnected = false; 
        BLEDevice::startAdvertising(); 
    }
};

class CharacteristicCallbacks: public BLECharacteristicCallbacks {
    void onWrite(BLECharacteristic *pChar) {
        // FIXED: getValue() returns an Arduino String in modern ESP32 cores
        String rxValue = pChar->getValue(); 
        if (rxValue.length() > 0) {
            handleCommand(rxValue);
        }
    }
};

// ==========================================
// Hotspot Web API
// ==========================================
void handleApiPost() {
    if (server.hasArg("plain")) {
        String body = server.arg("plain");
        handleCommand(body);
        server.send(200, "application/json", "{\"status\":\"received\"}");
    } else {
        server.send(400, "text/plain", "Bad Request");
    }
}

void handleApiGetStatus() {
    StaticJsonDocument<256> doc;
    doc["deviceId"] = deviceId;
    doc["state"] = currentTimerState;
    doc["remainingMs"] = remainingTimerMs;
    doc["temp"] = currentTemp;
    doc["hum"] = currentHum;
    
    String response;
    serializeJson(doc, response);
    server.send(200, "application/json", response);
}

// ==========================================
// Hardware Setup
// ==========================================
void setup() {
    Serial.begin(115200);
    
    uint64_t chipid = ESP.getEfuseMac(); 
    uint16_t chip = (uint16_t)(chipid >> 32);
    deviceId += String(chip, HEX);
    
    if (!LittleFS.begin(true)) {
        Serial.println("LittleFS Mount Failed");
    }

    pixels.begin();
    pixels.setBrightness((brightness * 255) / 100);
    pixels.show();
    
    dht.begin();
    Wire.begin(I2C_SDA, I2C_SCL);
    mpu.begin(0x68);

    WiFi.mode(WIFI_AP);
    WiFi.softAP(deviceId.c_str(), "12345678"); 
    server.on("/api/command", HTTP_POST, handleApiPost);
    server.on("/api/status", HTTP_GET, handleApiGetStatus);
    server.begin();

    BLEDevice::init(deviceId.c_str());
    BLEServer *pServer = BLEDevice::createServer();
    pServer->setCallbacks(new ServerCallbacks());
    BLEService *pService = pServer->createService("4fafc201-1fb5-459e-8fcc-c5c9c331914b");
    pCharacteristic = pService->createCharacteristic(
        "beb5483e-36e1-4688-b7f5-ea07361b26a8",
        BLECharacteristic::PROPERTY_READ | BLECharacteristic::PROPERTY_WRITE | BLECharacteristic::PROPERTY_NOTIFY
    );
    pCharacteristic->addDescriptor(new BLE2902());
    pCharacteristic->setCallbacks(new CharacteristicCallbacks());
    pService->start();
    BLEAdvertising *pAdvertising = BLEDevice::getAdvertising();
    pAdvertising->addServiceUUID("4fafc201-1fb5-459e-8fcc-c5c9c331914b");
    BLEDevice::startAdvertising();

    Serial.println("System Ready. ID: " + deviceId);
}

// ==========================================
// Non-Blocking Loop
// ==========================================
void loop() {
    unsigned long currentMillis = millis();
    
    // 1. Maintain Webserver Background Tasks
    server.handleClient();

    // 2. Process Timer Logic safely
    if (currentTimerState == RUNNING) {
        unsigned long elapsed = currentMillis - lastTickTime;
        lastTickTime = currentMillis;
        
        if (remainingTimerMs > elapsed) {
            remainingTimerMs -= elapsed;
            updateAnimation(); // Non-blocking sand calculation
        } else {
            remainingTimerMs = 0;
            currentTimerState = COMPLETED;
            playAlarm();
            broadcastTelemetry();
        }
    }

    // 3. Poll Sensors every 2 seconds
    static unsigned long lastSensorRead = 0;
    if (currentMillis - lastSensorRead >= 2000) {
        lastSensorRead = currentMillis;
        
        float t = dht.readTemperature();
        float h = dht.readHumidity();
        if (!isnan(t) && !isnan(h)) {
            currentTemp = t;
            currentHum = h;
        }
        
        sensors_event_t a, g, temp;
        mpu.getEvent(&a, &g, &temp);
        
        bool newFlippedState = (a.acceleration.y < -4.0) ? true : (a.acceleration.y > 4.0 ? false : isFlipped);
        if (newFlippedState != isFlipped) {
            isFlipped = newFlippedState;
            currentGrain = 21 - currentGrain; // Adjust sand for flip
            if(currentGrain < 0) currentGrain = 0;
            if(currentGrain > 21) currentGrain = 21;
            drawStaticEnvironment();
            broadcastTelemetry();
        }
    }
    
    // 4. Periodic Telemetry Broadcast
    static unsigned long lastTelemetry = 0;
    if (currentMillis - lastTelemetry >= 5000) {
        lastTelemetry = currentMillis;
        broadcastTelemetry();
    }
}

// ==========================================
// Visual Logic
// ==========================================
void drawStaticEnvironment() {
    pixels.clear();
    const int* currentTopErosion = isFlipped ? topErosionFlipped : topErosionNormal;
    const int (*currentDropPaths)[7] = isFlipped ? dropPathsFlipped : dropPathsNormal;

    for(int i = currentGrain; i < 21; i++) {
        pixels.setPixelColor(currentTopErosion[i], colorSand);
    }

    for(int i = 0; i < currentGrain; i++) {
        int endNode = -1;
        for(int s = 0; s < 7; s++) {
            if(currentDropPaths[i][s] != -1) endNode = currentDropPaths[i][s];
        }
        if (endNode != -1) pixels.setPixelColor(endNode, colorSand);
    }
    pixels.show();
}

void updateAnimation() {
    if (currentGrain >= 21) return;

    unsigned long grainInterval = totalTimerMs / 21;
    const int* currentTopErosion = isFlipped ? topErosionFlipped : topErosionNormal;
    const int (*currentDropPaths)[7] = isFlipped ? dropPathsFlipped : dropPathsNormal;

    // Count how many valid LED steps exist in this grain's path
    int stepCount = 0;
    for(int s = 0; s < 7; s++) {
        if(currentDropPaths[currentGrain][s] != -1) stepCount++;
    }
    
    if(stepCount == 0) return; // Safeguard

    unsigned long stepDelay = grainInterval / stepCount;

    // Execute state machine step based on elapsed time
    if (millis() - lastStepTime >= stepDelay) {
        lastStepTime = millis();
        
        // Turn off top erosion pixel on first step
        if (currentStep == 0) {
            pixels.setPixelColor(currentTopErosion[currentGrain], colorOff);
        }
        
        // Turn off previous moving pixel
        if (currentStep > 0) {
            int prevPixel = currentDropPaths[currentGrain][currentStep - 1];
            pixels.setPixelColor(prevPixel, colorOff);
        }
        
        // Light up current pixel
        int currentPixel = currentDropPaths[currentGrain][currentStep];
        
        if (currentStep == stepCount - 1) {
            // Last step - becomes permanent sand
            pixels.setPixelColor(currentPixel, colorSand);
            currentGrain++;
            currentStep = 0; // Reset for next grain
        } else {
            // Still moving down the path
            pixels.setPixelColor(currentPixel, colorMoving);
            currentStep++;
        }
        
        pixels.show();
    }
}

void playAlarm() {
    // Audio PAM8403 logic goes here (read .mp3 or .wav from LittleFS)
    Serial.println("Timer Completed! Playing Alarm...");
}