function mil_construir_modelo(mdl, archivo, ramas, descripcion)
%MIL_CONSTRUIR_MODELO Arma por script un modelo MIL de Simulink con varias ramas en paralelo.
%
%   mil_construir_modelo(mdl, archivo, ramas, descripcion)
%
%   ramas: struct array con campos
%     sub      nombre del subsistema de la rama (p. ej. 'Lazo_PID_conAW')
%     suf      sufijo de las variables To Workspace (p. ej. 'PID_conAW')
%     tipo     'PID' (bop_ley_control), 'LQR' (bop_ley_lqr) o
%              'REF' (bloque Model que referencia etapaE/Controller_BoP.slx)
%     ideal    true: sin saturacion y actuador ideal (como cfg.actuador_ideal)
%     usar_aw  proteccion del integrador (clamping)
%
% Todas las ramas comparten la referencia, la habilitacion, el aviso de dato
% valido y la secuencia de ruido de la camara (bloques del nivel superior), y
% cada una tiene su propia copia de la planta, como el A8_TCLab_MIL_SIMC.slx
% del Proyecto 1. Dentro de cada rama:
%
%   Controlador -> Firmware_ik -> PWM_50Hz -> Servo (2o orden, limites) ->
%   Mecanismo (tabla servo-plato medida) + Desnivel -> Bola (no lineal, Etapa A) ->
%   Camara (bop_medicion) -> Retardo_medicion -> Llegada_ESP32 (Ts) + ruido ->
%   Kalman -> Controlador
%
% Es la misma cadena de bop_mil_simular (etapaD/funciones); ver mil_ensayo_BoP
% para la unica diferencia de tiempo (el origen de la rejilla de cuadros).
% Los parametros salen de mil_param_BoP() (generado) y del struct "mil" del
% workspace (ensayo).

if bdIsLoaded(mdl), close_system(mdl, 0); end
if isfile(archivo), delete(archivo); end
new_system(mdl);
mp = mil_param_BoP();

%% Fuentes compartidas
add_block('simulink/Sources/Constant', [mdl '/Referencia'], 'Value', 'mil.r', 'SampleTime', 'mil.Ts', ...
    'Position', [40 40 100 70]);
add_block('simulink/Sources/Step', [mdl '/Habilitacion'], 'Time', 'mil.t_hab', 'Before', '0', ...
    'After', '1', 'SampleTime', 'mil.Ts', 'Position', [40 110 100 140]);
add_block('simulink/Signal Attributes/Data Type Conversion', [mdl '/hab_bool'], ...
    'OutDataTypeStr', 'boolean', 'Position', [130 110 180 140]);
add_block('simulink/Sources/Step', [mdl '/Dato_valido'], 'Time', 'mil.tau_m', 'Before', '0', ...
    'After', '1', 'SampleTime', 'mil.Ts', 'Position', [40 180 100 210]);
add_block('simulink/Signal Attributes/Data Type Conversion', [mdl '/valido_bool'], ...
    'OutDataTypeStr', 'boolean', 'Position', [130 180 180 210]);
add_block('simulink/Sources/From Workspace', [mdl '/Ruido_camara'], 'VariableName', 'mil.ruido', ...
    'SampleTime', 'mil.Ts', 'Interpolate', 'off', 'OutputAfterFinalValue', 'Holding final value', ...
    'Position', [40 250 140 280]);
add_line(mdl, 'Habilitacion/1', 'hab_bool/1');
add_line(mdl, 'Dato_valido/1', 'valido_bool/1');

