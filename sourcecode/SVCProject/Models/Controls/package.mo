within SVCProject.Models;
package Controls "Control blocks of the SVC models, to be placed graphically in a diagram"
  extends Modelica.Icons.Package;
  annotation (Documentation(info="<html>
<p>Blocks with Real inputs and outputs that are dragged into a model's diagram layer and connected there, so the
control loop of the model can be seen as a block diagram:</p>
<ul>
<li><a href=\"modelica://SVCProject.Models.Controls.AlphaRegulator\">AlphaRegulator</a>: the firing-angle
regulator <code>K (T1 s + 1)/(T2 s + Kd)</code> of the PSAT SVC type 2, with non-windup limits.</li>
<li><a href=\"modelica://SVCProject.Models.Controls.TCRFCSusceptance\">TCRFCSusceptance</a>: the susceptance of
a thyristor-controlled reactor with fixed capacitor as a function of the firing angle.</li>
</ul>
</html>"));
end Controls;
