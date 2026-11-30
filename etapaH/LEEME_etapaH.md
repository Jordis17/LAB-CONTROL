# Etapa H — Implementación física desde Simulink

## 1. Qué hay

| Archivo | Qué es |
|---|---|
| `Controller_implementacion.slx` | Copia de `etapaE/Controller_BoP.slx`. El original no se toca. El algoritmo, los parámetros y los tipos (double) son los mismos. Cambian solo la placa (ESP32) y el periodo de ejecución (`Ts_impl` = 1/300 s), porque se ejecuta dentro de un subsistema habilitado una vez por trama. |
| `BoP_Implementation.slx` | El lazo físico sobre la ESP32, sin planta. |
| `bop_io/bop_io.cpp`, `bop_io.h` | Entradas y salidas de la placa: puerto serie a 921600 baudios, PWM de 50 Hz y 16 bits en GPIO19 (X) y GPIO18 (Y), botón BOOT y LED. Los bloques las llaman con `coder.ceval` solo en el código generado. |
| `funciones/h_*.m` | La lógica de los bloques: recepción, supervisor, actuación y telemetría. |
| `funciones/init_Controller_implementacion.m` | `InitFcn` de los dos modelos. |
| `H0_build_Implementation_BoP.m` | Arma los dos modelos por script. |
| `verificacion_octave/` | Prueba de la lógica sin hardware. Comprueba las tramas armadas como en `transmitter.py`, el pulso en reposo (igual al del firmware anterior) y la telemetría leída con el parser de `main_vision.py`. |

**Cadena de `BoP_Implementation.slx`** (todo corre cada `Ts_base` = 1/300 s):

```
Recepcion_serie --> Supervisor --> Control_X / Control_Y --> Actuacion --> servos (PWM)
 (trama 20 B)       (modo, watchdog,  (subsistemas habilitados   (limite 6 deg/cuadro,
                     saltos, referencia) con Controller_implementacion) trim, tabla v3)
                         |                                            |
Boton_BOOT --------------+                          Telemetria (57 B por trama) --> PC
```

- **Recepción:** lee todo lo que llegó y se queda con la trama válida más nueva. Cuenta las que
  descarta y las que tienen checksum malo.
- **Supervisor:** maneja los modos con el botón BOOT: desarmado (LED apagado) → centro (LED
  encendido) → ensayo de escalones (destellos) → desarmado.
  - El ensayo dura 30 s: 5 s en el centro; escalones de 40 mm en +X, −X, +Y y −Y, de 4 s cada uno;
    4 s en el centro; y 5 s más en el centro. Al terminar pasa solo a centro.
  - Sin tramas durante 200 ms, o con la bola perdida, el plato vuelve a horizontal.
  - Si la bola salta más de 60 mm entre cuadros, ese cuadro se ignora (hasta 3 seguidos).
- **Control_X, Control_Y:** se ejecutan una vez por trama nueva. Con `hab` en falso la salida es
  0 y el integrador se reinicia. Eso pasa al arrancar, sin bola, al cambiar de modo y después de
  3 saltos.
- **Actuación:** aplica el límite de 6° por cuadro, suma el nivel del plato (trim {1,5; 0,4}°),
  pasa por la tabla servo–plato v3, limita el comando a ±40° y genera el pulso
  (1500 µs ± 11,1 µs/°).
- **Telemetría:** el mismo formato 0xBC de 57 bytes de antes, así que `main_vision.py` y el CSV
  no cambian. En `tel_modo`, 3 es el ensayo; `tel_banderas` lleva la fase en los bits 4–7.

## 2. Qué correr

1. En MATLAB, desde `etapaH`, correr `H0_build_Implementation_BoP`. La consola debe terminar con
   `Actualizacion del diagrama (Ctrl+D): OK`.
   - Si la compilación para la ESP32 falla por rutas, puede ser el espacio en
     `C:\Claude\LAB CONTROL`. En ese caso, copiar el repositorio a una ruta sin espacios.
2. **Comprobación de seguridad antes de energizar:**
   - Fuente de los servos apagada. Conectar primero la ESP32 por USB.
   - El modelo arranca desarmado y con el plato horizontal. Solo actúa después de presionar BOOT.
   - El comando del servo está limitado a ±40°, y la inclinación pedida a ±10° con un límite de
     6° por cuadro.
   - El watchdog lleva el plato a horizontal si se pierden las tramas durante 200 ms.
   - Fuente de los servos con interruptor y tierra común con la ESP32.
3. En Simulink, abrir `BoP_Implementation.slx` y usar **Hardware → Build, Deploy & Start**.
   Cerrar antes el Monitor serie de Arduino, si estaba abierto. Esperar a que termine la carga.
4. Encender la fuente de los servos. **Con el modelo desarmado, el plato debe quedar horizontal
   igual que con el firmware anterior.** Si queda inclinado o los servos zumban contra el tope,
   apagar y mandarme lo que pasó.
5. En la PC con Linux, correr `main_vision.py` como siempre (README). La consola debe mostrar
   `ESP32 PID (desarmado)` y la telemetría.
6. Con la bola en el plato:
   - BOOT una vez: modo centro. Dejar unos 60 s; si quieren, empujar la bola un par de veces.
   - BOOT otra vez: ensayo de escalones de 30 s. Al terminar queda en centro.
   - Para repetir el ensayo: BOOT dos veces (desarmado → centro) y otra vez (ensayo). Hacer 3
     ensayos.
7. Copiar los CSV de `logs/` a `datos_prototipo/etapaH/` y subirlos, con
   `resultados/H0_consola.txt` y los dos `.slx`. Agregar una imagen (PNG o PDF) del nivel
   superior de `BoP_Implementation.slx`.

## 3. Qué es igual y qué cambia respecto del firmware anterior

**Es igual:** la trama, el watchdog, el filtro de saltos, el límite de velocidad, el trim, la
tabla, los pines, el formato de la telemetría y los escalones del ensayo.

**Cambia:** el controlador es el modelo verificado en SIL y PIL (`Controller_BoP`), sin la zona de
tolerancia de 5 mm, el tope del integrador ni su descarga lejos de la referencia. Además, el
controlador se ejecuta apenas llega la trama, porque el modelo corre cada 3,3 ms.

**No incluido:** el modo círculo, que necesitaba términos que no están en el controlador
verificado.
