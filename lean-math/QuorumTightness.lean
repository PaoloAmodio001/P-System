import QuorumThresholds
import QuorumNonVacuity

namespace PSystem.QuorumTightness

/-!
# The bound of the quorum is exact, for every committee (obligation O7)

`no_double_spend_q` (`QuorumThresholds`) says that `n + |F| < 2q` is enough for two honest
nodes never to execute two versions of one spend. This module proves the converse, for every
`n`, `q` and number `k` of faulty validators with `k < q`: when `2q ≤ n + k`, there is a run
where every hypothesis of `no_double_spend_q` holds except that bound, and two honest nodes
execute the two versions. So the condition cannot be weakened by one, for any size of committee.

- `fork_without_quorum_intersection`: the run, for any `n`, `q`, `k` with `k < q ≤ (n + k) / 2`.
- `quorum_bound_exact`: with `k < q`, every run is safe if and only if `n + k < 2q`.
- `fork_with_quorum_2f` and `fork_with_f_plus_one_faults`: the two cases of `QuorumNonVacuity`,
  which were only for `n = 4`, `f = 1`, now for every `f ≥ 1` and `n = 3f+1`.
- `quorum_bound_complete`: for every `n`, `q` and `k`, every run is safe if and only if
  `n + k < 2q` or at most one validator is honest (`n < k + 2`). When `k ≥ q` the faulty
  validators sign a certificate alone (`fork_with_faulty_quorum`), and one honest node alone
  never executes two versions of a spend (`one_node_one_version`), whatever the quorum.

The run. Validators are numbered `0 … n-1`, the faulty ones are `0 … k-1`. The certificate for
`a` is signed by `0 … q-1`, the one for `b` by the faulty ones and `q … 2q-k-1`: the two sets
meet only on faulty validators, and both have `q` signers, which needs `2q - k ≤ n`. A validator
below `q` asks for a vote on `a` and receives the certificate of `a`; every other one does the
same with `b`. No signature is forged: every honest signer voted for what it signed.

Signatures are symbolic, as in `QuorumExamples`: the signer and the id of the event.
-/

open PSystem PSystem.Quorum
open PSystem.DeriveExamples (initial)
open PSystem.QuorumExamples (a b yes a_b_conflict)

/-- Symbolic signature for a committee of `n`: the signer and the id of the signed event. -/
abbrev Sg (n : Nat) := Fin n × EventId

def vf {n : Nat} (v : Fin n) (e : Event) (s : Sg n) : Bool := s == (v, e.id)

def certOf {n : Nat} (e : Event) (signers : List (Fin n)) : Cert n (Sg n) :=
  ⟨e, signers.map fun v => (v, (v, e.id))⟩

/-- The validators numbered from `lo` to `hi - 1`. -/
def between (n lo hi : Nat) : List (Fin n) :=
  (List.finRange n).filter fun i => decide (lo ≤ i.val ∧ i.val < hi)

def faultyOf (n k : Nat) : List (Fin n) := between n 0 k
def signersA (n q : Nat) : List (Fin n) := between n 0 q
def signersB (n q k : Nat) : List (Fin n) := between n 0 k ++ between n q (2 * q - k)

/-- Below `q`, the vote and the certificate of `a`; from `q` on, those of `b`. -/
def splitRun (n q k : Nat) : Fin n → List (Input n (Sg n)) := fun i =>
  if i.val < q then [.voteRequest a, .certificate (certOf a (signersA n q))]
  else [.voteRequest b, .certificate (certOf b (signersB n q k))]

/-! ## Counting the validators of an interval -/

theorem countP_range_between (lo hi n : Nat) (h : lo ≤ hi) :
    (List.range n).countP (fun i => decide (lo ≤ i ∧ i < hi)) = min n hi - min n lo := by
  induction n with
  | zero => simp
  | succ n ih =>
    rw [List.range_succ, List.countP_append, ih]
    simp only [List.countP_cons, List.countP_nil]
    by_cases hin : lo ≤ n ∧ n < hi
    · simp only [hin, and_self, decide_true, ↓reduceIte]
      omega
    · simp only [hin, decide_false, Bool.false_eq_true, ↓reduceIte]
      omega

theorem countP_finRange (n : Nat) (p : Nat → Bool) :
    (List.finRange n).countP (fun i => p i.val) = (List.range n).countP p := by
  induction n with
  | zero => simp
  | succ n ih =>
    rw [List.finRange_succ_last, List.range_succ, List.countP_append, List.countP_append,
      List.countP_map]
    simp only [Function.comp_def, Fin.val_castSucc, ih, List.countP_cons, List.countP_nil,
      Fin.val_last]

