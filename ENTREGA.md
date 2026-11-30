# Entrega final — Ball on Plate (EL5409, II Sem 2026)

Rama `entrega-final`, creada el 2026-11-22. Junta todo lo que había en las dos ramas de trabajo:

- `claude/lucid-ride-8oapta`: plantilla del informe, trim {1,5; 0,4}° y el integrador nuevo.
- `claude/great-bell-pprlzs`: README paso a paso y telemetría en consola, de Anthony.

Lo que falta para cerrar se termina **en esta rama**.

## 1. Qué hay y dónde

| Entregable | Dónde | Estado |
|---|---|---|
| Informe (LaTeX, IEEE dos columnas) | `informe/` (`informe.tex`, `sec/`, `datos_graficas/`, `informe.pdf`) | Completo, 11 páginas, sin pendientes |
| Guía del informe (fuentes de cada número, datos de cada figura) | `informe/LEEME.md` | Al día |
| Estado del proyecto (decisiones, mediciones, discrepancias) | `estado_proyecto.md` | Al día hasta el 2026-11-30 |
| A — Modelo de la planta | `etapaA/` (scripts, `resultados/` de MATLAB R2026a) | Corrida en MATLAB |
| B — Identificación | `etapaB/` (B1, B2, B3), logs en `datos_prototipo/etapaB/` | B3 con datos reales (modelo nominal en la sección II-D del informe); B1 y B2 no se usaron |
| C — Diseño | `etapaC/` (C1 PID, C2 LQR) | Las dos corridas en MATLAB R2026a |
| D — MIL | `etapaD/` (D1 PID, D2 PID contra LQR; D3/D4: `BoP_MIL_PID.slx`, `BoP_MIL_LQR.slx`, `BoP_MIL_PID_LQR.slx`) | Script y Simulink, corridos en MATLAB R2026a; coinciden (≤ 0,3 mm en requisitos) |
| E — Código | `etapaE/Controller_BoP.slx`, `BoP_Code_preparation.slx` (E4), `codigo_generado/`, `tabla_modelo_codigo.md` | Cerrada (Advisor 0 Fail; E4 igualdad exacta con el MIL de Simulink) |
| F — SIL | `etapaF/BoP_Test_SIL.slx`, `resultados/` | Cerrada (igualdad exacta, 271/271 muestras) |
| G — PIL | `etapaG/` (PIL propio en la ESP32) | Cerrada (igualdad exacta) |
| H — Implementación física | `etapaH/Controller_implementacion.slx`, `etapaH/BoP_Implementation.slx` (H0); ensayos del prototipo en `datos_prototipo/etapaB/` | Modelos armados y diagrama actualizado sin errores (H0_consola.txt). La compilación para la placa pide instalar el núcleo ESP32 (Hardware Setup del paquete) |
| Firmware para la presentación | `firmware/bop_controlador_pid_lqr/` (BOOT elige PID o LQR, con modo círculo) | **Sin probar en el plato** todavía; los dos firmwares separados sí se probaron |
| Pipeline de visión | `proyecto_ControlDIP-develop/` (README con los comandos paso a paso) | Funciona; ver la nota de la sección 4 |
| Mediciones del prototipo | `datos_prototipo/` (cámara, mecánica, logs) | — |

## 2. Compilar el informe

```bash
cd informe
latexmk -pdf informe.tex
```

En Overleaf: subir la carpeta `informe/` completa y compilar `informe.tex` con pdfLaTeX. Hoy
tiene 10 páginas y `\mostrarpendientesfalse` ya está puesto.

## 2b. Cumplimiento del enunciado (`Intrucciones.txt`), revisado el 2026-11-26

| Requisito | Estado | Evidencia |
|---|---|---|
| Grupo de 4 | ✅ | Abner López, Jordi Segura, Anthony Villalta Ramírez (2022133951), Yonaikel Tencio Valverde (2021057737) |
| a) Informe escrito | ✅ casi listo | `informe/informe.pdf`, 10 páginas, IEEE dos columnas, sin pendientes visibles. completo |
| b) Prototipo funcionando | ✅ con observaciones | Los dos controladores corrieron en el plato (PID 2026-11-13, LQR 2026-11-25), en un mismo firmware (`bop_controlador_pid_lqr`, BOOT elige). Ninguno cumple todos los requisitos en la planta real (sección VI) |
| Dos estrategias de control distintas con MBD | ✅ | PID con integración condicional (asignación de polos, C1) y LQR con acción integral (Riccati, C2) |
| Las dos validadas hasta MIL | ✅ | D1 (PID) y D2 (PID y LQR en condiciones idénticas), los dos en MATLAB R2026a (2026-11-30), con todos sus resultados en el repo |
| Una estrategia hasta la implementación física | ✅ | PID: código (E), SIL (F) y PIL (G) con igualdad exacta, y prototipo. En el plato corre firmware escrito a mano con la misma ley (el informe lo dice) |
| Formato (el del Proyecto 1: IEEE, 8–10 páginas, sin anexos) | ✅ | 10 páginas; todas las figuras, tablas y ecuaciones citadas en el texto |

