# frozen_string_literal: true

RSpec.describe Synth::Type::Email do
  it "includes Synth::Type" do
    expect(Synth::Type::Email.ancestors).to include(Synth::Type)
  end

  describe "#generate" do
    it "returns a String" do
      email_type = Synth::Type::Email.new
      expect(email_type.generate).to be_a(String)
    end

    it "calls Faker::Internet.email" do
      allow(Faker::Internet).to receive(:email).and_return("test@example.com")

      email_type = Synth::Type::Email.new
      result = email_type.generate

      expect(Faker::Internet).to have_received(:email)
      expect(result).to eq("test@example.com")
    end

    it "generates valid-looking email addresses" do
      email_type = Synth::Type::Email.new
      10.times do
        email = email_type.generate
        expect(email).to match(/\A[\w+\-.]+@[a-z\d\-]+(\.[a-z\d\-]+)*\.[a-z]+\z/i)
      end
    end
  end
end