theorem length_between {n lo hi : Nat} (h : lo ≤ hi) (hn : hi ≤ n) :
    (between n lo hi).length = hi - lo := by
  rw [between, ← List.countP_eq_length_filter,
    countP_finRange n (fun i => decide (lo ≤ i ∧ i < hi)), countP_range_between lo hi n h]
  omega

theorem mem_between {n lo hi : Nat} {x : Fin n} :
    x ∈ between n lo hi ↔ lo ≤ x.val ∧ x.val < hi := by
  simp [between, List.mem_filter, List.mem_finRange]

theorem nodup_between (n lo hi : Nat) : (between n lo hi).Nodup :=
  (List.nodup_finRange n).filter _

theorem nodup_signersB {n q k : Nat} (hkq : k ≤ q) : (signersB n q k).Nodup := by
  refine List.nodup_append.mpr ⟨nodup_between _ _ _, nodup_between _ _ _, ?_⟩
  intro x hx y hy hxy
  subst hxy
  rw [mem_between] at hx hy
  omega

/-! ## What a validator of the run does -/

/-- A validator asked for a vote on `e`, then given a valid certificate of `e`, votes for `e`
and executes it. -/
theorem run_vote_then_cert {n q : Nat} (e : Event) (signers : List (Fin n))
    (hnd : signers.Nodup) (hq : q ≤ signers.length)
    (hex : executableBool initial e = true) (hready : r17ReadyBool [] e = true) :
    (runNode vf q yes initial [.voteRequest e, .certificate (certOf e signers)]).votes = [e] ∧
    (runNode vf q yes initial [.voteRequest e, .certificate (certOf e signers)]).executed = [e] := by
  have hvalid : certValid vf q (certOf e signers) = true := by
    simp [certValid, certOf, vf, List.map_map, Function.comp_def, hnd, hq]
  have hev : (certOf e signers).event = e := rfl
  simp [runNode, step, yes, voteAllowed, hvalid, hev, hex, hready, NodeState.executed]

theorem a_runs : executableBool initial a = true ∧ r17ReadyBool [] a = true := by
  decide +kernel

theorem b_runs : executableBool initial b = true ∧ r17ReadyBool [] b = true := by
  decide +kernel

theorem run_below {n q k : Nat} (hn : q ≤ n) (i : Fin n) (hi : i.val < q) :
    (runNode vf q yes initial (splitRun n q k i)).votes = [a] ∧
    (runNode vf q yes initial (splitRun n q k i)).executed = [a] := by
  simp only [splitRun, hi, ↓reduceIte]
  exact run_vote_then_cert a _ (nodup_between _ _ _)
    (by rw [signersA, length_between (Nat.zero_le _) hn]; omega) a_runs.1 a_runs.2

theorem run_above {n q k : Nat} (hkq : k ≤ q) (hq : 2 * q ≤ n + k) (i : Fin n) (hi : ¬ i.val < q) :
    (runNode vf q yes initial (splitRun n q k i)).votes = [b] ∧
    (runNode vf q yes initial (splitRun n q k i)).executed = [b] := by
  simp only [splitRun, hi, ↓reduceIte]
  refine run_vote_then_cert b _ (nodup_signersB hkq) ?_ b_runs.1 b_runs.2
  rw [signersB, List.length_append, length_between (Nat.zero_le _) (by omega),
    length_between (by omega) (by omega)]
  omega

/-! ## The run satisfies the hypotheses, and two honest nodes fork -/

theorem splitRun_unforgeable {n q k : Nat} (hkq : k < q) (hq : 2 * q ≤ n + k) :
    Unforgeable vf (faultyOf n k) q (fun _ => yes) initial (splitRun n q k) := by
  have hqn : q ≤ n := by omega
  intro w _ c hc p hp hpf _
  by_cases hw : w.val < q
  · simp only [splitRun, hw, ↓reduceIte, List.mem_cons, List.not_mem_nil, or_false,
      reduceCtorEq, false_or, Input.certificate.injEq] at hc
    subst hc
    obtain ⟨v, hv, rfl⟩ := List.mem_map.mp hp
    have hvq : v.val < q := (mem_between.mp hv).2
    simp [certOf, (run_below (k := k) hqn v hvq).1]
  · simp only [splitRun, hw, ↓reduceIte, List.mem_cons, List.not_mem_nil, or_false,
      reduceCtorEq, false_or, Input.certificate.injEq] at hc
    subst hc
    obtain ⟨v, hv, rfl⟩ := List.mem_map.mp hp
    have hvk : ¬ v.val < k := fun h => hpf (mem_between.mpr ⟨Nat.zero_le _, h⟩)
    have hvq : ¬ v.val < q := by
      rcases List.mem_append.mp hv with hv | hv <;> rw [mem_between] at hv <;> omega
    simp [certOf, (run_above (Nat.le_of_lt hkq) hq v hvq).1]

