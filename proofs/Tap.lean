import Std
abbrev Rows := List (String × String)
def platforms : List String := ["linux-x64", "linux-arm64", "darwin-arm64"]
def triples : List String := ["aarch64-apple-darwin", "x86_64-apple-darwin", "aarch64-unknown-linux-gnu", "x86_64-unknown-linux-gnu"]
def oximutOk (prefixes node : Rows) (digests : List String) : Bool :=
  prefixes.map Prod.fst == platforms ++ ["darwin-x64"] &&
  prefixes.map Prod.snd == platforms ++ ["darwin-arm64"] &&
  node == platforms.zip platforms && digests == ["darwin-arm64", "linux-arm64", "linux-x64"]
def crapOk (targets : List String) : Bool := targets == triples
def onePackageOk (hosts : List String) : Bool := hosts == platforms ++ ["darwin-x64"]

inductive Gate where | intelMac | missingPrefix | wrongNode | wrongNpm | wrongDigest
  deriving BEq, DecidableEq, Repr
structure State where
  intelMac : Bool
  hasPrefix : Bool
  nodeValid : Bool
  npmValid : Bool
  digestValid : Bool

def rejects (s : State) : Gate → Bool
  | .intelMac => s.intelMac
  | .missingPrefix => !s.hasPrefix
  | .wrongNode => !s.nodeValid
  | .wrongNpm => !s.npmValid
  | .wrongDigest => !s.digestValid

def reference : List Gate :=
  [.intelMac, .missingPrefix, .wrongNode, .wrongNpm, .wrongDigest]

theorem referenceAllowsOnlyValidInstall (s : State) :
    reference.find? (rejects s) = none ↔
      s.intelMac = false ∧ s.hasPrefix = true ∧ s.nodeValid = true ∧
        s.npmValid = true ∧ s.digestValid = true := by
  cases s with
  | mk mac p n m d =>
    cases mac <;> cases p <;> cases n <;> cases m <;> cases d <;> decide

theorem intelMacFailsBeforeOtherChecks (s : State) (h : s.intelMac = true) :
    reference.find? (rejects s) = some .intelMac := by
  simp [reference, rejects, h]

#print axioms referenceAllowsOnlyValidInstall
#print axioms intelMacFailsBeforeOtherChecks
