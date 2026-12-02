# Ball on Plate — estructura del proyecto

Control de posición de una bola sobre un plato de dos grados de libertad, con una
cámara como sensor. El trabajo sigue el flujo de Model-Based Design: modelo,
identificación, diseño, MIL, generación de código, SIL, PIL e implementación física.

## Organización

| Carpeta | Contenido |
| --- | --- |
| `etapaA` | Parámetros, modelo no lineal y linealización |
| `etapaB` | Identificación de la planta a partir de ensayos en lazo cerrado |
| `etapaC` | Requisitos de desempeño y diseño de los dos controladores |
| `etapaD` | Evaluación Model-in-the-Loop y validación de requisitos |
| `etapaE` | Preparación y generación del código del controlador |
| `etapaF` | Verificación Software-in-the-Loop |
| `etapaG` | Verificación Processor-in-the-Loop sobre la ESP32 |
| `etapaH` | Modelos de la implementación física |
| `datos_prototipo` | Registros de los ensayos sobre el prototipo |
| `informe` | Fuentes LaTeX, figuras y datos de las gráficas |

Cada etapa guarda lo que produce en su propia subcarpeta `resultados`: consolas,
métricas en CSV, figuras y archivos `.mat`. Las auxiliares de una sola etapa viven
en su subcarpeta `funciones`.

## Archivos en la raíz

`bop_util.m` reúne las funciones auxiliares que comparten varias etapas. Se llaman
con el prefijo de la clase:

```matlab
bop_util.escribir_csv(archivo, encabezado, datos)
```

`A0_parametros_BoP.m` queda aparte porque lo usan tanto los scripts como el código
que corre desde Simulink.

## Scripts por etapa

| Script | Qué hace |
| --- | --- |
| `A0_parametros_BoP` | Parámetros geométricos, mecánicos y de muestreo |
| `A1_modelo_no_lineal_BoP` | Simula el modelo no lineal y mide su desviación de la recta |
| `A2_linealizar_BoP` | Lineariza alrededor del plato horizontal |
| `B3_identificar_lazo_cerrado_BoP` | Identifica la rodadura efectiva y el retardo |
| `C0_requisitos_BoP` | Fija los requisitos y la definición de cada métrica |
| `C1_disenar_controlador_BoP` | Diseña el PID con integración condicional |
| `C2_disenar_LQR_BoP` | Diseña el LQR con acción integral |
| `D1_MIL_BoP` | Corre el MIL del PID |
| `D2_MIL_LQR_BoP` | Corre el MIL del LQR en las mismas condiciones |
| `D4_validar_MIL_BoP` | Compara ambos contra los requisitos |
| `E1_verificar_equivalencia_BoP` | Comprueba que el modelo del controlador reproduce la ley |
| `E4_Code_preparation_BoP` | Revisa el modelo antes de generar código |
| `E2_generar_codigo_BoP` | Genera el código C y lo inspecciona |
| `F1_comparar_Normal_SIL_BoP` | Compara la ejecución normal contra la SIL |
| `G3_preparar_PIL_ESP32_BoP` | Compila y graba el código generado en la ESP32 |
| `G4_PIL_controlador_ESP32_BoP` | Compara el controlador en la ESP32 contra el MIL |
| `G5_PIL_lazo_cerrado_ESP32_BoP` | Verifica el lazo cerrado con el controlador en la ESP32 |

## Modelos de Simulink

| Modelo | Etapa |
| --- | --- |
| `BoP_MIL_PID.slx`, `BoP_MIL_LQR.slx`, `BoP_MIL_PID_LQR.slx` | D |
| `Controller_BoP.slx`, `BoP_Code_preparation.slx` | E |
| `BoP_Test_SIL.slx` | F |
| `Controller_implementacion.slx`, `BoP_Implementation.slx` | H |

`Controller_BoP.slx` es el modelo de referencia de las etapas de verificación y no
se modifica: la implementación física usa la copia `Controller_implementacion.slx`.

## Cómo reproducir los resultados

Desde la raíz del proyecto, con la carpeta y sus subcarpetas en el path de MATLAB
(`addpath(genpath(pwd))`), los scripts se corren en el orden de la tabla anterior.
Cada uno es independiente y lee lo que necesita de los `resultados` de las etapas
previas, así que para repetir una etapa sola basta con correr su script, siempre
que las anteriores ya se hayan corrido.

Las dependencias de herramientas son: las etapas A, B, C y D solo necesitan
MATLAB; `D4`, `E1` y `E4` abren modelos de Simulink; `E2` y `F1` necesitan
Embedded Coder y un compilador de C; y las tres de la etapa G necesitan la ESP32
conectada por USB. El puerto serie está escrito en la cabecera de esos tres
scripts y hay que ajustarlo al puerto de la máquina.

## Informe

Las fuentes están en `informe`. Se compila con

```
pdflatex informe && bibtex informe && pdflatex informe && pdflatex informe
```

Las gráficas se dibujan con pgfplots leyendo los CSV de `informe/datos_graficas`,
que `informe/scripts/preparar_datos.py` genera a partir de los registros del
prototipo.
