# frozen_string_literal: true

RSpec.describe "User schema with boolean field" do
  class TestUserAccount < Synth::Schema
    field :id, Integer, range: 1..10000
    field :name, Synth::Type::Name
    field :email, Synth::Type::Email
    field :active, Synth::Type::Boolean, frequency: 0.8
    field :admin, Synth::Type::Boolean, frequency: 0.1
  end

  it "generates user accounts with all fields" do
    result = TestUserAccount.generate(count: 1)
    user = result.first

    expect(user.id).to be_a(Integer)
    expect(user.id).to be_between(1, 10000)

    expect(user.name).to be_a(String)
    expect(user.name).not_to be_empty

    expect(user.email).to be_a(String)
    expect(user.email).to match(/\A[\w+\-.]+@[a-z\d\-]+(\.[a-z\d\-]+)*\.[a-z]+\z/i)

    expect([true, false]).to include(user.active)
    expect([true, false]).to include(user.admin)
  end

  it "respects different frequencies for different boolean fields" do
    results = TestUserAccount.generate(count: 1000)

    active_count = results.count(&:active)
    admin_count = results.count(&:admin)

    # ~80% should be active (within tolerance)
    expect(active_count).to be_within(50).of(800)

    # ~10% should be admin (within tolerance)
    expect(admin_count).to be_within(50).of(100)
  end
end
