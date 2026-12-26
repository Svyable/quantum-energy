# Exact two-site environment-assisted transport certificate

This is a finite **synthetic/model result**, independent of the old five-site numerical illustration. It is not experimental validation, a material-specific optimum, a claim of novel ENAQT physics, or a full Lean proof about a time-dependent Lindblad solution.

The source convention comes from [current technical specification at the preserved base](https://github.com/Svyable/quantum-energy/blob/4d161db87d0c621dec155d1f64eba1addb931aee/technical/current-specification.md#core-open-system-model) (site energies, real hopping, local dephasing operators, sink trapping and loss), and [the v0.1/v0.2 research history](https://github.com/Svyable/quantum-energy/blob/4d161db87d0c621dec155d1f64eba1addb931aee/research/session-history.md#increment-lineage) (single-excitation Lindblad model and illustrative five-site curve). The latter records a reconstructed model, not verified five-site dynamics here. The later [v3.74 executable](https://github.com/Svyable/quantum-energy/blob/4d161db87d0c621dec155d1f64eba1addb931aee/models/quantum_geometry_sink_headroom_v374.py) is a distinct diffusion/first-passage surrogate. No source code from those research notes is copied, and no repository license change is implied.

## Actual mathematical carrier

Set ℏ=1. For the two-site restriction define the real Hamiltonian coupling J, detuning d = ε₁−ε₂, source loss α > 0, total target loss β > 0 (including sink trapping κ, with 0 < κ ≤ β), and uniform local dephasing γ ≥ 0. With the specification's two projector jumps sqrt(γ)|i><i| the off-diagonal decay is γ; for unequal site rates it is their arithmetic mean. Thus the total coherence decay l=γ+(α+β)/2 is positive. Let c=u+iv be the 12 entry of the subnormalized exciton density matrix, and start at source population one and other entries zero.

For the stated two-site model, direct component expansion gives

- p₁′ = −α p₁−2Jv
- p₂′ = −β p₂+2Jv
- u′ = −l u+d v
- v′ = −l v−d u+J(p₁−p₂).

**Explicit boundary premise:** if the four components are integrable over the positive ray and vanish at its terminal limit, integrating these equations with the initial data gives the four equations below. The continuous-time existence, integrability, decay and integration bridge are not kernel-proved here. The Lean carrier is exactly the resulting four integrated balances for P,Q,U,V:

```
α P + 2 J V = 1
β Q = 2 J V
l U = d V
l V + d U = J (P−Q)
```

Their algebraic consequence is certified by the Lean target, not merely by simulation:

- w = 2J²l/(l²+d²)
- 2JV = w(P−Q)
- Q = w/[αβ+(α+β)w]
- η_sink = κQ = κw/[αβ+(α+β)w].

Positive α, β, κ and nonzero J make capture strictly monotone in w. For every l≥l₀>0 the unique maximizer is max(l₀,|d|). With l₀=(α+β)/2 this gives γ*=max(0,|d|−l₀): interior only at detuning above the lifetime-induced linewidth. The entire value-level set is also identified: two positive l-values have equal flow/capture exactly if equal or their product is d². This is an exact inversion symmetry, not an independence assumption. For any strictly interior optimum l₀<|d|, the explicit high decay d²/l₀ stays above |d|, reproduces baseline capture and is strictly worse than the optimum.

Controls: if α=0 the capture is κ/β for every w>0; if d=0 the optimal extra dephasing is zero; if J=0 the model capture expression is zero. For α=1,β=2,κ=1,J=1,d=3, the synthetic exact values at γ=0, 3/2, and 9/2 are 2/21, 1/9, and 2/21. These are not device data.

## Prior art and scope

The linewidth/detuning mechanism is classical: Cao and Silbey, *Optimization of Exciton Trapping in Energy Transfer Processes* (2009), [DOI](https://doi.org/10.1021/jp9032589), Section IV.A Eq. (4), derive the two-site inverse-flow waiting-time term and detuning-matched optimum for trapping time. Zhang, Celardo, Borgonovi and Kaplan, *Opening-Assisted Coherent Transport in the Deep Classical Regime* (2017), [DOI](https://doi.org/10.1103/PhysRevE.95.022122), Eq. (31), likewise describe the linewidth match. Neither is a claim of novelty for the present algebra. The positive source loss assumption here is indispensable for strict sink-yield optimality, whereas minimization of trapping time in a lossless-source model is a different objective.

## Replay

Lean v4.35.0 and Mathlib 56a005855ea17e0b0958f73ec801ae140b0a1679 pinned in the project manifest.

```sh
lake exe cache get
lake build QuantumEnergyTwoSite
lake env lean -DwarningAsError=true QuantumEnergyTwoSite.lean
lake env lean -DwarningAsError=true Audit.lean
lake env leanchecker --fresh QuantumEnergyTwoSite
```

All claims of kernel verification depend on successful exact-head CI, warning-fatal source checking, named standard-axiom audit, and independent module replay. No change to the existing numerical models or experimental specifications.
