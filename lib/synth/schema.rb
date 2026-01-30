# frozen_string_literal: true
# typed: strict

require "sorbet-runtime"

module Synth
  # Base class for synthetic data schemas
  #
  # Schema provides a declarative DSL for defining synthetic data generators.
  # Subclass Schema and use the `field` class method to define your data structure.
  #
  # Usage:
  #   class User < Synth::Schema
  #     field :name, Synth::Type::Name
  #     field :age, Integer, range: 18..65
  #     field :email, Synth::Type::Email, optional: 0.8
  #   end
  #
  #   users = User.generate(count: 100)
  #
  # Features:
  # - Built-in Ruby types (Integer, String) are automatically wrapped in Synth types
  # - All types support options passed as keyword arguments
  # - Nested schemas supported by using another Schema class as a field type
  # - Arrays supported via Synth::Type::Array[ElementType]
  # - Optional/nullable fields via optional: parameter
  # rubocop:disable Metrics/ClassLength
  class Schema
    extend T::Sig
    extend T::Helpers

    abstract!

    # Store field values in a hash (better for JIT)
    sig { returns(T::Hash[Symbol, T.untyped]) }
    attr_reader :data

    # Track field definitions at class level
    sig { returns(T::Hash[Symbol, T.untyped]) }
    def self.fields
      @fields ||= {}
    end

    # Define a field on the schema
    #
    # Creates a field definition and generates an accessor method.
    # The type will be normalized to a configured type instance.
    #
    # @param name [Symbol] Field name
    # @param type [Class, Object] Type class or instance
    # @param options [Hash] Configuration options for the type
    #
    # Examples:
    #   field :id, Integer                              # Uses default range
    #   field :age, Integer, range: 18..65              # Custom range
    #   field :active, Synth::Type::Boolean             # Uses default frequency
    #   field :verified, Synth::Type::Boolean, frequency: 0.8
    #   field :nickname, String, optional: true         # 50% nil
    #   field :bio, String, optional: 0.3               # 30% present, 70% nil
    sig { params(name: Symbol, type: T.untyped, options: T.untyped).void }
    def self.field(name, type, **options)
      # Convert type to a configured instance
      type_instance = normalize_type(type, options)

      fields[name] = { type: type_instance }

      # Define accessor method
      define_method(name) do
        @data[name]
      end
    end

    # Normalize a type (class or instance) to a type instance
    #
    # This is shared logic used by both Schema.field and Array element type normalization.
    # It handles multiple input formats and converts them to configured type instances:
    #
    # - Type instances (already configured) → returned as-is
    # - Built-in Ruby classes (Integer, String, Time) → wrapped in corresponding Synth::Type
    # - T::Enum subclasses → wrapped in Enum
    # - Schema subclasses → wrapped in NestedSchema
    # - Synth::Type classes → instantiated with provided options
    #
    # @param type [Class, Object] The type to normalize (class or instance)
    # @param options [Hash] Configuration options to pass to the type constructor
    # @return [Object] A configured type instance that responds to #generate
    sig { params(type: T.untyped, options: T::Hash[Symbol, T.untyped]).returns(T.untyped) }
    def self.normalize_type_to_instance(type, options = {})
      # If already a type instance (responds to generate), return as-is
      return type if type.respond_to?(:generate) && !type.is_a?(Class)

      # Try each type conversion strategy in order
      result = convert_builtin_type(type, options) ||
               convert_enum_type(type) ||
               convert_schema_type(type)

      return result if result

      # Try generic Synth::Type class instantiation
      convert_synth_type(type, options) || type
    end

    # Convert built-in Ruby classes to Synth types
    sig { params(type: T.untyped, options: T::Hash[Symbol, T.untyped]).returns(T.nilable(T.untyped)) }
    def self.convert_builtin_type(type, options)
      return Synth::Type::Integer.new(**options) if type == ::Integer
      return Synth::Type::String.new(**options) if type == ::String
      return Synth::Type::Time.new(**options) if type == ::Time

      nil
    end

    # Convert T::Enum classes to Synth::Type::Enum
    sig { params(type: T.untyped).returns(T.nilable(T.untyped)) }
    def self.convert_enum_type(type)
      return unless type.is_a?(Class) && type.respond_to?(:values)

      # Verify it's actually a T::Enum by checking if .values returns an array
      Synth::Type::Enum.new(enum_class: type) if type.values.is_a?(::Array)
    rescue StandardError
      # Not a valid T::Enum
      nil
    end

    # Convert Schema subclasses to NestedSchema
    sig { params(type: T.untyped).returns(T.nilable(T.untyped)) }
    def self.convert_schema_type(type)
      Synth::Type::NestedSchema.new(schema_class: type) if type.is_a?(Class) && type < Synth::Schema
    end

    # Convert Synth::Type classes to instances
    sig { params(type: T.untyped, options: T::Hash[Symbol, T.untyped]).returns(T.nilable(T.untyped)) }
    def self.convert_synth_type(type, options)
      return unless type.is_a?(Class)

      # Try to instantiate with options, fallback to no options if that fails
      type.new(**options)
    rescue ArgumentError
      type.new
    end

    # Normalize to a Synth::Type instance with optional wrapping
    #
    # This is the main entry point for field type normalization. It:
    # 1. Extracts and handles the :optional parameter
    # 2. Handles special case of Array instances with additional options (merging configuration)
    # 3. Delegates to normalize_type_to_instance for basic type conversion
    # 4. Wraps in Optional type if :optional parameter was provided
    #
    # @param type [Class, Object] The type to normalize
    # @param options [Hash] Configuration options, may include :optional
    # @return [Object] A configured type instance, possibly wrapped in Optional
    sig { params(type: T.untyped, options: T::Hash[Symbol, T.untyped]).returns(T.untyped) }
    def self.normalize_type(type, options = {})
      optional_value = options.delete(:optional)

      type_instance = if type.is_a?(Synth::Type::Array) && !options.empty?
                        merge_array_options(type, options)
                      else
                        normalize_type_to_instance(type, options)
                      end

      wrap_optional(type_instance, optional_value)
    end

    # Merge additional options into an existing Array instance
    sig { params(array_type: Synth::Type::Array, options: T::Hash[Symbol, T.untyped]).returns(Synth::Type::Array) }
    def self.merge_array_options(array_type, options)
      element_options = options[:element_options] || array_type.element_options
      element_type = recreate_element_type(array_type.element_type, options[:element_options], element_options)

      Synth::Type::Array.new(
        element_type: element_type,
        length: options[:length] || array_type.length,
        element_options: element_options
      )
    end

    # Recreate element type with new options if needed
    sig do
      params(
        element_type: T.untyped,
        has_new_options: T.untyped,
        element_options: T::Hash[Symbol, T.untyped]
      ).returns(T.untyped)
    end
    def self.recreate_element_type(element_type, has_new_options, element_options)
      return element_type unless has_new_options

      case element_type
      when Synth::Type::Integer then Synth::Type::Integer.new(**element_options)
      when Synth::Type::String then Synth::Type::String.new(**element_options)
      else element_type
      end
    end

    # Wrap a type instance in Optional if optional_value is present
    sig { params(type_instance: T.untyped, optional_value: T.untyped).returns(T.untyped) }
    def self.wrap_optional(type_instance, optional_value)
      return type_instance unless optional_value

      presence_frequency = optional_value == true ? Synth::Type::DEFAULT_PRESENCE_FREQUENCY : optional_value.to_f

      Synth::Type::Optional.new(
        wrapped_type: type_instance,
        presence_frequency: presence_frequency
      )
    end

    # Initialize with hash storage
    sig { params(attrs: T.untyped).void }
    def initialize(**attrs)
      @data = T.let(attrs, T::Hash[Symbol, T.untyped])
    end

    # Generate instances
    sig { params(count: Integer, seed: T.nilable(Integer)).returns(T::Array[T.attached_class]) }
    def self.generate(count:, seed: nil)
      Random.srand(seed) if seed

      count.times.map do
        props = {}

        fields.each do |name, field_def|
          type_instance = field_def[:type]
          props[name] = generate_value(type_instance)
        end

        new(**props)
      end
    end

    # Generate a value for a type instance
    #
    # Delegates to the type instance's #generate method. All Synth types
    # implement this protocol.
    #
    # @param type_instance [Object] A type instance that responds to #generate
    # @return [Object] The generated value
    sig { params(type_instance: T.untyped).returns(T.untyped) }
    def self.generate_value(type_instance)
      # All type instances should respond to .generate
      return type_instance.generate if type_instance.respond_to?(:generate)

      # Fallback for unknown types
      nil
    end
  end
  # rubocop:enable Metrics/ClassLength
end
