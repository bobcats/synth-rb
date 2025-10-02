# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

**synth-rb** is a pure Ruby synthetic data generator with first-class Sorbet support. Users define schemas using typed classes and generate realistic test data powered by the Faker gem.

## Commands

### Testing
```bash
# Run all tests
bundle exec rspec

# Run integration tests only
bundle exec rspec spec/synth/integration/

# Run a specific test file
bundle exec rspec spec/synth/types/boolean_spec.rb

# Run a specific test by line number
bundle exec rspec spec/synth/integration/array_fields_spec.rb:10

# Run tests with Rake (includes RuboCop)
rake spec
```

### Development
```bash
# Install dependencies
bin/setup

# Interactive console with gem loaded
bin/console

# Run linter
bundle exec rubocop

# Run both tests and linter
rake
```

## Architecture

### Core Design Philosophy

This project follows **instance-based type configuration** rather than class-based generation. Each type is a configured instance that knows how to generate values.

**User-facing API:**
```ruby
class Status < T::Enum
  enums do
    Active = new
    Inactive = new
    Pending = new
  end
end

class Address < Synth::Schema
  field :street, Synth::Type::Name
  field :city, Synth::Type::Name
  field :zip, Synth::Type::Integer, range: 10000..99999
  field :unit, Synth::Type::Integer, range: 1..999, optional: 0.3  # 30% have unit numbers
end

class User < Synth::Schema
  field :id, Synth::Type::Integer, range: 1..1000
  field :name, Synth::Type::Name
  field :email, Synth::Type::Email
  field :nickname, Synth::Type::Name, optional: true  # 50% present
  field :bio, Synth::Type::Name, optional: 0.2  # 20% present
  field :active, Synth::Type::Boolean, frequency: 0.8
  field :status, Status  # T::Enum field
  field :tags, Synth::Type::Array[String], length: 1..5
  field :address, Address  # Nested schema
  field :previous_addresses, Synth::Type::Array[Address], length: 0..3  # Array of schemas
end

users = User.generate(count: 100)
```

**Internal behavior:**
- `Schema.field` accepts a type class + options (e.g., `Integer, range: 1..10`)
- `Schema.normalize_type` converts the class + options into a configured type instance (e.g., `Integer.new(range: 1..10)`)
- Each field stores a fully-configured type instance
- Generation calls `type_instance.generate` on each stored instance

### Key Components

**`lib/synth/type.rb`** - Type system base
- `Synth::Type` is a module that all types include
- Each type is a plain Ruby class with:
  - `initialize` accepting configuration (e.g., `range:`, `frequency:`, `length:`)
  - `#generate` instance method that produces a value
- **Concrete types** (generate specific data):
  - `Name` - Person names via Faker
  - `Email` - Email addresses via Faker
  - `Phone` - Phone numbers via Faker
  - `City` - City names via Faker
  - `Company` - Company names via Faker
  - `Word` - Single words via Faker
  - `Sentence` - Sentences via Faker
  - `Paragraph` - Paragraphs via Faker
  - `UUID` - UUIDs via SecureRandom
  - `Boolean` - true/false with configurable frequency
  - `Integer` - Integers with configurable range
  - `String` - Random words (alias for Word)
  - `Time` - Times with configurable range
- **Wrapper types** (modify other types):
  - `Array` - Parameterized collections: `Array[ElementType]`
  - `NestedSchema` - Wraps Schema classes for nested objects
  - `Enum` - Wraps T::Enum classes for union types
  - `Optional` - Wraps any type to conditionally return `nil`

**`lib/synth/schema.rb`** - Schema base class
- `Synth::Schema` is an abstract base class for user-defined schemas
- `field(name, type, **options)`:
  - Normalizes type class + options → type instance
  - Stores instance in `fields` hash
  - Defines accessor method
- `generate(count:, seed:)`: Creates N instances with generated data
- `normalize_type(type, options)`: Converts classes to configured instances

