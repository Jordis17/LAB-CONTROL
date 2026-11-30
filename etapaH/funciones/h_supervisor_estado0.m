function S = h_supervisor_estado0()
%H_SUPERVISOR_ESTADO0 Estado inicial del supervisor (desarmado).
%#codegen
S = struct('modo', 0, 'btn_prev', false, 'pasos_btn', 1000, 't_ens', 0, 'fase', 0, ...
    'reiniciar', true, 'hay_prev', false, 'x_prev', [0; 0], 'saltos', 0, 'pasos_sin', 0, ...
    'r', [0; 0], 'n_led', 0);
end