/--
With `k < q` faulty validators out of `n` and `2q ≤ n + k`, a run satisfies `Unforgeable` and
two honest nodes execute two versions of one spend. The bound `n + |F| < 2q` of
`no_double_spend_q` is the exact one.
-/
theorem fork_without_quorum_intersection {n q k : Nat} (hkq : k < q) (hq : 2 * q ≤ n + k) :
    ∃ (faulty : List (Fin n)) (inputs : Fin n → List (Input n (Sg n))) (u v : Fin n),
      faulty.Nodup ∧ faulty.length = k ∧
      Unforgeable vf faulty q (fun _ => yes) initial inputs ∧
      u ∉ faulty ∧ v ∉ faulty ∧
      a ∈ (runNode vf q yes initial (inputs u)).executed ∧
      b ∈ (runNode vf q yes initial (inputs v)).executed := by
  have hqn : q < n := by omega
  refine ⟨faultyOf n k, splitRun n q k, ⟨k, by omega⟩, ⟨q, hqn⟩, nodup_between _ _ _,
    length_between (Nat.zero_le _) (by omega), splitRun_unforgeable hkq hq,
    fun h => by have := (mem_between.mp h).2; simp at this,
    fun h => by have := (mem_between.mp h).2; simp at this; omega, ?_, ?_⟩
  · rw [(run_below (k := k) (Nat.le_of_lt hqn) ⟨k, by omega⟩ (by simpa using hkq)).2]
    simp
  · rw [(run_above (Nat.le_of_lt hkq) hq ⟨q, hqn⟩ (by simp)).2]
    simp

/-! ## Safety holds exactly when two quorums meet on an honest validator -/

/--
Every run with `k` distinct faulty validators and quorum `q` is safe: two honest nodes never
execute two versions of one spend. Quantified over signatures, authorization, initial state
and inputs.
-/
def SafeFor (n q k : Nat) : Prop :=
  ∀ (faulty : List (Fin n)), faulty.Nodup → faulty.length = k →
  ∀ (Sig : Type) (verify : Fin n → Event → Sig → Bool) (auth : Fin n → Event → Bool)
    (s₀ : State) (inputs : Fin n → List (Input n Sig)),
    Unforgeable verify faulty q auth s₀ inputs →
    ∀ u v, u ∉ faulty → v ∉ faulty → ∀ e₁ e₂,
      e₁ ∈ (runNode verify q (auth u) s₀ (inputs u)).executed →
      e₂ ∈ (runNode verify q (auth v) s₀ (inputs v)).executed →
      e₁.sender = e₂.sender → e₁.nonce = e₂.nonce → e₁ = e₂

/-- With fewer faulty validators than the quorum, every run is safe if and only if
`n + k < 2q`. -/
theorem quorum_bound_exact {n q k : Nat} (hkq : k < q) : SafeFor n q k ↔ n + k < 2 * q := by
  constructor
  · intro hsafe
    refine Classical.byContradiction fun hlt => ?_
    obtain ⟨faulty, inputs, u, v, hnd, hlen, hsig, hu, hv, ha, hb⟩ :=
      fork_without_quorum_intersection (n := n) hkq (by omega)
    exact a_b_conflict.2.2 (hsafe faulty hnd hlen _ vf (fun _ => yes) initial inputs hsig
      u v hu hv a b ha hb a_b_conflict.1 a_b_conflict.2.1)
  · intro hq faulty _ hlen Sig verify auth s₀ inputs hsig u v hu hv e₁ e₂ he₁ he₂ hs hn
    exact no_double_spend_q faulty (by omega) verify auth s₀ inputs hsig hu hv he₁ he₂ hs hn

/-! ## Every number of faulty validators -/