**Type Normalization Flow:**
1. User writes: `field :id, Integer, range: 1..10, optional: 0.3`
2. `Schema.field` calls `normalize_type(Integer, {range: 1..10, optional: 0.3})`
3. Normalization extracts `optional: 0.3` from options
4. Detects `Integer` class → creates `Synth::Type::Integer.new(range: 1..10)`
5. Wraps in `Optional.new(wrapped_type: integer_instance, presence_frequency: 0.3)`
6. Configured Optional instance stored in field definition
7. During generation: calls `optional_instance.generate` which may return `nil` (70% chance) or delegates to `integer_instance.generate` (30% chance)

### Type Instance Architecture

All types follow the same pattern:

```ruby
class Boolean
  include Type

  attr_reader :frequency

  def initialize(frequency: 0.5)
    @frequency = frequency
  end

  def generate
    rand < frequency
  end
end

class Optional
  include Type

  attr_reader :wrapped_type, :presence_frequency

  def initialize(wrapped_type:, presence_frequency: 0.5)
    @wrapped_type = wrapped_type
    @presence_frequency = presence_frequency
  end

  def generate
    rand < presence_frequency ? wrapped_type.generate : nil
  end
end
```

Configuration lives in the instance, not passed at generation time. Wrapper types (like `Optional`, `Array`, `NestedSchema`) delegate to other type instances.

### Test Organization

- `spec/synth/` - Unit tests for Schema and Type base classes
- `spec/synth/types/` - Unit tests for individual type classes
- `spec/synth/integration/` - End-to-end tests showing complete workflows

Integration tests demonstrate real-world usage patterns and should pass with the public API. Unit tests may use internal APIs and need updating when refactoring internals.

## Development Approach

This project uses strict **Test-Driven Development (TDD)** with Red-Green-Refactor cycles:

1. **RED**: Write failing test
2. **GREEN**: Write minimal code to pass
3. **REFACTOR**: Clean up while keeping tests green

The TDD plan is tracked in `doc/tasks/002-synthrb-pure-ruby/tdd_plan.md`.

## Sorbet Integration

- All library code uses `# typed: strict`
- Runtime type checking via `sorbet-runtime` gem
- Use `::Integer`, `::String`, `::Array`, `::Range` to reference Ruby built-in classes and avoid conflicts with `Synth::Type::Integer`, `Synth::Type::String`, etc.
- Type signatures required on all public methods

## Key Implementation Details

### Built-in Type Normalization

`Schema.normalize_type` handles Ruby built-in classes:
- `Integer` → `Synth::Type::Integer.new(**options)`
- `String` → `Synth::Type::String.new(**options)`

This allows users to write `field :id, Integer, range: 1..10` instead of requiring `Synth::Type::Integer`.

### Array Type Parameterization

`Synth::Type::Array[ElementType]` uses a class method that returns a configured instance:

```ruby
class Array
  def self.[](element_type, length: (1..5), element_options: {})
    new(
      element_type: normalize_element_type(element_type),
      length: length,
      element_options: element_options
    )
  end
end
```

The `[]` syntax is syntactic sugar for creating a configured Array instance.

### Nested Schema Support

Schemas can be nested arbitrarily deep. When a field's type is a Schema subclass:

1. `normalize_type` detects `type < Synth::Schema`
2. Wraps it in `Synth::Type::NestedSchema` instance
3. During generation, `NestedSchema#generate` calls `schema_class.generate(count: 1).first`

**Arrays of schemas** also work via the same mechanism:
```ruby
field :locations, Synth::Type::Array[Address], length: 2..5
```

The `Array.normalize_element_type` method delegates to `Schema.normalize_type_to_instance`, ensuring consistent type handling throughout.

### Optional/Nullable Field Support

Fields can be optional (may be `nil`) using the `optional:` parameter:

**Syntax:**
```ruby
field :nickname, Synth::Type::Name, optional: true     # 50% present
field :bio, Synth::Type::Name, optional: 0.3           # 30% present
field :metadata, Integer, range: 1..100, optional: 0.0 # always nil
```

**Implementation:**
1. `normalize_type` extracts `optional:` from options before processing
2. Normalizes the base type to an instance
3. If `optional` is present:
   - Converts `true` → 0.5 (50% presence frequency)
   - Uses numeric value as presence frequency (0.0 = always nil, 1.0 = never nil)
   - Wraps type instance in `Synth::Type::Optional` with the frequency
4. `Optional#generate` returns `nil` with probability `(1 - presence_frequency)`, otherwise delegates to wrapped type

