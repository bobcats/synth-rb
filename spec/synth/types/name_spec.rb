# frozen_string_literal: true

RSpec.describe Synth::Type::Name do
  it "includes Synth::Type" do
    expect(Synth::Type::Name.included_modules).to include(Synth::Type)
  end

  describe ".generate" do
    it "returns a String" do
      result = Synth::Type::Name.generate
      expect(result).to be_a(String)
    end

    it "calls Faker::Name.name" do
      allow(Faker::Name).to receive(:name).and_return("John Doe")

      result = Synth::Type::Name.generate

      expect(Faker::Name).to have_received(:name)
      expect(result).to eq("John Doe")
    end
  end
end
