# frozen_string_literal: true

RSpec.describe Synth::Type::Boolean do
  it "includes Synth::Type" do
    expect(Synth::Type::Boolean.ancestors).to include(Synth::Type)
  end

  describe "#generate" do
    it "returns true or false" do
      bool_type = Synth::Type::Boolean.new
      result = bool_type.generate
      expect([true, false]).to include(result)
    end

    it "returns false when frequency is 0.0" do
      bool_type = Synth::Type::Boolean.new(frequency: 0.0)
      100.times do
        result = bool_type.generate
        expect(result).to eq(false)
      end
    end

    it "returns true when frequency is 1.0" do
      bool_type = Synth::Type::Boolean.new(frequency: 1.0)
      100.times do
        result = bool_type.generate
        expect(result).to eq(true)
      end
    end

    it "respects frequency option statistically" do
      bool_type = Synth::Type::Boolean.new(frequency: 0.3)
      results = 1000.times.map { bool_type.generate }
      true_count = results.count(true)

      # ~30% should be true (within tolerance)
      expect(true_count).to be_within(50).of(300)
    end

    it "defaults to 50% when no frequency provided" do
      bool_type = Synth::Type::Boolean.new
      results = 1000.times.map { bool_type.generate }
      true_count = results.count(true)

      # ~50% should be true (within tolerance)
      expect(true_count).to be_within(50).of(500)
    end
  end
end