This works with any type including nested schemas and arrays.

### T::Enum Support

Fields can use Sorbet's T::Enum classes for union/variant types:

**Syntax:**
```ruby
class Status < T::Enum
  enums do
    Active = new
    Inactive = new
    Pending = new
  end
end

class Order < Synth::Schema
  field :id, Integer, range: 1..1000
  field :status, Status  # T::Enum field
end
```

**Implementation:**
1. `normalize_type_to_instance` detects T::Enum subclasses by checking if the class responds to `.values` and returns an array
2. Wraps the enum class in `Synth::Type::Enum`
3. `Enum#generate` calls `enum_class.values.sample` to randomly select an enum value
4. Generated value is an actual enum instance (e.g., `Status::Active`)

This allows type-safe union types with automatic random selection from the defined enum values.

### Time Support

Fields can use Ruby's Time class for temporal data generation:

**Syntax:**
```ruby
class Event < Synth::Schema
  field :id, Integer, range: 1..1000
  field :created_at, Time  # Uses default range (past year to now)
  field :scheduled_for, Time, range: Time.new(2024, 1, 1)..Time.new(2024, 12, 31)
  field :deleted_at, Time, optional: 0.2  # 20% of events have a deletion time
end
```

**Implementation:**
1. `normalize_type_to_instance` detects the Time class and wraps it in `Synth::Type::Time`
2. `Time#initialize` accepts a `range:` parameter (defaults to 1 year ago to now)
3. `Time#generate` converts the time range to timestamps, generates a random float between them, and converts back to Time
4. Works seamlessly with optional fields and seeding for reproducibility

**Examples:**
```ruby
# Default range (past year)
field :created_at, Time

# Custom range
field :event_date, Time, range: Time.new(2024, 1, 1)..Time.new(2024, 12, 31)

# Narrow range (specific day and hour)
field :meeting_time, Time, range: Time.new(2024, 6, 15, 9, 0, 0)..Time.new(2024, 6, 15, 17, 0, 0)

# Optional time field
field :deleted_at, Time, optional: 0.1  # 10% have deletion timestamp
```

### Additional Custom Types

The library includes several additional custom types powered by Faker and Ruby's standard library:

**Faker-based types:**
```ruby
# Contact information
field :phone, Synth::Type::Phone        # → Faker::PhoneNumber.phone_number
field :city, Synth::Type::City          # → Faker::Address.city
field :company, Synth::Type::Company    # → Faker::Company.name

# Text content
field :keyword, Synth::Type::Word       # → Faker::Lorem.word (single word)
field :title, Synth::Type::Sentence     # → Faker::Lorem.sentence
field :description, Synth::Type::Paragraph  # → Faker::Lorem.paragraph

# Unique identifiers
field :id, Synth::Type::UUID            # → SecureRandom.uuid
```

**Complete example:**
```ruby
class Profile < Synth::Schema
  field :user_id, Synth::Type::UUID
  field :name, Synth::Type::Name
  field :email, Synth::Type::Email
  field :phone, Synth::Type::Phone
  field :city, Synth::Type::City
  field :company, Synth::Type::Company
  field :bio, Synth::Type::Paragraph
  field :keywords, Synth::Type::Array[Synth::Type::Word], length: 3..7
end

profiles = Profile.generate(count: 100)
```

All custom types work seamlessly with:
- Optional fields: `field :phone, Synth::Type::Phone, optional: 0.8`
- Arrays: `field :cities, Synth::Type::Array[Synth::Type::City], length: 2..5`
- Seeding for reproducibility: `Profile.generate(count: 10, seed: 42)`

### Shared Type Normalization

`Schema.normalize_type_to_instance` is the shared normalization logic used by:
- `Schema.normalize_type` - for field types
- `Array.normalize_element_type` - for array element types

This eliminates code duplication and ensures Schema classes, built-in types (Integer, String), and Synth types are all handled consistently.

### Backward Compatibility in Schema

`Schema.normalize_type` handles both:
- Type classes with options: `Integer, range: 1..10`
- Pre-configured instances: `Integer.new(range: 1..10)`
- Array instances with additional options (merges them)

This ensures flexibility in how users define fields.
