# frozen_string_literal: true
# typed: strict

require "sorbet-runtime"
require "faker"

module Synth
  # Base module for all type generators
  #
  # The Type module defines the protocol for all synthetic data generators in synth-rb.
  # All types are instance-based - they store configuration and implement #generate.
  #
  # Type Architecture:
  # - Concrete types (Name, Email, Boolean, Integer, String): Generate specific data types
  # - Parameterized types (Array): Generate collections of other types
  # - Wrapper types (NestedSchema, Optional): Wrap other types to modify behavior
  #
  # All types follow the same pattern:
  # 1. Include the Type module
  # 2. Store configuration in instance variables
  # 3. Implement #generate to produce values
  module Type
    extend T::Sig
    extend T::Helpers

    # Default configuration constants
    DEFAULT_BOOLEAN_FREQUENCY = 0.5
    DEFAULT_INTEGER_RANGE = (0..1000).freeze
    DEFAULT_ARRAY_LENGTH = (1..5).freeze
    DEFAULT_PRESENCE_FREQUENCY = 0.5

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
      def initialize(frequency: DEFAULT_BOOLEAN_FREQUENCY)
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
      def initialize(range: DEFAULT_INTEGER_RANGE)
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

      sig { override.returns(::String) }
      def generate
        Faker::Lorem.word
      end
    end

    # Parameterized type: generates arrays of specified element type
    #
    # Supports convenient bracket syntax: Array[String] or Array[Integer, length: 10]
    # Can generate arrays of any type, including nested schemas.
    #
    # Examples:
    #   Array[String]                                    # 1-5 random words
    #   Array[Integer, length: 10]                       # Exactly 10 integers
    #   Array[Integer, length: 3..7, element_options: {range: 1..100}]  # 3-7 integers in range 1..100
    #   Array[MySchema]                                  # Array of nested schema instances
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
      def initialize(element_type:, length: DEFAULT_ARRAY_LENGTH, element_options: {})
        @element_type = element_type
        @length = length
        @element_options = element_options
      end

      # Syntactic sugar: Array[String] or Array[String, length: 3]
      sig { params(element_type: T.untyped, length: T.any(::Integer, T::Range[::Integer]), element_options: T::Hash[Symbol, T.untyped]).returns(Array) }
      def self.[](element_type, length: DEFAULT_ARRAY_LENGTH, element_options: {})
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
    #
    # Wraps a Schema subclass so it can be used as a field type.
    # Automatically created by Schema.normalize_type when a Schema class is used as a field type.
    #
    # Example:
    #   class Address < Synth::Schema
    #     field :city, String
    #   end
    #
    #   class User < Synth::Schema
    #     field :address, Address  # Automatically wrapped in NestedSchema
    #   end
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

    # Type wrapper for optional/nullable fields
    #
    # Wraps any type to make it optionally nil based on a presence frequency.
    # Automatically created by Schema.normalize_type when :optional parameter is provided.
    #
    # Examples:
    #   field :nickname, String, optional: true        # 50% chance of nil
    #   field :bio, String, optional: 0.7              # 70% present, 30% nil
    #   field :metadata, String, optional: 0.0         # Always nil
    #   field :verified, Boolean, optional: 1.0        # Never nil (always has value)
    class Optional
      include Type
      extend T::Sig

      sig { returns(T.untyped) }
      attr_reader :wrapped_type

      sig { returns(Float) }
      attr_reader :presence_frequency

      sig { params(wrapped_type: T.untyped, presence_frequency: Float).void }
      def initialize(wrapped_type:, presence_frequency: DEFAULT_PRESENCE_FREQUENCY)
        @wrapped_type = wrapped_type
        @presence_frequency = presence_frequency
      end

      sig { override.returns(T.untyped) }
      def generate
        # Return nil based on presence frequency
        # presence_frequency = 0.7 means 70% chance of being present (not nil)
        if rand < presence_frequency
          wrapped_type.generate
        else
          nil
        end
      end
    end
  end
end
