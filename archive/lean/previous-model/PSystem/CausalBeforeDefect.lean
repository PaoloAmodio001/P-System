import PSystem.Basic
import PSystem.Refinement

/-!
# The defect of `CausalBefore` in the earlier model

`docs/PROOF-OBLIGATIONS.md`, section "Defect of `CausalBefore`", states that
in this model `Acyclic` and the closure predicates hold only for lists of
events without parents. The two theorems below prove it on the definitions
of `Basic.lean` and `Refinement.lean`, unchanged from tag `pre-lean-cleanup`.

They were added on 2026-12-03: the document named them, but they were not in
the repository. They are not claims about `lean-math`.
-/

namespace PSystem

/-- The event outside the list that closes the cycle: id `p`, parent `child`. -/
def cycleWitness (p : EventId) (child : Event) (nonce : Nonce := 0) : Event :=
  { id := p, sender := "", receiver := "", amount := 0, nonce := nonce,
    parents := [child.id] }

/--
`Acyclic` forces every event of the list to have no parents.

If `p ∈ e.parents`, the event `cycleWitness p e` is a direct parent of `e`
(its id is `p`) and `e` is a direct parent of it (its parents are `[e.id]`),
so `CausalBefore e e`.
-/
theorem acyclic_forces_no_parents
    (events : List Event)
    (hacyclic : Acyclic events) :
    ∀ e, e ∈ events → e.parents = [] := by
  intro e he
  cases hparents : e.parents with
  | nil => rfl
  | cons p rest =>
      exfalso
      have hx_e : DirectParent (cycleWitness p e) e := by
        simp [DirectParent, cycleWitness, hparents]
      have he_x : DirectParent e (cycleWitness p e) := by
        simp [DirectParent, cycleWitness]
      exact hacyclic e he
        (CausalBefore.trans (CausalBefore.direct he_x) (CausalBefore.direct hx_e))

private theorem le_foldr_max (l : List Nat) :
    ∀ n, n ∈ l → n ≤ l.foldr max 0 := by
  induction l with
  | nil => intro n hn; simp at hn
  | cons a rest ih =>
      intro n hn
      simp only [List.mem_cons] at hn
      simp only [List.foldr]
      rcases hn with rfl | hn
      · exact Nat.le_max_left _ _
      · exact Nat.le_trans (ih n hn) (Nat.le_max_right _ _)

/--
Closure under `DirectParent` forces every event of the list to have no parents.

If `p ∈ e.parents`, every event with id `p` is a direct parent of `e`, so the
closure would put in the list the event `cycleWitness p e n` for every nonce
`n`. One nonce above all the nonces of the list is enough for a contradiction.
-/
theorem parent_closed_forces_no_parents
    (events : List Event)
    (hclosed : CausallyClosedKnowledge events) :
    ∀ e, e ∈ events → e.parents = [] := by
  intro e he
  cases hparents : e.parents with
  | nil => rfl
  | cons p rest =>
      exfalso
      let n := (events.map Event.nonce).foldr max 0 + 1
      have hdirect : DirectParent (cycleWitness p e n) e := by
        simp [DirectParent, cycleWitness, hparents]
      have hmem := hclosed e he (cycleWitness p e n) hdirect
      have hle : (cycleWitness p e n).nonce ≤ (events.map Event.nonce).foldr max 0 :=
        le_foldr_max _ _ (List.mem_map_of_mem hmem)
      simp only [cycleWitness, n] at hle
      exact Nat.lt_irrefl _ (Nat.lt_of_lt_of_le (Nat.lt_succ_self _) hle)

/--
A topological order forces every event of the list to have no parents:
`R1_5_topological_order_implies_acyclicity` gives `Acyclic`, then
`acyclic_forces_no_parents`.
-/
theorem topological_order_forces_no_parents
    (events : List Event)
    (pos : Position)
    (horder : TopologicalOrder events pos) :
    ∀ e, e ∈ events → e.parents = [] :=
  acyclic_forces_no_parents events
    (R1_5_topological_order_implies_acyclicity events pos horder)

end PSystem
