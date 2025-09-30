# frozen_string_literal: true

require_relative "lib/synth/version"

Gem::Specification.new do |spec|
  spec.name = "synth"
  spec.version = Synth::VERSION
  spec.authors = ["Brian Ripp-Field"]
  spec.email = ["brian@madsalty.com"]

  spec.summary = "Schema-based synthetic data generation with Sorbet"
  spec.description = "A pure Ruby synthetic data generator with first-class Sorbet support. Define schemas using typed structs and generate realistic test data."
  spec.homepage = "https://github.com/bobcats/synth-rb"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.0.0"

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = "https://github.com/bobcats/synth-rb"
  spec.metadata["changelog_uri"] = "https://github.com/bobcats/synth-rb/blob/main/CHANGELOG.md"

  # Specify which files should be added to the gem when it is released.
  # The `git ls-files -z` loads the files in the RubyGem that have been added into git.
  gemspec = File.basename(__FILE__)
  spec.files = IO.popen(%w[git ls-files -z], chdir: __dir__, err: IO::NULL) do |ls|
    ls.readlines("\x0", chomp: true).reject do |f|
      (f == gemspec) ||
        f.start_with?(*%w[bin/ test/ spec/ features/ .git .github appveyor Gemfile])
    end
  end
  spec.bindir = "exe"
  spec.executables = spec.files.grep(%r{\Aexe/}) { |f| File.basename(f) }
  spec.require_paths = ["lib"]

  # Runtime dependencies
  spec.add_dependency "faker", "~> 3.0"
  spec.add_dependency "sorbet-runtime", "~> 0.5"

  # For more information and examples about making a new gem, check out our
  # guide at: https://bundler.io/guides/creating_gem.html
end
