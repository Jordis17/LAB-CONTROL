function b = h_telemetria_paquete(modo, banderas, n_tramas, ms, f9, descartadas, malas, loop_us)
%H_TELEMETRIA_PAQUETE Respuesta de 57 bytes por trama (formato 0xBC que lee main_vision.py).
%   f9 = [th_out X, th_out Y, th_ley X, th_ley Y, I X, I Y, r X, r Y, x recibido]
%   (deg, deg, mm, mm). XOR de los bytes 2..55 en el 56 y 0x66 al final.
%#codegen
b = zeros(57, 1, 'uint8');
b(1) = uint8(188);
b(2) = uint8(modo);
b(3) = uint8(banderas);
b(4:7) = typecast(uint32(n_tramas), 'uint8');
b(8:11) = typecast(uint32(ms), 'uint8');
b(12:47) = typecast(single(f9(:)'), 'uint8');
b(48:49) = typecast(uint16(min(descartadas, 65535)), 'uint8');
b(50:51) = typecast(uint16(mod(malas, 65536)), 'uint8');
b(52:55) = typecast(uint32(loop_us), 'uint8');
x = uint8(0);
for i = 2:55
    x = bitxor(x, b(i));
end
b(56) = x;
b(57) = uint8(102);
end
