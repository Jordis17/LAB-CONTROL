%% ETAPA H - SCRIPT 0: MODELOS DE IMPLEMENTACION EN LA ESP32
% Arma por script:
%   Controller_implementacion.slx  copia de etapaE/Controller_BoP.slx (que no
%                                  se modifica). Mismo algoritmo, parametros y
%                                  tipos (double). Cambian solo la placa (ESP32)
%                                  y el periodo de ejecucion (Ts_impl = 1/300 s),
%                                  porque se ejecuta dentro de un subsistema
%                                  habilitado una vez por trama.
%   BoP_Implementation.slx         lazo fisico sobre la ESP32, sin planta:
%     Recepcion_serie  -> trama de 20 bytes de la PC (x, y, vx, vy del Kalman)
%     Boton_BOOT, Supervisor -> modo, watchdog de 200 ms, filtro de saltos,
%                         referencia (centro o ensayo de escalones)
%     Control_X, Control_Y   -> Controller_implementacion (uno por eje)
%     Actuacion        -> limite de velocidad, nivel del plato, tabla
%                         servo-plato medida y pulso PWM de 50 Hz
%     Telemetria       -> respuesta de 57 bytes por trama (main_vision.py la
%                         guarda en el log, columnas tel_*)
%
% Las entradas y salidas fisicas (puerto serie, PWM de 16 bits, boton y LED)
% estan en bop_io/bop_io.cpp y se llaman con coder.ceval solo en el codigo
% generado. La logica esta en funciones/h_*.m (probadas en Octave, ver
% verificacion_octave/).
%
% Uso: en MATLAB, con etapaH como carpeta actual:
%   >> H0_build_Implementation_BoP
% Despues: ESP32 conectada por USB, Hardware > Build, Deploy & Start (o
% desplegar = true abajo). Ver LEEME_etapaH.md.
% Salidas: Controller_implementacion.slx, BoP_Implementation.slx,
%          resultados/H0_consola.txt

clearvars; close all; clc;
forzar = false;
desplegar = false;      % true: compila y carga en la ESP32 al final (slbuild)
puerto = '';            % '' = el que detecte el paquete; p. ej. 'COM5' o '/dev/ttyUSB0'

carpeta = fileparts(mfilename('fullpath'));
raiz = fileparts(carpeta);
addpath(carpeta, fullfile(carpeta,'funciones'), fullfile(carpeta,'bop_io'), ...
        fullfile(raiz,'etapaE'), fullfile(raiz,'etapaC','funciones'), fullfile(raiz,'etapaG','funciones'));
dirRes = fullfile(carpeta,'resultados');
if ~isfolder(dirRes), mkdir(dirRes); end
archivoConsola = fullfile(dirRes,'H0_consola.txt');
if isfile(archivoConsola), delete(archivoConsola); end
diary(archivoConsola);
limpiezaDiary = onCleanup(@() diary('off'));
fprintf('ETAPA H - H0_build_Implementation_BoP   (%s)\nMATLAB %s\n', datestr(now,'yyyy-mm-dd HH:MM:SS'), version);
if any(carpeta == ' ')
    fprintf(['AVISO: la ruta tiene espacios (%s). Si la compilacion para la ESP32 falla por rutas, ' ...
             'copien el repositorio a una ruta sin espacios.\n'], carpeta);
end

init_Controller_implementacion();
H = h_param();
fprintf('Ts_base = Ts_impl = %.6f s; watchdog %d pasos (%.0f ms); slew %g deg/cuadro; trim [%g %g] deg\n', ...
    H.Ts_base, H.pasos_watchdog, H.pasos_watchdog*H.Ts_base*1000, H.slew_deg, H.trim_deg);

%% 1. Copia del controlador para la implementacion
ctrl = 'Controller_implementacion';
archCtrl = fullfile(carpeta, [ctrl '.slx']);
if isfile(archCtrl) && ~forzar
    fprintf('\n%s ya existe; no se reconstruye (forzar = false)\n', ctrl);
    load_system(archCtrl);
