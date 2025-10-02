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
      if type.respond_to?(:generate) && !type.is_a?(Class)
        return type
      end

      # If it's a built-in Ruby class, create corresponding Synth type instance
      if type == ::Integer
        return Synth::Type::Integer.new(**options)
      elsif type == ::String
        return Synth::Type::String.new(**options)
      elsif type == ::Time
        return Synth::Type::Time.new(**options)
      end

      # If it's a T::Enum subclass, wrap it in Enum
      if type.is_a?(Class) && type.respond_to?(:values)
        # T::Enum classes have a .values method that returns all enum instances
        begin
          # Try to call .values to verify it's a T::Enum
          if type.values.is_a?(::Array)
            return Synth::Type::Enum.new(enum_class: type)
          end
        rescue
          # Not a T::Enum, continue to other checks
        end
      end

      # If it's a Schema subclass, wrap it in NestedSchema
      if type.is_a?(Class) && type < Synth::Schema
        return Synth::Type::NestedSchema.new(schema_class: type)
      end

      # If it's a Synth::Type class, create instance with options
      if type.is_a?(Class)
        begin
          return type.new(**options)
        rescue ArgumentError
          # Type doesn't accept these options, try without
          return type.new
        end
      end

      # Unknown type - return as-is and hope it works
      type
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
      # Extract optional from options before processing
      optional_value = options.delete(:optional)

      # Special case: If it's an Array instance with additional options, recreate with merged options
      # This allows syntax like: field :tags, Synth::Type::Array[String], length: 10
      # where Array[String] already created an instance, but we need to merge the length option
      if type.is_a?(Synth::Type::Array) && !options.empty?
        merged_options = {}

        # If element_options changed, need to recreate element_type with new options
        element_options = options[:element_options] || type.element_options
        if options[:element_options] && type.element_type.is_a?(Synth::Type::Integer)
          merged_options[:element_type] = Synth::Type::Integer.new(**element_options)
        elsif options[:element_options] && type.element_type.is_a?(Synth::Type::String)
          merged_options[:element_type] = Synth::Type::String.new(**element_options)
        else
          merged_options[:element_type] = type.element_type
        end

        merged_options[:length] = options[:length] || type.length
        merged_options[:element_options] = element_options
        type_instance = Synth::Type::Array.new(**merged_options)
      else
        # Use shared normalization logic
        type_instance = normalize_type_to_instance(type, options)
      end

      # If optional is specified, wrap in Optional type
      if optional_value
        presence_frequency = if optional_value == true
                               Synth::Type::DEFAULT_PRESENCE_FREQUENCY  # optional: true means 50% presence
                             else
                               optional_value.to_f  # Use the numeric value
                             end

        return Synth::Type::Optional.new(
          wrapped_type: type_instance,
          presence_frequency: presence_frequency
        )
      end

      type_instance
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
      if type_instance.respond_to?(:generate)
        type_instance.generate
      else
        # Fallback for unknown types
        nil
      end
    end
  end
end
