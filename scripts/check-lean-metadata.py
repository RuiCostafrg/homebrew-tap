"""Generate finite Lean checks from actual tap formula metadata."""
import argparse
import json
from pathlib import Path
import re
import subprocess
import tempfile

MODEL = "import Std\nabbrev Rows := List (String × String)\ndef platforms : List String := [\"linux-x64\", \"linux-arm64\", \"darwin-arm64\"]\ndef triples : List String := [\"aarch64-apple-darwin\", \"x86_64-apple-darwin\", \"aarch64-unknown-linux-gnu\", \"x86_64-unknown-linux-gnu\"]\ndef oximutOk (prefixes node : Rows) (digests : List String) : Bool :=\n  prefixes.map Prod.fst == platforms ++ [\"darwin-x64\"] &&\n  prefixes.map Prod.snd == platforms ++ [\"darwin-arm64\"] &&\n  node == platforms.zip platforms && digests == platforms\ndef crapOk (targets : List String) : Bool := targets == triples\n"
def extract(text, kind):
    url = r'^\s*url "([^"]+)"\s*$'
    urls = re.findall(url, text, re.M)
    url_digest_pattern = url.replace(r'\s*$', '') + r'\n\s*sha256 "[0-9a-f]{64}"'
    if len(re.findall(url_digest_pattern, text, re.M)) != len(urls):
        raise ValueError(f"{kind}: a URL is not followed by a SHA-256")
    version = re.search(r'^\s*version "([^"]+)"', text, re.M)[1]
    archives = [u for u in urls if "releases/download/" in u]
    if not all("/v"+version+"/" in u for u in archives):
        raise ValueError(f"{kind}: release version differs from formula version")
    if kind != "oximut":
        tokens = re.findall(r'if OS\.(mac|linux)\?|if Hardware::CPU\.(arm|intel)\?|url "([^"]+)"', text.split("  license")[0])
        order = []
        os = cpu = ""
        for host, arch, asset in tokens:
            if host:
                os = host
            elif arch:
                cpu = arch
            else:
                expected = ("aarch64" if cpu == "arm" else "x86_64") + ("-apple-darwin" if os == "mac" else "-unknown-linux-gnu")
                actual = asset.split("/")[-1].removeprefix(kind + "-").removesuffix(".tar.xz")
                order.append((expected, actual))
        return f"crapOk {lean([x[1] for x in order])} && {lean([x[0] for x in order])} == triples"
    tokens = re.findall(r'^\s*on_(linux|macos|intel|arm) do|^\s*url "([^"]+)"', text, re.M)
    os = cpu = ""
    prefix, nodes = [], []
    for branch, asset in tokens:
        if branch in ("linux", "macos"):
            os = "linux" if branch == "linux" else "darwin"
        elif branch:
            cpu = "arm64" if branch == "arm" else "x64"
        elif "releases/download/" in asset:
            actual = asset.split("/")[-1].removeprefix(f"oximut-{version}-").removesuffix("-prefix.tar.gz")
            prefix.append((f"{os}-{cpu}", actual))
        elif "nodejs.org" in asset:
            actual = re.search(r'((?:linux|darwin)-(?:x64|arm64))\.tar\.xz$', asset)[1]
            nodes.append((f"{os}-{cpu}", actual))
    digests = re.findall(r'^\s*"([^"]+)"\s*=> "[0-9a-f]{64}"', text, re.M)
    guard = re.search(r'^  def install\n    odie "[^"]+" if OS\.mac\? && Hardware::CPU\.intel\?\n', text, re.M)
    if not guard:
        raise ValueError("Intel macOS metadata must not become an install path")
    return f"oximutOk {lean(prefix)} {lean(nodes)} {lean(digests)}"

def lean(item):
    if isinstance(item, tuple):
        return "(" + ", ".join(map(lean, item)) + ")"
    if isinstance(item, list):
        return "[" + ", ".join(map(lean, item)) + "]"
    return json.dumps(item)

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--lean", default="lean")
    parser.add_argument("--mutate", action="store_true", help="deliberately corrupt first archive target")
    options = parser.parse_args()
    checks = []
    for formula in sorted((Path(__file__).resolve().parents[1] / "Formula").glob("*.rb")):
        text = formula.read_text(encoding="utf-8")
        if options.mutate and not checks:
            text = re.sub(r'(url "https://github.com/[^"]+?)(linux-x64|aarch64-apple-darwin)', r'\1BROKEN-ARCH', text, count=1)
        checks.append(f"theorem {formula.stem.replace('-', '_')}_main_metadata : ({extract(text, formula.stem)}) = true := by decide")
    if not checks:
        raise ValueError("No formula files")
    with tempfile.TemporaryDirectory() as scratch:
        path = Path(scratch) / "TapMetadata.lean"
        path.write_text(MODEL + "\n".join(checks) + "\n", encoding="utf-8")
        subprocess.run([options.lean, str(path)], check=True)
    print(f"Lean checked {len(checks)} formula metadata claims")

if __name__ == "__main__":
    main()
