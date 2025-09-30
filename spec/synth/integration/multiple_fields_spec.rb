# frozen_string_literal: true

RSpec.describe "Schema with multiple fields of different types" do
  class TestPerson < Synth::Schema
    field :id, Integer, range: 1..1000
    field :name, Synth::Type::Name
    field :age, Integer, range: 18..65
  end

  it "generates all fields" do
    result = TestPerson.generate(count: 1)
    person = result.first

    expect(person.id).not_to be_nil
    expect(person.name).not_to be_nil
    expect(person.age).not_to be_nil
  end

  it "generates correct types for each field" do
    result = TestPerson.generate(count: 1)
    person = result.first

    expect(person.id).to be_a(Integer)
    expect(person.name).to be_a(String)
    expect(person.age).to be_a(Integer)
  end

  it "respects constraints on each field" do
    result = TestPerson.generate(count: 50)

    result.each do |person|
      expect(person.id).to be_between(1, 1000)
      expect(person.name).not_to be_empty
      expect(person.age).to be_between(18, 65)
    end
  end
end
