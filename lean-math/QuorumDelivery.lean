import QuorumLiveness
import QuorumThresholds
import QuorumOldKeys
import QuorumTightness

namespace PSystem.Quorum

/-!
# Liveness from end to end, and two hypotheses moved onto the sender (obligation O7)

`honest_sender_certifies` (`QuorumLiveness.lean`) stops at a valid certificate, and its hypothesis
`NoConflict` is about what every validator receives. `old_keys_no_double_spend` (`QuorumOldKeys.lean`)
assumes `SingleVersion` of all the locks. Here:

- `executes_when_delivered_ready`: a valid certificate delivered at a moment when its event can run
  is executed, whatever comes before and after. Delivering it again later is a retry.
- `honest_sender_executes_everywhere`: liveness from the request to execution on every honest node.
  If an honest sender's request reaches `q` validators, and the certificate of their signatures
  reaches each honest node at a moment when the event can run there, every honest node executes
  that very event.
- `noConflict_of_honest_sender`: `NoConflict` follows from the sender signing one version of each
  nonce, and from the ids of signed events being distinct. It is no longer about the network.
- `old_keys_no_double_spend_signed`: `SingleVersion` follows from the same property of the sender,
  given that each lock carries the sender's signature, which Python checks.
- `liveness_hypotheses_hold`: a run of four validators, one of them faulty, where every hypothesis of
  `honest_sender_executes_everywhere` holds, so the theorem is not vacuous.

What stays a hypothesis, and why no theorem removes it:

- Delivery (`DeliveredWhenReady`, and the requests reaching `q` validators). An asynchronous
  network can delay any message for ever, so liveness cannot hold for every run.
- The moment of delivery: a certificate refused because its event cannot run yet must be delivered
  again later. Python keeps such certificates pending; that this matches is `EMPIRICAL`.
- The honesty of the sender: a sender that signs two versions can stop its own spend, and with
  stolen keys of ended committees have either version accepted (`two_versions_in_locks_both_accepted`).
- Distinct ids for distinct signed events: ids are SHA-256 hashes in Python. This is collision
  resistance, assumed, not proved.
-/

/-! ## A certificate delivered when its event can run -/

theorem log_mono_step {n Sig} (verify : Fin n → Event → Sig → Bool) (q : Nat)
    (auth : Event → Bool) (st : NodeState n Sig) (i : Input n Sig) {c : Cert n Sig}
    (hc : c ∈ st.log) : c ∈ (step verify q auth st i).log := by
  cases i with
  | voteRequest e =>
      simp only [step]
      split <;> exact hc
  | certificate c' =>
      simp only [step]
      split
      · exact List.mem_append_left _ hc
      · exact hc

theorem log_mono_foldl {n Sig} (verify : Fin n → Event → Sig → Bool) (q : Nat)
    (auth : Event → Bool) (inputs : List (Input n Sig)) (st : NodeState n Sig)
    {c : Cert n Sig} (hc : c ∈ st.log) : c ∈ (inputs.foldl (step verify q auth) st).log := by
  induction inputs generalizing st with
  | nil => exact hc
  | cons i rest ih => exact ih _ (log_mono_step verify q auth st i hc)

/-- The certificate `c` is among the inputs, at a moment when its event can run on the node: it is
executable on the state reached so far and causally ready. -/
def DeliveredWhenReady {n Sig} (verify : Fin n → Event → Sig → Bool) (q : Nat)
    (auth : Event → Bool) (s₀ : State) (inputs : List (Input n Sig)) (c : Cert n Sig) : Prop :=
  ∃ pre post, inputs = pre ++ Input.certificate c :: post ∧
    executableBool (runNode verify q auth s₀ pre).state c.event = true ∧
    r17ReadyBool ((runNode verify q auth s₀ pre).executed.map Event.id) c.event = true

