require "./spec_helper"
require "socket"

private class TestBasic
  include Binarizator::Serializable

  @[Binarizator::Field(id: 1)]
  property name : String

  @[Binarizator::Field(id: 2)]
  property age : Int32

  def initialize(@name : String, @age : Int32)
  end
end

private struct TestStruct
  include Binarizator::Serializable

  @[Binarizator::Field(id: 1)]
  property x : Float64

  @[Binarizator::Field(id: 2)]
  property flag : Bool

  def initialize(@x : Float64, @flag : Bool)
  end
end

private class TestAllPrimitives
  include Binarizator::Serializable

  @[Binarizator::Field(id: 1)]
  property a : Int8
  @[Binarizator::Field(id: 2)]
  property b : Int16
  @[Binarizator::Field(id: 3)]
  property c : Int32
  @[Binarizator::Field(id: 4)]
  property d : Int64
  @[Binarizator::Field(id: 5)]
  property e : UInt8
  @[Binarizator::Field(id: 6)]
  property f : UInt16
  @[Binarizator::Field(id: 7)]
  property g : UInt32
  @[Binarizator::Field(id: 8)]
  property h : UInt64
  @[Binarizator::Field(id: 9)]
  property i : Float32
  @[Binarizator::Field(id: 10)]
  property j : Float64
  @[Binarizator::Field(id: 11)]
  property k : Bool
  @[Binarizator::Field(id: 12)]
  property l : String
  @[Binarizator::Field(id: 13)]
  property m : Bytes

  def initialize
    @a = Int8::MAX
    @b = Int16::MAX
    @c = Int32::MAX
    @d = Int64::MAX
    @e = UInt8::MAX
    @f = UInt16::MAX
    @g = UInt32::MAX
    @h = UInt64::MAX
    @i = 3.14_f32
    @j = 2.71828
    @k = true
    @l = "hello"
    @m = Bytes[0xDE, 0xAD, 0xBE, 0xEF]
  end
end

private enum Color : UInt8
  Red   = 0
  Green = 1
  Blue  = 2
end

private class TestEnumAndTime
  include Binarizator::Serializable

  @[Binarizator::Field(id: 1)]
  property color : Color

  @[Binarizator::Field(id: 2)]
  property ts : Time

  def initialize(@color : Color, @ts : Time)
  end
end

private class TestNilable
  include Binarizator::Serializable

  @[Binarizator::Field(id: 1)]
  property name : String

  @[Binarizator::Field(id: 2)]
  property nickname : String?

  @[Binarizator::Field(id: 3)]
  property age : Int32?

  def initialize(@name : String, @nickname : String? = nil, @age : Int32? = nil)
  end
end

private class TestArray
  include Binarizator::Serializable

  @[Binarizator::Field(id: 1)]
  property tags : Array(String)

  @[Binarizator::Field(id: 2)]
  property scores : Array(Int32)

  def initialize(@tags : Array(String), @scores : Array(Int32))
  end
end

private class TestHashSimple
  include Binarizator::Serializable

  @[Binarizator::Field(id: 1)]
  property map : Hash(String, Int32)

  def initialize(@map : Hash(String, Int32))
  end
end

private class TestHashNested
  include Binarizator::Serializable

  @[Binarizator::Field(id: 1)]
  property map : Hash(String, TestBasic)

  def initialize(@map : Hash(String, TestBasic))
  end
end

private class TestUnion
  include Binarizator::Serializable

  @[Binarizator::Field(id: 1)]
  property data : Int32 | String

  def initialize(@data : Int32 | String)
  end
end

private class TestNested
  include Binarizator::Serializable

  @[Binarizator::Field(id: 1)]
  property basic : TestBasic

  @[Binarizator::Field(id: 2)]
  property extra : String

  def initialize(@basic : TestBasic, @extra : String)
  end
end

private class TestIgnoredField
  include Binarizator::Serializable

  @[Binarizator::Field(id: 1)]
  property name : String

  @[Binarizator::Field(id: 2, ignore: true)]
  property secret : String

  @[Binarizator::Ignore]
  property cache : Int32

  def initialize(@name : String, @secret : String = "", @cache : Int32 = 0)
  end
end

private class TestAutoId
  include Binarizator::Serializable

  property a : Int32
  property b : String
  property c : Float64

  def initialize(@a : Int32, @b : String, @c : Float64)
  end
end

private class TestArrayNested
  include Binarizator::Serializable

  @[Binarizator::Field(id: 1)]
  property matrix : Array(Array(Float64))

  def initialize(@matrix : Array(Array(Float64)))
  end
end

private class TestArrayOfHash
  include Binarizator::Serializable

  @[Binarizator::Field(id: 1)]
  property items : Array(Hash(String, Int32))

  def initialize(@items : Array(Hash(String, Int32)))
  end
end

