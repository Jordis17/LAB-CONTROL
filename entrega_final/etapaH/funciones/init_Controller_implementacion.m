function init_Controller_implementacion()
%INIT_CONTROLLER_IMPLEMENTACION Parametros de Controller_implementacion.slx y BoP_Implementation.slx.
% Los mismos de Controller_BoP (init_Controller_BoP, desde C1_controlador.mat)
% mas el periodo de ejecucion en la ESP32:
%   Ts_impl = Ts_base = 1/300 s. El controlador se ejecuta solo en el paso en
%   que llega una trama nueva (subsistema habilitado), una vez por cuadro de
%   camara; la integral sigue usando BoP_Ts = 1/30 s.
init_Controller_BoP();
H = h_param();
assignin('base', 'Ts_impl', H.Ts_base);
assignin('base', 'Ts_base', H.Ts_base);
end
