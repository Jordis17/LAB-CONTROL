function mil_param_BoP_escribir(P, Cpid, Clqr, archivo)
%MIL_PARAM_BOP_ESCRIBIR Genera mil_param_BoP.m con todos los valores como literales.
%
%   mil_param_BoP_escribir(P, Cpid, Clqr, archivo)
%
% Los bloques MATLAB Function de los modelos MIL de Simulink leen sus
% parametros de mil_param_BoP() (mismo esquema que planta_bop_param del banco
% SIL). Este generador los toma de las fuentes del proyecto para que no haya
% numeros copiados a mano:
%   P     planta (etapaA/A0_parametros_BoP)
%   Cpid  PID (etapaC/resultados/C1_controlador.mat, Ctrl)
%   Clqr  LQR (etapaC/resultados/C2_controlador_LQR.mat, Ctrl)
%   tabla servo-plato medida (la misma que usa bop_actuador 'medido', eje X)
% Lo llama D3_build_MIL_BoP.

A = bop_actuador(P, 'medido');
c  = A.c_tab;  th = A.th_tab(:,1);              % eje X
[bf, cf] = unmkpp(pchip(c, th));                 % comando -> plato
[ths, i] = sort(th);
[bi, ci] = unmkpp(pchip(ths, c(i)));             % plato -> comando (firmware)

if abs(Cpid.kalman_sigma_a - Clqr.kalman_sigma_a) > 0 || abs(Cpid.kalman_sigma_m - Clqr.kalman_sigma_m) > 0 ...
        || abs(Cpid.omega_n_servo - Clqr.omega_n_servo) > 0 || abs(Cpid.Ts - Clqr.Ts) > 0
    error('mil_param_BoP_escribir:Distintos', 'C1 y C2 no comparten Ts, Kalman o servo.');
end

fid = fopen(archivo, 'w');
if fid < 0, error('No se pudo escribir %s', archivo); end
cl = onCleanup(@() fclose(fid));
w = @(varargin) fprintf(fid, varargin{:});
w('function mp = mil_param_BoP()\n');
w('%%MIL_PARAM_BOP Parametros de los modelos MIL de Simulink (etapaD, BoP_MIL_*.slx).\n');
w('%% ARCHIVO GENERADO por mil_param_BoP_escribir (%s). No editar a mano.\n', datestr(now,'yyyy-mm-dd HH:MM'));
w('%%#codegen\n');
campos = {'g','c_rod','k_inercia','r_bola','h','h_sup','H_cam'};
for k = 1:numel(campos)
    w('P.%s = %.17g;\n', campos{k}, P.(campos{k}));
end
w('mp.P = P;\n');
w('mp.Ts = %.17g;            %% periodo de la camara y del controlador [s]\n', Cpid.Ts);
w('mp.T_pwm = %.17g;         %% periodo del PWM del servo [s]\n', P.T_pwm);
w('mp.retardo = %.17g;       %% retardo total nominal del lazo [s] (P.retardo)\n', P.retardo);
w('mp.wn = %.17g;            %% servo, 2o orden critico [rad/s] (supuesto, igual que el MIL)\n', Cpid.omega_n_servo);
w('mp.kal_sa = %.17g;        %% Kalman sigma_a [mm/s^2]\n', Cpid.kalman_sigma_a);
w('mp.kal_sm = %.17g;        %% Kalman sigma_m [mm]\n', Cpid.kalman_sigma_m);
w('%% PID (C1) [rad, mm, s]\n');
w('mp.Kp = %.17g;  mp.Ki = %.17g;  mp.Kd = %.17g;\n', Cpid.Kp, Cpid.Ki, Cpid.Kd);
w('mp.pid_th_lim = %.17g;  mp.pid_e_clip = %.17g;  mp.v_int = %.17g;  mp.Nq = %.17g;\n', ...
    Cpid.th_lim, Cpid.e_clip, Cpid.v_int, Cpid.Nq);
w('%% LQR (C2): K = [Ke Kv Ku(1..d) Kz], d entradas pasadas\n');
w('mp.K = %s;\n', mat2str(Clqr.K(:).', 17));
w('mp.d = %d;\n', Clqr.d);
w('mp.lqr_th_lim = %.17g;  mp.lqr_e_clip = %.17g;\n', Clqr.th_lim, Clqr.e_clip);
w('%% Actuador medido, eje X (bop_actuador ''medido''): pchip comando -> plato y su inversa\n');
w('mp.fk_breaks = %s;\n', mat2str(bf(:).', 17));
w('mp.fk_coefs = %s;\n', mat2str(cf, 17));
w('mp.ik_breaks = %s;\n', mat2str(bi(:).', 17));
w('mp.ik_coefs = %s;\n', mat2str(ci, 17));
w('mp.ik_rango = [%.17g %.17g];  %% inclinacion pedible [rad]\n', A.th_rango(1,1), A.th_rango(1,2));
w('mp.amin = %.17g;  mp.amax = %.17g;  %% carrera del comando [rad]\n', A.amin(1), A.amax(1));
w('mp.wmax = %.17g;  %% velocidad maxima del comando [rad/s]\n', A.wmax(1));
w('mp.a0 = %.17g;    %% comando para th = 0\n', A.a0(1));
w('end\n');
end
