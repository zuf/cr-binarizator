require "./spec_helper"

private class TestNestedStructHolder
  struct Inner
    include Binarizator::Serializable

    @[Binarizator::Field(id: 1)]
    property value : Int32

    @[Binarizator::Field(id: 2)]
    property name : String

    def initialize(@value : Int32, @name : String)
    end
  end

  include Binarizator::Serializable

  @[Binarizator::Field(id: 1)]
  property inner : Inner

  @[Binarizator::Field(id: 2)]
  property label : String

  def initialize(@inner : Inner, @label : String)
  end
end

describe "nested struct declared inside class" do
  it "round-trips via to_bin/from_bin" do
    obj = TestNestedStructHolder.new(TestNestedStructHolder::Inner.new(42, "hi"), "top")
    restored = TestNestedStructHolder.from_bin(obj.to_bin)
    restored.inner.value.should eq(42)
    restored.inner.name.should eq("hi")
    restored.label.should eq("top")
  end

  it "round-trips via to_bytes/from_bytes" do
    obj = TestNestedStructHolder.new(TestNestedStructHolder::Inner.new(7, "x"), "y")
    restored = TestNestedStructHolder.from_bytes(obj.to_bytes)
    restored.inner.value.should eq(7)
    restored.inner.name.should eq("x")
    restored.label.should eq("y")
  end

  it "to_bytes matches to_bin" do
    obj = TestNestedStructHolder.new(TestNestedStructHolder::Inner.new(1, "a"), "b")
    obj.to_bytes.should eq(obj.to_bin)
  end

  it "round-trips the nested struct on its own" do
    inner = TestNestedStructHolder::Inner.new(99, "solo")
    restored = TestNestedStructHolder::Inner.from_bin(inner.to_bin)
    restored.value.should eq(99)
    restored.name.should eq("solo")
  end
end
