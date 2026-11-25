require "rails_helper"

RSpec.describe PhoneNumber do
  describe ".normalize" do
    it "turns a 10-digit US number into E.164" do
      expect(described_class.normalize("9295550100")).to eq("+19295550100")
    end

    it "ignores spaces, dashes, dots and brackets" do
      expect(described_class.normalize("(929) 555-0100")).to eq("+19295550100")
      expect(described_class.normalize("929.555.0100")).to eq("+19295550100")
    end

    it "accepts a leading US country code" do
      expect(described_class.normalize("+1 929 555 0100")).to eq("+19295550100")
      expect(described_class.normalize("19295550100")).to eq("+19295550100")
    end

    it "refuses numbers of the wrong length" do
      expect(described_class.normalize("12345")).to be_nil
      expect(described_class.normalize("929555010012")).to be_nil
    end

    it "refuses an area code starting with 0 or 1, which US numbers never have" do
      expect(described_class.normalize("1295550100")).to be_nil
    end

    it "refuses blank input" do
      expect(described_class.normalize(nil)).to be_nil
      expect(described_class.normalize("")).to be_nil
    end
  end
end
