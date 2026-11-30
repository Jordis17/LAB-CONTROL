function H = h_param()
%H_PARAM Constantes de la implementacion (BoP_Implementation.slx).
% Las mismas del prototipo (firmware/bop_controlador_estable): pines, trama,
% protecciones, tabla servo-plato v3 y nivel del plato (trim).
%#codegen
H.Ts_base = 1/300;           % periodo de ejecucion del modelo [s]
H.Ts = 1/30;                 % periodo de la camara [s]
H.pasos_watchdog = 60;       % 200 ms sin tramas -> plato horizontal
H.pasos_cuadro = 10;         % 33 ms (rampa hacia horizontal con el watchdog)
H.slew_deg = 6;              % limite de velocidad del plato [deg por cuadro]
H.th_lim_deg = 10;           % saturacion [deg]
H.salto_mm = 60;             % salto maximo entre cuadros [mm]
H.pasos_antirrebote = 90;    % 300 ms
H.esc_mm = 40;               % escalones del ensayo [mm]
% Tabla servo -> plato medida (v3, 2026-11-09): comando [deg] -> plato [deg]
H.cmd_tab = [-40 -30 -20 -10 0 10 20 30 40];
H.th_tab = [25.00 19.90 14.10 8.65 4.25 -0.45 -4.50 -7.90 -10.90;    % X
            23.60 19.30 13.20 7.20 2.80 -1.80 -5.35 -8.20 -10.30];   % Y
H.trim_deg = [1.5 0.4];      % nivel del plato visto por la bola [deg]
H.us_neutro = 1500;
H.us_por_grado = 1000/90;
end
