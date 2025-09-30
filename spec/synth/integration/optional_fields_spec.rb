# frozen_string_literal: true

RSpec.describe "Optional field support" do
  class TestUserWithOptional < Synth::Schema
    field :name, Synth::Type::Name
    field :nickname, Synth::Type::Name, optional: true
    field :age, Synth::Type::Integer, range: 18..65, optional: 0.3  # 30% chance of being present
  end

  it "generates required fields as non-nil" do
    results = TestUserWithOptional.generate(count: 10)

    results.each do |user|
      expect(user.name).not_to be_nil
      expect(user.name).to be_a(String)
    end
  end

  it "generates optional: true fields as nil sometimes" do
    results = TestUserWithOptional.generate(count: 100)

    # Should have some nils and some values
    nicknames = results.map(&:nickname)

    expect(nicknames).to include(nil)
    expect(nicknames.compact).not_to be_empty
  end

  it "respects optional: 0.0 (always nil)" do
    class TestAlwaysNil < Synth::Schema
      field :name, Synth::Type::Name
      field :metadata, Synth::Type::Name, optional: 0.0
    end

    results = TestAlwaysNil.generate(count: 50)

    results.each do |obj|
      expect(obj.metadata).to be_nil
    end
  end

  it "respects optional: 1.0 (never nil)" do
    class TestNeverNil < Synth::Schema
      field :name, Synth::Type::Name
      field :verified, Synth::Type::Boolean, optional: 1.0
    end

    results = TestNeverNil.generate(count: 50)

    results.each do |obj|
      expect(obj.verified).not_to be_nil
      expect([true, false]).to include(obj.verified)
    end
  end

  it "respects optional frequency statistically" do
    class TestOptionalFrequency < Synth::Schema
      field :name, Synth::Type::Name
      field :bio, Synth::Type::Name, optional: 0.7  # 70% present
    end

    results = TestOptionalFrequency.generate(count: 1000)
    present_count = results.count { |u| !u.bio.nil? }

    # ~70% should be present (not nil)
    expect(present_count).to be_within(50).of(700)
  end

  it "handles optional: true as 50% presence" do
    class TestOptionalBoolean < Synth::Schema
      field :name, Synth::Type::Name
      field :middlename, Synth::Type::Name, optional: true
    end

    results = TestOptionalBoolean.generate(count: 1000)
    present_count = results.count { |u| !u.middlename.nil? }

    # optional: true should default to ~50% presence
    expect(present_count).to be_within(80).of(500)
  end
end
