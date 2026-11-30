function [v, d1, d2] = mil_pp_eval(breaks, coefs, x)
%MIL_PP_EVAL Valor y dos derivadas de un polinomio cubico por tramos (como ppval).
%   breaks (1 x n+1), coefs (n x 4) de unmkpp; x escalar.
%   Mismo tramo que elige ppval: el ultimo con breaks(i) <= x (el primero si
%   x < breaks(1)). Lo usan los bloques del actuador de los modelos MIL.
%#codegen
n = numel(breaks) - 1;
i = 1;
for j = 2:n
    if x >= breaks(j)
        i = j;
    end
end
dx = x - breaks(i);
c1 = coefs(i,1);  c2 = coefs(i,2);  c3 = coefs(i,3);  c4 = coefs(i,4);
v  = ((c1*dx + c2)*dx + c3)*dx + c4;
d1 = (3*c1*dx + 2*c2)*dx + c3;
d2 = 6*c1*dx + 2*c2;
end