else
    if bdIsLoaded(ctrl), close_system(ctrl, 0); end
    copyfile(fullfile(raiz,'etapaE','Controller_BoP.slx'), archCtrl, 'f');
    load_system(archCtrl);
    fprintf('\nCopia: etapaE/Controller_BoP.slx -> etapaH/%s.slx\n', ctrl);
    for p = {'r_mm','x_hat_mm','v_hat_mm_s','habilitado'}
        set_param([ctrl '/' p{1}], 'SampleTime', 'Ts_impl');
    end
    set_param(ctrl, 'FixedStep', 'Ts_impl', 'InitFcn', 'init_Controller_implementacion', ...
        'GenCodeOnly', 'off');
    placa = fijar_placa(ctrl, puerto);
    set_param(ctrl, 'Description', ['Copia de Controller_BoP para la implementacion en la ESP32. ' ...
        'Mismo algoritmo, parametros y tipos; cambian la placa y el periodo de ejecucion (Ts_impl).']);
    save_system(ctrl, archCtrl);
    fprintf('  placa %s, periodo Ts_impl, guardado %s\n', placa, archCtrl);
end

%% 2. Lazo de implementacion
mdl = 'BoP_Implementation';
archivo = fullfile(carpeta, [mdl '.slx']);
if isfile(archivo) && ~forzar
    fprintf('\n%s ya existe; no se reconstruye (forzar = false)\n', mdl);
    load_system(archivo);
else
    if bdIsLoaded(mdl), close_system(mdl, 0); end
    if isfile(archivo), delete(archivo); end
    new_system(mdl);
    fprintf('\nConstruyendo %s\n', mdl);
    mf(mdl, 'Recepcion_serie', codigo_recepcion(), [40 60 220 260], true);
    mf(mdl, 'Boton_BOOT', codigo_boton(), [40 320 160 370], true);
    mf(mdl, 'Supervisor', codigo_supervisor(), [300 60 480 460], false);
    for e = {'X','Y'}
        control_eje(mdl, ['Control_' e{1}], ctrl, e{1});
    end
    mf(mdl, 'Actuacion', codigo_actuacion(), [820 60 980 260], false);
    mf(mdl, 'Telemetria', codigo_telemetria(), [820 320 980 720], false);
    conectar(mdl);
    set_param(mdl, 'SolverType', 'Fixed-step', 'Solver', 'FixedStepDiscrete', 'FixedStep', 'Ts_base', ...
        'StopTime', 'inf', 'InitFcn', 'init_Controller_implementacion');
    placa = fijar_placa(mdl, puerto);
    set_param(mdl, 'SystemTargetFile', 'ert.tlc');
    opciones = {'ExtMode','off'; 'GenCodeOnly','off'; 'CodeInterfacePackaging','Nonreusable function'; ...
        'CustomSource','bop_io.cpp'; 'CustomInclude',['"' fullfile(carpeta,'bop_io') '"']; ...
        'CustomHeaderCode','#include "bop_io.h"'};
    for i = 1:size(opciones,1)
        try
            set_param(mdl, opciones{i,1}, opciones{i,2});
        catch err
            fprintf('  AVISO: no se pudo fijar %s (%s)\n', opciones{i,1}, err.message);
        end
    end
    set_param(mdl, 'Description', ['Implementacion del controlador PID en la ESP32: recepcion de la ' ...
        'trama de la PC, supervisor, Controller_implementacion por eje, actuacion y telemetria.']);
    try, Simulink.BlockDiagram.arrangeSystem(mdl); catch, end
    save_system(mdl, archivo);
    fprintf('  placa %s, guardado %s\n', placa, archivo);
end

%% 3. Comprobacion del modelo (sin hardware)
try
    set_param(mdl, 'SimulationCommand', 'update');
    fprintf('\nActualizacion del diagrama (Ctrl+D): OK\n');
catch err
    fprintf('\nERROR al actualizar el diagrama:\n%s\n', err.getReport('basic'));
