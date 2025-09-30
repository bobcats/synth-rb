# frozen_string_literal: true

RSpec.describe "User schema with name and email" do
  class TestUser < Synth::Schema
    field :id, Integer, range: 1..1000
    field :name, Synth::Type::Name
    field :email, Synth::Type::Email
  end

  it "generates user with all fields populated" do
    result = TestUser.generate(count: 1)
    user = result.first

    expect(user.id).to be_a(Integer)
    expect(user.id).to be_between(1, 1000)

    expect(user.name).to be_a(String)
    expect(user.name).not_to be_empty

    expect(user.email).to be_a(String)
    expect(user.email).to match(/\A[\w+\-.]+@[a-z\d\-]+(\.[a-z\d\-]+)*\.[a-z]+\z/i)
  end

  it "generates multiple unique users" do
    results = TestUser.generate(count: 10)

    expect(results.length).to eq(10)
    results.each do |user|
      expect(user.id).to be_between(1, 1000)
      expect(user.name).to be_a(String)
      expect(user.email).to match(/\A[\w+\-.]+@[a-z\d\-]+(\.[a-z\d\-]+)*\.[a-z]+\z/i)
    end
  end
end
