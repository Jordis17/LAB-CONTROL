function [estado, v] = h_trama_decodificar(trama)
%H_TRAMA_DECODIFICAR estado (0 sin bola, 1 con bola) y v = [x; y; vx; vy] en mm y mm/s.
%#codegen
estado = double(trama(2));
v = double(typecast(trama(3:18), 'single'));
v = v(:);
end
