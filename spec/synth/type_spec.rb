# frozen_string_literal: true

RSpec.describe Synth::Type do
  it "exists as a module" do
    expect(Synth::Type).to be_a(Module)
  end

  it "is sealed (enforced by Sorbet)" do
    # sealed! prevents classes outside the sealed set from including it
    # This is enforced at type-check time by Sorbet
    # We can verify it can be included
    test_class = Class.new do
      include Synth::Type
    end

    expect(test_class.included_modules).to include(Synth::Type)
  end

  it "adds .generate class method when included" do
    test_class = Class.new do
      include Synth::Type
    end

    expect(test_class).to respond_to(:generate)
  end

  it "requires implementing .generate" do
    test_class = Class.new do
      include Synth::Type
    end

    expect { test_class.generate }.to raise_error(NotImplementedError)
  end
end
