# Wire protocol, version 1 of this document

Applies to `network/message.py`. Handshake version: `network/handshake.py`. Nodes with another
version refuse each other during the handshake.

## Transport

TLS 1.3 only, with a client certificate required on both sides, from one authority. A frame is a
4-byte big-endian length and a JSON object, at most 16 MiB. A node closes the connection on a frame it
cannot read.

The first message each way is `HELLO`. The `node_id` must be a DNS name in the certificate of the peer,
checked by both sides, so a certificate is for one node.

## Canonical values

Every value has one accepted form, and anything else closes the connection:

- hexadecimal is lowercase with a fixed length: keys 64 digits, signatures 128, ids 64;
- `amount` and `nonce` are integers from `0` to `2^256 - 1`, and not booleans;
- objects have exactly the listed fields;
- `epoch` is left out when 0, otherwise an integer from `1` to `2^63 - 1`;
- `parents` are sorted on encoding.

An event is `{sender, receiver, amount, nonce, parents}`. In quorum mode `sender` is the `identity_id`
of the signing key: `sha256(public_key)`, in hexadecimal. Its id is the SHA-256 of its canonical form.

## Signatures

All Ed25519.

| What | Signed bytes |
|---|---|
| Event, by its sender | canonical form of the event |
| Vote | `"P-SYSTEM/QUORUM-VOTE/v1\0"`, committee id, canonical form |
| Order of governance | `"P-SYSTEM/EPOCH-CHANGE/v1\0"`, governance account, canonical JSON of the change |
| Report | `"P-SYSTEM/EPOCH-REPORT/v1\0"`, committee id, change id, digest of its votes |
| Closure vote | a vote on the closure event, below |

## Messages

| Type | Fields | Answer |
|---|---|---|
| `VOTE_REQUEST` | `transfer`, `public_key`, `signature` | `VOTE`, or nothing if refused |
| `VOTE` | `transfer`, `validator`, `signature` | |
| `CERTIFICATE` | `transfer`, `votes`, optional `epoch`, `phase`, `round`, `public_key`, `sender_signature` | |
| `ROUND_VOTE` | `phase` (`prevote` or `precommit`), `round`, `transfer`, `validator`, `signature`, optional `epoch`, `public_key`, `sender_signature` | |
| `NEW_ROUND` | `report`: `sender`, `nonce`, `round`, `validator`, `vote0`, `best`, `signature` | the decision, if this node holds one |
| `PROPOSAL` | `round`, `value` (a signed transfer), `reports`, `validator`, `signature` | |
| `CERTIFICATE_SYNC_REQUEST` | `frontier`: sorted `[sender, next_nonce]`; optional `epoch` | `EPOCH_CLOSURE`s, a `SNAPSHOT` if this node holds what is asked only inside one, then `CERTIFICATE_SYNC` |
| `CERTIFICATE_SYNC` | `certificates`, at most about 4 MiB | a new request if something new was learned |
| `EPOCH_CHANGE` | `change` | `EPOCH_REPORT` |
| `EPOCH_REPORT` | `change_id`, `report` | |
| `EPOCH_CLOSURE` | `closure`: `change`, `reports` | |
| `SNAPSHOT_REQUEST` | `epoch`, `digest`, `nonces` | `SNAPSHOT_VOTE`, or nothing if this member cannot derive it |
| `SNAPSHOT_VOTE` | `digest`, `attestation` | |
| `SNAPSHOT` | `snapshot`: `epoch`, `balances`, `nonces`, `ids`, `attestations` | a new request if it was taken |

A message of the right form that is not valid gets no answer and does not close the connection, since
anyone can send one. A batch of certificates stops at its first invalid one.

## Certificates

Valid when: the event is well formed, the signers are distinct members of the committee of its epoch,
at least `2f+1` of them, and **every** signature verifies, for the phase and round of the certificate,
also beyond the quorum.

A valid certificate **decides** when it holds the votes of round 0 of all `n` members, or the
precommits of `2f+1` in one round. Only a decision executes, and only decisions travel in
`CERTIFICATE_SYNC`. A valid certificate of `2f+1` to `n-1` votes of round 0, or of `2f+1` prevotes of a
round, is a **prepare**: the precommits follow it.

