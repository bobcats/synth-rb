# frozen_string_literal: true

RSpec.describe "Enum field support" do
  # Define a test enum using Sorbet's T::Enum
  class TestStatus < T::Enum
    enums do
      Active = new
      Inactive = new
      Pending = new
    end
  end

  class TestOrder < Synth::Schema
    field :id, Integer, range: 1..100
    field :status, TestStatus
  end

  it "generates enum values for enum fields" do
    result = TestOrder.generate(count: 1)
    order = result.first

    expect(order.id).to be_a(Integer)
    expect(order.status).to be_a(TestStatus)
  end

  it "generates valid enum values" do
    results = TestOrder.generate(count: 10)

    results.each do |order|
      expect([TestStatus::Active, TestStatus::Inactive, TestStatus::Pending]).to include(order.status)
    end
  end

  it "can generate all enum values over many iterations" do
    results = TestOrder.generate(count: 100)
    statuses = results.map(&:status).uniq

    # With 100 generations and 3 enum values, we should see all of them
    expect(statuses).to include(TestStatus::Active)
    expect(statuses).to include(TestStatus::Inactive)
    expect(statuses).to include(TestStatus::Pending)
  end

  it "handles multiple enum fields" do
    class TestPriority < T::Enum
      enums do
        Low = new
        Medium = new
        High = new
      end
    end

    class TestTask < Synth::Schema
      field :status, TestStatus
      field :priority, TestPriority
    end

    result = TestTask.generate(count: 1)
    task = result.first

    expect(task.status).to be_a(TestStatus)
    expect(task.priority).to be_a(TestPriority)
  end
end
