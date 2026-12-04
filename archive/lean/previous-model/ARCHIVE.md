# Archive: the Lean model before the 2026-11-03 cleanup

This folder is the whole `formal/lean` project (now `lean-math`) as it was at tag
`pre-lean-cleanup` (commit `e10f4a4`), restored unchanged on 2026-12-02 so
that every proof written for P-System stays in the repository and on
GitHub, not only behind a tag. The file `README.md` next to this one is the
README of that time, kept as it was.

It holds P01–P16, `Refinement.lean`, the 13 R17 modules, the R17 check
files and the earlier `Basic.lean`, `Soundness.lean`, `Completeness.lean`,
`Convergence.lean`, `Agreement.lean` and `Derive.lean`: 248 `theorem` or
`lemma` declarations.

## Status

These theorems are machine-checked, with no `sorry`, `admit`, `axiom` or
`native_decide`. They are **not** claims about the current model or the
current implementation. Commit `6329e99` removed them from `formal/lean`
after a theorem-by-theorem review: most were restatements, definitional
lemmas or conditional results, and the R17 and `Refinement.lean` results
that use `Acyclic` or the closure predicates are vacuous, because those
hypotheses hold only for events without parents. The review, with counts
per group and the defect of `CausalBefore`, is in
`docs/PROOF-OBLIGATIONS.md`, section "History: review and removal of the
earlier model". The labels there (`FORMAL`, `CONDITIONAL`, `OPEN`) apply to
`lean-math` only, not to this folder.

`PSystem/R15FirstVersion.lean` was added on 2026-12-03 and is not part of
the tag. It holds `R1_5_acyclicity_required_for_order`, the first statement
of R1.5 (commit `807c586`), which commit `d4eb0c3` replaced the same day
with `R1_5_topological_order_implies_acyclicity`. It only returns its
hypothesis, so it is not a result; it is here so that every theorem of the
history is in the repository. Build it with
`lake build PSystem.R15FirstVersion`.

`PSystem/CausalBeforeDefect.lean` was added on 2026-12-03 and is not part of
the tag either. On the unchanged definitions of `Basic.lean` and
`Refinement.lean` it proves the defect described in
`docs/PROOF-OBLIGATIONS.md`: `Acyclic`, `CausallyClosedKnowledge` and
`TopologicalOrder` each force every event of the list to have no parents
(`acyclic_forces_no_parents`, `parent_closed_forces_no_parents`,
`topological_order_forces_no_parents`). The document named the first two
before they were in the repository. Build it with
`lake build PSystem.CausalBeforeDefect`.

## Build

This is a separate Lake project with the same toolchain
(`leanprover/lean4:v4.34.1`). `PSystem.lean` does not import every R17
module, so build them by name:

```sh
cd archive/lean/previous-model
lake build
lake build $(ls PSystem/*.lean | sed 's/\.lean$//; s#/#.#')
lake env lean R17CausalSequenceCheck.lean
lake env lean R17OrderInvariantCheck.lean
lake env lean R17SequenceInvariantCheck.lean
lake env lean AuditPSystem.lean   # #print axioms
```

Checked on 2026-12-02: all of it builds, and `AuditPSystem.lean` shows no
`sorryAx`, only `propext`, `Classical.choice` and `Quot.sound`.
