module

public import QuantumEnergyTwoSite
public import Mathlib.Analysis.SpecialFunctions.ImproperIntegrals
public import Mathlib.Analysis.Calculus.MeanValue
public import Mathlib.Analysis.Calculus.Deriv.Pow
import Mathlib.Tactic.Convert
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.NormNum
import Mathlib.Tactic.Positivity
import Mathlib.Tactic.Ring

@[expose] public section

open Set Filter MeasureTheory
open scoped Topology

namespace TwoSiteTransport

/-- A two-site real-component ODE, stated at a time t using actual derivatives.
p,q are the two populations and u,v are the real and imaginary coherence. -/
structure DynamicsAt (α β J l d : ℝ) (p q u v : ℝ → ℝ) (t : ℝ) : Prop where
  source : HasDerivAt p (-α * p t - 2 * J * v t) t
  target : HasDerivAt q (-β * q t + 2 * J * v t) t
  realCoherence : HasDerivAt u (-l * u t + d * v t) t
  imagCoherence : HasDerivAt v (-l * v t - d * u t + J * (p t - q t)) t

/-- A single initial excitation on the source; no initial coherence. -/
structure SourceInitial (p q u v : ℝ → ℝ) : Prop where
  source : p 0 = 1
  target : q 0 = 0
  realCoherence : u 0 = 0
  imagCoherence : v 0 = 0

noncomputable def energy (p q u v : ℝ → ℝ) (t : ℝ) : ℝ :=
  p t ^ 2 + q t ^ 2 + 2 * (u t ^ 2 + v t ^ 2)

noncomputable def energySlope (α β l : ℝ) (p q u v : ℝ → ℝ) (t : ℝ) : ℝ :=
  -2 * α * p t ^ 2 - 2 * β * q t ^ 2 - 4 * l * (u t ^ 2 + v t ^ 2)

/-- All detuning and coherent hopping terms cancel exactly. -/
theorem energy_derivative {α β J l d : ℝ} {p q u v : ℝ → ℝ} {t : ℝ}
    (h : DynamicsAt α β J l d p q u v t) :
    HasDerivAt (energy p q u v) (energySlope α β l p q u v t) t := by
  have hp := h.source.pow 2
  have hq := h.target.pow 2
  have hu := h.realCoherence.pow 2
  have hv := h.imagCoherence.pow 2
  have hh := (hp.add hq).add ((hu.add hv).const_mul (2 : ℝ))
  convert hh using 1
  · funext x
    rfl
  · norm_num [energySlope]
    ring

/-- Coercivity of the energy slope. No population positivity is assumed:
the estimate controls arbitrary real solutions of the stated ODE. -/
theorem energySlope_bound {α β l m : ℝ} {p q u v : ℝ → ℝ} {t : ℝ}
    (hma : m ≤ α) (hmb : m ≤ β) (hml : m ≤ l) :
    2 * m * energy p q u v t + energySlope α β l p q u v t ≤ 0 := by
  unfold energy energySlope
  nlinarith only
    [mul_nonneg (sub_nonneg.mpr hma) (sq_nonneg (p t)),
     mul_nonneg (sub_nonneg.mpr hmb) (sq_nonneg (q t)),
     mul_nonneg (sub_nonneg.mpr hml) (sq_nonneg (u t)),
     mul_nonneg (sub_nonneg.mpr hml) (sq_nonneg (v t))]

