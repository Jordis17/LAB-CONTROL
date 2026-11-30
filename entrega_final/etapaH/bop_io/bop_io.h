/* bop_io.h - Entradas y salidas de la ESP32 para BoP_Implementation.slx
 *
 * Funciones de bajo nivel que llaman los bloques MATLAB Function del modelo
 * (coder.ceval) solo en el codigo generado:
 *   puerto serie (USB, 921600 baud), PWM de 50 Hz de los dos servos con
 *   resolucion de 16 bits (0,3 us), boton BOOT (GPIO0), LED (GPIO2) y millis().
 * Pines: servo X en GPIO19, servo Y en GPIO18 (los del prototipo).
 */
#ifndef BOP_IO_H
#define BOP_IO_H
#include <stdint.h>
#ifdef __cplusplus
extern "C" {
#endif

int32_t  bop_io_leer(uint8_t *dst, int32_t maxn);            /* bytes leidos (sin esperar) */
void     bop_io_escribir(const uint8_t *src, int32_t n);
void     bop_io_servo(int32_t eje, double us);                /* eje 0 = X, 1 = Y; pulso en us */
int32_t  bop_io_boton(void);                                  /* 1 = presionado */
void     bop_io_led(int32_t encendido);
uint32_t bop_io_millis(void);

#ifdef __cplusplus
}
#endif
#endif
