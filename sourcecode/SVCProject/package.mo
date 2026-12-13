within ;
package SVCProject "PSAT Type 1 and Type 2 Static VAR Compensator models for OpenIPSL, with SMIB tests"
  extends Modelica.Icons.Package;
  annotation (
    uses(OpenIPSL(version="3.2.0-dev"), Modelica(version="4.0.0")),
    Documentation(info="<html>
<p>Implementation of the two SVC models of PSAT 2.1.11 (F. Milano, <em>Documentation for PSAT version 2.0.0</em>,
chapter 20.1, and the source code of <code>@SVclass</code>) on top of OpenIPSL:</p>
<ul>
<li><a href=\"modelica://SVCProject.Models.SVC_Type1\">SVC_Type1</a>: a lag regulator acting directly on the
equivalent susceptance.</li>
<li><a href=\"modelica://SVCProject.Models.SVC_Type2\">SVC_Type2</a>: a thyristor-controlled reactor with fixed
capacitor (TCR-FC), whose regulator acts on the firing angle.</li>
<li><a href=\"modelica://SVCProject.Models.SVC_Type2_BlockDiagram\">SVC_Type2_BlockDiagram</a>: the same type 2
built from blocks in the diagram layer, with the firing-angle regulator as the reusable block
<a href=\"modelica://SVCProject.Models.Controls.AlphaRegulator\">Controls.AlphaRegulator</a>.</li>
</ul>
<p>The tests in <a href=\"modelica://SVCProject.Tests\">Tests</a> place each SVC at bus <code>SHUNT</code> of
<code>OpenIPSL.Tests.BaseClasses.SMIBPSAT</code>, the network of the PSAT unit tests for shunt devices.</p>
<p>The equations, limits and initialization are derived in <code>docs/svc_equations.md</code> of this
repository.</p>
</html>"));
end SVCProject;
