# Lean math

This folder holds the Lean 4 proofs that are no longer part of the current
model, kept so that every theorem in the history of the repository is still
here and still builds. The current model, with the theorems that carry
labels in `docs/PROOF-OBLIGATIONS.md`, stays in `formal/lean/`: tests, CI and
the pre-commit hook build it from there.

| Folder | What it is | Builds against |
|---|---|---|
| `previous-model/` | `formal/lean` at tag `pre-lean-cleanup` (248 theorems), plus the first statement of R1.5 | itself |
| `closure-retry/` | `QuorumClosureRetry.lean` (7 theorems) and `closure_unique`, removed by commit `a7ef3c0` | `formal/lean`, by path |

Each folder has an `ARCHIVE.md` with its history, its status and how to
build it. None of these theorems is a claim about the current model or
implementation, and none carries a `FORMAL`, `CONDITIONAL` or `OPEN` label.

Every folder is a separate Lake project:

```sh
cd lean-math/closure-retry && lake build
cd lean-math/previous-model && lake build
```

For the R17 modules of `previous-model`, see its `ARCHIVE.md`.
