function R = mil_extraer_R(out, suf, mil, Ts)
%MIL_EXTRAER_R Pasa las salidas de una rama del modelo MIL de Simulink al formato de bop_mil_simular.
%
%   R = mil_extraer_R(out, suf, mil, Ts)
%
% Con eso se usan las mismas funciones de metricas de la Etapa D
% (bop_metricas_respuesta) y las mismas definiciones. Los tiempos se pasan al
% reloj del script (ver mil_ensayo_BoP): t_cap = t - k0*Ts, t = t_modelo + c_t.
% Se descartan los cuadros anteriores a la primera imagen (k < k0), que el
% script no registra.

[tk, xh] = leer(out, ['xh_' suf]);
[~, vh]  = leer(out, ['vh_' suf]);
[~, th]  = leer(out, ['thcmd_' suf]);
[~, I]   = leer(out, ['I_' suf]);
[~, sat] = leer(out, ['sat_' suf]);
try
    [~, u] = leer(out, ['u_' suf]);
catch
    u = th;            % rama REF: el bloque Model no expone u (igual que en el Proyecto 1)
end
[tc, x] = leer(out, ['x_' suf]);

k = round(tk/Ts);
sel = k >= mil.k0;
n = nnz(sel);
R.k_t    = tk(sel) + mil.c_t;
R.k_tcap = (k(sel) - mil.k0)*Ts;
R.k_xh = xh(sel);   R.k_vh = vh(sel);
R.k_r  = mil.r*ones(n,1);
R.k_th = th(sel);   R.k_u = u(sel);   R.k_I = I(sel);
R.k_sat = logical(sat(sel));
R.t = tc + mil.c_t;
R.x = x;
R.cfg.t_espera = mil.t_espera;
R.cfg.C.Ts = Ts;
R.toca_pared = any(abs(x) > 127);
end

function [t, v] = leer(out, nombre)
ts = out.get(nombre);
if isempty(ts)
    error('mil_extraer_R:Falta', 'La simulacion no devolvio %s.', nombre);
end
t = ts.Time(:);
v = double(squeeze(ts.Data));
v = v(:);
end
