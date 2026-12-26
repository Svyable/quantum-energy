module

public import Mathlib.Basic.Real.Basic
public import Mathlib.Algebra.Order.Ring.Abs
import Mathlib.Tactic.Convert
import Mathlib.Tactic.FieldSimp
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.LinearCombination
import Mathlib.Tactic.NormNum
import Mathlib.Tactic.Positivity
import Mathlib.Tactic.Ring

@[expose] public section

/-!
A finite algebra certificate for the integrated balance equations of a lossy
two-site single-excitation transport model. It makes no existence or convergence
claim about the corresponding time-dependent differential equation.
-/

namespace TwoSiteTransport

/-- Effective integrated flow for coupling J, total coherence decay l and detuning d. -/
noncomputable def conductance (J l d : ℝ) : ℝ := 2 * J ^ 2 * l / (l ^ 2 + d ^ 2)

/-- Integrated sink capture, with source loss α, target total loss β and trap rate κ. -/
noncomputable def capture (α β κ w : ℝ) : ℝ := κ * w / (α * β + (α + β) * w)

/-- The four balances obtained by integrating the two populations and two
coherence components, assuming initial source population one, all other
initial components zero, and all components vanish at the terminal limit.
The symbols P, Q, U, V denote the four integrated components; these equations
are the explicit hypotheses of the certificate, not an asserted ODE result. -/
structure IntegratedBalance (α β J l d P Q U V : ℝ) : Prop where
  source : α * P + 2 * J * V = 1
  target : β * Q = 2 * J * V
  realCoherence : l * U = d * V
  imagCoherence : l * V + d * U = J * (P - Q)

theorem conductance_pos {J l d : ℝ} (hJ : J ≠ 0) (hl : 0 < l) :
    0 < conductance J l d := by
  unfold conductance
  apply div_pos
  · exact mul_pos (mul_pos (by norm_num) (sq_pos_of_ne_zero hJ)) hl
  · positivity

theorem capture_den_pos {α β w : ℝ} (ha : 0 < α) (hb : 0 < β)
    (hw : 0 ≤ w) : 0 < α * β + (α + β) * w := by
  positivity

/-- Coherence elimination: the integrated transfer equals the effective flow
times the integrated population difference. -/
theorem integrated_flow {α β J l d P Q U V : ℝ}
    (h : IntegratedBalance α β J l d P Q U V) (hl : 0 < l) :
    2 * J * V = conductance J l d * (P - Q) := by
  have hden : 0 < l ^ 2 + d ^ 2 := by positivity
  have hc : (l ^ 2 + d ^ 2) * V = l * J * (P - Q) := by
    linear_combination l * h.imagCoherence - d * h.realCoherence
  have hmul : (2 * J * V) * (l ^ 2 + d ^ 2) =
      (2 * J ^ 2 * l) * (P - Q) := by linear_combination 2 * J * hc
  calc
    2 * J * V = ((2 * J * V) * (l ^ 2 + d ^ 2)) / (l ^ 2 + d ^ 2) :=
      (eq_div_iff (ne_of_gt hden)).2 rfl
    _ = ((2 * J ^ 2 * l) * (P - Q)) / (l ^ 2 + d ^ 2) := by rw [hmul]
    _ = conductance J l d * (P - Q) := by rw [conductance, div_mul_eq_mul_div]

/-- The sink population integral is uniquely determined by the balances.
No sign hypothesis on the integrated variables is needed. -/
theorem integrated_population_formula {α β J l d P Q U V : ℝ}
    (h : IntegratedBalance α β J l d P Q U V) (ha : 0 < α)
    (hb : 0 < β) (hl : 0 < l) (hJ : J ≠ 0) :
    Q = conductance J l d /
      (α * β + (α + β) * conductance J l d) := by
  let w := conductance J l d
  have hw : 0 < w := conductance_pos hJ hl
  have hden : 0 < α * β + (α + β) * w := capture_den_pos ha hb hw.le
  have hsum : α * P + β * Q = 1 := by linarith [h.source, h.target]
  have htarget : β * Q = w * (P - Q) := h.target.trans (integrated_flow h hl)
  have hsolve : (α * β + (α + β) * w) * Q = w := by
    linear_combination w * hsum + α * htarget
  change Q = w / (α * β + (α + β) * w)
  exact (eq_div_iff (ne_of_gt hden)).2 (by simpa [mul_comm] using hsolve)

