# Archive: `QuorumClosureRetry.lean`

`PSystemArchive/QuorumClosureRetry.lean` is the module
`formal/lean/PSystem/QuorumClosureRetry.lean` as it was before commit
`a7ef3c0` (2026-11-05), which removed it when the retry of a closure was
reworked into `QuorumReports.lean`. It is restored unchanged here, except
for its place, on 2026-12-02, so that its seven theorems stay in the
repository:

`lists_meet`, `adopted_some_of_mem`, `blocking_closure_is_seen`,
`adopted_is_voted`, `retry_gets_every_vote`, `split_closures_block`,
`split_votes_are_two_closures`.

## Status

The module is machine-checked against the **current** `formal/lean` model:
this Lake project requires it by path and builds the module on top of
`PSystem.QuorumSafety`. No `sorry`, `admit`, `axiom` or `native_decide`;
`#print axioms` shows only `propext`, `Classical.choice` and `Quot.sound`.

It is not part of `formal/lean` and carries no label in
`docs/PROOF-OBLIGATIONS.md`. The protocol it describes, a proposer that
adopts the closure members report, was replaced by the reports of
`QuorumReports.lean`. As the module itself says, it is liveness with
delivery as a hypothesis, and `split_closures_block` shows two closures can
block each other for good.

## Build

```sh
cd archive/formal-lean-closure-retry
lake build
```
