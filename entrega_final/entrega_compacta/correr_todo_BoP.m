function correr_todo_BoP(varargin)
%CORRER_TODO_BOP  Corre todas las etapas del proyecto en orden y resume el resultado.
%
%   Pensado para dejarlo corriendo solo. Cada etapa va dentro de un try/catch,
%   así que un fallo no detiene las demás. Al final imprime un resumen y guarda
%   un log.
%
%   correr_todo_BoP
%       Corre lo que no necesita hardware: A, B, C, D, E y F.
%
%   correr_todo_BoP('grupos', {'basico'})
%       Solo lo que no necesita Simulink (A1, A2, B3, C1, C2, D1, D2).
%
%   correr_todo_BoP('grupos', {'basico','simulink','codigo','hardware'})
%       Todo, incluido PIL con la ESP32 conectada.
%
%   correr_todo_BoP('ref', 'D:\ruta\copia', 'comparar', true)
%       Ademas compara los resultados contra los de otra copia del proyecto.
%       Sirve para comprobar que un cambio en el codigo no altero ningun numero.
%
%   Grupos:
%     basico    A1 A2 B3 C1 C2 D1 D2    solo MATLAB
%     simulink  D4 E1 E4                abre modelos .slx
%     codigo    E2 F1                   Embedded Coder y compilador C
%     hardware  G3 G4 G5                ESP32 conectada por USB
%
%   Nota: cada script de etapa toma el diary para escribir su propio
%   *_consola.txt, asi que el log del runner se reabre despues de cada etapa.
%   La salida de cada etapa queda en su consola, no en el log del runner.

opt = struct('grupos', {{'basico','simulink','codigo'}}, 'ref', '', 'comparar', false);
for k = 1:2:numel(varargin)
    opt.(varargin{k}) = varargin{k+1};
end

raiz = fileparts(mfilename('fullpath'));
cd(raiz);
addpath(genpath(raiz));

% Si quedo cargado un modelo con el mismo nombre desde otra carpeta, Simulink se
% niega a abrir el de aqui. Se cierran todos antes de empezar.
bdclose('all');

if opt.comparar
    ref = resolver_referencia(opt.ref, raiz);
else
    ref = '';
end

archivoLog = fullfile(raiz, 'corrida.txt');
diary(archivoLog); diary on;
fprintf('\n===========================================================\n');
fprintf(' CORRIDA COMPLETA DEL PROYECTO\n');
fprintf(' Proyecto : %s\n', raiz);
fprintf(' MATLAB   : %s\n', version);
if ~isempty(ref)
    fprintf(' Referencia : %s\n', ref);
end
fprintf(' Grupos   : %s\n', strjoin(opt.grupos, ', '));
fprintf('===========================================================\n');

E = etapas();
E = E(ismember({E.grupo}, opt.grupos));

res = repmat(struct('nombre','','grupo','','ok',false,'seg',0,'msg',''), numel(E), 1);

for i = 1:numel(E)
    fprintf('\n\n-----------------------------------------------------------\n');
    fprintf('[%d/%d] %s   (grupo %s)\n', i, numel(E), E(i).nombre, E(i).grupo);
    fprintf('-----------------------------------------------------------\n');
    t0 = tic;
    try
        ejecutar(E(i).nombre);
        res(i).ok = true;
        res(i).msg = 'corrio sin error';
    catch err
        res(i).ok = false;
        res(i).msg = err.message;
        fprintf(2, '\n*** FALLO %s: %s\n', E(i).nombre, err.message);
        if ~isempty(err.stack)
            fprintf(2, '    en %s linea %d\n', err.stack(1).name, err.stack(1).line);
        end
    end
    res(i).nombre = E(i).nombre;
    res(i).grupo  = E(i).grupo;
    res(i).seg    = toc(t0);
    diary(archivoLog); diary on;   % el script de la etapa se quedo con el diary
    fprintf('\n>> %s: %s  (%.1f s)\n', E(i).nombre, res(i).msg, res(i).seg);
end

