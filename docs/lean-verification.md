# Lean verification map

Run with Python 3 and Lean 4.35.0:

```sh
python3 scripts/check-lean-metadata.py
python3 scripts/check-lean-install.py
```

Append `--mutate` to either command for an expected failure. The first changes an archive target; the second drops the npm gate in a temporary model.

- **Formula metadata:** Expected architecture-specific archive names and checksums, Oximut Node resource platform selection and intentional Intel-macOS restriction. SHA-256 strings are checked for structure, not against downloaded artifacts.
- **Oximut install entry point:** Extracts all explicit guard statements before the launcher wrapper write, pins their order, and checks that every Boolean combination rejects the wrapper unless all gates pass. Also proves Intel macOS rejects before the other checks.
- **Outside the model:** Ruby/Homebrew semantics, binary identity from downloaded artifacts, file moves and failures, real environment/Node/Python resolution, workflow executions, and native installs. The pre-write check models wrapper publication, not rollback of earlier filesystem operations. Scripts and workflows are not formally verified.
