function [S, sal] = h_supervisor_paso(S, nueva, estado, v, boton, H)
%H_SUPERVISOR_PASO Modo, watchdog, filtro de saltos y referencia (un paso de Ts_base).
%
% Modos (boton BOOT): 0 desarmado -> 1 centro -> 3 ensayo de escalones -> 0.
% Ensayo (s desde que empieza, contado por trama): 0-5 centro; 5-25 escalones
% de esc_mm en +X, -X, +Y, -Y (4 s cada uno) y centro; 25-30 centro; despues
% pasa solo a centro. La fase va en la telemetria (1, 2 y 6).
% Salidas (struct sal): ejecutar (corre el controlador en este paso), hab,
% r, xh, vh (2x1), sin_tramas, modo, fase, ignorado, led.
%#codegen
% Todos los campos se crean aqui (la generacion de codigo no permite agregarlos despues)
sal = struct('ejecutar', false, 'hab', false, 'ignorado', false, 'sin_tramas', false, ...
    'r', [0; 0], 'xh', [0; 0], 'vh', [0; 0], 'modo', 0, 'fase', 0, 'led', false);

% Boton con antirrebote
S.pasos_btn = S.pasos_btn + 1;
if boton && ~S.btn_prev && S.pasos_btn > H.pasos_antirrebote
    if S.modo == 0
        S.modo = 1;
    elseif S.modo == 1
        S.modo = 3;
    else
        S.modo = 0;
    end
    S.pasos_btn = 0;
    S.t_ens = 0;
    S.fase = 0;
    S.reiniciar = true;
    S.hay_prev = false;
end
S.btn_prev = boton;

% Watchdog
if nueva
    S.pasos_sin = 0;
else
    S.pasos_sin = S.pasos_sin + 1;
end
sal.sin_tramas = S.pasos_sin > H.pasos_watchdog;
if sal.sin_tramas
    S.hay_prev = false;
end

if nueva
    sal.ejecutar = true;
    armado = S.modo > 0;
    if ~armado || estado == 0
        S.hay_prev = false;
        sal.hab = false;
    else
        salto = S.hay_prev && (abs(v(1) - S.x_prev(1)) > H.salto_mm || abs(v(2) - S.x_prev(2)) > H.salto_mm);
        if salto && S.saltos < 3
            S.saltos = S.saltos + 1;          % se ignora el cuadro: el plato queda donde estaba
            sal.ejecutar = false;
            sal.ignorado = true;
        else
            if salto
                S.reiniciar = true;           % 3 saltos seguidos: la bola si esta en otro lado
            end
            S.saltos = 0;
            if S.modo == 3
                S.t_ens = S.t_ens + H.Ts;
                [S.r, S.fase, fin] = h_ensayo_ref(S.t_ens, H.esc_mm);
                if fin
                    S.modo = 1;
                    S.fase = 0;
                    S.reiniciar = true;
                end
            else
                S.r = [0; 0];
                S.fase = 0;
            end
            sal.hab = ~S.reiniciar;           % un cuadro sin habilitar reinicia el integrador
            S.reiniciar = false;
            S.x_prev = v(1:2);
            S.hay_prev = true;
        end
    end
end
sal.r = S.r;
sal.xh = v(1:2);
sal.vh = v(3:4);
sal.modo = S.modo;
sal.fase = S.fase;
% LED: sin tramas = parpadeo rapido; ensayo = destellos; centro = encendido; desarmado = apagado
S.n_led = mod(S.n_led + 1, 300);
if sal.sin_tramas
    sal.led = (mod(floor(S.n_led/30), 2) == 0);
elseif S.modo == 3
    sal.led = mod(floor(S.n_led/45), 4) == 0;
else
    sal.led = S.modo > 0;
end
end

function [r, fase, fin] = h_ensayo_ref(t, esc)
r = [0; 0];
fin = false;
if t < 5
    fase = 1;
elseif t < 25
    fase = 2;
    k = floor((t - 5)/4);
    if k == 0
        r(1) = esc;
    elseif k == 1
        r(1) = -esc;
    elseif k == 2
        r(2) = esc;
    elseif k == 3
        r(2) = -esc;
    end
elseif t < 30
    fase = 6;
else
    fase = 0;
    fin = true;
end
end