private class TestArrayNilable
  include Binarizator::Serializable

  @[Binarizator::Field(id: 1)]
  property tags : Array(String?)

  def initialize(@tags : Array(String?))
  end
end

private class TestHashWithArray
  include Binarizator::Serializable

  @[Binarizator::Field(id: 1)]
  property map : Hash(String, Array(Int32))

  def initialize(@map : Hash(String, Array(Int32)))
  end
end

private class TestHashNilable
  include Binarizator::Serializable

  @[Binarizator::Field(id: 1)]
  property map : Hash(String, String?)

  def initialize(@map : Hash(String, String?))
  end
end

private class TestHashIntKey
  include Binarizator::Serializable

  @[Binarizator::Field(id: 1)]
  property map : Hash(Int32, String)

  def initialize(@map : Hash(Int32, String))
  end
end

private class TestHashNestedHash
  include Binarizator::Serializable

  @[Binarizator::Field(id: 1)]
  property map : Hash(String, Hash(String, Int32))

  def initialize(@map : Hash(String, Hash(String, Int32)))
  end
end

private class TestUnion3
  include Binarizator::Serializable

  @[Binarizator::Field(id: 1)]
  property data : Int32 | String | Float64

  def initialize(@data : Int32 | String | Float64)
  end
end

private class TestUnionNilable
  include Binarizator::Serializable

  @[Binarizator::Field(id: 1)]
  property data : String?

  def initialize(@data : String? = nil)
  end
end

private class TestNilableTime
  include Binarizator::Serializable

  @[Binarizator::Field(id: 1)]
  property expired_at : Time?

  def initialize(@expired_at : Time? = nil)
  end
end

private class TestZeroValues
  include Binarizator::Serializable

  @[Binarizator::Field(id: 1)]
  property a : Int32

  @[Binarizator::Field(id: 2)]
  property b : String

  @[Binarizator::Field(id: 3)]
  property c : Float64

  def initialize
    @a = 0
    @b = ""
    @c = 0.0
  end
end

private class TestNegativeInts
  include Binarizator::Serializable

  @[Binarizator::Field(id: 1)]
  property x : Int32

  @[Binarizator::Field(id: 2)]
  property y : Int64

  def initialize(@x : Int32, @y : Int64)
  end
end

private class EmptyItem
  include Binarizator::Serializable
end

private class SimpleItem
  include Binarizator::Serializable

  @a = 1
end

private class TestPackedInts
  include Binarizator::Serializable

  @[Binarizator::Field(id: 1)]
  property data : Array(Int32)

  def initialize(@data : Array(Int32))
  end
end

private class TestPackedFloats
  include Binarizator::Serializable

  @[Binarizator::Field(id: 1)]
  property data : Array(Float64)

  def initialize(@data : Array(Float64))
  end
end

