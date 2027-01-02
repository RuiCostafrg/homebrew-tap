class Oximut < Formula
  desc "Rust/Oxc mutation testing with a Vitest adapter"
  homepage "https://github.com/RuiCostafrg/oximut"
  version "2.6.0"
  license "MIT"

  # Each platform installs its own validated prefix and the matching Node
  # runtime. Linux x86-64, Linux arm64 and macOS on Apple silicon are released.
  on_linux do
    on_intel do
      url "https://github.com/RuiCostafrg/oximut/releases/download/v2.6.0/oximut-2.6.0-linux-x64-prefix.tar.gz"
      sha256 "8234b86d9b7664e7c4431451d537556ac7acfde63759c9cbbcf298d68e1d11d2"

      resource "node-runtime" do
        url "https://nodejs.org/dist/v26.15.1/node-v26.15.1-linux-x64.tar.xz"
        sha256 "382e7f8a496c242fcfa2063d23d7904cb5b0629a6cb059e26548f047511e41ae"
      end
    end
    on_arm do
      url "https://github.com/RuiCostafrg/oximut/releases/download/v2.6.0/oximut-2.6.0-linux-arm64-prefix.tar.gz"
      sha256 "793549853e6c8bf321d484afb3d1144152ad40eda2177e20a1b4c6f1b56c4754"

      resource "node-runtime" do
        url "https://nodejs.org/dist/v26.15.1/node-v26.15.1-linux-arm64.tar.xz"
        sha256 "47740c479c839dec174bfffccda8207540211c4d33031759fa168472f2fa6420"
      end
    end
  end

  on_macos do
    on_arm do
      url "https://github.com/RuiCostafrg/oximut/releases/download/v2.6.0/oximut-2.6.0-darwin-arm64-prefix.tar.gz"
      sha256 "7ccf028e498e3fb99440332221eb1b90f31e1e1a6bf7695e1619b2194ca5fa25"

      resource "node-runtime" do
        url "https://nodejs.org/dist/v26.15.1/node-v26.15.1-darwin-arm64.tar.xz"
        sha256 "6c0bb15defe2f5ce840456c1fbb47a9e53a5783ae6a6da0014b73bb81f0d2d20"
      end
    end
    on_intel do
      # There is no Intel macOS prefix. Point at the arm64 one only so the
      # formula loads; `install` stops with an explanation before using it.
      url "https://github.com/RuiCostafrg/oximut/releases/download/v2.6.0/oximut-2.6.0-darwin-arm64-prefix.tar.gz"
      sha256 "7ccf028e498e3fb99440332221eb1b90f31e1e1a6bf7695e1619b2194ca5fa25"
    end
  end

  depends_on "python@3.13"

  BINARY_SHA256 = {
    "linux-x64"    => "7ad76552564b4458cc73a8b19d418f53b83038e4776f0e01eef21b83c6aa45f3",
    "linux-arm64"  => "b21aaffbe34ed104a778747d22c3b1f22018733e769e502c23b06c3aa4de37b8",
    "darwin-arm64" => "f220bf0e5ebf1df35616ac18afd8d812ca23decf0936d621c763dc937a49bc72",
  }.freeze

  # Preserve the exact native binary and npm tree; no strip, rebuild or npm ci.
  skip_clean :all

  def install
    odie "Oximut supports Linux (x86-64 and arm64) and macOS on Apple silicon only; macOS on Intel is not supported." if OS.mac? && Hardware::CPU.intel?
    platform = if OS.mac? then "darwin-arm64" else (Hardware::CPU.arm? ? "linux-arm64" : "linux-x64") end
    # Homebrew normally strips the sole top-level archive directory.
    root = buildpath
    root /= "relocated prefix with spaces" unless (root/"bin/oximut").file?
    odie "Missing validated prefix" unless (root/"lib/oximut/oximut").file?
    (libexec/"validated-prefix").install root/"bin", root/"lib"
    resource("node-runtime").stage { (libexec/"node").install Dir["*"] }
    node = libexec/"node/bin/node"
    npm = libexec/"node/bin/npm"
    ENV.prepend_path "PATH", libexec/"node/bin"
    odie "Wrong Node" unless Utils.safe_popen_read(node, "--version").strip == "v26.15.1"
    odie "Wrong npm" unless Utils.safe_popen_read(npm, "--version").strip == "11.21.3"
    odie "Binary differs from reviewed R3" unless Digest::SHA256.file(libexec/"validated-prefix/lib/oximut/oximut").hexdigest == BINARY_SHA256.fetch(platform)
    (bin/"oximut").write <<~SH
      #!/bin/sh
      export PATH="#{libexec}/node/bin:#{Formula["python@3.13"].opt_libexec}/bin:$PATH"
      exec "#{Formula["python@3.13"].opt_bin}/python3.13" "#{libexec}/validated-prefix/bin/oximut" "$@"
    SH
    (bin/"oximut").chmod 0755
  end

  def caveats
    <<~EOS
      Validated on Ubuntu 24.04 (x86-64 and arm64, glibc 2.39) and macOS 15 on Apple silicon.
      macOS validation runs without a sandbox (bubblewrap is Linux-only).
      Node 26.15.1 and npm 11.21.3 are bundled runtime resources.
      This formula installs the exact validated GitHub release prefix.
    EOS
  end

  test do
    assert_match "2.6.0", shell_output("#{bin}/oximut --version")
    assert_match "--source", shell_output("#{bin}/oximut --help")
    (testpath/"package.json").write '{"type":"module"}'
    (testpath/"vitest.config.mjs").write 'export default { test: { include: ["subject.test.js"] } };'
    (testpath/"subject.js").write 'export const positive = value => value > 0;'
    (testpath/"subject.test.js").write <<~JS
      import { test, expect } from "vitest";
      import { positive } from "./subject.js";
      import { execFileSync } from "node:child_process";
      test("Python runtime", () => { expect(execFileSync("python3", ["-c", "import sys; print(sys.version_info[:2])"]).toString().trim()).toBe("(3, 13)"); });
      test("host PATH", () => { expect(execFileSync("true").length).toBe(0); });
      test("positive", () => { expect(positive(1)).toBe(true); expect(positive(0)).toBe(false); });
    JS
    cp_r libexec/"validated-prefix/lib/oximut/node_modules", testpath/"node_modules"
    ["fresh", "persistent"].each do |execution|
      report = testpath/"#{execution}.json"
      counters = testpath/"zygote-counters-#{execution}"
      counters.mkpath
      with_env("OXIMUT_ZYGOTE_COUNTERS_DIR" => counters.to_s) do
        system bin/"oximut", "--root", testpath, "--config", "vitest.config.mjs",
               "--source", "subject.js", "--execution", execution, "--report", report
      end
      data = JSON.parse(report.read)
      assert_equal "passed", data.fetch("baseline").fetch("outcome")
      assert_equal true, data.fetch("summary").fetch("complete")
      assert_operator data.fetch("summary").fetch("killed"), :>=, 1
      next unless execution == "persistent"

      # zygote=on only says it was requested; the pool's counters prove the
      # prebuilt addon loaded under the private Node and forked mutant workers.
      assert data.fetch("diagnostics").any? { |line| line.include?("zygote=on") }, "zygote is not on"
      totals = Hash.new(0)
      counters.children.each { |file| JSON.parse(file.read).each { |key, value| totals[key] += value } }
      assert_operator totals["forks"], :>, 0, "no mutant worker was forked from the zygote"
      assert_equal 0, totals["zygoteFailures"]
    end
  end
end
