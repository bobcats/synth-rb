# frozen_string_literal: true

RSpec.describe Synth::Type::Array do
  it "supports parameterized syntax" do
    string_array = Synth::Type::Array[String]
    expect(string_array).to respond_to(:generate)
  end

  describe "Synth::Type::Array[String]" do
    it "generates an array" do
      string_array = Synth::Type::Array[String]
      result = string_array.generate
      expect(result).to be_an(Array)
    end

    it "generates array with default length (1..5)" do
      string_array = Synth::Type::Array[String]
      result = string_array.generate
      expect(result.length).to be_between(1, 5)
    end

    it "generates array with exact length" do
      string_array = Synth::Type::Array[String, length: 3]
      result = string_array.generate
      expect(result.length).to eq(3)
    end

    it "generates array with length range" do
      string_array = Synth::Type::Array[String, length: 2..4]
      result = string_array.generate
      expect(result.length).to be_between(2, 4)
    end

    it "generates strings as elements" do
      string_array = Synth::Type::Array[String, length: 5]
      result = string_array.generate
      expect(result).to all(be_a(String))
    end
  end

  describe "Synth::Type::Array[Integer]" do
    it "generates integers as elements" do
      int_array = Synth::Type::Array[Integer, length: 5]
      result = int_array.generate
      expect(result).to all(be_a(Integer))
    end

    it "passes element options through" do
      int_array = Synth::Type::Array[Integer, length: 10, element_options: { range: 1..10 }]
      result = int_array.generate
      expect(result).to all(be_between(1, 10))
    end
  end

  describe "Synth::Type::Array[Synth::Type::Name]" do
    it "generates Synth::Type names as elements" do
      name_array = Synth::Type::Array[Synth::Type::Name, length: 3]
      result = name_array.generate
      expect(result.length).to eq(3)
      expect(result).to all(be_a(String))
      expect(result).to all(match(/\w+/))
    end
  end
end