end
fprintf('\nBloques del nivel superior:\n');
b = find_system(mdl, 'SearchDepth', 1, 'Type', 'Block');
for i = 2:numel(b)
    fprintf('  %-28s %s\n', get_param(b{i},'Name'), get_param(b{i},'BlockType'));
end
save_system(mdl, archivo);

if desplegar
    fprintf('\nCompilando y cargando en la ESP32 (slbuild)...\n');
    slbuild(mdl);
    fprintf('Listo.\n');
end
fprintf('FIN H0\n');

% ======================================================================
function placa = fijar_placa(mdl, puerto)
candidatas = {'ESP32-WROOM (Arduino Compatible)', 'ESP32-WROOM-DevKitC (Arduino Compatible)', ...
              'ESP32 (Arduino Compatible)', 'ESP32'};
placa = '';
for i = 1:numel(candidatas)
    try
        set_param(mdl, 'HardwareBoard', candidatas{i});
        placa = candidatas{i};
        break
    catch
    end
end
if isempty(placa)
    error('H0:Placa', 'No se reconocio ninguna placa ESP32 en %s.', mdl);
end
g_variante_esp32(mdl, 'ESP32-WROOM', 'Dev Module');
if ~isempty(puerto)
    g_puerto_arduino(mdl, puerto);
end
end

function mf(mdl, nombre, codigo, pos, fijar_ts)
ruta = [mdl '/' nombre];
add_block('simulink/User-Defined Functions/MATLAB Function', ruta, 'Position', pos);
rt = sfroot;
m = rt.find('-isa', 'Simulink.BlockDiagram', 'Name', mdl);
ch = m.find('-isa', 'Stateflow.EMChart', 'Path', ruta);
ch.Script = codigo;
if fijar_ts
    ch.SampleTime = 'Ts_base';      % bloques sin entradas: corren cada Ts_base
end
end

function control_eje(mdl, nombre, ctrl, eje)
sub = [mdl '/' nombre];
y0 = 60 + strcmp(eje,'Y')*280;
add_block('simulink/Ports & Subsystems/Subsystem', sub, 'Position', [560 y0 700 y0+200]);
Simulink.SubSystem.deleteContents(sub);
add_block('simulink/Ports & Subsystems/Enable', [sub '/Trama_nueva'], 'Position', [250 10 270 30]);
ent = {'r_mm','x_hat_mm','v_hat_mm_s','hab'};
for i = 1:4
    add_block('simulink/Sources/In1', [sub '/' ent{i}], 'Port', num2str(i), ...
        'Position', [20 50+(i-1)*50 50 64+(i-1)*50]);
end
add_block('simulink/Signal Attributes/Data Type Conversion', [sub '/hab_bool'], ...
    'OutDataTypeStr', 'boolean', 'Position', [90 195 130 215]);
add_block('simulink/Ports & Subsystems/Model', [sub '/' ctrl], 'Position', [200 50 340 230]);
set_param([sub '/' ctrl], 'ModelName', ctrl);
sal = {'th_cmd_rad','I_rad','saturado'};
for i = 1:3
    add_block('simulink/Sinks/Out1', [sub '/' sal{i}], 'Port', num2str(i), ...
        'Position', [400 70+(i-1)*60 430 84+(i-1)*60]);
end
L = @(a, b) add_line(sub, a, b, 'autorouting', 'on');
L('r_mm/1', [ctrl '/1']);  L('x_hat_mm/1', [ctrl '/2']);  L('v_hat_mm_s/1', [ctrl '/3']);
L('hab/1', 'hab_bool/1');  L('hab_bool/1', [ctrl '/4']);
for i = 1:3, L(sprintf('%s/%d', ctrl, i), [sal{i} '/1']); end
end

