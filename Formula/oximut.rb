class Oximut < Formula
  desc "Rust/Oxc mutation testing with a Vitest adapter"
  homepage "https://github.com/RuiCostafrg/oximut"
  version "2.3.1"
  license "MIT"

  # Each platform installs its own validated prefix and the matching Node
  # runtime. Linux x86-64, Linux arm64 and macOS on Apple silicon are released.
  on_linux do
    on_intel do
      url "https://github.com/RuiCostafrg/oximut/releases/download/v2.3.1/oximut-2.3.1-linux-x64-prefix.tar.gz"
      sha256 "10961a0b44eac875e8f00fbc20ecb1d3f03e5bc6f9efa759b1dd7564d2b2f357"

      resource "node-runtime" do
        url "https://nodejs.org/dist/v26.3.1/node-v26.3.1-linux-x64.tar.xz"
        sha256 "55647180e4ae58ffeaa3294e89aa4abda7c371dfbd64b44cbdb022980177aae0"
      end
    end
    on_arm do
      url "https://github.com/RuiCostafrg/oximut/releases/download/v2.3.1/oximut-2.3.1-linux-arm64-prefix.tar.gz"
      sha256 "512ad3527ca91b60d77b6466fa10d8e297c1bca3d55a1a6c9eb7c25a31ba2527"

      resource "node-runtime" do
        url "https://nodejs.org/dist/v26.3.1/node-v26.3.1-linux-arm64.tar.xz"
        sha256 "c021380e64d1314d1218ab1f31e0f5b0f28f1f54ac779ef72a16c2bda0ca5c30"
      end
    end
  end

  on_macos do
    on_arm do
      url "https://github.com/RuiCostafrg/oximut/releases/download/v2.3.1/oximut-2.3.1-darwin-arm64-prefix.tar.gz"
      sha256 "fe32244ea07b2b63d050230d2fb6fffc604cc656aab8a19f475b1c90ff9b60f9"

      resource "node-runtime" do
        url "https://nodejs.org/dist/v26.3.1/node-v26.3.1-darwin-arm64.tar.xz"
        sha256 "49aca22a8c2992c16688baa512a7b00c41a4608e9675fcaa81534767bf1116ce"
      end
    end
    on_intel do
      # There is no Intel macOS prefix. Point at the arm64 one only so the
      # formula loads; `install` stops with an explanation before using it.
      url "https://github.com/RuiCostafrg/oximut/releases/download/v2.3.1/oximut-2.3.1-darwin-arm64-prefix.tar.gz"
      sha256 "fe32244ea07b2b63d050230d2fb6fffc604cc656aab8a19f475b1c90ff9b60f9"
    end
  end

  depends_on "python@3.13"

  BINARY_SHA256 = {
    "linux-x64"    => "9f4aaae8f763c927299c659d4a57098bd0fefd80f661c5606b07f559ae54d56b",
    "linux-arm64"  => "d69e11bcbf714898033b8b483ed6d72e123b0f3f209d2bc6006d40ee77ac67d9",
    "darwin-arm64" => "24ce796c861bb0e6dbe476f555003c38d90bc12a1e9f409a2e4bf897f4d65aa8",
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
    odie "Wrong Node" unless Utils.safe_popen_read(node, "--version").strip == "v26.3.1"
    odie "Wrong npm" unless Utils.safe_popen_read(npm, "--version").strip == "11.16.0"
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
      Node 26.3.1 and npm 11.16.0 are bundled runtime resources.
      This formula installs the exact validated GitHub release prefix.
    EOS
  end

  test do
    assert_match "2.3.1", shell_output("#{bin}/oximut --version")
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
