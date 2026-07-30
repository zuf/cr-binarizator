require "./spec_helper"

describe Binarizator do
  describe "write_tag / read_tag" do
    it "round-trips small field id" do
      io = IO::Memory.new
      Binarizator.write_tag(io, 1, Binarizator::WireType::Varint)
      io.rewind
      tag = Binarizator.read_tag(io)
      tag.should eq({1, Binarizator::WireType::Varint})
    end

    it "round-trips large field id" do
      io = IO::Memory.new
      Binarizator.write_tag(io, 1000, Binarizator::WireType::LengthDelimited)
      io.rewind
      tag = Binarizator.read_tag(io)
      tag.should eq({1000, Binarizator::WireType::LengthDelimited})
    end

    it "round-trips all wire types" do
      [Binarizator::WireType::Varint,
       Binarizator::WireType::Fixed64,
       Binarizator::WireType::LengthDelimited,
       Binarizator::WireType::Fixed32].each do |wt|
        io = IO::Memory.new
        Binarizator.write_tag(io, 5, wt)
        io.rewind
        tag = Binarizator.read_tag(io)
        tag.should eq({5, wt})
      end
    end

    it "returns nil on EOF" do
      io = IO::Memory.new
      Binarizator.read_tag(io).should be_nil
    end
  end

  describe "skip_field" do
    it "skips varint" do
      io = IO::Memory.new
      Binarizator.encode_varint(io, 12345_u64)
      io.rewind
      Binarizator.skip_field(io, Binarizator::WireType::Varint)
      io.pos.should eq(io.size)
    end

    it "skips fixed32" do
      io = IO::Memory.new
      io.write_bytes(1.0_f32, IO::ByteFormat::LittleEndian)
      io.rewind
      Binarizator.skip_field(io, Binarizator::WireType::Fixed32)
      io.pos.should eq(io.size)
    end

    it "skips fixed64" do
      io = IO::Memory.new
      io.write_bytes(1.0_f64, IO::ByteFormat::LittleEndian)
      io.rewind
      Binarizator.skip_field(io, Binarizator::WireType::Fixed64)
      io.pos.should eq(io.size)
    end

    it "skips length-delimited" do
      io = IO::Memory.new
      data = "hello world".to_slice
      Binarizator.encode_varint(io, data.size.to_u64)
      io.write(data)
      io.rewind
      Binarizator.skip_field(io, Binarizator::WireType::LengthDelimited)
      io.pos.should eq(io.size)
    end
  end
end
