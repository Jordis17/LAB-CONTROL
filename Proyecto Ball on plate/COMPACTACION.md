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

Las 27: `b3_alinear_telemetria`, `b_corregir_inclinacion`, `bop_cinematica_directa`,
`bop_controlador_estado0`, `bop_discretizar`, `bop_lazo_lineal`, `bop_metricas_error`,
`bop_metricas_respuesta`, `bop_mil_config`, `bop_modelo_lqr`, `bop_param_con`,
`bop_terminos_error`, `escribir_csv`, `g_pil_reiniciar`, `guardar_caso`, `imprimir_corto`,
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

**Los diecisiete scripts de actividad** (`A0` a `G5`), que son la estructura del trabajo.

**`A0_parametros_BoP.m`** queda como archivo propio: lo usan 13 archivos y también el
código que corre desde Simulink.

## Pendiente de verificar

Este refactor **no se probó en MATLAB**. Antes de usar esta versión hay que correr las
ocho etapas y comprobar que los resultados coinciden con los de `entrega_final`:

1. `A1`, `A2` → comparar con `etapaA/resultados/A2_consola.txt`
2. `B3` → comparar con `etapaB/resultados/B3_consola.txt`
3. `C1`, `C2` → comparar con `etapaC/resultados/C1_consola.txt` y `C2_consola.txt`
4. `D1`, `D2`, `D4` → comparar `D1_metricas.csv` y `D4_metricas.csv`
5. `E1`, `E2`, `E4` → regenerar código y comparar con `etapaE/codigo_generado/`
6. `F1` → `F1_metricas.csv`
7. `G3`, `G4`, `G5` → `G4_resultados.csv`, `G5_metricas.csv`
8. Abrir los ocho `.slx` y comprobar que actualizan sin errores

Si algo falla, la causa más probable es una llamada que quedó sin el prefijo
`bop_util.` o una función que Simulink buscaba por nombre.
