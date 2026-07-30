module Binarizator
  def self.encode_varint(io : IO, value : UInt64) : Nil
    v = value
    loop do
      byte = (v & 0x7F).to_u8
      v >>= 7
      if v == 0
        io.write_byte(byte)
        break
      else
        io.write_byte(byte | 0x80)
      end
    end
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

  def self.encode_zigzag(value : Int64) : UInt64
    (value &* 2).to_u64! ^ (value >> 63).to_u64!
  end

  def self.decode_zigzag(value : UInt64) : Int64
    (value >> 1).to_i64 ^ -(value & 1).to_i64
  end

  def self.encode_signed_varint(io : IO, value : Int64) : Nil
    encode_varint(io, encode_zigzag(value))
  end

  def self.decode_signed_varint(io : IO) : Int64
    decode_zigzag(decode_varint(io))
  end
end
