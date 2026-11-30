# Estado del proyecto — Ball on Plate (EL5409, II Sem 2026)

> Archivo vivo (CLAUDE.md, sección 6). Se actualiza al cerrar cada etapa.
> Última actualización: **2026-11-03**, sesión 1 (Etapas A, C, D y E escritas y probadas en Octave hasta donde se puede sin Simulink; B aplazada).

---

## 1. Entorno de trabajo

| Ítem | Estado |
|---|---|
| Dónde corre Claude Code | Nube (contenedor Linux). Repo `Jordis17/LAB-CONTROL`, rama `claude/great-bell-pprlzs`. |
| `matlab -batch "ver"` | **No disponible** (`matlab: command not found`, 2026-11-03). |
| Modo de trabajo | **"MATLAB no disponible"** (CLAUDE.md 0.2). La IA escribe los `.m` y construye los `.slx` con scripts `build_*.m`; el equipo los corre en la computadora con MATLAB y sube la salida de consola y los archivos generados. Nada se reporta como ejecutado si no hay salida real. |
| Versión de MATLAB y toolboxes | **MATLAB R2026a Update 5 en la PC con Linux** (Ubuntu 22.04), salida en `ver_matlab.txt` (2026-11-06): MATLAB, Simulink, MATLAB Coder, Simulink Coder, Embedded Coder, Control System Toolbox (y otros que no se usan). `mex -setup C` → gcc. **Falta** el Simulink Support Package for Arduino Hardware (para PIL, Etapa G). |
| Python / visión | Pipeline en `proyecto_ControlDIP-develop/` (corre en la PC Linux del montaje). Sin ejecutar sobre el montaje real todavía. |

## 2. Etapas

| Etapa | Estado |
|---|---|
| A — Modelo de la planta | **Corrida en MATLAB R2026a (2026-11-06)**, resultados en `etapaA/resultados/`, iguales a Octave: pendiente 0,3429 °/°, ceros de Xm/Θ en ±j22,372 rad/s, jacobiano con error de 1,7e-13, polos de `c2d` iguales a `bop_discretizar`. Falta reemplazar la geometría de diseño con lo que salga de B (h_sup). |
| B — Identificación y validación | **En curso (2026-11-06).** Actuador ya medido (tabla servo → plato). Scripts B1 (rodadura: c y f, con validación) y B2 (medición con el plato inclinado: h_sup) escritos y probados en Octave con datos sintéticos (no se suben). Faltan los ensayos en el prototipo. Ver `etapaB/LEEME_etapaB.md`. |
| C — Diseño del controlador | **Corrida en MATLAB (2026-11-06)**: Kp 0,03412 °/mm, Kd 0,02588 °/(mm/s), Ki 0,02275 °/(mm·s), θ_lim 10°, PM 40,9°, GM +11,8/−12,6 dB, estable. Provisional hasta tener la Etapa B. |
| D — MIL | **Corrida en MATLAB (2026-11-06)** con el actuador medido: D1 cumple R1–R4 (ts 1,30 s, Mp 4,4 %, ess 0,18 mm, max 102,7 mm). Robustez: no cumple ts con retardo de 120 ms (3,03 s), ruido de 2 mm (4,9 s) ni firmware sin tabla (4,7 s, Mp 23,8 %). Provisional hasta tener la Etapa B. |
| E — Preparación y generación de código | **Completada (2026-11-06, MATLAB R2026a).** `Controller_BoP.slx` separado de la planta (12 entradas al bloque, 3 salidas). E1: igual al MIL bit a bit. Code Generation Advisor: 0 Fail, 5 Warning justificados. E2: código generado e inspección PASS; tabla modelo ↔ código en `etapaE/tabla_modelo_codigo.md`; el código C compilado con gcc reproduce el MIL (diferencia ≤ 4e-11 rad, por el redondeo de los CSV). |
| F — SIL | **Completada (2026-11-06, MATLAB R2026a).** Banco `BoP_Test_SIL.slx` (ramas Normal y SIL, dos ejes, una planta por rama). **PASS: diferencia 0 e igualdad exacta en 271/271 muestras** de th_cmd, I, saturado y de la planta. Para compilar SIL hizo falta E3 (configuración de hardware; modelo v1.2, E1 y E2 repetidos, código idéntico). Limitación: el ensayo no satura (la saturación se verificó en E1). Ver `etapaF/LEEME_etapaF.md`. |
| G — PIL | **Completada (2026-11-06, MATLAB R2026a + ESP32-D0WD-V3).** El paquete de Arduino no habilita PIL para la ESP32 (`IsPilSupported = 0`; G0, G0b, G0c). **Alternativa de ingeniería:** PIL propio. El código de `etapaE/codigo_generado` (idéntico byte a byte) se compila con Xtensa y corre en la ESP32 con un sketch puente serie (G3). **G4** (controlador solo vs MIL, D1 y D2 con 9 cuadros saturados) y **G5** (lazo cerrado de dos ejes, Normal vs PIL, 271 muestras): **PASS con igualdad exacta**. `_step`: 7,5 µs de mediana y 31,3 µs como máximo (0,094 % de Ts). Ver `etapaG/LEEME_etapaG.md`. |
| H — Implementación física | No iniciada |

## 3. Parámetros conocidos (de CLAUDE.md sección 0 y `docs/`)

Ningún valor de esta tabla viene de una identificación. Las columnas de estado son las del equipo.

| Parámetro | Valor | Estado | Fuente |
|---|---|---|---|
| Plato | 300 × 300 mm, acrílico 3 mm, borde 12 mm | Construido | CLAUDE.md 0.1 |
| Rango útil del centro de la bola | ±127 mm por eje | Calculado de la geometría | CLAUDE.md 0 |
| Bola | Ø 40 mm (r = 20 mm), masa 34 g | Medido | CLAUDE.md 0.1 |
| Coeficiente de rodadura c = 1/(1 + J/(m r²)) | 5/7 ≈ 0,714 nominal; estimado 0,685–0,714 | PENDIENTE identificar (Etapa B) | CLAUDE.md 0.1 |
| Brazo del servo r | 24 mm | DISEÑO | CLAUDE.md 0.1, artefacto del ensamble |
| Lado del brazo en neutro | Apunta hacia el centro del plato: eje del servo en x = 94 mm, punta en x = 70 mm (`sigma_brazo = −1`) | DISEÑO | Artefacto "Ensamble Ball on Plate" |
| Distancia centro del plato → rótula d | 70 mm (+X y +Y) | Diseñado | CLAUDE.md 0.1 |
| Relación servo → plato | ±45° servo ≈ ±14° plato; ≈0,34 °/° cerca del centro; no lineal | Calculada; verificar en el prototipo | CLAUDE.md 0 |
| Servo | Tower Pro MG90D (confirmar; `componentes.xlsx` dice MG90S). 0,10 s/60° a 4,8 V; 0,08 s/60° a 6 V; carrera ±45° | Hoja de datos | CLAUDE.md 0 |
| Tensión de alimentación de los servos | 4,8 V usado en el modelo | **SUPUESTO** conservador (define la velocidad: 4,8 V o 6 V) | — |
| Cotas del ensamble (desde la cara superior de la base) | cara inferior del plato 215,4 mm; pivote de la junta ≈169,4 mm (aprox.); pivote de las rótulas 195,6 mm; eje de los servos 33,4 mm; distancia entre las bolas de la cadena 162,2 mm | Diseño | `docs/mecanica-decisiones-y-medidas.md` |
| Altura del centro de la bola sobre el pivote de la junta, h | 69 mm (215,4 + 3 + 20 − 169,4) | DISEÑO; el propio ensamble supone el pivote a media altura de la junta | `docs/`, artefacto del ensamble |
| Periodo de muestreo Ts | 33,3 ms nominal (30 fps, piso del hardware) | PENDIENTE medir (`run_benchmark.py --period`) | CLAUDE.md 0 |
| Latencia de extremo a extremo | estimación a priori de 60 a 90 ms + dinámica del servo | PENDIENTE medir (`run_benchmark.py --latency`) | CLAUDE.md 0 |
| Cámara | **Redragon Fobos GW600** (corregido por el equipo, 2026-11-03): 720p, 30 fps máx., FOV diagonal 68,6°, foco fijo 50 cm–∞ (fichas de tiendas) | Dato del equipo | CLAUDE.md 0 |
| Ruido de medición σ | 1 mm en `config.py` es un marcador | PENDIENTE medir (`medir_ruido.py`) | `config.py` |
| Signo de Y (`INVERT_Y`) | — | PENDIENTE verificar | `config.py` |
| Fricción de rodadura, holguras, desnivel del plato en reposo | — | PENDIENTE medir | CLAUDE.md 0.1 |
| Requisitos | R1 ts ≤ 3 s, R2 Mp ≤ 20 %, R3 ess ≤ 3 mm (ensayo 100 mm → 0); R4 \|x\| ≤ 127 mm; diseño PM ≥ 40°, GM ≥ 6 dB | **DECISIÓN DE INGENIERÍA** (propuestos por la IA, aceptados por el equipo; no hay enunciado) | `etapaC/C0_requisitos_BoP.m` |
| Placa ESP32 | Placa de desarrollo ESP32 de 38 pines con módulo ESP-32 tipo WROOM-32 (FCC ID 2BB77-ESP32-32X), USB–serie **CP2102**, micro-USB, AMS1117 de 3,3 V. En el Arduino IDE: "ESP32 Dev Module" | Identificada por foto (2026-11-04) | Foto del equipo |
| Prueba de servos | Ambos servos responden con `prueba_servos.ino` (GPIO18 y GPIO19, fuente externa). Brazos ajustados a mano para que con el neutro (1500 µs, comando `C`) el plato quede lo más horizontal posible | **Hecho por el equipo (2026-11-04)**. Pendiente: sentido de giro por eje, desnivel residual medido con inclinómetro, tensión de la fuente | Equipo |
| Conexiones ESP32–servos | Servo X en GPIO18 y servo Y en GPIO19 (con 330 Ω), servos con fuente externa de 5–6 V y ≥ 3 A, GND común, ESP32 por USB | DISEÑO | `docs/conexiones_esp32_servos.html` |

## 4. Decisiones pendientes

| Decisión | Afecta a | Notas |
|---|---|---|
| Cambiar `PROCESS_ACCEL_STD` de 1500 a 500 en `proyecto_ControlDIP-develop/src/config.py` | Pipeline, C, D, H | Lo pide el diseño de la Etapa C (con 1500 el plato tiembla 0,67° en reposo). **No se tocó `config.py`**: decide el equipo, idealmente después de medir el ruido. |
| Dinámica real del servo (ωn = 50 rad/s es un supuesto) | C, D | Medir con el prototipo (escalón de comando, registro de la cámara). |
| ~~Ruta PIL si el paquete de soporte no habilita PIL para ESP32~~ | G | **Resuelto (2026-11-06):** no lo habilita; se usó un PIL propio (ver Etapa G). |

**Decisiones tomadas**

