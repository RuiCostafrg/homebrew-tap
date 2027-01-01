class Rmut < Formula
  desc "Mutation testing for C# projects"
  homepage "https://github.com/RuiCostafrg/rmut"
  url "https://github.com/RuiCostafrg/rmut/releases/download/v0.2.0/Rmut.0.2.0.nupkg"
  version "0.2.0"
  sha256 "df47267441342816d1a0a9e6328a44b06c8fa7dd3056b1b214e0530d74ef3c91"
  license "MIT"

  depends_on "dotnet@10" => :test
  uses_from_macos "unzip" => :build

  def install
    # Homebrew takes a NuGet package for an Office document and does not unpack it.
    system "unzip", "-q", "Rmut.#{version}.nupkg", "tools/*"
    libexec.install Dir["tools/net10.0/any/*"]
    (bin/"rmut").write <<~SH
      #!/bin/sh
      if ! command -v dotnet >/dev/null; then
        echo "Rmut needs the .NET 10 SDK, and dotnet is not on the PATH." >&2
        exit 1
      fi
      exec dotnet "#{libexec}/Rmut.Cli.dll" "$@"
    SH
  end

  def caveats
    <<~TEXT
      Rmut uses the dotnet on your PATH and needs the .NET 10 SDK.
    TEXT
  end

  test do
    ENV.prepend_path "PATH", Formula["dotnet@10"].opt_bin
    assert_match "Usage: rmut run", shell_output("#{bin}/rmut --help")
  end
end