/-- Exponential energy envelope for any trajectory obeying the real-component
ODE on the nonnegative time ray. Does not assert existence of a solution. -/
theorem energy_decay {α β J l d m : ℝ} {p q u v : ℝ → ℝ}
    (h : ∀ t ≥ 0, DynamicsAt α β J l d p q u v t)
    (hma : m ≤ α) (hmb : m ≤ β) (hml : m ≤ l) {t : ℝ} (ht : 0 ≤ t) :
    energy p q u v t ≤ energy p q u v 0 * Real.exp (-2 * m * t) := by
  let E := energy p q u v
  let G : ℝ → ℝ := fun x => Real.exp (2 * m * x) * E x
  let G' : ℝ → ℝ := fun x => Real.exp (2 * m * x) *
    (2 * m * E x + energySlope α β l p q u v x)
  have hG : ∀ x ≥ 0, HasDerivAt G (G' x) x := by
    intro x hx
    have he : HasDerivAt (fun y : ℝ => Real.exp (2 * m * y))
        (Real.exp (2 * m * x) * (2 * m)) x := by
      simpa using (((hasDerivAt_id x).const_mul (2 * m)).exp)
    have hh := he.mul (energy_derivative (h x hx))
    convert hh using 1
    dsimp [G', E]
    ring
  have hnonpos : ∀ x ≥ 0, G' x ≤ 0 := by
    intro x _
    exact mul_nonpos_of_nonneg_of_nonpos (Real.exp_pos _).le
      (energySlope_bound hma hmb hml)
  have hcont : ContinuousOn G (Icc 0 t) := by
    intro x hx
    exact (hG x hx.1).continuousAt.continuousWithinAt
  have hg0 : G 0 ≤ E 0 := by simp [G]
  have hGtle : G t ≤ E 0 :=
    image_le_of_deriv_right_le_deriv_boundary
      (f := G) (f' := G') (a := 0) (b := t) hcont
      (fun x hx => (hG x hx.1).hasDerivWithinAt)
      (B := fun _ => E 0) (B' := fun _ => 0) hg0
      continuous_const.continuousOn
      (fun x _ => (hasDerivAt_const x (E 0)).hasDerivWithinAt)
      (fun x hx => hnonpos x hx.1) ⟨ht, le_rfl⟩
  change E t ≤ E 0 * Real.exp (-2 * m * t)
  calc
    E t = Real.exp (-2 * m * t) * G t := by
      change E t = Real.exp (-2 * m * t) * (Real.exp (2 * m * t) * E t)
      rw [← mul_assoc, ← Real.exp_add]
      have hz : -2 * m * t + 2 * m * t = 0 := by ring
      rw [hz, Real.exp_zero, one_mul]
    _ ≤ Real.exp (-2 * m * t) * E 0 :=
      mul_le_mul_of_nonneg_left hGtle (Real.exp_pos _).le
    _ = E 0 * Real.exp (-2 * m * t) := by ring

/-- Each component inherits the same exponential envelope for source initial data. -/
theorem component_envelope {α β J l d m : ℝ} {p q u v : ℝ → ℝ}
    (h : ∀ t ≥ 0, DynamicsAt α β J l d p q u v t)
    (hi : SourceInitial p q u v)
    (hma : m ≤ α) (hmb : m ≤ β) (hml : m ≤ l) {t : ℝ} (ht : 0 ≤ t) :
    |p t| ≤ Real.exp (-m * t) ∧ |q t| ≤ Real.exp (-m * t) ∧
    |u t| ≤ Real.exp (-m * t) ∧ |v t| ≤ Real.exp (-m * t) := by
  have he0 : energy p q u v 0 = 1 := by
    simp [energy, hi.source, hi.target, hi.realCoherence, hi.imagCoherence]
  have he := energy_decay h hma hmb hml ht
  rw [he0, one_mul] at he
  have hx : Real.exp (-2 * m * t) = (Real.exp (-m * t)) ^ 2 := by
    rw [pow_two, ← Real.exp_add]
    congr 1
    ring
  rw [hx] at he
  have hp : p t ^ 2 ≤ energy p q u v t := by
    unfold energy
    nlinarith only [sq_nonneg (q t), sq_nonneg (u t), sq_nonneg (v t)]
  have hq : q t ^ 2 ≤ energy p q u v t := by
    unfold energy
    nlinarith only [sq_nonneg (p t), sq_nonneg (u t), sq_nonneg (v t)]
  have hu : u t ^ 2 ≤ energy p q u v t := by
    unfold energy
    nlinarith only [sq_nonneg (p t), sq_nonneg (q t), sq_nonneg (u t), sq_nonneg (v t)]
  have hv : v t ^ 2 ≤ energy p q u v t := by
    unfold energy
    nlinarith only [sq_nonneg (p t), sq_nonneg (q t), sq_nonneg (u t), sq_nonneg (v t)]
  exact ⟨abs_le_of_sq_le_sq (hp.trans he) (Real.exp_pos _).le,
    abs_le_of_sq_le_sq (hq.trans he) (Real.exp_pos _).le,
    abs_le_of_sq_le_sq (hu.trans he) (Real.exp_pos _).le,
    abs_le_of_sq_le_sq (hv.trans he) (Real.exp_pos _).le⟩

/-- A true exponential envelope supplies both ray integrability and a zero
terminal limit, rather than assuming either one independently. -/
theorem integrable_and_limit_of_envelope {f : ℝ → ℝ} {m : ℝ} (hm : 0 < m)
    (hf : ContinuousOn f (Ioi (0 : ℝ)))
    (hbound : ∀ t ≥ 0, |f t| ≤ Real.exp (-m * t)) :
    IntegrableOn f (Ioi (0 : ℝ)) ∧ Tendsto f atTop (𝓝 0) := by
  constructor
  · have he := integrableOn_exp_mul_Ioi (neg_lt_zero.mpr hm) 0
    refine he.mono' (hf.aestronglyMeasurable measurableSet_Ioi) ?_
    filter_upwards [self_mem_ae_restrict measurableSet_Ioi] with x hx
    simpa [Real.norm_eq_abs] using hbound x hx.le
  · have he : Tendsto (fun t : ℝ => Real.exp (-m * t)) atTop (𝓝 0) :=
      Real.tendsto_exp_atBot.comp
        ((tendsto_id : Tendsto (fun t : ℝ => t) atTop atTop).const_mul_atTop_of_neg
          (neg_lt_zero.mpr hm))
    refine squeeze_zero_norm' ?_ he
    filter_upwards [eventually_ge_atTop (0 : ℝ)] with x hx
    simpa [Real.norm_eq_abs] using hbound x hx

/-- A reusable improper-FTC lemma for any derivative row that is a real
linear combination of four integrable components. -/
theorem integrate_linear_row {f p q u v : ℝ → ℝ} {a b c e : ℝ}
    (hp : IntegrableOn p (Ioi (0 : ℝ))) (hq : IntegrableOn q (Ioi (0 : ℝ)))
    (hu : IntegrableOn u (Ioi (0 : ℝ))) (hv : IntegrableOn v (Ioi (0 : ℝ)))
    (hd : ∀ t ∈ Ici (0 : ℝ), HasDerivAt f (a * p t + b * q t + c * u t + e * v t) t)
    (hlim : Tendsto f atTop (𝓝 0)) :
    a * (∫ t in Ioi (0 : ℝ), p t) + b * (∫ t in Ioi (0 : ℝ), q t) +
      c * (∫ t in Ioi (0 : ℝ), u t) + e * (∫ t in Ioi (0 : ℝ), v t) = -f 0 := by
  have hpi := hp.const_mul a
  have hqi := hq.const_mul b
  have hui := hu.const_mul c
  have hvi := hv.const_mul e
  have H := integral_Ioi_of_hasDerivAt_of_tendsto' hd
    (((hpi.add hqi).add hui).add hvi) hlim
  have h₁ := integral_add hpi hqi
  have h₂ := integral_add (hpi.add hqi) hui
  have h₃ := integral_add ((hpi.add hqi).add hui) hvi
  simp only [Pi.add_apply, integral_const_mul] at h₁ h₂ h₃
  linarith only [H, h₁, h₂, h₃]

/-- Discharge the integrated-balance premises directly from actual time
derivatives and source initial data; the exponential Lyapunov estimate proves
ray integrability and terminal decay, and improper FTC gives each balance. -/
theorem integrated_balance_of_dynamics {α β J l d : ℝ} {p q u v : ℝ → ℝ}
    (h : ∀ t ≥ 0, DynamicsAt α β J l d p q u v t)
    (hi : SourceInitial p q u v) (ha : 0 < α) (hb : 0 < β) (hl : 0 < l) :
    IntegratedBalance α β J l d
      (∫ t in Ioi (0 : ℝ), p t) (∫ t in Ioi (0 : ℝ), q t)
      (∫ t in Ioi (0 : ℝ), u t) (∫ t in Ioi (0 : ℝ), v t) := by
  let m := min α (min β l)
  have hm : 0 < m := lt_min ha (lt_min hb hl)
  have hma : m ≤ α := min_le_left _ _
  have hmb : m ≤ β := (min_le_right _ _).trans (min_le_left _ _)
  have hml : m ≤ l := (min_le_right _ _).trans (min_le_right _ _)
  have hen := fun (t : ℝ) (ht : 0 ≤ t) => component_envelope h hi hma hmb hml ht
  have hp := integrable_and_limit_of_envelope hm
    (fun t ht => (h t ht.le).source.continuousAt.continuousWithinAt)
    (fun t ht => (hen t ht).1)
  have hq := integrable_and_limit_of_envelope hm
    (fun t ht => (h t ht.le).target.continuousAt.continuousWithinAt)
    (fun t ht => (hen t ht).2.1)
  have hu := integrable_and_limit_of_envelope hm
    (fun t ht => (h t ht.le).realCoherence.continuousAt.continuousWithinAt)
    (fun t ht => (hen t ht).2.2.1)
  have hv := integrable_and_limit_of_envelope hm
    (fun t ht => (h t ht.le).imagCoherence.continuousAt.continuousWithinAt)
    (fun t ht => (hen t ht).2.2.2)
  have hs : ∀ t ∈ Ici (0 : ℝ), HasDerivAt p
      ((-α) * p t + 0 * q t + 0 * u t + (-2 * J) * v t) t := by
    intro t ht
    convert (h t ht).source using 1
    ring
  have htgt : ∀ t ∈ Ici (0 : ℝ), HasDerivAt q
      (0 * p t + (-β) * q t + 0 * u t + (2 * J) * v t) t := by
    intro t ht
    convert (h t ht).target using 1
    ring
  have hrc : ∀ t ∈ Ici (0 : ℝ), HasDerivAt u
      (0 * p t + 0 * q t + (-l) * u t + d * v t) t := by
    intro t ht
    convert (h t ht).realCoherence using 1
    ring
  have hic : ∀ t ∈ Ici (0 : ℝ), HasDerivAt v
      (J * p t + (-J) * q t + (-d) * u t + (-l) * v t) t := by
    intro t ht
    convert (h t ht).imagCoherence using 1
    ring
  have hS := integrate_linear_row hp.1 hq.1 hu.1 hv.1 hs hp.2
  have hT := integrate_linear_row hp.1 hq.1 hu.1 hv.1 htgt hq.2
  have hR := integrate_linear_row hp.1 hq.1 hu.1 hv.1 hrc hu.2
  have hI := integrate_linear_row hp.1 hq.1 hu.1 hv.1 hic hv.2
  rw [hi.source] at hS
  rw [hi.target] at hT
  rw [hi.realCoherence] at hR
  rw [hi.imagCoherence] at hI
  constructor
  · linarith only [hS]
  · linarith only [hT]
  · linarith only [hR]
  · linarith only [hI]

/-- Physical-time endpoint: conditional only on an actual differentiable
trajectory for the stated real-component ODE and source initial data. -/
theorem ode_sink_formula {α β κ J l d : ℝ} {p q u v : ℝ → ℝ}
    (h : ∀ t ≥ 0, DynamicsAt α β J l d p q u v t)
    (hi : SourceInitial p q u v)
    (ha : 0 < α) (hb : 0 < β) (hl : 0 < l) (hJ : J ≠ 0) :
    κ * (∫ t in Ioi (0 : ℝ), q t) = capture α β κ (conductance J l d) :=
  integrated_sink_formula (integrated_balance_of_dynamics h hi ha hb hl) ha hb hl hJ

/-- Actual trajectory comparison for two admissible dephasing choices.
Existence of these trajectories is explicitly supplied, not inferred from
the algebraic optimum. -/
theorem ode_dephasing_optimum_iff {α β κ J d γ : ℝ}
    {p q u v pstar qstar ustar vstar : ℝ → ℝ}
    (h : ∀ t ≥ 0, DynamicsAt α β J ((α + β) / 2 + γ) d p q u v t)
    (hstar : ∀ t ≥ 0, DynamicsAt α β J
      ((α + β) / 2 + bestDephasing ((α + β) / 2) d) d pstar qstar ustar vstar t)
    (hi : SourceInitial p q u v) (histar : SourceInitial pstar qstar ustar vstar)
    (ha : 0 < α) (hb : 0 < β) (hk : 0 < κ) (hg : 0 ≤ γ) (hJ : J ≠ 0) :
    κ * (∫ t in Ioi (0 : ℝ), qstar t) ≤ κ * (∫ t in Ioi (0 : ℝ), q t) ↔
      γ = bestDephasing ((α + β) / 2) d := by
  have hl0 : 0 < (α + β) / 2 := by positivity
  have hl : 0 < (α + β) / 2 + γ := add_pos_of_pos_of_nonneg hl0 hg
  have hlstar : 0 < (α + β) / 2 + bestDephasing ((α + β) / 2) d :=
    add_pos_of_pos_of_nonneg hl0 (bestDephasing_nonneg _ _)
  rw [ode_sink_formula hstar histar ha hb hlstar hJ, ode_sink_formula h hi ha hb hl hJ]
  exact dephasing_optimum_iff ha hb hk hJ hg

/-- Concrete trajectory control at zero coupling: the source decays
exponentially, with no target population or coherence. -/
theorem decoupled_example (α β l d : ℝ) :
    (∀ t ≥ 0, DynamicsAt α β 0 l d
      (fun t => Real.exp (-α * t)) (fun _ => 0) (fun _ => 0) (fun _ => 0) t) ∧
    SourceInitial (fun t => Real.exp (-α * t)) (fun _ => 0) (fun _ => 0) (fun _ => 0) := by
  constructor
  · intro t _
    constructor
    · simpa [mul_comm] using (((hasDerivAt_id t).const_mul (-α)).exp)
    · simpa using (hasDerivAt_const t (0 : ℝ))
    · simpa using (hasDerivAt_const t (0 : ℝ))
    · simpa using (hasDerivAt_const t (0 : ℝ))
  · constructor <;> simp

end TwoSiteTransport