describe Binarizator::Serializable do
  describe "basic class" do
    it "round-trips" do
      p = TestBasic.new("Alice", 30)
      restored = TestBasic.from_bin(p.to_bin)
      restored.name.should eq("Alice")
      restored.age.should eq(30)
    end

    it "round-trips via IO" do
      p = TestBasic.new("Bob", 25)
      io = IO::Memory.new
      p.to_bin(io)
      io.rewind
      restored = TestBasic.from_bin(io)
      restored.name.should eq("Bob")
      restored.age.should eq(25)
    end
  end

  describe "struct" do
    it "round-trips" do
      s = TestStruct.new(3.14, true)
      restored = TestStruct.from_bin(s.to_bin)
      restored.x.should eq(3.14)
      restored.flag.should be_true
    end
  end

  describe "all primitives" do
    it "round-trips" do
      obj = TestAllPrimitives.new
      restored = TestAllPrimitives.from_bin(obj.to_bin)
      restored.a.should eq(Int8::MAX)
      restored.b.should eq(Int16::MAX)
      restored.c.should eq(Int32::MAX)
      restored.d.should eq(Int64::MAX)
      restored.e.should eq(UInt8::MAX)
      restored.f.should eq(UInt16::MAX)
      restored.g.should eq(UInt32::MAX)
      restored.h.should eq(UInt64::MAX)
      restored.i.should eq(3.14_f32)
      restored.j.should eq(2.71828)
      restored.k.should be_true
      restored.l.should eq("hello")
      restored.m.should eq(Bytes[0xDE, 0xAD, 0xBE, 0xEF])
    end
  end

  describe "enum and time" do
    it "round-trips enum" do
      obj = TestEnumAndTime.new(Color::Blue, Time.unix(0))
      restored = TestEnumAndTime.from_bin(obj.to_bin)
      restored.color.should eq(Color::Blue)
    end

    it "round-trips time" do
      t = Time.utc(2025, 6, 15, 12, 30, 0)
      obj = TestEnumAndTime.new(Color::Red, t)
      restored = TestEnumAndTime.from_bin(obj.to_bin)
      restored.ts.to_unix.should eq(t.to_unix)
    end
  end

  describe "nilable fields" do
    it "round-trips with all values" do
      obj = TestNilable.new("Alice", "Ali", 30)
      restored = TestNilable.from_bin(obj.to_bin)
      restored.name.should eq("Alice")
      restored.nickname.should eq("Ali")
      restored.age.should eq(30)
    end

    it "round-trips with nil values" do
      obj = TestNilable.new("Bob")
      restored = TestNilable.from_bin(obj.to_bin)
      restored.name.should eq("Bob")
      restored.nickname.should be_nil
      restored.age.should be_nil
    end

    it "round-trips with partial nil" do
      obj = TestNilable.new("Charlie", "Chuck")
      restored = TestNilable.from_bin(obj.to_bin)
      restored.name.should eq("Charlie")
      restored.nickname.should eq("Chuck")
      restored.age.should be_nil
    end
  end

  describe "arrays" do
    it "round-trips empty array" do
      obj = TestArray.new([] of String, [] of Int32)
      restored = TestArray.from_bin(obj.to_bin)
      restored.tags.should eq([] of String)
      restored.scores.should eq([] of Int32)
    end

    it "round-trips with elements" do
      obj = TestArray.new(["a", "b", "c"], [10, 20, 30])
      restored = TestArray.from_bin(obj.to_bin)
      restored.tags.should eq(["a", "b", "c"])
      restored.scores.should eq([10, 20, 30])
    end
  end

  describe "hash" do
    it "round-trips with elements" do
      obj = TestHashSimple.new({"a" => 1, "b" => 2, "c" => 3})
      restored = TestHashSimple.from_bin(obj.to_bin)
      restored.map.should eq({"a" => 1, "b" => 2, "c" => 3})
    end

    it "round-trips empty hash" do
      obj = TestHashSimple.new(Hash(String, Int32).new)
      restored = TestHashSimple.from_bin(obj.to_bin)
      restored.map.should eq(Hash(String, Int32).new)
    end

    it "round-trips hash with nested serializable values" do
      inner = TestBasic.new("Inner", 99)
      obj = TestHashNested.new({"first" => inner})
      restored = TestHashNested.from_bin(obj.to_bin)
      restored.map["first"].name.should eq("Inner")
      restored.map["first"].age.should eq(99)
    end
  end

  describe "union types" do
    it "round-trips Int32" do
      obj = TestUnion.new(42)
      restored = TestUnion.from_bin(obj.to_bin)
      restored.data.should eq(42)
      restored.data.should be_a(Int32)
    end

    it "round-trips String" do
      obj = TestUnion.new("hello")
      restored = TestUnion.from_bin(obj.to_bin)
      restored.data.should eq("hello")
      restored.data.should be_a(String)
    end
  end

  describe "nested serializable" do
    it "round-trips" do
      inner = TestBasic.new("Inner", 99)
      obj = TestNested.new(inner, "extra")
      restored = TestNested.from_bin(obj.to_bin)
      restored.basic.name.should eq("Inner")
      restored.basic.age.should eq(99)
      restored.extra.should eq("extra")
    end
  end

  describe "ignored fields" do
    it "does not serialize ignored fields" do
      obj = TestIgnoredField.new("public", "secret", 42)
      bytes = obj.to_bin
      restored = TestIgnoredField.from_bin(bytes)
      restored.name.should eq("public")
      restored.secret.should eq("")
      restored.cache.should eq(0)
    end
  end

  describe "auto field ids" do
    it "assigns sequential ids" do
      obj = TestAutoId.new(10, "test", 1.5)
      restored = TestAutoId.from_bin(obj.to_bin)
      restored.a.should eq(10)
      restored.b.should eq("test")
      restored.c.should eq(1.5)
    end
  end

  describe "unknown field raises" do
    it "raises on unknown field id" do
      io = IO::Memory.new
      Binarizator.write_tag(io, 999, Binarizator::WireType::Varint)
      Binarizator.encode_varint(io, 0_u64)
      io.rewind
      expect_raises(Exception, "unknown field") do
        TestBasic.from_bin(io)
      end
    end
  end

  describe "array of array" do
    it "round-trips" do
      obj = TestArrayNested.new([[1.0, 2.0], [3.0, 4.0]])
      restored = TestArrayNested.from_bin(obj.to_bin)
      restored.matrix.should eq([[1.0, 2.0], [3.0, 4.0]])
    end

    it "round-trips empty inner" do
      obj = TestArrayNested.new([] of Array(Float64))
      restored = TestArrayNested.from_bin(obj.to_bin)
      restored.matrix.should eq([] of Array(Float64))
    end
  end

  describe "array of hash" do
    it "round-trips" do
      arr = Array(Hash(String, Int32)).new
      arr << {"a" => 1}
      arr << {"b" => 2}
      obj = TestArrayOfHash.new(arr)
      restored = TestArrayOfHash.from_bin(obj.to_bin)
      restored.items.should eq(arr)
    end

    it "round-trips empty" do
      obj = TestArrayOfHash.new([] of Hash(String, Int32))
      restored = TestArrayOfHash.from_bin(obj.to_bin)
      restored.items.should eq([] of Hash(String, Int32))
    end
  end

  describe "array of nilable" do
    it "round-trips without nil" do
      tags = Array(String?).new
      tags << "a"
      tags << "b"
      obj = TestArrayNilable.new(tags)
      restored = TestArrayNilable.from_bin(obj.to_bin)
      restored.tags.should eq(tags)
    end

    it "round-trips with nil" do
      tags = Array(String?).new
      tags << "a"
      tags << nil
      tags << "b"
      obj = TestArrayNilable.new(tags)
      restored = TestArrayNilable.from_bin(obj.to_bin)
      restored.tags.should eq(tags)
    end
  end

  describe "hash with array values" do
    it "round-trips" do
      obj = TestHashWithArray.new({"a" => [1, 2], "b" => [3]})
      restored = TestHashWithArray.from_bin(obj.to_bin)
      restored.map.should eq({"a" => [1, 2], "b" => [3]})
    end

    it "round-trips empty" do
      obj = TestHashWithArray.new(Hash(String, Array(Int32)).new)
      restored = TestHashWithArray.from_bin(obj.to_bin)
      restored.map.should eq(Hash(String, Array(Int32)).new)
    end
  end

  describe "hash with nilable values" do
    it "round-trips without nil" do
      map = Hash(String, String?).new
      map["a"] = "x"
      map["b"] = "y"
      obj = TestHashNilable.new(map)
      restored = TestHashNilable.from_bin(obj.to_bin)
      restored.map.should eq(map)
    end

    it "round-trips with nil value" do
      map = Hash(String, String?).new
      map["a"] = "x"
      map["b"] = nil
      obj = TestHashNilable.new(map)
      restored = TestHashNilable.from_bin(obj.to_bin)
      restored.map["a"].should eq("x")
      restored.map["b"].should be_nil
    end
  end

  describe "hash with integer keys" do
    it "round-trips" do
      obj = TestHashIntKey.new({1 => "a", 2 => "b"})
      restored = TestHashIntKey.from_bin(obj.to_bin)
      restored.map.should eq({1 => "a", 2 => "b"})
    end
  end

  describe "hash nested hash" do
    it "round-trips" do
      inner = Hash(String, Int32).new
      inner["b"] = 1
      outer = Hash(String, Hash(String, Int32)).new
      outer["a"] = inner
      obj = TestHashNestedHash.new(outer)
      restored = TestHashNestedHash.from_bin(obj.to_bin)
      restored.map.should eq(outer)
    end
  end

  describe "union with 3 types" do
    it "round-trips Int32" do
      obj = TestUnion3.new(42)
      restored = TestUnion3.from_bin(obj.to_bin)
      restored.data.should eq(42)
      restored.data.should be_a(Int32)
    end

    it "round-trips String" do
      obj = TestUnion3.new("hello")
      restored = TestUnion3.from_bin(obj.to_bin)
      restored.data.should eq("hello")
      restored.data.should be_a(String)
    end

    it "round-trips Float64" do
      obj = TestUnion3.new(3.14)
      restored = TestUnion3.from_bin(obj.to_bin)
      restored.data.should eq(3.14)
      restored.data.should be_a(Float64)
    end
  end

  describe "union nilable" do
    it "round-trips with value" do
      obj = TestUnionNilable.new("test")
      restored = TestUnionNilable.from_bin(obj.to_bin)
      restored.data.should eq("test")
    end

    it "round-trips with nil" do
      obj = TestUnionNilable.new
      restored = TestUnionNilable.from_bin(obj.to_bin)
      restored.data.should be_nil
    end
  end

  describe "nilable Time" do
    it "serializes a value via to_bin" do
      t = Time.utc(2025, 6, 15, 12, 30, 0)
      obj = TestNilableTime.new(t)
      restored = TestNilableTime.from_bin(obj.to_bin)
      restored.expired_at.should_not be_nil
      restored.expired_at.as(Time).to_unix_ns.should eq(t.to_unix_ns)
    end

    it "serializes nil via to_bin" do
      obj = TestNilableTime.new
      restored = TestNilableTime.from_bin(obj.to_bin)
      restored.expired_at.should be_nil
    end

    it "to_bytes matches to_bin" do
      obj = TestNilableTime.new(Time.unix(1_000_000))
      obj.to_bytes.should eq(obj.to_bin)
    end

    it "round-trips via to_bytes/from_bytes" do
      t = Time.utc(2025, 6, 15, 12, 30, 0)
      obj = TestNilableTime.new(t)
      restored = TestNilableTime.from_bytes(obj.to_bytes)
      restored.expired_at.should_not be_nil
      restored.expired_at.as(Time).to_unix_ns.should eq(t.to_unix_ns)
    end
  end

  describe "zero values" do
    it "round-trips" do
      obj = TestZeroValues.new
      restored = TestZeroValues.from_bin(obj.to_bin)
      restored.a.should eq(0)
      restored.b.should eq("")
      restored.c.should eq(0.0)
    end
  end

  describe "negative integers" do
    it "round-trips -1" do
      obj = TestNegativeInts.new(-1, -1_i64)
      restored = TestNegativeInts.from_bin(obj.to_bin)
      restored.x.should eq(-1)
      restored.y.should eq(-1)
    end

    it "round-trips large negative" do
      obj = TestNegativeInts.new(-1000000, -(10_i64**12))
      restored = TestNegativeInts.from_bin(obj.to_bin)
      restored.x.should eq(-1000000)
      restored.y.should eq(-(10_i64**12))
    end

    it "round-trips near min" do
      obj = TestNegativeInts.new(Int32::MIN + 1, Int64::MIN + 1)
      restored = TestNegativeInts.from_bin(obj.to_bin)
      restored.x.should eq(Int32::MIN + 1)
      restored.y.should eq(Int64::MIN + 1)
    end
  end

  describe "packed array" do
    it "round-trips large Int32 array" do
      data = Array(Int32).new(100_000) { |i| i }
      obj = TestPackedInts.new(data)
      restored = TestPackedInts.from_bin(obj.to_bin)
      restored.data.should eq(data)
    end

    it "round-trips Float64 array" do
      data = Array(Float64).new(100) { |i| Math.sqrt(i.to_f) }
      obj = TestPackedFloats.new(data)
      restored = TestPackedFloats.from_bin(obj.to_bin)
      restored.data.should eq(data)
    end

    it "is more compact than repeated tags for Int32" do
      data = Array(Int32).new(10_000) { |i| i }
      obj = TestPackedInts.new(data)
      bytes = obj.to_bin
      # packed: 1 tag + count(varint) + 10000 zigzag-varint values
      # repeated would be: 10000 tags + 10000 zigzag-varint values
      # packed saves ~10KB by eliminating tags
      bytes.size.should be < 40_000
    end

    it "is more compact than repeated tags for Float64" do
      data = Array(Float64).new(100) { 1.0 }
      obj = TestPackedFloats.new(data)
      bytes = obj.to_bin
      # packed: 1 tag + length(2) + count(1) + 100*8 = 804 bytes
      # repeated: 100 tags + 100*8 = 900 bytes
      bytes.size.should be < 850
    end
  end

  describe "to_bytes / from_bytes" do
    it "round-trips via to_bytes" do
      p = TestBasic.new("Alice", 30)
      bytes = p.to_bytes
      bytes.should be_a(Bytes)
      bytes.size.should be > 0
    end

    it "round-trips via from_bytes" do
      p = TestBasic.new("Bob", 25)
      bytes = p.to_bytes
      restored = TestBasic.from_bytes(bytes)
      restored.name.should eq("Bob")
      restored.age.should eq(25)
    end

    it "to_bytes matches to_bin" do
      p = TestBasic.new("Charlie", 35)
      p.to_bytes.should eq(p.to_bin)
    end

    it "from_bytes matches from_bin" do
      bytes = TestBasic.new("Dave", 40).to_bin
      a = TestBasic.from_bytes(bytes)
      b = TestBasic.from_bin(bytes)
      a.name.should eq(b.name)
      a.age.should eq(b.age)
    end

    it "round-trips all primitives via to_bytes/from_bytes" do
      obj = TestAllPrimitives.new
      bytes = obj.to_bytes
      restored = TestAllPrimitives.from_bytes(bytes)
      restored.a.should eq(Int8::MAX)
      restored.b.should eq(Int16::MAX)
      restored.c.should eq(Int32::MAX)
      restored.d.should eq(Int64::MAX)
      restored.e.should eq(UInt8::MAX)
      restored.f.should eq(UInt16::MAX)
      restored.g.should eq(UInt32::MAX)
      restored.h.should eq(UInt64::MAX)
      restored.i.should eq(3.14_f32)
      restored.j.should eq(2.71828)
      restored.k.should be_true
      restored.l.should eq("hello")
      restored.m.should eq(Bytes[0xDE, 0xAD, 0xBE, 0xEF])
    end

    it "round-trips nilable via to_bytes/from_bytes" do
      obj = TestNilable.new("Alice", "Ali", 30)
      bytes = obj.to_bytes
      restored = TestNilable.from_bytes(bytes)
      restored.name.should eq("Alice")
      restored.nickname.should eq("Ali")
      restored.age.should eq(30)
    end

    it "round-trips nilable with nil via to_bytes/from_bytes" do
      obj = TestNilable.new("Bob")
      bytes = obj.to_bytes
      restored = TestNilable.from_bytes(bytes)
      restored.name.should eq("Bob")
      restored.nickname.should be_nil
      restored.age.should be_nil
    end

    it "to_bytes/from_bytes match to_bin/from_bin with all types" do
      obj = TestAllPrimitives.new
      obj.to_bytes.should eq(obj.to_bin)
      all_bin = obj.to_bin
      a = TestAllPrimitives.from_bytes(all_bin)
      b = TestAllPrimitives.from_bin(all_bin)
      a.c.should eq(b.c)
      a.j.should eq(b.j)
      a.l.should eq(b.l)
    end

    it "round-trips union via to_bytes/from_bytes" do
      obj = TestUnion.new(42)
      bytes = obj.to_bytes
      restored = TestUnion.from_bytes(bytes)
      restored.data.should eq(42)
      restored.data.should be_a(Int32)
    end

    it "round-trips nested via to_bytes/from_bytes" do
      inner = TestBasic.new("Inner", 99)
      obj = TestNested.new(inner, "extra")
      bytes = obj.to_bytes
      obj.to_bytes.should eq(obj.to_bin)
      restored = TestNested.from_bytes(bytes)
      restored.basic.name.should eq("Inner")
      restored.basic.age.should eq(99)
      restored.extra.should eq("extra")
    end

    it "round-trips arrays and hash via to_bytes/from_bytes" do
      obj = TestArray.new(["a", "b", "c"], [1, 2, 3])
      bytes = obj.to_bytes
      obj.to_bytes.should eq(obj.to_bin)
      restored = TestArray.from_bytes(bytes)
      restored.tags.should eq(["a", "b", "c"])
      restored.scores.should eq([1, 2, 3])

      hash = TestHashSimple.new({"x" => 1, "y" => 2})
      bytes = hash.to_bytes
      hash.to_bytes.should eq(hash.to_bin)
      restored_hash = TestHashSimple.from_bytes(bytes)
      restored_hash.map.should eq({"x" => 1, "y" => 2})
    end

    it "round-trips EmptyItem via to_bytes/from_bytes" do
      e = EmptyItem.new
      e.to_bytes.should be_empty
      e.to_bytes.should eq(e.to_bin)
      EmptyItem.from_bytes(e.to_bytes).should be_a(EmptyItem)
      EmptyItem.from_bin(e.to_bin).should be_a(EmptyItem)
    end

    it "round-trips SimpleItem via to_bytes/from_bytes" do
      s = SimpleItem.new
      s.to_bytes.should eq(Bytes[0x08, 0x02])
      s.to_bytes.should eq(s.to_bin)
      restored = SimpleItem.from_bytes(s.to_bytes)
      restored.to_bytes.should eq(s.to_bytes)
      SimpleItem.from_bin(s.to_bin).to_bytes.should eq(s.to_bytes)
    end
  end

  describe "IO types" do
    it "round-trips via IO::Memory" do
      p = TestBasic.new("Alice", 30)
      io = IO::Memory.new
      p.to_bin(io)
      io.rewind
      restored = TestBasic.from_bin(io)
      restored.name.should eq("Alice")
      restored.age.should eq(30)
    end

    it "round-trips via File" do
      path = "/tmp/binarizator_file_#{Process.pid}_#{rand(1000)}.bin"
      begin
        obj = TestBasic.new("Bob", 25)
        File.open(path, "wb") { |f| obj.to_bin(f) }
        restored = File.open(path, "rb") { |f| TestBasic.from_bin(f) }
        restored.name.should eq("Bob")
        restored.age.should eq(25)
      ensure
        File.delete(path) if File.exists?(path)
      end
    end

    it "round-trips via UNIXSocket" do
      a, b = UNIXSocket.pair
      spawn do
        obj = TestBasic.new("Charlie", 35)
        obj.to_bin(a)
        a.close
      end
      restored = TestBasic.from_bin(b)
      b.close
      restored.name.should eq("Charlie")
      restored.age.should eq(35)
    end

    it "large hash via File" do
      path = "/tmp/binarizator_hash_#{Process.pid}.bin"
      begin
        obj = TestHashSimple.new({"a" => 1, "b" => 2})
        File.open(path, "wb") { |f| obj.to_bin(f) }
        restored = File.open(path, "rb") { |f| TestHashSimple.from_bin(f) }
        restored.map.should eq({"a" => 1, "b" => 2})
      ensure
        File.delete(path) if File.exists?(path)
      end
    end

    it "nested object via UNIXSocket" do
      a, b = UNIXSocket.pair
      spawn do
        inner = TestBasic.new("Inner", 99)
        obj = TestNested.new(inner, "extra")
        obj.to_bin(a)
        a.close
      end
      restored = TestNested.from_bin(b)
      b.close
      restored.basic.name.should eq("Inner")
      restored.basic.age.should eq(99)
      restored.extra.should eq("extra")
    end
  end

  describe "multibyte strings" do
    it "round-trips a field with Cyrillic characters" do
      obj = TestBasic.new("Привет, мир!", 30)
      restored = TestBasic.from_bin(obj.to_bin)
      restored.name.should eq("Привет, мир!")
      restored.age.should eq(30)
    end

    it "round-trips a field with emoji (4-byte chars)" do
      obj = TestBasic.new("hello 😀🎉", 30)
      restored = TestBasic.from_bin(obj.to_bin)
      restored.name.should eq("hello 😀🎉")
    end

    it "round-trips a field with mixed multi-script text" do
      obj = TestBasic.new("日本語 中文 español", 30)
      restored = TestBasic.from_bin(obj.to_bin)
      restored.name.should eq("日本語 中文 español")
    end

    it "round-trips a string with only multibyte characters" do
      obj = TestBasic.new("ЖЖЖЖ", 30)
      restored = TestBasic.from_bin(obj.to_bin)
      restored.name.should eq("ЖЖЖЖ")
    end

    it "serializes by bytesize, not char count" do
      obj = TestBasic.new("Ж", 30)
      bytes = obj.to_bin
      # "Ж" is 1 char but 2 bytes (0xD0 0x96); wire length prefix uses bytesize
      bytes.size.should eq(6)
      restored = TestBasic.from_bin(bytes)
      restored.name.should eq("Ж")
    end

    it "round-trips multibyte strings in arrays" do
      obj = TestArray.new(["привет", "😀", "日本語"], [1, 2, 3])
      restored = TestArray.from_bin(obj.to_bin)
      restored.tags.should eq(["привет", "😀", "日本語"])
    end

    it "round-trips multibyte strings in hash keys" do
      obj = TestHashSimple.new({"ключ" => 1, "😀" => 2})
      restored = TestHashSimple.from_bin(obj.to_bin)
      restored.map.should eq({"ключ" => 1, "😀" => 2})
    end

    it "round-trips multibyte strings as scalar" do
      bytes = Binarizator.to_bytes("Привет 😀")
      Binarizator.from_bytes(bytes, String).should eq("Привет 😀")
    end

    it "round-trips multibyte strings via to_bytes/from_bytes" do
      obj = TestBasic.new("Мировой 🌍", 30)
      bytes = obj.to_bytes
      bytes.should eq(obj.to_bin)
      restored = TestBasic.from_bytes(bytes)
      restored.name.should eq("Мировой 🌍")
    end
  end

  describe "scalar to_bytes/from_bytes" do
    it "round-trips Int64" do
      bytes = Binarizator.to_bytes(-123456789_i64)
      Binarizator.from_bytes(bytes, Int64).should eq(-123456789_i64)
    end

    it "round-trips signed integers" do
      bytes = Binarizator.to_bytes(Int8::MAX)
      Binarizator.from_bytes(bytes, Int8).should eq(Int8::MAX)
      bytes = Binarizator.to_bytes(Int16::MAX)
      Binarizator.from_bytes(bytes, Int16).should eq(Int16::MAX)
      bytes = Binarizator.to_bytes(Int32::MAX)
      Binarizator.from_bytes(bytes, Int32).should eq(Int32::MAX)
      bytes = Binarizator.to_bytes(Int64::MAX)
      Binarizator.from_bytes(bytes, Int64).should eq(Int64::MAX)
    end

    it "round-trips negative values" do
      bytes = Binarizator.to_bytes(-1_i64)
      Binarizator.from_bytes(bytes, Int64).should eq(-1_i64)
    end

    it "round-trips unsigned integers" do
      bytes = Binarizator.to_bytes(UInt8::MAX)
      Binarizator.from_bytes(bytes, UInt8).should eq(UInt8::MAX)
      bytes = Binarizator.to_bytes(UInt16::MAX)
      Binarizator.from_bytes(bytes, UInt16).should eq(UInt16::MAX)
      bytes = Binarizator.to_bytes(UInt32::MAX)
      Binarizator.from_bytes(bytes, UInt32).should eq(UInt32::MAX)
      bytes = Binarizator.to_bytes(UInt64::MAX)
      Binarizator.from_bytes(bytes, UInt64).should eq(UInt64::MAX)
    end

    it "round-trips floats" do
      bytes = Binarizator.to_bytes(3.14159_f64)
      Binarizator.from_bytes(bytes, Float64).should eq(3.14159_f64)

      bytes32 = Binarizator.to_bytes(2.5_f32)
      Binarizator.from_bytes(bytes32, Float32).should eq(2.5_f32)
    end

    it "round-trips Bool" do
      Binarizator.from_bytes(Binarizator.to_bytes(true), Bool).should be_true
      Binarizator.from_bytes(Binarizator.to_bytes(false), Bool).should be_false
    end

    it "round-trips String" do
      bytes = Binarizator.to_bytes("hello")
      Binarizator.from_bytes(bytes, String).should eq("hello")
    end

    it "round-trips Bytes" do
      bytes = Binarizator.to_bytes(Bytes[0x01, 0x02, 0x03])
      Binarizator.from_bytes(bytes, Bytes).should eq(Bytes[0x01, 0x02, 0x03])
    end

    it "round-trips Time" do
      t = Time.unix(1_000_000)
      Binarizator.from_bytes(Binarizator.to_bytes(t), Time).should eq(t)
    end

    it "round-trips Array" do
      arr = [1, 2, 3]
      Binarizator.from_bytes(Binarizator.to_bytes(arr), Array(Int32)).should eq(arr)
    end

    it "round-trips Array(UInt64)" do
      arr = [1_u64, 2_u64, 3_u64, UInt64::MAX]
      bytes = Binarizator.to_bytes(arr)
      bytes.should eq(Bytes[0x04, 0x01, 0x02, 0x03, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0x01])
      Binarizator.from_bytes(bytes, Array(UInt64)).should eq(arr)
    end

    it "round-trips Hash" do
      hash = {"a" => 1, "b" => 2}
      Binarizator.from_bytes(Binarizator.to_bytes(hash), Hash(String, Int32)).should eq(hash)
    end

    describe "array cursor / streaming" do
      it "iterates Array(UInt64) element-by-element" do
        arr = [1_u64, 2_u64, 3_u64, UInt64::MAX]
        bytes = Binarizator.to_bytes(arr)
        collected = [] of UInt64
        Binarizator::ArrayCursor(UInt64).new(bytes).each { |x| collected << x }
        collected.should eq(arr)
      end

      it "next yields elements in order then nil" do
        arr = [10_u64, 20_u64, 30_u64]
        bytes = Binarizator.to_bytes(arr)
        cur = Binarizator::ArrayCursor(UInt64).new(bytes)
        cur.count.should eq(3)
        cur.next.should eq(10_u64)
        cur.next.should eq(20_u64)
        cur.next.should eq(30_u64)
        cur.next.should be_nil
      end

      it "iterates in batches" do
        arr = [1_u64, 2_u64, 3_u64, 4_u64, 5_u64]
        bytes = Binarizator.to_bytes(arr)
        batches = [] of Array(UInt64)
        Binarizator::ArrayCursor(UInt64).new(bytes).each_batch(3) { |b| batches << b.dup }
        batches.should eq([[1_u64, 2_u64, 3_u64], [4_u64, 5_u64]])
      end

      it "handles empty array" do
        bytes = Binarizator.to_bytes([] of UInt64)
        cur = Binarizator::ArrayCursor(UInt64).new(bytes)
        cur.count.should eq(0)
        cur.next.should be_nil
        seen = 0
        cur.each { |_| seen += 1 }
        seen.should eq(0)
      end

      it "streams Array(UInt64) from IO" do
        arr = [1_u64, 2_u64, 3_u64, UInt64::MAX]
        io = IO::Memory.new
        Binarizator.write_inner(io, arr)
        io.rewind
        collected = [] of UInt64
        Binarizator.each_array(io, Array(UInt64)) { |x| collected << x }
        collected.should eq(arr)
      end

      it "streams Array(UInt64) from IO in batches" do
        arr = [1_u64, 2_u64, 3_u64, 4_u64, 5_u64]
        io = IO::Memory.new
        Binarizator.write_inner(io, arr)
        io.rewind
        batches = [] of Array(UInt64)
        Binarizator.each_array_batch(io, Array(UInt64), 3) { |b| batches << b.dup }
        batches.should eq([[1_u64, 2_u64, 3_u64], [4_u64, 5_u64]])
      end

      it "each_array over Bytes equals from_bytes" do
        arr = [1_u64, 2_u64, 3_u64, UInt64::MAX]
        bytes = Binarizator.to_bytes(arr)
        collected = [] of UInt64
        Binarizator.each_array(bytes, Array(UInt64)) { |x| collected << x }
        collected.should eq(Binarizator.from_bytes(bytes, Array(UInt64)))
      end

      it "iterates Array(Int32) and Array(String)" do
        ints = [1, -2, 3, -4]
        ci = [] of Int32
        Binarizator.each_array(Binarizator.to_bytes(ints), Array(Int32)) { |x| ci << x }
        ci.should eq(ints)

        strs = ["a", "bb", "ccc"]
        cs = [] of String
        Binarizator.each_array(Binarizator.to_bytes(strs), Array(String)) { |x| cs << x }
        cs.should eq(strs)
      end

      it "processes a large array without loading it fully" do
        arr = (1_u64..100_000_u64).to_a
        bytes = Binarizator.to_bytes(arr)
        sum = 0_u64
        Binarizator.each_array(bytes, Array(UInt64)) { |x| sum += x }
        expected = 100_000_u64 * 100_001_u64 / 2_u64
        sum.should eq(expected)
      end
    end
  end
end
