within SVCProject.Models.Controls;
block AlphaRegulator
  "Firing-angle regulator of the PSAT SVC type 2: lead-lag K (T1 s + 1)/(T2 s + Kd) with non-windup limits"
  extends Modelica.Blocks.Interfaces.SISO(
    u(unit="1"),
    y(unit="rad"));
  parameter Real K=10 "Regulator gain [pu/pu]";
  parameter OpenIPSL.Types.Time T1=0 "Transient regulator time constant (lead)";
  parameter OpenIPSL.Types.Time T2=0.1 "Regulator time constant (lag, must be positive)";
  parameter Real Kd=0.001 "Integral deviation [pu]";
  parameter OpenIPSL.Types.Angle alphaMax=3.1 "Maximum firing angle";
  parameter OpenIPSL.Types.Angle alphaMin=1.6 "Minimum firing angle";
  parameter OpenIPSL.Types.Angle alpha_start=alphaMin "Initial firing angle (the state at t = 0)";

  Real alpha(start=alpha_start, unit="rad") "Firing angle, the block's state, held between alphaMin and alphaMax";
  Real f_alpha(unit="rad/s") "Unlimited right-hand side of the state equation";
  Boolean atMax(start=false, fixed=true) "Held at alphaMax: the state is at the limit and the input pushes outward";
  Boolean atMin(start=false, fixed=true) "Held at alphaMin: the state is at the limit and the input pushes outward";
protected
  Boolean stateHigh=alpha >= alphaMax "Event-generating: the state at or above alphaMax";
  Boolean pushUp=f_alpha > 0 "Event-generating: the input drives the firing angle up";
  Boolean pushUpOrZero=f_alpha >= 0 "Event-generating: the input does not drive the firing angle down";
  Boolean stateLow=alpha <= alphaMin "Event-generating: the state at or below alphaMin";
  Boolean pushDown=f_alpha < 0 "Event-generating: the input drives the firing angle down";
  Boolean pushDownOrZero=f_alpha <= 0 "Event-generating: the input does not drive the firing angle up";
initial equation
  alpha = alpha_start;
equation
  // T2 der(alpha) + Kd alpha = K u + K T1 der(u), i.e. alpha = K (T1 s + 1)/(T2 s + Kd) u
  f_alpha = (-Kd*alpha + K*u + K*T1*der(u))/T2 "Lead-lag written as one state equation";
  when {initial(), stateHigh and pushUp, pre(atMax) and not pushUpOrZero} then
    atMax = stateHigh and pushUpOrZero "Hold at alphaMax while the input pushes outward";
  end when;
  when {initial(), stateLow and pushDown, pre(atMin) and not pushDownOrZero} then
    atMin = stateLow and pushDownOrZero "Hold at alphaMin while the input pushes outward";
  end when;
  der(alpha) = if atMax or atMin then 0 else f_alpha "PSAT's non-windup limit (fm_windup.m)";
  y = smooth(0, noEvent(max(min(alpha, alphaMax), alphaMin)))
    "The limits also bound the output while the state overshoots a limit by the solver's tolerance";
  annotation (
    Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={
        Line(points={{-80,0},{80,0}}, color={0,0,127}),
        Text(extent={{-90,70},{90,10}}, textColor={0,0,127}, textString="K(T1 s+1)"),
        Text(extent={{-90,-10},{90,-70}}, textColor={0,0,127}, textString="T2 s+Kd"),
        Line(points={{40,100},{60,80},{100,80}}, color={0,0,127}),
        Text(extent={{50,96},{100,82}}, textColor={0,0,127}, textString="max"),
        Line(points={{-100,-80},{-60,-80},{-40,-100}}, color={0,0,127}),
        Text(extent={{-100,-82},{-50,-96}}, textColor={0,0,127}, textString="min")}),
    Documentation(info="<html>
<p>The firing-angle regulator of PSAT's SVC type 2 (F. Milano, <em>Documentation for PSAT version 2.0.0</em>,
fig. 20.2), taken out of <a href=\"modelica://SVCProject.Models.SVC_Type2\">SVC_Type2</a> as a block so that it can
be dragged into a diagram. The input <code>u</code> is the voltage error <code>v_ref + v_POD - vM</code> and the
output <code>y</code> is the firing angle <code>alpha</code>:</p>
<pre>  alpha = K (T1 s + 1) / (T2 s + Kd) u,        alphaMin &lt;= alpha &lt;= alphaMax</pre>
<p>Written as one state equation, with <code>alpha</code> as the state:</p>
<pre>  d(alpha)/dt = ( -Kd alpha + K u + K T1 du/dt ) / T2</pre>
<p>The limit is PSAT's non-windup limit (<code>fm_windup.m</code>): while <code>alpha</code> is at a limit and the
right-hand side pushes it further out, <code>d(alpha)/dt = 0</code>; it leaves the limit as soon as the right-hand
side changes sign.</p>
<p><strong>Same as PSAT.</strong> PSAT's <code>fcall.m</code> writes the <code>T1</code> term as
<code>K T1/(T2 Tm) (vM - Km v)</code>, which is <code>-K T1/T2 d(vM)/dt</code>: the derivative of the error with
<code>v_ref</code> and <code>v_POD</code> held constant. This block takes <code>du/dt</code> of the whole input,
so the two are the same when <code>v_POD</code> is constant between events (a step, as in the tests) and whenever
<code>T1 = 0</code> (PSAT's default). With a continuously varying <code>v_POD</code> and <code>T1 &gt; 0</code>
this block also passes the derivative of <code>v_POD</code>, which is what the transfer function says and PSAT
leaves out.</p>
<p><code>du/dt</code> is taken with <code>der(u)</code>, as in <code>Modelica.Blocks.Continuous.Der</code>, so the
signal connected to <code>u</code> must be differentiable (between events) by the tool.</p>
</html>"));
end AlphaRegulator;
