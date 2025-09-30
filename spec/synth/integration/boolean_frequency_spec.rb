# frozen_string_literal: true

RSpec.describe "Boolean fields with frequency option" do
  it "generates boolean values without frequency option" do
    class TestBasicBoolean < Synth::Schema
      field :active, Synth::Type::Boolean
    end

    result = TestBasicBoolean.generate(count: 10)

    result.each do |obj|
      expect([true, false]).to include(obj.active)
    end
  end

  it "generates always false when frequency is 0.0" do
    class TestAlwaysFalse < Synth::Schema
      field :active, Synth::Type::Boolean, frequency: 0.0
    end

    results = TestAlwaysFalse.generate(count: 100)

    results.each do |obj|
      expect(obj.active).to eq(false)
    end
  end

  it "generates always true when frequency is 1.0" do
    class TestAlwaysTrue < Synth::Schema
      field :active, Synth::Type::Boolean, frequency: 1.0
    end

    results = TestAlwaysTrue.generate(count: 100)

    results.each do |obj|
      expect(obj.active).to eq(true)
    end
  end

  it "generates approximately 70% true when frequency is 0.7" do
    class TestSeventyPercent < Synth::Schema
      field :active, Synth::Type::Boolean, frequency: 0.7
    end

    results = TestSeventyPercent.generate(count: 1000)
    true_count = results.count { |obj| obj.active }

    # Should be around 700 out of 1000 (within reasonable tolerance)
    expect(true_count).to be_within(50).of(700)
  end

  it "generates approximately 50% true when frequency is 0.5" do
    class TestFiftyPercent < Synth::Schema
      field :active, Synth::Type::Boolean, frequency: 0.5
    end

    results = TestFiftyPercent.generate(count: 1000)
    true_count = results.count { |obj| obj.active }

    # Should be around 500 out of 1000 (within reasonable tolerance)
    expect(true_count).to be_within(50).of(500)
  end
end
