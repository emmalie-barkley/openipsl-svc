function sweep_psat_svc(psatRoot, outDir)
%SWEEP_PSAT_SVC How the SVC regulator's gain and time constant move the eigenvalues (PSAT small-signal).
%
%   SWEEP_PSAT_SVC(PSATROOT, OUTDIR) solves the power flow of svc1_smib_mdl.m and svc2_smib_mdl.m with
%   one SVC parameter changed at a time and writes the eigenvalues of each point to
%   OUTDIR/sweep_eigs.csv (case, parameter, value, re, im). Type 1: Kr and Tr; type 2: K and T2.
%   PQ loads are constant impedances, as in RUN_PSAT_SVC.

if ~exist(outDir, 'dir'), mkdir(outDir); end
outDir = cd(cd(outDir));
here = fileparts(mfilename('fullpath'));
global DAE Settings SSSA clpsat Svc %#ok<GVMIS,NUSED>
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

sweeps = { ...
    'svc1_smib_mdl', 'Kr', 7, [5 10 25 50 100 200 400]; ...
    'svc1_smib_mdl', 'Tr', 6, [0.01 0.02 0.05 0.1 0.2 0.5 1]; ...
    'svc2_smib_mdl', 'K', 7, [1 2 5 10 20 50 100]; ...
    'svc2_smib_mdl', 'T2', 6, [0.01 0.02 0.05 0.1 0.2 0.5 1]};
fid = fopen(fullfile(outDir, 'sweep_eigs.csv'), 'w');
fprintf(fid, 'case,parameter,value,re,im\n');
for s = 1:size(sweeps, 1)
    stem = sweeps{s, 1};
    base = fileread(fullfile(here, [stem '.m']));
    for v = sweeps{s, 4}
        name = sprintf('%s_%s_%g', stem, sweeps{s, 2}, v);
        name = strrep(name, '.', 'p');
        fw = fopen(fullfile(outDir, [name '.m']), 'w');
        fwrite(fw, base);
        fprintf(fw, '\nSvc.con(1, %d) = %.12g;\n', sweeps{s, 3}, v);
        fclose(fw);
        clpsat.readfile = 1;
        runpsat([name '.m'], 'data');
        Settings.freq = 50;
        Settings.mva = 100;
        Settings.lftol = 1e-10;
        Settings.showlf = 0;
        clpsat.pq2z = 1;
        runpsat('pf');
        Settings.pq2z = 1;
        SSSA.matrix = 4;
        SSSA.method = 1;
        SSSA.map = 1;
        runpsat('sssa');
        e = SSSA.eigs(:);
        for k = 1:numel(e)
            fprintf(fid, '%s,%s,%.12g,%.12g,%.12g\n', stem, sweeps{s, 2}, v, real(e(k)), imag(e(k)));
        end
    end
end
fclose(fid);
end
