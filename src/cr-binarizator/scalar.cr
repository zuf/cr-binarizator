module Binarizator
  def self.to_bytes(value : T) : Bytes forall T
    sz = compute_size(value)
    buf = Bytes.new(sz)
    write_to_ptr(buf.to_unsafe, value)
    buf
  end

  def self.from_bytes(bytes : Bytes, type : T.class) : T forall T
    val, _ = read_from_ptr(bytes.to_unsafe, type)
    val
  end
end
