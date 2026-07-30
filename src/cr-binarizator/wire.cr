module Binarizator
  enum WireType : UInt8
    Varint          = 0
    Fixed64         = 1
    LengthDelimited = 2
    Fixed32         = 5
  end

  @[AlwaysInline]
  def self.write_tag(io : IO, field_id : Int, wire_type : WireType) : Nil
    encode_varint(io, ((field_id << 3) | wire_type.value).to_u64)
  end

  @[AlwaysInline]
  def self.read_tag(io : IO) : {Int32, WireType}?
    value = decode_varint(io)
    field_id = (value >> 3).to_i32!
    wire_type = WireType.new((value & 0x07).to_u8!)
    {field_id, wire_type}
  rescue IO::EOFError
    nil
  end

  def self.skip_field(io : IO, wire_type : WireType) : Nil
    case wire_type
    in .varint?
      decode_varint(io)
    in .fixed64?
      io.skip(8)
    in .length_delimited?
      len = decode_varint(io)
      io.skip(len)
    in .fixed32?
      io.skip(4)
    end
  end

  @[AlwaysInline]
  def self.write_inner(io : IO, value : Int32) : Nil
    encode_signed_varint(io, value.to_i64!)
  end

  @[AlwaysInline]
  def self.write_inner(io : IO, value : Int64) : Nil
    encode_signed_varint(io, value)
  end

  @[AlwaysInline]
  def self.write_inner(io : IO, value : Int16) : Nil
    encode_signed_varint(io, value.to_i64!)
  end

  @[AlwaysInline]
  def self.write_inner(io : IO, value : Int8) : Nil
    encode_signed_varint(io, value.to_i64!)
  end

  @[AlwaysInline]
  def self.write_inner(io : IO, value : UInt32) : Nil
    encode_varint(io, value.to_u64!)
  end

  @[AlwaysInline]
  def self.write_inner(io : IO, value : UInt64) : Nil
    encode_varint(io, value)
  end

  @[AlwaysInline]
  def self.write_inner(io : IO, value : UInt16) : Nil
    encode_varint(io, value.to_u64!)
  end

  @[AlwaysInline]
  def self.write_inner(io : IO, value : UInt8) : Nil
    encode_varint(io, value.to_u64!)
  end

  @[AlwaysInline]
  def self.write_inner(io : IO, value : Float32) : Nil
    io.write_bytes(value, IO::ByteFormat::LittleEndian)
  end

  @[AlwaysInline]
  def self.write_inner(io : IO, value : Float64) : Nil
    io.write_bytes(value, IO::ByteFormat::LittleEndian)
  end

  @[AlwaysInline]
  def self.write_inner(io : IO, value : Bool) : Nil
    encode_varint(io, value.to_u64)
  end

  @[AlwaysInline]
  def self.write_inner(io : IO, value : String) : Nil
    encode_varint(io, value.bytesize.to_u64)
    io.write(value.to_slice)
  end

  @[AlwaysInline]
  def self.write_inner(io : IO, value : Bytes) : Nil
    encode_varint(io, value.size.to_u64)
    io.write(value)
  end

  @[AlwaysInline]
  def self.write_inner(io : IO, value : Time) : Nil
    encode_signed_varint(io, value.to_unix_ns.to_i64!)
  end

  @[AlwaysInline]
  def self.write_inner(io : IO, value : Enum) : Nil
    encode_varint(io, value.value.to_u64)
  end

  @[AlwaysInline]
  def self.write_inner(io : IO, value : Binarizator::Serializable) : Nil
    buf = IO::Memory.new
    value.to_bin(buf)
    encode_varint(io, buf.size.to_u64)
    io.write(buf.to_slice)
  end

  @[AlwaysInline]
  def self.write_inner(io : IO, value : Nil) : Nil
    io.write_byte(0_u8)
  end

  @[AlwaysInline]
  def self.write_inner(io : IO, value : Array(T)) : Nil forall T
    encode_varint(io, value.size.to_u64)
    value.each { |e| write_inner(io, e) }
  end

  @[AlwaysInline]
  def self.write_inner(io : IO, value : Hash(K, V)) : Nil forall K, V
    encode_varint(io, value.size.to_u64)
    value.each do |k, v|
      write_inner(io, k)
      write_inner(io, v)
    end
  end

  # Read a value in self-delimiting format from an inner buffer.
  @[AlwaysInline]
  def self.read_inner(io : IO, type : Int32.class) : Int32
    decode_signed_varint(io).to_i32!
  end

  @[AlwaysInline]
  def self.read_inner(io : IO, type : Int64.class) : Int64
    decode_signed_varint(io)
  end

  @[AlwaysInline]
  def self.read_inner(io : IO, type : Int16.class) : Int16
    decode_signed_varint(io).to_i16!
  end

  @[AlwaysInline]
  def self.read_inner(io : IO, type : Int8.class) : Int8
    decode_signed_varint(io).to_i8!
  end

  @[AlwaysInline]
  def self.read_inner(io : IO, type : UInt32.class) : UInt32
    decode_varint(io).to_u32!
  end

  @[AlwaysInline]
  def self.read_inner(io : IO, type : UInt64.class) : UInt64
    decode_varint(io)
  end

  @[AlwaysInline]
  def self.read_inner(io : IO, type : UInt16.class) : UInt16
    decode_varint(io).to_u16!
  end

  @[AlwaysInline]
  def self.read_inner(io : IO, type : UInt8.class) : UInt8
    decode_varint(io).to_u8!
  end

  @[AlwaysInline]
  def self.read_inner(io : IO, type : Float32.class) : Float32
    io.read_bytes(Float32, IO::ByteFormat::LittleEndian)
  end

  @[AlwaysInline]
  def self.read_inner(io : IO, type : Float64.class) : Float64
    io.read_bytes(Float64, IO::ByteFormat::LittleEndian)
  end

  @[AlwaysInline]
  def self.read_inner(io : IO, type : Bool.class) : Bool
    decode_varint(io) != 0
  end

  @[AlwaysInline]
  def self.read_inner(io : IO, type : String.class) : String
    len = decode_varint(io)
    String.new(len) { |buffer| io.read_fully(Slice.new(buffer, len)); {len, len} }
  end

  @[AlwaysInline]
  def self.read_inner(io : IO, type : Bytes.class) : Bytes
    len = decode_varint(io)
    slice = Bytes.new(len)
    io.read_fully(slice)
    slice
  end

  @[AlwaysInline]
  def self.read_inner(io : IO, type : Time.class) : Time
    Time.unix_ns(decode_signed_varint(io))
  end

  @[AlwaysInline]
  def self.read_inner(io : IO, type : Array(T).class) : Array(T) forall T
    count = decode_varint(io)
    Array(T).new(count) { read_inner(io, T) }
  end

  @[AlwaysInline]
  def self.read_inner(io : IO, type : Binarizator::Serializable.class) : Binarizator::Serializable
    len = decode_varint(io)
    byte_slice = Bytes.new(len)
    io.read_fully(byte_slice)
    type.from_bin(byte_slice)
  end

  @[AlwaysInline]
  def self.read_inner(io : IO, type : Hash(K, V).class) : Hash(K, V) forall K, V
    count = decode_varint(io)
    hash = Hash(K, V).new(initial_capacity: count)
    count.times do
      k = read_inner(io, K)
      v = read_inner(io, V)
      hash[k] = v
    end
    hash
  end
end
