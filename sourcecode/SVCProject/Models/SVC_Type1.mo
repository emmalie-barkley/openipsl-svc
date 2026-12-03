within SVCProject.Models;
model SVC_Type1 "Static VAR Compensator, PSAT type 1: lag regulator on the equivalent susceptance"
  extends OpenIPSL.Electrical.Essentials.pfComponent(
    final enabledisplayPF=false,
    final enableQ_0=true,
    final enableP_0=false,
    final enablefn=false,
    final enableangle_0=true,
    final enablev_0=true,
    final enableV_b=true,
    final enableS_b=true,
    P_0=0);
  OpenIPSL.Interfaces.PwPin p(vr(start=vr0), vi(start=vi0))
    annotation (Placement(transformation(extent={{100,-10},{120,10}}), iconTransformation(extent={{100,-10},{120,10}})));
  Modelica.Blocks.Interfaces.RealInput v_POD
    "Stabilizing signal added to the voltage reference (power oscillation damper or reference step) [pu]"
    annotation (Placement(transformation(extent={{-140,-20},{-100,20}}), iconTransformation(
        extent={{-20,-20},{20,20}},
        rotation=-90,
        origin={0,120})));

  parameter OpenIPSL.Types.ApparentPower Sn=S_b "Power rating"
    annotation (Dialog(group="Device parameters"));
  parameter OpenIPSL.Types.Voltage Vn=V_b "Voltage rating"
    annotation (Dialog(group="Device parameters"));
  parameter OpenIPSL.Types.Time Tr=0.1 "Regulator time constant"
    annotation (Dialog(group="Device parameters"));
  parameter Real Kr=50 "Regulator gain [pu/pu]"
    annotation (Dialog(group="Device parameters"));
  parameter OpenIPSL.Types.PerUnit bMax=0.5 "Maximum susceptance (device base)"
    annotation (Dialog(group="Device parameters"));
  parameter OpenIPSL.Types.PerUnit bMin=-0.5 "Minimum susceptance (device base)"
    annotation (Dialog(group="Device parameters"));

  OpenIPSL.Types.PerUnit v(start=v_0) "Bus voltage magnitude";
  OpenIPSL.Types.PerUnit b_SVC "Equivalent susceptance, positive capacitive (system base)";
  OpenIPSL.Types.PerUnit Q "Reactive power injected into the network (system base)";

  OpenIPSL.NonElectrical.Continuous.LagLimWindupGuard regulator(
    K=Kr,
    T=Tr,
    y_start=b_0,
    outMax=b_max,
    outMin=b_min) "Kr/(1 + s Tr) with PSAT's non-windup limit on b_SVC (fm_windup)"
    annotation (Placement(transformation(extent={{0,-20},{40,20}})));
  Modelica.Blocks.Sources.RealExpression error(y=v_ref + v_POD - v) "Voltage error seen by the regulator"
    annotation (Placement(transformation(extent={{-60,-10},{-20,10}})));

  parameter OpenIPSL.Types.PerUnit b_max=bMax*(Sn/S_b)*(Vn/V_b)^2
    "Maximum susceptance (system base), as PSAT's base.m";
  parameter OpenIPSL.Types.PerUnit b_min=bMin*(Sn/S_b)*(Vn/V_b)^2
    "Minimum susceptance (system base), as PSAT's base.m";
  parameter OpenIPSL.Types.PerUnit b_0pf=(Q_0/S_b)/v_0^2
    "Susceptance that delivers the power flow's reactive power (setx0.m)";
  parameter OpenIPSL.Types.PerUnit b_0=min(max(b_0pf, b_min), b_max)
    "Initial susceptance, clamped to its limits as PSAT does (setx0.m)";
  parameter OpenIPSL.Types.PerUnit v_ref=b_0pf/Kr + v_0
    "Voltage reference computed from the power flow, which replaces the data's reference as in PSAT (setx0.m)";
protected
  parameter OpenIPSL.Types.PerUnit vr0=v_0*cos(angle_0) "Initial real voltage";
  parameter OpenIPSL.Types.PerUnit vi0=v_0*sin(angle_0) "Initial imaginary voltage";
equation
  assert(b_0pf <= b_max and b_0pf >= b_min,
    "SVC_Type1: the power flow's susceptance is outside [b_min, b_max] and has been clamped, as PSAT does",
    AssertionLevel.warning);
  connect(error.y, regulator.u) annotation (Line(points={{-18,0},{-4,0}}, color={0,0,127}));
  b_SVC = regulator.y "Output of the limited regulator";
  v = sqrt(p.vr^2 + p.vi^2) "Bus voltage magnitude";
  Q = b_SVC*v^2 "Reactive power of a shunt susceptance (manual eq. 20.2)";
  0 = p.vr*p.ir + p.vi*p.ii "No active power";
  -Q = p.vi*p.ir - p.vr*p.ii "Q is injected: the pin current is positive into the device";
  annotation (
    Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={
        Rectangle(extent={{-100,100},{100,-100}}, lineColor={28,108,200}),
        Line(points={{100,0},{60,0}}, color={0,0,255}),
        Line(points={{60,40},{60,-40}}, color={0,0,255}),
        Line(points={{40,40},{40,-40}}, color={0,0,255}),
        Line(points={{-60,-50},{20,50}}, color={0,140,72}, arrow={Arrow.None,Arrow.Filled}),
        Text(extent={{-80,90},{80,60}}, textColor={28,108,200}, textString="SVC 1"),
        Text(extent={{-80,-60},{80,-90}}, textColor={28,108,200}, textString="%name")}),
    Documentation(info="<html>
<p>PSAT's SVC type 1 (F. Milano, <em>Documentation for PSAT version 2.0.0</em>, section 20.1, fig. 20.1; source
<code>@SVclass/fcall.m</code>, <code>gcall.m</code>, <code>setx0.m</code>, <code>base.m</code>). A lag regulator
drives the equivalent susceptance:</p>
<pre>  d(b_SVC)/dt = (Kr (v_ref + v_POD - v) - b_SVC) / Tr,     b_min &lt;= b_SVC &lt;= b_max
  Q = b_SVC v^2</pre>
<p>with PSAT's non-windup limit: the susceptance stops at a limit while the error pushes it further out, and leaves
it as soon as the error turns back (<code>LagLimWindupGuard</code>). <code>Q</code> is injected into the network,
and positive <code>b_SVC</code> is capacitive.</p>
<p><strong>Initialization.</strong> PSAT solves its power flow with a PV generator of zero active power at the SVC
bus and then replaces it with the SVC. Enter that generator's reactive power as <code>Q_0</code> and the bus
voltage as <code>v_0</code>, <code>angle_0</code>. The model then starts at <code>b_SVC = Q_0/(S_b v_0^2)</code>
(clamped to its limits) and computes <code>v_ref = b_0/Kr + v_0</code>, which replaces the reference of the data,
as PSAT does.</p>
<p><strong>Bases.</strong> <code>bMax</code> and <code>bMin</code> are on the device base (<code>Sn</code>,
<code>Vn</code>) and are converted to the system base as in PSAT's <code>base.m</code>.</p>
</html>"));
end SVC_Type1;
