# frozen_string_literal: true

RSpec.describe "Additional custom types" do
  describe "Phone type" do
    class TestContact < Synth::Schema
      field :name, Synth::Type::Name
      field :phone, Synth::Type::Phone
    end

    it "generates phone numbers" do
      result = TestContact.generate(count: 1)
      contact = result.first

      expect(contact.phone).to be_a(String)
      expect(contact.phone).not_to be_empty
    end

    it "generates different phone numbers" do
      results = TestContact.generate(count: 10)
      phones = results.map(&:phone).uniq

      expect(phones.length).to be > 1
    end
  end

  describe "City type" do
    class TestLocation < Synth::Schema
      field :city, Synth::Type::City
    end

    it "generates city names" do
      result = TestLocation.generate(count: 1)
      location = result.first

      expect(location.city).to be_a(String)
      expect(location.city).not_to be_empty
    end
  end

  describe "Company type" do
    class TestBusiness < Synth::Schema
      field :company_name, Synth::Type::Company
    end

    it "generates company names" do
      result = TestBusiness.generate(count: 1)
      business = result.first

      expect(business.company_name).to be_a(String)
      expect(business.company_name).not_to be_empty
    end
  end

  describe "Word type" do
    class TestWord < Synth::Schema
      field :word, Synth::Type::Word
    end

    it "generates single words" do
      result = TestWord.generate(count: 1)
      item = result.first

      expect(item.word).to be_a(String)
      expect(item.word).not_to be_empty
      # A single word should not contain spaces
      expect(item.word).not_to include(" ")
    end
  end

  describe "Sentence type" do
    class TestSentence < Synth::Schema
      field :sentence, Synth::Type::Sentence
    end

    it "generates sentences" do
      result = TestSentence.generate(count: 1)
      item = result.first

      expect(item.sentence).to be_a(String)
      expect(item.sentence).not_to be_empty
      # A sentence should contain spaces
      expect(item.sentence).to include(" ")
    end
  end

  describe "Paragraph type" do
    class TestParagraph < Synth::Schema
      field :paragraph, Synth::Type::Paragraph
    end

    it "generates paragraphs" do
      result = TestParagraph.generate(count: 1)
      item = result.first

      expect(item.paragraph).to be_a(String)
      expect(item.paragraph).not_to be_empty
      # A paragraph should be longer than a sentence
      expect(item.paragraph.length).to be > 50
    end
  end

  describe "UUID type" do
    class TestResource < Synth::Schema
      field :id, Synth::Type::UUID
    end

    it "generates UUIDs" do
      result = TestResource.generate(count: 1)
      resource = result.first

      expect(resource.id).to be_a(String)
      # UUID format: 8-4-4-4-12 hex digits
      expect(resource.id).to match(/\A[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\z/)
    end

    it "generates unique UUIDs" do
      results = TestResource.generate(count: 100)
      uuids = results.map(&:id).uniq

      # All UUIDs should be unique
      expect(uuids.length).to eq(100)
    end
  end

  describe "combining multiple custom types" do
    class TestProfile < Synth::Schema
      field :name, Synth::Type::Name
      field :email, Synth::Type::Email
      field :phone, Synth::Type::Phone
      field :city, Synth::Type::City
      field :company, Synth::Type::Company
      field :bio, Synth::Type::Paragraph
      field :user_id, Synth::Type::UUID
    end

    it "generates all custom type fields" do
      result = TestProfile.generate(count: 1)
      profile = result.first

      expect(profile.name).to be_a(String)
      expect(profile.email).to be_a(String)
      expect(profile.phone).to be_a(String)
      expect(profile.city).to be_a(String)
      expect(profile.company).to be_a(String)
      expect(profile.bio).to be_a(String)
      expect(profile.user_id).to match(/\A[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\z/)
    end
  end
end
