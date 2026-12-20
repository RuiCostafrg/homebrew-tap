"""Extract ordered wrapper-publication guards from the Oximut formula into Lean."""
import argparse
from pathlib import Path
import re
import subprocess
import tempfile

MODEL = "import Std\ninductive Gate where | intelMac | missingPrefix | wrongNode | wrongNpm | wrongDigest\n  deriving BEq, DecidableEq, Repr\nstructure State where\n  intelMac : Bool\n  hasPrefix : Bool\n  nodeValid : Bool\n  npmValid : Bool\n  digestValid : Bool\n\ndef rejects (s : State) : Gate → Bool\n  | .intelMac => s.intelMac\n  | .missingPrefix => !s.hasPrefix\n  | .wrongNode => !s.nodeValid\n  | .wrongNpm => !s.npmValid\n  | .wrongDigest => !s.digestValid\n\ndef reference : List Gate :=\n  [.intelMac, .missingPrefix, .wrongNode, .wrongNpm, .wrongDigest]\n\ntheorem referenceAllowsOnlyValidInstall (s : State) :\n    reference.find? (rejects s) = none ↔\n      s.intelMac = false ∧ s.hasPrefix = true ∧ s.nodeValid = true ∧\n        s.npmValid = true ∧ s.digestValid = true := by\n  cases s with\n  | mk mac p n m d =>\n    cases mac <;> cases p <;> cases n <;> cases m <;> cases d <;> decide\n\ntheorem intelMacFailsBeforeOtherChecks (s : State) (h : s.intelMac = true) :\n    reference.find? (rejects s) = some .intelMac := by\n  simp [reference, rejects, h]\n"
PATTERNS = {
    "intelMac": r'odie ".*Intel.*" if OS\.mac\? && Hardware::CPU\.intel\?',
    "missingPrefix": r'odie "Missing validated prefix" unless \(root/"lib/oximut/oximut"\)\.file\?',
    "wrongNode": r'odie "Wrong Node" unless Utils\.safe_popen_read\(node, "--version"\)\.strip == "v[0-9.]+"',
    "wrongNpm": r'odie "Wrong npm" unless Utils\.safe_popen_read\(npm, "--version"\)\.strip == "[0-9.]+"',
    "wrongDigest": r'odie "Binary differs from reviewed R3" unless Digest::SHA256\.file\(libexec/"validated-prefix/lib/oximut/oximut"\)\.hexdigest == BINARY_SHA256\.fetch\(platform\)',
}

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--lean", default="lean")
    parser.add_argument("--mutate", action="store_true", help="drop the npm gate in a temporary model")
    args = parser.parse_args()
    root = Path(__file__).resolve().parents[1]
    formula = (root / "Formula/oximut.rb").read_text()
    install = re.search(r"^  def install\n(.*?)^  end$", formula, re.M | re.S)[1]
    before_write, tail = install.split('(bin/"oximut").write', 1)
    if not tail.strip():
        raise ValueError("Wrapper write was not located")
    gates = []
    for line in before_write.splitlines():
        if line.strip().startswith("odie "):
            name = next((name for name, rx in PATTERNS.items() if re.fullmatch(rx, line.strip())), None)
            if name is None:
                raise ValueError(f"Unmodeled publication guard: {line.strip()}")
            gates.append(name)
    if args.mutate:
        gates.remove("wrongNpm")
    actual = ", ".join("." + gate for gate in gates)
    model = MODEL + f"""
def sourceGates : List Gate := [{actual}]
theorem sourceMatchesReference : sourceGates = reference := by decide
theorem sourceAllowsOnlyValidInstall (s : State) :
    sourceGates.find? (rejects s) = none ↔
      s.intelMac = false ∧ s.hasPrefix = true ∧ s.nodeValid = true ∧
        s.npmValid = true ∧ s.digestValid = true := by
  rw [sourceMatchesReference]
  exact referenceAllowsOnlyValidInstall s
"""
    with tempfile.TemporaryDirectory() as work:
        path = Path(work) / "InstallGuard.lean"
        path.write_text(model, encoding="utf-8")
        subprocess.run([args.lean, str(path)], check=True)
    print("Lean checked four scoped installer guard theorems")

if __name__ == "__main__":
    main()
