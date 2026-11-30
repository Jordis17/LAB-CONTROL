%% ETAPA D - SCRIPT 4: SIMULACION Y METRICAS DE LOS MODELOS MIL DE SIMULINK
% Corre los modelos que arma D3_build_MIL_BoP y calcula sus metricas con las
% mismas definiciones de toda la Etapa D (bop_metricas_respuesta, C0):
%
%   Parte 1  BoP_MIL_PID.slx      ensayo de requisitos y empujon de 420 mm/s con
%                                 desnivel de 1 deg; tres ramas (sin saturacion,
%                                 saturado sin AW, saturado con AW). Verifica R1-R4
%                                 en la rama con AW (como A8_validar_TCLab_SIMC).
%   Parte 2  BoP_MIL_LQR.slx      lo mismo con el LQR.
%   Parte 3  BoP_MIL_PID_LQR.slx  requisitos y desnivel de 1 deg con las dos
%                                 estrategias (como A9_metricas_CSD).
%   Parte 4  Simulink contra el MIL por script: cada rama se repite con
%            bop_mil_simular en las mismas condiciones y se comparan las
%            metricas y las senales cuadro a cuadro. Las dos implementaciones
%            usan las mismas funciones de planta y de control, pero distinto
%            integrador (ode4 con 1/3000 s frente a RK4 con Ts/33), distinto
%            manejo de eventos y el origen de la rejilla de cuadros corrido
%            (mil_ensayo_BoP). Se esperan diferencias pequenas, no cero; la
%            comparacion muestra que el modelo de Simulink es el mismo MIL.
%
% Requisitos: correr antes D3_build_MIL_BoP.
% Uso: en MATLAB, con etapaD como carpeta actual:  >> D4_validar_MIL_BoP
% Salidas (resultados/): D4_consola.txt, D4_metricas.csv, D4_resultados.mat,
%   D4_<modelo>_<ensayo>_<rama>.csv (series por cuadro). Columnas en orden_csv.md.

clearvars; close all; clc;

carpeta = fileparts(mfilename('fullpath'));
raiz = fileparts(carpeta);
addpath(carpeta, fullfile(carpeta,'funciones'), fullfile(carpeta,'funciones_simulink'), ...
        fullfile(raiz,'etapaA'), fullfile(raiz,'etapaA','funciones'), fullfile(raiz,'etapaC','funciones'));
dirRes = fullfile(carpeta,'resultados');
if ~isfolder(dirRes), mkdir(dirRes); end
archivoConsola = fullfile(dirRes,'D4_consola.txt');
if isfile(archivoConsola), delete(archivoConsola); end
diary(archivoConsola);
limpiezaDiary = onCleanup(@() diary('off'));

fprintf('ETAPA D - D4_validar_MIL_BoP   (%s)\n', datestr(now,'yyyy-mm-dd HH:MM:SS'));
fprintf('MATLAB %s\n', version);

S1 = load(fullfile(raiz,'etapaC','resultados','C1_controlador.mat'));  Cpid = S1.Ctrl;  Rq = S1.Rq;
S2 = load(fullfile(raiz,'etapaC','resultados','C2_controlador_LQR.mat'));  Clqr = S2.Ctrl;
P = A0_parametros_BoP(false);
mp = mil_param_BoP();
fprintf('Requisitos: ts <= %.1f s, Mp <= %.0f %%, ess <= %.1f mm, |x| <= %.0f mm\n', ...
    Rq.ts_max_s, Rq.Mp_max_pct, Rq.ess_max_mm, Rq.x_lim_mm);
fprintf('Metricas sobre x_hat en los instantes de captura (definiciones de C0, igual que D1 y D2).\n');

for m = {'BoP_MIL_PID','BoP_MIL_LQR','BoP_MIL_PID_LQR'}
    if ~isfile(fullfile(carpeta, [m{1} '.slx']))
        error('D4:SinModelo', 'Falta %s.slx. Corra primero D3_build_MIL_BoP.', m{1});
    end
end

% Casos: modelo, ensayo, ramas {suf, controlador, ideal, usar_aw, etiqueta}
ramas3 = @(c) {[c '_ideal'], c, true,  true,  'sin saturacion'; ...
               [c '_sinAW'], c, false, false, 'saturado, sin AW'; ...
               [c '_conAW'], c, false, true,  'saturado, con AW'};