| Decisión | Justificación | Fecha |
|---|---|---|
| Sin enunciado oficial por ahora. El objetivo del equipo es que el sistema funcione y documentarlo después. Los requisitos los fija el equipo cuando haga falta (Etapa C). | Indicación del equipo | 2026-11-03 |
| La salida del controlador es la **inclinación del plato** (θx, θy); la cinemática inversa va en un bloque aparte. | Propuesta de la IA; el equipo aprobó el plan con un "ok". El modelo de la planta queda casi lineal en θ y la no linealidad del mecanismo se aísla y se verifica sola. **Confirmarlo explícitamente** antes de la Etapa C. | 2026-11-03 |
| Etapa A sin toolboxes: modelo lineal y discretización escritos a mano (`bop_discretizar`). | Todavía no se conoce la instalación de MATLAB; si está Control System Toolbox, A2 compara con `c2d`. | 2026-11-03 |
| Umbral de validez del modelo lineal: error de trayectoria < 5 % de max\|x\| (decisión de ingeniería). | Ningún documento lo fija. | 2026-11-03 |
| Sin prototipo disponible por ahora: la Etapa A usa la geometría del **diseño** (artefacto "Ensamble Ball on Plate" + `docs/`) y 4,8 V para los servos. | Indicación del equipo. Las mediciones reemplazan estos valores cuando haya prototipo. | 2026-11-03 |
| **Avanzar a C y D sin cerrar A ni hacer B**, con el modelo del diseño. Todo lo de C y D queda como provisional y se rehace después de B. | Indicación del equipo ("sigamos con las que se pueden realizar"). Es una excepción a la regla de una etapa a la vez (CLAUDE.md 4). | 2026-11-03 |
| Requisitos R1–R4 y criterios PM ≥ 40°, GM ≥ 6 dB (ver tabla de parámetros). | Propuestos por la IA, aceptados por el equipo. | 2026-11-03 |
| Etapa E: `Controller_BoP.slx` de **un eje**, código *Reusable function* (el firmware lo instancia dos veces), double, parámetros `Simulink.Parameter` ExportedGlobal, entrada `habilitado` (arranque, sin bola, watchdog), hardware "Generic → 32-bit Embedded Processor" hasta conocer la placa. | Separación del algoritmo y de la planta, como en el Proyecto 1; la placa ESP32 exacta está PENDIENTE. | 2026-11-03 |
| Ley de control en una sola función (`etapaC/funciones/bop_ley_control.m`) que usan el MIL y el bloque del modelo. | Una sola fuente del algoritmo. El cambio en el MIL se verificó en Octave: resultados idénticos bit a bit (diferencia 0 en θ, I y trayectoria) en dos casos. | 2026-11-03 |
| El controlador usa la velocidad del Kalman (v̂) como término derivativo. | Ya la calcula el pipeline y no agrega otro filtro ni más atraso. Interfaz por eje: entra (r, x̂, v̂), sale θ_cmd. | 2026-11-03 |
| Estructura: PD por asignación de polos + integral con **integración condicional** (4 cuadros con \|v̂\| < 25 mm/s), error recortado a ±30 mm, clamping y saturación a ±12°. | El PD no corrige el desnivel y el PID clásico da ~38 % de sobreimpulso (`etapaC/LEEME_etapaC.md`). | 2026-11-03 |

## 5. Discrepancias y observaciones

1. **Enunciado oficial del proyecto final ausente.** `Intrucciones.txt` está vacío (0 bytes). Hasta tenerlo, cualquier requisito que no esté en CLAUDE.md se marca como conocimiento adicional de ingeniería (CLAUDE.md 3.2).
2. **Modelo del servo:** CLAUDE.md dice MG90D; `componentes.xlsx` dice MG90S (180°). Confirmar en la etiqueta del servo instalado: cambia la carrera real y la velocidad.
3. **Junta universal:** `componentes.xlsx` lista un cardán de 1/2″; las piezas son para 3/8″ (ya anotado por el equipo en `docs/`). Sin efecto en el modelo.
4. **README del pipeline** dice que "el PD y la cinemática inversa viven en la ESP32". La estructura del controlador **no está decidida**: se elige y justifica en la Etapa C. La frase del README es una intención previa, no una decisión del proyecto.
5. **Altura del pivote:** el centro de la bola queda unos 69 mm sobre el centro de la junta (cotas de diseño, el pivote está marcado "aprox."). Ese desplazamiento agrega al modelo un término proporcional a la aceleración angular del plato que puede introducir ceros en la función de transferencia. Hay que incluirlo en la Etapa A y cuantificar su peso; por eso conviene medir h en el prototipo.
6. ~~Geometría horizontal del eslabonamiento~~ **Resuelto** con el artefacto del ensamble: eje del servo en 94 mm, brazo hacia el centro. La cinemática de `etapaA/` coincide con la del visor 3D. Con esta geometría, ±45° de servo dan −13,45° y +14,07° de plato.
10. **El artefacto del ensamble describe la bola al 100 % de relleno (~41,5 g).** Está desactualizado: CLAUDE.md y `docs/` dicen 90 % y 34 g medidos. No afecta al modelo, porque la masa se cancela.

7. **La cámara no mide la posición sobre el plato cuando el plato está inclinado.** Con la homografía fija, mide la proyección horizontal: a primer orden Xm = x − h·θ. Con 14° la diferencia llega a unos 14 mm en el borde (A1, sección 5, Octave). Esto cambia los ceros del modelo que se realimenta. Verificarlo en la Etapa B dejando la bola quieta contra el borde con el plato a ángulos conocidos.
8. **El término no lineal dominante es el centrífugo x·θ̇²**, no el seno. El modelo lineal es bueno con velocidades de inclinación bajas y empeora rápido con la velocidad máxima del servo (Octave, preliminar). Esto pesa en la Etapa C: conviene limitar la velocidad de inclinación que pide el controlador.
9. El mecanismo es asimétrico con las cotas de diseño: ±45° de servo dan −13,45° y +14,07° de plato (Octave, preliminar).
11. **Robustez (D5, Octave):** con retardo de 120 ms o ruido de 2 mm, ts pasa de 3 s (3,9 s). En los dos casos el sobreimpulso (~5,5–7 %) queda apenas fuera de la banda de 5 mm. Medir la latencia y el ruido reales es prioritario.
12. **Cambios de 50–60 mm (D4):** ts de 3 a 4 s y Mp de 5 a 15 %, por la banda relativa del 5 % (2,5–3 mm), que es comparable al ruido de x̂. No es acople entre ejes: el eje Y solo da lo mismo. R1 está definido para 100 mm y no se cambió a posteriori.
20. **Primera prueba en lazo cerrado (2026-11-05, video):** la bola se estabiliza en el centro, pero hay brincos fuertes del plato y la bola se cae. Lo más probable: la bola sale del campo de la cámara cerca del borde (margen de FOV ~0,5 mm con la GW600 a 450 mm), la visión manda `estado = 0` y el plato cambia de golpe; y el integrador se carga con la bola sostenida. Firmware v2 con límite de velocidad, zona y tope del integrador y filtro de saltos (`firmware/bop_prueba_lazo_v2/`), todavía no evaluados en el MIL. Pendiente: CSV de `logs/` de los brincos, verificación del campo de la cámara con el plato inclinado, fijación de la base y verificación de que los ejes no estén cruzados.
19. **Prueba funcional del lazo antes de E–G (decisión del equipo, 2026-11-04, por tiempo):** firmware escrito a mano `firmware/bop_prueba_lazo/` con la misma ley que el MIL (verificada en PC contra Octave: diferencia máxima de 6e-7°), tabla medida invertida por tramos lineales, armado con el botón BOOT, watchdog de 200 ms y plato horizontal con `estado = 0`. Procedimiento en `firmware/LEEME_prueba_lazo.md`. No reemplaza las Etapas E–H.
18. **MIL con el actuador medido (2026-11-04, Octave):** θ_lim baja a 10°. D1 cumple R1–R4 (ts 1,30 s, Mp 4,5 %, ess 0,16 mm). El firmware **tiene que** convertir θ → comando con la tabla medida: con una conversión lineal sin tabla, Mp sube al 24,6 % y ts a 4,9 s. Con θ_lim = 10°, un empujón de 420 mm/s ya lleva la bola al borde (132,7 mm). El modelo de actuador está en `etapaD/funciones/bop_actuador.m`; el neutro que nivela el plato según la tabla es +2,4° (X) y +6,8° (Y) de comando.
17. **Sentido de giro confirmado (2026-11-04):** un comando positivo (pulso mayor) **baja** el lado de su servo, en los dos ejes. En convención del plato, θx = lectura X de la app y θy = −lectura Y. Desnivel en el neutro: θx = +1,3° y θy = +3,5°. Tabla en convención del plato: `datos_prototipo/mecanica/servo_plato_v2_convencion_plato.csv`.
16. **Segunda medición servo → plato (v2, con signo, después de corregir los ejes):** pendiente cerca del neutro de 0,50 °/° (X) y 0,54 °/° (Y), ~1,5 veces el diseño. Sigue asimétrica (0,55 contra 0,35 °/° según el lado). Rango simétrico ±12,1° (X) y ±11,3° (Y) con ±40° de comando. Desnivel en el neutro: +1,3° (X) y −3,5° (Y), que se corrige por software (~+33 µs y ~+76 µs según el ajuste). Implicaciones: firmware con cinemática inversa por tabla medida, θ_lim ≈ 10°, y volver a correr C y D con el actuador medido. Pendiente: giro real del brazo con ±40 (separar escala del servo de geometría), modelo de servo en la etiqueta y cuáles fueron las correcciones. Ver `datos_prototipo/mecanica/LEEME.md`.
15. **Relación servo → plato medida (2026-11-04, `datos_prototipo/mecanica/`):** muy asimétrica. Del lado de los comandos negativos se parece al diseño (0,34–0,37 °/°); del lado positivo da la mitad (0,15–0,19 °/°). Con +40° de servo, el plato llega solo a 7,7° (X) y 7,2° (Y). Hipótesis: al nivelar el plato a mano, el brazo quedó ~30° fuera de la horizontal en el neutro. Si se confirma, la inclinación simétrica útil baja a ~±7,5° y la saturación de 12° del controlador queda fuera de alcance. **Pendiente:** confirmar el signo de las lecturas, el ángulo del brazo en neutro y decidir entre corregir el montaje o rehacer la cinemática y bajar θ_lim. En Y queda además un desnivel de ~1,3° en el neutro.
14. **Campo de visión de la cámara GW600 muy justo:** a 450 mm cubre unos 535 × 301 mm (16:9, sensor completo), o sea medio milímetro de margen vertical sobre el plato. Si 640×480 es un recorte central, el plato no entra (≈268 × 201 mm). Hay que verificarlo antes de calibrar. Si no entra, subir la cámara a ~500 mm (cambia `CAMERA_HEIGHT_MM`, `P.H_cam` y la corrección de paralaje). No afecta a Ts ni a las Etapas A–E.
13. **La saturación (12°) solo aparece con perturbaciones que llevan la bola casi al borde** (empujón ≥ 400 mm/s). Con la integración condicional, el anti-windup no cambia nada en esos casos; con un PID clásico sí (D2b).

