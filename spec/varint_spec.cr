require "./spec_helper"

describe Binarizator do
  describe "encode_varint / decode_varint" do
    it "encodes zero" do
      io = IO::Memory.new
      Binarizator.encode_varint(io, 0_u64)
      io.rewind
      Binarizator.decode_varint(io).should eq(0_u64)
    end

    it "encodes small value (1 byte)" do
      io = IO::Memory.new
      Binarizator.encode_varint(io, 127_u64)
      io.rewind
      Binarizator.decode_varint(io).should eq(127_u64)
    end

    it "encodes 2-byte value" do
      io = IO::Memory.new
      Binarizator.encode_varint(io, 128_u64)
      io.rewind
      Binarizator.decode_varint(io).should eq(128_u64)
    end

    it "encodes 2-byte max" do
      io = IO::Memory.new
      Binarizator.encode_varint(io, 16383_u64)
      io.rewind
      Binarizator.decode_varint(io).should eq(16383_u64)
    end

    it "encodes large value" do
      io = IO::Memory.new
      Binarizator.encode_varint(io, UInt64::MAX)
      io.rewind
      Binarizator.decode_varint(io).should eq(UInt64::MAX)
    end

    it "round-trips various values" do
      [0_u64, 1_u64, 127_u64, 128_u64, 16383_u64, 16384_u64,
       1_000_000_u64, UInt64::MAX].each do |v|
        io = IO::Memory.new
        Binarizator.encode_varint(io, v)
        io.rewind
        Binarizator.decode_varint(io).should eq(v)
      end
    end
  end

  describe "encode_zigzag / decode_zigzag" do
    it "encodes zero" do
      Binarizator.decode_zigzag(Binarizator.encode_zigzag(0_i64)).should eq(0_i64)
    end

    it "encodes positive" do
      Binarizator.decode_zigzag(Binarizator.encode_zigzag(100_i64)).should eq(100_i64)
    end

    it "encodes negative" do
      Binarizator.decode_zigzag(Binarizator.encode_zigzag(-100_i64)).should eq(-100_i64)
    end

    it "encodes min/max" do
      Binarizator.decode_zigzag(Binarizator.encode_zigzag(Int64::MIN)).should eq(Int64::MIN)
      Binarizator.decode_zigzag(Binarizator.encode_zigzag(Int64::MAX)).should eq(Int64::MAX)
    end

    it "encodes large negative" do
      Binarizator.decode_zigzag(Binarizator.encode_zigzag(-(10_i64**15))).should eq(-(10_i64**15))
    end
  end

  describe "encode_signed_varint / decode_signed_varint" do
    it "round-trips signed values" do
      [0_i64, 1_i64, -1_i64, 127_i64, -128_i64, 1000000_i64, -1000000_i64,
       Int64::MAX].each do |v|
        io = IO::Memory.new
        Binarizator.encode_signed_varint(io, v)
        io.rewind
        Binarizator.decode_signed_varint(io).should eq(v)
      end
    end

    it "negative numbers are compact" do
      io = IO::Memory.new
      Binarizator.encode_signed_varint(io, -1_i64)
      io.rewind
      # -1 zigzag = 1 → 1 byte varint
      io.to_slice.size.should eq(1)
    end
  end
end
