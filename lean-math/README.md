# Lean math

All the Lean 4 proofs of P-System. Every theorem in the history of the
repository is here and builds.

| Folder | What it is | Builds against |
|---|---|---|
| `current-model/` | The current model (until 2026-12-03 in `formal/lean`). Its theorems carry the labels of `docs/PROOF-OBLIGATIONS.md`; tests, CI and the pre-commit hook build it | itself |
| `previous-model/` | The model at tag `pre-lean-cleanup` (248 theorems), plus the first statement of R1.5 | itself |
| `closure-retry/` | `QuorumClosureRetry.lean` (7 theorems) and `closure_unique`, removed by commit `a7ef3c0` | `current-model`, by path |

`previous-model/` and `closure-retry/` are archives: each has an
`ARCHIVE.md` with its history, its status and how to build it. Their
theorems are not claims about the current model or implementation, and
carry no `FORMAL`, `CONDITIONAL` or `OPEN` label.

Every folder is a separate Lake project:

```sh
cd lean-math/current-model && lake build
cd lean-math/closure-retry && lake build
cd lean-math/previous-model && lake build
```

For the R17 modules of `previous-model`, see its `ARCHIVE.md`.
