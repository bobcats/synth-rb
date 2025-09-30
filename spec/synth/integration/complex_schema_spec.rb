# frozen_string_literal: true

RSpec.describe "Complex schema with multiple field types" do
  class TestBlogPost < Synth::Schema
    field :id, Integer, range: 1..10000
    field :title, Synth::Type::Name  # Reusing Name for simplicity
    field :author, Synth::Type::Name
    field :author_email, Synth::Type::Email
    field :published, Synth::Type::Boolean, frequency: 0.7
    field :tags, Synth::Type::Array[String], length: 1..5
    field :view_counts, Synth::Type::Array[Integer], length: 7, element_options: { range: 0..1000 }
  end

  it "generates complete blog posts with all field types" do
    result = TestBlogPost.generate(count: 1)
    post = result.first

    # Integer field
    expect(post.id).to be_a(Integer)
    expect(post.id).to be_between(1, 10000)

    # Synth::Type::Name fields
    expect(post.title).to be_a(String)
    expect(post.author).to be_a(String)

    # Synth::Type::Email field
    expect(post.author_email).to be_a(String)
    expect(post.author_email).to match(/\A[\w+\-.]+@[a-z\d\-]+(\.[a-z\d\-]+)*\.[a-z]+\z/i)

    # Synth::Type::Boolean field
    expect([true, false]).to include(post.published)

    # Array fields
    expect(post.tags).to be_an(Array)
    expect(post.tags.length).to be_between(1, 5)
    expect(post.tags).to all(be_a(String))

    expect(post.view_counts).to be_an(Array)
    expect(post.view_counts.length).to eq(7)
    expect(post.view_counts).to all(be_a(Integer))
    expect(post.view_counts).to all(be_between(0, 1000))
  end

  it "generates multiple unique blog posts" do
    results = TestBlogPost.generate(count: 10)

    expect(results.length).to eq(10)

    # Verify all have the correct structure
    results.each do |post|
      expect(post.id).to be_a(Integer)
      expect(post.tags).to be_an(Array)
      expect(post.view_counts.length).to eq(7)
    end

    # Verify some variety in the data
    ids = results.map(&:id)
    expect(ids.uniq.length).to be > 5

    authors = results.map(&:author)
    expect(authors.uniq.length).to be > 3
  end

  it "respects boolean frequency across multiple generations" do
    results = TestBlogPost.generate(count: 100)
    published_count = results.count(&:published)

    # ~70% should be published
    expect(published_count).to be_within(15).of(70)
  end
end
