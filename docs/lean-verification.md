# Formula verification

Run `bash scripts/prove.sh` with Ruby 3, Python 3, PDD Kit 0.0.14 and Lean 4.37.0. The CI job uses the same command. PDD Kit checks the pinned Lean commit and Lake. Lake builds the model with warnings treated as failures.

The Ruby harness loads each formula four times with different OS and CPU predicates and a small Homebrew test double. It records the selected release and Node URLs and checksums. The Python bridge checks release paths against the declared version and validates SHA-256 syntax. Lean checks the observed archive targets, Node platform pairs and Oximut binary digest keys against the supported platform lists. Intel macOS uses the arm64 metadata placeholder and must fail before installation. Rmut has one package for all systems, so the bridge requires the same release URL and checksum on every host. No release version or digest needs updating in the model.

For Oximut, a separate source check extracts the five explicit rejection guards before the wrapper write. Lean proves their order matches the reference and that all 32 Boolean states allow publication exactly when every check passes. The Intel macOS rejection takes precedence. To exercise a failing proof, run `cd proofs && python3 ../scripts/check-lean-install.py --mutate` after the normal check.

These are proofs of a model with a Ruby metadata replay. The guard extractor trusts the current syntax. It does not interpret Ruby control flow. The harness does not execute install methods, authenticate downloads or prove Homebrew behavior. The regular installation jobs exercise Homebrew separately.

The replay executes Ruby from the checkout. Tap CI uses the same repository and actor condition for this read-only job and the workflow checks, including the four release bot dispatch paths. The job checks all supported formulas together. If a release changes the formula DSL or archive naming convention, update the replay adapter and its model alongside the change. A version or checksum change alone needs no adapter edit.
