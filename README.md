# cr-binarizator

> [!NOTE]
> Lots of this code was written by AI

Compact binary serialization for Crystal.

The format is tagged and varint-based, like the protobuf wire format. It is optimized for use inside one application: speed, compact size.

## Installation

```yaml
dependencies:
  cr-binarizator:
    github: zuf/cr-binarizator
```

```bash
shards install
```

## Quick Start

```crystal
require "cr-binarizator"

class Person
  include Binarizator::Serializable

  @[Binarizator::Field(id: 1)]
  property name : String

  @[Binarizator::Field(id: 2)]
  property age : Int32

  @[Binarizator::Field(id: 3)]
  property email : String?

  def initialize(@name : String, @age : Int32, @email : String? = nil)
  end
end

person = Person.new("Alice", 30, "alice@example.com")
bytes = person.to_bin          # => Bytes
restored = Person.from_bin(bytes)
restored.name                  # => "Alice"
```

## Fields

`@[Binarizator::Field(id: N)]` sets the field ID used by the wire format. Set IDs explicitly so you can reorder fields without breaking the format.

- If you omit `id`, the field gets the `id` of the previous serialized field + 1. The first serialized field gets 1.
- IDs must be unique. A duplicate fails at compile time.
- `@[Binarizator::Ignore]` and `@[Binarizator::Field(ignore: true)]` exclude a field.

```crystal
@[Binarizator::Ignore]
property cache : Hash(String, String)
```

## Supported Types

| Crystal type | Encoding |
|---|---|
| `Int8`, `Int16`, `Int32`, `Int64` | Varint (zigzag) |
| `UInt8`, `UInt16`, `UInt32`, `UInt64` | Varint |
| `Bool` | Varint (0 or 1) |
| `Float32` / `Float64` | Fixed32 / Fixed64 |
| `String` / `Bytes` | LengthDelimited |
| `Time` | Varint (unix nanoseconds, zigzag) |
| `Enum` | Varint (`UInt8` value) |
| `Array(T)` | LengthDelimited (packed) |
| `Hash(K, V)` | LengthDelimited (key/value pairs) |
| `T \| Nil` | Nilable (no tag when `nil`) |
| `T \| U` | LengthDelimited + 1-byte type index |

`Enum` values must fit `UInt8` (0–255). An `Enum` works as a direct field or union member, but not as an array element or hash key/value.


## API

```crystal
obj.to_bin(io : IO) : Nil
obj.to_bin : Bytes

MyType.from_bin(io : IO) : self
MyType.from_bin(bytes : Bytes) : self
```

Buffer variants `to_bytes` and `from_bytes` are also available on serializable types.

## Scalar common types

Single values, including arrays and hashes, can be serialized without a class:

```crystal
arr = [1_u64, 2_u64, 3_u64, UInt64::MAX]
bytes = Binarizator.to_bytes(arr)
restored = Binarizator.from_bytes(bytes, Array(UInt64))
```

Supported types: all integers, `Float32`/`Float64`, `Bool`, `String`, `Bytes`, `Time`, `Array(T)`, `Hash(K, V)`.

For large arrays, [`ArrayCursor`](src/cr-binarizator/array_cursor.cr) and `each_array` stream elements without allocating the full `Array`.

## License

MIT