for b = 1:numel(ramas)
    sub = [mdl '/' ramas(b).sub];
    y0 = 40 + (b-1)*140;
    add_block('simulink/Ports & Subsystems/Subsystem', sub, 'Position', [320 y0 500 y0+100]);
    Simulink.SubSystem.deleteContents(sub);
    construir_lazo(mdl, sub, ramas(b), mp);
    add_line(mdl, 'Referencia/1',   [ramas(b).sub '/1'], 'autorouting', 'on');
    add_line(mdl, 'hab_bool/1',     [ramas(b).sub '/2'], 'autorouting', 'on');
    add_line(mdl, 'valido_bool/1',  [ramas(b).sub '/3'], 'autorouting', 'on');
    add_line(mdl, 'Ruido_camara/1', [ramas(b).sub '/4'], 'autorouting', 'on');
    fprintf('  rama %-16s tipo %s, %s, %s\n', ramas(b).sub, ramas(b).tipo, ...
        txt(ramas(b).ideal, 'sin saturacion (actuador ideal)', 'saturado (actuador medido)'), ...
        txt(ramas(b).usar_aw, 'con AW', 'sin AW'));
end

%% Configuracion
set_param(mdl, 'Description', descripcion);
set_param(mdl, 'SolverType', 'Fixed-step', 'Solver', 'ode4', 'FixedStep', '1/3000', ...
    'StopTime', 'mil.T_fin', 'EnableMultiTasking', 'off', 'ReturnWorkspaceOutputs', 'on');
if any(strcmp({ramas.tipo}, 'REF'))
    set_param(mdl, 'InitFcn', 'mil_InitFcn_BoP; init_Controller_BoP');
else
    set_param(mdl, 'InitFcn', 'mil_InitFcn_BoP');
end
try
    Simulink.BlockDiagram.arrangeSystem(mdl);
catch
end
save_system(mdl, archivo);
fprintf('  guardado: %s\n', archivo);
end

% ----------------------------------------------------------------------
function construir_lazo(mdl, sub, rama, mp)
p = @(n) [sub '/' n];
L = @(a, b) add_line(sub, a, b, 'autorouting', 'on');

% Entradas del subsistema
ent = {'r', 'hab', 'valido', 'ruido'};
for i = 1:numel(ent)
    add_block('simulink/Sources/In1', p(ent{i}), 'Port', num2str(i), ...
        'Position', [20 40+(i-1)*60 50 54+(i-1)*60]);
end

% Controlador
if strcmp(rama.tipo, 'REF')
    add_block('simulink/Ports & Subsystems/Model', p('Controlador'), 'Position', [200 40 340 200]);
    set_param(p('Controlador'), 'ModelName', 'Controller_BoP', 'SimulationMode', 'Normal');
else
    agregar_mf(mdl, p('Controlador'), codigo_controlador(rama, mp), [200 40 340 200]);
end
agregar_mf(mdl, p('Firmware_ik'), codigo_ik(rama.ideal), [380 40 480 80]);
add_block('simulink/Discrete/Zero-Order Hold', p('PWM_50Hz'), ...
    'SampleTime', '[mil.T_pwm, mil.off_pwm]', 'Position', [510 45 550 75]);
agregar_mf(mdl, p('Servo'), codigo_servo(rama.ideal), [590 40 690 110]);
add_block('simulink/Continuous/Integrator', p('Int_vel_servo'), 'InitialCondition', '0', ...
    'Position', [720 60 750 90]);
add_block('simulink/Continuous/Integrator', p('Int_pos_servo'), 'Position', [790 60 820 90]);
if rama.ideal
    set_param(p('Int_pos_servo'), 'InitialCondition', '0');
else
    set_param(p('Int_vel_servo'), 'LimitOutput', 'on', 'UpperSaturationLimit', 'mil.wmax', ...
        'LowerSaturationLimit', '-mil.wmax');
    set_param(p('Int_pos_servo'), 'InitialCondition', 'mil.a0', 'LimitOutput', 'on', ...
        'UpperSaturationLimit', 'mil.amax', 'LowerSaturationLimit', 'mil.amin');
end
agregar_mf(mdl, p('Mecanismo'), codigo_mecanismo(rama.ideal), [860 40 960 130]);
add_block('simulink/Sources/Constant', p('Desnivel'), 'Value', 'mil.th_dist', 'Position', [860 160 920 190]);
add_block('simulink/Math Operations/Sum', p('Suma_desnivel'), 'Inputs', '++', 'Position', [990 50 1010 70]);
agregar_mf(mdl, p('Bola'), codigo_bola(), [1040 40 1140 160]);
add_block('simulink/Continuous/Integrator', p('Int_vel_bola'), 'InitialCondition', 'mil.v0', ...
    'Position', [1170 60 1200 90]);