function conectar(mdl)
L = @(a, b) add_line(mdl, a, b, 'autorouting', 'on');
% Recepcion -> Supervisor
L('Recepcion_serie/1', 'Supervisor/1');   % nueva
L('Recepcion_serie/2', 'Supervisor/2');   % estado
L('Recepcion_serie/3', 'Supervisor/3');   % v
L('Boton_BOOT/1', 'Supervisor/4');
% Supervisor: [ejecutar, hab, r_x, r_y, xh_x, vh_x, xh_y, vh_y, sin_tramas, modo, fase, ignorado]
for e = {'X', 3, 5, 6; 'Y', 4, 7, 8}'
    s = ['Control_' e{1}];
    L('Supervisor/1', [s '/Enable']);
    L(sprintf('Supervisor/%d', e{2}), [s '/1']);
    L(sprintf('Supervisor/%d', e{3}), [s '/2']);
    L(sprintf('Supervisor/%d', e{4}), [s '/3']);
    L('Supervisor/2', [s '/4']);
end
% Actuacion(th_x, th_y, ejecutar, sin_tramas)
L('Control_X/1', 'Actuacion/1');  L('Control_Y/1', 'Actuacion/2');
L('Supervisor/1', 'Actuacion/3');  L('Supervisor/9', 'Actuacion/4');
% Telemetria(nueva, modo, fase, ignorado, sat_x, sat_y, n_tramas, th_out_x, th_out_y,
%            th_x, th_y, I_x, I_y, r_x, r_y, v, descartadas, n_malas)
L('Recepcion_serie/1', 'Telemetria/1');
L('Supervisor/10', 'Telemetria/2');  L('Supervisor/11', 'Telemetria/3');  L('Supervisor/12', 'Telemetria/4');
L('Control_X/3', 'Telemetria/5');  L('Control_Y/3', 'Telemetria/6');
L('Recepcion_serie/5', 'Telemetria/7');
L('Actuacion/1', 'Telemetria/8');  L('Actuacion/2', 'Telemetria/9');
L('Control_X/1', 'Telemetria/10');  L('Control_Y/1', 'Telemetria/11');
L('Control_X/2', 'Telemetria/12');  L('Control_Y/2', 'Telemetria/13');
L('Supervisor/3', 'Telemetria/14');  L('Supervisor/4', 'Telemetria/15');
L('Recepcion_serie/3', 'Telemetria/16');
L('Recepcion_serie/4', 'Telemetria/17');  L('Recepcion_serie/6', 'Telemetria/18');
end

function c = unir(l)
c = strjoin(l, newline);
end

function c = codigo_recepcion()
c = unir({ ...
 'function [nueva, estado, v, descartadas, n_tramas, n_malas] = Recepcion_serie()'
 '%#codegen'
 '% Lee todo lo que llego por el puerto serie y se queda con la trama valida mas nueva'
 '% (h_rx_paso). v = [x; y; vx; vy] del Kalman de la PC [mm, mm/s].'
 'persistent buf nbuf malas tramas ultima'
 'if isempty(buf)'
 '    buf = zeros(20, 1, ''uint8'');  nbuf = 0;  malas = 0;  tramas = 0;'
 '    ultima = zeros(20, 1, ''uint8'');'
 'end'
 'rx = zeros(512, 1, ''uint8'');'
 'n = int32(0);'
 'if coder.target(''Rtw'')'
 '    coder.cinclude(''bop_io.h'');'
 '    n = coder.ceval(''bop_io_leer'', coder.ref(rx), int32(512));'
 'end'
 '[buf, nbuf, malas, nueva, trama, descartadas] = h_rx_paso(buf, nbuf, malas, rx, n);'
 'if nueva'
 '    ultima = trama;'
 '    tramas = tramas + 1;'
 'end'
 '[estado, v] = h_trama_decodificar(ultima);'
 'n_tramas = tramas;'
 'n_malas = malas;'
 'end'});
end

