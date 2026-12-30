"""Feed actual Ruby branch selections to Lean for all four OS/CPU pairs."""
import json
from pathlib import Path
import re
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
HOSTS = ["linux-x64", "linux-arm64", "darwin-arm64", "darwin-x64"]
REPOS = {"ts-crap": "typescript-crap", "dotnet-crap": "dotnet-crap", "oximut": "oximut", "rmut": "rmut"}


def replay(formula, host):
    result = subprocess.run(
        ["ruby", str(ROOT / "scripts/formula-replay.rb"), str(formula), *host.split("-")],
        check=True, text=True, capture_output=True,
    )
    row = json.loads(result.stdout)
    for key in ("sha256", "node_sha256"):
        if key == "sha256" or "node_url" in row:
            if not re.fullmatch("[0-9a-f]{64}", row[key]):
                raise ValueError(f"{formula} {host}: malformed {key}")
    return row


def render(value):
    if isinstance(value, tuple):
        return "(" + ", ".join(map(render, value)) + ")"
    if isinstance(value, list):
        return "[" + ", ".join(map(render, value)) + "]"
    if not re.fullmatch("[a-zA-Z0-9_-]+", value):
        raise ValueError(f"unexpected target {value!r}")
    return json.dumps(value)


def extract(formula):
    kind = formula.stem
    hosts = HOSTS if kind in ("oximut", "rmut") else [HOSTS[i] for i in (2, 3, 1, 0)]
    rows = [replay(formula, host) for host in hosts]
    version, = {row["version"] for row in rows}
    if kind == "rmut":
        # One package holds the engines for all systems.
        url = f"https://github.com/RuiCostafrg/rmut/releases/download/v{version}/Rmut.{version}.nupkg"
        if any(row["url"] != url or row["sha256"] != rows[0]["sha256"] for row in rows):
            raise ValueError("rmut: expected the same release package on every host")
        return f"onePackageOk {render(hosts)}"
    base = f"https://github.com/RuiCostafrg/{REPOS[kind]}/releases/download/v{version}/{kind}-"
    targets, nodes = [], []
    for host, row in zip(hosts, rows):
        suffix = f"{re.escape(version)}-(.+)-prefix\\.tar\\.gz" if kind == "oximut" else r"(.+)\.tar\.xz"
        archive = re.fullmatch(re.escape(base) + suffix, row["url"])
        if not archive:
            raise ValueError(f"{host}: unexpected release URL {row['url']}")
        targets.append((host, archive[1]))
        if "node_url" in row:
            node = re.fullmatch(r"https://nodejs\.org/dist/(v[0-9.]+)/node-\1-(.+)\.tar\.xz", row["node_url"])
            if not node:
                raise ValueError(f"{host}: unexpected Node URL")
            nodes.append((host, node[2]))
    if kind != "oximut":
        return f"crapOk {render([t for _, t in targets])} && crapOk {render([r['triple'] for r in rows])}"
    digests = rows[0]["digests"]
    if any(row["digests"] != digests for row in rows) or any(
        not re.fullmatch("[0-9a-f]{64}", digest) for digest in digests.values()
    ):
        raise ValueError("inconsistent or malformed binary digests")
    return f"oximutOk {render(targets)} {render(nodes)} {render(sorted(digests))}"


def main():
    checks = ["import Tap"]
    for formula in sorted((ROOT / "Formula").glob("*.rb")):
        name = formula.stem.replace("-", "_") + "_metadata"
        checks.append(f"theorem {name} : ({extract(formula)}) = true := by decide")
        checks.append(f"#print axioms {name}")
    if len(checks) == 1:
        raise ValueError("No formula files")
    with tempfile.TemporaryDirectory() as scratch:
        path = Path(scratch) / "TapMetadata.lean"
        path.write_text("\n".join(checks) + "\n")
        subprocess.run(["lake", "env", "lean", "-DwarningAsError=true", str(path)], check=True)


if __name__ == "__main__":
    main()
