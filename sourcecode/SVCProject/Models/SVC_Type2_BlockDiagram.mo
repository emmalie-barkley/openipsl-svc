within SVCProject.Models;
model SVC_Type2_BlockDiagram
  "Static VAR Compensator, PSAT type 2, built as a block diagram: same equations as SVC_Type2, with the control loop drawn in the diagram layer"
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
  import Modelica.Constants.pi;
  OpenIPSL.Interfaces.PwPin p(vr(start=vr0), vi(start=vi0))
    annotation (Placement(transformation(extent={{100,-10},{120,10}}), iconTransformation(extent={{100,-10},{120,10}})));
  Modelica.Blocks.Interfaces.RealInput v_POD
    "Stabilizing signal added to the voltage reference (power oscillation damper or reference step) [pu]"
    annotation (Placement(transformation(
        extent={{-10,-10},{10,10}},
        rotation=-90,
        origin={-40,110}), iconTransformation(
        extent={{-20,-20},{20,20}},
        rotation=-90,
        origin={0,120})));

  parameter OpenIPSL.Types.ApparentPower Sn=S_b "Power rating"
    annotation (Dialog(group="Device parameters"));
  parameter OpenIPSL.Types.Voltage Vn=V_b "Voltage rating"
    annotation (Dialog(group="Device parameters"));
  parameter OpenIPSL.Types.Time T2=0.1 "Regulator time constant"
    annotation (Dialog(group="Regulator"));
  parameter Real K=10 "Regulator gain [pu/pu]"
    annotation (Dialog(group="Regulator"));
  parameter Real Kd=0.001 "Integral deviation [pu]"
    annotation (Dialog(group="Regulator"));
  parameter OpenIPSL.Types.Time T1=0 "Transient regulator time constant"
    annotation (Dialog(group="Regulator"));
  parameter Real Km=1 "Measurement gain"
    annotation (Dialog(group="Measurement"));
  parameter OpenIPSL.Types.Time Tm=0.01 "Measurement time constant (must be positive)"
    annotation (Dialog(group="Measurement"));
  parameter OpenIPSL.Types.Angle alphaMax=3.1 "Maximum firing angle"
    annotation (Dialog(group="Thyristor-controlled reactor"));
  parameter OpenIPSL.Types.Angle alphaMin=1.6 "Minimum firing angle"
    annotation (Dialog(group="Thyristor-controlled reactor"));
  parameter OpenIPSL.Types.PerUnit xL=1 "Inductive reactance (device base)"
    annotation (Dialog(group="Thyristor-controlled reactor"));
  parameter OpenIPSL.Types.PerUnit xC=2 "Capacitive reactance (device base)"
    annotation (Dialog(group="Thyristor-controlled reactor"));

  OpenIPSL.Types.PerUnit v(start=v_0) "Bus voltage magnitude";
  OpenIPSL.Types.PerUnit vM=measurement.y "Measured voltage (output of the measurement block)";
  Real alpha(unit="rad")=regulator.alpha "Firing angle, the regulator's state";
  OpenIPSL.Types.PerUnit b_SVC=susceptance.y "Equivalent susceptance, positive capacitive (system base)";
  OpenIPSL.Types.PerUnit Q "Reactive power injected into the network (system base)";

  parameter OpenIPSL.Types.PerUnit x_L=xL*(S_b/Sn)*(Vn/V_b)^2
    "Inductive reactance (system base), as PSAT's base.m";
  parameter OpenIPSL.Types.PerUnit x_C=xC*(S_b/Sn)*(Vn/V_b)^2
    "Capacitive reactance (system base), as PSAT's base.m";
  parameter OpenIPSL.Types.PerUnit b_0pf=(Q_0/S_b)/v_0^2
    "Susceptance that delivers the power flow's reactive power";
  parameter Real alpha_0pf(unit="rad")=Functions.firingAngle(pi*(2 - x_L/x_C) + pi*x_L*b_0pf)
    "Firing angle that delivers the power flow's reactive power (setx0.m)";
  parameter Real alpha_0(unit="rad")=min(max(alpha_0pf, alphaMin), alphaMax)
    "Initial firing angle, clamped to its limits as PSAT does (setx0.m)";
  parameter OpenIPSL.Types.PerUnit vM_0=Km*v_0
    "Initial measured voltage, the steady state of the measurement lag";
  parameter OpenIPSL.Types.PerUnit v_ref=vM_0 + Kd/K*alpha_0pf
    "Voltage reference computed from the power flow, which replaces the data's reference as in PSAT (setx0.m)";

  Modelica.Blocks.Sources.RealExpression busVoltage(y=v) "Bus voltage magnitude v"
    annotation (Placement(transformation(extent={{-96,-8},{-78,8}})));
  Modelica.Blocks.Continuous.FirstOrder measurement(
    k=Km,
    T=Tm,
    initType=Modelica.Blocks.Types.Init.InitialOutput,
    y_start=vM_0) "Voltage measurement Km/(Tm s + 1)"
    annotation (Placement(transformation(extent={{-68,-10},{-48,10}})));
  Modelica.Blocks.Sources.Constant vRef(k=v_ref) "Voltage reference v_ref, computed from the power flow"
    annotation (Placement(transformation(extent={{-68,-50},{-48,-30}})));
  Modelica.Blocks.Math.Add3 error(
    k1=+1,
    k2=-1,
    k3=+1) "Summing junction: v_POD - vM + v_ref"
    annotation (Placement(transformation(extent={{-28,-10},{-8,10}})));
  Controls.AlphaRegulator regulator(
    K=K,
    T1=T1,
    T2=T2,
    Kd=Kd,
    alphaMax=alphaMax,
    alphaMin=alphaMin,
    alpha_start=alpha_0) "Firing-angle regulator K (T1 s + 1)/(T2 s + Kd) with limits"
    annotation (Placement(transformation(extent={{6,-10},{26,10}})));
  Controls.TCRFCSusceptance susceptance(x_L=x_L, x_C=x_C) "TCR with fixed capacitor: b_SVC(alpha)"
    annotation (Placement(transformation(extent={{42,-10},{62,10}})));
