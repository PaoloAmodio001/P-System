import PSystem.Refinement

namespace PSystem

/-!
# `R1_5_acyclicity_required_for_order`

The first statement of R1.5, from commit `807c586`. Commit `d4eb0c3`, the same day, replaced it
with `R1_5_topological_order_implies_acyclicity` in `Refinement.lean`, which proves acyclicity from
the order. This first version only returns its hypothesis `hacyclic`: it is not a result, and is
kept here only so that no theorem of the history is missing.
-/

theorem R1_5_acyclicity_required_for_order
    (events : List Event)
    (position : Position)
    (hacyclic : Acyclic events)
    (_horder : TopologicalOrder events position) :
    Acyclic events := by
  exact hacyclic

end PSystem