ramasC = {'PID', 'PID', false, true, 'PID con AW'; 'LQR', 'LQR', false, true, 'LQR con AW'};
casos = { ...
    'Parte 1', 'BoP_MIL_PID',     'requisitos', ramas3('PID');
    'Parte 1', 'BoP_MIL_PID',     'empujon',    ramas3('PID');
    'Parte 2', 'BoP_MIL_LQR',     'requisitos', ramas3('LQR');
    'Parte 2', 'BoP_MIL_LQR',     'empujon',    ramas3('LQR');
    'Parte 3', 'BoP_MIL_PID_LQR', 'requisitos', ramasC;
    'Parte 3', 'BoP_MIL_PID_LQR', 'desnivel',   ramasC };

filas = {};
resultados = struct();
for i = 1:size(casos,1)
    mdl = casos{i,2};  ensayo = casos{i,3};  ramas = casos{i,4};
    mil = mil_ensayo_BoP(ensayo, mp, Rq);
    fprintf('\n=== %s. %s, ensayo "%s" (x0 = %g mm, v0 = %g mm/s, desnivel %.1f deg, %g s) ===\n', ...
        casos{i,1}, mdl, ensayo, mil.x0, mil.v0, rad2deg(mil.th_dist), mil.T_fin);
    load_system(fullfile(carpeta, [mdl '.slx']));
    in = Simulink.SimulationInput(mdl);
    in = in.setVariable('mil', mil);
    in = in.setModelParameter('StopTime', num2str(mil.T_fin, 17));
    tic;
    out = sim(in);
    fprintf('  simulacion de Simulink: %.1f s de computo\n', toc);
    if ~isempty(out.ErrorMessage)
        error('D4:Sim', '%s', out.ErrorMessage);
    end

    fprintf('  %-18s %6s %6s %6s %8s %9s %10s %16s %8s\n', 'Rama', 'tr[s]', 'ts[s]', 'Mp[%]', 'ess[mm]', ...
        'max|xh|', 'max|x|pl.', 'th_cmd [deg]', 'tsat[s]');
    for j = 1:size(ramas,1)
        suf = ramas{j,1};
        R = mil_extraer_R(out, suf, mil, mp.Ts);
        M = bop_metricas_respuesta(R, 1, Rq);
        fprintf('  %-18s %6.2f %6.2f %6.1f %8.2f %9.1f %10.1f   [%6.2f, %6.2f] %8.2f\n', ramas{j,5}, ...
            M.tr, M.ts, M.Mp, M.ess, M.max_abs_xhat, M.max_abs_x_plato, M.th_min_deg, M.th_max_deg, M.t_saturado);

        % MIL por script en las mismas condiciones
        if strcmp(ramas{j,2}, 'PID'), C = Cpid; else, C = Clqr; end
        cfg = cfg_desde_mil(P, C, mil, ramas{j,3}, ramas{j,4});
        Rs = bop_mil_simular(cfg);
        Ms = bop_metricas_respuesta(Rs, 1, Rq);
        D = comparar_series(R, Rs, mp.Ts);

        if strcmp(ensayo, 'requisitos') && ~ramas{j,3} && ramas{j,4}
            fprintf('    Verificacion de requisitos (%s):\n', ramas{j,5});
            fprintf('      R1 ts  = %5.2f s   <= %.1f s   -> %s\n', M.ts, Rq.ts_max_s, cumple(M.cumple.ts));
            fprintf('      R2 Mp  = %5.1f %%   <= %.0f %%    -> %s\n', M.Mp, Rq.Mp_max_pct, cumple(M.cumple.Mp));
            fprintf('      R3 ess = %5.2f mm  <= %.1f mm  -> %s\n', M.ess, Rq.ess_max_mm, cumple(M.cumple.ess));
            fprintf('      R4 max|x| (plato) = %.1f mm <= %.0f mm -> %s\n', M.max_abs_x_plato, Rq.x_lim_mm, cumple(M.cumple.pared));
        end

        % Serie por cuadro
        xs = interp1(Rs.k_tcap, Rs.k_xh(:,1), R.k_tcap, 'linear', NaN);
        xpl = interp1(R.t, R.x, R.k_tcap, 'linear', NaN);
        T = [R.k_tcap, R.k_r, R.k_xh, R.k_vh, rad2deg(R.k_th), rad2deg(R.k_u), rad2deg(R.k_I), ...
             double(R.k_sat), xpl, xs];
        archivoCsv = fullfile(dirRes, sprintf('D4_%s_%s_%s.csv', mdl, ensayo, suf));
        escribir_csv(archivoCsv, {'t_cap_s','r_mm','xh_mm','vh_mm_s','thcmd_deg','u_deg','I_deg', ...
            'saturado','x_plato_mm','xh_script_mm'}, T);

        filas(end+1,:) = {mdl, ensayo, suf, M.tr, M.ts, M.Mp, M.ess, M.max_abs_xhat, M.max_abs_x_plato, ...
            M.th_min_deg, M.th_max_deg, M.t_saturado, Ms.tr, Ms.ts, Ms.Mp, Ms.ess, Ms.max_abs_x_plato, ...
            D.max_dxh, D.rmse_dxh, D.max_dth_deg, D.n}; %#ok<SAGROW>
        resultados.(sprintf('%s_%s_%s', mdl, ensayo, suf)) = struct('R', R, 'M', M, 'Ms', Ms, 'D', D);
    end
    close_system(mdl, 0);