diary(archivoLog); diary on;
fprintf('\n\n===========================================================\n');
fprintf(' RESUMEN DE EJECUCION\n');
fprintf('===========================================================\n');
for i = 1:numel(res)
    fprintf('  %-28s %-9s %7.1f s   %s\n', res(i).nombre, res(i).grupo, res(i).seg, ...
            marca(res(i).ok));
end
fprintf('  %d de %d etapas corrieron sin error\n', sum([res.ok]), numel(res));

if opt.comparar && ~isempty(ref)
    comparar_contra_referencia(raiz, ref);
end

fprintf('\nLog guardado en %s\n', archivoLog);
diary off;
end


% ---------------------------------------------------------------------------
function ejecutar(nombre)
% Los scripts empiezan con clearvars, asi que corren aqui dentro: lo unico que
% borran es el workspace de esta subfuncion, no el del runner.
close all;
if isempty(which(nombre))
    error('No se encontro %s en el path.', nombre);
end
eval([nombre ';']);
end


% ---------------------------------------------------------------------------
function E = etapas()
n = {'A1_modelo_no_lineal_BoP'       'basico'
     'A2_linealizar_BoP'             'basico'
     'B3_identificar_lazo_cerrado_BoP' 'basico'
     'C1_disenar_controlador_BoP'    'basico'
     'C2_disenar_LQR_BoP'            'basico'
     'D1_MIL_BoP'                    'basico'
     'D2_MIL_LQR_BoP'                'basico'
     'D4_validar_MIL_BoP'            'simulink'
     'E1_verificar_equivalencia_BoP' 'simulink'
     'E4_Code_preparation_BoP'       'simulink'
     'E2_generar_codigo_BoP'         'codigo'
     'F1_comparar_Normal_SIL_BoP'    'codigo'
     'G3_preparar_PIL_ESP32_BoP'     'hardware'
     'G4_PIL_controlador_ESP32_BoP'  'hardware'
     'G5_PIL_lazo_cerrado_ESP32_BoP' 'hardware'};
E = struct('nombre', n(:,1), 'grupo', n(:,2));
end


% ---------------------------------------------------------------------------
function ref = resolver_referencia(dado, raiz)
if ~isempty(dado)
    ref = dado;
    if ~isfolder(ref)
        warning('La referencia %s no existe; no se compara.', ref);
        ref = '';
    end
    return
end
% candidatos: la carpeta de arriba, o una hermana llamada entrega_final
cand = {fileparts(raiz), fullfile(fileparts(raiz), 'entrega_final'), ...
        fullfile(fileparts(fileparts(raiz)), 'entrega_final')};
ref = '';
for i = 1:numel(cand)
    if isfolder(fullfile(cand{i}, 'etapaA', 'resultados')) && ...
       ~strcmp(cand{i}, raiz)
        ref = cand{i}; return
    end
end
end


% ---------------------------------------------------------------------------
function comparar_contra_referencia(raiz, ref)
fprintf('\n\n===========================================================\n');
fprintf(' COMPARACION CONTRA LA REFERENCIA\n');
fprintf('===========================================================\n');

csvs = {'etapaD/resultados/D1_metricas.csv'
        'etapaD/resultados/D4_metricas.csv'
        'etapaF/resultados/F1_metricas.csv'
        'etapaG/resultados/G4_resultados.csv'
        'etapaG/resultados/G5_metricas.csv'};

txts = {'etapaA/resultados/A2_consola.txt'
        'etapaB/resultados/B3_consola.txt'
        'etapaC/resultados/C1_consola.txt'
        'etapaC/resultados/C2_consola.txt'
        'etapaD/resultados/D2_consola.txt'};

fprintf('\n-- CSV de metricas (comparacion numerica) --\n');
for i = 1:numel(csvs)
    comparar_csv(fullfile(raiz, csvs{i}), fullfile(ref, csvs{i}), csvs{i});
end

fprintf('\n-- Consolas (texto, ignorando fechas y rutas) --\n');
for i = 1:numel(txts)
    comparar_texto(fullfile(raiz, txts{i}), fullfile(ref, txts{i}), txts{i});
end

