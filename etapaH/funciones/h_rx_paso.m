function [buf, nbuf, n_malas, hay, trama, descartadas] = h_rx_paso(buf, nbuf, n_malas, rx, n)
%H_RX_PASO Busca tramas en los bytes recibidos y se queda con la valida mas nueva.
% Trama: [0xAA][estado][x f32][y f32][vx f32][vy f32][XOR de bytes 2..18][0x55].
% buf (20x1 uint8), nbuf: trama a medio llegar; rx (Nx1 uint8), n bytes nuevos.
%#codegen
hay = false;
trama = zeros(20, 1, 'uint8');
nuevas = 0;
for q = 1:double(n)
    b = rx(q);
    if nbuf == 0 && b ~= uint8(170)
        continue
    end
    nbuf = nbuf + 1;
    buf(nbuf) = b;
    if nbuf == 20
        nbuf = 0;
        x = uint8(0);
        for i = 2:18
            x = bitxor(x, buf(i));
        end
        if buf(20) == uint8(85) && buf(19) == x
            trama = buf;
            hay = true;
            nuevas = nuevas + 1;
        else
            n_malas = n_malas + 1;
            for i = 2:20                       % resincronizar con otro 0xAA
                if buf(i) == uint8(170)
                    m = 0;
                    for j = i:20
                        m = m + 1;
                        buf(m) = buf(j);
                    end
                    nbuf = m;
                    break
                end
            end
        end
    end
end
descartadas = max(nuevas - 1, 0);
end