end

%% Parte 4: Simulink contra el MIL por script
fprintf('\n=== Parte 4. Modelo de Simulink contra el MIL por script (bop_mil_simular), mismas condiciones ===\n');
fprintf('  %-16s %-10s %-10s %13s %13s %13s %13s %11s %11s %12s\n', 'Modelo', 'Ensayo', 'Rama', ...
    'ts slx/scr', 'Mp slx/scr', 'ess slx/scr', 'max|x| s/s', 'max|dxh|mm', 'RMSE dxh', 'max|dth|deg');
for i = 1:size(filas,1)
    f = filas(i,:);
    fprintf('  %-16s %-10s %-10s %6.2f/%-6.2f %6.1f/%-6.1f %6.2f/%-6.2f %6.1f/%-6.1f %11.3f %11.3f %12.4f\n', ...
        strrep(f{1},'BoP_MIL_',''), f{2}, f{3}, f{5}, f{14}, f{6}, f{15}, f{7}, f{16}, f{9}, f{17}, f{18}, f{19}, f{20});
end
fprintf(['  (slx = modelo de Simulink, scr = MIL por script; dxh y dth: diferencias cuadro a cuadro de x_hat y\n' ...
         '   th_cmd en los mismos instantes de captura)\n']);

cols = {'modelo','ensayo','rama','tr_s','ts_s','Mp_pct','ess_mm','max_abs_xhat_mm','max_abs_x_plato_mm', ...
        'thcmd_min_deg','thcmd_max_deg','t_saturado_s','script_tr_s','script_ts_s','script_Mp_pct', ...
        'script_ess_mm','script_max_abs_x_plato_mm','max_abs_dif_xhat_mm','rmse_dif_xhat_mm', ...
        'max_abs_dif_thcmd_deg','n_cuadros'};
Tm = cell2table(filas, 'VariableNames', cols);
writetable(Tm, fullfile(dirRes, 'D4_metricas.csv'));
save(fullfile(dirRes, 'D4_resultados.mat'), 'resultados', 'Tm', 'mp', '-v7');
fprintf('\nResultados en %s\nFIN D4\n', dirRes);

% ======================================================================
function cfg = cfg_desde_mil(P, C, mil, ideal, usar_aw)
cfg = bop_mil_config(P, C);
cfg.kalman_sigma_a = C.kalman_sigma_a;
cfg.kalman_sigma_m = C.kalman_sigma_m;
cfg.omega_n_servo  = C.omega_n_servo;
cfg.retardo = mil.retardo;
cfg.sigma_ruido = mil.sigma;
cfg.semilla = mil.semilla;
cfg.x0 = [mil.x0; 0];  cfg.v0 = [mil.v0; 0];
cfg.th_dist = [mil.th_dist; 0];
cfg.t_espera = mil.t_espera;
cfg.T_fin = mil.T_fin;
cfg.r = @(t) [mil.r; 0];
cfg.actuador_ideal = ideal;
cfg.usar_aw = usar_aw;
end

function D = comparar_series(R, Rs, Ts)
% Diferencias cuadro a cuadro en los mismos instantes de captura.
ka = round(R.k_tcap/Ts);  kb = round(Rs.k_tcap/Ts);
[~, ia, ib] = intersect(ka, kb);
dxh = R.k_xh(ia) - Rs.k_xh(ib,1);
dth = R.k_th(ia) - Rs.k_th(ib,1);
D.n = numel(ia);
D.max_dxh = max(abs(dxh));
D.rmse_dxh = sqrt(mean(dxh.^2));
D.max_dth_deg = rad2deg(max(abs(dth)));
end

function s = cumple(v)
if v, s = 'CUMPLE'; else, s = 'NO CUMPLE'; end
end