## 6. Archivos generados

| Ruta | Qué es |
|---|---|
| `etapaA/LEEME_etapaA.md` | Modelo, hipótesis, ecuaciones, método de comparación, resultados preliminares, cómo correrlo |
| `etapaA/A0_parametros_BoP.m` | Única fuente de parámetros, con unidades y estado |
| `etapaA/A1_modelo_no_lineal_BoP.m` | Geometría del neutro, cinemática servo–plato, acople del mecanismo, verificación de la dinámica, error de la cámara |
| `etapaA/A2_linealizar_BoP.m` | Modelo lineal, jacobiano, discretización, comparación lineal vs no lineal y barrido de amplitud |
| `etapaA/funciones/` | Dinámica, medición, cinemáticas, perfil de prueba, discretización, métricas y CSV |
| `etapaA/resultados/` | **Todavía no existe en el repo.** Lo genera MATLAB al correr A1 y A2. |
| `etapaA/verificacion_octave/`, `etapaC/verificacion_octave/`, `etapaD/verificacion_octave/` | Consolas de Octave 8.4 (preliminares) que respaldan los números citados en los LEEME |
| `etapaC/C0_requisitos_BoP.m` | Requisitos y definiciones únicas de las métricas |
| `etapaC/C1_disenar_controlador_BoP.m` | Diseño: Kalman, asignación de polos, integral, márgenes, robustez, comparación de estructuras |
| `etapaC/funciones/` | `bop_controlador_paso` (ley discreta, es la referencia para la Etapa E), `bop_controlador_estado0`, `bop_lazo_lineal`, `kalman_estacionario`, `disenar_pd_asignacion`, `bop_param_con` |
| `etapaD/D1_MIL_BoP.m` | Casos MIL D1 a D6 |
| `etapaD/funciones/` | Simulador MIL (`bop_mil_simular`, `bop_mil_config`), métricas y utilidades |
| `etapaC/funciones/bop_ley_control.m` | **Única fuente** de la ley de control (MIL y modelo) |
| `etapaE/E0_build_Controller_BoP.m`, `init_Controller_BoP.m`, `ley_control_BoP_bloque.m` | Construcción del modelo del controlador, parámetros calibrables y función del bloque |
| `etapaE/E1_verificar_equivalencia_BoP.m` | Modelo vs MIL, muestra a muestra (Parte A sin Simulink, Parte B con `sim`) |
| `etapaE/E2_generar_codigo_BoP.m` | Generación de código e inspección automática |
| `etapaE/Controller_BoP.slx`, `etapaE/codigo_generado/` | Modelo del controlador (v1.2) y su código generado |
| `etapaF/` | Banco SIL `BoP_Test_SIL.slx`, F0 y F1, planta del banco (`funciones/planta_bop_paso.m`), resultados |
| `etapaG/G0_prueba_PIL_minima_BoP.m`, `G0b_…`, `G0c_…` | Intento con el PIL de Simulink y diagnósticos (evidencia de que la ESP32 no tiene PIL en el paquete) |
| `etapaG/pil_esp32/bop_pil_esp32/` | Sketch puente serie y copia del código de la Etapa E que corre en la ESP32 |
| `etapaG/G3_…`, `G4_…`, `G5_…`, `etapaG/funciones/g_pil_*.m` | Preparación y carga, PIL del controlador solo, banco en lazo cerrado y comunicador serie |
| `etapaG/resultados/` | Consolas G0 a G5, CSV de G4 y G5, `G5_resultados.mat`, `G5_diferencias.png` |
| `informe/` | Plantilla del informe en LaTeX (IEEEtran, mismo formato que el Proyecto 1), con lo que hay hasta el 2026-11-13 y recuadros `\pendiente{}` para lo que falta. Ver `informe/LEEME.md` (2026-11-15) |

El contenido del zip `Proyecto_FINAL_LAB_Control_para_ClaudeCode.zip` se copió a la raíz del repo sin cambios (sesión 1).

## 7. Orden de columnas de los CSV

En `etapaA/orden_csv.md`, `etapaC/orden_csv.md` y `etapaD/orden_csv.md`.

## 8. Punto de control

```
Etapa: A — Modelo de la planta (sesión 1, 2026-11-03)
Completada: No
Resultados obtenidos: modelo no lineal de 2 ejes, modelo lineal por eje (doble integrador con
  ceros que dependen de h_sup), discretización con retardo y comparación lineal vs no lineal.
  Todo corrido solo en Octave 8.4: es PRELIMINAR.
Archivos generados: etapaA/ (ver sección 6)
Datos pendientes: corrida en MATLAB (A1, A2) + `ver`. Las mediciones del prototipo (h_sup, tabla
  de servo vs. plato, tensión) quedan aplazadas: por ahora se usan los valores del diseño.
Problemas detectados: discrepancias 1 a 9 de la sección 5.
Decisiones tomadas: ver sección 4.
Qué debe conservarse: etapaA/ completa, resultados de MATLAB en etapaA/resultados/.
Siguiente paso: analizar la salida de MATLAB, actualizar con las mediciones y cerrar la Etapa A.
```

```
Etapa: C — Diseño del controlador (sesión 1, 2026-11-03)
Completada: No (provisional: sin Etapa B ni corrida en MATLAB)
Resultados obtenidos (Octave): Kp = 0,0341 °/mm, Kd = 0,0259 °/(mm/s), Ki = 0,0228 °/(mm s);
  Kalman σa = 500; wc = 3,30 rad/s, PM = 40,9°, GM +11,8 / −12,6 dB; estable.
Archivos generados: etapaC/ (C0, C1, funciones, verificacion_octave)
Datos pendientes: corrida en MATLAB; retardo, ruido y Ts medidos; c identificado; dinámica del servo.
Problemas detectados: con 120 ms de retardo el PM baja a 32° (no cumple el criterio de 40°).
Decisiones tomadas: ver sección 4.
Qué debe conservarse: etapaC/ completa y resultados/C1_controlador.mat cuando lo genere MATLAB.
Siguiente paso: correr C1 en MATLAB; después la Etapa E (controlador separado en Simulink).
```

```
Etapa: D — MIL (sesión 1, 2026-11-03)
Completada: No (provisional)
Resultados obtenidos (Octave): D1 cumple R1–R4 (ts 1,37 s, Mp 4,4 %, ess 0,11 mm, max|x| 102,7 mm);
  desnivel de 1° corregido en 5,2 s; saturación solo con empujones ≥ 400 mm/s; robustez con fallas
  de ts con retardo de 120 ms y ruido de 2 mm.
Archivos generados: etapaD/ (D1, funciones, verificacion_octave)
Datos pendientes: corrida en MATLAB; los mismos de C.
Problemas detectados: observaciones 11 a 13 de la sección 5.
Qué debe conservarse: etapaD/ completa y resultados/ cuando los genere MATLAB.
Siguiente paso: Etapa E (Controller.slx por script, Advisors, generación de código para ESP32).
```

```
Etapa: E — Preparación y generación de código (sesión 1, 2026-11-03)
Completada: No
Resultados obtenidos: E1 Parte A (función del bloque vs MIL, Octave): diferencia exacta 0 en
  th_cmd, I y saturado en 5 ensayos (D1, D2 con saturación, D3, D4 con dos ejes).
Archivos generados: etapaE/ (E0, E1, E2, init, función del bloque, LEEME, verificacion_octave)
Datos pendientes: correr E0, E1 (Parte B), Code Generation Advisor y E2 en MATLAB; salida de `ver`.
Problemas detectados: ninguno todavía (no hay corrida en MATLAB).
Qué debe conservarse: Controller_BoP.slx (intocable), codigo_generado/, resultados/ y el reporte del Advisor.
Siguiente paso: con el código generado, completar la tabla modelo <-> código; después, Etapa F (banco SIL).
```

```
Etapa: E — Preparación y generación de código (cierre, 2026-11-06)
Completada: Sí
Resultados obtenidos: E1 Parte A y B PASS (diferencia 0 en th_cmd, I y saturado, 5 ensayos);
  Advisor 0 Fail / 5 Warning / 26 Passed; E2 inspección PASS; código C compilado en PC igual
  al MIL hasta 4e-11 rad.
Archivos generados: etapaE/Controller_BoP.slx, etapaE/codigo_generado/, etapaE/resultados/
  (E0, E1, E2 y advisor/), etapaE/tabla_modelo_codigo.md
Datos pendientes: ninguno para E. Para G: placa en la configuración de hardware (endianness y
  redondeo de la división entera) y el support package de Arduino.
Problemas detectados: ninguno que bloquee. Observaciones para H en la tabla modelo ↔ código
  (nq double sin tope; double emulado en la ESP32).
Decisiones tomadas: modelo de un eje con Reusable function; double; parámetros ExportedGlobal.
Qué debe conservarse: Controller_BoP.slx (referencia intocable), codigo_generado/, resultados/.
Siguiente etapa: F — SIL (banco Normal vs SIL con planta en Simulink).
```

```
Etapa: F — SIL (cierre, 2026-11-06)
Completada: Sí
Resultados obtenidos: igualdad exacta Normal vs SIL en 271/271 muestras de las 10 señales
  (th_cmd, I, saturado de cada eje; x_hat, x, y de la planta). Ensayo tipo D4, 9 s.
Archivos generados: etapaF/BoP_Test_SIL.slx, etapaF/resultados/ (F0, F1, CSV, .mat),
  etapaE/E3_config_hardware_BoP.m y Controller_BoP.slx v1.2.
Datos pendientes: ninguno para F.
Problemas detectados: la primera compilación SIL falló por la configuración de hardware de
  producción (resuelto con E3, sin cambiar el algoritmo); la planta del banco necesitó un
  ajuste para la generación de código.
Decisiones tomadas: planta del banco simplificada (actuador directo en ángulo de plato, retardo
  entero), suficiente para comparar el controlador.
Qué debe conservarse: BoP_Test_SIL.slx, resultados/, Controller_BoP.slx v1.2.
Siguiente etapa: G — PIL (banco separado con la ESP32); en paralelo, B con el prototipo.
```

