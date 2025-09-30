# frozen_string_literal: true

RSpec.describe "Schema with array fields" do
  class TestProduct < Synth::Schema
    field :id, Integer, range: 1..1000
    field :tags, Synth::Type::Array[String], length: 1..5
    field :ratings, Synth::Type::Array[Integer], length: 3, element_options: { range: 1..5 }
  end

  it "generates arrays for array fields" do
    result = TestProduct.generate(count: 1)
    product = result.first

    expect(product.tags).to be_an(Array)
    expect(product.ratings).to be_an(Array)
  end

  it "respects length constraints" do
    result = TestProduct.generate(count: 10)

    result.each do |product|
      expect(product.tags.length).to be_between(1, 5)
      expect(product.ratings.length).to eq(3)
    end
  end

  it "generates correct element types" do
    result = TestProduct.generate(count: 1)
    product = result.first

    expect(product.tags).to all(be_a(String))
    expect(product.ratings).to all(be_a(Integer))
    expect(product.ratings).to all(be_between(1, 5))
  end

  it "generates different arrays for each instance" do
    results = TestProduct.generate(count: 10)

    # Tags arrays should not all be identical
    tag_arrays = results.map(&:tags)
    expect(tag_arrays.uniq.length).to be > 1
  end
end
