% SVC type 2: T2 = 0.1 s, K = 10, Kd = 0.001, T1 = 0, Km = 1, Tm = 0.01 s, alpha in [1.6, 3.1] rad, xL = 1, xC = 2 pu, at bus SHUNT of the SMIB network of OpenIPSL.Tests.BaseClasses.SMIBPSAT.
% Twin of SVCProject.Tests.SVC_Type2_SMIBPSAT. Network, machine, PV and PQ data as the PSAT-2-Modelica
% STATCOM unit test (ut_facts_statcom_mdl.m), with the Statcom row replaced by an Svc row.
% The PV generator at bus 5 (P = 0, V = 1) initializes the SVC; PSAT removes it after the power flow.
% Disturbances: fault at bus FAULT 2.00-2.15 s; line LOAD-SHUNT opened at 6 s, reclosed at 8 s.
% The voltage-reference step (-0.1 pu, 10-14 s) is applied by svc_pert.m.

Bus.con = [ ...
  1  400  1  0  1  1;
  2  400  1  0  1  1;
  3  400  1  0  1  1;
  4  400  1  0  1  1;
  5  400  1  0  1  1;
 ];

Line.con = [ ...
  1  2  100  400  50  0  0  0.001  0.2  0  0  0  0  0  0  1;
  2  4  100  400  50  0  0  0.0005  0.1  0  0  0  0  0  0  1;
  4  3  100  400  50  0  0  0.0005  0.1  0  0  0  0  0  0  1;
  2  5  100  400  50  0  0  0.0005  0.1  0  0  0  0  0  0  1;
  5  3  100  400  50  0  0  0.0005  0.1  0  0  0  0  0  0  1;
 ];

SW.con = [ ...
  3  100  400  1  0  1.5  -1.5  1.1  0.9  0.1  1  1  1;
 ];

PV.con = [ ...
  1  100  400  0.4  1  0.8  -0.4  1.1  0.9  1  1;
  5  100  400  0  1  0.5  -0.5  1.1  0.9  1  1;
 ];

PQ.con = [ ...
  2  100  400  0.5  0.1  1.2  0.8  0  1;
 ];

Syn.con = [ ...
  1  100  400  50  2  0.15  0.001  1.8  0.3  0  0  0  0  0  0  0  0  13  2  0  0  1  1  0  0  0  1  1;
 ];

%          bus Sn  Vn  fn type T   K   vref max min Kd T1 Km Tm xL xC u
Svc.con = [ ...
  5  100  400  50  2  0.1  10  1  3.1  1.6  0.001  0  1  0.01  1  2  1;
 ];

Fault.con = [ ...
  4  100  400  50  2  2.15  0  0.001;
 ];

Breaker.con = [ ...
  4  2  100  400  50  1  6  8;
 ];

Bus.names = {...
  'GEN1';
  'LOAD';
  'GEN2';
  'FAULT';
  'SHUNT'};
