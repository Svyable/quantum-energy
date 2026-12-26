# Actual physical-time seam: Lyapunov cancellation, decay and improper FTC

This held successor does not edit the base algebra module. It connects an actual
differentiable real-component trajectory of the two-site model stated in the
parent's README to the exact integrated sink formula. It assumes a trajectory
p,q,u,v : ℝ → ℝ obeying the four specified HasDerivAt identities for every
t≥0, with p(0)=1 and q(0)=u(0)=v(0)=0. It does not construct solutions for
nonzero J, derive the real-component equations inside a matrix Lindblad API,
or assert density-matrix positivity, actual physical experiments, or novelty.

The decisive identity is the squared Hilbert–Schmidt energy:

E=p²+q²+2(u²+v²),
E′=−2αp²−2βq²−4l(u²+v²).

Every detuning and coherent exchange term cancels. For positive α,β,l, choose
m=min(α,β,l)>0. The integrating factor exp(2mt)E(t) has nonpositive derivative.
The exact envelope E(t)≤E(0)exp(−2mt)=exp(−2mt) implies each component's
absolute value is at most exp(−mt). By comparison with the integrable
exponential, all four components are integrable on (0,∞) and tend to zero.
The improper fundamental theorem of calculus then integrates each of the four
derivative rows, proving the base `IntegratedBalance` without independent
tail assumptions.

Consequently `ode_sink_formula` is an actual physical-time integral formula
conditional on a trajectory for the real-component ODE. The
`ode_dephasing_optimum_iff` comparison applies to a trajectory for the
proposed optimum and a trajectory for an arbitrary nonnegative dephasing,
both explicitly supplied. The zero-coupling example is an actual elementary
trajectory control and does not claim existence for nonzero coupling.

Verification is tracked separately from the original algebra package:
`lake build QuantumEnergyTwoSiteODE`, warning-fatal source and `ODEAudit.lean`,
independent module replay for both source files and fresh closure replay.