Two decisions for different events with one `(sender, nonce)`, or two prepares of one round, mean
more than `f` faulty members. A node stops for good and keeps both: see `docs/OPERATIONS.md`.

## Rounds

For each `(sender, nonce)` on its own, with `n = 3f+1` (`lean-math/current-model/PSystem/QuorumRounds.lean`):

1. Round 0 is the vote above. A validator that holds a prepare of the round it is in precommits it,
   and sends a prepare it receives on, once.
2. A validator that voted on a key and has no decision after a timeout (2 s, doubling up to 60 s) moves
   to the next round and sends `NEW_ROUND` to all: its vote of round 0 and the highest prepare it holds.
   It joins a higher round when `f+1` reports show one.
3. The leader of round `r` is member `(k + r) mod n`, with `k` from the hash of the key. With `2f+1`
   reports it proposes the value of the highest prepare among them; with none, a value that `f+1` of
   them voted in round 0; else any version signed by its sender.
4. A validator prevotes a proposal only if it comes from the leader and the reports justify it.
   `2f+1` prevotes are a prepare of the round, and the precommits follow as in step 1.

A node that has decided a key answers `NEW_ROUND` with the decision. A member that orders the end of
an epoch waits up to 8 s for its open keys, and its report adds every value it voted for in any round,
with its sender's signature: see `docs/PROOF-SCOPE.md` for what stays locked.

## Changing committee

1. Governance signs `EpochChange`, `threshold` of `members`, with at least 2 signatures.
2. Whoever proposes it sends `EPOCH_CHANGE`. Each member stops voting, durably, and answers with its
   report: all its votes of this epoch, each with the signature of its sender. **A member reports for one order per epoch, for good.**
3. With `2f+1` valid reports the closure exists: the order and those reports. `EPOCH_CLOSURE` installs the next committee on
   every node that verifies it. No vote on the closure, and no second round.
4. The events of the reports become locks, added to the earlier ones. A validator votes for `e` only if
   every lock on its `(sender, nonce)` is `e`.

**Two nodes can hold different closures of one epoch**, with different locks. That is safe: any quorum of reports holds every certified event (`closure_preserves_certified`), and the theorem holds with validators that hold different locks (`no_double_spend_any_closures`). The next committee is the same, because it comes from the order, and one order can have a quorum of reports (`order_unique`).

A certificate of an ended committee counts only for an event in the locks. Its keys can be stolen after the closure, and then
any signature verifies, while everything really certified is in the locks (`closure_preserves_certified`). A conflict over an
ended committee is logged and ignored: it does not halt the node. See `QuorumOldKeys.lean`, and its limit: a sender that signed
two versions, both reported, can have the wrong one taken with stolen keys.

So an event with no certificate and one alternative finishes when sent again in the next epoch, and an
equivocated one stays locked for good. `split_lock_ambiguous` shows no rule on the reports can avoid
that with `n = 3f+1`.

A proposer can die, and an order can get lost. A member that reported and sees no closure for 10 seconds sends the order again and collects the reports itself. Any number of nodes can do this at once: they gather subsets of the same reports, and each subset is good (`one_order_never_blocks`).

What remains: **a governance that signs two orders for one epoch** can split the reports, so that neither gets a quorum. That epoch then never closes, and voting has stopped (`two_orders_can_block`). It takes `threshold` keys of governance, and the two signatures are the proof. The protocol has no way out of it.

A closure can be larger than the frame of 16 MiB. `EPOCH_REPORT`, `EPOCH_CLOSURE`, `SNAPSHOT_REQUEST` and `SNAPSHOT`, and only
those, may travel as `FRAGMENT` frames (`network/fragments.py`): pieces of 8 MiB, next to each other on the connection, with
the SHA-256 of the whole message, up to 256 MiB in all. Anything else in between, a piece out of order or a wrong digest closes
the connection. With `n = 4` a closure takes about 1100 bytes per event, so the bound is near 240 000 events, and what matters
before it is time: `docs/BENCHMARKS.md`. Beyond the bound the log says "message too large to send" and the epoch cannot close.

