# frozen_string_literal: true
# typed: strict

require "sorbet-runtime"

module Synth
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

    # Define a field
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
    # This is shared logic used by both Schema and Array types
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

    # Normalize to a Synth::Type instance
    sig { params(type: T.untyped, options: T::Hash[Symbol, T.untyped]).returns(T.untyped) }
    def self.normalize_type(type, options = {})
      # Special case: If it's an Array instance with additional options, recreate with merged options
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
        return Synth::Type::Array.new(**merged_options)
      end

      # Use shared normalization logic
      normalize_type_to_instance(type, options)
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
