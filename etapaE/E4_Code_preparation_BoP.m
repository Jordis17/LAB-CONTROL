%% ETAPA E - SCRIPT 4: MODELO DE PREPARACION PARA CODIGO (BoP_Code_preparation.slx)
% Equivalente al A9_Code_preparation.slx del Proyecto 1: el caso que sigue a
% la generacion de codigo (PID saturado con anti-windup) con el controlador
% separado en un bloque Model que referencia Controller_BoP.slx, la referencia
% intocable de las etapas E a G, y la misma planta del MIL de Simulink
% (etapaD, mil_construir_modelo).
%
% Comprobacion: con el mismo ensayo, BoP_Code_preparation y la rama
% Lazo_PID_conAW de etapaD/BoP_MIL_PID.slx deben dar exactamente lo mismo
% cuadro a cuadro, porque la planta, el ruido y la ley son los mismos. Es la
% version en lazo cerrado de E1 (que compara en lazo abierto).
% Criterio PASS (igual que E1): max|dif| <= 1e-12 en th_cmd, I y x_hat, y
% ninguna diferencia en saturado.
%
% Requisitos: etapaE/Controller_BoP.slx (E0) y etapaD/BoP_MIL_PID.slx (D3).
% No modifica Controller_BoP.slx: solo lo referencia. No sobrescribe
% BoP_Code_preparation.slx salvo forzar = true.
% Uso: en MATLAB, con etapaE como carpeta actual:  >> E4_Code_preparation_BoP
% Salidas: BoP_Code_preparation.slx, resultados/E4_consola.txt,
%          resultados/E4_equivalencia.csv, resultados/E4_resultados.mat

clearvars; close all; clc;
forzar = false;

carpeta = fileparts(mfilename('fullpath'));
raiz = fileparts(carpeta);
etapaD = fullfile(raiz, 'etapaD');
addpath(carpeta, etapaD, fullfile(etapaD,'funciones'), fullfile(etapaD,'funciones_simulink'), ...
        fullfile(raiz,'etapaA'), fullfile(raiz,'etapaA','funciones'), fullfile(raiz,'etapaC','funciones'));
dirRes = fullfile(carpeta,'resultados');
if ~isfolder(dirRes), mkdir(dirRes); end
archivoConsola = fullfile(dirRes,'E4_consola.txt');
if isfile(archivoConsola), delete(archivoConsola); end
diary(archivoConsola);
limpiezaDiary = onCleanup(@() diary('off'));

fprintf('ETAPA E - E4_Code_preparation_BoP   (%s)\n', datestr(now,'yyyy-mm-dd HH:MM:SS'));
fprintf('MATLAB %s\n', version);

if ~isfile(fullfile(etapaD,'BoP_MIL_PID.slx'))
    error('E4:SinMIL', 'Falta etapaD/BoP_MIL_PID.slx. Corra primero etapaD/D3_build_MIL_BoP.');
end
S1 = load(fullfile(raiz,'etapaC','resultados','C1_controlador.mat'));  Rq = S1.Rq;
init_Controller_BoP();
load_system(fullfile(carpeta,'Controller_BoP.slx'));
mp = mil_param_BoP();

%% Construccion
mdl = 'BoP_Code_preparation';
archivo = fullfile(carpeta, [mdl '.slx']);
if isfile(archivo) && ~forzar
    fprintf('%s ya existe; no se reconstruye (forzar = false)\n', mdl);
else
    fprintf('Construyendo %s\n', mdl);
    rama = struct('sub', 'Lazo_Controller_BoP', 'suf', 'REF', 'tipo', 'REF', 'ideal', false, 'usar_aw', true);
    mil_construir_modelo(mdl, archivo, rama, ['Preparacion para codigo: PID saturado con anti-windup ' ...
        'con el controlador en un bloque Model que referencia Controller_BoP.slx (modo Normal) y la ' ...
        'planta del MIL de Simulink. Ensayo en la variable mil (mil_ensayo_BoP).']);
end

%% Comparacion con el MIL de Simulink
senales = {'thcmd', 'I', 'xh', 'sat'};
filas = {};
resultados = struct();
pasa_todo = true;
for ensayo = {'requisitos', 'empujon'}
    mil = mil_ensayo_BoP(ensayo{1}, mp, Rq);
    out = cell(1,2);
    nombres = {mdl, 'BoP_MIL_PID'};
    archivos = {archivo, fullfile(etapaD,'BoP_MIL_PID.slx')};
    for j = 1:2
        load_system(archivos{j});
        in = Simulink.SimulationInput(nombres{j});
        in = in.setVariable('mil', mil);
        in = in.setModelParameter('StopTime', num2str(mil.T_fin, 17));
        out{j} = sim(in);
        if ~isempty(out{j}.ErrorMessage), error('E4:Sim', '%s', out{j}.ErrorMessage); end
    end
    fprintf('\n=== Ensayo "%s": %s contra BoP_MIL_PID/Lazo_PID_conAW ===\n', ensayo{1}, mdl);
    fprintf('  %-8s %8s %14s %14s %10s\n', 'Senal', 'muestras', 'max|dif|', 'RMSE', 'igualdad');
    for k = 1:numel(senales)
        a = out{1}.get([senales{k} '_REF']);
        b = out{2}.get([senales{k} '_PID_conAW']);
        va = double(squeeze(a.Data));  vb = double(squeeze(b.Data));
        n = min(numel(va), numel(vb));
        d = va(1:n) - vb(1:n);
        md = max(abs(d));  rm = sqrt(mean(d.^2));  igual = all(d == 0);
        if strcmp(senales{k}, 'sat')
            pasa = igual;
        else
            pasa = md <= 1e-12;
        end
        pasa_todo = pasa_todo && pasa && numel(va) == numel(vb);
        fprintf('  %-8s %8d %14.3e %14.3e %10s   %s\n', senales{k}, n, md, rm, sino_txt(igual), pf(pasa));
        filas(end+1,:) = {ensayo{1}, senales{k}, n, md, rm, double(igual), double(pasa)}; %#ok<SAGROW>
        resultados.(ensayo{1}).(senales{k}) = struct('prep', va, 'mil', vb, 'dif', d);
    end
end
close_system(mdl, 0);  close_system('BoP_MIL_PID', 0);

T = cell2table(filas, 'VariableNames', {'ensayo','senal','muestras','max_abs_dif','rmse','igualdad_exacta','pasa'});
writetable(T, fullfile(dirRes, 'E4_equivalencia.csv'));
save(fullfile(dirRes, 'E4_resultados.mat'), 'resultados', 'T', '-v7');
fprintf('\nResultado global: %s (la preparacion para codigo %s el comportamiento del MIL de Simulink)\n', ...
    pf(pasa_todo), txt_alt(pasa_todo, 'no altero', 'SI altero'));
fprintf('FIN E4\n');

function s = pf(v)
if v, s = 'PASS'; else, s = 'FAIL'; end
end
function s = sino_txt(v)
if v, s = 'si'; else, s = 'no'; end
end
function s = txt_alt(v, a, b)
if v, s = a; else, s = b; end
end
