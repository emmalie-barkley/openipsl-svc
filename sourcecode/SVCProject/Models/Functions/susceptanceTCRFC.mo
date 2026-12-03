within SVCProject.Models.Functions;
function susceptanceTCRFC "Equivalent susceptance of a TCR with fixed capacitor (PSAT bsvc.m)"
  extends Modelica.Icons.Function;
  input Real alpha "Firing angle [rad]";
  input Real xL "Inductive reactance (system base) [pu]";
  input Real xC "Capacitive reactance (system base) [pu]";
  output Real b "Equivalent susceptance, positive capacitive (system base) [pu]";
algorithm
  b := (2*alpha - sin(2*alpha) - Modelica.Constants.pi*(2 - xL/xC))/(Modelica.Constants.pi*xL);
  annotation (smoothOrder=2, Documentation(info="<html>
<p><code>b = (2 alpha - sin 2 alpha - pi (2 - xL/xC)) / (pi xL)</code>, which equals
<code>1/xC - (2 (pi - alpha) + sin 2 alpha) / (pi xL)</code>: the fixed capacitor minus the TCR's fundamental
susceptance. <code>alpha = pi/2</code> is full conduction (<code>b = 1/xC - 1/xL</code>), <code>alpha = pi</code>
blocks the TCR (<code>b = 1/xC</code>).</p>
</html>"));
end susceptanceTCRFC;
