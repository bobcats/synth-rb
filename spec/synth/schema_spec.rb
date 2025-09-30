# frozen_string_literal: true

RSpec.describe Synth::Schema do
  it "exists as a class" do
    expect(Synth::Schema).to be_a(Class)
  end

  it "is abstract" do
    expect { Synth::Schema.new }.to raise_error(RuntimeError, /abstract/)
  end

  it "can be subclassed" do
    test_schema = Class.new(Synth::Schema)
    expect(test_schema.superclass).to eq(Synth::Schema)
  end

  it "stores data in a hash" do
    test_schema = Class.new(Synth::Schema) do
      field :name, String
    end

    instance = test_schema.new(name: "John")
    expect(instance.data).to eq({ name: "John" })
  end

  it "provides accessor methods for fields" do
    test_schema = Class.new(Synth::Schema) do
      field :name, String
    end

    instance = test_schema.new(name: "John")
    expect(instance.name).to eq("John")
  end
end
