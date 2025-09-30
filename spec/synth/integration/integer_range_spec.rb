# frozen_string_literal: true

RSpec.describe "Integer fields with range constraints" do
  class TestProduct < Synth::Schema
    field :id, Integer, range: 1..10
    field :quantity, Integer, range: 0..100
  end

  it "generates integers within the specified range" do
    result = TestProduct.generate(count: 1)
    product = result.first

    expect(product.id).to be_a(Integer)
    expect(product.id).to be_between(1, 10)

    expect(product.quantity).to be_a(Integer)
    expect(product.quantity).to be_between(0, 100)
  end

  it "respects range boundaries over many generations" do
    results = TestProduct.generate(count: 100)

    ids = results.map(&:id)
    quantities = results.map(&:quantity)

    # All values should be within range
    expect(ids).to all(be_between(1, 10))
    expect(quantities).to all(be_between(0, 100))
  end

  it "can generate values across the entire range" do
    results = TestProduct.generate(count: 200)
    ids = results.map(&:id)

    # With 200 samples from range 1..10, we should see variety
    # (not just one value repeated)
    expect(ids.uniq.length).to be > 3
  end
end
