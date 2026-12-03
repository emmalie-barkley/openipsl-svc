within SVCProject.Models.Functions;
function firingAngle "Firing angle alpha that solves 2 alpha - sin(2 alpha) = beta (PSAT setx0.m, Newton's method)"
  extends Modelica.Icons.Function;
  input Real beta "Right-hand side, pi*(2 - xL/xC) + pi*xL*b";
  output Real alpha "Firing angle [rad]";
protected
  Real err "Newton step";
  Integer iter "Iteration count";
algorithm
  alpha := sign(beta)*((6*abs(beta))^(1/3))/2 "PSAT's first guess, from the third-order Taylor expansion";
  err := 1;
  iter := 0;
  while abs(err) > 1e-12 and iter < 50 loop
    err := -(2*alpha - sin(2*alpha) - beta)/(2*(1 - cos(2*alpha)));
    alpha := alpha + err;
    iter := iter + 1;
  end while;
  assert(abs(err) <= 1e-12, "firingAngle: Newton's method did not converge", AssertionLevel.warning);
  annotation (Documentation(info="<html>
<p>Solves <code>2 alpha - sin(2 alpha) = beta</code> for the firing angle with Newton's method, from PSAT's first
guess (<code>@SVclass/setx0.m</code>). PSAT stops at a step of 1e-8 or after 20 iterations; this function uses
1e-12 and 50.</p>
</html>"));
end firingAngle;