```
Etapa: G — PIL (cierre, 2026-11-06)
Completada: Sí
Resultados obtenidos: G4, controlador solo vs MIL: igualdad exacta en D1 (194 cuadros) y en D2
  (179 cuadros, 9 saturados en las dos). G5, lazo cerrado de dos ejes, Normal vs PIL: igualdad
  exacta en 271/271 muestras de las 10 señales. La rama Normal coincide con F1 (≤ 2,3e-10 relativo).
  _step en la ESP32: 7,5 µs de mediana y 31,3 µs como máximo (0,094 % de Ts), con double emulado.
Archivos generados: etapaG/ (scripts G0 a G5, pil_esp32/, funciones/, resultados/).
Datos pendientes: ninguno para G.
Problemas detectados: el Simulink Support Package for Arduino (R2026a) no habilita PIL para la
  ESP32 (IsPilSupported = 0; su clase PIL falla por dentro aun registrada a mano). El código
  generado con la placa ESP32 no es idéntico al de SIL (una variable temporal extra) y depende
  de rtw_continuous.h, así que no se usó.
Decisiones tomadas: PIL propio (alternativa de ingeniería). Corre en la ESP32 exactamente el
  código verificado en SIL, con un comunicador serie propio y el banco en MATLAB, coherente con
  el banco de Simulink de F.
Qué debe conservarse: etapaG/resultados/, pil_esp32/, Controller_BoP_ESP32.slx (evidencia del
  intento), las consolas G0b y G0c.
Siguiente etapa: B — identificación con el prototipo (pendiente desde el inicio). Después,
  actualizar los parámetros, repetir C y D (y E a G si cambian las ganancias) y pasar a H.
```

## Mediciones de la cámara (2026-11-06, `datos_prototipo/camara/`)

| Dato | Resultado | Nota |
|---|---|---|
| Exposición y balance | Fijos: manual, 5 ms, 4600 K, sin framerate dinámico (`v4l2-ctl --list-ctrls`) | El aviso "no quedó bloqueada" era un error de lectura del pipeline, ya corregido |
| Periodo, YUYV, 1 buffer | 38,1 ms de media (26,2 fps); 14,7 % de cuadros perdidos | Configuración anterior |
| Periodo, MJPG, 1 buffer | 48,9 ms (20,5 fps); 46 % de cuadros perdidos | Se descarta MJPG |
| **Periodo, YUYV, 2 buffers** | **33,25 ms (30,1 fps); desv. 1,9 ms; 0 % perdidos; 100 % dentro de ±5 ms del nominal** | Cumple el criterio. Queda `CAMERA_BUFFERS = 2` |
| Latencia (YUYV, 1 buffer, incluye el monitor) | Mediana de 59,6 / 60,2 / 60,5 ms (3 corridas) | |
| **Latencia (YUYV, 2 buffers, incluye el monitor)** | **Mediana de 57,8 y 60,3 ms** (corridas 2 y 3); mínimo de 26 a 30 ms | El segundo buffer **no agrega latencia**. La corrida 1 se descarta: los primeros 8 destellos no se detectaron o dieron 390 a 630 ms porque la cámara todavía no apuntaba bien; los últimos 7 dan 56 a 62 ms. Con ~60 ms (cota superior) hay margen frente a los 75 ms del diseño |
| Ruido (bola quieta) | Desv. de 0,12 mm en el centro y 0,09 mm en la esquina | El diseño supuso 1 mm (`MEAS_NOISE_STD_MM`) |
| Esquina en Y = 132,4 mm | Fuera del rango físico (máximo 127 mm) | **Revisar la calibración** con 5 puntos medidos con regla antes de B1 y B2 |

## Identificación en lazo cerrado y ruido del Kalman (2026-11-09)

- **Telemetría.** El firmware `bop_prueba_circulo_lazo` devuelve en cada cuadro la inclinación
  aplicada. Columnas nuevas del log de `main_vision.py`, al final y en este orden: `tel_modo,
  tel_banderas, tel_n, tel_t_ms, tel_thx, tel_thy, tel_leyx, tel_leyy, tel_Ix, tel_Iy, tel_rx,
  tel_ry, tel_x_rx`. La fila k guarda la respuesta a la trama k−1, y el eco `tel_x_rx` lo comprueba.
- **B3.** `etapaB/B3_identificar_lazo_cerrado_BoP.m` identifica c efectivo, desnivel y τ con los
  logs `ident` y valida con los `valid`. Se probó con datos sintéticos y falta correrlo con datos
  reales. Ver `etapaB/LEEME_etapaB.md`, sección 6.
- **`MEAS_NOISE_STD_MM` volvió a 1,0** (estaba en 0,11 desde el commit `17beb84`).
  - En simulación, 0,11 hace oscilar el lazo por el paralaje: el plato llega al máximo de
    velocidad cuadro a cuadro y la bola se desvía de 40 a 70 mm.
  - Es la causa más probable del "delay" y de las caídas que se vieron en el prototipo el
    2026-11-09.
  - El controlador se diseñó y verificó con 1,0 (Etapas C a G).

### Análisis del log real `sesion_20261109_120621.csv` (2026-11-09)

Firmware `bop_prueba_circulo_lazo` con telemetría y `MEAS_NOISE_STD_MM = 1.0`. Duración 241 s:
86 s desarmado y 155 s en modo centro. **El modo círculo no se activó.**

1. **Causa del "delay": la ESP32 procesaba 25 tramas por segundo (una cada 40,0 ms exactos)
   y la PC manda 30.** El buffer de recepción se llenaba y el lazo trabajaba con datos de
   **19 cuadros (unos 0,6 s) de atraso**. Lo prueba el eco `tel_x_rx`: coincide con la x de
   15 a 23 filas antes. Además se perdía el 16 % de las tramas.
   - Probablemente pasaba lo mismo con los firmware v1 y v2, que leen igual (byte a byte y una
     trama por vuelta).
   - **Arreglo en `bop_prueba_circulo_lazo`:** lectura en bloque sin espera; se procesa solo la
     trama más nueva y se descartan las viejas.
   - La telemetría pasa al formato 2 (0xBC, 57 bytes), que agrega las tramas descartadas, los
     checksums malos y el tiempo máximo de `loop()`. Columnas `tel_descartadas`, `tel_malas` y
     `tel_loop_us` del log.
2. **Rozamiento de la bola.** En modo centro, la bola se quedó quieta en x = 12 mm durante 11 s
   mientras el integrador llevaba el plato de 0,4° a 3° (I_MAX). Después se soltó de golpe y,
   con 0,6 s de atraso, el lazo entró en una oscilación de ±140 mm con el plato saturado en
   ±10°, con rebotes en el borde y la bola cayéndose.
   - Que aguante 3° sugiere bastante resistencia a la rodadura (bola impresa en 3D, con capas) o
     una marca o raya en el plato. Hay que revisarlo.
3. **Signos de los ejes: correctos.** La regresión de la aceleración medida contra
   −g·sen(θ) da c > 0 en X y en Y. El c negativo que dio B3 al principio salía de ventanas con
   la bola quieta, y ahora B3 exige 15 mm de recorrido por ventana.
4. **B3 con este log:** solo 3 ventanas útiles, datos insuficientes, no se reportan
   parámetros. Hay que repetir el ensayo con el firmware corregido.
5. **Calibración:** la visión reporta hasta ±158 mm, y el máximo físico es 127 mm. Sigue
   pendiente la comprobación con 5 puntos medidos con regla.

### Servos cruzados (2026-11-09)

En el video del modo centro, la bola quedaba pegada al borde Y ≈ +120 mm. El equipo confirmó que
**el servo de GPIO18 es el del eje Y y el de GPIO19 el del eje X**: el firmware tenía los pines al
revés, así que cada eje se corregía moviendo el otro.
- Corregido en todos los firmware (`PIN_X = 19`, `PIN_Y = 18`, filas de la tabla servo → plato
  intercambiadas para que cada una siga a su servo físico).
- Tablas de comandos de `etapaB/LEEME_etapaB.md`, `docs/conexiones_esp32_servos.html` y
  `datos_prototipo/mecanica/LEEME.md` actualizados.
- Probablemente esto también explica el comportamiento errático de las pruebas anteriores.
  Pendiente: probar el modo centro con el firmware corregido.

### Ejes de la cámara cruzados (2026-11-09)

- Corrección: lo de los servos cruzados resultó incorrecto. Con el cambio de pines la bola se
  pegaba a las esquinas de una diagonal.
- Pruebas del equipo: con `X 20` baja el lado derecho y con `Y 20` el de arriba. Al empujar la
  bola **a la derecha sube la Y de la cámara**, y **hacia arriba sube la X**. Los **ejes de la
  cámara están cruzados**, con los signos bien: la calibración se cliqueó empezando por otra
  esquina.
- **Arreglo inmediato:** `SWAP_XY = True` en `src/config.py`; el detector intercambia x e y.
- **Arreglo definitivo:** recalibrar con el orden de clics por servos (instructivo 2.7 y
  `calibrate_camera.py`) y dejar `SWAP_XY = False`.
- Pines: hay que ver si el cambio a GPIO19/18 queda. Con `X 20` baja el lado derecho y con
  `Y 20` el de arriba, en el firmware nuevo (X = GPIO19). Si "derecha" es el lado del servo X,
  los pines nuevos están bien. Por confirmar con la prueba del modo centro.

### Primera identificación en lazo cerrado con datos reales (2026-11-09, B3)

Ejes de la cámara corregidos (`SWAP_XY = True`). Ensayo automático (modo 3) en dos logs:
`sesion_20261109_143311` (ident, completo) y `sesion_20261109_143813` (valid, hasta la fase 4).
Modelo por eje: ẍ = −c·g·sen(θ(t−τ)) + b − f·sign(ẋ).

| | X | Y |
|---|---|---|
| c efectivo (nominal 0,714) | **0,19** | **0,22** |
| Desnivel equivalente | −0,67° | −1,82° |
| f (rozamiento), como inclinación mínima para rodar | 41 mm/s², ≈ 1,2° | 37 mm/s², ≈ 1,0° |
| τ (orden al plato → bola) | 340 ms | 370 ms |

τ común: 370 ms. La curva del error contra τ es plana entre 260 y 410 ms, así que τ es poco
preciso, pero claramente mayor a 200 ms.

**Validación** con el otro log, prediciendo 0,8 s sin reajustar:

| Eje | Modelo identificado: RMSE / FIT | Nominal: RMSE / FIT |
|---|---|---|
| X | 9,1 mm / 69 % | 26,5 mm / 11 % |
| Y | 10,5 mm / 61 % | 48,3 mm / −78 % |

El residuo tiene autocorrelación de 0,93: al modelo todavía le falta algo, probablemente holgura
o la dinámica real del servo.

**Lectura:**
- La bola responde a la inclinación pedida unas **3,5 veces menos** de lo que dice el modelo, y
  con unos **350 ms de retardo**.
- Hipótesis principal: **holgura en rótulas y varillas** o servo sin fuerza suficiente. Con
  órdenes de 1° a 4° el plato se mueve mucho menos de lo pedido y tarde. Falta verificarlo con
  la app y comandos pequeños (ida y vuelta).
- Con esto se explica que "le cueste centrar" y que el círculo salga mal: el controlador se
  diseñó para c = 0,71 y unos 75 ms.
- **Escalones (fase 2):** la bola se queda a 50 a 115 mm de la referencia por varios segundos
  con el plato a −2° a −3°. El integrador no ayuda, porque el firmware solo integra con
  |error| < 40 mm (`E_ZONA`).
- La ESP32 sigue con `loop()` de 40 ms (25 Hz). Ya no hay atraso acumulado (descarta tramas),
  pero la causa de los 40 ms sigue sin identificarse.
