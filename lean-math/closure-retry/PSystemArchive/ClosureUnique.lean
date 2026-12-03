import PSystem.QuorumEpochs

namespace PSystem.Quorum

/-!
# `closure_unique`

The theorem as it was at the end of `formal/lean/PSystem/QuorumEpochs.lean` (now `lean-math/current-model`) before commit
`a7ef3c0`, which removed it together with `QuorumClosureRetry.lean`. Restored unchanged.
-/

/-- At most one closure for each epoch: closures are events of one sender, with the epoch as
nonce. Two identities of governance signing two closures do not make two certificates. -/
theorem closure_unique {E : Nat → Epoch} {locks : Nat → List Event}
    (hchain : ChainValid E locks) (governance : Identity) {i j : Nat} {epoch : Nat}
    {closure₁ closure₂ : Event}
    (hs₁ : closure₁.sender = governance) (hn₁ : closure₁.nonce = epoch)
    (hs₂ : closure₂.sender = governance) (hn₂ : closure₂.nonce = epoch)
    (h₁ : Certified (E i) (locks i) closure₁) (h₂ : Certified (E j) (locks j) closure₂) :
    closure₁ = closure₂ :=
  no_double_spend_across_epochs hchain h₁ h₂ (hs₁.trans hs₂.symm) (hn₁.trans hn₂.symm)

end PSystem.Quorum
