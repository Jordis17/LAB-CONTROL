function [xk, Pk] = mil_kalman_paso(xk, Pk, y, iniciar, Ts, sa, sm)
%MIL_KALMAN_PASO Un paso del Kalman de velocidad constante de un eje (igual que kalman.py
% y que bop_mil_simular). iniciar = true en la primera medicion.
%#codegen
F = [1 Ts; 0 1];  H = [1 0];
Q = sa^2*[Ts^4/4 Ts^3/2; Ts^3/2 Ts^2];
R = sm^2;
if iniciar
    xk = [y; 0];
    Pk = [R 0; 0 1e4];
else
    xk = F*xk;
    Pk = F*Pk*F' + Q;
end
K = Pk*H'/(H*Pk*H' + R);
xk = xk + K*(y - H*xk);
Pk = (eye(2) - K*H)*Pk;
end