- **Parámetros PRELIMINARES:** un solo log de identificación y modelo incompleto. No se pasan a
  A0 todavía.

### Tabla servo → plato v3 (2026-11-09)

Se midió de nuevo, porque el equipo había reajustado los brazos: `datos_prototipo/mecanica/servo_plato_2026-11-09_v3.csv`.
- La tabla vieja estaba corrida ≈ 0,8° en X y ≈ 1,8° en Y cerca del neutro: es el desnivel que
  identificó B3.
- La pendiente casi no cambió (0,47 °/°).
- Holgura: hasta 0,8° en X y 2,4° en Y.
- Todos los firmware usan la tabla v3. Falta repetir el ensayo automático para ver c efectivo y
  τ con la tabla nueva.

### Recalibración de la cámara con el orden por servos (2026-11-09)

El equipo recalibró con el orden de clics por servos (instructivo 2.7) y dejó `SWAP_XY = False`
(commit `e25e427`). Configuración vigente de `config.py`: `SWAP_XY = False`, `INVERT_Y = False`,
`CAMERA_BUFFERS = 2`, `MEAS_NOISE_STD_MM = 1.0`. Pendiente: confirmar la escala, con la bola
contra un borde en ≈ ±127 mm (antes llegaba a ~150).

### Segunda identificación en lazo cerrado (2026-11-09, tabla v3 y cámara recalibrada)

Logs `sesion_20261109_164915` y `sesion_20261109_165209`: ensayo automático completo, bola
detectada el 100 % del tiempo. B3, identificando con cada log y validando con el otro:

| | X (164915 / 165209) | Y (164915 / 165209) |
|---|---|---|
| c efectivo | 0,16 / 0,12 | 0,24 / 0,21 |
| b (aceleración constante) | +68 / +77 mm/s² | +100 / +71 mm/s² |
| Equilibrio, b/(c·g), en grados pedidos | +2,5 / +3,7 | +2,5 / +2,0 |
| Rozamiento, en grados pedidos | 1,0 / 1,9 | 1,0 / 1,5 |
| τ | 340 / 270 ms | 310 / 370 ms |

**Validación cruzada** (FIT): 53 % / 80 % en X y 82 % / 72 % en Y, contra −306 % y −20 % del
modelo nominal.

**Lectura:**
- b es robusto y se ve directamente en los logs: la bola queda quieta con el plato pedido a
  +2° a +3°. La tabla v3 de la app tiene un sesgo de ese orden. Es posible que el celular no
  apoye plano, y además el neutro que encontró el equipo (X 11, Y 4) difiere un grado del
  cruce por cero de su propio barrido (X 9, Y 6).
  - **Corrección:** `TH_TRIM = +2,5°` por eje en `bop_prueba_circulo_lazo`, sumado antes de la
    tabla. La telemetría `th_out` no lo incluye.
- c efectivo bajo (0,12 a 0,24) y τ de unos 0,3 s se repiten en las dos corridas y en los dos
  ejes. Hipótesis: holgura (medida hasta 2,4° en Y) y respuesta del servo a cambios pequeños.
  La perturbación del ensayo (±1,5°) está dentro de la holgura.
- **Siguiente paso:** probar el trim; si centra bien, rediseñar el controlador (Etapas C y D)
  con el modelo identificado (c ≈ 0,2, τ ≈ 0,3 s, rozamiento ≈ 1°).

### Prueba de círculo con TH_TRIM = +2,5° (2026-11-13, `sesion_20261113_090144`)

Modo círculo (R = 60 mm, T = 4 s) durante unos 100 s.
- La bola giró alrededor de un centro desplazado en **(−78, −41) mm**, con un radio medio de
  105 mm y un error medio de 94 mm, y chocaba con la esquina (−, −) en cada vuelta.
- El atraso angular medio fue de solo ≈ 6° (≈ 70 ms).
- En régimen, la ley de control restó en promedio −2,6° (X) y −1,5° (Y): **el trim de +2,5°
  era excesivo**. Había salido de tramos con la bola quieta por rozamiento, no en equilibrio.
- **Corregido a `TH_TRIM = {0, +1}`.**
- El radio mayor que el pedido también es coherente con un c real menor que el 5/7 usado en la
  prealimentación. Pendiente: rediseñar con el modelo identificado.

### Círculo con TH_TRIM = {0, +1} (2026-11-13, `sesion_20261113_093155`)

160 s en modo círculo (R = 60 mm, T = 4 s), **sin caídas**, con la bola detectada el 100 % del
tiempo.
- Centro de la órbita: **(30, 31) mm**; antes estaba en (−78, −41).
- Radio respecto de ese centro: 94 mm (p10 78, p90 110). Atraso angular de ≈ 25 ms.
- Ley media: +0,94° (X) y +0,23° (Y). Se pasa al trim: **`TH_TRIM = {0,9; 1,2}`**.
- Balance radial: ω²·R_bola = c·g·sen(θ_ff + Kp·(R_bola − R)), que da **c ≈ 0,57** para
  movimientos lentos y grandes. B3, con la perturbación chica y rápida, da ≈ 0,2. Esa
  diferencia apoya la hipótesis de la **holgura**: los movimientos pequeños y rápidos se pierden
  en el juego mecánico.
- La prealimentación del círculo pasa a usar c = 0,57.

### Círculo con TH_TRIM = {0,9; 1,2} (2026-11-13, `sesion_20261113_094845`)

176 s sin caídas. Centro de la órbita en (−31, +27) mm y radio de 93 mm.
- **X:** el centro pasó de +30 a −31 mm al subir el trim de 0 a 0,9°, así que el valor justo
  es ≈ 0,45°.
- **Y:** el centro casi no cambió con el trim (+31 → +27 mm). No es nivel; probablemente es la
  holgura de Y.
- **Radio:** no cambió al usar c = 0,57 en la prealimentación (94 → 93 mm). La explicación
  más probable es la amplificación del lazo con retardo a esa frecuencia (T = 4 s), no la
  prealimentación. El balance radial de la entrada anterior no basta para estimar c.
- Cambios: `TH_TRIM = {0,45; 1,2}` y `T_CIRC = 6 s`.
- El ajuste del firmware de prueba llega a su límite: lo que queda (amplificación por el
  retardo, corrimiento por holgura) se resuelve con el **rediseño del controlador** (Etapas C y
  D, con el modelo identificado) y con el **ajuste mecánico del eje Y**.

### Círculo lento (T = 6 s, TH_TRIM = {0,45; 1,2}) (2026-11-13, `sesion_20261113_101245`)

**330 s seguidos de círculo sin caídas**, con la bola detectada el 100 % del tiempo.
- Centro de la órbita: (30, 9) mm. Radio: 87 mm (p10 64, p90 108) para 60 pedidos. Error
  mediano de 42 mm.
- **Repetibilidad del centro en X** según el trim: 0° → +30 mm, 0,9° → −31 mm,
  0,45° → +30 mm. **No es monótono**, así que el centro de la órbita no lo fija el nivel.
- En Y el centro varió entre +9 y +31 mm de una corrida a otra con trims parecidos.
- Bajar la velocidad de T = 4 s a 6 s redujo poco el radio (93 → 87 mm).
- **Conclusión:** lo que queda (órbita corrida unos ±30 mm de una corrida a otra, radio 1,4 a
  1,5 veces el pedido, órbita irregular) es **no lineal**: holgura (hasta 2,4° en Y) más
  rozamiento (~1°). Ni el nivel ni la prealimentación lo corrigen de forma sistemática. Se cierra
  el ajuste del firmware de prueba.
- **Orden de lo que sigue:**
  1. reducir la holgura mecánica, sobre todo la de Y;
  2. repetir dos ensayos automáticos y la identificación (B3);
  3. rediseñar el controlador con ese modelo (Etapas C y D) y regenerar el código (E a G).
- El rediseño va después del ajuste mecánico porque la holgura cambia el modelo.

**Corrección (2026-11-13):** el equipo **agregó bordes más altos** al plato. Por eso la bola no
se caía: en los logs de círculo estuvo cerca del borde (más de 115 mm del centro) el 27 %, el
23 % y el 12 % del tiempo, y llegó al borde 52, 48 y 34 veces (cada 3 a 10 s).
- Los choques con el borde son perturbaciones y explican en parte la órbita irregular y el
  centro variable. No todo es holgura.
- B3 no se ve afectado: descarta los tramos a más de 110 mm del centro y los choques.
- `R_CIRC` pasa a 40 mm, para evaluar el seguimiento sin tocar el borde.
- Para el informe: "sin caídas" se debe a los bordes y no solo al controlador.

- Con R = 40 mm y T = 6 s el círculo salió deforme y lento según el equipo: la inclinación
  necesaria (< 1°) es del orden del rozamiento y la holgura. Se pasa a **R = 45 mm, T = 4 s**
  (inclinación > 1°; con la amplificación observada, ~70 mm, lejos del borde).

### Cambio a bola de ping pong y zona de tolerancia (2026-11-13)

- El equipo cambia a una **bola de ping pong de 35 mm**, porque la de PLA podría no ser
  uniforme. Esperado: c ≈ 3/5 = 0,60 (cáscara), mucho menos rozamiento y unos 2,7 g de masa.
  - `config.py`: `BALL_DIAMETER_MM = 35`, `MAX_RADIUS_MM = 129,5`.
  - Hay que recalibrar el color.
  - **Todo lo identificado hasta ahora es de la bola de PLA**: hay que repetir los ensayos
    automáticos con la bola nueva.
  - A0 (`r_bola`, `m_bola_g`, `c_rod`) se actualiza al rediseñar, con la masa medida.
- **Zona de tolerancia en modo centro** (`ZONA_MM = 5`, en `bop_prueba_circulo_lazo`): dentro
  de ±5 mm por eje, el proporcional vale 0 y el integrador no suma; fuera, el error se cuenta
  desde el borde de la zona.
  - Motivo: la bola casi en el centro "saltaba" porque el integrador acumulaba hasta vencer el
    rozamiento.
  - Consecuencia: el error estacionario puede llegar a 5 mm, contra R3 de 3 mm. Se revisa en el
    rediseño.
  - No se aplica en el círculo ni en el ensayo automático.

### Bola de ping pong: primeros datos (2026-11-13)

**Círculo** (`sesion_20261113_105517`; R = 45 mm, T = 4 s; 152 s): centro en **(6, −4) mm**,
radio medio de 45 mm (p10 18, p90 73), error mediano de 30 mm, **sin tocar el borde** y bola
detectada el 100 % del tiempo. El centrado mejoró mucho respecto de la bola de PLA, pero la
órbita sigue irregular.

**Ensayo automático** (`sesion_20261113_105834`), identificando con B3 y validando con el
círculo:

| | X | Y |
|---|---|---|
| c efectivo | 0,19 | 0,22 |
| Desnivel | −0,04° | +0,12° |
| "Rozamiento", en grados pedidos | 1,2° | 1,0° |
| τ | 270 ms | 410 ms |

Validación (FIT): 71 % y 74 %, contra 47 % y 49 % del nominal.

