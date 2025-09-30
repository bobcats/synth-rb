# frozen_string_literal: true

RSpec.describe "Nested schema support" do
  # Define a simple Address schema
  class TestAddress < Synth::Schema
    field :street, Synth::Type::Name  # Reusing Name for simplicity
    field :city, Synth::Type::Name
    field :zip, Synth::Type::Integer, range: 10000..99999
  end

  # Define a User schema with nested Address
  class TestUserWithAddress < Synth::Schema
    field :name, Synth::Type::Name
    field :age, Synth::Type::Integer, range: 18..65
    field :address, TestAddress
  end

  it "generates a schema with a nested schema field" do
    result = TestUserWithAddress.generate(count: 1)
    user = result.first

    expect(user.name).to be_a(String)
    expect(user.age).to be_a(Integer)
    expect(user.address).to be_a(TestAddress)
  end

  it "populates nested schema fields" do
    result = TestUserWithAddress.generate(count: 1)
    user = result.first

    expect(user.address.street).to be_a(String)
    expect(user.address.street).not_to be_empty

    expect(user.address.city).to be_a(String)
    expect(user.address.city).not_to be_empty

    expect(user.address.zip).to be_a(Integer)
    expect(user.address.zip).to be_between(10000, 99999)
  end

  it "generates multiple users with different nested addresses" do
    results = TestUserWithAddress.generate(count: 10)

    # All should have address instances
    expect(results).to all(have_attributes(address: be_a(TestAddress)))

    # Addresses should have variety (not all the same)
    streets = results.map { |u| u.address.street }
    expect(streets.uniq.length).to be > 3
  end

  it "supports deeply nested schemas" do
    # Define a Company with an Address
    class TestCompany < Synth::Schema
      field :name, Synth::Type::Name
      field :address, TestAddress
    end

    # Define an Employee with a Company
    class TestEmployee < Synth::Schema
      field :name, Synth::Type::Name
      field :company, TestCompany
    end

    result = TestEmployee.generate(count: 1)
    employee = result.first

    expect(employee.name).to be_a(String)
    expect(employee.company).to be_a(TestCompany)
    expect(employee.company.name).to be_a(String)
    expect(employee.company.address).to be_a(TestAddress)
    expect(employee.company.address.city).to be_a(String)
  end

  it "supports arrays of nested schemas" do
    # Define a Company with multiple addresses
    class TestCompanyWithLocations < Synth::Schema
      field :name, Synth::Type::Name
      field :locations, Synth::Type::Array[TestAddress], length: 2..3
    end

    result = TestCompanyWithLocations.generate(count: 1)
    company = result.first

    expect(company.name).to be_a(String)
    expect(company.locations).to be_an(Array)
    expect(company.locations.length).to be_between(2, 3)

    # All locations should be TestAddress instances with populated fields
    company.locations.each do |location|
      expect(location).to be_a(TestAddress)
      expect(location.street).to be_a(String)
      expect(location.city).to be_a(String)
      expect(location.zip).to be_between(10000, 99999)
    end
  end
end