add_block('simulink/Continuous/Integrator', p('Int_pos_bola'), 'InitialCondition', 'mil.x0', ...
    'Position', [1230 60 1260 90]);
agregar_mf(mdl, p('Camara'), codigo_camara(), [1040 240 1140 300]);
add_block('simulink/Continuous/Transport Delay', p('Retardo_medicion'), 'DelayTime', 'mil.tau_m', ...
    'InitialOutput', 'mil.xm0', 'BufferSize', '4096', 'Position', [900 250 950 290]);
add_block('simulink/Discrete/Zero-Order Hold', p('Llegada_ESP32'), 'SampleTime', 'mil.Ts', ...
    'Position', [820 255 860 285]);
add_block('simulink/Math Operations/Sum', p('Suma_ruido'), 'Inputs', '++', 'Position', [760 260 780 280]);
agregar_mf(mdl, p('Kalman'), codigo_kalman(), [600 240 700 300]);

% Conexiones del lazo
L('r/1', 'Controlador/1');
L('Kalman/1', 'Controlador/2');
L('Kalman/2', 'Controlador/3');
L('hab/1', 'Controlador/4');
L('Controlador/1', 'Firmware_ik/1');
L('Firmware_ik/1', 'PWM_50Hz/1');
L('PWM_50Hz/1', 'Servo/1');
L('Int_pos_servo/1', 'Servo/2');
L('Int_vel_servo/1', 'Servo/3');
L('Servo/1', 'Int_vel_servo/1');
L('Int_vel_servo/1', 'Int_pos_servo/1');
L('Int_pos_servo/1', 'Mecanismo/1');
L('Int_vel_servo/1', 'Mecanismo/2');
L('Servo/1', 'Mecanismo/3');
L('Mecanismo/1', 'Suma_desnivel/1');
L('Desnivel/1', 'Suma_desnivel/2');
L('Int_pos_bola/1', 'Bola/1');
L('Int_vel_bola/1', 'Bola/2');
L('Suma_desnivel/1', 'Bola/3');
L('Mecanismo/2', 'Bola/4');
L('Mecanismo/3', 'Bola/5');
L('Bola/1', 'Int_vel_bola/1');
L('Int_vel_bola/1', 'Int_pos_bola/1');
L('Int_pos_bola/1', 'Camara/1');
L('Suma_desnivel/1', 'Camara/2');
L('Camara/1', 'Retardo_medicion/1');
L('Retardo_medicion/1', 'Llegada_ESP32/1');
L('Llegada_ESP32/1', 'Suma_ruido/1');
L('ruido/1', 'Suma_ruido/2');
L('Suma_ruido/1', 'Kalman/1');
L('valido/1', 'Kalman/2');

% Registro (To Workspace, timeseries)
reg = {'Kalman/1', 'xh', '1';  'Kalman/2', 'vh', '1';
       'Controlador/1', 'thcmd', '1';  'Controlador/2', 'I', '1';  'Controlador/3', 'sat', '1';
       'Int_pos_bola/1', 'x', '3';  'Suma_desnivel/1', 'th', '3'};
if ~strcmp(rama.tipo, 'REF')
    reg(end+1,:) = {'Controlador/4', 'u', '1'};
end
for k = 1:size(reg,1)
    nombre = [reg{k,2} '_' rama.suf];
    add_block('simulink/Sinks/To Workspace', p(['tw_' reg{k,2}]), 'VariableName', nombre, ...
        'SaveFormat', 'Timeseries', 'SampleTime', '-1', 'Decimation', reg{k,3}, ...
        'Position', [1320 20+k*45 1410 40+k*45]);
    L(reg{k,1}, ['tw_' reg{k,2} '/1']);
end
try
    Simulink.BlockDiagram.arrangeSystem(sub);
catch
end
end