- **Con una bola lisa y liviana salen el mismo c efectivo (≈ 0,2) y el mismo "rozamiento"
  (≈ 1°) que con la de PLA.** Entonces no son de la bola: son del **mecanismo**. Ese "f" es en
  realidad la **zona muerta** de la transmisión (holgura y servo), y la respuesta reducida a
  movimientos chicos viene de lo mismo.
- El desnivel ya es ≈ 0 en los dos ejes: el trim {0,45; 1,2} está bien.
- **Defecto del firmware encontrado:** después del ensayo, en modo centro, la bola quedó 20 s
  quieta a x = −57 mm. El integrador estaba en +1,7° (acumulado con la bola del otro lado) y,
  como fuera de `E_ZONA` (40 mm) se congelaba, anulaba al proporcional: el plato quedaba en
  −0,07°, dentro de la zona muerta. **Corregido:** fuera de `E_ZONA` el integrador se descarga
  con τ = 1,5 s.

### Rediseño preliminar con el modelo identificado (2026-11-13)

Masa de la bola de ping pong: **2,7 g (valor típico, no medido)**. No influye en la dinámica de
rodadura.

**Modelo de diseño:** retardo total ≈ **0,44 s** = cámara 0,04 + datos de la ESP32 0,07 (dos
cuadros, por el `loop()` de 40 ms) + orden → bola 0,33 (B3). c efectivo de 0,2 (movimientos
chicos) a 0,57 (grandes). Zona muerta de ≈ 1°.

**Márgenes con retardo puro de 0,44 s** (cálculo de esta sesión, Python):

| Controlador | c = 0,15 | c = 0,2 | c = 0,3 | c = 0,45 | c = 0,57 |
|---|---|---|---|---|---|
| Original (Etapa C) | PM 12° | PM 12° | PM 10° | PM 2° | **PM −6° (inestable)** |
| Rediseño c = 0,3, te = 0,44 | PM 41° | PM 43° | PM 43° | PM 38° | PM 32° (GM 5,2 dB) |

Rediseño: Kp = 0,00727 °/mm, Kd = 0,0184 °/(mm/s), Ki = Kp/5 (Ti = 5 s), ω = 0,95 rad/s.

**Simulación con zona muerta de 1°** (desde 80 mm): sin compensación, el rediseño no mueve la
bola (pide 0,58°, menos que la zona muerta). Con **compensación de zona muerta de 1°** centra
en 7 a 9 s sin sobrepaso, con c = 0,2 y con c = 0,57.

**Firmware de prueba:** `CONJUNTO` 0 (original) o 1 (rediseño, por defecto) y `COMP_DB = 1°`
(se aplica con |error| > `ZONA_MM`). Hay que **compararlos en el prototipo** con el ensayo
automático: escalones (fase 2) y círculos.

**Implicación para los requisitos:** con 0,44 s de retardo, **R1 (ts ≤ 3 s) no se puede
cumplir** con un controlador robusto. Hay que documentarlo con estos datos en el informe, o
bajar el retardo: menos holgura en el mecanismo y `loop()` de la ESP32 más rápido.

Pendiente para cerrar formalmente: actualizar A0 (bola y retardo identificados), C1 y D1 con
el rediseño, y después regenerar el código y repetir E a G en MATLAB.

### Prueba del rediseño (2026-11-13, `sesion_20261113_112242` y `sesion_20261113_112627`)

Los dos logs son del **rediseño**: la Kp implícita en la telemetría es 0,0072 °/mm en ambos.
La segunda corrida no tuvo `CONJUNTO = 0`.

| | Corrida 1 | Corrida 2 | Original, ping pong (`105834`) |
|---|---|---|---|
| Escalones de 40 mm: sobrepaso | 0 % | 0 % (salvo el retorno a 0) | 0 % |
| Error al final del escalón (4 s) | 11 a 47 mm | 1 a 42 mm | 9 a 80 mm |
| Círculo, R = 45 mm: radio medio | 63 mm | 61 mm | 45 mm (18 a 73) |
| Círculo: error mediano | 58 mm | 45 mm | 30 mm |

- Ningún controlador se establece en 4 s con esta mecánica: con escalones de 4 s no se puede
  medir ts.
- Los escalones del ensayo automático pasan a **8 s** (`T_ESC`); el ensayo dura 90 s.
- Pendiente: corrida con `CONJUNTO = 0` (original) con el firmware actual (integrador que se
  descarga y compensación de zona muerta), para comparar en igualdad de condiciones.

### Mapeo completo automático (modo 4, 2026-11-13)

Pedido del equipo: un ensayo exhaustivo sin tocar los bordes. Son 20,5 min con una cuadrícula
de 25 puntos, escalones radiales en 8 direcciones, círculos (3 radios × 3 velocidades × 2
sentidos), perturbación conocida en 5 posiciones, figura de ocho y pausa de seguridad a 100 mm.
Detalle en `firmware/LEEME_prueba_lazo.md`. En simulación, la bola no pasa de 98 mm con ninguno
de los dos controladores. Sirve para mapear el nivel y el error en todo el plato, comparar los
controladores y repetir B3 en varias posiciones.

### Mapeo largo con la bola de ping pong (2026-11-13, `sesion_20261113_121542`, 55 min, rediseño)

- La cuadrícula llegó al punto 17 de 25 (5,7 min). Después la bola cruzó a (100, 60) mm,
  entró en la pausa de seguridad y **quedó 49 min quieta en (99, 3) mm** con el plato pedido a
  +1,7° (X) y +3° (Y). La pausa no terminaba porque, lejos de la referencia, el integrador se
  descarga y la compensación de 1° no alcanzaba.
- Durante la cuadrícula, la bola quedó **quieta 80 s con ~2° pedidos** y **100 s con 4,2°
  pedidos en Y**, sin llegar a los puntos.
- **La cámara sí veía la bola** en esos tramos: área de 1890 a 1950 px y circularidad de 0,84,
  igual que con la bola en movimiento.
- Hipótesis, a verificar en el prototipo:
  - adherencia de la bola liviana (2,7 g) al acrílico, por estática o por residuos;
  - el plato no se inclina lo que se pide en esas posiciones (holgura, servo, acrílico combado).
- **Cambios en el firmware** (`bop_prueba_circulo_lazo` y `bop_mapeo`):
  - **despegue**: con la bola quieta (|v| < 5 mm/s) a más de 10 mm de la referencia, se suma
    una inclinación extra que crece 1°/s hasta 5° y se quita al moverse;
  - la pausa de seguridad dura como máximo 30 s.

### Segundo mapeo (2026-11-13, `sesion_20261113_132508`, 33,5 min, rediseño con despegue)

- 18 pausas de seguridad, varias de ellas cortadas por el máximo de 30 s.
- El despegue evita que la bola quede pegada mucho tiempo, pero **la bola vuelve sola a las
  mismas zonas**. Ejemplo a los 50 s: en y ≈ −77 mm, con el plato pedido hasta −5° en Y, la
  bola subió a −54 mm y regresó a −80 mm.
- **Zonas donde la bola se traba, repetidas en varios logs:**
  - (−65, −64) mm, hasta 35 s con 4,7° pedidos;
  - (99, 3) mm;
  - (12, −36 a −43) mm.
- Hipótesis física, a verificar: **el plato no es plano** (pozos en esas zonas, acrílico
  combado), o algo **limita mecánicamente** la inclinación en esa dirección (por ejemplo, los
  bordes nuevos rozando).
- La compensación de zona muerta con signo hacía **vibrar el plato ±1° cuadro a cuadro**. Se
  cambió a una compensación suave: COMP_DB·sat(u/0,3°).

### Servo Y más duro (2026-11-13)

- El equipo confirma que **el plato es plano** y que la bola rueda libre con los servos
  apagados. El **servo Y se siente más duro que el X desde que se compró**.
- Coincide con los datos: el eje Y tiene más holgura (2,4° contra 0,8°) y más retardo
  (0,41 s contra 0,27 s), y casi todas las zonas de traba están del lado −Y, donde el servo Y
  tiene que levantar el plato.
- **Solución de fondo:** cambiar el servo Y y volver a medir su tabla.
- **Parche en el firmware:** compensación de zona muerta por eje (X 1°, Y 2°) y despegue por
  eje (X 1°/s, Y 2°/s).
- Para el informe: la asimetría entre los ejes viene del actuador y está medida.

### Ensayo corto tras lubricar un servo (2026-11-13, `sesion_20261113_150437`)

Ensayo automático (modo 3) y 100 s de modo centro, con el firmware de compensación por eje.
- **El eje X empeoró:** c efectivo 0,06 (antes 0,19) y zona muerta ≈ 2,5° (antes 1,2°). En
  modo centro, la bola quedó en x ≈ −110 mm durante 100 s mientras se pedían −1,5° a −3,8° en X.
  Los círculos quedaron corridos a (−95, −70) mm.
- Eje Y sin cambios claros: c 0,24.
- **Hipótesis:** el brazo del servo X (GPIO19, lado derecho) resbala sobre el eje, por
  lubricante en las estrías o por un tornillo aflojado. Pendiente: revisión del equipo y repetir
  el ensayo corto.
- B3 con este log (validando con `112242`): FIT de 71 % y 70 %, contra 66 % y 51 % del nominal.

### 2026-11-13 — Log `sesion_20261113_151156` (después de lubricar) y nuevo trim

- 10 min: ensayo corto (modo 3) y ~8 min en modo centro. Detección 100 %.
- Escalones: X no llega a ±5 mm (error de 7 a 24 mm al final de cada escalón de 8 s). Y mejora y llega en 4,6–7,6 s en algunos escalones.
- Modo centro (200–600 s): la bola queda en (−89, −2) mm de media, con una salida media de la ley de θx = −2,05° y θy = −1,44°.
- B3 (ident 151156, valid 112242): τ común 270 ms (X 340, Y 270). X: c 0,18, b −52,2 mm/s² (desnivel equivalente −1,68°), f 0,86°. Y: c 0,28, b −72,6 mm/s² (−1,50°), f 1,18°.
- Interpretación: X recuperó su ganancia (c 0,06 en 150437 → 0,18), pero el neutro de X se corrió unos −1,7°. Lo más probable es que el brazo del servo se haya movido o reasentado durante la lubricación. Y también muestra un desnivel de −1,5° (y su ley media coincide, −1,44°, con la bola centrada).
- Decisión: `TH_TRIM` pasa de {0,45; 1,2} a **{−1,25; −0,25}°** en `bop_mapeo.ino` y `bop_prueba_circulo_lazo.ino`. Para X se usó el desnivel de B3 (−1,68°) y no la ley media (−2,05°), porque la bola estaba pegada por fricción y eso sesga la ley media (el mismo error que con el TRIM +2,5 anterior). Para Y coinciden las dos estimaciones.
- Pendiente: repetir el ensayo corto con el trim nuevo y confirmar que la bola se centra en X.

### 2026-11-13 — Ensayo de centrado (modo 5 en `bop_mapeo.ino`)

