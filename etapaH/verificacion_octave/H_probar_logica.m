% Prueba en Octave de la logica de BoP_Implementation (sin Simulink ni hardware).
carpeta = fileparts(mfilename('fullpath'));
addpath(fullfile(fileparts(carpeta), 'funciones'));
H = h_param();
% 1. Recepcion: bytes armados en Python (dos tramas buenas, basura, una con checksum malo, una sin bola)
fid = fopen(getenv('RXBIN'), 'r'); bytes = uint8(fread(fid, Inf, 'uint8')); fclose(fid);
buf = zeros(20,1,'uint8'); nbuf = 0; malas = 0;
trozos = {1:7, 8:30, 31:numel(bytes)};
for k = 1:numel(trozos)
  rx = zeros(512,1,'uint8'); n = numel(trozos{k}); rx(1:n) = bytes(trozos{k});
  [buf, nbuf, malas, hay, trama, desc] = h_rx_paso(buf, nbuf, malas, rx, int32(n));
  if hay
    [estado, v] = h_trama_decodificar(trama);
    printf('trozo %d: trama estado %d v = [%g %g %g %g], descartadas %d, malas %d\n', k, estado, v, desc, malas);
  else
    printf('trozo %d: sin trama completa (malas %d)\n', k, malas);
  end
end
% 2. Actuacion: pulso con th = 0 en reposo (debe ser el del firmware con trim)
[th_out, c, us] = h_actuacion_paso([0;0], 0, [0;0], true, false, H);
printf('th = 0: us = [%.2f %.2f]\n', us);
[th_out, c, us] = h_actuacion_paso([0;0], 0, deg2rad([9;-9]), true, false, H);
printf('pide [9 -9] deg desde 0: th_out = [%g %g] (slew 6)\n', th_out);
% 3. Supervisor: armar (boton), 40 tramas con bola, ver habilitacion y ensayo
S = h_supervisor_estado0();
for i = 1:3, [S, sal] = h_supervisor_paso(S, false, 1, [0;0;0;0], true, H); end   % presiona
[S, sal] = h_supervisor_paso(S, false, 1, [0;0;0;0], false, H);
printf('modo tras 1 pulsacion: %d\n', S.modo);
habs = [];
for i = 1:5
  [S, sal] = h_supervisor_paso(S, true, 1, [1;2;0;0], false, H); habs(end+1) = sal.hab;
  for j = 1:9, [S, sal] = h_supervisor_paso(S, false, 1, [1;2;0;0], false, H); end
end
printf('hab en 5 tramas: %s (la primera reinicia)\n', mat2str(habs));
[S, sal] = h_supervisor_paso(S, true, 1, [80;2;0;0], false, H);
printf('salto de 79 mm: ejecutar %d ignorado %d\n', sal.ejecutar, sal.ignorado);
for j = 1:61, [S, sal] = h_supervisor_paso(S, false, 1, [1;2;0;0], false, H); end
printf('61 pasos sin tramas: sin_tramas %d\n', sal.sin_tramas);
% ensayo: pasar a modo 3
for i = 1:100, [S, sal] = h_supervisor_paso(S, false, 1, [0;0;0;0], false, H); end
[S, sal] = h_supervisor_paso(S, false, 1, [0;0;0;0], true, H);
[S, sal] = h_supervisor_paso(S, false, 1, [0;0;0;0], false, H);
printf('modo tras 2a pulsacion: %d\n', S.modo);
R = [];
for i = 1:31*30
  [S, sal] = h_supervisor_paso(S, true, 1, [0;0;0;0], false, H);
  R(end+1,:) = [i/30 sal.r' sal.fase sal.modo];
end
for t = [1 6 10 14 18 23 27 30.5]
  i = find(R(:,1) >= t, 1); printf('  t = %4.1f s: r = [%g %g], fase %d, modo %d\n', R(i,:));
end
% 4. Telemetria
b = h_telemetria_paquete(3, 1 + 4 + 16*2, 1234, 56789, [1 -2 3 -4 0.5 -0.25 40 0 12.5], 2, 7, 0);
fid = fopen(getenv('TELBIN'), 'w'); fwrite(fid, b, 'uint8'); fclose(fid);
printf('telemetria: %d bytes\n', numel(b));