protected
  parameter OpenIPSL.Types.PerUnit vr0=v_0*cos(angle_0) "Initial real voltage";
  parameter OpenIPSL.Types.PerUnit vi0=v_0*sin(angle_0) "Initial imaginary voltage";
equation
  assert(alpha_0pf <= alphaMax and alpha_0pf >= alphaMin,
    "SVC_Type2_BlockDiagram: the power flow's firing angle is outside [alphaMin, alphaMax] and has been clamped, as PSAT does",
    AssertionLevel.warning);
  v = sqrt(p.vr^2 + p.vi^2) "Bus voltage magnitude";
  Q = b_SVC*v^2 "Reactive power of a shunt susceptance";
  0 = p.vr*p.ir + p.vi*p.ii "No active power";
  -Q = p.vi*p.ir - p.vr*p.ii "Q is injected: the pin current is positive into the device";
  connect(busVoltage.y, measurement.u)
    annotation (Line(points={{-77.1,0},{-70,0}}, color={0,0,127}));
  connect(measurement.y, error.u2)
    annotation (Line(points={{-47,0},{-30,0}}, color={0,0,127}));
  connect(v_POD, error.u1)
    annotation (Line(points={{-40,110},{-40,8},{-30,8}}, color={0,0,127}));
  connect(vRef.y, error.u3)
    annotation (Line(points={{-47,-40},{-40,-40},{-40,-8},{-30,-8}}, color={0,0,127}));
  connect(error.y, regulator.u)
    annotation (Line(points={{-7,0},{4,0}}, color={0,0,127}));
  connect(regulator.y, susceptance.u)
    annotation (Line(points={{27,0},{40,0}}, color={0,0,127}));
  annotation (
    Diagram(coordinateSystem(preserveAspectRatio=false, extent={{-100,-100},{100,100}}), graphics={
        Text(extent={{-78,16},{-64,8}}, textColor={0,0,127}, textString="v"),
        Text(extent={{-46,10},{-32,4}}, textColor={0,0,127}, textString="vM"),
        Text(extent={{-6,10},{6,4}}, textColor={0,0,127}, textString="e"),
        Text(extent={{28,10},{40,4}}, textColor={0,0,127}, textString="alpha"),
        Text(extent={{62,10},{80,4}}, textColor={0,0,127}, textString="b_SVC"),
        Text(extent={{58,-20},{100,-40}}, textColor={0,0,0},
          textString="Q = b_SVC v^2
injected at pin p"),
        Text(extent={{-100,-70},{100,-96}}, textColor={0,0,0},
          textString="PSAT SVC type 2 (manual fig. 20.2): measurement, summing junction, lead-lag regulator with limits, TCR-FC susceptance")}),
    Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={
        Rectangle(extent={{-100,100},{100,-100}}, lineColor={28,108,200}),
        Line(points={{100,0},{60,0}}, color={0,0,255}),
        Line(points={{60,40},{60,-40}}, color={0,0,255}),
        Line(points={{40,40},{40,-40}}, color={0,0,255}),
        Line(points={{-60,-50},{20,50}}, color={238,46,47}, arrow={Arrow.None,Arrow.Filled}),
        Text(extent={{-80,90},{80,60}}, textColor={28,108,200}, textString="SVC 2 BD"),
        Text(extent={{-80,-60},{80,-90}}, textColor={28,108,200}, textString="%name")}),
    Documentation(info="<html>
<p>The same device as <a href=\"modelica://SVCProject.Models.SVC_Type2\">SVC_Type2</a> (PSAT SVC type 2, a
thyristor-controlled reactor with a fixed capacitor), built from blocks connected in the diagram layer so that the
control loop of the PSAT manual's fig. 20.2 is visible:</p>
<pre>  v --[ Km/(Tm s+1) ]-- vM --(-)
                              (+) v_POD   ---&gt; e --[ K (T1 s+1)/(T2 s+Kd), alphaMin..alphaMax ]-- alpha --[ b(alpha) ]-- b_SVC
                              (+) v_ref</pre>
<ul>
<li><code>measurement</code>: <code>Modelica.Blocks.Continuous.FirstOrder</code>, <code>Km/(Tm s + 1)</code>,
started at its steady state <code>Km v_0</code>.</li>
<li><code>error</code>: the summing junction, <code>v_POD - vM + v_ref</code>.</li>
<li><code>regulator</code>: <a href=\"modelica://SVCProject.Models.Controls.AlphaRegulator\">AlphaRegulator</a>,
the lead-lag with PSAT's non-windup limits. This is the state equation for <code>alpha</code> of
<code>SVC_Type2</code> moved into its own block.</li>
<li><code>susceptance</code>: <a href=\"modelica://SVCProject.Models.Controls.TCRFCSusceptance\">TCRFCSusceptance</a>,
<code>b_SVC(alpha)</code> (PSAT <code>bsvc.m</code>).</li>
</ul>
<p>The network interface (<code>Q = b_SVC v^2</code> injected at <code>p</code>), the parameters and the
initialization are those of <code>SVC_Type2</code>. The variables <code>vM</code>, <code>alpha</code> and
<code>b_SVC</code> are aliases of the blocks' signals so that both models can be plotted with the same names.
<a href=\"modelica://SVCProject.Tests.SVC_Type2_BlockDiagram_SMIBPSAT\">SVC_Type2_BlockDiagram_SMIBPSAT</a>
checks that the two give the same result.</p>
</html>"));
end SVC_Type2_BlockDiagram;
