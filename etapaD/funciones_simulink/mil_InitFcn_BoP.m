function mil_InitFcn_BoP()
%MIL_INITFCN_BOP InitFcn de los modelos MIL de Simulink (BoP_MIL_*.slx).
% Agrega las carpetas de funciones al path y, si en el workspace base no hay
% una variable "mil", carga el ensayo de requisitos. Asi el modelo se puede
% abrir y correr con el boton Run, como en el Proyecto 1. Los scripts D4 y E4
% pasan su propio "mil" con Simulink.SimulationInput (setVariable).
carpeta = fileparts(mfilename('fullpath'));
etapaD = fileparts(carpeta);
raiz = fileparts(etapaD);
addpath(carpeta, fullfile(etapaD,'funciones'), fullfile(raiz,'etapaA'), ...
        fullfile(raiz,'etapaA','funciones'), fullfile(raiz,'etapaC','funciones'), fullfile(raiz,'etapaE'));
if ~evalin('base', 'exist(''mil'', ''var'')')
    S = load(fullfile(raiz,'etapaC','resultados','C1_controlador.mat'), 'Rq');
    assignin('base', 'mil', mil_ensayo_BoP('requisitos', mil_param_BoP(), S.Rq));
    fprintf('mil_InitFcn_BoP: ensayo de requisitos cargado en la variable mil\n');
end
end