fprintf('\n-- Codigo C generado --\n');
cs = dir(fullfile(ref, 'etapaE', 'codigo_generado', '*.*'));
cs = cs(~[cs.isdir]);
for i = 1:numel(cs)
    a = fullfile(raiz, 'etapaE', 'codigo_generado', cs(i).name);
    b = fullfile(ref,  'etapaE', 'codigo_generado', cs(i).name);
    comparar_texto(a, b, ['etapaE/codigo_generado/' cs(i).name]);
end
end


% ---------------------------------------------------------------------------
function comparar_csv(a, b, etiqueta)
if ~isfile(a), fprintf('  %-44s  no se genero\n', etiqueta); return, end
if ~isfile(b), fprintf('  %-44s  sin referencia\n', etiqueta); return, end
try
    Ta = readtable(a); Tb = readtable(b);
catch err
    fprintf('  %-44s  no se pudo leer (%s)\n', etiqueta, err.message); return
end
if ~isequal(size(Ta), size(Tb))
    fprintf('  %-44s  DISTINTO tamano: %dx%d vs %dx%d\n', etiqueta, ...
            size(Ta,1), size(Ta,2), size(Tb,1), size(Tb,2)); return
end
peor = 0; distintos = 0; donde = '';
for v = 1:width(Ta)
    ca = Ta.(v); cb = Tb.(v);
    if isnumeric(ca) && isnumeric(cb)
        d = abs(ca - cb);
        d(isnan(ca) & isnan(cb)) = 0;
        if any(isnan(d)), distintos = distintos + sum(isnan(d)); end
        m = max(d(~isnan(d)));
        if ~isempty(m) && m > peor, peor = m; donde = Ta.Properties.VariableNames{v}; end
    else
        if ~isequal(ca, cb)
            distintos = distintos + 1;
            if isempty(donde), donde = Ta.Properties.VariableNames{v}; end
        end
    end
end
if distintos == 0 && peor == 0
    fprintf('  %-44s  identico\n', etiqueta);
elseif distintos == 0 && peor < 1e-9
    fprintf('  %-44s  igual dentro de %.1e (peor en %s)\n', etiqueta, peor, donde);
else
    fprintf('  %-44s  *** DIFIERE: peor %.3g en %s, %d celdas no numericas distintas\n', ...
            etiqueta, peor, donde, distintos);
end
end


% ---------------------------------------------------------------------------
function comparar_texto(a, b, etiqueta)
if ~isfile(a), fprintf('  %-44s  no se genero\n', etiqueta); return, end
if ~isfile(b), fprintf('  %-44s  sin referencia\n', etiqueta); return, end
la = filtrar(a); lb = filtrar(b);
if isequal(la, lb)
    fprintf('  %-44s  identico\n', etiqueta);
else
    n = min(numel(la), numel(lb));
    k = find(~strcmp(la(1:n), lb(1:n)), 1);
    if isempty(k), k = n + 1; end
    fprintf('  %-44s  *** DIFIERE (primera en linea util %d de %d/%d)\n', ...
            etiqueta, k, numel(la), numel(lb));
    if k <= n
        fprintf('        ahora : %s\n', recorta(la{k}));
        fprintf('        antes : %s\n', recorta(lb{k}));
    end
end
end

function L = filtrar(archivo)
% Quita lineas vacias y las que llevan fecha, hora, version o ruta absoluta,
% que cambian entre corridas sin que cambie el resultado.
txt = fileread(archivo);
L = regexp(txt, '\r\n|\n|\r', 'split');
L = L(~cellfun(@(s) isempty(strtrim(s)), L));
pat = {'\d{4}-\d{2}-\d{2}', '\d{2}:\d{2}:\d{2}', '[A-Za-z]:\\', '/home/', ...
       'MATLAB \d', 'R20\d\d', 'guardad', 'Generated on', 'Model version'};
malo = false(size(L));
for i = 1:numel(pat)
    malo = malo | ~cellfun(@isempty, regexp(L, pat{i}, 'once'));
end
L = L(~malo);
end

function s = recorta(s)
s = strtrim(s);
if numel(s) > 90, s = [s(1:90) ' ...']; end
end

function s = marca(ok)
if ok, s = 'OK'; else, s = '<<< FALLO'; end
end
