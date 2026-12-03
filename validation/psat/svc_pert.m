function svc_pert(t)
%SVC_PERT PSAT perturbation function: steps the SVC voltage reference by -0.1 pu from 10 s to 14 s.
% PSAT calls it at every time step (fm_int.m). SVclass/gcall.m holds the algebraic vref to Svc.con(:,8),
% which SVclass/setx0.m has overwritten with the value computed from the power flow; that value is
% captured at the first call, so a repeated step does not add up.
global Svc svcPertBase
if isempty(svcPertBase)
    svcPertBase = Svc.con(1, 8);
end
on = double(t >= 10 - 1e-9 && t < 14 - 1e-9);
c = Svc.con;
c(1, 8) = svcPertBase - 0.1*on;
Svc.con = c;
end
