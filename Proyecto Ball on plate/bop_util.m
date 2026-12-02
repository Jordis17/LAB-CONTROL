classdef bop_util
%BOP_UTIL  Funciones auxiliares compartidas por varias etapas.
%  Antes eran archivos .m sueltos en las carpetas funciones/ de cada etapa.
%  Se llaman como bop_util.<nombre>(...).

    methods (Static)

        function [th, atraso, coincide] = b3_alinear_telemetria(L)
        %B3_ALINEAR_TELEMETRIA Inclinacion pedida al plato en el instante de cada fila del log.
        %
        %   [th, atraso, coincide] = bop_util.b3_alinear_telemetria(L)
        %
        % th (n x 2, deg): ultima orden de inclinacion que la ESP32 mando al plato y
        % que la PC ya habia recibido al capturar la fila k (tel_thx, tel_thy,
        % retenida en las filas sin telemetria). La ESP32 manda la telemetria apenas
        % mueve el plato, asi que esa orden esta aplicada desde un poco antes de t(k);
        % la diferencia (y la respuesta del servo) la absorbe el retardo tau de B3.
        % Esta es la entrada fisica al plato, aunque la ESP32 haya trabajado con datos
        % atrasados (lo que paso en el log del 2026-11-09 12:06).
        %
        % atraso: diagnostico del atraso de los datos con los que trabajo la ESP32, en
        % cuadros: la mediana de (k - j) con x(j) = eco tel_x_rx(k), buscando hasta 40
        % filas atras, solo con la bola en movimiento (si esta quieta el eco coincide
        % con cualquier fila). coincide: fraccion de ecos encontrados.
        n = L.n;
        th = NaN(n, 2);
        ultimo = [NaN NaN];
        for k = 1:n
            if ~isnan(L.tel_thx(k)), ultimo = [L.tel_thx(k) L.tel_thy(k)]; end
            th(k,:) = ultimo;
        end
        lags = [];  nt = 0;
        for k = 2:n
            if isnan(L.tel_x_rx(k)) || isnan(L.vx(k)) || abs(L.vx(k)) < 80, continue; end
            nt = nt + 1;
            for s = 1:40
                j = k - s;
                if j < 1, break; end
                if abs(L.tel_x_rx(k) - L.x(j)) < 0.011, lags(end+1) = s; break; end %#ok<AGROW>
            end
        end
        if isempty(lags), atraso = NaN; else, atraso = median(lags); end
        coincide = numel(lags)/max(1, nt);
        end

        function x = b_corregir_inclinacion(Xm, th, P)
        %B_CORREGIR_INCLINACION Posicion sobre el plato a partir de la de la camara (un eje).
        %
        %   x = bop_util.b_corregir_inclinacion(Xm, th, P)
        %
        % Invierte, en un eje, el modelo de medicion de la Etapa A (bop_medicion):
        %   p1 = x cos(th) - h sin(th),  p3 = x sin(th) + h cos(th)
        %   Xm = p1 (H - rb) / (H - (p3 - h_sup))
        % Despejando x (forma cerrada):
        %   x = [Xm (H + h_sup - h cos th) + h sin th (H - rb)] / [cos th (H - rb) + Xm sin th]
        % th [rad] con signo (th > 0 levanta el lado +), Xm y x en mm.
        H = P.H_cam;  rb = P.r_bola;  h = P.h;  hs = P.h_sup;
        c = cos(th);  s = sin(th);
        x = (Xm.*(H + hs - h*c) + h*s.*(H - rb)) ./ (c.*(H - rb) + Xm.*s);   % th puede ser un vector
        end

        function th = bop_cinematica_directa(phi, P, modo, th0)
        %BOP_CINEMATICA_DIRECTA Inclinacion del plato para unos angulos de servo.
        %
        %   th = bop_util.bop_cinematica_directa(phi, P)              modo '3D'
        %   th = bop_util.bop_cinematica_directa(phi, P, 'plano')
        %   th = bop_util.bop_cinematica_directa(phi, P, modo, th0)   con valor inicial
        %
        % Resuelve bop_cinematica_inversa(th) = phi con Newton y jacobiano numerico.
        % Devuelve NaN si no converge.

        if nargin < 3 || isempty(modo)
            modo = '3D';
        end
        if nargin < 4 || isempty(th0)
            th0 = phi*0.343;            % solo valor inicial (pendiente aproximada en el neutro)
        end

        th = th0(:);
        tol = 1e-12;  e = 1e-7;
        for it = 1:50
            F = bop_cinematica_inversa(th, P, modo) - phi(:);
            if any(isnan(F))
                th = [NaN; NaN];
                return
            end
            if max(abs(F)) < tol
                return
            end
            Jn = zeros(2);
            for j = 1:2
                dth = zeros(2,1);  dth(j) = e;
                Jn(:,j) = (bop_cinematica_inversa(th+dth, P, modo) - ...
                           bop_cinematica_inversa(th-dth, P, modo))/(2*e);
            end
            th = th - Jn\F;
        end
        if max(abs(F)) > 1e-9
            th = [NaN; NaN];
        end
        end

        function E = bop_controlador_estado0(C)
        %BOP_CONTROLADOR_ESTADO0 Estado inicial del controlador de un eje.
        %   E = bop_util.bop_controlador_estado0()     PID (estrategia 1)
        %   E = bop_util.bop_controlador_estado0(C)    segun C.tipo ('PID' o 'LQR')
        E.I = 0;     % integrador [rad] (PID)
        E.nq = 0;    % cuadros seguidos con |v_hat| < v_int (PID)
        if nargin >= 1 && isfield(C, 'tipo') && strcmp(C.tipo, 'LQR')
            E.ub = zeros(C.d, 1);   % entradas ya mandadas [rad]: u[k-d] ... u[k-1]
            E.z  = 0;               % integral del error [mm s]
        end
        end

        function M = bop_metricas_error(t, y_ref, y_cmp, t_ini, t_fin)
        %BOP_METRICAS_ERROR Metricas de la diferencia y_cmp - y_ref en [t_ini, t_fin].
        %
        %   M.max_ref   max |y_ref|                    (escala de la senal)
        %   M.max_err   max |y_cmp - y_ref|
        %   M.rmse      raiz del error cuadratico medio
        %   M.sesgo     media de (y_cmp - y_ref)
        %   M.rel_pct   100*max_err/max_ref
        %
        % Convencion del proyecto: y_ref = modelo NO lineal, y_cmp = modelo lineal,
        % asi que el error es (lineal - no lineal).

        sel = t >= t_ini & t <= t_fin;
        e = y_cmp(sel) - y_ref(sel);
        M.max_ref = max(abs(y_ref(sel)));
        M.max_err = max(abs(e));
        M.rmse    = sqrt(mean(e.^2));
        M.sesgo   = mean(e);
        if M.max_ref > 0
            M.rel_pct = 100*M.max_err/M.max_ref;
        else
            M.rel_pct = NaN;
        end
        end

        function M = bop_modelo_lqr(P, tau_d)
        %BOP_MODELO_LQR Modelo discreto de diseno del LQR para UN eje.
        %
        %   M = bop_util.bop_modelo_lqr(P, tau_d)
        %
        % Planta de diseno: doble integrador xdd = -c*g*th (sin los ceros de la Etapa A,
        % igual que el diseno del PID), con un retardo de entrada tau_d que representa
        % el retardo del lazo y el atraso del servo. Discretizacion ZOH exacta con
        % retardo fraccionario (bop_discretizar, Astrom y Wittenmark).
        %
        % Estado aumentado (n = 2 + d + 1):
        %   s = [ e ; v ; u[k-d] ; ... ; u[k-1] ; z ]
        %   e = x - r [mm], v [mm/s], u [rad] entradas ya enviadas (las conoce el
        %   controlador), z [mm s] integral del error:  z[k+1] = z[k] + Ts*e[k].
        % Con referencia constante, e cumple la misma dinamica que x.

        c = P.c_rod;  g = P.g;  Ts = P.Ts;
        Dm = bop_util.bop_discretizar([0 1; 0 0], [0; -c*g], [1 0], 0, Ts, tau_d);
        n = size(Dm.A,1);                       % 2 + d
        A = zeros(n+1);  B = zeros(n+1,1);
        A(1:n,1:n) = Dm.A;  B(1:n) = Dm.B;
        A(n+1,1) = Ts;  A(n+1,n+1) = 1;         % integrador del error
        M.A = A;  M.B = B;  M.d = Dm.d;  M.n = n + 1;  M.tau_d = tau_d;  M.Ts = Ts;
        M.estados = [{'e_mm','v_mm_s'}, arrayfun(@(i) sprintf('u_k-%d_rad', Dm.d - i + 1), 1:Dm.d, 'UniformOutput', false), {'z_mm_s'}];
        end

        function E = bop_terminos_error(R, P, L)
        %BOP_TERMINOS_ERROR Descompone el error de aceleracion del modelo lineal (eje X).
        %
        %   E = bop_util.bop_terminos_error(R, P, L)     R de bop_simular_triplete
        %
        % Sobre la trayectoria del modelo NO lineal se evalua
        %   e_total   = xdd_no_lineal - xdd_lineal,  xdd_lineal = c*(-g*thx + h_ef*thxdd)
        % y se separa en
        %   e_sen     = c*g*(thx - sin(thx)*cos(thy))   (aproximacion del seno)
        %   e_centrif = c*x*thxd^2                      (fuerza centrifuga)
        %   e_resto   = e_total - e_sen - e_centrif     (terminos de acople entre ejes)
        % Cada uno tambien como inclinacion equivalente th_eq = max|e|/(c*g) [deg].
        %
        % Es un error "instantaneo" del modelo: no se acumula como el error de
        % posicion en lazo abierto, asi que dice cuanto se equivoca el modelo lineal
        % en cada instante, que es lo que vera un controlador en lazo cerrado.

        n = numel(R.t);
        E.total = zeros(n,1);
        for i = 1:n
            a = bop_aceleracion([R.x_nl(i); R.y_nl(i)], [R.xd_nl(i); R.yd_nl(i)], ...
                [R.thx(i); R.thy(i)], [R.thxd(i); R.thyd(i)], [R.thxdd(i); R.thydd(i)], P);
            E.total(i) = a(1) - P.c_rod*(-P.g*R.thx(i) + L.h_ef*R.thxdd(i));
        end
        E.sen     = P.c_rod*P.g*(R.thx - sin(R.thx).*cos(R.thy));
        E.centrif = P.c_rod*R.x_nl.*R.thxd.^2;
        E.resto   = E.total - E.sen - E.centrif;

        aeq = @(e) rad2deg(max(abs(e))/(P.c_rod*P.g));
        E.max_total = max(abs(E.total));    E.th_eq_total_deg = aeq(E.total);
        E.max_sen   = max(abs(E.sen));      E.th_eq_sen_deg   = aeq(E.sen);
        E.max_cf    = max(abs(E.centrif));  E.th_eq_cf_deg    = aeq(E.centrif);
        E.max_resto = max(abs(E.resto));    E.th_eq_resto_deg = aeq(E.resto);
        end

        function g_pil_reiniciar(sp)
        % Reinicia las dos instancias del controlador en la ESP32 (Controller_BoP_ESP32_initialize).
        flush(sp);
        write(sp, uint8([165 'R' 'R']), 'uint8');
        r = read(sp, 7, 'uint8');
        if numel(r) ~= 7 || r(1) ~= 90 || r(2) ~= 'R'
            error('G:PIL', 'Respuesta inesperada al reinicio: %s', mat2str(r));
        end
        end

        function guardar_caso(dirRes, nombre, R)
        %GUARDAR_CASO Serie por cuadro de un caso MIL (dos ejes) en D_caso_<nombre>.csv.
        % x_plato se interpola del registro continuo a los instantes de captura.
        xp = interp1(R.t, R.x, R.k_tcap);
        thp = interp1(R.t, R.th, R.k_tcap);
        bop_util.escribir_csv(fullfile(dirRes, ['D_caso_' nombre '.csv']), ...
            {'t_cap_s','t_calc_s','r_x_mm','r_y_mm','y_x_mm','y_y_mm','xh_x_mm','xh_y_mm', ...
             'vh_x_mm_s','vh_y_mm_s','thcmd_x_deg','thcmd_y_deg','u_x_deg','u_y_deg', ...
             'sat_x','sat_y','I_x_deg','I_y_deg','x_plato_mm','y_plato_mm','thx_plato_deg','thy_plato_deg'}, ...
            [R.k_tcap R.k_t R.k_r R.k_y R.k_xh R.k_vh rad2deg(R.k_th) rad2deg(R.k_u) ...
             double(R.k_sat) rad2deg(R.k_I) xp rad2deg(thp)]);
        end

        function imprimir_corto(M)
        fprintf('tr = %.2f s, ts = %.2f s, Mp = %.1f %%, ess = %.2f mm, th en [%.1f, %.1f] deg\n', ...
            M.tr, M.ts, M.Mp, M.ess, M.th_min_deg, M.th_max_deg);
        end

        function imprimir_requisitos(M, Rq)
        %IMPRIMIR_REQUISITOS Metricas del ensayo de requisitos y verificacion explicita.
        bop_util.imprimir_metricas_D(M);
        fprintf('  Verificacion de requisitos:\n');
        fprintf('    R1 ts  = %5.2f s   <= %.1f s   -> %s\n', M.ts, Rq.ts_max_s, bop_util.sino(M.cumple.ts));
        fprintf('    R2 Mp  = %5.1f %%   <= %.0f %%    -> %s\n', M.Mp, Rq.Mp_max_pct, bop_util.sino(M.cumple.Mp));
        fprintf('    R3 ess = %5.2f mm  <= %.1f mm  -> %s\n', M.ess, Rq.ess_max_mm, bop_util.sino(M.cumple.ess));
        fprintf('    R4 max|x| (plato) = %5.1f mm <= %.0f mm -> %s\n', M.max_abs_x_plato, Rq.x_lim_mm, bop_util.sino(M.cumple.pared));
        end

        function imprimir_metricas_D(M)
        %IMPRIMIR_METRICAS_D Resumen de bop_metricas_respuesta.
        fprintf('    x0 = %.1f mm, r = %.1f mm: tr = %.2f s, ts = %.2f s, Mp = %.1f %%, ess = %.2f mm\n', ...
            M.x0, M.r, M.tr, M.ts, M.Mp, M.ess);
        fprintf('    max|x_hat| = %.1f mm, max|x| plato = %.1f mm, th_cmd en [%.2f, %.2f] deg, saturado %.1f %% (%.2f s), std th en reposo %.3f deg\n', ...
            M.max_abs_xhat, M.max_abs_x_plato, M.th_min_deg, M.th_max_deg, M.pct_saturado, M.t_saturado, M.std_th_ss_deg);
        end

        function s = limpiar(s)
        %LIMPIAR Nombre de caso apto para archivo/campo.
        s = regexprep(s, '[^A-Za-z0-9]+', '_');
        s = regexprep(s, '_+$', '');
        end

        function pend = pendiente_servo_plato(P)
        %PENDIENTE_SERVO_PLATO dth/dphi del mecanismo en el neutro (eje X) [rad/rad].
        e = 1e-6;
        thp = bop_util.bop_cinematica_directa([ e; 0], P);
        thm = bop_util.bop_cinematica_directa([-e; 0], P);
        pend = (thp(1) - thm(1))/(2*e);
        end

        function Rn = recortar(R, t_fin)
        %RECORTAR Registro MIL truncado en t_fin (para medir un tramo de un ensayo).
        Rn = R;
        sel = R.k_tcap < t_fin - 1e-9;
        for c = {'k_t','k_tcap','k_y','k_xh','k_vh','k_r','k_th','k_u','k_sat','k_I'}
            Rn.(c{1}) = R.(c{1})(sel,:);
        end
        selc = R.t < t_fin;
        Rn.t = R.t(selc);  Rn.x = R.x(selc,:);  Rn.th = R.th(selc,:);  Rn.a = R.a(selc,:);
        end

        function cfg = setP(cfg, campo, valor)
        %SETP Copia de una configuracion MIL con un parametro de la planta cambiado.
        cfg.P = bop_util.bop_param_con(cfg.P, campo, valor);
        end

        function cfg = setc(cfg, campo, valor)
        %SETC Copia de una configuracion MIL con un campo cambiado.
        cfg.(campo) = valor;
        end

        function t_rec = tiempo_recuperacion(R, eje, banda)
        %TIEMPO_RECUPERACION Instante (desde t_espera) desde el cual |x_hat| < banda para siempre.
        x = R.k_xh(:,eje);  t = R.k_tcap;
        sel = t >= R.cfg.t_espera - 1e-9;  x = x(sel);  t = t(sel) - R.cfg.t_espera;
        fuera = find(abs(x) >= banda, 1, 'last');
        if isempty(fuera), t_rec = 0;
        elseif fuera == numel(t), t_rec = NaN;
        else, t_rec = t(fuera+1);
        end
        end

        function S = bop_lazo_lineal(P, L, C, tau, w)
        %BOP_LAZO_LINEAL Lazo lineal discreto de un eje: respuesta en frecuencia,
        % margenes y polos de lazo cerrado.
        %
        %   S = bop_util.bop_lazo_lineal(P, L, C, tau, w)
        %
        %   P, L   parametros y modelo lineal de la Etapa A
        %   C      controlador (Kp, Ki, Kd, Ts, Kf = ganancia del Kalman)
        %   tau    retardo total del lazo [s] (> 0)
        %   w      frecuencias [rad/s] (opcional)
        %
        % Cadena (todo a Ts):  th -> planta ZOH con retardo -> Xm -> Kalman
        %   -> (x_hat, v_hat) -> controlador lineal (sin saturacion ni recorte)
        %   th = Kp*x_hat + Ki*Ts/(z-1)*x_hat + Kd*v_hat
        % Ganancia de lazo (abierto en la entrada de la planta, realimentacion
        % negativa): Lz = -Pz*Cz, porque la planta tiene ganancia negativa y el
        % controlador ganancias positivas.

        if nargin < 5 || isempty(w)
            w = logspace(-1, log10(0.999*pi/C.Ts), 4000);
        end
        Ts = C.Ts;
        Dm = bop_util.bop_discretizar(L.A, L.B, L.C(2,:), L.D(2), Ts, tau);
        F  = [1 Ts; 0 1];  H = [1 0];
        Af = (eye(2) - C.Kf*H)*F;            % x_hat[k] = Af*x_hat[k-1] + Kf*y[k]
        n  = size(Dm.A,1);

        Lz = zeros(size(w));  Pz = Lz;  Cz = Lz;
        for i = 1:numel(w)
            z = exp(1j*w(i)*Ts);
            Pz(i) = Dm.C*((z*eye(n) - Dm.A)\Dm.B) + Dm.D;
            X = (eye(2) - Af/z)\C.Kf;        % [x_hat; v_hat] / y
            Cz(i) = C.Kp*X(1) + C.Ki*Ts/(z - 1)*X(1) + C.Kd*X(2);
            Lz(i) = -Pz(i)*Cz(i);
        end
        S.w = w(:);  S.L = Lz(:);  S.P = Pz(:);  S.C = Cz(:);
        S.mag_dB = 20*log10(abs(S.L));
        S.fase_deg = rad2deg(unwrap(angle(S.L)));

        % Cruce de ganancia (el de mayor frecuencia) y margen de fase
        m = abs(S.L);
        ic = find(diff(sign(m - 1)) ~= 0);
        if isempty(ic)
            S.wc = NaN;  S.PM = NaN;
        else
            k = ic(end);
            S.wc = interp1(log(m(k:k+1)), w(k:k+1), 0);
            Lc = interp1(w(k:k+1), S.L(k:k+1), S.wc);
            S.PM = mod(rad2deg(angle(Lc)) + 180 + 180, 360) - 180;
        end
        S.margen_retardo = deg2rad(S.PM)/S.wc;          % [s] retardo adicional tolerable

        % Cruces de fase (-180): Im(L) cambia de signo con Re(L) < 0
        ip = find(diff(sign(imag(S.L))) ~= 0 & real(S.L(1:end-1)) < 0);
        S.GM_sup_dB = Inf;  S.GM_inf_dB = -Inf;  S.w180 = [];
        for k = ip(:)'
            wk = interp1(imag(S.L(k:k+1)), w(k:k+1), 0);
            Lk = interp1(w(k:k+1), S.L(k:k+1), wk);
            S.w180(end+1) = wk;
            g = -20*log10(abs(Lk));
            if wk > S.wc
                S.GM_sup_dB = min(S.GM_sup_dB, g);      % cuanto puede SUBIR la ganancia
            else
                S.GM_inf_dB = max(S.GM_inf_dB, g);      % cuanto puede BAJAR (valor negativo)
            end
        end

        % Polos de lazo cerrado (estado: planta aumentada, x_hat anterior, integrador)
        Kc = [C.Kp C.Kd];
        Acl = [Dm.A + Dm.B*Kc*C.Kf*Dm.C,        Dm.B*Kc*Af,        Dm.B;
               C.Kf*Dm.C,                         Af,                zeros(2,1);
               C.Ki*Ts*[1 0]*C.Kf*Dm.C,           C.Ki*Ts*[1 0]*Af,  1];
        S.polos_lc = eig(Acl);
        S.radio_max = max(abs(S.polos_lc));
        S.estable = S.radio_max < 1;
        end

        function Pn = bop_param_con(P, campo, valor)
        %BOP_PARAM_CON Copia de P con un parametro cambiado y sus derivados actualizados.
        %   Pn = bop_util.bop_param_con(P, 'c_rod', 0.685)
        %   Pn = bop_util.bop_param_con(P, 'h_sup', 40)
        %   Pn = bop_util.bop_param_con(P, 'omega_srv', deg2rad(60)/0.08)
        Pn = P;
        Pn.(campo) = valor;
        switch campo
            case 'c_rod'
                Pn.k_inercia = 1/valor - 1;
            case 'h_sup'
                Pn.h = valor + P.r_bola;
        end
        end

        function v = rmse_v(e)
        %RMSE_V Raiz del error cuadratico medio de un vector.
        v = sqrt(mean(e(:).^2));
        end

        function s = sino(b)
        if b, s = 'CUMPLE'; else, s = 'NO CUMPLE'; end
        end

        function Dm = bop_discretizar(A, B, C, D, Ts, tau)
        %BOP_DISCRETIZAR Discretizacion ZOH exacta con retardo de entrada tau >= 0.
        %
        %   Dm = bop_util.bop_discretizar(A, B, C, D, Ts, tau)
        %
        % Sistema continuo  xdot = A x + B u(t - tau),  y = C x + D u(t - tau),
        % con u constante por tramos de largo Ts (ZOH). Una sola entrada.
        %
        % Con tau = (d-1)*Ts + tau1, 0 < tau1 <= Ts (Astrom y Wittenmark):
        %   x[k+1] = Phi x[k] + G1 u[k-d] + G0 u[k-d+1]
        %   y[k]   = C x[k] + D u[k-d]
        % El estado aumentado guarda las d entradas pasadas:
        %   z = [x; u[k-d]; u[k-d+1]; ... ; u[k-1]].
        % Con tau = 0 no se agregan estados.
        %
        % No usa Control System Toolbox (asi corre igual en cualquier instalacion).

        n = size(A,1);

        expAB = @(t) expm([A B; zeros(1,n+1)]*t);   % [e^{At}, int_0^t e^{As} ds B]

        M = expAB(Ts);
        Phi = M(1:n,1:n);

        if tau <= 0
            Dm.A = Phi;  Dm.B = M(1:n,n+1);  Dm.C = C;  Dm.D = D;
            Dm.d = 0;  Dm.tau1 = 0;  Dm.Ts = Ts;  Dm.tau = 0;
            return
        end

        d = ceil(tau/Ts - 1e-12);
        tau1 = tau - (d-1)*Ts;                      % 0 < tau1 <= Ts

        M0 = expAB(Ts - tau1);
        G0 = M0(1:n,n+1);                           % int_0^{Ts-tau1} e^{As} ds B
        M1 = expAB(tau1);
        G1 = M0(1:n,1:n)*M1(1:n,n+1);               % e^{A(Ts-tau1)} int_0^{tau1} e^{As} ds B

        ny = size(C,1);
        N = n + d;
        Ad = zeros(N);  Bd = zeros(N,1);
        Ad(1:n,1:n) = Phi;
        Ad(1:n,n+1) = G1;                           % u[k-d]
        if d >= 2
            Ad(1:n,n+2) = G0;                       % u[k-d+1]
        else
            Bd(1:n) = G0;                           % con d = 1, u[k-d+1] = u[k]
        end
        % registro de desplazamiento de las entradas pasadas
        for i = 1:d-1
            Ad(n+i, n+i+1) = 1;
        end
        Bd(n+d) = 1;                                % la ultima posicion recibe u[k]

        Cd = zeros(ny,N);
        Cd(:,1:n) = C;
        Cd(:,n+1) = D;                              % y[k] usa u[k-d]
        Dd = zeros(ny,1);

        Dm.A = Ad;  Dm.B = Bd;  Dm.C = Cd;  Dm.D = Dd;
        Dm.d = d;  Dm.tau1 = tau1;  Dm.Ts = Ts;  Dm.tau = tau;
        end

        function M = bop_metricas_respuesta(R, eje, Rq, t_ini)
        %BOP_METRICAS_RESPUESTA Metricas de un ensayo con las definiciones de C0_requisitos_BoP.
        %
        %   M = bop_util.bop_metricas_respuesta(R, eje, Rq)          ensayo desde t_espera
        %   M = bop_util.bop_metricas_respuesta(R, eje, Rq, t_ini)   ensayo que empieza en t_ini
        %
        % Senal: x_hat del Kalman en los instantes de captura (R.k_tcap, R.k_xh).
        % x0 = promedio de x_hat en los 0,3 s previos a t_ini (o el primer cuadro si
        % no hay); r = referencia en el ultimo cuadro. Tiempos medidos desde t_ini.
        % Si |r - x0| < 5 mm (ensayo de perturbacion) tr, ts y Mp quedan en NaN.

        if nargin < 4, t_ini = R.cfg.t_espera; end
        t_all = R.k_tcap;  x_all = R.k_xh(:,eje);
        previo = t_all < t_ini - 1e-9 & t_all >= t_ini - 0.3 - 1e-9;
        sel = t_all >= t_ini - 1e-9;
        t = t_all(sel) - t_ini;  x = x_all(sel);  r_all = R.k_r(sel,eje);
        r = r_all(end);
        if any(previo), x0 = mean(x_all(previo)); else, x0 = x(1); end
        D = r - x0;
        M.x0 = x0;  M.r = r;  M.D = D;

        % tr (10 - 90 %)
        if abs(D) >= 5     % con un cambio de referencia menor a 5 mm, tr/ts/Mp no se definen
            p = (x - x0)/D;
            i10 = find(p >= 0.1, 1, 'first');  i90 = find(p >= 0.9, 1, 'first');
            if isempty(i10) || isempty(i90), M.tr = NaN; else, M.tr = t(i90) - t(i10); end
            banda = Rq.banda_frac*abs(D);
            fuera = find(abs(x - r) > banda, 1, 'last');
            if isempty(fuera), M.ts = 0;
            elseif fuera == numel(t), M.ts = NaN;      % nunca entra en la banda
            else, M.ts = t(fuera + 1);
            end
            M.Mp = max(0, max((x - r)*sign(D)))/abs(D)*100;
            M.banda = banda;
        else
            M.tr = NaN;  M.ts = NaN;  M.Mp = NaN;  M.banda = NaN;
        end
        ult = t >= t(end) - Rq.ventana_ess_s;
        M.ess = abs(mean(x(ult) - r));
        M.max_abs_xhat = max(abs(x));

        % Del modelo (no medible en el experimento)
        selc = R.t >= t_ini - 1e-9;
        M.max_abs_x_plato = max(abs(R.x(selc,eje)));
        M.toca_pared = M.max_abs_x_plato > Rq.x_lim_mm;

        % Accion de control
        thc = R.k_th(sel,eje);
        M.th_min_deg = rad2deg(min(thc));  M.th_max_deg = rad2deg(max(thc));
        M.pct_saturado = 100*mean(R.k_sat(sel,eje));
        M.t_saturado = sum(R.k_sat(sel,eje))*R.cfg.C.Ts;
        ss = t >= t(end) - Rq.ventana_ess_s;
        M.std_th_ss_deg = rad2deg(std(thc(ss)));

        M.cumple = struct('ts', M.ts <= Rq.ts_max_s, 'Mp', M.Mp <= Rq.Mp_max_pct, ...
            'ess', M.ess <= Rq.ess_max_mm, 'pared', ~M.toca_pared);
        end

        function s = pasa_falla(b)
        %PASA_FALLA 'PASS' o 'FAIL' segun un criterio logico.
        if b, s = 'PASS'; else, s = 'FAIL'; end
        end

        function cfg = bop_mil_config(P, C)
        %BOP_MIL_CONFIG Configuracion nominal de una simulacion MIL (ver bop_mil_simular).
        %
        %   cfg = bop_util.bop_mil_config(P, C)   y luego se cambian los campos del caso.
        %
        % Todos los casos de la Etapa D parten de aqui, asi que comparten planta,
        % Ts, retardo, configuracion numerica y condiciones, salvo lo que el caso
        % cambia a proposito.

        cfg.P = P;                      % parametros de la planta (A0_parametros_BoP)
        cfg.C = C;                      % controlador (C1_controlador.mat)
        cfg.planta = 'no_lineal';       % 'no_lineal' (Etapa A) o 'lineal'
        cfg.actuador_tipo = 'medido';   % 'medido' (tabla del prototipo), 'medido_ik_lineal' o 'diseno'
        cfg.actuador_ideal = false;     % true: sin saturaciones ni limite de velocidad
                                        %       (el plato sigue la dinamica del servo sin limites)
        cfg.saturar = true;             % saturacion de th_cmd en el controlador (+-C.th_lim)
        cfg.usar_aw = true;             % clamping del integrador
        cfg.omega_n_servo = 50;         % [rad/s] dinamica del servo, 2o orden critico. SUPUESTO
                                        % (la hoja de datos solo da la velocidad maxima)
        cfg.retardo = P.retardo;        % retardo total [s]; la parte de medicion es retardo - T_pwm/2
        cfg.sigma_ruido = 1.0;          % ruido de la camara [mm] (marcador de config.py, PENDIENTE medir)
        cfg.semilla = 1;                % semilla del ruido (misma en todos los casos)
        cfg.x0 = [0; 0];                % posicion inicial de la bola [mm]
        cfg.v0 = [0; 0];                % velocidad inicial de la bola [mm/s] (empujon)
        cfg.t_espera = 0.5;             % [s] controlador apagado (plato horizontal) al inicio;
                                        %     el Kalman ya corre. El ensayo empieza en t_espera.
        cfg.r  = @(t) [0; 0];           % referencia [mm] en funcion del tiempo
        cfg.th_dist = [0; 0];           % desnivel del plato [rad] (perturbacion de entrada)
        cfg.T_fin = 6;                  % [s]
        cfg.N_sub = 33;                 % pasos de integracion por periodo de muestreo (dt = Ts/33)
        cfg.kalman_sigma_a = 1500;      % PROCESS_ACCEL_STD de config.py [mm/s^2]
        cfg.kalman_sigma_m = 1.0;       % MEAS_NOISE_STD_MM de config.py [mm]
        end

        function escribir_csv(archivo, encabezados, datos)
        %ESCRIBIR_CSV CSV con encabezado, separador coma y punto decimal.
        %
        %   bop_util.escribir_csv(archivo, {'t_s','x_mm'}, [t x])
        %
        % Se usa en lugar de writetable para que el formato sea identico en
        % cualquier version de MATLAB (y para no depender de tablas).

        if numel(encabezados) ~= size(datos,2)
            error('escribir_csv: %d encabezados para %d columnas.', ...
                numel(encabezados), size(datos,2));
        end
        fid = fopen(archivo, 'w');
        if fid < 0
            error('escribir_csv: no se pudo abrir %s', archivo);
        end
        limpieza = onCleanup(@() fclose(fid));
        fprintf(fid, '%s', encabezados{1});
        fprintf(fid, ',%s', encabezados{2:end});
        fprintf(fid, '\n');
        fmt = [repmat('%.10g,', 1, size(datos,2)-1) '%.10g\n'];
        fprintf(fid, fmt, datos.');
        end

    end
end
