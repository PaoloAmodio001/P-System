# Changelog

The only release is 1.0.0. The earlier tags and releases (0.1.0, 0.1.1, 1.0.0-rc1) were removed, so that no other
version can be taken by mistake.

## Unreleased

- **Liveness from the request to every honest node, given delivery.** `lean-math/QuorumDelivery.lean`:
  `honest_sender_executes_everywhere` says that an honest sender's request that reaches `q` validators, with the
  certificate of their signatures delivered to each honest node when the event can run there, is executed by every
  honest node. `NoConflict` and `SingleVersion` are no longer hypotheses about the network or all the locks: both
  follow from the honesty of the one sender concerned (`noConflict_of_honest_sender`,
  `old_keys_no_double_spend_signed`). A run of four validators shows the hypotheses can hold together.
- **What a governance that signs two orders can do, exactly.** `lean-math/QuorumGovernance.lean`: it can stop the
  chain of epochs if and only if `n + 1 < 2q` (`two_orders_block_exact`, so for every standard committee), and it
  gets two committees if and only if `2q ≤ n + k` (`two_orders_pass_exact`, the converse of `order_unique`).
  `two_orders_can_block` was for `n = 4` only.
- **The bound of the quorum is exact, for every committee.** `lean-math/QuorumTightness.lean` (26 theorems):
  with `k` faulty validators out of `n`, every run is safe if and only if `n + k < 2q` or at most one validator is
  honest (`quorum_bound_complete`); when `2q ≤ n + k` a run with no forged signature makes two honest nodes execute
  two versions of one spend (`fork_without_quorum_intersection`, `fork_with_faulty_quorum`). The forks with quorum `2f` and with `f+1` faulty validators, which were
  witnesses for `n = 4` only, now hold for every `f ≥ 1`, and so do the forks with one forged signature
  and with a faulty receiver. No existing statement changed.
- **Tests that stopped under a mutation now fail in time.** `tests/deadline.py`: five mutations were detected only by
  the two-minute limit of the mutation runner; the calls they block now have a deadline of 10 to 20 seconds.
- **The Lean proofs are in `lean-math/`, and nothing else is.** The 28 modules of the model, which were in
  `formal/lean/PSystem/`, are now files of `lean-math/`, imported by their own name (`import Quorum`). The Lake
  configuration is at the root (`lake build`); the drivers of the differential tests and the axiom audit are the Lake
  package `tests/lean/`; the archived proofs are in `archive/lean/`. No statement, definition or proof changed. The
  shared library is `.lake/build/lib/libPSystem_PSystem.so`. See `docs/LEAN.md`.
- **Events with data.** An optional canonical JSON field `data`, bound into the id and the signature;
  empty data leaves every existing id unchanged. Mission records (`sdk/mission.py`), `GET /v1/records`,
  and `lean-math/QuorumPayload.lean` (7 theorems). See `docs/MISSION-RECORDS.md`.
- **A satcom digital-thread example.** `examples/satcom_digital_thread.py`: suppliers, prime and test
  facility certify records on four nodes, an auditor rebuilds the chain. See `docs/SATCOM-DIGITAL-THREAD.md`.
- **What it is for.** A section of the README says that the protocol does not depend on the application, with
  certified evidence across companies and allocation by an owner as examples, and the limit of the second.

## 1.0.0

- **Rounds end a split vote.** With all `n` votes of round 0 a version is decided at once; otherwise `2f+1` votes prepare it,
  `2f+1` precommits decide it, and after a timeout rounds with a rotating leader decide one version (`decisions_agree`,
  `good_round_decides` in `QuorumRounds.lean`). Before them a nonce whose votes split stayed locked for good.
- **The decisions of the node are Lean code.** The vote lock, the execution of a certificate and the steps of a round are
  the definitions of the model, compiled into a shared library and called by the node (`network/quorum/lean_core.py`);
  `CoreExec.lean` proves that what Python passes is enough. The Docker image builds the library with the pinned toolchain.
- **Decisions survive a restart** (store schema 8), and an epoch closes after its members waited up to 8 seconds for their
  open keys, reporting every version they voted for in any round.
- **A prepare is sent on once**, and a sync carries decisions only: a prepare taken as a decision could halt a node.
- **The historical mode without a committee is removed**, with the modules of `core/` that only it used, and
  `network/quorum.py` is split into `network/quorum/`.
- **Campaigns on four virtual machines** (`scripts/vm_lab.py`): latency, loss, corruption, partitions, crashes, power cuts,
  a Byzantine validator and a sender that signs two versions, for hours.
- **Snapshot locks are signed by their sender.** `SnapshotAttestation` version 2 checks each lock as the reports of a closure
  do, so a faulty signer cannot lock a nonce its sender never signed. Store schema 7; older stores migrate on opening, and a
  lock that cannot be signed still refuses votes.
- **The asset rule is in `auth`, as in the model.** A transfer across assets gets no vote; derivation and execution do not
  look at assets. The API answers 422 `SUPPLY_VIOLATION`.
- **The vote follows the model:** `auth && voteAllowed`. Whether an event can run matters only when its certificate is
  executed; a certificate for an event that can never run is kept, to detect conflicts, and never executed.
- **Vote requests are sent again**, within limits, for events with no certificate, and what a node gathers survives a restart
  (store schema 6). Metrics: `psystem_events_gathering`, `psystem_gathering_oldest_seconds`,
  `psystem_vote_requests_resent_total`, `psystem_connections_replaced_total`, `psystem_nonce_locked_permanently_total`.
- **A `SNAPSHOT_REQUEST` costs the peer** in proportion to the derivation it causes, plus a bad signature's worth for a
  digest that does not derive; an attestation already given is answered from memory.
- **`GET /v1/certificates/{id}`** reads an index by event id, no longer the whole log under the lock of the node.
- **Wallet:** `next_nonce` and `unfinished` query an index on `CAST(nonce AS INTEGER)` instead of reading the whole journal;
  the wallet signs nonces from 0 to `2**63 - 1`.
- Readiness probe `/readyz`, `psystem validate` to check a configuration before starting, request correlation and retries in the API, an audit log with its chain
  checked at startup, signing keys refused when readable by others.
- **Quorum mode**: a committee of `3f+1` validators, durable vote lock, halt with a proof on two conflicting decisions,
  synchronization of decisions between nodes.
- **Epochs**: governance of `k` of `m`, closures as an order of governance and any quorum of reports, locks carried from epoch
  to epoch, members that change and rotate keys; a certificate of an ended committee counts only for an event in the locks.
- **Snapshots** signed by a quorum, with optional pruning of certificates, of votes of ended epochs and of locks under a floor.
- **Optional `n = 5f+1`, `q = 4f+1`** (`psystem genesis --unlock`), which frees split nonces at the end of an epoch.
- **Assets** as accounts `owner/issuer.name.supply`, with a fixed supply and no change to the event format.
- **Service**: the `psystem` command, HTTP API `/v1` with optional TLS, tokens, rate limit and bounded connections, Prometheus
  metrics and alerts, JSON logs, strict configuration, `Dockerfile`, systemd unit, backup and a restore that abstains from
  voting until the next epoch.
- **Transport**: mutual TLS 1.3 between nodes, node id checked against the certificate, a queue and a writer per peer,
  pacing, limits on handshakes, frames and buffered certificates, a revocation list.
- **Keys**: encrypted at rest, or in a separate signer process with its own vote lock.
- **SDK**: `Wallet`, which cannot sign two events for one nonce, and `ChainVerifier`, a light client.
- **Lean 4 model** of the protocol and its theorems: see `docs/PROOF-OBLIGATIONS.md`.
