# frozen_string_literal: true

RSpec.describe "Simple Schema with Name field" do
  # Define test schema outside the examples (T::Struct can't be subclassed dynamically)
  class TestUser < Synth::Schema
    field :name, Synth::Type::Name
  end

  it "can define a schema with one Name field" do
    # Should be able to instantiate
    expect { TestUser.new(name: "John") }.not_to raise_error
  end

  it "generates an array of instances" do
    result = TestUser.generate(count: 1)

    expect(result).to be_an(Array)
    expect(result.length).to eq(1)
    expect(result.first).to be_a(TestUser)
  end

  it "generates a name using the Name type" do
    result = TestUser.generate(count: 1)
    user = result.first

    expect(user.name).to be_a(String)
    expect(user.name).not_to be_empty
  end
end
