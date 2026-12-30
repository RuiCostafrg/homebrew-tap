# Execute the actual Ruby branches without downloading or installing anything.
require "json"

module OS
  def self.mac? = ARGV[1] == "darwin"
  def self.linux? = ARGV[1] == "linux"
end

module Hardware
  module CPU
    def self.arm? = ARGV[2] == "arm64"
    def self.intel? = ARGV[2] == "x64"
  end
end

class Formula
  class << self
    def inherited(formula)
      @formula = formula
    end

    attr_reader :formula

    def desc(*) = nil
    def homepage(*) = nil
    def license(*) = nil
    def depends_on(*) = nil
    def uses_from_macos(*) = nil
    def skip_clean(*) = nil
    def test(*) = nil
    def on_linux = (yield if OS.linux?)
    def on_macos = (yield if OS.mac?)
    def on_arm = (yield if Hardware::CPU.arm?)
    def on_intel = (yield if Hardware::CPU.intel?)

    def metadata
      @metadata ||= {}
    end

    def record(key, value)
      raise "duplicate #{key}" if metadata.key?(key)
      metadata[key] = value
    end

    def version(value) = record("version", value)
    def url(value) = record("#{@resource}url", value)
    def sha256(value) = record("#{@resource}sha256", value)

    def resource(name)
      raise "unexpected resource #{name}" unless name == "node-runtime"
      @resource = "node_"
      yield
      @resource = nil
    end
  end
end

load ARGV.fetch(0)
formula = Formula.formula
if formula.const_defined?(:BINARY_SHA256)
  formula.record("digests", formula.const_get(:BINARY_SHA256))
elsif formula.method_defined?(:target_triple)
  formula.record("triple", formula.new.target_triple)
end
puts JSON.generate(formula.metadata)