- Pedido del equipo: más pruebas centradas en la tarea de centrar la bola. Se agregó `MODO_BOOT = 5` (~9,5 min): escalones al centro desde 8 direcciones a 60 mm (fase 12), empujones de ±2° y ±3° durante 0,3 s (fase 13), desniveles constantes de ±1° durante 25 s (fase 14) y 60 s quieta. Detalle en `firmware/LEEME_prueba_lazo.md`.
- Simulado con el mismo código del firmware: |x| ≤ 64 mm, sin pausas de seguridad, para c entre 0,15 y 0,57, τ de 0,40 a 0,44 s y 1° de desnivel real. Es una simulación, no una medición.
- Observación de diseño: con CONJUNTO = 1, Kp = 0,0073 °/mm. Un desnivel de 1° solo con el proporcional dejaría la bola a ~140 mm. Lo que la sostiene es la compensación de zona muerta y el despegue. Además, el integrador se descarga fuera de E_ZONA = 40 mm. Por eso un trim mal ajustado deja la bola lejos del centro (log 151156). La fase 14 lo mide.

### 2026-11-13 — Versión de trabajo del controlador (`firmware/bop_controlador_estable/`)

- Pedido del equipo: volver a la versión más funcional para seguir probando.
- Elegida la de los logs `105517` (mejor círculo de todos) y `105834`: controlador original, zona de 5 mm, integrador con descarga (commit `8d0f938`). Solo se cambió `TH_TRIM` a {−1,25; −0,25}°.
- Comparación real que la respalda (tabla "Prueba del rediseño"): círculo con error mediano de 30 mm, contra 45 a 58 mm del rediseño. En escalones, el rediseño terminó más cerca (1 a 47 mm, contra 9 a 80 mm).
- En simulación, el original hace un ciclo límite de ±35 a 50 mm en Y con 1° de holgura. No se vio en `105834` (|y| mediano de 6 mm en modo centro). Es para vigilar.

### 2026-11-18 — Nivel corrido otra vez (`sesion_20261118_092357`, modo centro, 70 s)

- Firmware `bop_controlador_estable` con `TH_TRIM = {−1,25; −0,25}`. Bola detectada el 100 %.
- A los 2,5 s la bola salió de (−5, −11) mm hacia la esquina (+x, +y), chocó con el borde en
  x ≈ 127 mm y quedó **55 s quieta en (110,4; 57,6) mm**.
  - La aceleración de salida, de unos 1000 mm/s², es demasiado grande para un error de nivel de
    1 a 2°. Lo más probable es que la bola se haya soltado o empujado con la mano. Ese tramo no se
    usa para estimar el nivel.
- **Con la bola quieta, la ley pedía +3,60° (X) y +1,80° (Y), y el integrador estaba en 0.**
  - Fuera de `E_ZONA` (40 mm) el integrador se descarga, así que nada corrige el nivel: es el
    mismo defecto que se anotó con el log 151156.
  - Con el trim, el plato recibía +2,35° (X) y +1,55° (Y), y aun así la bola no volvía.
- **Estimación del nivel.** La bola llegó a ese punto rodando hacia el centro (−x, −y), así que
  quedó en el borde de la zona muerta. Entonces, nivel = aplicado − zona muerta. Con la zona
  muerta de B3 del log 151156 (X 0,86°, Y 1,18°) da **+1,5° (X) y +0,4° (Y)**.
  - Incertidumbre de ~1°: la zona muerta varió entre 0,9 y 1,9° de un ensayo a otro.
  - No se usa la ley media sin restar la zona muerta: ese fue el error del trim +2,5 del 2026-11-09.
- **Cambio:** `TH_TRIM = {1,5; 0,4}` en `bop_controlador_estable.ino`. Es el único cambio.
- **Pendiente:**
  - Probar 60 s en modo centro, soltando la bola quieta, sin empujarla, en 3 o 4 puntos, y
    mandar el CSV. Con la bola quieta cerca del centro se afina el trim: trim + ley media.
  - Decidir si el integrador debe seguir sumando con la bola quieta lejos de la referencia, como
    en el diseño de la Etapa C. Así corrige solo el nivel, en vez de reajustar el trim cada vez.

### 2026-11-18 — Integrador con la bola quieta en cualquier posición (`bop_controlador_estable`)

- **Pedido del equipo.** El integrador vuelve a la regla de la Etapa C: suma siempre que la bola
  esté quieta (4 cuadros con |v̂| < 25 mm/s), cerca o lejos de la referencia, con el error
  recortado a ±30 mm y el tope `I_MAX` de 3°.
- **Descarga.** La descarga (τ = 1,5 s) solo actúa con la bola **en movimiento** a más de
  `E_ZONA` (40 mm). La zona de 5 mm y el clamping no cambian.
- **Por qué.** En el log 092357 la bola quedó quieta a 110 mm con el integrador en 0. Con la
  bola quieta lejos, ahora el integrador sube 0,68°/s hasta despegarla. Así corrige solo el
  error que deje el trim.
- **Simulación de un eje** (`firmware/simulaciones/sim_integrador_2026-11-18.py` y su salida;
  modelo simplificado, no es el MIL):
  - Casos: c de 0,2 a 0,57, τ de 0,27 y 0,4 s, rozamiento de 1 a 1,5° y error de nivel de 0 a
    ±1,5°.
  - Ley anterior: en 3 de los 30 casos la bola queda quieta a 51–57 mm del centro.
  - Ley nueva: \|x\| ≤ 13 mm en los últimos 20 s de todos los casos. Lo que queda (≈ 1 a 10 mm)
    viene de la zona de 5 mm más el rozamiento.
- **Riesgo conocido.** Si se sostiene la bola con la mano lejos del centro, el integrador se
  carga hasta 3°. Al soltarla se descarga mientras la bola se mueve lejos de la referencia.
- **Pendiente:** probarlo en el prototipo (modo centro, bola soltada quieta en 3 o 4 puntos) y
  mandar el CSV.

### 2026-11-25 — Enunciado del proyecto final y segunda estrategia (LQR)

- **Enunciado recibido** y guardado en `Intrucciones.txt`. Pide:
  - grupos de 4 personas, un informe y el prototipo funcionando;
  - **dos estrategias de control distintas** con MBD, las dos validadas hasta MIL;
  - una de ellas llevada hasta la implementación física.
  - No fija requisitos numéricos: siguen los R1–R4 del equipo.
- **Faltaba la segunda estrategia.** Se agregó un LQR con acción integral (LQI), con un modelo
  de diseño que incluye el retardo como estados (predictor):
  - `etapaC/C2_disenar_LQR_BoP.m` y las funciones `bop_modelo_lqr`, `bop_ley_lqr`,
    `dlqr_propio` y `bop_lazo_lineal_lqr`;
  - `etapaD/D2_MIL_LQR_BoP.m` corre el MIL del PID y del LQR en condiciones idénticas.
  - Detalle en `etapaC/LEEME_etapaC.md`, sección 7.
- **Cambios en funciones compartidas:**
  - `bop_controlador_paso` despacha según `C.tipo` ('LQR' o, por defecto, el PID).
  - `bop_controlador_estado0(C)` agrega los estados del LQR.
  - `bop_mil_simular` le pasa C a `bop_controlador_estado0`.
  - El camino del PID no cambió: en Octave, el D1 del PID repite ts 1,30 s, Mp 4,47 % y
    ess 0,156 mm, iguales a la corrida anterior en Octave.
  - `bop_ley_control.m` (la fuente del código generado) **no se tocó**: E, F y G siguen válidas.
- **Resultados (Octave 8.4, preliminares hasta correrlos en MATLAB; consolas en
  `etapaC/verificacion_octave/` y `etapaD/verificacion_octave/`):**
  - Pesos finales: e_max 100 mm, v_max 300 mm/s, θ_max 5°, q_z 1e-4, recorte del integrador
    ±5 mm.
  - Ganancias: Ke = 0,0812 °/mm, Kv = 0,0471 °/(mm/s), Kz = 0,0461 °/(mm·s).
  - Márgenes: PM 41,1° y GM +12,4/−15,2 dB, contra 40,9° y +11,8/−12,6 dB del PID.
  - MIL, ensayo de requisitos: ts 2,03 s, Mp 5,2 %, ess 0,15 mm (cumple), contra 1,30 s,
    4,5 % y 0,16 mm del PID.
  - El LQR pide 8,5° contra 3,6° y tiembla 0,62° contra 0,31°.
  - Con 120 ms de retardo, el LQR cumple (1,77 s) y el PID no (3,90 s).
  - Con c = 0,2 ninguno cumple.
  - Detalle en `etapaD/LEEME_etapaD.md`, sección 5.
- **Pesos descartados:**
  - q_z = 1e-5: Mp 19 % en el MIL.
  - Recorte de ±10 mm: ts 3,2 s.
  - Recortes de 2–3 mm: no corrigen el desnivel.
  - q_z ≥ 2e-4: PM menor que 40°.
- **Selección:** el PID sigue hasta la implementación, porque usa menos inclinación, tiembla
  menos, corrige el desnivel más rápido y es más simple. Así queda en el informe
  (sección III-C).
- **Pendiente para el equipo:** correr en MATLAB `etapaC/C2_disenar_LQR_BoP` y
  `etapaD/D2_MIL_LQR_BoP`, y mandar las consolas. El informe cita hoy los números de Octave; con
  el PID, Octave y MATLAB coincidieron salvo la secuencia de ruido.
- **Telemetría en consola (`main_vision.py`) verificada con el firmware actual:**
  - Se compiló en la PC la función `enviarTelemetria` de `bop_controlador_estable.ino` y el
    parser de Python decodifica bien su trama.
  - En una prueba con un puerto serie virtual y una ESP32 simulada (loop de 40 ms), la consola
    tuvo telemetría en cada impresión: 74 tramas buenas y 0 malas.

### 2026-11-25 — Firmware de prueba del LQR (`firmware/bop_controlador_lqr/`)

- Pedido del equipo: probar el LQR en la ESP32 **sin tocar el PID**.
- `bop_controlador_estable/` (PID, la versión que mejor funciona) no se modificó.
- El nuevo es una copia con la ley cambiada por el LQR de C2:
  - las 4 inclinaciones ya mandadas, después del límite de velocidad, alimentan el predictor;
  - integrador con recorte de ±5 mm, clamping y tope de ±3°;
  - en modo círculo no usa la predicción `x + v·TAU_PRED`, porque el predictor ya está en la
    ley.
- Verificación en la PC:
  - la ley extraída del firmware, compilada con g++, coincide con `bop_ley_lqr.m` en 300 pasos
    (diferencia máxima de 9e-5°);
  - los dos sketches compilan con g++ usando stubs de Arduino;
  - falta compilarlo para la ESP32 en el Arduino IDE.
- `main_vision.py`: en la terminal la etiqueta pasa de "PID X/Y" a "Ley X/Y", para los dos
  firmwares.
- Pendiente: probarlo en el plato, primero en modo centro y después el ensayo automático, y
  mandar los CSV. Procedimiento en `firmware/LEEME_prueba_lazo.md`.