theorem integrated_sink_formula {α β κ J l d P Q U V : ℝ}
    (h : IntegratedBalance α β J l d P Q U V) (ha : 0 < α)
    (hb : 0 < β) (hl : 0 < l) (hJ : J ≠ 0) :
    κ * Q = capture α β κ (conductance J l d) := by
  rw [integrated_population_formula h ha hb hl hJ]
  simp [capture, mul_div_assoc]

/-- Positive source and target losses make capture strictly increasing in flow. -/
theorem capture_strict {α β κ w₁ w₂ : ℝ}
    (ha : 0 < α) (hb : 0 < β) (hk : 0 < κ)
    (h₁ : 0 ≤ w₁) (h₂ : w₁ < w₂) :
    capture α β κ w₁ < capture α β κ w₂ := by
  have hd₁ := capture_den_pos ha hb h₁
  have hd₂ := capture_den_pos ha hb (le_trans h₁ h₂.le)
  unfold capture
  apply (div_lt_div_iff₀ hd₁ hd₂).2
  have hp : 0 < κ * (α * β) * (w₂ - w₁) :=
    mul_pos (mul_pos hk (mul_pos ha hb)) (sub_pos.mpr h₂)
  have hid : κ * w₂ * (α * β + (α + β) * w₁) -
      κ * w₁ * (α * β + (α + β) * w₂) =
      κ * (α * β) * (w₂ - w₁) := by ring
  linarith

/-- Exact two-branch symmetry: two positive decay rates yield the same
effective flow exactly when they coincide or their product is d². -/
theorem conductance_equal_iff {J d x y : ℝ} (hJ : J ≠ 0)
    (hx : 0 < x) (hy : 0 < y) :
    conductance J x d = conductance J y d ↔ x = y ∨ x * y = d ^ 2 := by
  have hd₁ : 0 < x ^ 2 + d ^ 2 := by positivity
  have hd₂ : 0 < y ^ 2 + d ^ 2 := by positivity
  have hj : 2 * J ^ 2 ≠ 0 := ne_of_gt
    (mul_pos (by norm_num) (sq_pos_of_ne_zero hJ))
  unfold conductance
  constructor
  · intro h
    have hc := (div_eq_div_iff (ne_of_gt hd₁) (ne_of_gt hd₂)).mp h
    have hz : 2 * J ^ 2 * ((x - y) * (d ^ 2 - x * y)) = 0 := by
      linear_combination hc
    rcases mul_eq_zero.mp hz with hbad | hz'
    · exact (hj hbad).elim
    rcases mul_eq_zero.mp hz' with hxy | hxy
    · exact Or.inl (sub_eq_zero.mp hxy)
    · exact Or.inr (sub_eq_zero.mp hxy).symm
  · intro h
    apply (div_eq_div_iff (ne_of_gt hd₁) (ne_of_gt hd₂)).2
    rcases h with rfl | hxy
    · rfl
    · have hz : 2 * J ^ 2 * ((x - y) * (d ^ 2 - x * y)) = 0 := by
        rw [hxy, sub_self, mul_zero, mul_zero]
      linear_combination hz

/-- The same exact level-set classification for actual model capture. -/
theorem capture_equal_iff {α β κ J d x y : ℝ}
    (ha : 0 < α) (hb : 0 < β) (hk : 0 < κ) (hJ : J ≠ 0)
    (hx : 0 < x) (hy : 0 < y) :
    capture α β κ (conductance J x d) = capture α β κ (conductance J y d) ↔
      x = y ∨ x * y = d ^ 2 := by
  rw [← conductance_equal_iff hJ hx hy]
  constructor
  · intro h
    rcases lt_trichotomy (conductance J x d) (conductance J y d) with hlt | heq | hgt
    · have hw := capture_strict ha hb hk (conductance_pos hJ hx).le hlt
      exact False.elim ((ne_of_lt hw) h)
    · exact heq
    · have hw := capture_strict ha hb hk (conductance_pos hJ hy).le hgt
      exact False.elim ((ne_of_lt hw) h.symm)
  · intro h
    rw [h]

/-- The constrained optimal total coherence decay. -/
noncomputable def bestDecay (l₀ d : ℝ) : ℝ := max l₀ |d|

