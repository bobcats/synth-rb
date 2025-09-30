# frozen_string_literal: true
# typed: strict

require "sorbet-runtime"
require_relative "synth/version"
require_relative "synth/type"
require_relative "synth/schema"

module Synth
  class Error < StandardError; end
end
