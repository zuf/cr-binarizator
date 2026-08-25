module Binarizator
  enum WireType : UInt8
    Varint          = 0
    Fixed64         = 1
    LengthDelimited = 2
    Fixed32         = 5
  end

  @[AlwaysInline]
  def self.write_tag(io : IO, field_id : Int, wire_type : WireType) : Nil
    encode_varint(io, ((field_id << 3) | wire_type.value).to_u64!)
  end

  @[AlwaysInline]
  def self.write_tag(buf : UInt8*, field_id : Int, wire_type : WireType) : Int32
    encode_varint(buf, ((field_id << 3) | wire_type.value).to_u64!)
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

  @[AlwaysInline]
  def self.read_tag(buf : UInt8*) : {Int32, WireType, Int32}
    value, n = decode_varint(buf)
    field_id = (value >> 3).to_i32!
    wire_type = WireType.new((value & 0x07).to_u8!)
    {field_id, wire_type, n}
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
    encode_varint(io, value.to_u64!)
  end

  @[AlwaysInline]
  def self.write_inner(io : IO, value : String) : Nil
    encode_varint(io, value.bytesize.to_u64!)
    io.write(value.to_slice)
  end

  @[AlwaysInline]
  def self.write_inner(io : IO, value : Bytes) : Nil
    encode_varint(io, value.size.to_u64!)
    io.write(value)
  end

  @[AlwaysInline]
  def self.write_inner(io : IO, value : Time) : Nil
    encode_signed_varint(io, value.to_unix_ns.to_i64!)
  end

  @[AlwaysInline]
  def self.write_inner(io : IO, value : Enum) : Nil
    encode_varint(io, value.value.to_u64!)
  end

  @[AlwaysInline]
  def self.write_inner(io : IO, value : Binarizator::Serializable) : Nil
    buf = IO::Memory.new
    value.to_bin(buf)
    encode_varint(io, buf.size.to_u64!)
    io.write(buf.to_slice)
  end

  @[AlwaysInline]
  def self.compute_size(value : Int32) : Int32
    signed_varint_size(value.to_i64!)
  end

  @[AlwaysInline]
  def self.compute_size(value : Int64) : Int32
    signed_varint_size(value)
  end

  @[AlwaysInline]
  def self.compute_size(value : Int16) : Int32
    signed_varint_size(value.to_i64!)
  end

  @[AlwaysInline]
  def self.compute_size(value : Int8) : Int32
    signed_varint_size(value.to_i64!)
  end

  @[AlwaysInline]
  def self.compute_size(value : UInt32) : Int32
    varint_size(value.to_u64!)
  end

  @[AlwaysInline]
  def self.compute_size(value : UInt64) : Int32
    varint_size(value)
  end

  @[AlwaysInline]
  def self.compute_size(value : UInt16) : Int32
    varint_size(value.to_u64!)
  end

  @[AlwaysInline]
  def self.compute_size(value : UInt8) : Int32
    varint_size(value.to_u64!)
  end

  @[AlwaysInline]
  def self.compute_size(value : Float32) : Int32
    4
  end

  @[AlwaysInline]
  def self.compute_size(value : Float64) : Int32
    8
  end

  @[AlwaysInline]
  def self.compute_size(value : Bool) : Int32
    1
  end

  @[AlwaysInline]
  def self.compute_size(value : String) : Int32
    varint_size(value.bytesize.to_u64!) + value.bytesize
  end

  @[AlwaysInline]
  def self.compute_size(value : Bytes) : Int32
    varint_size(value.size.to_u64!) + value.size
  end

  @[AlwaysInline]
  def self.compute_size(value : Time) : Int32
    signed_varint_size(value.to_unix_ns.to_i64!)
  end

  @[AlwaysInline]
  def self.compute_size(value : Enum) : Int32
    varint_size(value.value.to_u64!)
  end

  @[AlwaysInline]
  def self.compute_size(value : Array(T)) : Int32 forall T
    sz = varint_size(value.size.to_u64!)
    value.each { |e| sz += compute_size(e) }
    sz
  end

  @[AlwaysInline]
  def self.compute_size(value : Hash(K, V)) : Int32 forall K, V
    sz = varint_size(value.size.to_u64!)
    value.each { |k, v| sz += compute_size(k) + compute_size(v) }
    sz
  end

  @[AlwaysInline]
  def self.compute_tag_size(field_id : Int, wire_type : WireType) : Int32
    varint_size(((field_id << 3) | wire_type.value).to_u64!)
  end

  @[AlwaysInline]
  def self.write_inner(io : IO, value : Array(T)) : Nil forall T
    encode_varint(io, value.size.to_u64!)
    value.each { |e| write_inner(io, e) }
  end

  @[AlwaysInline]
  def self.write_inner(io : IO, value : Hash(K, V)) : Nil forall K, V
    encode_varint(io, value.size.to_u64!)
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

  # Reads a length-prefixed UTF-8 string from the IO.
  # String.new(bytesize) block must return the character count, not the byte
  # count, otherwise multibyte characters are decoded as U+FFFD.
  @[AlwaysInline]
  def self.read_utf8_string(io : IO, len : UInt64) : String
    String.new(len) do |buffer|
      io.read_fully(Slice.new(buffer, len))
      continuations = 0_u64
      len.times do |i|
        continuations += 1_u64 if (buffer[i] & 0xC0) == 0x80
      end
      {len.to_i32!, (len - continuations).to_i32!}
    end
  end

  @[AlwaysInline]
  def self.read_inner(io : IO, type : String.class) : String
    read_utf8_string(io, decode_varint(io))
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

  # Pointer-based helpers for to_bytes / from_bytes.
  # Returns bytes consumed (write) or value+consumed (read).
  @[AlwaysInline]
  def self.write_to_ptr(buf : UInt8*, value : Int32) : Int32
    encode_signed_varint(buf, value.to_i64!)
  end

  @[AlwaysInline]
  def self.write_to_ptr(buf : UInt8*, value : Int64) : Int32
    encode_signed_varint(buf, value)
  end

  @[AlwaysInline]
  def self.write_to_ptr(buf : UInt8*, value : Float64) : Int32
    ptr = buf.as(Pointer(Float64))
    ptr.value = value
    8
  end

  @[AlwaysInline]
  def self.write_to_ptr(buf : UInt8*, value : Bool) : Int32
    buf[0] = value ? 1_u8 : 0_u8
    1
  end

  @[AlwaysInline]
  def self.write_to_ptr(buf : UInt8*, value : String) : Int32
    len = value.bytesize
    n = encode_varint(buf, len.to_u64!)
    value.to_unsafe.copy_to(buf + n, len)
    n + len
  end

  @[AlwaysInline]
  def self.write_to_ptr(buf : UInt8*, value : Time) : Int32
    encode_signed_varint(buf, value.to_unix_ns.to_i64!)
  end

  # Missing write_to_ptr overloads
  @[AlwaysInline]
  def self.write_to_ptr(buf : UInt8*, value : Int16) : Int32
    encode_signed_varint(buf, value.to_i64!)
  end

  @[AlwaysInline]
  def self.write_to_ptr(buf : UInt8*, value : Int8) : Int32
    encode_signed_varint(buf, value.to_i64!)
  end

  @[AlwaysInline]
  def self.write_to_ptr(buf : UInt8*, value : UInt32) : Int32
    encode_varint(buf, value.to_u64!)
  end

  @[AlwaysInline]
  def self.write_to_ptr(buf : UInt8*, value : UInt64) : Int32
    encode_varint(buf, value)
  end

  @[AlwaysInline]
  def self.write_to_ptr(buf : UInt8*, value : UInt16) : Int32
    encode_varint(buf, value.to_u64!)
  end

  @[AlwaysInline]
  def self.write_to_ptr(buf : UInt8*, value : UInt8) : Int32
    encode_varint(buf, value.to_u64!)
  end

  @[AlwaysInline]
  def self.write_to_ptr(buf : UInt8*, value : Float32) : Int32
    ptr = buf.as(Pointer(Float32))
    ptr.value = value
    4
  end

  @[AlwaysInline]
  def self.write_to_ptr(buf : UInt8*, value : Bytes) : Int32
    n = encode_varint(buf, value.size.to_u64!)
    value.copy_to(buf + n, value.size)
    n + value.size
  end

  @[AlwaysInline]
  def self.write_to_ptr(buf : UInt8*, value : Enum) : Int32
    encode_varint(buf, value.value.to_u64!)
  end

  @[AlwaysInline]
  def self.compute_size(value : Binarizator::Serializable) : Int32
    sz = value.__bin_compute_serialized_size
    varint_size(sz.to_u64!) + sz
  end

  @[AlwaysInline]
  def self.write_to_ptr(buf : UInt8*, value : Binarizator::Serializable) : Int32
    sz = value.__bin_compute_serialized_size
    n = encode_varint(buf, sz.to_u64!)
    value.__bin_write_to_bytes(buf + n)
    n + sz
  end

  @[AlwaysInline]
  def self.write_to_ptr(buf : UInt8*, value : Array(T)) : Int32 forall T
    n = encode_varint(buf, value.size.to_u64!)
    ptr = buf + n
    value.each { |e| ptr += write_to_ptr(ptr, e) }
    (ptr - buf).to_i32!
  end

  @[AlwaysInline]
  def self.write_to_ptr(buf : UInt8*, value : Hash(K, V)) : Int32 forall K, V
    n = encode_varint(buf, value.size.to_u64!)
    ptr = buf + n
    value.each { |k, v| ptr += write_to_ptr(ptr, k); ptr += write_to_ptr(ptr, v) }
    (ptr - buf).to_i32!
  end

  # Write an Array field as LengthDelimited: tag + length + count + elements.
  # Matches to_bin/from_bin wire format (arrays are count-prefixed as fields).
  @[AlwaysInline]
  def self.write_collection_field(buf : UInt8*, field_id : Int, value : Array(T)) : Int32 forall T
    inner_sz = compute_size(value)
    ptr = write_tag(buf, field_id, WireType::LengthDelimited)
    ptr += encode_varint(buf + ptr, inner_sz.to_u64!)
    ptr + write_to_ptr(buf + ptr, value)
  end

  # Size of an Array field: tag + length-varint + count + elements.
  @[AlwaysInline]
  def self.collection_field_size(field_id : Int, value : Array(T)) : Int32 forall T
    inner_sz = compute_size(value)
    compute_tag_size(field_id, WireType::LengthDelimited) + varint_size(inner_sz.to_u64!) + inner_sz
  end

  # Hash field content size: sum of key/value sizes, WITHOUT count prefix
  # (hash fields are written as tag + length + k/v pairs, no count).
  @[AlwaysInline]
  def self.hash_content_size(value : Hash(K, V)) : Int32 forall K, V
    sz = 0
    value.each { |k, v| sz += compute_size(k) + compute_size(v) }
    sz
  end

  # Write a Hash field as LengthDelimited: tag + length + k/v pairs (no count).
  @[AlwaysInline]
  def self.write_hash_field(buf : UInt8*, field_id : Int, value : Hash(K, V)) : Int32 forall K, V
    inner_sz = hash_content_size(value)
    ptr = write_tag(buf, field_id, WireType::LengthDelimited)
    ptr += encode_varint(buf + ptr, inner_sz.to_u64!)
    value.each do |k, v|
      ptr += write_to_ptr(buf + ptr, k)
      ptr += write_to_ptr(buf + ptr, v)
    end
    ptr
  end

  # Size of a Hash field: tag + length-varint + k/v pairs.
  @[AlwaysInline]
  def self.hash_field_size(field_id : Int, value : Hash(K, V)) : Int32 forall K, V
    inner_sz = hash_content_size(value)
    compute_tag_size(field_id, WireType::LengthDelimited) + varint_size(inner_sz.to_u64!) + inner_sz
  end

  # Missing read_from_ptr overloads
  @[AlwaysInline]
  def self.read_from_ptr(buf : UInt8*, type : Int32.class) : {Int32, Int32}
    val, n = decode_signed_varint(buf)
    {val.to_i32!, n}
  end

  @[AlwaysInline]
  def self.read_from_ptr(buf : UInt8*, type : Int64.class) : {Int64, Int32}
    decode_signed_varint(buf)
  end

  @[AlwaysInline]
  def self.read_from_ptr(buf : UInt8*, type : Int16.class) : {Int16, Int32}
    val, n = decode_signed_varint(buf)
    {val.to_i16!, n}
  end

  @[AlwaysInline]
  def self.read_from_ptr(buf : UInt8*, type : Int8.class) : {Int8, Int32}
    val, n = decode_signed_varint(buf)
    {val.to_i8!, n}
  end

  @[AlwaysInline]
  def self.read_from_ptr(buf : UInt8*, type : UInt32.class) : {UInt32, Int32}
    val, n = decode_varint(buf)
    {val.to_u32!, n}
  end

  @[AlwaysInline]
  def self.read_from_ptr(buf : UInt8*, type : UInt64.class) : {UInt64, Int32}
    decode_varint(buf)
  end

  @[AlwaysInline]
  def self.read_from_ptr(buf : UInt8*, type : UInt16.class) : {UInt16, Int32}
    val, n = decode_varint(buf)
    {val.to_u16!, n}
  end

  @[AlwaysInline]
  def self.read_from_ptr(buf : UInt8*, type : UInt8.class) : {UInt8, Int32}
    val, n = decode_varint(buf)
    {val.to_u8!, n}
  end

  @[AlwaysInline]
  def self.read_from_ptr(buf : UInt8*, type : Float32.class) : {Float32, Int32}
    ptr = buf.as(Pointer(Float32))
    {ptr.value, 4}
  end

  @[AlwaysInline]
  def self.read_from_ptr(buf : UInt8*, type : Float64.class) : {Float64, Int32}
    ptr = buf.as(Pointer(Float64))
    {ptr.value, 8}
  end

  @[AlwaysInline]
  def self.read_from_ptr(buf : UInt8*, type : Bool.class) : {Bool, Int32}
    {buf[0] != 0, 1}
  end

  @[AlwaysInline]
  def self.read_from_ptr(buf : UInt8*, type : String.class) : {String, Int32}
    len, n = decode_varint(buf)
    {String.new(buf + n, len), n + len}
  end

  @[AlwaysInline]
  def self.read_from_ptr(buf : UInt8*, type : Bytes.class) : {Bytes, Int32}
    len, n = decode_varint(buf)
    {Bytes.new(buf + n, len), n + len}
  end

  @[AlwaysInline]
  def self.read_from_ptr(buf : UInt8*, type : Time.class) : {Time, Int32}
    val, n = decode_signed_varint(buf)
    {Time.unix_ns(val), n}
  end

  @[AlwaysInline]
  def self.read_from_ptr(buf : UInt8*, type : Array(T).class) : {Array(T), Int32} forall T
    count, n = decode_varint(buf)
    ptr = buf + n
    arr = Array(T).new(count) {
      val, sz = read_from_ptr(ptr, T)
      ptr += sz
      val
    }
    {arr, (ptr - buf).to_i32!}
  end

  @[AlwaysInline]
  def self.read_from_ptr(buf : UInt8*, type : Hash(K, V).class) : {Hash(K, V), Int32} forall K, V
    count, n = decode_varint(buf)
    ptr = buf + n
    hash = Hash(K, V).new(initial_capacity: count)
    count.times do
      k, sk = read_from_ptr(ptr, K)
      ptr += sk
      v, sv = read_from_ptr(ptr, V)
      ptr += sv
      hash[k] = v
    end
    {hash, (ptr - buf).to_i32!}
  end
end
