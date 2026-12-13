within SVCProject.Tests;
model SVC_Type2_BlockDiagram_SMIBPSAT "SMIB system to test the block-diagram PSAT SVC type 2 at bus SHUNT (same case as SVC_Type2_SMIBPSAT)"
  extends OpenIPSL.Tests.BaseClasses.SMIBPSAT(
    pwLine1(t1=6, t2=8),
    GEN1(angle_0=0.0704921936685261),
    load(v_0=0.994015188619077, angle_0=-0.0100321741951427),
    FAULT(v_0=0.996995051530098, angle_0=-0.00500103175240513),
    SHUNT(v_0=1, angle_0=-0.00501610177997756),
    infiniteBus(P_0=-10016963.4299816, Q_0=-2979911.82085724));
  parameter Real refStepHeight=-0.1 "Step of the SVC's voltage reference [pu]";
  parameter OpenIPSL.Types.Time refStepTime=10 "Time of the step of the voltage reference";
  parameter OpenIPSL.Types.Time refStepDuration=4 "Duration of the step, after which the reference returns";
  OpenIPSL.Electrical.Machines.PSAT.Order2 machine(
    Sn=100000000,
    Vn=400000,
    V_b=400000,
    v_0=1,
    angle_0=0.0704921936685261,
    P_0=40000000,
    Q_0=4402877.00923693,
    ra=0.001,
    x1d=0.3,
    M=13,
    D=2) "Classical machine of the unit test's template"
    annotation (Placement(transformation(extent={{-88,-20},{-48,20}})));
  SVCProject.Models.SVC_Type2_BlockDiagram svc(
    V_b=400000,
    v_0=1,
    angle_0=-0.00501610177997756,
    Q_0=6009897.1662278,
    Sn=100000000,
    Vn=400000,
    T2=0.1,
    K=10,
    Kd=0.001,
    T1=0,
    Km=1,
    Tm=0.01,
    alphaMax=3.1,
    alphaMin=1.6,
    xL=1,
    xC=2) "SVC type 2 (block diagram) regulating the voltage of bus SHUNT"
    annotation (Placement(transformation(
        extent={{-10,-10},{10,10}},
        rotation=-90,
        origin={40,56})));
  Modelica.Blocks.Sources.RealExpression refStep(y=if time >= refStepTime and time < refStepTime + refStepDuration then refStepHeight else 0)
    "Step of the SVC's voltage reference"
    annotation (Placement(transformation(
        extent={{-6,-6},{6,6}},
        rotation=180,
        origin={66,56})));
equation
  connect(machine.p, GEN1.p)
    annotation (Line(points={{-48,0},{-30,0}}, color={0,0,255}));
  connect(machine.pm0, machine.pm) annotation (Line(points={{-84,-22},{-84,-28},{-100,-28},{-100,-10},{-92,-10}},
        color={0,0,127}));
  connect(machine.vf0, machine.vf) annotation (Line(points={{-84,22},{-84,28},{-100,28},{-100,10},{-92,10}},
        color={0,0,127}));
  connect(svc.p, SHUNT.p)
    annotation (Line(points={{40,45},{40,30}}, color={0,0,255}));
  connect(refStep.y, svc.v_POD)
    annotation (Line(points={{59.4,56},{52,56}}, color={0,0,127}));
  annotation (experiment(StopTime=20, Tolerance=1e-06),
    Documentation(info="<html>
<p>The same case as <a href=\"modelica://SVCProject.Tests.SVC_Type2_SMIBPSAT\">SVC_Type2_SMIBPSAT</a>, with
<a href=\"modelica://SVCProject.Models.SVC_Type2_BlockDiagram\">SVC_Type2_BlockDiagram</a> in place of
<code>SVC_Type2</code>. The results of the two should be the same to the solver tolerance.</p>
<p>The PSAT SVC type 2 at bus <code>SHUNT</code> of
<a href=\"modelica://OpenIPSL.Tests.BaseClasses.SMIBPSAT\">SMIBPSAT</a>, a classical machine at <code>GEN1</code>.
The operating point is the one of the PSAT STATCOM unit test: PSAT's power flow holds bus <code>SHUNT</code> at
1 pu with a PV generator of zero active power, which delivers 6.0099 Mvar, and the SVC replaces it.</p>
<p>Disturbances: the fault at bus <code>FAULT</code> from 2 s to 2.15 s, the line <code>LOAD - SHUNT</code> opened
from 6 s to 8 s, and a step of the voltage reference by <code>refStepHeight</code> from <code>refStepTime</code> for
<code>refStepDuration</code>.</p>
<p>What to plot:</p>
<ul>
<li><code>SHUNT.v</code> and <code>svc.Q</code>.</li>
<li><code>svc.alpha</code> against its limits (1.6 rad and 3.1 rad), <code>svc.vM</code> and <code>svc.b_SVC</code>.</li>
</ul>
</html>"));
end SVC_Type2_BlockDiagram_SMIBPSAT;