% ----------------------------------------------------------------------
function agregar_mf(mdl, ruta, codigo, pos)
add_block('simulink/User-Defined Functions/MATLAB Function', ruta, 'Position', pos);
rt = sfroot;
m = rt.find('-isa', 'Simulink.BlockDiagram', 'Name', mdl);
ch = m.find('-isa', 'Stateflow.EMChart', 'Path', ruta);
if isempty(ch)
    error('mil_construir_modelo:SinChart', 'No se encontro el chart de %s.', ruta);
end
ch.Script = codigo;
end

function c = unir(lineas)
c = strjoin(lineas, newline);
end

function s = lg(v)
if v, s = 'true'; else, s = 'false'; end
end

function s = txt(v, a, b)
if v, s = a; else, s = b; end
end

function c = codigo_controlador(rama, mp)
saturar = lg(~rama.ideal);
usar_aw = lg(rama.usar_aw);
switch rama.tipo
    case 'PID'
        c = unir({ ...
            'function [th_cmd, I_est, sat, u] = Controlador(r, x_hat, v_hat, hab)'
            '%#codegen'
            '% Estrategia 1: PID con integracion condicional (etapaC/funciones/bop_ley_control.m).'
            sprintf('%% Rama: saturar = %s, usar_aw = %s. Unidades: mm, mm/s, rad.', saturar, usar_aw)
            'persistent I nq'
            'if isempty(I)'
            '    I = 0;'
            '    nq = 0;'
            'end'
            'mp = mil_param_BoP();'
            'if hab'
            '    [th_cmd, I, nq, u, sat, ~] = bop_ley_control(x_hat, v_hat, r, I, nq, ...'
            '        mp.Kp, mp.Ki, mp.Kd, mp.Ts, mp.pid_th_lim, mp.pid_e_clip, mp.v_int, mp.Nq, ...'
            sprintf('        %s, %s);', usar_aw, saturar)
            'else'
            '    th_cmd = 0;  u = 0;  sat = false;  I = 0;  nq = 0;'
            'end'
            'I_est = I;'
            'end'});
    case 'LQR'
        c = unir({ ...
            'function [th_cmd, I_est, sat, u] = Controlador(r, x_hat, v_hat, hab)'
            '%#codegen'
            '% Estrategia 2: LQR con accion integral (etapaC/funciones/bop_ley_lqr.m).'
            sprintf('%% Rama: saturar = %s, usar_aw = %s. Unidades: mm, mm/s, rad.', saturar, usar_aw)
            '% ub: inclinaciones ya mandadas u[k-d] ... u[k-1]; z: integral del error [mm s].'
            'persistent ub z'
            'if isempty(ub)'
            sprintf('    ub = zeros(%d, 1);', mp.d)
            '    z = 0;'
            'end'
            'mp = mil_param_BoP();'
            'if hab'
            '    [th_cmd, ub, z, u, sat, ~] = bop_ley_lqr(x_hat, v_hat, r, ub, z, ...'
            '        mp.K, mp.Ts, mp.lqr_th_lim, mp.lqr_e_clip, ...'
            sprintf('        %s, %s);', usar_aw, saturar)
            'else'
            sprintf('    th_cmd = 0;  u = 0;  sat = false;  ub = zeros(%d, 1);  z = 0;', mp.d)
            'end'
            'I_est = -mp.K(end)*z;     % aporte del integrador [rad]'
            'end'});
    otherwise
        error('mil_construir_modelo:Tipo', 'Tipo de controlador desconocido: %s', rama.tipo);
end
end

function c = codigo_ik(ideal)
if ideal
    c = unir({ ...
        'function a_obj = Firmware_ik(th_cmd)'
        '%#codegen'
        '% Actuador ideal: el objetivo del "servo" es directamente la inclinacion del plato.'
        'a_obj = th_cmd;'
        'end'});
