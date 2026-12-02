/* bop_io.cpp - ver bop_io.h */
#include <Arduino.h>
#include "bop_io.h"

#ifndef ESP_ARDUINO_VERSION_MAJOR
#include "esp_arduino_version.h"
#endif

static const uint32_t BAUD = 921600;
static const int PIN_SERVO[2] = {19, 18};
static const int CANAL[2] = {8, 9};          /* canales LEDC (nucleo 2.x) */
static const int PIN_LED = 2;
static const int PIN_BTN = 0;
static const uint32_t F_PWM = 50;
static const uint8_t RES_BITS = 16;
static bool iniciado = false;

static void iniciar(void) {
  if (iniciado) return;
  iniciado = true;
  Serial.begin(BAUD);
  pinMode(PIN_LED, OUTPUT);
  pinMode(PIN_BTN, INPUT_PULLUP);
  for (int e = 0; e < 2; e++) {
#if defined(ESP_ARDUINO_VERSION_MAJOR) && (ESP_ARDUINO_VERSION_MAJOR >= 3)
    ledcAttach(PIN_SERVO[e], F_PWM, RES_BITS);
#else
    ledcSetup(CANAL[e], F_PWM, RES_BITS);
    ledcAttachPin(PIN_SERVO[e], CANAL[e]);
#endif
  }
}

int32_t bop_io_leer(uint8_t *dst, int32_t maxn) {
  iniciar();
  int k = Serial.available();
  if (k <= 0) return 0;
  if (k > maxn) k = maxn;
  return (int32_t)Serial.read(dst, k);
}

void bop_io_escribir(const uint8_t *src, int32_t n) {
  iniciar();
  Serial.write(src, (size_t)n);
}

void bop_io_servo(int32_t eje, double us) {
  iniciar();
  if (eje < 0 || eje > 1) return;
  if (us < 500.0) us = 500.0;
  if (us > 2500.0) us = 2500.0;
  uint32_t duty = (uint32_t)(us * (double)F_PWM * 65535.0 / 1.0e6 + 0.5);
#if defined(ESP_ARDUINO_VERSION_MAJOR) && (ESP_ARDUINO_VERSION_MAJOR >= 3)
  ledcWrite(PIN_SERVO[eje], duty);
#else
  ledcWrite(CANAL[eje], duty);
#endif
}

int32_t bop_io_boton(void) {
  iniciar();
  return digitalRead(PIN_BTN) == LOW ? 1 : 0;
}

void bop_io_led(int32_t encendido) {
  iniciar();
  digitalWrite(PIN_LED, encendido ? HIGH : LOW);
}

uint32_t bop_io_millis(void) {
  return (uint32_t)millis();
}
