import QuorumReports
import QuorumTightness

namespace PSystem.QuorumGovernance

/-!
# What the governance can still do, for every committee (obligation O7)

The governance signs the order that names the next committee. `QuorumReports.lean` shows that
an order passes only with a quorum of reports, and that an honest member reports for one order.
Two questions were answered there only for `n = 4`. Here they are answered for every `n` and `q`,
and in both directions.

- `two_orders_block_exact`: a governance that signs two orders can split the reports so that no
  order ever reaches a quorum, if and only if `n + 1 < 2q`. This holds for the standard committee
  `n = 3f+1`, `q = 2f+1`, for every `f ≥ 1`: an equivocating governance can stop the chain of
  epochs for good. `two_orders_can_block`, for `n = 4`, is one case.
- `two_orders_pass_exact`: with `k` faulty members, two orders can both reach a quorum of reports
  if and only if `q ≤ n` and `2q ≤ n + k`. So `order_unique` cannot be weakened: below its bound
  an equivocating governance cannot get two committees, at the bound it can.

What remains a hypothesis of trust, and no theorem removes: which committee the order names. The
field `Epoch.safe` asks `n + |F| < 2q` of each named committee, and `quorum_bound_complete`
(`QuorumTightness.lean`) shows that a committee outside that bound can fork. So the governance
can never cause a fork through equivocation alone, only by naming a committee with too many
faulty members; through equivocation it can stop progress.

`reached reported c` counts the members that can still report for `c`: here the reports of
faulty members are counted as the attacker likes, since they can always join or refuse.
-/

open PSystem PSystem.Quorum PSystem.QuorumTightness

/-- The members that can still report for order `c`. -/
def reached {n : Nat} (reported : Fin n → Option Nat) (c : Nat) : Nat :=
  ((List.finRange n).filter (canReport reported c)).length

/-- Members below `a` reported for order `0`, the others for order `1`. -/
def splitAt (n a : Nat) : Fin n → Option Nat := fun x => if x.val < a then some 0 else some 1

theorem length_filter_finRange (n : Nat) (p : Nat → Bool) :
    ((List.finRange n).filter fun x => p x.val).length = (List.range n).countP p := by
  rw [← List.countP_eq_length_filter, countP_finRange]

theorem reached_split_zero (n a : Nat) : reached (splitAt n a) 0 = min n a := by
  have hp : canReport (splitAt n a) 0 = fun x : Fin n => decide (0 ≤ x.val ∧ x.val < a) := by
    funext x
    by_cases hx : x.val < a <;> simp [canReport, splitAt, hx]
  rw [reached, hp, length_filter_finRange n (fun i => decide (0 ≤ i ∧ i < a)),
    countP_range_between 0 a n (Nat.zero_le _)]
  omega

theorem reached_split_one (n a : Nat) : reached (splitAt n a) 1 = n - min n a := by
  have hp : canReport (splitAt n a) 1 =
      fun x : Fin n => decide (a ≤ x.val ∧ x.val < n + a) := by
    funext x
    have := x.isLt
    by_cases hx : x.val < a <;> simp [canReport, splitAt, hx] <;> omega
  rw [reached, hp, length_filter_finRange n (fun i => decide (a ≤ i ∧ i < n + a)),
    countP_range_between a (n + a) n (by omega)]
  omega

theorem reached_split_other (n a c : Nat) (h0 : c ≠ 0) (h1 : c ≠ 1) :
    reached (splitAt n a) c = 0 := by
  have hnil : (List.finRange n).filter (canReport (splitAt n a) c) = [] := by
    refine List.filter_eq_nil_iff.mpr fun x _ => ?_
    have h0' : (0 : Nat) ≠ c := fun h => h0 h.symm
    have h1' : (1 : Nat) ≠ c := fun h => h1 h.symm
    by_cases hx : x.val < a <;> simp [canReport, splitAt, hx, h0', h1']
  rw [reached, hnil]
  rfl

/-- Split at `q - 1`, no order reaches a quorum when `n + 1 < 2q`. -/
theorem split_blocks {n q : Nat} (h : n + 1 < 2 * q) (c : Nat) :
    reached (splitAt n (q - 1)) c < q := by
  by_cases h0 : c = 0
  · subst h0; rw [reached_split_zero]; omega
  by_cases h1 : c = 1
  · subst h1; rw [reached_split_one]; omega
  rw [reached_split_other n _ c h0 h1]
  omega

/-- When every member reported for one of two orders and `2q ≤ n + 1`, one of the two orders
reaches a quorum: there are not enough members to keep both below it. -/
theorem two_orders_one_reaches {n q : Nat} {reported : Fin n → Option Nat} {c₀ c₁ : Nat}
    (hall : ∀ x, reported x = some c₀ ∨ reported x = some c₁) (h : 2 * q ≤ n + 1) :
    q ≤ reached reported c₀ ∨ q ≤ reached reported c₁ := by
  have hsum := length_filter_add_filter_not (canReport reported c₀) (List.finRange n)
  have hle : ((List.finRange n).filter fun x => !canReport reported c₀ x).length ≤
      reached reported c₁ := by
    rw [reached, ← List.countP_eq_length_filter, ← List.countP_eq_length_filter]
    refine List.countP_mono_left fun x _ hx => ?_
    rcases hall x with h₀ | h₁
    · simp [canReport, h₀] at hx
    · simp [canReport, h₁]
  rw [List.length_finRange] at hsum
  unfold reached at hle ⊢
  omega