/-- In an executable run, two events of one sender with one nonce are the same event: the
nonce of the sender grows by one at each of its events. -/
theorem run_same_key {s : State} {seq : List Event} (hrun : ExecutableRun s seq)
    {t₁ t₂ : Event} (h₁ : t₁ ∈ seq) (h₂ : t₂ ∈ seq)
    (hs : t₁.sender = t₂.sender) (hn : t₁.nonce = t₂.nonce) : t₁ = t₂ := by
  induction seq generalizing s with
  | nil => simp at h₁
  | cons e rest ih =>
    obtain ⟨hexec, hrest⟩ := hrun
    have hnonce : sn s e.sender = en e := hexec.2.2.2
    have hen : en t₁ = en t₂ := hn
    -- An event after `e` of the same sender has a nonce above that of `e`.
    have later : ∀ t, t ∈ rest → t.sender = e.sender → en e < en t := by
      intro t ht hse
      have h := (nonce_range (ApplyEvent s e) rest hrest ht).1
      rw [applyEvent_nonce_self s e t.sender hse.symm, hse] at h
      omega
    simp only [List.mem_cons] at h₁ h₂
    rcases h₁ with rfl | h₁ <;> rcases h₂ with rfl | h₂
    · rfl
    · exact absurd hen (Nat.ne_of_lt (later t₂ h₂ hs.symm))
    · exact absurd hen (Nat.ne_of_gt (later t₁ h₁ hs))
    · exact ih hrest h₁ h₂

/-- One honest node never executes two versions of one spend, whatever the quorum, the
signatures and the inputs. This is the nonce check, not a result about several nodes. -/
theorem one_node_one_version {n q : Nat} {Sig : Type} (verify : Fin n → Event → Sig → Bool)
    (auth : Event → Bool) (s₀ : State) (inputs : List (Input n Sig)) {e₁ e₂ : Event}
    (h₁ : e₁ ∈ (runNode verify q auth s₀ inputs).executed)
    (h₂ : e₂ ∈ (runNode verify q auth s₀ inputs).executed)
    (hs : e₁.sender = e₂.sender) (hn : e₁.nonce = e₂.nonce) : e₁ = e₂ :=
  run_same_key (logInvariant_runNode verify q auth s₀ inputs).run h₁ h₂ hs hn

/-- Validators up to `k` receive the certificate of `a`, the others that of `b`; both are
signed by the first `q`, all faulty. -/
def faultyRun (n q k : Nat) : Fin n → List (Input n (Sg n)) := fun i =>
  if i.val ≤ k then [.voteRequest a, .certificate (certOf a (signersA n q))]
  else [.voteRequest b, .certificate (certOf b (signersA n q))]

/--
With `q ≤ k` faulty validators out of `n ≥ k + 2`, the faulty ones sign two versions alone:
`Unforgeable` holds, since no honest validator signs, and two honest nodes fork.
-/
theorem fork_with_faulty_quorum {n q k : Nat} (hqk : q ≤ k) (hn : k + 2 ≤ n) :
    ∃ (faulty : List (Fin n)) (inputs : Fin n → List (Input n (Sg n))) (u v : Fin n),
      faulty.Nodup ∧ faulty.length = k ∧
      Unforgeable vf faulty q (fun _ => yes) initial inputs ∧
      u ∉ faulty ∧ v ∉ faulty ∧
      a ∈ (runNode vf q yes initial (inputs u)).executed ∧
      b ∈ (runNode vf q yes initial (inputs v)).executed := by
  have hlen : q ≤ (signersA n q).length := by
    rw [signersA, length_between (Nat.zero_le _) (by omega)]; omega
  refine ⟨faultyOf n k, faultyRun n q k, ⟨k, by omega⟩, ⟨k + 1, by omega⟩,
    nodup_between _ _ _, length_between (Nat.zero_le _) (by omega), ?_,
    fun h => by have := (mem_between.mp h).2; simp at this,
    fun h => by have := (mem_between.mp h).2; simp at this; omega, ?_, ?_⟩
  · intro w _ c hc p hp hpf _
    have hsig : p.1 ∈ signersA n q := by
      by_cases hw : w.val ≤ k <;>
        simp only [faultyRun, hw, ↓reduceIte, List.mem_cons, List.not_mem_nil, or_false,
          reduceCtorEq, false_or, Input.certificate.injEq] at hc <;>
        subst hc <;> obtain ⟨v, hv, rfl⟩ := List.mem_map.mp hp <;> exact hv
    exact absurd (mem_between.mpr ⟨Nat.zero_le _, by have := (mem_between.mp hsig).2; omega⟩) hpf
  · have h : (⟨k, by omega⟩ : Fin n).val ≤ k := Nat.le_refl k
    simp only [faultyRun, h, ↓reduceIte]
    rw [(run_vote_then_cert a (signersA n q) (nodup_between _ _ _) hlen a_runs.1 a_runs.2).2]
    simp
  · have h : ¬ (⟨k + 1, by omega⟩ : Fin n).val ≤ k := by simp
    simp only [faultyRun, h, ↓reduceIte]
    rw [(run_vote_then_cert b (signersA n q) (nodup_between _ _ _) hlen b_runs.1 b_runs.2).2]
    simp