/-- A valid certificate delivered when its event can run leaves an event with its id executed:
the event itself, unless one with the same id ran before. -/
theorem executes_when_delivered_ready {n Sig} {verify : Fin n → Event → Sig → Bool} {q : Nat}
    {auth : Event → Bool} {s₀ : State} {inputs : List (Input n Sig)} {c : Cert n Sig}
    (hvalid : certValid verify q c = true) (h : DeliveredWhenReady verify q auth s₀ inputs c) :
    ∃ e, e ∈ (runNode verify q auth s₀ inputs).executed ∧ e.id = c.event.id := by
  obtain ⟨pre, post, rfl, hexec, hready⟩ := h
  have hsplit : runNode verify q auth s₀ (pre ++ Input.certificate c :: post) =
      post.foldl (step verify q auth)
        (step verify q auth (runNode verify q auth s₀ pre) (.certificate c)) := by
    simp [runNode, List.foldl_append]
  rw [hsplit]
  cases hfresh : ((runNode verify q auth s₀ pre).executed.map Event.id).contains c.event.id with
  | false =>
      have hin := certificate_executes verify q auth _ c hvalid hexec hready hfresh
      obtain ⟨c', hc', hev⟩ := List.mem_map.mp hin
      exact ⟨c.event, List.mem_map.mpr ⟨c', log_mono_foldl verify q auth post _ hc', hev⟩, rfl⟩
  | true =>
      obtain ⟨e, he, hid⟩ := List.mem_map.mp (List.contains_iff_mem.mp hfresh)
      obtain ⟨c', hc', rfl⟩ := List.mem_map.mp he
      exact ⟨c'.event, List.mem_map.mpr ⟨c',
        log_mono_foldl verify q auth post _ (log_mono_step verify q auth _ _ hc'), rfl⟩, hid⟩

/-! ## Conflicts are a matter of the sender -/

/-- The sender of `e` signed one version of its nonce, and no other signed event has its id. -/
def HonestSender (signed : Event → Bool) (e : Event) : Prop :=
  ∀ e', signed e' = true → (e'.sender = e.sender ∧ e'.nonce = e.nonce ∨ e'.id = e.id) → e' = e

/-- A validator that accepts only requests signed by their sender sees no conflict with `e`, on
any inputs, when the sender of `e` is honest. -/
theorem noConflict_of_honest_sender {n Sig} {auth signed : Event → Bool} {e : Event}
    (hchecks : ∀ e', auth e' = true → signed e' = true) (hsender : HonestSender signed e)
    (inputs : List (Input n Sig)) : NoConflict auth inputs e := by
  intro e' _ hauth
  by_cases heq : e' = e
  · exact Or.inl heq
  · refine Or.inr ⟨fun hkey => heq (hsender e' (hchecks e' hauth) (Or.inl hkey)),
      fun hid => heq (hsender e' (hchecks e' hauth) (Or.inr hid))⟩

/-! ## Liveness from end to end -/

/--
Liveness, from the request to every honest node, with delivery as the hypothesis.

The sender of `e` is honest. Its request reaches `q` validators that accept the sender's signature
and only signed requests. The certificate of their signatures reaches each honest node at a
moment when `e` can run there. Then every honest node executes `e`, and no other event with its id.
-/
theorem honest_sender_executes_everywhere {n q : Nat} {Sig : Type}
    (faulty : List (Fin n)) (hq : n + faulty.length < 2 * q)
    (verify : Fin n → Event → Sig → Bool) (auth : Fin n → Event → Bool) (s₀ : State)
    (inputs : Fin n → List (Input n Sig))
    (hsig : Unforgeable verify faulty q auth s₀ inputs)
    (signed : Event → Bool) (e : Event) (hsender : HonestSender signed e)
    (voters : List (Fin n)) (hnd : voters.Nodup) (hqv : q ≤ voters.length)
    (sign : Fin n → Sig) (hsign : ∀ x, x ∈ voters → verify x e (sign x) = true)
    (hrequest : ∀ x, x ∈ voters → Input.voteRequest e ∈ inputs x)
    (hauth : ∀ x, x ∈ voters → auth x e = true)
    (hchecks : ∀ x, x ∈ voters → ∀ e', auth x e' = true → signed e' = true)
    (hdelivered : ∀ u, u ∉ faulty →
      DeliveredWhenReady verify q (auth u) s₀ (inputs u) ⟨e, voters.map fun x => (x, sign x)⟩) :
    (∀ x, x ∈ voters → e ∈ (runNode verify q (auth x) s₀ (inputs x)).votes) ∧
    ∀ u, u ∉ faulty → e ∈ (runNode verify q (auth u) s₀ (inputs u)).executed := by
  obtain ⟨hvotes, hvalid⟩ := honest_sender_certifies verify auth s₀ inputs e voters hnd hqv sign
    hsign hrequest hauth fun x hx => noConflict_of_honest_sender (hchecks x hx) hsender (inputs x)
  refine ⟨hvotes, fun u hu => ?_⟩
  obtain ⟨e', he', hid⟩ := executes_when_delivered_ready hvalid (hdelivered u hu)
  obtain ⟨c', rfl, hin', hvalid'⟩ := executed_has_cert he'
  obtain ⟨pre, post, hsplit, _, _⟩ := hdelivered u hu
  have hin : Input.certificate (⟨e, voters.map fun x => (x, sign x)⟩ : Cert n Sig) ∈ inputs u := by
    rw [hsplit]; simp
  obtain ⟨x, _, hx₁, hx₂⟩ := delivered_certs_common_voter_q faulty hq verify auth s₀ inputs hsig
    hu hu hin' hvalid' hin hvalid
  have heq : c'.event = e := (voteLock_runNode verify _ (auth x) s₀ (inputs x) _ hx₁ _ hx₂).2 hid
  rw [← heq]
  exact he'

/-! ## Keys of ended committees, with the sender instead of `SingleVersion` -/

/--
`old_keys_no_double_spend` without `SingleVersion`. Each lock carries the signature of its sender,
as Python checks, and the sender of `e₁` is honest. Then with every key of the ended committees
stolen, two accepted events of that sender for one nonce are the same event.
-/
theorem old_keys_no_double_spend_signed {E : Nat → Epoch} {locks : Nat → List Event}
    {m k₁ k₂ : Nat} {e₁ e₂ : Event} (signed : Event → Bool)
    (hlocks : ∀ l, l ∈ locks m → signed l = true) (hsender : HonestSender signed e₁)
    (h₁ : AcceptedAt E locks m k₁ e₁) (h₂ : AcceptedAt E locks m k₂ e₂)
    (hs : e₁.sender = e₂.sender) (hn : e₁.nonce = e₂.nonce) : e₁ = e₂ := by
  rcases h₁ with ⟨_, c₁⟩ | ⟨_, l₁⟩ <;> rcases h₂ with ⟨_, c₂⟩ | ⟨_, l₂⟩
  · exact certified_same_epoch c₁ c₂ hs hn
  · exact (certified_agrees_with_locks c₁ l₂ hs.symm hn.symm).symm
  · exact certified_agrees_with_locks c₂ l₁ hs hn
  · exact (hsender e₂ (hlocks e₂ l₂) (Or.inl ⟨hs.symm, hn.symm⟩)).symm

/-! ## The hypotheses can hold -/

section Witness

open PSystem.DeriveExamples (initial)
open PSystem.QuorumExamples (a)
open PSystem.QuorumTightness (Sg vf certOf a_runs nodup_between length_between between mem_between)

/-- Only `a` carries a valid signature of its sender. -/
def signedA (e : Event) : Bool := decide (e = a)

def livenessCert : Cert 4 (Sg 4) := certOf a (between 4 0 3)

/-- Every node is asked for a vote on `a`, then receives the certificate of `0`, `1`, `2`. -/
def livenessRun : Fin 4 → List (Input 4 (Sg 4)) := fun _ => [.voteRequest a, .certificate livenessCert]

theorem livenessRun_votes (x : Fin 4) :
    (runNode vf 3 signedA initial (livenessRun x)).votes = [a] := by
  simp only [livenessRun, runNode, List.foldl_cons, List.foldl_nil, step]
  simp only [signedA, voteAllowed, List.all_nil, Bool.and_true, decide_true, ↓reduceIte]
  split <;> rfl

theorem livenessRun_hypotheses :
    Unforgeable vf [3] 3 (fun _ => signedA) initial livenessRun ∧
    HonestSender signedA a ∧
    (∀ u : Fin 4, u ∉ ([3] : List (Fin 4)) →
      DeliveredWhenReady vf 3 signedA initial (livenessRun u)
        ⟨a, (between 4 0 3).map fun x => (x, (x, a.id))⟩) := by
  refine ⟨?_, ?_, fun u _ => ⟨[.voteRequest a], [], rfl, ?_, ?_⟩⟩
  · intro w _ c hc p _ _ _
    have hc' : c = livenessCert := by simpa [livenessRun] using hc
    subst hc'
    simp [livenessRun_votes, livenessCert, certOf]
  · intro e' he' _
    simpa [signedA] using he'
  · simpa [runNode, step, signedA, voteAllowed] using a_runs.1
  · simpa [runNode, step, signedA, voteAllowed, NodeState.executed] using a_runs.2

/-- Every hypothesis of `honest_sender_executes_everywhere` holds on `livenessRun`, with the faulty
validator `3`, and its conclusion: every honest node executes `a`. -/
theorem liveness_hypotheses_hold :
    ∀ u : Fin 4, u ∉ ([3] : List (Fin 4)) →
      a ∈ (runNode vf 3 signedA initial (livenessRun u)).executed := by
  obtain ⟨hsig, hsender, hdel⟩ := livenessRun_hypotheses
  have hlen : (between 4 0 3).length = 3 := by rw [length_between (by omega) (by omega)]
  refine (honest_sender_executes_everywhere [3] (by decide) vf (fun _ => signedA) initial
    livenessRun hsig signedA a hsender (between 4 0 3) (nodup_between _ _ _) (by omega)
    (fun x => (x, a.id)) (fun x _ => by simp [vf]) (fun x _ => by simp [livenessRun])
    (fun x _ => by simp [signedA]) (fun x _ e' h => h) hdel).2

end Witness

end PSystem.Quorum