function c = codigo_boton()
c = unir({ ...
 'function boton = Boton_BOOT()'
 '%#codegen'
 '% Boton BOOT de la placa (GPIO0, activo en bajo).'
 'boton = false;'
 'if coder.target(''Rtw'')'
 '    coder.cinclude(''bop_io.h'');'
 '    b = int32(0);'
 '    b = coder.ceval(''bop_io_boton'');'
 '    boton = b ~= 0;'
 'end'
 'end'});
end

function c = codigo_supervisor()
c = unir({ ...
 'function [ejecutar, hab, r_x, r_y, xh_x, vh_x, xh_y, vh_y, sin_tramas, modo, fase, ignorado] = Supervisor(nueva, estado, v, boton)'
 '%#codegen'
 '% Modo (BOOT: desarmado -> centro -> ensayo de escalones), watchdog de 200 ms,'
 '% filtro de saltos y referencia (h_supervisor_paso). Maneja el LED.'
 'persistent S'
 'if isempty(S)'
 '    S = h_supervisor_estado0();'
 'end'
 'H = h_param();'
 '[S, sal] = h_supervisor_paso(S, nueva, estado, v, boton, H);'
 'ejecutar = sal.ejecutar;  hab = double(sal.hab);'
 'r_x = sal.r(1);  r_y = sal.r(2);'
 'xh_x = sal.xh(1);  vh_x = sal.vh(1);  xh_y = sal.xh(2);  vh_y = sal.vh(2);'
 'sin_tramas = sal.sin_tramas;  modo = sal.modo;  fase = sal.fase;  ignorado = sal.ignorado;'
 'if coder.target(''Rtw'')'
 '    coder.cinclude(''bop_io.h'');'
 '    coder.ceval(''bop_io_led'', int32(sal.led));'
 'end'
 'end'});
end

function c = codigo_actuacion()
c = unir({ ...
 'function [th_out_x, th_out_y, us_x, us_y] = Actuacion(th_x, th_y, ejecutar, sin_tramas)'
 '%#codegen'
 '% Limite de velocidad, nivel del plato, tabla servo-plato y pulso de los servos'
 '% (h_actuacion_paso). th_x, th_y [rad]; th_out [deg]; us [us].'
 'persistent th_out cont'
 'if isempty(th_out)'
 '    th_out = [0; 0];'
 '    cont = 0;'
 'end'
 'H = h_param();'
 '[th_out, cont, us] = h_actuacion_paso(th_out, cont, [th_x; th_y], ejecutar, sin_tramas, H);'
 'th_out_x = th_out(1);  th_out_y = th_out(2);  us_x = us(1);  us_y = us(2);'
 'if coder.target(''Rtw'')'
 '    coder.cinclude(''bop_io.h'');'
 '    coder.ceval(''bop_io_servo'', int32(0), us(1));'
 '    coder.ceval(''bop_io_servo'', int32(1), us(2));'
 'end'
 'end'});
end

function c = codigo_telemetria()
c = unir({ ...
 'function Telemetria(nueva, modo, fase, ignorado, sat_x, sat_y, n_tramas, th_out_x, th_out_y, th_x, th_y, I_x, I_y, r_x, r_y, v, descartadas, n_malas)'
 '%#codegen'
 '% Respuesta de 57 bytes por trama recibida (formato 0xBC, h_telemetria_paquete).'
 'if nueva'
 '    banderas = double(sat_x) + 2*double(sat_y) + 4*double(ignorado) + 16*mod(fase, 16);'
 '    ms = uint32(0);'
 '    if coder.target(''Rtw'')'
 '        coder.cinclude(''bop_io.h'');'
 '        ms = coder.ceval(''bop_io_millis'');'
 '    end'
 '    f9 = [th_out_x, th_out_y, th_x*180/pi, th_y*180/pi, I_x*180/pi, I_y*180/pi, r_x, r_y, v(1)];'
 '    b = h_telemetria_paquete(modo, banderas, n_tramas, ms, f9, descartadas, n_malas, 0);'
 '    if coder.target(''Rtw'')'
 '        coder.ceval(''bop_io_escribir'', coder.rref(b), int32(57));'
 '    end'
 'end'
 'end'});
end
