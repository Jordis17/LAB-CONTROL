# Ball on Plate — Archivos de MATLAB y Simulink

EL-5409 Laboratorio de Control Automático, II Semestre 2026.
Informe: `informe/informe.pdf`.

Cada carpeta `etapaX` tiene sus scripts, sus funciones (`funciones/`) y sus resultados
(`resultados/`: consola de cada script, CSV y `.mat`). Los scripts se corren en MATLAB R2026a con la
carpeta de la etapa como carpeta actual; cada uno agrega al path lo que necesita.

| Etapa | Archivos | Qué hace |
|---|---|---|
| A — Modelo | `A0_parametros_BoP.m`, `A1_modelo_no_lineal_BoP.m`, `A2_linealizar_BoP.m` | Parámetros de la planta, modelo no lineal (Lagrange), linealización y error de la aproximación |
| B — Identificación | `B3_identificar_lazo_cerrado_BoP.m` | Identificación en lazo cerrado con los registros del prototipo (`datos_prototipo/etapaB`) y validación |
| C — Diseño | `C0_requisitos_BoP.m`, `C1_disenar_controlador_BoP.m`, `C2_disenar_LQR_BoP.m` | Requisitos; PID con integración condicional (asignación de polos); LQR con acción integral |
| D — MIL | `BoP_MIL_PID.slx`, `BoP_MIL_LQR.slx`, `BoP_MIL_PID_LQR.slx`, `D4_validar_MIL_BoP.m`; `D1_MIL_BoP.m`, `D2_MIL_LQR_BoP.m` | MIL en Simulink de las dos estrategias (sin saturación, saturado sin y con anti-windup, comparación PID–LQR) y métricas; casos de robustez y de dos ejes por script |
| E — Código | `Controller_BoP.slx`, `BoP_Code_preparation.slx`, `E1_verificar_equivalencia_BoP.m`, `E2_generar_codigo_BoP.m`, `E4_Code_preparation_BoP.m`, `codigo_generado/` | Controlador separado de la planta, equivalencia con el MIL, generación e inspección del código (Embedded Coder) |
| F — SIL | `BoP_Test_SIL.slx`, `F1_comparar_Normal_SIL_BoP.m` | Banco Normal–SIL y comparación muestra a muestra |
| G — PIL | `G3_preparar_PIL_ESP32_BoP.m`, `G4_PIL_controlador_ESP32_BoP.m`, `G5_PIL_lazo_cerrado_ESP32_BoP.m`, `pil_esp32/` | PIL en la ESP32: controlador solo y banco en lazo cerrado |
| H — Implementación | `Controller_implementacion.slx`, `BoP_Implementation.slx`, `bop_io/` | Copia del controlador para la ESP32 y lazo físico (recepción, supervisor, actuación, telemetría) |

Orden: A → B → C → D (`D1`, `D2`, `D4`) → E (`E1`, `E2`, `E4`) → F → G → H. Los modelos `.slx` ya
están construidos. Los scripts de la etapa G y el modelo de la etapa H necesitan la ESP32 conectada; G3 copia el código generado al sketch `pil_esp32/bop_pil_esp32` antes de compilarlo.

`informe/scripts/` tiene los dos scripts de Python que calculan las métricas experimentales y los
márgenes con retardo citados en el informe.
