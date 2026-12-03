within SVCProject.Models;
model SVC_Type2 "Static VAR Compensator, PSAT type 2: thyristor-controlled reactor with fixed capacitor, firing-angle regulator"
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
    annotation (Placement(transformation(extent={{-140,-20},{-100,20}}), iconTransformation(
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
  OpenIPSL.Types.PerUnit vM(start=vM_0) "Measured voltage";
  Real alpha(start=alpha_0, unit="rad") "Firing angle, the regulator's state, held between alphaMin and alphaMax";
  Real alpha_out(unit="rad") "Firing angle applied to the thyristors";
  Real f_alpha(unit="rad/s") "Unlimited right-hand side of the firing-angle equation";
  OpenIPSL.Types.PerUnit b_SVC "Equivalent susceptance, positive capacitive (system base)";
  OpenIPSL.Types.PerUnit Q "Reactive power injected into the network (system base)";
  Boolean atMax(start=false, fixed=true) "Held at alphaMax: the state is at the limit and the regulator pushes outward";
  Boolean atMin(start=false, fixed=true) "Held at alphaMin: the state is at the limit and the regulator pushes outward";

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
    "Initial measured voltage, the steady state of the measurement lag (PSAT's setx0.m uses v_0/Km, the same only for Km = 1)";
  parameter OpenIPSL.Types.PerUnit v_ref=vM_0 + Kd/K*alpha_0pf
    "Voltage reference computed from the power flow, which replaces the data's reference as in PSAT (setx0.m)";
protected
  parameter OpenIPSL.Types.PerUnit vr0=v_0*cos(angle_0) "Initial real voltage";
  parameter OpenIPSL.Types.PerUnit vi0=v_0*sin(angle_0) "Initial imaginary voltage";
  Boolean stateHigh=alpha >= alphaMax "Event-generating: the state at or above alphaMax";
  Boolean pushUp=f_alpha > 0 "Event-generating: the regulator drives the firing angle up";
  Boolean pushUpOrZero=f_alpha >= 0 "Event-generating: the regulator does not drive the firing angle down";
  Boolean stateLow=alpha <= alphaMin "Event-generating: the state at or below alphaMin";
  Boolean pushDown=f_alpha < 0 "Event-generating: the regulator drives the firing angle down";
  Boolean pushDownOrZero=f_alpha <= 0 "Event-generating: the regulator does not drive the firing angle up";
initial equation
  vM = vM_0;
  alpha = alpha_0;
equation
  assert(alpha_0pf <= alphaMax and alpha_0pf >= alphaMin,
    "SVC_Type2: the power flow's firing angle is outside [alphaMin, alphaMax] and has been clamped, as PSAT does",
    AssertionLevel.warning);
  v = sqrt(p.vr^2 + p.vi^2) "Bus voltage magnitude";
  der(vM) = (Km*v - vM)/Tm "Measurement lag (manual eq. 20.3, fcall.m)";
  f_alpha = -Kd/T2*alpha + K*T1/(T2*Tm)*(vM - Km*v) + K/T2*(v_ref + v_POD - vM)
    "K (1 + s T1)/(Kd + s T2) on v_ref + v_POD - vM, as in fcall.m (the manual's eq. 20.3 divides the T1 term by T2 twice)";
  when {initial(), stateHigh and pushUp, pre(atMax) and not pushUpOrZero} then
    atMax = stateHigh and pushUpOrZero "Hold at alphaMax while the regulator pushes outward";
  end when;
  when {initial(), stateLow and pushDown, pre(atMin) and not pushDownOrZero} then
    atMin = stateLow and pushDownOrZero "Hold at alphaMin while the regulator pushes outward";
  end when;
  der(alpha) = if atMax or atMin then 0 else f_alpha "PSAT's non-windup limit (fm_windup.m)";
  alpha_out = smooth(0, noEvent(max(min(alpha, alphaMax), alphaMin)))
    "The limits also bound the output while the state overshoots a limit by the solver's tolerance";
  b_SVC = Functions.susceptanceTCRFC(alpha_out, x_L, x_C) "TCR with fixed capacitor (bsvc.m)";
  Q = b_SVC*v^2 "Reactive power of a shunt susceptance";
  0 = p.vr*p.ir + p.vi*p.ii "No active power";
  -Q = p.vi*p.ir - p.vr*p.ii "Q is injected: the pin current is positive into the device";
  annotation (
    Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={
        Rectangle(extent={{-100,100},{100,-100}}, lineColor={28,108,200}),
        Line(points={{100,0},{60,0}}, color={0,0,255}),
        Line(points={{60,40},{60,-40}}, color={0,0,255}),
        Line(points={{40,40},{40,-40}}, color={0,0,255}),
        Line(points={{-60,-50},{20,50}}, color={238,46,47}, arrow={Arrow.None,Arrow.Filled}),
        Text(extent={{-80,90},{80,60}}, textColor={28,108,200}, textString="SVC 2"),
        Text(extent={{-80,-60},{80,-90}}, textColor={28,108,200}, textString="%name")}),
    Documentation(info="<html>
<p>PSAT's SVC type 2 (F. Milano, <em>Documentation for PSAT version 2.0.0</em>, section 20.1, fig. 20.2; source
<code>@SVclass/fcall.m</code>, <code>bsvc.m</code>, <code>setx0.m</code>, <code>base.m</code>): a thyristor-controlled
reactor with a fixed capacitor (TCR-FC). The regulator drives the firing angle:</p>
<pre>  d(vM)/dt    = (Km v - vM) / Tm
  d(alpha)/dt = -Kd/T2 alpha + K T1/(T2 Tm) (vM - Km v) + K/T2 (v_ref + v_POD - vM),   alphaMin &lt;= alpha &lt;= alphaMax
  b_SVC       = (2 alpha - sin 2 alpha - pi (2 - xL/xC)) / (pi xL)
  Q           = b_SVC v^2</pre>
<p>which is the block <code>K (1 + s T1)/(Kd + s T2)</code> of the manual's fig. 20.2 written as a state equation.
The manual's eq. 20.3 divides the <code>T1</code> term by <code>T2</code> twice; the source code, and this model,
do not, which is what the block diagram gives. The firing angle has PSAT's non-windup limit.</p>
<p><strong>Initialization.</strong> As for type 1, enter the reactive power of PSAT's zero-power PV generator at the
SVC bus as <code>Q_0</code>. The model solves <code>b_SVC(alpha_0) = Q_0/(S_b v_0^2)</code> for the firing angle
(<a href=\"modelica://SVCProject.Models.Functions.firingAngle\">firingAngle</a>), clamps it to its limits and computes
<code>v_ref = vM_0 + Kd/K alpha_0</code>. <code>vM</code> starts at <code>Km v_0</code>, its steady state; PSAT starts
it at <code>v_0/Km</code>, which is the same for <code>Km = 1</code> only.</p>
<p><strong>Bases.</strong> <code>xL</code> and <code>xC</code> are on the device base (<code>Sn</code>,
<code>Vn</code>) and are converted to the system base as in PSAT's <code>base.m</code>. The firing angle runs from
<code>pi/2</code> (full conduction, inductive) to <code>pi</code> (TCR blocked, capacitive).</p>
</html>"));
end SVC_Type2;
