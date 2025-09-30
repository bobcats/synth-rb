# frozen_string_literal: true

RSpec.describe Synth::Type::Array do
  it "supports parameterized syntax" do
    string_array = Synth::Type::Array[String]
    expect(string_array).to respond_to(:generate)
  end

  describe "Synth::Type::Array[String]" do
    let(:string_array) { Synth::Type::Array[String] }

    it "generates an array" do
      result = string_array.generate
      expect(result).to be_an(Array)
    end

    it "generates array with default length (1..5)" do
      result = string_array.generate
      expect(result.length).to be_between(1, 5)
    end

    it "generates array with exact length" do
      result = string_array.generate(length: 3)
      expect(result.length).to eq(3)
    end

    it "generates array with length range" do
      result = string_array.generate(length: 2..4)
      expect(result.length).to be_between(2, 4)
    end

    it "generates strings as elements" do
      result = string_array.generate(length: 5)
      expect(result).to all(be_a(String))
    end
  end

  describe "Synth::Type::Array[Integer]" do
    let(:int_array) { Synth::Type::Array[Integer] }

    it "generates integers as elements" do
      result = int_array.generate(length: 5)
      expect(result).to all(be_a(Integer))
    end

    it "passes element options through" do
      result = int_array.generate(length: 10, element_options: { range: 1..10 })
      expect(result).to all(be_between(1, 10))
    end
  end

  describe "Synth::Type::Array[Synth::Type::Name]" do
    let(:name_array) { Synth::Type::Array[Synth::Type::Name] }

    it "generates Synth::Type names as elements" do
      result = name_array.generate(length: 3)
      expect(result.length).to eq(3)
      expect(result).to all(be_a(String))
      expect(result).to all(match(/\w+/))
    end
  end
end