/--
A governance that signs two orders can block the next committee for good, by splitting the
reports, if and only if `n + 1 < 2q`. Every member is honest and reported for one of the two
orders: faulty members that refuse to report only make blocking easier.
-/
theorem two_orders_block_exact (n q : Nat) :
    (∃ reported : Fin n → Option Nat, (∀ x, reported x = some 0 ∨ reported x = some 1) ∧
      ∀ c, reached reported c < q) ↔ n + 1 < 2 * q := by
  constructor
  · rintro ⟨reported, hall, hblock⟩
    refine Classical.byContradiction fun hno => ?_
    rcases two_orders_one_reaches hall (by omega : 2 * q ≤ n + 1) with h | h
    · exact Nat.lt_irrefl _ (Nat.lt_of_le_of_lt h (hblock 0))
    · exact Nat.lt_irrefl _ (Nat.lt_of_le_of_lt h (hblock 1))
  · intro h
    refine ⟨splitAt n (q - 1), fun x => ?_, split_blocks h⟩
    by_cases hx : x.val < q - 1 <;> simp [splitAt, hx]

/-- The standard committee: for every `f ≥ 1`, a governance that signs two orders can block
`n = 3f+1` with `q = 2f+1`. -/
theorem two_orders_can_block_every_f {f : Nat} (hf : 1 ≤ f) :
    ∃ reported : Fin (3 * f + 1) → Option Nat,
      (∀ x, reported x = some 0 ∨ reported x = some 1) ∧
      ∀ c, reached reported c < 2 * f + 1 :=
  (two_orders_block_exact (3 * f + 1) (2 * f + 1)).mpr (by omega)

/-! ## Two committees for one epoch -/

/--
With `k` faulty members, two orders can both reach a quorum of reports if and only if a quorum
exists (`q ≤ n`) and `2q ≤ n + k`. Below that bound `order_unique` gives one committee; at the
bound there is a run with two.
-/
theorem two_orders_pass_exact {n q k : Nat} (hk : k ≤ n) :
    (∃ (reported : Fin n → Option Nat) (faulty R₁ R₂ : List (Fin n)),
      faulty.Nodup ∧ faulty.length = k ∧
      ReportsFor q reported faulty R₁ 0 ∧ ReportsFor q reported faulty R₂ 1) ↔
    q ≤ n ∧ 2 * q ≤ n + k := by
  constructor
  · rintro ⟨reported, faulty, R₁, R₂, _, hlen, h₁, h₂⟩
    have hqn : q ≤ n := by
      have := nodup_length_le_of_subset h₁.1 fun x _ => List.mem_finRange x
      rw [List.length_finRange] at this
      exact Nat.le_trans h₁.2.1 this
    refine ⟨hqn, Classical.byContradiction fun hno => ?_⟩
    have := order_unique (by omega : n + faulty.length < 2 * q) h₁ h₂
    exact absurd this (by decide)
  · rintro ⟨hqn, hq⟩
    have hfl : (faultyOf n k).length = k := by
      rw [faultyOf, length_between (Nat.zero_le _) hk]; omega
    have hA : (signersA n q).length = q := by
      rw [signersA, length_between (Nat.zero_le _) hqn]; omega
    by_cases hkq : k < q
    · refine ⟨splitAt n q, faultyOf n k, signersA n q, signersB n q k, nodup_between _ _ _,
        hfl, ⟨nodup_between _ _ _, by omega, ?_⟩, ⟨nodup_signersB (Nat.le_of_lt hkq), ?_, ?_⟩⟩
      · intro x hx _
        have : x.val < q := (mem_between.mp hx).2
        simp [splitAt, this]
      · rw [signersB, List.length_append, length_between (Nat.zero_le _) (by omega),
          length_between (by omega) (by omega)]
        omega
      · intro x hx hxf
        rcases List.mem_append.mp hx with hx | hx
        · exact absurd hx hxf
        · have : ¬ x.val < q := by rw [mem_between] at hx; omega
          simp [splitAt, this]
    · have hall : ∀ x, x ∈ signersA n q → x ∈ faultyOf n k := fun x hx =>
        mem_between.mpr ⟨Nat.zero_le _, by have := (mem_between.mp hx).2; omega⟩
      refine ⟨splitAt n q, faultyOf n k, signersA n q, signersA n q, nodup_between _ _ _, hfl,
        ⟨nodup_between _ _ _, by omega, fun x hx hxf => absurd (hall x hx) hxf⟩,
        ⟨nodup_between _ _ _, by omega, fun x hx hxf => absurd (hall x hx) hxf⟩⟩

end PSystem.QuorumGovernance
