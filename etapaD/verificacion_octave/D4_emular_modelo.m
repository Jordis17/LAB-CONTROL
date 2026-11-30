function R = emular(mil, mp, tipo, ideal, usar_aw)
% Emulacion en Octave del modelo de Simulink (misma cadena y mismo reloj)
h = 1/3000; N = round(mil.T_fin/h); nfr = round(mil.Ts/h); npwm = round(mil.T_pwm/h);
ofp = round(mil.off_pwm/h); nd = round(mil.tau_m/h);
s = [ifelse(ideal,0,mil.a0); 0; mil.x0; mil.v0];  % a ad q qd
hist = zeros(N+1,1); obj = s(1); held = obj;
I=0; nq=0; ub=zeros(mp.d,1); z=0; xk=zeros(2,1); Pk=zeros(2); ini=false;
K = []; 
for n = 0:N
  t = n*h;
  [th,~,~] = mec(s, obj, mp, ideal, mil); hist(n+1) = bop_medicion_x(s(3), th, mp);
  if mod(n, npwm) == ofp, obj = held; end   % PWM (no coincide con cuadros)
  if mod(n, nfr) == 0
    k = n/nfr;
    if n-nd >= 0, y = hist(n-nd+1); else, y = mil.xm0; end
    iz = find(mil.ruido(:,1) <= t, 1, 'last'); if isempty(iz), y = y + mil.ruido(1,2); else, y = y + mil.ruido(iz,2); end
    valido = t >= mil.tau_m; hab = t >= mil.t_hab;
    if valido, [xk,Pk] = mil_kalman_paso(xk,Pk,y,~ini,mp.Ts,mp.kal_sa,mp.kal_sm); ini = true; end
    if hab
      if strcmp(tipo,'PID')
        [thc, I, nq, u, sat] = bop_ley_control(xk(1), xk(2), mil.r, I, nq, mp.Kp, mp.Ki, mp.Kd, mp.Ts, mp.pid_th_lim, mp.pid_e_clip, mp.v_int, mp.Nq, usar_aw, ~ideal); Ie = I;
      else
        [thc, ub, z, u, sat] = bop_ley_lqr(xk(1), xk(2), mil.r, ub, z, mp.K, mp.Ts, mp.lqr_th_lim, mp.lqr_e_clip, usar_aw, ~ideal); Ie = -mp.K(end)*z;
      end
    else thc=0; u=0; sat=false; Ie=0; end
    if ideal, held = thc; else, tt=min(max(thc,mp.ik_rango(1)),mp.ik_rango(2)); held=min(max(mil_pp_eval(mp.ik_breaks,mp.ik_coefs,tt),mp.amin),mp.amax); end
    K(end+1,:) = [t xk(1) xk(2) thc u sat Ie];
  end
  if n == N, break; end
  f = @(ss) der(ss, obj, mp, ideal, mil);
  k1=f(s); k2=f(s+h/2*k1); k3=f(s+h/2*k2); k4=f(s+h*k3); s = s + h/6*(k1+2*k2+2*k3+k4);
  if ~ideal
    s(2) = min(max(s(2),-mil.wmax),mil.wmax);
    if s(1) > mil.amax, s(1)=mil.amax; elseif s(1) < mil.amin, s(1)=mil.amin; end
  end
  X(n+1) = s(3);
end
kk = round(K(:,1)/mil.Ts); sel = kk >= mil.k0;
R.k_t = K(sel,1)+mil.c_t; R.k_tcap = (kk(sel)-mil.k0)*mil.Ts; R.k_xh=K(sel,2); R.k_vh=K(sel,3);
R.k_th=K(sel,4); R.k_u=K(sel,5); R.k_sat=logical(K(sel,6)); R.k_I=K(sel,7); R.k_r = mil.r*ones(nnz(sel),1);
R.t = ((1:numel(X))*h)' + mil.c_t; R.x = X(:); R.cfg.t_espera = mil.t_espera; R.cfg.C.Ts = mil.Ts;
end
function v = ifelse(c,a,b), if c, v=a; else, v=b; end, end
function x = bop_medicion_x(q, th, mp), X = bop_medicion([q;0],[th;0],mp.P); x = X(1); end
function [th,thd,thdd,add] = mec(s,obj,mp,ideal,mil)
a=s(1); ad=s(2); add = mp.wn^2*(obj-a)-2*mp.wn*ad;
if ~ideal
  if (abs(ad)>=mp.wmax && sign(add)==sign(ad)) || (a>=mp.amax && add>0) || (a<=mp.amin && add<0), add=0; end
  [g0,g1,g2] = mil_pp_eval(mp.fk_breaks,mp.fk_coefs,min(max(a,mp.amin),mp.amax)); th=g0; thd=g1*ad; thdd=g2*ad^2+g1*add;
else th=a; thd=ad; thdd=add; end
th = th + mil.th_dist;
end
function ds = der(s,obj,mp,ideal,mil)
[th,thd,thdd,add] = mec(s,obj,mp,ideal,mil);
acc = bop_aceleracion([s(3);0],[s(4);0],[th;0],[thd;0],[thdd;0],mp.P);
ds = [s(2); add; s(4); acc(1)];
end
