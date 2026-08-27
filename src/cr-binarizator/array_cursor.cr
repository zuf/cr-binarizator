module Binarizator
  # Memory-efficient, allocation-minimal streaming iterator over a serialized
  # bare array (`varint(count)` + elements), as produced by `Binarizator.to_bytes`.
  #
  # Iterates element-by-element over an in-memory `Bytes` buffer without
  # allocating the decoded `Array`. For fixed-size value types (e.g. `UInt64`)
  # the per-element cost is a varint decode with zero allocations.
  class ArrayCursor(T)
    include Enumerable(T)

    @ptr : UInt8*
    @end : UInt8*
    @count : Int64
    @remaining : Int64

    def initialize(bytes : Bytes)
      @ptr = bytes.to_unsafe
      @end = @ptr + bytes.size
      count, n = Binarizator.decode_varint(@ptr)
      @ptr += n
      @count = count.to_i64!
      @remaining = @count
    end

    def initialize(ptr : UInt8*, size : Int32)
      @ptr = ptr
      @end = ptr + size
      count, n = Binarizator.decode_varint(@ptr)
      @ptr += n
      @count = count.to_i64!
      @remaining = @count
    end

    getter count : Int64

    def next : T?
      return nil if @remaining <= 0 || @ptr >= @end
      val, n = Binarizator.read_from_ptr(@ptr, T)
      @ptr += n
      @remaining -= 1
      val
    end

    def each(&block : T ->)
      while @remaining > 0 && @ptr < @end
        val, n = Binarizator.read_from_ptr(@ptr, T)
        @ptr += n
        @remaining -= 1
        yield val
      end
    end

    def each_batch(batch_size : Int32 = 256, &block : Array(T) ->)
      scratch = Array(T).new(batch_size)
      while @remaining > 0 && @ptr < @end
        scratch.clear
        limit = @remaining < batch_size.to_i64 ? @remaining.to_i32! : batch_size
        limit.times do
          val, n = Binarizator.read_from_ptr(@ptr, T)
          @ptr += n
          scratch << val
        end
        @remaining -= limit
        yield scratch
      end
    end
  end

  # Iterates a serialized bare array held in memory, element by element.
  def self.each_array(bytes : Bytes, type : Array(T).class, &block : T ->) forall T
    ArrayCursor(T).new(bytes).each { |x| yield x }
  end

  # Iterates a serialized bare array held in memory in reusable batches.
  def self.each_array_batch(bytes : Bytes, type : Array(T).class, batch_size : Int32 = 256, &block : Array(T) ->) forall T
    ArrayCursor(T).new(bytes).each_batch(batch_size) { |b| yield b }
  end

  # Streams a serialized bare array from an `IO` without loading the whole
  # buffer into memory. Reads the count, then decodes elements one by one.
  def self.each_array(io : IO, type : Array(T).class, &block : T ->) forall T
    count = Binarizator.decode_varint(io)
    count.times { yield Binarizator.read_inner(io, T) }
  end

  # Streams a serialized bare array from an `IO` in reusable batches.
  def self.each_array_batch(io : IO, type : Array(T).class, batch_size : Int32 = 256, &block : Array(T) ->) forall T
    count = Binarizator.decode_varint(io)
    scratch = Array(T).new(batch_size)
    remaining = count.to_i64!
    while remaining > 0
      scratch.clear
      limit = remaining < batch_size.to_i64 ? remaining.to_i32! : batch_size
      limit.times { scratch << Binarizator.read_inner(io, T) }
      remaining -= limit
      yield scratch
    end
  end
end
