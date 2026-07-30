module Binarizator
  @[AlwaysInline]
  def self.encode_varint(io : IO, value : UInt64) : Nil
    v = value
    buf = uninitialized UInt8[10]
    i = 0
    loop do
      byte = (v & 0x7F).to_u8
      v >>= 7
      buf[i] = v == 0 ? byte : (byte | 0x80)
      i += 1
      break if v == 0
    end
    io.write(Slice.new(buf.to_unsafe, i))
  end

  def self.decode_varint(io : IO) : UInt64
    result = 0_u64
    shift = 0
    loop do
      byte = io.read_byte || raise IO::EOFError.new
      result |= (byte & 0x7F).to_u64 << shift
      break if (byte & 0x80) == 0
      shift += 7
      raise "varint too long" if shift >= 70
    end
    result
  end

  @[AlwaysInline]
  def self.encode_zigzag(value : Int64) : UInt64
    (value << 1).to_u64! ^ (value >> 63).to_u64!
  end

  @[AlwaysInline]
  def self.decode_zigzag(value : UInt64) : Int64
    (value >> 1).to_i64 ^ -(value & 1).to_i64
  end

  @[AlwaysInline]
  def self.encode_signed_varint(io : IO, value : Int64) : Nil
    encode_varint(io, encode_zigzag(value))
  end

  @[AlwaysInline]
  def self.decode_signed_varint(io : IO) : Int64
    decode_zigzag(decode_varint(io))
  end
end
