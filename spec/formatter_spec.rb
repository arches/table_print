require 'spec_helper'

include TablePrint

describe TablePrint::TimeFormatter do
  describe "#format" do
    it "only operates on Time objects" do
      f = TablePrint::TimeFormatter.new
      expect(f.format(12)).to eq 12
    end

    it "uses the config'd time_format" do
      f = TablePrint::TimeFormatter.new
      time = Time.local(2012, 01, 11, 1, 23, 45)
      expect(f.format(time)).to eq "2012-01-11 01:23:45" # default time format is set in config.rb
    end

    it "overrides the config'd time format with one it was passed" do
      f = TablePrint::TimeFormatter.new("%Y")
      time = Time.local(2012, 01, 11, 1, 23, 45)
      expect(f.format(time)).to eq "2012" # default time format is set in config.rb
    end
  end
end

describe TablePrint::NoNewlineFormatter do
  before(:each) do
    @f = TablePrint::NoNewlineFormatter.new
  end

  describe "#format" do
    it "replaces carriage returns with spaces" do
      expect(@f.format("foo\r\nbar")).to eq "foo bar"
    end

    it "replaces newlines with spaces" do
      expect(@f.format("foo\nbar")).to eq "foo bar"
    end
  end
end

describe TablePrint::FixedWidthFormatter do
  before(:each) do
    @f = TablePrint::FixedWidthFormatter.new(10)
  end

  describe "#format" do
    it "pads a short field to the specified width" do
      expect(@f.format("asdf")).to eq "asdf      "
    end

    it "truncates without the periods when the width can't fit them" do
      expect(TablePrint::FixedWidthFormatter.new(3).format("1234567890")).to eq "123"
      expect(TablePrint::FixedWidthFormatter.new(1).format("1234567890")).to eq "1"
      expect(TablePrint::FixedWidthFormatter.new(0).format("1234567890")).to eq ""
    end

    it "truncates long fields with periods" do
      expect(@f.format("1234567890123456")).to eq "1234567..."
    end

    it "uses an empty string in place of nils" do
      expect(@f.format(nil)).to eq "          "
    end

    it "turns objects into strings before trying to format them" do
      expect(@f.format(123)).to eq "123       "
    end

    it "counts characters when multibyte is off" do
      expect(@f.format("東京都千代田区")).to eq "東京都千代田区   "
    end

    context "when multibyte is on" do
      before(:each) { TablePrint::Config.set(:multibyte, [true]) }
      after(:each) { TablePrint::Config.clear(:multibyte) }

      it "leaves a field alone when its display width fits" do
        expect(@f.format("東京都千代")).to eq "東京都千代"
      end

      it "truncates long fields by display width" do
        expect(@f.format("a東京都千代田区")).to eq "a東京都..."
      end

      it "pads the column left over when a wide character doesn't fit" do
        expect(@f.format("東京都千代田区")).to eq "東京都... "
      end

      it "truncates without the periods when the width can't fit them" do
        expect(TablePrint::FixedWidthFormatter.new(3).format("東京都")).to eq "東 "
        expect(TablePrint::FixedWidthFormatter.new(1).format("東京都")).to eq " "
        expect(TablePrint::FixedWidthFormatter.new(0).format("東京都")).to eq ""
      end
    end
  end
end
