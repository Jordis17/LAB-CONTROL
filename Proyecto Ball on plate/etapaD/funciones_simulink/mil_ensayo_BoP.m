function mil = mil_ensayo_BoP(nombre, mp, Rq)
%MIL_ENSAYO_BOP Variables del ensayo para los modelos MIL de Simulink (struct "mil").
%
%   mil = mil_ensayo_BoP(nombre, mp, Rq)
%
%   nombre  'requisitos'  bola quieta en x0 = Rq.x0_mm, r = 0, controlador desde 0,5 s (D1, L1)
%           'empujon'     420 mm/s desde el centro con desnivel de 1 deg (D2, L2)
%           'desnivel'    desnivel de 1 deg con la bola en el centro (D3, L3)
%   mp      mil_param_BoP()
%   Rq      requisitos (C1_controlador.mat)
%
% Mismas condiciones que bop_mil_config + los casos de D1/D2 (etapaD), para
% poder comparar el modelo de Simulink con el MIL por script.
%
% Tiempo: el controlador del modelo corre en k*Ts y el Transport Delay le
% entrega la imagen tomada en k*Ts - tau_m (en el script la imagen se toma en
% k*Ts y llega en k*Ts + tau_m). Los flancos del PWM se corren lo mismo
% (off_pwm), asi que la secuencia captura -> calculo -> flanco del PWM es la
% del script; solo cambia el origen de la rejilla (c_t, menos de un cuadro).
% Las metricas usan el reloj del script: t_cap = t - k0*Ts (ver mil_extraer_R).
%
% Ruido: la misma secuencia que bop_mil_simular (rng(semilla,'twister') y un
% randn(2,1) por captura, eje X = primera fila), entregada por un From
% Workspace a todas las ramas.

mil.nombre = nombre;
mil.Ts = mp.Ts;
mil.T_pwm = mp.T_pwm;
mil.dt = 1/3000;                       % paso fijo del modelo (ode4): Ts/100, T_pwm/60
mil.retardo = mp.retardo;              % retardo total [s]
mil.tau_m = mil.retardo - mil.T_pwm/2; % parte de medicion (como bop_mil_simular)
mil.sigma = 1.0;                       % ruido de la camara [mm] (bop_mil_config)
mil.semilla = 1;
mil.r = 0;
switch nombre
    case 'requisitos'
        mil.x0 = Rq.x0_mm;  mil.v0 = 0;    mil.th_dist = 0;          mil.t_espera = 0.5;  mil.T_fin = 6.5;
    case 'empujon'
        mil.x0 = 0;         mil.v0 = 420;  mil.th_dist = deg2rad(1); mil.t_espera = 0;    mil.T_fin = 6;
    case 'desnivel'
        mil.x0 = 0;         mil.v0 = 0;    mil.th_dist = deg2rad(1); mil.t_espera = 0;    mil.T_fin = 10;
    otherwise
        error('mil_ensayo_BoP:Nombre', 'Ensayo desconocido: %s', nombre);
end
mil.t_hab = mil.t_espera + mil.tau_m;
% Primer cuadro del controlador con imagen (la de t_cap = k0*Ts - tau_m >= 0).
% El cuadro k del modelo equivale al instante k*Ts + c del script, con
% c = tau_m - k0*Ts; los flancos del PWM del script (m*T_pwm) caen entonces en
% m*T_pwm - c del modelo.
k0 = ceil(mil.tau_m/mil.Ts - 1e-9);
mil.off_pwm = mod(k0*mil.Ts - mil.tau_m, mil.T_pwm);   % fase de los flancos del PWM [s]
mil.k0 = k0;
mil.c_t = mil.tau_m - k0*mil.Ts;              % reloj del script = reloj del modelo + c_t
% Ruido de la camara: un valor por captura, desde el cuadro k0
n_cap = floor(mil.T_fin/mil.Ts) + 2;
if exist('OCTAVE_VERSION', 'builtin')
    randn('state', mil.semilla);
else
    rng(mil.semilla, 'twister');
end
n = randn(2, n_cap);
t_r = ((k0:k0+n_cap-1)*mil.Ts - 1e-6)';
mil.ruido = [t_r, mil.sigma*n(1,:)'];
% Actuador medido (limites de los integradores del servo)
mil.amin = mp.amin;  mil.amax = mp.amax;  mil.wmax = mp.wmax;  mil.a0 = mp.a0;
% Primera medicion (salida del Transport Delay antes de tau_m)
th0 = mil_pp_eval(mp.fk_breaks, mp.fk_coefs, mp.a0) + mil.th_dist;
Xm = bop_medicion([mil.x0; 0], [th0; 0], mp.P);
mil.xm0 = Xm(1);
end