### 2026-11-25 — Primera prueba del LQR en el prototipo

Logs en `datos_prototipo/etapaB/`:
- `sesion_20261125_100025`: ensayo automático (84 s) y después modo centro (78 s);
- `sesion_20261125_100503`: modo centro, 93 s, con la bola soltada a mano varias veces.

Bola detectada el 100 % en el ensayo y el 91 % en el centro; las pérdidas son los momentos en que
se movía la bola con la mano.

- **Era el LQR:** la regresión de la ley de la telemetría contra el error, la velocidad y las 4
  inclinaciones pasadas da [0,072; 0,045; −0,16; −0,18; −0,16; −0,10], contra el diseño
  [0,081; 0,047; −0,16; −0,17; −0,18; −0,085].
- **Ensayo automático, frente al PID en el mismo ensayo (`105834`, 2026-11-13):**

| | PID | LQR |
|---|---|---|
| Escalones (tramos de 4,8 s): error al final | 9 a 80 mm | 2 a 27 mm |
| Escalones: sobrepaso | 0 % | 0–4 % en X; 49–67 % en Y |
| Mejor escalón | — | X −40 → 0: ts 4,2 s, error final 2,0 mm |
| Perturbación (fase 3): error mediano | 43 mm | 17 mm |
| Círculos de 50 mm (fases 4 y 5): error mediano | 87–95 mm | 19–24 mm |
| Inclinación mediana / máxima | 1,6–2,3° / 5,7° | 1,4–1,7° / 5,7° |

- **Modo centro:** la bola vuelve siempre que se la suelta, sin oscilación creciente, pero se
  queda a unos 10–35 mm del centro y nunca entra en ±10 mm.
  - En `100503` el integrador del eje X llega al tope de −3° (`I_MAX`) y ahí se queda.
  - Pide unos −2,2° en X, que con el trim de +1,5° son ≈ −0,7° aplicados: queda dentro de la
    zona muerta.
  - Lectura: el trim X {1,5} está pasado; el integrador intenta corregirlo y se topa con
    `I_MAX`.
- **Pendiente:**
  - subir `I_MAX` del LQR a 5° (o bajar el trim X a ~0) y repetir el modo centro;
  - leer en la telemetría el `tel_Ix` en reposo para fijar el trim.
  - Decidir con el equipo si el informe reporta el LQR en el prototipo. Hoy el PID es la
    estrategia seleccionada para E–H.
- **Actualización (mismo día):**
  - En el log `100025`, en modo centro después del ensayo, el integrador **Y** también quedó en
    +3°, con la bola a 17 mm en Y. Pasa en los dos ejes.
  - `I_MAX` del LQR pasa de 3° a **5°** (`bop_controlador_lqr.ino`). El firmware del PID no
    cambia.
  - **Decisión del equipo (opción recomendada):** el PID sigue siendo la estrategia
    seleccionada para E–H. El informe agrega en la sección VI la prueba del LQR en el
    prototipo (tabla PID vs LQR del mismo ensayo); la discusión y las conclusiones dicen que el
    LQR es el candidato para la siguiente iteración.
  - Métricas reproducibles con `informe/scripts/preparar_datos.py`.

### 2026-11-25 — PID y LQR en un solo firmware (`firmware/bop_controlador_pid_lqr/`)

- Pedido del equipo: elegir el controlador con el botón BOOT.
- Secuencia: desarmado → centro PID → centro LQR → círculo PID → círculo LQR → ensayo PID →
  ensayo LQR → desarmado. El círculo se agregó después, el mismo día. El LED da tantos destellos
  como el número del paso.
- Leyes copiadas sin cambios; con g++ dan una diferencia exacta de 0 frente a los firmwares
  originales en 2000 pasos.
- Bit 3 de `tel_banderas` = LQR. `main_vision.py` muestra en la terminal el controlador y el
  modo.
- Los firmwares `bop_controlador_estable` (PID) y `bop_controlador_lqr` se conservan. Al LQR
  solo se le agregó el bit 3 en la telemetría.

### 2026-11-30 — C2 y D2 corridos en MATLAB R2026a

- Consolas guardadas en `etapaC/resultados/C2_consola.txt` y `etapaD/resultados/D2_consola.txt`.
  El equipo pegó solo las consolas; faltan subir los `.mat` y `.csv` de esas carpetas.
- **C2:** idéntico a Octave. `dlqr` confirma K (diferencia 2,1e-13).
- **D2:**
  - El PID repite el D1 de MATLAB.
  - El LQR da **ts 1,00 s**, Mp 4,6 %, ess 0,40 mm, θmax 8,8° y temblor de 0,52° (Octave daba
    2,03 s y 5,2 %; la diferencia es la secuencia de ruido, con Mp cerca del 5 % de la banda).
  - Con 120 ms de retardo: LQR 1,27 s (cumple), PID 3,03 s (no cumple).
  - Desnivel: el PID vuelve a < 3 mm en 7,4 s y el LQR en 8,3 s.
- **Informe actualizado:** tabla de la sección III-C con los números de MATLAB.
  - El texto ya no dice que el PID sea más rápido. La selección se justifica por el esfuerzo del
    actuador y el temblor, frente a la holgura del mecanismo, más la simplicidad.
  - La curva del LQR de la figura del MIL sigue siendo la de Octave (falta el CSV de MATLAB).
- (2026-11-30) El equipo subió los resultados completos de C2 y D2 (commit `7b74948`). La
  figura del MIL del informe usa ahora la curva del LQR de MATLAB (θmax 8,82°, igual que la
  consola).
- (2026-11-30) Autores completos en el informe: Anthony Villalta Ramírez (2022133951) y Yonaikel
  Tencio Valverde (2021057737). El informe queda sin pendientes.

## 2026-11-30 — MIL en Simulink (D3, D4) y preparación para código (E4)

**Por qué.** El profesor pidió que las simulaciones sigan el proceso del Proyecto 1, donde el MIL
fue un modelo de Simulink.

**Modelos.** Los arman `etapaD/D3_build_MIL_BoP` y `etapaE/E4_Code_preparation_BoP`:
- `etapaD/BoP_MIL_PID.slx` y `BoP_MIL_LQR.slx`: tres ramas, como `A8_TCLab_MIL_SIMC.slx`;
- `BoP_MIL_PID_LQR.slx`: compara las dos estrategias, como `A9_TCLab_MIL_CSD.slx`;
- `etapaE/BoP_Code_preparation.slx`: como `A9_Code_preparation.slx`.

Los bloques llaman a las mismas funciones del MIL por script. Los parámetros están en
`funciones_simulink/mil_param_BoP.m`, que se genera desde C1, C2 y A0.

**Resultados.** MATLAB R2026a, `etapaD/resultados/D4_consola.txt` y `etapaE/resultados/E4_consola.txt`:

| Ensayo | Resultado |
|---|---|
| Requisitos, PID con AW | ts 1,30 s, Mp 4,4 %, ess 0,17 mm, máx \|x\| 102,5 mm: cumple R1–R4 |
| Requisitos, LQR con AW | ts 1,00 s, Mp 4,6 %, ess 0,38 mm, máx \|x\| 105,5 mm: cumple R1–R4 |
| Empujón | Igual que D1/D2. PID con y sin AW idénticos (ess 4,49 mm). LQR: ess 13,32 mm sin AW y 12,23 mm con AW. Todos pasan el borde (133 mm) |
| Desnivel de 1° | PID máx 28,8 mm; LQR máx 20,2 mm |

**Simulink contra el script.** Mismos ts y Mp en los 16 casos. Diferencia máxima de x̂: 0,30 mm
en requisitos, 0,73 mm en empujón y 0,13 mm en desnivel; de θ_cmd, 0,06° como máximo. Las
causas son el integrador (ode4 con 1/3000 s frente a RK4 con Ts/33), el manejo de eventos y la
rejilla de cuadros corrida 1,7 ms. La emulación en Octave había anticipado lo mismo
(`etapaD/verificacion_octave/D4_emulacion.txt`).

**E4.** `BoP_Code_preparation` contra `Lazo_PID_conAW`: igualdad exacta en θ_cmd, I, x̂ y
saturado (196 y 181 cuadros). PASS.

**Informe.** Sección III-C con la Fig. `fig:mil_slx` (subsistema exportado del PDF del equipo,
`informe/figuras/Lazo_PID_conAW_slx.png`) y la Tabla `tab:mil_slx`. La Sección IV-B menciona E4.
El informe pasó a 11 páginas; el profesor no fijó un límite.

**No hecho:** no hay modelo de Simulink para la implementación (equivalente a
`TCLab_Implementation.slx`). En el plato corre el firmware escrito a mano.

## 2026-11-30 — Etapa H en Simulink (H0) y limpieza del informe

**Por qué.** El equipo pidió el equivalente a `TCLab_Implementation.slx`.

**Modelos** (los arma `etapaH/H0_build_Implementation_BoP`):
- `etapaH/Controller_implementacion.slx`: copia de `Controller_BoP`. Cambian solo la placa y
  `Ts_impl` = 1/300 s.
- `etapaH/BoP_Implementation.slx`: recepción, supervisor, controlador por eje en subsistemas
  habilitados, actuación y telemetría 0xBC.

**Entradas y salidas** en `etapaH/bop_io/bop_io.cpp`: serie a 921600 baudios, LEDC de 16 bits a
50 Hz, botón y LED.

**Lógica** probada en Octave (`etapaH/verificacion_octave/H_probar_logica_salida.txt`): tramas
partidas o con basura, pulso en reposo de 1565,0/1558,0 µs (igual al firmware), modos, watchdog,
saltos, ensayo y telemetría leída con el parser de `transmitter.py`.

**Pendiente:** correr H0 en MATLAB, cargarlo en la ESP32 y hacer los ensayos (centro y 3 ensayos
de escalones). Después hay que reescribir la Sección VI y el cierre de las conclusiones con esos
logs.

**Informe.** Se quitaron las menciones al enunciado, al Proyecto 1 y al equipo, y las
aclaraciones de ese tipo (pedido del equipo).

## 2026-11-30 — Cierre de la Etapa H e informe

**H0 en MATLAB:** los dos modelos quedaron armados y la actualización del diagrama pasa sin
errores (`etapaH/resultados/H0_consola.txt`).

**Build, Deploy & Start:** no compila porque falta el núcleo ESP32 del paquete de Arduino
(`arduino:build:CoreNotInstalled`). Se resuelve con el Hardware Setup del paquete. El equipo ya
no tiene la ESP32 ni la planta, así que el modelo no se cargó en la placa.

**Informe, Sección VI:**
- describe `Controller_implementacion.slx` y `BoP_Implementation.slx` (Fig. `fig:impl`) y la
  cadena completa;
- los resultados son los de los ensayos del prototipo, que tenían además la zona de 5 mm y el
  tope del integrador de 3°;
- se quitaron las frases sobre el firmware escrito a mano y sobre las versiones no probadas.

**Conclusiones:** describen la organización de la implementación.