/-- Strict maximality for every other admissible total decay. Proof uses
only the exact factorizations of the cross-multiplied rational expression. -/
theorem conductance_strict_optimum {J l₀ d l : ℝ}
    (hJ : J ≠ 0) (h₀ : 0 < l₀) (hl : l₀ ≤ l)
    (hne : l ≠ bestDecay l₀ d) :
    conductance J l d < conductance J (bestDecay l₀ d) d := by
  let a := bestDecay l₀ d
  have hla : l₀ ≤ a := le_max_left _ _
  have hda : |d| ≤ a := le_max_right _ _
  have ha : 0 < a := lt_of_lt_of_le h₀ hla
  have hlpos : 0 < l := lt_of_lt_of_le h₀ hl
  have hcross : l * (a ^ 2 + d ^ 2) < a * (l ^ 2 + d ^ 2) := by
    rcases le_total l₀ |d| with hd | hd
    · have hae : a = |d| := max_eq_right hd
      have hs : a ^ 2 = d ^ 2 := by rw [hae, sq_abs]
      have hne' : a - l ≠ 0 := sub_ne_zero.mpr (Ne.symm hne)
      have hp := mul_pos ha (sq_pos_of_ne_zero hne')
      have hid : a * (l ^ 2 + d ^ 2) - l * (a ^ 2 + d ^ 2) =
          a * (a - l) ^ 2 := by rw [← hs]; ring
      linarith
    · have hae : a = l₀ := max_eq_left hd
      have hal : a ≤ l := by rw [hae]; exact hl
      have halt : a < l := lt_of_le_of_ne hal (Ne.symm hne)
      have hdsq : d ^ 2 ≤ a ^ 2 := by
        rw [← sq_abs d]
        nlinarith [mul_nonneg (sub_nonneg.mpr hda)
          (add_nonneg ha.le (abs_nonneg d))]
      have hprod := mul_pos ha (sub_pos.mpr halt)
      have hdet : d ^ 2 < a * l := by nlinarith
      have hp := mul_pos (sub_pos.mpr halt) (sub_pos.mpr hdet)
      have hid : a * (l ^ 2 + d ^ 2) - l * (a ^ 2 + d ^ 2) =
          (l - a) * (a * l - d ^ 2) := by ring
      linarith
  change conductance J l d < conductance J a d
  unfold conductance
  have hd₁ : 0 < l ^ 2 + d ^ 2 := by positivity
  have hd₂ : 0 < a ^ 2 + d ^ 2 := by positivity
  apply (div_lt_div_iff₀ hd₁ hd₂).2
  have hp : 0 < 2 * J ^ 2 := mul_pos (by norm_num) (sq_pos_of_ne_zero hJ)
  convert mul_lt_mul_of_pos_left hcross hp using 1 <;> ring

/-- Global optimality, with unique maximizer, in the stated rational model. -/
theorem capture_optimum_iff {α β κ J l₀ d l : ℝ}
    (ha : 0 < α) (hb : 0 < β) (hk : 0 < κ)
    (hJ : J ≠ 0) (h₀ : 0 < l₀) (hl : l₀ ≤ l) :
    capture α β κ (conductance J (bestDecay l₀ d) d) ≤
      capture α β κ (conductance J l d) ↔ l = bestDecay l₀ d := by
  constructor
  · intro h
    by_contra hne
    have hc := conductance_strict_optimum hJ h₀ hl hne
    have hw := (conductance_pos (d := d) hJ (lt_of_lt_of_le h₀ hl)).le
    exact (not_le_of_gt (capture_strict ha hb hk hw hc)) h
  · rintro rfl
    exact le_rfl

/-- The dephasing increment achieving the optimal total decay. -/
noncomputable def bestDephasing (l₀ d : ℝ) : ℝ := max 0 (|d| - l₀)

theorem bestDephasing_nonneg (l₀ d : ℝ) : 0 ≤ bestDephasing l₀ d :=
  le_max_left _ _

theorem bestDephasing_add (l₀ d : ℝ) :
    l₀ + bestDephasing l₀ d = bestDecay l₀ d := by
  unfold bestDephasing bestDecay
  rcases le_total l₀ |d| with h | h
  · rw [max_eq_right (sub_nonneg.mpr h), max_eq_right h]
    ring
  · rw [max_eq_left (sub_nonpos.mpr h), max_eq_left h]
    ring

/-- When l₀=(α+β)/2 and γ is a uniform site dephasing rate, the objective
has unique optimum γ=max(0,|d|−l₀), not necessarily a positive optimum. -/
theorem dephasing_optimum_iff {α β κ J d γ : ℝ}
    (ha : 0 < α) (hb : 0 < β) (hk : 0 < κ)
    (hJ : J ≠ 0) (hg : 0 ≤ γ) :
    let l₀ := (α + β) / 2
    capture α β κ (conductance J (l₀ + bestDephasing l₀ d) d) ≤
      capture α β κ (conductance J (l₀ + γ) d) ↔ γ = bestDephasing l₀ d := by
  dsimp only
  rw [bestDephasing_add]
  have h₀ : 0 < (α + β) / 2 := by positivity
  have hl : (α + β) / 2 ≤ (α + β) / 2 + γ := by linarith
  rw [capture_optimum_iff ha hb hk hJ h₀ hl, ← bestDephasing_add]
  constructor <;> intro h <;> linarith

/-- The balance equations themselves force a constant capture when source loss
vanishes. This does not presume the rational formula is defined at zero flow. -/
theorem integrated_source_loss_zero {β κ J l d P Q U V : ℝ}
    (h : IntegratedBalance 0 β J l d P Q U V) (hb : 0 < β) :
    κ * Q = κ / β := by
  have hs : 2 * J * V = 1 := by simpa using h.source
  have hq : β * Q = 1 := h.target.trans hs
  have hQ : Q = 1 / β :=
    (eq_div_iff (ne_of_gt hb)).2 (by simpa [mul_comm] using hq)
  rw [hQ, ← mul_div_assoc, mul_one]

/-- For a strictly interior optimum, an explicit higher decay has the same
capture as baseline, while the optimum strictly beats both. -/
theorem goldilocks_exact {α β κ J l₀ d : ℝ}
    (ha : 0 < α) (hb : 0 < β) (hk : 0 < κ) (hJ : J ≠ 0)
    (h₀ : 0 < l₀) (hd : l₀ < |d|) :
    |d| < d ^ 2 / l₀ ∧
    capture α β κ (conductance J l₀ d) =
      capture α β κ (conductance J (d ^ 2 / l₀) d) ∧
    capture α β κ (conductance J l₀ d) <
      capture α β κ (conductance J |d| d) := by
  have hdpos : 0 < |d| := lt_trans h₀ hd
  have hhigh : |d| < d ^ 2 / l₀ := by
    apply (lt_div_iff₀ h₀).2
    calc
      |d| * l₀ < |d| * |d| := mul_lt_mul_of_pos_left hd hdpos
      _ = d ^ 2 := by rw [← pow_two, sq_abs]
  have hid : l₀ * (d ^ 2 / l₀) = d ^ 2 := by
    rw [← mul_div_assoc]
    exact (div_eq_iff (ne_of_gt h₀)).2 (by ring)
  have heq := (capture_equal_iff ha hb hk hJ h₀ (lt_trans hdpos hhigh)).2 (Or.inr hid)
  have hc := conductance_strict_optimum (d := d) hJ h₀ le_rfl
    (by simpa [bestDecay, max_eq_right hd.le] using ne_of_lt hd)
  rw [bestDecay, max_eq_right hd.le] at hc
  exact ⟨hhigh, heq, capture_strict ha hb hk (conductance_pos hJ h₀).le hc⟩

/-- If source loss vanishes, any positive flow gives the same capture. -/
theorem source_loss_zero_plateau {β κ w : ℝ} (hb : 0 < β) (hw : 0 < w) :
    capture 0 β κ w = κ / β := by
  unfold capture
  field_simp [ne_of_gt hb, ne_of_gt hw]
  ring

/-- Resonance makes the optimum boundary dephasing. -/
theorem resonance_boundary {l₀ : ℝ} (h₀ : 0 ≤ l₀) : bestDephasing l₀ 0 = 0 := by
  unfold bestDephasing
  rw [abs_zero, max_eq_left]
  linarith

/-- No coupling gives zero sink capture in the rational expression. -/
theorem zero_coupling_capture (α β κ l d : ℝ) :
    capture α β κ (conductance 0 l d) = 0 := by
  simp [capture, conductance]

/-- Exact toy control: α=1, β=2, κ=1, J=1, d=3. No empirical inputs.
Capture at γ=0 and γ=9/2 is 2/21; at γ=3/2 it is 1/9. -/
theorem interior_control :
    bestDephasing (3 / 2 : ℝ) 3 = 3 / 2 ∧
    capture 1 2 1 (conductance 1 (3 / 2) 3) = 2 / 21 ∧
    capture 1 2 1 (conductance 1 3 3) = 1 / 9 ∧
    capture 1 2 1 (conductance 1 6 3) = 2 / 21 ∧
    (2 / 21 : ℝ) < 1 / 9 := by
  norm_num [bestDephasing, capture, conductance, max_def]

end TwoSiteTransport