## 2c. Rúbrica del informe técnico (30 % de la nota), revisada el 2026-11-30

| Criterio | Peso | Dónde está en el informe | Observaciones |
|---|---|---|---|
| 1. Planteamiento del problema y requisitos | 10 % | Sec. I, Tabla I (R1–R4 y márgenes) | Desde el 2026-11-30 dice de dónde sale cada valor. Los requisitos los fijó el equipo porque el enunciado no da números |
| 2. Modelado y validación de la planta | 20 % | Sec. II: modelo físico, linealización y su error, sensor y actuador medidos, identificación B3 en lazo cerrado, validación con otros datos, residuo y modelo nominal | Completo |
| 3. Diseño y MIL de las dos estrategias | 25 % | Sec. III: PID (asignación de polos) y LQR (Riccati, Bryson), márgenes de los dos (Tabla IV), MIL en condiciones idénticas, saturación y anti-windup, robustez (Tabla V) | MIL en Simulink como en el Proyecto 1 (Fig. 5, Tabla X), contrastado con el script |
| 4. Verificación SIL y PIL | 20 % | Sec. IV y V: `Controller_BoP.slx`, Advisor sin Fail, tabla modelo–código, SIL y PIL con igualdad exacta, qué corre en la ESP32 | La ruta de PIL es propia; el informe explica por qué |
| 5. Resultados experimentales y discusión | 15 % | Sec. VI y VII: escalones y círculo con PID y LQR en el plato, comparación con MIL, causas de las diferencias | Los requisitos R1 y R3 no se cumplen en el prototipo; el informe lo dice y lo explica |
| 6. Calidad del informe y documentación | 10 % | IEEE, 10 páginas, figuras y tablas citadas; repo con consolas, CSV y `estado_proyecto.md` | — |

**Nota sobre el criterio 3 (2026-11-30):** el MIL quedó en Simulink como en el Proyecto 1:
`BoP_MIL_PID.slx` y `BoP_MIL_LQR.slx` (tres ramas, como `A8_TCLab_MIL_SIMC.slx`),
`BoP_MIL_PID_LQR.slx` (como `A9_TCLab_MIL_CSD.slx`) y `etapaE/BoP_Code_preparation.slx` (como
`A9_Code_preparation.slx`). Diagramas exportados en `etapaD/resultados/D3_diagramas_BoP_MIL_PID.pdf`.
El equivalente a `TCLab_Implementation.slx` es `etapaH/BoP_Implementation.slx`, con
`Controller_implementacion.slx` (copia de `Controller_BoP.slx`).

## 3. Estado del informe (2026-11-22, histórico)

El informe quedó completo: 10 páginas, sin recuadros `PENDIENTE` y con todos los números
respaldados por un archivo del repo.

**Decisiones del equipo:**
- La sección VI reporta el firmware escrito a mano, con la misma ley, porque no se usó el código
  generado en la planta.
- No hay logs posteriores al 2026-11-18.
- Se usa el formato del Proyecto 1: IEEE a dos columnas, de 8 a 10 páginas, sin anexos.

**Lo único que falta:**
1. Nombres completos y carnés de Anthony y Yonaikel (`informe/informe.tex`, línea del
   `\author`).
2. Opcional: foto del prototipo, si cabe en la página 10.
3. Opcional: si se prueba el firmware vigente (trim e integrador del 2026-11-18), la sección VI
   dice que no se probó. Habría que actualizarla con ese log.

**Scripts nuevos del informe:**
- `informe/scripts/preparar_datos.py`: métricas de los escalones y del círculo desde los logs, y
  datos de la figura de validación.
- `informe/scripts/margenes_retardo.py`: márgenes con el modelo identificado. Su salida queda en
  `margenes_retardo_salida.txt`.

## 4. Telemetría en consola (commit `946641a` de Anthony, corregida el 2026-11-22)

Las tres líneas de telemetría de `main_vision.py` (error, PID e integrador, salida al motor)
quedaron fuera del bloque `if n % 30 == 0`. Se imprimían en cada cuadro con telemetría,
unas 25 veces por segundo, y eso podía bajar los fps del lazo.

- **Corrección:** se movieron dentro de ese bloque, así que salen una vez por segundo junto con
  la línea de posición.
- **Telemetría guardada:** usan la última telemetría válida (`tel_ultima`). Antes, si el cuadro
  30 no traía respuesta de la ESP32, se mostraba "Esperando telemetría" aunque sí estuviera
  llegando.
- **Respaldo:** la versión original de Anthony quedó en
  `proyecto_ControlDIP-develop/scripts/respaldo/main_vision_anthony_946641a.py`. También se puede
  recuperar con `git show 946641a:proyecto_ControlDIP-develop/scripts/main_vision.py`.
- El CSV no cambió.
