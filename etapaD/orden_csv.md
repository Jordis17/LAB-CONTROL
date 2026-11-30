# Orden de columnas de los CSV de la Etapa D

Todos en `etapaD/resultados/`, con fila de encabezado, separador coma y punto decimal.

| Archivo | Columnas |
|---|---|
| `D_caso_<nombre>.csv` (una fila por cuadro de cámara) | `t_cap_s` captura · `t_calc_s` cálculo en la ESP32 · `r_x_mm`, `r_y_mm` · `y_x_mm`, `y_y_mm` medición con ruido · `xh_x_mm`, `xh_y_mm` · `vh_x_mm_s`, `vh_y_mm_s` (Kalman) · `thcmd_x_deg`, `thcmd_y_deg` · `u_x_deg`, `u_y_deg` (sin saturar) · `sat_x`, `sat_y` (0/1) · `I_x_deg`, `I_y_deg` · `x_plato_mm`, `y_plato_mm` · `thx_plato_deg`, `thy_plato_deg` (del modelo, interpolados a t_cap) |
| `D6_lineal_vs_no_lineal_D1.csv`, `D6_lineal_vs_no_lineal_D2.csv` | `t_s` · `xh_lineal_mm` · `xh_no_lineal_mm` · `dif_mm` · `th_lineal_deg` · `th_no_lineal_deg` |
| `D1_metricas.csv` | `caso` · `eje` · `x0_mm` · `r_mm` · `tr_s` · `ts_s` · `Mp_pct` · `ess_mm` · `max_abs_xhat_mm` · `max_abs_x_plato_mm` · `th_min_deg` · `th_max_deg` · `pct_saturado` · `t_saturado_s` · `std_th_ss_deg` |

Casos (`<nombre>`): `D1_requisitos`, `D2_sin_saturacion`, `D2_sat_sin_AW`, `D2_sat_con_AW`,
`D2b_PIDclasico_sat_sin_AW`, `D2b_PIDclasico_sat_con_AW`, `D3_desnivel`, `D4_dos_ejes`.
Las métricas siguen las definiciones de `etapaC/C0_requisitos_BoP.m`; con un cambio de
referencia menor a 5 mm, tr, ts y Mp quedan en NaN.

## Segunda estrategia (D2)

| Archivo | Columnas |
|---|---|
| `D2_comparacion.csv` | `caso` · `controlador` (PID o LQR) · `eje` · `x0_mm` · `r_mm` · `tr_s` · `ts_s` · `Mp_pct` · `ess_mm` · `max_abs_xhat_mm` · `max_abs_x_plato_mm` · `th_min_deg` · `th_max_deg` · `pct_saturado` · `t_saturado_s` · `std_th_ss_deg` |
| `D_caso_LQR_<nombre>.csv` | Igual que `D_caso_<nombre>.csv`; `I_x_deg`, `I_y_deg` es el aporte del integrador del LQR (−Kz·z) |

Casos LQR: `L1_requisitos`, `L2_sin_saturacion`, `L2_sat_sin_AW`, `L2_sat_con_AW`, `L3_desnivel`, `L4_dos_ejes`.

## MIL en Simulink (D4)

| Archivo | Columnas |
|---|---|
| `D4_<modelo>_<ensayo>_<rama>.csv` (una fila por cuadro, eje X) | `t_cap_s` captura (reloj del script) · `r_mm` · `xh_mm` · `vh_mm_s` · `thcmd_deg` · `u_deg` (sin saturar; en la rama REF es igual a thcmd) · `I_deg` (aporte del integrador) · `saturado` (0/1) · `x_plato_mm` (del modelo, interpolado a t_cap) · `xh_script_mm` (x_hat del MIL por script en el mismo ensayo y rama) |
| `D4_metricas.csv` | `modelo` · `ensayo` · `rama` · `tr_s` · `ts_s` · `Mp_pct` · `ess_mm` · `max_abs_xhat_mm` · `max_abs_x_plato_mm` · `thcmd_min_deg` · `thcmd_max_deg` · `t_saturado_s` · `script_tr_s` · `script_ts_s` · `script_Mp_pct` · `script_ess_mm` · `script_max_abs_x_plato_mm` · `max_abs_dif_xhat_mm` · `rmse_dif_xhat_mm` · `max_abs_dif_thcmd_deg` · `n_cuadros` |

Modelos: `BoP_MIL_PID`, `BoP_MIL_LQR`, `BoP_MIL_PID_LQR`. Ensayos: `requisitos`, `empujon`,
`desnivel`. Ramas: `PID_ideal`, `PID_sinAW`, `PID_conAW`, `LQR_ideal`, `LQR_sinAW`,
`LQR_conAW`, `PID`, `LQR`.
