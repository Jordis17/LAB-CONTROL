%% ETAPA D - SCRIPT 3: CONSTRUCCION DE LOS MODELOS MIL DE SIMULINK
% Arma por script los modelos MIL de Simulink de las dos estrategias, con la
% misma organizacion del Proyecto 1:
%
%   BoP_MIL_PID.slx      (como A8_TCLab_MIL_SIMC.slx) PID con integracion
%                        condicional, tres ramas en paralelo bajo la misma
%                        referencia, planta, ruido, Ts y tiempo de simulacion:
%                          Lazo_PID_ideal  sin saturacion, actuador ideal
%                          Lazo_PID_sinAW  saturado (th_lim, actuador medido), sin anti-windup
%                          Lazo_PID_conAW  saturado, con anti-windup (clamping)
%   BoP_MIL_LQR.slx      lo mismo con el LQR con accion integral
%   BoP_MIL_PID_LQR.slx  (como A9_TCLab_MIL_CSD.slx) comparacion de las dos
%                        estrategias con anti-windup sobre la misma planta
%
% Cada rama tiene su propia copia de la planta, porque las acciones de control
% se calculan por separado. La planta es la misma cadena del MIL por script
% (bop_mil_simular): bola no lineal de la Etapa A (eje X), servo de 2o orden
% con limites, tabla servo-plato medida, desnivel, camara con paralaje,
% retardo de medicion, ruido, Kalman y PWM de 50 Hz. Ver
% funciones_simulink/mil_construir_modelo.m.
%
% El algoritmo de los controladores NO se copia: los bloques llaman a
% etapaC/funciones/bop_ley_control.m y bop_ley_lqr.m, las mismas funciones del
% MIL por script y (la del PID) del Controller_BoP.slx.
%
% Requisitos: etapaC/resultados/C1_controlador.mat y C2_controlador_LQR.mat.
% No sobrescribe un modelo existente salvo forzar = true.
% Uso: en MATLAB, con etapaD como carpeta actual:
%   >> D3_build_MIL_BoP
% Despues: D4_validar_MIL_BoP (simula y calcula las metricas).
% Salidas: BoP_MIL_PID.slx, BoP_MIL_LQR.slx, BoP_MIL_PID_LQR.slx,
%          funciones_simulink/mil_param_BoP.m (generado), resultados/D3_consola.txt

clearvars; close all; clc;
forzar = false;

carpeta = fileparts(mfilename('fullpath'));
raiz = fileparts(carpeta);
addpath(carpeta, fullfile(carpeta,'funciones'), fullfile(carpeta,'funciones_simulink'), ...
        fullfile(raiz,'etapaA'), fullfile(raiz,'etapaA','funciones'), fullfile(raiz,'etapaC','funciones'));
dirRes = fullfile(carpeta,'resultados');
if ~isfolder(dirRes), mkdir(dirRes); end
archivoConsola = fullfile(dirRes,'D3_consola.txt');
if isfile(archivoConsola), delete(archivoConsola); end
diary(archivoConsola);
limpiezaDiary = onCleanup(@() diary('off'));

fprintf('ETAPA D - D3_build_MIL_BoP   (%s)\n', datestr(now,'yyyy-mm-dd HH:MM:SS'));
fprintf('MATLAB %s\n', version);

%% Parametros (generados desde las fuentes, sin copiar numeros a mano)
S1 = load(fullfile(raiz,'etapaC','resultados','C1_controlador.mat'));
S2 = load(fullfile(raiz,'etapaC','resultados','C2_controlador_LQR.mat'));
P = A0_parametros_BoP(false);
archivoParam = fullfile(carpeta,'funciones_simulink','mil_param_BoP.m');
mil_param_BoP_escribir(P, S1.Ctrl, S2.Ctrl, archivoParam);
rehash;
mp = mil_param_BoP();
fprintf('Generado funciones_simulink/mil_param_BoP.m\n');
fprintf('  PID: Kp = %.5f deg/mm, Ki = %.5f deg/(mm s), Kd = %.5f deg/(mm/s), th_lim = %.1f deg\n', ...
    rad2deg(mp.Kp), rad2deg(mp.Ki), rad2deg(mp.Kd), rad2deg(mp.pid_th_lim));
fprintf('  LQR: K = [%s] (rad, mm, s), d = %d, th_lim = %.1f deg\n', ...
    strjoin(arrayfun(@(v) sprintf('%.5g', v), mp.K, 'UniformOutput', false), ' '), mp.d, rad2deg(mp.lqr_th_lim));
fprintf('  Ts = %.6f s, PWM %.3f s, retardo %.3f s, servo wn = %g rad/s, Kalman sigma_a = %g, sigma_m = %g\n', ...
    mp.Ts, mp.T_pwm, mp.retardo, mp.wn, mp.kal_sa, mp.kal_sm);
fprintf('  Actuador medido (eje X): carrera [%.3f, %.3f] rad de comando, %.2f rad/s, a0 = %.4f rad\n\n', ...
    mp.amin, mp.amax, mp.wmax, mp.a0);

% Ensayo por defecto en el workspace (para abrir y correr los modelos a mano)
mil = mil_ensayo_BoP('requisitos', mp, S1.Rq);
assignin('base', 'mil', mil);

%% Modelos
r = @(sub, suf, tipo, ideal, aw) struct('sub', sub, 'suf', suf, 'tipo', tipo, 'ideal', ideal, 'usar_aw', aw);
modelos = { ...
  'BoP_MIL_PID', [r('Lazo_PID_ideal','PID_ideal','PID',true,true), ...
                  r('Lazo_PID_sinAW','PID_sinAW','PID',false,false), ...
                  r('Lazo_PID_conAW','PID_conAW','PID',false,true)], ...
  ['MIL del PID con integracion condicional (Etapa C, C1): 1 sin saturacion, ' ...
   '2 saturado sin anti-windup, 3 saturado con anti-windup. Ensayo en la variable mil (mil_ensayo_BoP).'];
  'BoP_MIL_LQR', [r('Lazo_LQR_ideal','LQR_ideal','LQR',true,true), ...
                  r('Lazo_LQR_sinAW','LQR_sinAW','LQR',false,false), ...
                  r('Lazo_LQR_conAW','LQR_conAW','LQR',false,true)], ...
  ['MIL del LQR con accion integral (Etapa C, C2): 1 sin saturacion, ' ...
   '2 saturado sin anti-windup, 3 saturado con anti-windup. Ensayo en la variable mil (mil_ensayo_BoP).'];
  'BoP_MIL_PID_LQR', [r('Lazo_PID','PID','PID',false,true), r('Lazo_LQR','LQR','LQR',false,true)], ...
  ['MIL comparativo de las dos estrategias con saturacion y anti-windup, misma planta, ' ...
   'referencia, ruido y Ts. Ensayo en la variable mil (mil_ensayo_BoP).'] };

for i = 1:size(modelos,1)
    mdl = modelos{i,1};
    archivo = fullfile(carpeta, [mdl '.slx']);
    fprintf('%s\n', mdl);
    if isfile(archivo) && ~forzar
        fprintf('  ya existe; no se reconstruye (forzar = false)\n\n');
        continue
    end
    mil_construir_modelo(mdl, archivo, modelos{i,2}, modelos{i,3});
    fprintf('\n');
end

fprintf('Configuracion: ode4, paso fijo 1/3000 s (Ts/100, T_pwm/60), un solo task.\n');
fprintf('Siguiente: D4_validar_MIL_BoP\nFIN D3\n');
