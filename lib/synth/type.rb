# frozen_string_literal: true
# typed: strict

require "sorbet-runtime"
require "faker"

module Synth
  # Base module for all type generators
  module Type
    extend T::Sig
    extend T::Helpers

    # All types must implement generate as an instance method
    sig { abstract.returns(T.untyped) }
    def generate; end

    # Concrete type: generates names
    class Name
      include Type
      extend T::Sig

      sig { override.returns(::String) }
      def generate
        Faker::Name.name
      end
    end

    # Concrete type: generates emails
    class Email
      include Type
      extend T::Sig

      sig { override.returns(::String) }
      def generate
        Faker::Internet.email
      end
    end

    # Concrete type: generates booleans with frequency option
    class Boolean
      include Type
      extend T::Sig

      sig { returns(Float) }
      attr_reader :frequency

      sig { params(frequency: Float).void }
      def initialize(frequency: 0.5)
        @frequency = frequency
      end

      sig { override.returns(T::Boolean) }
      def generate
        rand < frequency
      end
    end

    # Concrete type: generates integers with range option
    class Integer
      include Type
      extend T::Sig

      sig { returns(T::Range[::Integer]) }
      attr_reader :range

      sig { params(range: T::Range[::Integer]).void }
      def initialize(range: (0..1000))
        @range = range
      end

      sig { override.returns(::Integer) }
      def generate
        rand(range)
      end
    end

    # Concrete type: generates strings
    class String
      include Type
      extend T::Sig

      sig { void }
      def initialize
      end

      sig { override.returns(::String) }
      def generate
        Faker::Lorem.word
      end
    end

    # Parameterized type: generates arrays of specified element type
    class Array
      include Type
      extend T::Sig

      sig { returns(T.untyped) }
      attr_reader :element_type

      sig { returns(T.any(::Integer, T::Range[::Integer])) }
      attr_reader :length

      sig { returns(T::Hash[Symbol, T.untyped]) }
      attr_reader :element_options

      sig { params(element_type: T.untyped, length: T.any(::Integer, T::Range[::Integer]), element_options: T::Hash[Symbol, T.untyped]).void }
      def initialize(element_type:, length: (1..5), element_options: {})
        @element_type = element_type
        @length = length
        @element_options = element_options
      end

      # Syntactic sugar: Array[String] or Array[String, length: 3]
      sig { params(element_type: T.untyped, length: T.any(::Integer, T::Range[::Integer]), element_options: T::Hash[Symbol, T.untyped]).returns(Array) }
      def self.[](element_type, length: (1..5), element_options: {})
        new(
          element_type: normalize_element_type(element_type),
          length: length,
          element_options: element_options
        )
      end

      sig { override.returns(T::Array[T.untyped]) }
      def generate
        actual_length = length.is_a?(::Range) ? rand(length) : length

        actual_length.times.map do
          # If element_type is a type instance, call generate
          if element_type.respond_to?(:generate)
            element_type.generate
          else
            nil
          end
        end
      end

      # Normalize built-in Ruby types to Synth type instances
      # Delegates to Schema's shared normalization logic
      sig { params(type: T.untyped).returns(T.untyped) }
      def self.normalize_element_type(type)
        # Use Schema's normalization to handle all type conversions consistently
        # This ensures arrays of schemas work correctly
        require_relative 'schema' unless defined?(Synth::Schema)
        Synth::Schema.normalize_type_to_instance(type)
      end
    end

    # Type wrapper for nested schemas
    class NestedSchema
      include Type
      extend T::Sig

      sig { returns(T.untyped) }
      attr_reader :schema_class

      sig { params(schema_class: T.untyped).void }
      def initialize(schema_class:)
        @schema_class = schema_class
      end

      sig { override.returns(T.untyped) }
      def generate
        # Generate a single instance of the nested schema
        schema_class.generate(count: 1).first
      end
    end
  end
end
