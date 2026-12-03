# Architecture

P-System is a registry of single-owner state. Each account has one owner, who orders its own
operations with nonces. A fixed committee certifies events and nobody orders them globally. That is
why no consensus is needed, and also why shared state cannot be expressed: see "Limits".

## Components

| Component | Files | Role |
|---|---|---|
| Events and state | `core/event.py`, `core/state.py`, `core/derive.py` | Canonical form, SHA-256 identity, deterministic state |
| Certificates and epochs | `core/attestation.py` | `Committee`, `Vote`, `QuorumCertificate`, `Governance`, `EpochChange`, `EpochReport`, `EpochClosure`, `Snapshot` |
| Durable state of a validator | `network/quorum/store.py`, `SqliteVoteStore` | Votes, locks, log, closures, snapshot and what pruning removed, one order per epoch for each member, proof of a halt |
| Protocol of an honest node | `network/quorum/replica.py`, `QuorumReplica`; `network/quorum/driver.py`, `QuorumDriver` | Turns messages into messages. No network, no threads |
| Node | `network/node.py`, `network/node_server.py` | Connections, reconnection, synchronization, serialization of calls |
| Transport | `network/secure_transport.py`, `network/peer_connection.py` | Mutual TLS 1.3, framing, send deadlines, full-duplex |
| Service | `network/service.py`, `network/deployment.py`, `network/cli.py` | HTTP API, metrics, logs, configuration, the `psystem` command |
| Client | `sdk/client.py` | Wallet that cannot equivocate by accident, API client, light client |
| Model and proofs | `lean-math/current-model/` | The protocol in Lean 4 and the theorems about it |

Every node runs with a committee. The historical mode without one (`quorum=None`) has been removed,
with the modules of `core/` that only it used.

## The path of an event

1. An application signs a transfer. `Wallet` writes it to disk first.
2. `POST /v1/transfers` reaches a node, which becomes the aggregator of that event.
3. The node checks the signature, votes durably, and asks the others (`VOTE_REQUEST`).
4. Each honest validator votes for the first alternative of that `(sender, nonce)`: durably, then
   signs (`VOTE`). A vote is a lock, not an execution.
5. With all `n` valid votes the aggregator broadcasts a `CERTIFICATE`: a decision, the fast path. With
   `2f+1` it broadcasts a prepare certificate, and each validator that receives one sends it on once
   with its precommit (`ROUND_VOTE`); `2f+1` precommits are a decision.
6. Each node executes a decision when it is causally ready and valid on its state. The state is a
   function of the set of decided events. Order of arrival does not matter.
7. A node left behind asks with `CERTIFICATE_SYNC_REQUEST`, on connecting and at intervals. A sync
   carries decisions only.

When the votes split between two versions of a spend and no value gets `2f+1`, each validator moves to
round 1 at a timeout and reports to all (`NEW_ROUND`); the leader of the round proposes a value the
reports justify (`PROPOSAL`), and the round goes on as above (`docs/PROTOCOL.md`, Rounds). The rules of
a round are not written in Python: the node calls the definitions of `lean-math/current-model/PSystem/QuorumRounds.lean`,
compiled to a shared library (`network/quorum/lean_core.py`).

## Threads and locks

Each connection has one reader thread. All the calls into the driver and the store hold
`Node._state_lock`, and sending happens after it is released, so a peer that does not read cannot
stop the node. On a TLS socket a read and a write can proceed from different threads, because no two
calls are inside the SSL object at once (`DuplexTLSStream`).

## Durability

Each vote is committed with `synchronous=EXTRA` before its signature exists. Messages already received
on a connection share one transaction, and nothing is sent until it commits. If a commit fails, nothing
is sent, and what the driver did in memory is rebuilt from the file.

## Limits

- **Only single-owner state.** Consensus number `k` for a shared object with `k` writers (Guerraoui et
  al., PODC 2019). Order books, auctions and shared counters do not fit, and this design cannot make
  them fit.
- **Only transfers.** Each transfer moves one asset (accounts `owner/issuer.name.supply`); objects with their own state are not implemented.
- **Committee members see all events.** There is no confidentiality between them.
- **Rejoining after a halt takes people.** See `docs/OPERATIONS.md`.
