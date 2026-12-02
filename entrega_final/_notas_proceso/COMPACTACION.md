# Versión compacta de los archivos de MATLAB

Copia de `entrega_final` con los `.m` consolidados. **El código es el mismo**: no se
cambió ningún algoritmo, ningún parámetro ni ningún resultado. Solo cambia dónde vive
cada función y cómo se la llama.

**90 archivos `.m` → 50.**

## Mover esta carpeta antes de usarla

Está dentro de `entrega_final` solo porque es la única carpeta conectada. **Sacala a un
nivel superior antes de abrir MATLAB.** Si las dos quedan bajo el mismo path, MATLAB ve
dos definiciones de cada función y toma la que aparezca primero.

## Qué se hizo

### 1. Catorce funciones de un solo uso pasaron a ser funciones locales

Se pegaron al final del único script que las llamaba. No cambia ninguna llamada.

| Función | Ahora vive en |
|---|---|
| `imprimir_ceros`, `imprimir_discreto`, `imprimir_metricas`, `imprimir_terminos`, `parametros_triplete`, `ultimo_valido` | `etapaA/A2_linealizar_BoP.m` |
| `b3_regresores`, `b_metricas_ajuste`, `leer_log_vision` | `etapaB/B3_identificar_lazo_cerrado_BoP.m` |
| `disenar_pd_asignacion`, `kalman_estacionario` | `etapaC/C1_disenar_controlador_BoP.m` |
| `bop_lazo_lineal_lqr`, `dlqr_propio` | `etapaC/C2_disenar_LQR_BoP.m` |
| `bop_perfil_triplete` | `etapaA/funciones/bop_simular_triplete.m` |

### 2. Veintisiete funciones compartidas pasaron a `bop_util.m`

Un `classdef` con métodos estáticos, en la raíz del proyecto. Conservan su nombre
exacto; lo único que cambia es que se llaman con prefijo:

```matlab
escribir_csv(archivo, enc, datos)        % antes
bop_util.escribir_csv(archivo, enc, datos)   % ahora
```

Las 26: `b3_alinear_telemetria`, `b_corregir_inclinacion`, `bop_cinematica_directa`,
`bop_controlador_estado0`, `bop_discretizar`, `bop_lazo_lineal`, `bop_metricas_error`,
`bop_metricas_respuesta`, `bop_mil_config`, `bop_modelo_lqr`, `bop_param_con`,
`bop_terminos_error`, `escribir_csv`, `guardar_caso`, `imprimir_corto`,
`imprimir_metricas_D`, `imprimir_requisitos`, `limpiar`, `pasa_falla`,
`pendiente_servo_plato`, `recortar`, `rmse_v`, `setP`, `setc`, `sino`,
`tiempo_recuperacion`.

Se reescribieron **176 llamadas en 16 archivos**.

## Qué NO se tocó, y por qué

**Veinticinco funciones que los modelos de Simulink resuelven por nombre.** Si se mueven,
los `.slx` dejan de encontrarlas:

`bop_aceleracion`, `bop_actuador`, `bop_controlador_paso`, `bop_ley_control`,
`bop_ley_lqr`, `bop_medicion`, `bop_mil_simular`, los siete `h_*` de la implementación,
`init_Controller_BoP`, `init_Controller_implementacion`, `ley_control_BoP_bloque`,
los cinco `mil_*`, y los tres `planta_bop_*`.

**Siete funciones que contienen funciones locales propias.** Un método estático no puede
contener funciones locales, y dos de ellas (`mil_extraer_R` y `g_pil_abrir`) tienen una
local llamada `leer` con firmas distintas, así que juntarlas obligaría a renombrar:
`bop_cinematica_inversa`, `bop_fk_plano`, `bop_modelo_lineal`, `bop_simular_triplete`,
`g_pil_abrir`, `g_pil_paso`, `mil_extraer_R`.

**`g_pil_reiniciar`.** Se devolvió a `etapaG/funciones/` después de la verificación: es la
única auxiliar que ninguna etapa reproducible ejercita, porque solo corre con la ESP32
conectada (ver abajo). Dejarla fuera del `classdef` evita que una función no probada viaje
dentro de un archivo que sí lo está.

**Los diecisiete scripts de actividad** (`A0` a `G5`), que son la estructura del trabajo.

**`A0_parametros_BoP.m`** queda como archivo propio: lo usan 13 archivos y también el
código que corre desde Simulink.

## Verificación

Se corrió `correr_todo_BoP` en esta carpeta, con `entrega_final` como referencia, y se
compararon los resultados contra los originales. Log: `corrida_20261201_203131.txt`.

**Etapas A a F — doce de doce corrieron sin error, resultados equivalentes.**

| Comparación | Resultado |
| --- | --- |
| `D1_metricas.csv`, `D4_metricas.csv`, `F1_metricas.csv` | idénticos |
| `A2_consola.txt`, `C1_consola.txt` | idénticos |
| `B3_validacion` | igual dentro de 2e-12 |
| Los diez archivos de `etapaE/codigo_generado/` | `Controller_BoP.c` y los demás, idénticos |
| `E2`, `E4`, `F1` (criterios propios) | PASS |

Las tres diferencias de texto que quedan no son del refactor: `C2_consola.txt` lleva un
espacio al final de cada fila de matriz (formato de `disp` en R2026a), y `B3_consola.txt` y
`D2_consola.txt` difieren en la línea del entorno gráfico y en la ruta de resultados. En
`rtwtypes.h` cambia un bloque de comentarios que documenta el tamaño de `long` del
anfitrión (32 bits en Windows, 64 en Linux); el código del controlador no cambia.

**Etapa G — no se ejecutó.** `G3` falla porque `arduino-cli` no está en la ruta que MATLAB
reporta en esta máquina, y `G4`/`G5` fallan al abrir `/dev/ttyUSB0`. Las dos cosas vienen
del proyecto original, no del refactor: los tres scripts usan ese puerto de Linux escrito
en el código, `G3` busca `arduino-cli` sin extensión y sus comentarios indican instalar
`python3-serial` con `apt`. La etapa G se desarrolló y se corrió en Linux.

Comparar los `.csv` de la etapa G, por lo tanto, no significa nada todavía:
`G4_resultados.csv` y `G5_metricas.csv` son las copias que se trajeron de `entrega_final`
al crear esta carpeta, así que la verificación los comparó contra su propio origen.

Lo que sí está comprobado de la etapa G es el diff: los tres scripts difieren de los
originales únicamente en diez líneas, todas del tipo `f(` a `bop_util.f(`, y las cuatro
auxiliares que intervienen (`pasa_falla`, `rmse_v`, `escribir_csv`, `bop_mil_config`) se
ejercitan de sobra en las etapas A a F. Para cerrarla por ejecución hay que correr
`correr_todo_BoP('grupos', {'hardware'})` en la máquina Linux donde se obtuvieron los
resultados originales.