else
    c = unir({ ...
        'function a_obj = Firmware_ik(th_cmd)'
        '%#codegen'
        '% Lo que hace el firmware: convierte la inclinacion pedida [rad] en el comando'
        '% del servo [rad] con la tabla servo-plato medida (inversa, pchip), y lo limita'
        '% a la carrera del servo (bop_actuador, tipo ''medido'', eje X).'
        'mp = mil_param_BoP();'
        't = min(max(th_cmd, mp.ik_rango(1)), mp.ik_rango(2));'
        'a_obj = mil_pp_eval(mp.ik_breaks, mp.ik_coefs, t);'
        'a_obj = min(max(a_obj, mp.amin), mp.amax);'
        'end'});
end
end

function c = codigo_servo(ideal)
base = { ...
    'function add = Servo(obj, a, ad)'
    '%#codegen'
    '% Servo de 2o orden critico: a'''' = wn^2 (obj - a) - 2 wn a''.'
    'mp = mil_param_BoP();'
    'add = mp.wn^2*(obj - a) - 2*mp.wn*ad;'};
if ideal
    c = unir([base; {'end'}]);
else
    c = unir([base; { ...
        '% Limites de velocidad y de carrera: no acelera hacia afuera (igual que bop_mil_simular).'
        'if (abs(ad) >= mp.wmax && sign(add) == sign(ad)) || (a >= mp.amax && add > 0) || ...'
        '        (a <= mp.amin && add < 0)'
        '    add = 0;'
        'end'
        'end'}]);
end
end

function c = codigo_mecanismo(ideal)
if ideal
    c = unir({ ...
        'function [th, thd, thdd] = Mecanismo(a, ad, add)'
        '%#codegen'
        '% Actuador ideal: el estado del servo es la inclinacion del plato.'
        'th = a;  thd = ad;  thdd = add;'
        'end'});
else
    c = unir({ ...
        'function [th, thd, thdd] = Mecanismo(a, ad, add)'
        '%#codegen'
        '% Relacion comando del servo -> inclinacion del plato medida en el prototipo'
        '% (pchip de la tabla, eje X) y sus derivadas.'
        'mp = mil_param_BoP();'
        'ac = min(max(a, mp.amin), mp.amax);'
        '[g0, g1, g2] = mil_pp_eval(mp.fk_breaks, mp.fk_coefs, ac);'
        'th = g0;'
        'thd = g1*ad;'
        'thdd = g2*ad^2 + g1*add;'
        'end'});
end
end

function c = codigo_bola()
c = unir({ ...
    'function qdd = Bola(q, qd, th, thd, thdd)'
    '%#codegen'
    '% Bola no lineal sobre el plato (etapaA/funciones/bop_aceleracion.m), eje X con y = 0.'
    'mp = mil_param_BoP();'
    'acc = bop_aceleracion([q; 0], [qd; 0], [th; 0], [thd; 0], [thdd; 0], mp.P);'
    'qdd = acc(1);'
    'end'});
end

function c = codigo_camara()
c = unir({ ...
    'function xm = Camara(q, th)'
    '%#codegen'
    '% Posicion que entrega la vision (homografia del plato horizontal y paralaje),'
    '% etapaA/funciones/bop_medicion.m.'
    'mp = mil_param_BoP();'
    'Xm = bop_medicion([q; 0], [th; 0], mp.P);'
    'xm = Xm(1);'
    'end'});
end

function c = codigo_kalman()
c = unir({ ...
    'function [x_hat, v_hat] = Kalman(y, valido)'
    '%#codegen'
    '% Kalman de velocidad constante (igual que kalman.py). Arranca con la primera'
    '% medicion que llega a la ESP32 (valido) y no corre antes.'
    'persistent xk Pk ini'
    'if isempty(ini)'
    '    xk = zeros(2, 1);'
    '    Pk = zeros(2, 2);'
    '    ini = false;'
    'end'
    'mp = mil_param_BoP();'
    'if valido'
    '    [xk, Pk] = mil_kalman_paso(xk, Pk, y, ~ini, mp.Ts, mp.kal_sa, mp.kal_sm);'
    '    ini = true;'
    'end'
    'x_hat = xk(1);'
    'v_hat = xk(2);'
    'end'});
end
