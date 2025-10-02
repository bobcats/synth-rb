# frozen_string_literal: true
# typed: strict

require "sorbet-runtime"
require "faker"
require "securerandom"

module Synth
  # Base module for all type generators
  #
  # The Type module defines the protocol for all synthetic data generators in synth-rb.
  # All types are instance-based - they store configuration and implement #generate.
  #
  # Type Architecture:
  # - Concrete types: Generate specific data types
  #   * Faker-based: Name, Email, Phone, City, Company, Word, Sentence, Paragraph
  #   * Ruby built-ins: Boolean, Integer, String, Time
  #   * SecureRandom: UUID
  # - Wrapper types: Modify or compose other types
  #   * Array - Collections of elements
  #   * NestedSchema - Nested schema instances
  #   * Enum - T::Enum value selection
  #   * Optional - Nullable fields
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
    # Default time range: 1 year ago to now
    DEFAULT_TIME_RANGE = (::Time.now - (365 * 24 * 60 * 60)..::Time.now).freeze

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

    # Concrete type: generates phone numbers
    class Phone
      include Type
      extend T::Sig

      sig { override.returns(::String) }
      def generate
        Faker::PhoneNumber.phone_number
      end
    end

    # Concrete type: generates city names
    class City
      include Type
      extend T::Sig

      sig { override.returns(::String) }
      def generate
        Faker::Address.city
      end
    end

    # Concrete type: generates company names
    class Company
      include Type
      extend T::Sig

      sig { override.returns(::String) }
      def generate
        Faker::Company.name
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

    # Concrete type: generates single words
    class Word
      include Type
      extend T::Sig

      sig { override.returns(::String) }
      def generate
        Faker::Lorem.word
      end
    end

    # Concrete type: generates sentences
    class Sentence
      include Type
      extend T::Sig

      sig { override.returns(::String) }
      def generate
        Faker::Lorem.sentence
      end
    end

    # Concrete type: generates paragraphs
    class Paragraph
      include Type
      extend T::Sig

      sig { override.returns(::String) }
      def generate
        Faker::Lorem.paragraph
      end
    end

    # Concrete type: generates UUIDs
    class UUID
      include Type
      extend T::Sig

      sig { override.returns(::String) }
      def generate
        SecureRandom.uuid
      end
    end

    # Concrete type: generates times with range option
    class Time
      include Type
      extend T::Sig

      sig { returns(T::Range[::Time]) }
      attr_reader :range

      sig { params(range: T::Range[::Time]).void }
      def initialize(range: DEFAULT_TIME_RANGE)
        @range = range
      end

      sig { override.returns(::Time) }
      def generate
        # Convert range to timestamps
        start_time = range.begin.to_f
        end_time = range.end.to_f

        # Generate random timestamp within range
        random_timestamp = start_time + rand * (end_time - start_time)

        # Convert back to Time
        ::Time.at(random_timestamp)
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
          element_type: normalize_element_type(element_type, element_options),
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
      sig { params(type: T.untyped, options: T::Hash[Symbol, T.untyped]).returns(T.untyped) }
      def self.normalize_element_type(type, options = {})
        # Use Schema's normalization to handle all type conversions consistently
        # This ensures arrays of schemas work correctly
        require_relative 'schema' unless defined?(Synth::Schema)
        Synth::Schema.normalize_type_to_instance(type, options)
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

    # Type wrapper for T::Enum classes
    #
    # Wraps a T::Enum subclass and randomly selects from its values.
    # Automatically created by Schema.normalize_type when a T::Enum class is used as a field type.
    #
    # Example:
    #   class Status < T::Enum
    #     enums do
    #       Active = new
    #       Inactive = new
    #     end
    #   end
    #
    #   class Order < Synth::Schema
    #     field :status, Status  # Automatically wrapped in Enum
    #   end
    class Enum
      include Type
      extend T::Sig

      sig { returns(T.untyped) }
      attr_reader :enum_class

      sig { params(enum_class: T.untyped).void }
      def initialize(enum_class:)
        @enum_class = enum_class
      end

      sig { override.returns(T.untyped) }
      def generate
        # Get all enum values and pick one randomly
        enum_class.values.sample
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
