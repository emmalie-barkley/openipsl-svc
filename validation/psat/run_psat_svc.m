function out = run_psat_svc(caseFile, psatRoot, outDir)
%RUN_PSAT_SVC PSAT reference for one SVC SMIB case: power flow, time domain and small-signal analysis.
%
%   OUT = RUN_PSAT_SVC(CASEFILE, PSATROOT, OUTDIR) copies CASEFILE (svc1_smib_mdl.m or svc2_smib_mdl.m)
%   and svc_pert.m into OUTDIR, runs PSAT's power flow at 50 Hz and 100 MVA, the time-domain simulation
%   to 20 s with a fixed 1 ms step and the reference step of svc_pert.m, and the small-signal analysis
%   at the power flow (state matrix As = Fx - Fy*inv(Gy)*Gx, fm_eigen). It writes:
%     <case>_td.csv    time, SHUNT voltage, SVC reactive power and susceptance, the SVC's states,
%                      machine speed and angle
%     <case>_eig.csv   real and imaginary parts of the eigenvalues
%     <case>_As.csv    the state matrix, with the state names in <case>_states.txt
%
%   Runs in MATLAB and in GNU Octave (with PSAT's psat-oct build as PSATROOT).

if ~exist(outDir, 'dir'), mkdir(outDir); end
outDir = cd(cd(outDir));
here = fileparts(mfilename('fullpath'));
[~, stem, ext] = fileparts(caseFile);
copyfile(caseFile, fullfile(outDir, [stem ext]));
copyfile(fullfile(here, 'svc_pert.m'), fullfile(outDir, 'svc_pert.m'));

global Bus DAE Settings Varout Syn Svc clpsat SSSA Varname svcPertBase %#ok<GVMIS,NUSED>
back = pwd;
cleanup = onCleanup(@() cd(back));
addpath(psatRoot);
addpath(fullfile(psatRoot, 'filters'));
cd(psatRoot);
initpsat;
cd(outDir);
if exist(fullfile(outDir, 'fm_call.m'), 'file') ~= 2
    fid = fopen(fullfile(outDir, 'fm_call.m'), 'w');
    fprintf(fid, '%% placeholder, overwritten by PSAT\n');
    fclose(fid);
end
rehash;

clpsat.readfile = 1;
runpsat([stem ext], 'data');
Settings.freq = 50;
Settings.mva = 100;
Settings.lftol = 1e-10;
Settings.showlf = 0;

% ------------------------------------------------------------------ power flow and small-signal
clpsat.pq2z = 1;
runpsat('pf');
out.V0 = DAE.y(Bus.v);
out.A0 = DAE.y(Bus.a);
% PQ loads as constant impedances, as in PSAT's time-domain run with faults and breakers and as the
% Modelica test (VoltageDependent load with exponents 2); without this the small-signal analysis keeps
% them constant power and the modes move by about 0.1 %.
Settings.pq2z = 1;
SSSA.matrix = 4;
SSSA.method = 1;
SSSA.map = 1;
runpsat('sssa');
out.eigs = SSSA.eigs;
As = full(DAE.Fx - DAE.Fy*(DAE.Gy\DAE.Gx));
out.As = As;
names = Varname.uvars(1:DAE.n);
dlmwrite(fullfile(outDir, [stem '_As.csv']), As, 'precision', '%.12g');
fid = fopen(fullfile(outDir, [stem '_states.txt']), 'w');
for k = 1:numel(names), fprintf(fid, '%s\n', names{k}); end
fclose(fid);
fid = fopen(fullfile(outDir, [stem '_eig.csv']), 'w');
fprintf(fid, 're,im\n');
fprintf(fid, '%.12g,%.12g\n', [real(out.eigs(:)) imag(out.eigs(:))]');
fclose(fid);

% ------------------------------------------------------------------ time domain
runpsat('pf');
svcPertBase = [];
clear('svc_pert');
runpsat('svc_pert.m', 'pert');
Settings.tf = 20;
Settings.fixt = 1;
Settings.tstep = 0.001;
Settings.pq2z = 1;
runpsat('td');

t = Varout.t(:);
X = Varout.vars;
n = DAE.n;
shunt = 5;
V = X(:, n + Bus.v(shunt));
if Svc.con(1, 5) == 1
    b = X(:, Svc.bcv);
    s1 = b;
    s2 = nan(size(b));
else
    alpha = X(:, Svc.alpha);
    xl = Svc.con(1, 15);
    xc = Svc.con(1, 16);
    b = (2*alpha - sin(2*alpha) - pi*(2 - xl/xc))/(pi*xl);
    s1 = alpha;
    s2 = X(:, Svc.vm);
end
Q = b.*V.^2;
T = [t V Q b s1 s2 X(:, Syn.omega) X(:, Syn.delta)];
fid = fopen(fullfile(outDir, [stem '_td.csv']), 'w');
fprintf(fid, 'time,V_SHUNT,Q_svc,b_svc,state1,state2,omega,delta\n');
fprintf(fid, '%.9g,%.12g,%.12g,%.12g,%.12g,%.12g,%.12g,%.12g\n', T');
fclose(fid);
out.td = T;
fprintf('%s: power flow V(SHUNT) = %.6f, %d eigenvalues, %d time points\n', stem, out.V0(shunt), numel(out.eigs), numel(t));
end
