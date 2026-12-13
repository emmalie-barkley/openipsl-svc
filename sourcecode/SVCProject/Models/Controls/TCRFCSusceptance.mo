within SVCProject.Models.Controls;
block TCRFCSusceptance "Susceptance of a thyristor-controlled reactor with fixed capacitor, as a function of the firing angle"
  extends Modelica.Blocks.Interfaces.SISO(
    u(unit="rad"),
    y(unit="1"));
  parameter OpenIPSL.Types.PerUnit x_L=1 "Inductive reactance (system base)";
  parameter OpenIPSL.Types.PerUnit x_C=2 "Capacitive reactance (system base)";
equation
  y = SVCProject.Models.Functions.susceptanceTCRFC(u, x_L, x_C) "PSAT bsvc.m";
  annotation (
    Icon(coordinateSystem(preserveAspectRatio=true, extent={{-100,-100},{100,100}}), graphics={
        Text(extent={{-90,40},{90,-40}}, textColor={0,0,127}, textString="b(alpha)")}),
    Documentation(info="<html>
<p>Output <code>y = b_SVC</code>, input <code>u = alpha</code>:
<code>b = (2 alpha - sin 2 alpha - pi (2 - x_L/x_C)) / (pi x_L)</code>, from
<a href=\"modelica://SVCProject.Models.Functions.susceptanceTCRFC\">susceptanceTCRFC</a> (PSAT <code>bsvc.m</code>).
Positive is capacitive.</p>
</html>"));
end TCRFCSusceptance;
