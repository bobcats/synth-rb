# frozen_string_literal: true

RSpec.describe "Time field support" do
  class TestEvent < Synth::Schema
    field :name, Synth::Type::Name
    field :created_at, Time
  end

  it "generates time values for time fields" do
    result = TestEvent.generate(count: 1)
    event = result.first

    expect(event.name).to be_a(String)
    expect(event.created_at).to be_a(Time)
  end

  it "generates times within specified range" do
    start_time = Time.new(2024, 1, 1)
    end_time = Time.new(2024, 12, 31)

    class TestEventWithRange < Synth::Schema
      field :created_at, Time, range: Time.new(2024, 1, 1)..Time.new(2024, 12, 31)
    end

    results = TestEventWithRange.generate(count: 20)

    results.each do |event|
      expect(event.created_at).to be >= start_time
      expect(event.created_at).to be <= end_time
    end
  end

  it "generates different time values" do
    results = TestEvent.generate(count: 10)
    times = results.map(&:created_at).uniq

    # Should generate different times
    expect(times.length).to be > 1
  end

  it "respects seeding for reproducibility" do
    class TestSeededEvent < Synth::Schema
      field :created_at, Time, range: Time.new(2024, 1, 1)..Time.new(2024, 12, 31)
    end

    results1 = TestSeededEvent.generate(count: 5, seed: 42)
    results2 = TestSeededEvent.generate(count: 5, seed: 42)

    results1.each_with_index do |event, i|
      expect(event.created_at).to eq(results2[i].created_at)
    end
  end

  it "works with optional time fields" do
    class TestOptionalEvent < Synth::Schema
      field :name, Synth::Type::Name
      field :deleted_at, Time, optional: 0.3
    end

    results = TestOptionalEvent.generate(count: 50)
    nil_count = results.count { |e| e.deleted_at.nil? }
    non_nil_count = results.count { |e| !e.deleted_at.nil? }

    # Should have some nil and some non-nil (30% present)
    expect(nil_count).to be > 0
    expect(non_nil_count).to be > 0
    expect(non_nil_count).to be_within(10).of(15) # ~30% of 50
  end

  it "handles narrow time ranges" do
    start_time = Time.new(2024, 6, 15, 10, 0, 0)
    end_time = Time.new(2024, 6, 15, 11, 0, 0) # 1 hour range

    class TestNarrowRange < Synth::Schema
      field :event_time, Time, range: Time.new(2024, 6, 15, 10, 0, 0)..Time.new(2024, 6, 15, 11, 0, 0)
    end

    results = TestNarrowRange.generate(count: 10)

    results.each do |event|
      expect(event.event_time).to be >= start_time
      expect(event.event_time).to be <= end_time
    end
  end
end
