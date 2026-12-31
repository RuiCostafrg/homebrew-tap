![homebrew-tap banner](assets/readme-banner.svg)

# Homebrew tap

Install [RuiCostafrg’s](https://github.com/RuiCostafrg) prebuilt developer tools on
macOS or Linux. **Choose the check you want**, then copy the install command
below it. You only need one formula to get started.

| I want to… | Install | macOS | Linux |
| --- | --- | --- | --- |
| Find complex TypeScript functions with low coverage | [ts-crap](#ts-crap) | Apple silicon, Intel | arm64, x64 |
| Rank C# methods by complexity and coverage | [dotnet-crap](#dotnet-crap) | Apple silicon, Intel | arm64, x64 |
| Check whether Vitest catches changes in JavaScript or TypeScript | [oximut](#oximut) | Apple silicon | arm64, x64 |
| Check whether xUnit tests catch changes in C# | [rmut](#rmut) | Apple silicon, Intel | arm64, x64 |

Use [Homebrew](https://docs.brew.sh/Taps) and the fully qualified names below.
There is no separate `brew tap` step. The Linux formulas use glibc.
For Windows, see the upstream release options for the two CRAP scanners.

## ts-crap

```sh
brew install RuiCostafrg/tap/ts-crap
ts-crap --help
```

From a TypeScript project, try `ts-crap --root . --only-failing --sort crap --top 20`.
The scanner doesn't need Rust, a C compiler or Node.js. The Linux build requires
glibc 2.35+. To collect fresh Vitest or Jest coverage, use the
[project's npm helpers](https://github.com/RuiCostafrg/typescript-crap#use-coverage-from-your-tests).

[Formula](Formula/ts-crap.rb) · [Source and usage](https://github.com/RuiCostafrg/typescript-crap) · [VS Code benchmark](https://github.com/RuiCostafrg/typescript-crap#performance)

## dotnet-crap

```sh
brew install RuiCostafrg/tap/dotnet-crap
dotnet-crap --help
```

From a C# repository with a `src` directory, try `dotnet-crap --root . --top 10 src`.
The scanner needs neither Rust nor the .NET SDK. You still need the SDK for
`dotnet test` if you [collect coverage](https://github.com/RuiCostafrg/dotnet-crap#scan-with-coverage).

[Formula](Formula/dotnet-crap.rb) · [Source and usage](https://github.com/RuiCostafrg/dotnet-crap) · [C# measurements](https://github.com/RuiCostafrg/dotnet-crap/blob/main/docs/EVALUATION.md)

> Both CRAP scanners treat missing coverage as 0%. A scan without evidence
> identifies complexity hotspots, not proof of missing tests.

## oximut

```sh
brew install RuiCostafrg/tap/oximut
oximut --version
oximut --help
```

The formula installs the validated release bundle with its matching Node runtime
and a Homebrew Python dependency. Your project must still provide working Vitest
tests. The tested hosts are Ubuntu 24.04 (x64 or arm64) and macOS 15 on Apple
silicon. There is **no Intel Mac build** of Oximut.

[Formula](Formula/oximut.rb) · [Compatibility](https://github.com/RuiCostafrg/oximut/blob/main/docs/compatibility.md) · [StrykerJS comparisons](https://github.com/RuiCostafrg/oximut#performance)

## rmut

```sh
brew install RuiCostafrg/tap/rmut
rmut --help
```

Rmut runs your xUnit tests, so it needs the .NET 10 SDK. It uses the `dotnet` on
your PATH, and the formula doesn't install one. The Linux build requires glibc 2.35+.

[Source and usage](https://github.com/RuiCostafrg/rmut)

## Which install method?

| Choose | When |
| --- | --- |
| This tap | You want one command on your workstation and prefer Homebrew updates. |
| npm or NuGet | Your team pins a specific tool version with the project. Check the upstream project for its supported package channel. |
| Upstream release archive | You need a particular release, a different supported platform or an offline install. |

The linked benchmarks measure the tools, **not installation speed**. Installing
a binary through Homebrew does not by itself make a scan faster.

## Updates

Replace `ts-crap` with the formula you installed:

```sh
brew update
brew info RuiCostafrg/tap/ts-crap
brew upgrade RuiCostafrg/tap/ts-crap
```

If a new upstream version isn't visible yet, check the
[open update PRs](https://github.com/RuiCostafrg/homebrew-tap/pulls).
An upstream release and a merged tap update are separate events.

<details>
<summary>How updates are verified</summary>

The [CRAP sync](.github/workflows/sync.yml), the
[Oximut sync](.github/workflows/sync-oximut.yml) and the
[Rmut sync](.github/workflows/sync-rmut.yml) check hourly or on manual
dispatch. They check stable releases and verify provenance against the
source workflow, tag and commit. An already-open update is a no-op.

The protected `homebrew` environment requires owner approval before an update
PR opens. Read-only CI tests proposed formulas on macOS and Linux. RuiCostafrg
reviews and merges after checks pass. Updates use short-lived GitHub tokens,
not a stored personal token or deploy key. Formula SHA-256 hashes verify the
downloaded archives.

</details>

<details>
<summary>Meet the Workshop mascot 🐾</summary>

![Illustrated brindle Workshop dog, homebrew-tap mascot](docs/workshop-mascot.gif)

[View the still illustration](docs/workshop-mascot.webp).

[More project mascots at Rui’s Workshop](https://rui-dog-portfolio.joseruiacosta.chatgpt.site).

</details>