/--
The whole bound, for every `n`, `q` and `k`: every run with `k` distinct faulty validators is
safe if and only if two quorums always meet on an honest validator (`n + k < 2q`) or at most one
validator is honest (`n < k + 2`).
-/
theorem quorum_bound_complete {n q k : Nat} : SafeFor n q k ↔ n + k < 2 * q ∨ n < k + 2 := by
  constructor
  · intro hsafe
    refine Classical.byContradiction fun hno => ?_
    have h₁ : 2 * q ≤ n + k := by omega
    have h₂ : k + 2 ≤ n := by omega
    obtain ⟨faulty, inputs, u, v, hnd, hlen, hsig, hu, hv, ha, hb⟩ :
        ∃ (faulty : List (Fin n)) (inputs : Fin n → List (Input n (Sg n))) (u v : Fin n),
          faulty.Nodup ∧ faulty.length = k ∧
          Unforgeable vf faulty q (fun _ => yes) initial inputs ∧
          u ∉ faulty ∧ v ∉ faulty ∧
          a ∈ (runNode vf q yes initial (inputs u)).executed ∧
          b ∈ (runNode vf q yes initial (inputs v)).executed := by
      by_cases hkq : k < q
      · exact fork_without_quorum_intersection hkq h₁
      · exact fork_with_faulty_quorum (by omega) h₂
    exact a_b_conflict.2.2 (hsafe faulty hnd hlen _ vf (fun _ => yes) initial inputs hsig
      u v hu hv a b ha hb a_b_conflict.1 a_b_conflict.2.1)
  · rintro (hq | hn) faulty hnd hlen Sig verify auth s₀ inputs hsig u v hu hv e₁ e₂ he₁ he₂ hs hn'
    · exact no_double_spend_q faulty (by omega) verify auth s₀ inputs hsig hu hv he₁ he₂ hs hn'
    · -- At most one honest validator: `u` and `v` are the same node.
      have huv : u = v := by
        refine Classical.byContradiction fun hne => ?_
        have hnd' : (u :: v :: faulty).Nodup := by
          simp only [List.nodup_cons, List.mem_cons, not_or]
          exact ⟨⟨hne, hu⟩, hv, hnd⟩
        have := nodup_length_le_of_subset hnd' fun x _ => List.mem_finRange x
        simp only [List.length_cons, List.length_finRange] at this
        omega
      subst huv
      exact one_node_one_version verify (auth u) s₀ (inputs u) he₁ he₂ hs hn'

/-! ## The two cases of `QuorumNonVacuity`, for every `f` -/

/-- Quorum `2f` with `f` faulty validators out of `3f+1`: two honest nodes fork, with no
forged signature. For every `f ≥ 1`. -/
theorem fork_with_quorum_2f {f : Nat} (hf : 1 ≤ f) :
    ∃ (faulty : List (Fin (3 * f + 1))) (inputs : Fin (3 * f + 1) → List (Input _ (Sg _)))
      (u v : Fin (3 * f + 1)),
      faulty.Nodup ∧ faulty.length = f ∧
      Unforgeable vf faulty (2 * f) (fun _ => yes) initial inputs ∧
      u ∉ faulty ∧ v ∉ faulty ∧
      a ∈ (runNode vf (2 * f) yes initial (inputs u)).executed ∧
      b ∈ (runNode vf (2 * f) yes initial (inputs v)).executed :=
  fork_without_quorum_intersection (by omega) (by omega)

/-- `f+1` faulty validators out of `3f+1` with quorum `2f+1`: two honest nodes fork, with no
forged signature. For every `f ≥ 1`. -/
theorem fork_with_f_plus_one_faults {f : Nat} (hf : 1 ≤ f) :
    ∃ (faulty : List (Fin (3 * f + 1))) (inputs : Fin (3 * f + 1) → List (Input _ (Sg _)))
      (u v : Fin (3 * f + 1)),
      faulty.Nodup ∧ faulty.length = f + 1 ∧
      Unforgeable vf faulty (2 * f + 1) (fun _ => yes) initial inputs ∧
      u ∉ faulty ∧ v ∉ faulty ∧
      a ∈ (runNode vf (2 * f + 1) yes initial (inputs u)).executed ∧
      b ∈ (runNode vf (2 * f + 1) yes initial (inputs v)).executed :=
  fork_without_quorum_intersection (by omega) (by omega)

end PSystem.QuorumTightness