## Unlocking, optional

A genesis with `"unlock": true` has `n = 5f+1` and `q = 4f+1`, and every next committee keeps that. Its id says so, so the two configurations do not take each other's votes. A closure then locks only what at least `2f+1` of its reporters reported, each counted once. Earlier locks stay. So a nonce with its votes split and no event at that threshold is free in the next epoch. Two events can both pass it if neither is certified: both stay locked, and nobody chooses. Why this is safe, and why it cannot work with `3f+1`: `QuorumUnlock.lean`.

## Limits

None of these changes what an honest sender gets. They delay it at most.

| Limit | Value | Past it |
|---|---|---|
| Handshakes in progress | 64, and 16 for each address | The one waiting longest goes |
| Tokens of a connection | 5000 per second, burst of 10 000. A message 1, a bad signature 100, a KiB of an answer 1 | Its reader waits |
| Certificates that cannot run yet | 100 000, and up to `max_nonce_ahead` ahead of a sender | Left out, and back with synchronization. The next nonce of a sender always enters |
| Events being collected | 100 000 | No new one is started. Sending again works |
| Proofs in memory | `max_evidence` | Not kept: a proof can depend on the order of arrival, and no state does |

## Snapshots

A snapshot says that with these events the state is this. It is a fact and not a choice: no vote lock, and two of them can both be true. Which events: those under `nonces` for each sender, and `no_double_spend` makes that one set. Its digest is SHA-256 of the state root and of the SHA-256 of the sorted ids, with no committee in it, so another committee can sign the same state.

A member signs `SNAPSHOT_DOMAIN || committee_id || digest || SHA-256(its locks over the floor)`, and only after deriving that digest from its own log. A member behind says nothing, and the proposer asks again for 60 seconds. A snapshot needs a quorum of signatures. Its locks are the union of those of the signers, which need not be equal.

A node takes a snapshot only from the committee in force. The keys of an ended committee can be stolen, as for an old certificate. So after a change of committee a member that prunes asks for new signatures on its state. Its own file may hold a snapshot of an earlier epoch: that committee was in force when it was taken.

| With `[snapshots] prune = true` | |
|---|---|
| Certificates the snapshot covers | Removed at once |
| Votes of ended epochs | Removed when a closure is installed |
| Locks under the floor | Removed when a closure is installed, and from then on no vote under the floor: **the two are one rule** |
| Ids of executed events | Stay, because a parent can name any past event |
| Closures | The last stays whole. Older ones become a header: the order and the signatures of the reports, which prove the chain and hold no votes. A header never leaves the node |

The floor of a validator is the `nonces` of its last snapshot at the moment a closure is installed. Theorems: `QuorumSnapshot.lean`. A valid certificate under a floor that conflicts with what the snapshot holds can only come from more than `f` faulty members. It stays out, and the log says so at critical level, but with its other half pruned there is no proof to halt on: this is the price of pruning.

## Assets

An asset is `issuer.name.supply`, where `issuer` is an account id, `name` is 1 to 64 of `A-Za-z0-9_-`, and `supply` is 1 to
2^256-1. An account of it is `owner/asset`. To the protocol this is one more account with its own balance and nonces, so the event
format, the locks and the proofs do not change.

- The account of the issuer starts with the whole supply, and all others with nothing. Nothing can make more: a supply of 1 is one
  unique item, and moving it is a change of custody.
- A validator votes only if the sender signed as the `owner`, and only if sender and receiver are of the same asset. The native unit
  of the genesis is the same rule with no asset. So by `executed_authorized` nothing else executes, with at most `f` faulty members.
- The owner of an asset account signs one event per nonce of **that account**, so equivocating on one asset locks only that account.
- Anyone can name an asset with their own id as issuer. A name says who issued it and how much exists, and nothing about what it
  is worth or whether it stands for anything real.

Not included: objects with their own state, and any exchange between two owners. An atomic swap needs both parties in one
step: it needs consensus or a different protocol, and this system has neither.
