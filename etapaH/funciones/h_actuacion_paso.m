function [th_out, cont_wd, us] = h_actuacion_paso(th_out, cont_wd, th_cmd_rad, ejecutar, sin_tramas, H)
%H_ACTUACION_PASO Limite de velocidad, nivel del plato y conversion a pulso de los servos.
%   th_out (2x1) [deg]: inclinacion que se esta mandando. Con cada cuadro
%   ejecutado se acerca a th_cmd con a lo sumo slew_deg; sin tramas, vuelve a
%   horizontal con la misma rampa cada 33 ms. Despues se suma el nivel
%   (trim) y la tabla servo-plato medida da el comando del servo.
%#codegen
if ejecutar
    obj = min(max(th_cmd_rad(:)*180/pi, -H.th_lim_deg), H.th_lim_deg);
    th_out = th_out + min(max(obj - th_out, -H.slew_deg), H.slew_deg);
    cont_wd = 0;
elseif sin_tramas
    cont_wd = cont_wd + 1;
    if cont_wd >= H.pasos_cuadro
        cont_wd = 0;
        th_out = th_out + min(max(-th_out, -H.slew_deg), H.slew_deg);
    end
end
us = zeros(2, 1);
for e = 1:2
    c = h_comando_desde_plato(th_out(e) + H.trim_deg(e), H.cmd_tab, H.th_tab(e,:));
    c = min(max(c, -40), 40);
    us(e) = H.us_neutro + c*H.us_por_grado;
end
end

function c = h_comando_desde_plato(th, cmd, tab)
% Inversa de la tabla por tramos lineales (la tabla decrece con el comando).
n = numel(tab);
if th >= tab(1)
    c = cmd(1);
    return
end
if th <= tab(n)
    c = cmd(n);
    return
end
c = 0;
for i = 1:n-1
    if th <= tab(i) && th >= tab(i+1)
        f = (th - tab(i))/(tab(i+1) - tab(i));
        c = cmd(i) + f*(cmd(i+1) - cmd(i));
        return
    end
end
end
