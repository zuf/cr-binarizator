module Binarizator
  @[AlwaysInline]
  def self.encode_varint(io : IO, value : UInt64) : Nil
    v = value
    buf = uninitialized UInt8[10]
    i = 0
    loop do
      byte = (v & 0x7F).to_u8!
      v >>= 7
      buf[i] = v == 0 ? byte : (byte | 0x80)
      i += 1
      break if v == 0
    end
    io.write(Slice.new(buf.to_unsafe, i))
  end

  @[AlwaysInline]
  def self.encode_varint(buf : UInt8*, value : UInt64) : Int32
    v = value
    i = 0
    loop do
      byte = (v & 0x7F).to_u8!
      v >>= 7
      buf[i] = v == 0 ? byte : (byte | 0x80)
      i += 1
      break if v == 0
    end
    i
  end

  def self.decode_varint(io : IO) : UInt64
    result = 0_u64
    shift = 0
    loop do
      byte = io.read_byte || raise IO::EOFError.new
      result |= (byte & 0x7F).to_u64! << shift
      break if (byte & 0x80) == 0
      shift += 7
      raise "varint too long" if shift >= 70
    end
    result
  end

  @[AlwaysInline]
  def self.decode_varint(buf : UInt8*) : {UInt64, Int32}
    result = 0_u64
    shift = 0
    i = 0
    loop do
      byte = buf[i]
      result |= (byte & 0x7F).to_u64! << shift
      i += 1
      break if (byte & 0x80) == 0
      shift += 7
      raise "varint too long" if shift >= 70
    end
    {result, i}
  end

  # @[AlwaysInline]
  # def self.varint_size(value : UInt64) : Int32
  #   if value < 128
  #     1
  #   elsif value < 16384
  #     2
  #   elsif value < 2097152
  #     3
  #   elsif value < 268435456
  #     4
  #   elsif value < 34359738368
  #     5
  #   elsif value < 4398046511104
  #     6
  #   elsif value < 562949953421312
  #     7
  #   elsif value < 72057594037927936
  #     8
  #   elsif value < 9223372036854775808_u64
  #     9
  #   else
  #     10
  #   end
  # end


  VAR_SIZE_TABLE = {
    0x788888889999999a_u64, # lz  0..15
    0x5556666666777777_u64, # lz 16..31
    0x3333344444445555_u64, # lz 32..47
    0x1111111222222233_u64, # lz 48..63
  }

  # optimized version of varint_size
  @[AlwaysInline]
  def self.varint_size(value : UInt64) : Int32
    # Избавляемся от нуля: value | 1 даёт минимум 1 значащий бит
    v = value | 1
    # Количество ведущих нулей (0..63)
    lz = v.leading_zeros_count.to_u64!

    # Выбираем нужную 64-битную константу (сдвиг lz >> 4) и ниббл внутри неё.
    word = VAR_SIZE_TABLE[lz >> 4]
    size = ((word >> ((lz & 15) << 2)) & 0xf).to_i32!
    size
  end


  @[AlwaysInline]
  def self.signed_varint_size(value : Int64) : Int32
    varint_size(encode_zigzag(value))
  end

  @[AlwaysInline]
  def self.encode_zigzag(value : Int64) : UInt64
    (value << 1).to_u64! ^ (value >> 63).to_u64!
  end

  @[AlwaysInline]
  def self.decode_zigzag(value : UInt64) : Int64
    (value >> 1).to_i64! ^ -(value & 1).to_i64!
  end

  @[AlwaysInline]
  def self.encode_signed_varint(io : IO, value : Int64) : Nil
    encode_varint(io, encode_zigzag(value))
  end

  @[AlwaysInline]
  def self.encode_signed_varint(buf : UInt8*, value : Int64) : Int32
    encode_varint(buf, encode_zigzag(value))
  end

  @[AlwaysInline]
  def self.decode_signed_varint(io : IO) : Int64
    decode_zigzag(decode_varint(io))
  end

  @[AlwaysInline]
  def self.decode_signed_varint(buf : UInt8*) : {Int64, Int32}
    val, n = decode_varint(buf)
    {decode_zigzag(val), n}
  end
end
