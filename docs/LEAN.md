# Lean 4 proofs

Every Lean 4 proof of P-System is in the repository and builds.

| Folder | What it is | Build |
|---|---|---|
| `lean-math/` | The current model and its proofs, and nothing else: 29 modules, 296 theorems. Their labels are in `docs/PROOF-OBLIGATIONS.md`. Until 2026-12-03 the model was in `formal/lean` | `lake build`, from the root of the repository |
| `tests/lean/` | The Lean tests, a separate Lake package that requires the model: the drivers of the differential tests and the axiom audit `AuditPSystem.lean` | `cd tests/lean && lake build` |
| `archive/lean/previous-model/` | The model at tag `pre-lean-cleanup` (248 theorems), plus the first statement of R1.5 and the proof of the defect of `CausalBefore` (`PSystem/CausalBeforeDefect.lean`) | `cd archive/lean/previous-model && lake build` |
| `archive/lean/closure-retry/` | `QuorumClosureRetry.lean` (7 theorems) and `closure_unique`, removed by commit `a7ef3c0`. It requires the current model | `cd archive/lean/closure-retry && lake build` |

The Lake configuration of the model (`lakefile.toml`, `lean-toolchain`, `lake-manifest.json`) is at the root of the
repository, so that `lean-math/` holds only the model and its proofs. Modules are named after their file: `import Quorum`
for `lean-math/Quorum.lean`. Declarations stay in the namespace `PSystem`.

The node calls part of the model as compiled code: `lake build PSystem:shared` builds `.lake/build/lib/libPSystem_PSystem.so`,
loaded by `network/quorum/lean_core.py`.

Axiom audit:

```sh
cd tests/lean
lake env lean AuditPSystem.lean > audit.log && python ../../scripts/check_axioms.py audit.log
```

The folders under `archive/lean/` are archives: each has an `ARCHIVE.md` with its history, its status and how to build
it. Their theorems are not claims about the current model or implementation, and carry no `FORMAL`, `CONDITIONAL` or
`OPEN` label. For the R17 modules of `previous-model`, see its `ARCHIVE.md`.

The existence of a Lean file is not a proof: only declarations accepted by the Lean kernel count as machine-checked, and
a theorem about the model does not establish that the Python implementation refines it.
