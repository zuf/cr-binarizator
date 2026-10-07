module Binarizator
  module Serializable
    macro included
      def self.new(io : IO)
        instance = allocate
        instance.__bin_initialize(io)
        instance
      end

      def __bin_initialize(io : IO)
        {% verbatim do %}
          {% begin %}
          {% fields = {} of Nil => Nil %}
          {% next_id = 1 %}
          {% for ivar in @type.instance_vars %}
            {% ann = ivar.annotation(Binarizator::Field) %}
            {% ign = (ann && ann[:ignore]) || ivar.annotation(Binarizator::Ignore) %}
            {% unless ign %}
              {% id = ann && ann[:id] %}
              {% unless id %}
                {% id = next_id %}
              {% end %}
              {% next_id = id + 1 %}
              {% fields[ivar.id] = {id: id, type: ivar.type} %}
            {% end %}
          {% end %}

          {% for ivar in @type.instance_vars %}
            {% ivar_type = ivar.type %}
            {% if ivar_type.type_vars.size == 2 && ivar_type.name.split("(")[0] == "Hash" %}
              {% k = ivar_type.type_vars[0] %}
              {% v = ivar_type.type_vars[1] %}
              @{{ivar.id}} = {} of {{k}} => {{v}}
            {% elsif ivar_type.type_vars.size > 0 && ivar_type.name.split("(")[0] == "Array" %}
              {% inner = ivar_type.type_vars[0] %}
              @{{ivar.id}} = [] of {{inner}}
            {% elsif ivar_type == Int32 %}@{{ivar.id}} = 0
            {% elsif ivar_type == Int64 %}@{{ivar.id}} = 0_i64
            {% elsif ivar_type == Int16 %}@{{ivar.id}} = 0_i16
            {% elsif ivar_type == Int8 %}@{{ivar.id}} = 0_i8
            {% elsif ivar_type == UInt32 %}@{{ivar.id}} = 0_u32
            {% elsif ivar_type == UInt64 %}@{{ivar.id}} = 0_u64
            {% elsif ivar_type == UInt16 %}@{{ivar.id}} = 0_u16
            {% elsif ivar_type == UInt8 %}@{{ivar.id}} = 0_u8
            {% elsif ivar_type == Float32 %}@{{ivar.id}} = 0.0_f32
            {% elsif ivar_type == Float64 %}@{{ivar.id}} = 0.0
            {% elsif ivar_type == Bool %}@{{ivar.id}} = false
            {% elsif ivar_type == String %}@{{ivar.id}} = String.new
            {% elsif ivar_type == Bytes || ivar_type == Slice(UInt8) %}@{{ivar.id}} = Bytes.new(0)
            {% elsif ivar_type == Time || ivar_type < Time %}@{{ivar.id}} = Time.unix(0)
            {% elsif ivar_type < Enum %}@{{ivar.id}} = {{ivar_type}}.new(0)
            {% elsif ivar_type.union? %}
              {% has_nil = false %}{% for t in ivar_type.union_types %}{% if t == Nil %}{% has_nil = true %}{% end %}{% end %}
              @{{ivar.id}} = {% if has_nil %}nil{% else %}0{% end %}
            {% elsif ivar_type < Binarizator::Serializable %}@{{ivar.id}} = {{ivar_type}}.allocate
            {% else %}{% raise "Binarizator: unsupported default for #{ivar_type}" %}
            {% end %}
          {% end %}

          while tag = Binarizator.read_tag(io)
            field_id, wire_type = tag
            case field_id
            {% for name, value in fields %}
            when {{value[:id]}}
              {% ivar_type = value[:type] %}
              {% if ivar_type.union? %}
                {% non_nil = [] of Nil %}{% for t in ivar_type.union_types %}{% unless t == Nil %}{% non_nil << t %}{% end %}{% end %}
                {% if non_nil.size > 1 %}
                  __len = Binarizator.decode_varint(io)
                  __slice = Bytes.new(__len)
                  io.read_fully(__slice)
                  __inner = IO::Memory.new(__slice)
                  __disc = __inner.read_byte || raise "missing discriminator"
                  case __disc
                  {% for t, idx in non_nil %}
                  when {{idx}}_u8
                    {% if t == Int32 %}@{{name}} = Binarizator.decode_signed_varint(__inner).to_i32!
                    {% elsif t == Int64 %}@{{name}} = Binarizator.decode_signed_varint(__inner)
                    {% elsif t == Int16 %}@{{name}} = Binarizator.decode_signed_varint(__inner).to_i16!
                    {% elsif t == Int8 %}@{{name}} = Binarizator.decode_signed_varint(__inner).to_i8!
                    {% elsif t == UInt32 %}@{{name}} = Binarizator.decode_varint(__inner).to_u32!
                    {% elsif t == UInt64 %}@{{name}} = Binarizator.decode_varint(__inner)
                    {% elsif t == UInt16 %}@{{name}} = Binarizator.decode_varint(__inner).to_u16!
                    {% elsif t == UInt8 %}@{{name}} = Binarizator.decode_varint(__inner).to_u8!
                    {% elsif t == Float32 %}@{{name}} = __inner.read_bytes(Float32, IO::ByteFormat::LittleEndian)
                    {% elsif t == Float64 %}@{{name}} = __inner.read_bytes(Float64, IO::ByteFormat::LittleEndian)
                    {% elsif t == Bool %}@{{name}} = Binarizator.decode_varint(__inner) != 0
                    {% elsif t == String %}
                      begin
                        __len2 = Binarizator.decode_varint(__inner)
                    @{{name}} = Binarizator.read_utf8_string(__inner, __len2)
                      end
                    {% elsif t == Bytes || t == Slice(UInt8) %}
                      begin
                        __len2 = Binarizator.decode_varint(__inner)
                        __slice2 = Bytes.new(__len2)
                        __inner.read_fully(__slice2)
                        @{{name}} = __slice2
                      end
                    {% elsif t == Time || t < Time %}@{{name}} = Time.unix_ns(Binarizator.decode_signed_varint(__inner))
                    {% elsif t < Enum %}@{{name}} = {{t}}.new(Binarizator.decode_varint(__inner).to_u8!)
                    {% elsif t < Binarizator::Serializable %}
                      begin
                        __len2 = Binarizator.decode_varint(__inner)
                        __slice2 = Bytes.new(__len2)
                        __inner.read_fully(__slice2)
                        @{{name}} = {{t}}.from_bin(__slice2)
                      end
                    {% else %}
                      {% raise "Binarizator: unsupported union type\n" +
                               "  while:              deserialization (from_bin)\n" +
                               "  in type:            #{@type.name}\n" +
                               "  field:              #{name} (id: #{value[:id]})\n" +
                               "  declared as:        #{ivar_type}\n" +
                               "  unsupported member: #{t}\n" +
                               "  supported union member types: Int8..UInt64, Float32/Float64, Bool, String, Bytes, Time, Enum, Binarizator::Serializable" %}
                    {% end %}
                  {% end %}
                  else
                    raise "unknown discriminator: #{__disc}"
                  end
                {% else %}
                  {% t = non_nil[0] %}
                  {% if t == Int32 %}@{{name}} = Binarizator.decode_signed_varint(io).to_i32!
                  {% elsif t == Int64 %}@{{name}} = Binarizator.decode_signed_varint(io)
                  {% elsif t == Int16 %}@{{name}} = Binarizator.decode_signed_varint(io).to_i16!
                  {% elsif t == Int8 %}@{{name}} = Binarizator.decode_signed_varint(io).to_i8!
                  {% elsif t == UInt32 %}@{{name}} = Binarizator.decode_varint(io).to_u32!
                  {% elsif t == UInt64 %}@{{name}} = Binarizator.decode_varint(io)
                  {% elsif t == UInt16 %}@{{name}} = Binarizator.decode_varint(io).to_u16!
                  {% elsif t == UInt8 %}@{{name}} = Binarizator.decode_varint(io).to_u8!
                  {% elsif t == Float32 %}@{{name}} = io.read_bytes(Float32, IO::ByteFormat::LittleEndian)
                  {% elsif t == Float64 %}@{{name}} = io.read_bytes(Float64, IO::ByteFormat::LittleEndian)
                  {% elsif t == Bool %}@{{name}} = Binarizator.decode_varint(io) != 0
                  {% elsif t == String %}
                    begin
                      __len2 = Binarizator.decode_varint(io)
                  @{{name}} = Binarizator.read_utf8_string(io, __len2)
                    end
                  {% elsif t == Bytes || t == Slice(UInt8) %}
                    begin
                      __len2 = Binarizator.decode_varint(io)
                      __slice2 = Bytes.new(__len2)
                      io.read_fully(__slice2)
                      @{{name}} = __slice2
                    end
                  {% elsif t == Time || t < Time %}@{{name}} = Time.unix_ns(Binarizator.decode_signed_varint(io))
                  {% elsif t < Enum %}@{{name}} = {{t}}.new(Binarizator.decode_varint(io).to_u8!)
                  {% elsif t < Binarizator::Serializable %}
                    begin
                      __len2 = Binarizator.decode_varint(io)
                      __slice2 = Bytes.new(__len2)
                      io.read_fully(__slice2)
                      @{{name}} = {{t}}.from_bin(__slice2)
                    end
                  {% else %}
                    {% raise "Binarizator: unsupported union type\n" +
                             "  while:              deserialization (from_bin)\n" +
                             "  in type:            #{@type.name}\n" +
                             "  field:              #{name} (id: #{value[:id]})\n" +
                             "  declared as:        #{ivar_type}\n" +
                             "  unsupported member: #{t}\n" +
                             "  supported union member types: Int8..UInt64, Float32/Float64, Bool, String, Bytes, Time, Enum, Binarizator::Serializable" %}
                  {% end %}
                {% end %}
              {% elsif ivar_type.type_vars.size == 2 && ivar_type.name.split("(")[0] == "Hash" %}
                {% k = ivar_type.type_vars[0] %}
                {% v = ivar_type.type_vars[1] %}
                __len = Binarizator.decode_varint(io)
                __slice = Bytes.new(__len)
                io.read_fully(__slice)
                __inner = IO::Memory.new(__slice)
                while __inner.pos < __inner.size
                  __k = {% if k.union? %}
                    {% non_nil_k = [] of Nil %}{% for t in k.union_types %}{% unless t == Nil %}{% non_nil_k << t %}{% end %}{% end %}
                    {% if non_nil_k.size == 1 %}
                      (__inner.read_byte == 0_u8) ? nil : Binarizator.read_inner(__inner, {{non_nil_k[0]}})
                    {% else %}
                      (case __inner.read_byte
                      {% for t, idx in non_nil_k %}
                      when {{idx}}_u8; Binarizator.read_inner(__inner, {{t}})
                      {% end %}
                      else; raise "unknown discriminator"; end)
                    {% end %}
                  {% else %}
                    Binarizator.read_inner(__inner, {{k}})
                  {% end %}
                  __v = {% if v.union? %}
                    {% non_nil_v = [] of Nil %}{% for t in v.union_types %}{% unless t == Nil %}{% non_nil_v << t %}{% end %}{% end %}
                    {% if non_nil_v.size == 1 %}
                      (__inner.read_byte == 0_u8) ? nil : Binarizator.read_inner(__inner, {{non_nil_v[0]}})
                    {% else %}
                      (case __inner.read_byte
                      {% for t, idx in non_nil_v %}
                      when {{idx}}_u8; Binarizator.read_inner(__inner, {{t}})
                      {% end %}
                      else; raise "unknown discriminator"; end)
                    {% end %}
                  {% else %}
                    Binarizator.read_inner(__inner, {{v}})
                  {% end %}
                  @{{name}}[__k] = __v
                end
              {% elsif ivar_type.type_vars.size > 0 && ivar_type.name.split("(")[0] == "Array" %}
                {% inner = ivar_type.type_vars[0] %}
                __len2 = Binarizator.decode_varint(io)
                __slice2 = Bytes.new(__len2)
                io.read_fully(__slice2)
                __inner2 = IO::Memory.new(__slice2)
                {% if inner.union? %}
                  {% non_nil = [] of Nil %}{% for t in inner.union_types %}{% unless t == Nil %}{% non_nil << t %}{% end %}{% end %}
                  while __inner2.pos < __inner2.size
                    __disc = __inner2.read_byte || raise "missing discriminator"
                    {% if non_nil.size == 1 %}
                      @{{name}} << (__disc == 0_u8 ? nil : Binarizator.read_inner(__inner2, {{non_nil[0]}}))
                    {% else %}
                      case __disc
                      {% for t, idx in non_nil %}
                      when {{idx}}_u8; @{{name}} << Binarizator.read_inner(__inner2, {{t}})
                      {% end %}
                      else; raise "unknown discriminator"; end
                    {% end %}
                  end
                {% else %}
                  @{{name}} = Binarizator.read_inner(__inner2, {{ivar_type}})
                {% end %}
              {% else %}
                {% if ivar_type == Int32 %}@{{name}} = Binarizator.decode_signed_varint(io).to_i32!
                {% elsif ivar_type == Int64 %}@{{name}} = Binarizator.decode_signed_varint(io)
                {% elsif ivar_type == Int16 %}@{{name}} = Binarizator.decode_signed_varint(io).to_i16!
                {% elsif ivar_type == Int8 %}@{{name}} = Binarizator.decode_signed_varint(io).to_i8!
                {% elsif ivar_type == UInt32 %}@{{name}} = Binarizator.decode_varint(io).to_u32!
                {% elsif ivar_type == UInt64 %}@{{name}} = Binarizator.decode_varint(io)
                {% elsif ivar_type == UInt16 %}@{{name}} = Binarizator.decode_varint(io).to_u16!
                {% elsif ivar_type == UInt8 %}@{{name}} = Binarizator.decode_varint(io).to_u8!
                {% elsif ivar_type == Float32 %}@{{name}} = io.read_bytes(Float32, IO::ByteFormat::LittleEndian)
                {% elsif ivar_type == Float64 %}@{{name}} = io.read_bytes(Float64, IO::ByteFormat::LittleEndian)
                {% elsif ivar_type == Bool %}@{{name}} = Binarizator.decode_varint(io) != 0
                {% elsif ivar_type == String %}
                  begin
                    __len2 = Binarizator.decode_varint(io)
                  @{{name}} = Binarizator.read_utf8_string(io, __len2)
                  end
                {% elsif ivar_type == Bytes || ivar_type == Slice(UInt8) %}
                  begin
                    __len2 = Binarizator.decode_varint(io)
                    __slice2 = Bytes.new(__len2)
                    io.read_fully(__slice2)
                    @{{name}} = __slice2
                  end
                {% elsif ivar_type == Time || ivar_type < Time %}@{{name}} = Time.unix_ns(Binarizator.decode_signed_varint(io))
                {% elsif ivar_type < Enum %}@{{name}} = {{ivar_type}}.new(Binarizator.decode_varint(io).to_u8!)
                {% elsif ivar_type < Binarizator::Serializable %}
                  begin
                    __len2 = Binarizator.decode_varint(io)
                    __slice2 = Bytes.new(__len2)
                    io.read_fully(__slice2)
                    @{{name}} = {{ivar_type}}.from_bin(__slice2)
                  end
                {% else %}{% raise "Binarizator: unsupported simple type #{ivar_type}" %}
                {% end %}
              {% end %}
            {% end %}
            else
              raise "Binarizator: unknown field id #{field_id}"
            end
          end
          {% end %}
        {% end %}
      end

      def to_bin(io : IO) : Nil
        {% verbatim do %}
          {% begin %}
          {% fields = {} of Nil => Nil %}
          {% next_id = 1 %}
          {% for ivar in @type.instance_vars %}
            {% ann = ivar.annotation(Binarizator::Field) %}
            {% ign = (ann && ann[:ignore]) || ivar.annotation(Binarizator::Ignore) %}
            {% unless ign %}
              {% id = ann && ann[:id] %}
              {% unless id %}
                {% id = next_id %}
              {% end %}
              {% next_id = id + 1 %}
              {% fields[ivar.id] = {id: id, type: ivar.type} %}
            {% end %}
          {% end %}

          {% for name, value in fields %}
            {% ivar_type = value[:type] %}
            {% if ivar_type.union? %}
              {% non_nil = [] of Nil %}{% for t in ivar_type.union_types %}{% unless t == Nil %}{% non_nil << t %}{% end %}{% end %}
              {% if non_nil.size == 1 %}
                if (__v = @{{name}}).nil?
                else
                  Binarizator.write_tag(io, {{value[:id]}},
                    {% if non_nil[0] == Int32 || non_nil[0] == Int64 || non_nil[0] == Int8 || non_nil[0] == Int16 || non_nil[0] == UInt32 || non_nil[0] == UInt64 || non_nil[0] == UInt8 || non_nil[0] == UInt16 || non_nil[0] == Bool || non_nil[0] == Time || non_nil[0] < Enum %}
                      Binarizator::WireType::Varint
                    {% elsif non_nil[0] == Float64 %}
                      Binarizator::WireType::Fixed64
                    {% elsif non_nil[0] == Float32 %}
                      Binarizator::WireType::Fixed32
                    {% else %}
                      Binarizator::WireType::LengthDelimited
                    {% end %}
                  )
                  {% if non_nil[0] == Int32 || non_nil[0] == Int8 || non_nil[0] == Int16 %}
                    Binarizator.encode_signed_varint(io, __v.to_i64!)
                  {% elsif non_nil[0] == Int64 %}
                    Binarizator.encode_signed_varint(io, __v)
                  {% elsif non_nil[0] == UInt32 || non_nil[0] == UInt8 || non_nil[0] == UInt16 %}
                    Binarizator.encode_varint(io, __v.to_u64!)
                  {% elsif non_nil[0] == UInt64 %}
                    Binarizator.encode_varint(io, __v)
                  {% elsif non_nil[0] == Float32 %}
                    io.write_bytes(__v, IO::ByteFormat::LittleEndian)
                  {% elsif non_nil[0] == Float64 %}
                    io.write_bytes(__v, IO::ByteFormat::LittleEndian)
                  {% elsif non_nil[0] == Bool %}
                    Binarizator.encode_varint(io, __v ? 1_u64 : 0_u64)
                  {% elsif non_nil[0] == String %}
                    Binarizator.encode_varint(io, __v.bytesize.to_u64!)
                    io.write(__v.to_slice)
                  {% elsif non_nil[0] == Bytes || non_nil[0] == Slice(UInt8) %}
                    Binarizator.encode_varint(io, __v.size.to_u64!)
                    io.write(__v)
                  {% elsif non_nil[0] == Time || non_nil[0] < Time %}
                    Binarizator.encode_signed_varint(io, __v.to_unix_ns.to_i64!)
                  {% elsif non_nil[0] < Enum %}
                    Binarizator.encode_varint(io, __v.value.to_u64!)
                  {% elsif non_nil[0] < Binarizator::Serializable %}
                    begin
                      __buf = IO::Memory.new
                      __v.to_bin(__buf)
                      Binarizator.encode_varint(io, __buf.size.to_u64!)
                      io.write(__buf.to_slice)
                    end
                  {% else %}
                    {% raise "Binarizator: unsupported union type\n" +
                             "  while:              serialization (to_bin)\n" +
                             "  in type:            #{@type.name}\n" +
                             "  field:              #{name} (id: #{value[:id]})\n" +
                             "  declared as:        #{ivar_type}\n" +
                             "  unsupported member: #{non_nil[0]}\n" +
                             "  supported union member types: Int8..UInt64, Float32/Float64, Bool, String, Bytes, Time, Enum, Binarizator::Serializable" %}
                  {% end %}
                end
              {% elsif non_nil.size > 1 %}
                __buf = IO::Memory.new
                {% for t, idx in non_nil %}
                if (__v = @{{name}}).is_a?({{t}})
                  __buf.write_byte({{idx}}_u8)
                  {% if t == Int32 || t == Int8 || t == Int16 %}
                    Binarizator.encode_signed_varint(__buf, __v.to_i64!)
                  {% elsif t == Int64 %}
                    Binarizator.encode_signed_varint(__buf, __v)
                  {% elsif t == UInt32 || t == UInt8 || t == UInt16 %}
                    Binarizator.encode_varint(__buf, __v.to_u64!)
                  {% elsif t == UInt64 %}
                    Binarizator.encode_varint(__buf, __v)
                  {% elsif t == Float32 %}
                    __buf.write_bytes(__v, IO::ByteFormat::LittleEndian)
                  {% elsif t == Float64 %}
                    __buf.write_bytes(__v, IO::ByteFormat::LittleEndian)
                  {% elsif t == Bool %}
                    Binarizator.encode_varint(__buf, __v ? 1_u64 : 0_u64)
                  {% elsif t == String %}
                    Binarizator.encode_varint(__buf, __v.bytesize.to_u64!)
                    __buf.write(__v.to_slice)
                  {% elsif t == Bytes || t == Slice(UInt8) %}
                    Binarizator.encode_varint(__buf, __v.size.to_u64!)
                    __buf.write(__v)
                  {% elsif t == Time || t < Time %}
                    Binarizator.encode_signed_varint(__buf, __v.to_unix_ns.to_i64!)
                  {% elsif t < Enum %}
                    Binarizator.encode_varint(__buf, __v.value.to_u64!)
                  {% elsif t < Binarizator::Serializable %}
                    begin
                      __buf2 = IO::Memory.new
                      __v.to_bin(__buf2)
                      Binarizator.encode_varint(__buf, __buf2.size.to_u64!)
                      __buf.write(__buf2.to_slice)
                    end
                  {% else %}
                    {% raise "Binarizator: unsupported union type\n" +
                             "  while:              serialization (to_bin)\n" +
                             "  in type:            #{@type.name}\n" +
                             "  field:              #{name} (id: #{value[:id]})\n" +
                             "  declared as:        #{ivar_type}\n" +
                             "  unsupported member: #{t}\n" +
                             "  supported union member types: Int8..UInt64, Float32/Float64, Bool, String, Bytes, Time, Enum, Binarizator::Serializable" %}
                  {% end %}
                end
                {% end %}
                if __buf.size > 0
                  Binarizator.write_tag(io, {{value[:id]}}, Binarizator::WireType::LengthDelimited)
                  Binarizator.encode_varint(io, __buf.size.to_u64!)
                  io.write(__buf.to_slice)
                end
              {% end %}
            {% elsif ivar_type.type_vars.size == 2 && ivar_type.name.split("(")[0] == "Hash" %}
              {% k = ivar_type.type_vars[0] %}
              {% v = ivar_type.type_vars[1] %}
              __buf = IO::Memory.new
              @{{name}}.each do |__k, __v|
                {% if k.union? %}
                  {% non_nil_k = [] of Nil %}{% for t in k.union_types %}{% unless t == Nil %}{% non_nil_k << t %}{% end %}{% end %}
                  {% if non_nil_k.size == 1 %}
                    if __k.nil?
                      __buf.write_byte(0_u8)
                    else
                      __buf.write_byte(1_u8)
                      Binarizator.write_inner(__buf, __k.as({{non_nil_k[0]}}))
                    end
                  {% else %}
                    {% for t, idx in non_nil_k %}
                    if __k.is_a?({{t}})
                      __buf.write_byte({{idx}}_u8)
                      Binarizator.write_inner(__buf, __k.as({{t}}))
                    end
                    {% end %}
                  {% end %}
                {% else %}
                  Binarizator.write_inner(__buf, __k)
                {% end %}
                {% if v.union? %}
                  {% non_nil_v = [] of Nil %}{% for t in v.union_types %}{% unless t == Nil %}{% non_nil_v << t %}{% end %}{% end %}
                  {% if non_nil_v.size == 1 %}
                    if (__v_val = __v).nil?
                      __buf.write_byte(0_u8)
                    else
                      __buf.write_byte(1_u8)
                      Binarizator.write_inner(__buf, __v_val.as({{non_nil_v[0]}}))
                    end
                  {% else %}
                    {% for t, idx in non_nil_v %}
                    if __v.is_a?({{t}})
                      __buf.write_byte({{idx}}_u8)
                      Binarizator.write_inner(__buf, __v.as({{t}}))
                    end
                    {% end %}
                  {% end %}
                {% else %}
                  Binarizator.write_inner(__buf, __v)
                {% end %}
              end
              Binarizator.write_tag(io, {{value[:id]}}, Binarizator::WireType::LengthDelimited)
              Binarizator.encode_varint(io, __buf.size.to_u64!)
              io.write(__buf.to_slice)
            {% elsif ivar_type.type_vars.size > 0 && ivar_type.name.split("(")[0] == "Array" %}
              {% inner = ivar_type.type_vars[0] %}
              {% if inner.union? %}
                __buf = IO::Memory.new
                {% non_nil = [] of Nil %}{% for t in inner.union_types %}{% unless t == Nil %}{% non_nil << t %}{% end %}{% end %}
                @{{name}}.each do |__elem|
                  {% if non_nil.size == 1 %}
                    if __elem.nil?
                      __buf.write_byte(0_u8)
                    else
                      __buf.write_byte(1_u8)
                      Binarizator.write_inner(__buf, __elem.as({{non_nil[0]}}))
                    end
                  {% else %}
                    {% for t, idx in non_nil %}
                    if __elem.is_a?({{t}})
                      __buf.write_byte({{idx}}_u8)
                      Binarizator.write_inner(__buf, __elem.as({{t}}))
                    end
                    {% end %}
                  {% end %}
                end
                Binarizator.write_tag(io, {{value[:id]}}, Binarizator::WireType::LengthDelimited)
                Binarizator.encode_varint(io, __buf.size.to_u64!)
                io.write(__buf.to_slice)
              {% else %}
                __buf = IO::Memory.new
                Binarizator.write_inner(__buf, @{{name}})
                Binarizator.write_tag(io, {{value[:id]}}, Binarizator::WireType::LengthDelimited)
                Binarizator.encode_varint(io, __buf.size.to_u64!)
                io.write(__buf.to_slice)
              {% end %}
            {% else %}
              Binarizator.write_tag(io, {{value[:id]}},
                {% if ivar_type == Int32 || ivar_type == Int64 || ivar_type == Int8 || ivar_type == Int16 || ivar_type == UInt32 || ivar_type == UInt64 || ivar_type == UInt8 || ivar_type == UInt16 || ivar_type == Bool || ivar_type == Time || ivar_type < Enum %}
                  Binarizator::WireType::Varint
                {% elsif ivar_type == Float64 %}
                  Binarizator::WireType::Fixed64
                {% elsif ivar_type == Float32 %}
                  Binarizator::WireType::Fixed32
                {% else %}
                  Binarizator::WireType::LengthDelimited
                {% end %}
              )
              {% if ivar_type == Int32 || ivar_type == Int8 || ivar_type == Int16 %}
                Binarizator.encode_signed_varint(io, @{{name}}.to_i64!)
              {% elsif ivar_type == Int64 %}
                Binarizator.encode_signed_varint(io, @{{name}})
              {% elsif ivar_type == UInt32 || ivar_type == UInt8 || ivar_type == UInt16 %}
                Binarizator.encode_varint(io, @{{name}}.to_u64!)
              {% elsif ivar_type == UInt64 %}
                Binarizator.encode_varint(io, @{{name}})
              {% elsif ivar_type == Float32 %}
                io.write_bytes(@{{name}}, IO::ByteFormat::LittleEndian)
              {% elsif ivar_type == Float64 %}
                io.write_bytes(@{{name}}, IO::ByteFormat::LittleEndian)
              {% elsif ivar_type == Bool %}
                Binarizator.encode_varint(io, @{{name}} ? 1_u64 : 0_u64)
              {% elsif ivar_type == String %}
                Binarizator.encode_varint(io, @{{name}}.bytesize.to_u64!)
                io.write(@{{name}}.to_slice)
              {% elsif ivar_type == Bytes || ivar_type == Slice(UInt8) %}
                Binarizator.encode_varint(io, @{{name}}.size.to_u64!)
                io.write(@{{name}})
              {% elsif ivar_type == Time || ivar_type < Time %}
                Binarizator.encode_signed_varint(io, @{{name}}.to_unix_ns.to_i64!)
              {% elsif ivar_type < Enum %}
                Binarizator.encode_varint(io, @{{name}}.value.to_u64!)
              {% elsif ivar_type < Binarizator::Serializable %}
                begin
                  __buf = IO::Memory.new
                  @{{name}}.to_bin(__buf)
                  Binarizator.encode_varint(io, __buf.size.to_u64!)
                  io.write(__buf.to_slice)
                end
              {% else %}
                {% raise "Binarizator: unsupported to_bin type #{ivar_type}" %}
              {% end %}
            {% end %}
          {% end %}
          {% end %}
        {% end %}
      end

      def __bin_compute_serialized_size : Int32
        {% verbatim do %}
          {% begin %}
          {% fields = {} of Nil => Nil %}
          {% next_id = 1 %}
          {% for ivar in @type.instance_vars %}
            {% ann = ivar.annotation(Binarizator::Field) %}
            {% ign = (ann && ann[:ignore]) || ivar.annotation(Binarizator::Ignore) %}
            {% unless ign %}
              {% id = ann && ann[:id] %}
              {% unless id %}
                {% id = next_id %}
              {% end %}
              {% next_id = id + 1 %}
              {% fields[ivar.id] = {id: id, type: ivar.type} %}
            {% end %}
          {% end %}

          sz = 0
          {% for name, value in fields %}
            {% ivar_type = value[:type] %}
            {% if ivar_type.union? %}
              {% non_nil_u = [] of Nil %}{% for t in ivar_type.union_types %}{% unless t == Nil %}{% non_nil_u << t %}{% end %}{% end %}
              if (__v = @{{name}}).nil?
              else
                {% non_nil_t = non_nil_u[0] %}
                {% is_hash = non_nil_t.type_vars.size == 2 && non_nil_t.name.split("(")[0] == "Hash" %}
                {% is_array = non_nil_t.type_vars.size > 0 && non_nil_t.name.split("(")[0] == "Array" %}
                {% if is_hash %}
                  sz += Binarizator.hash_field_size({{value[:id]}}, __v.as({{non_nil_t}}))
                {% elsif is_array %}
                  sz += Binarizator.collection_field_size({{value[:id]}}, __v.as({{non_nil_t}}))
                {% else %}
                  sz += Binarizator.compute_tag_size({{value[:id]}},
                    {% if non_nil_t == Int32 || non_nil_t == Int64 || non_nil_t == Int8 || non_nil_t == Int16 || non_nil_t == UInt32 || non_nil_t == UInt64 || non_nil_t == UInt8 || non_nil_t == UInt16 || non_nil_t == Bool || non_nil_t == Time || non_nil_t < Enum %}
                      Binarizator::WireType::Varint
                    {% elsif non_nil_t == Float64 %}
                      Binarizator::WireType::Fixed64
                    {% elsif non_nil_t == Float32 %}
                      Binarizator::WireType::Fixed32
                    {% else %}
                      Binarizator::WireType::LengthDelimited
                    {% end %}
                  )
                  sz += Binarizator.compute_size(__v.as({{non_nil_t}}))
                {% end %}
              end
            {% else %}
              {% is_hash = ivar_type.type_vars.size == 2 && ivar_type.name.split("(")[0] == "Hash" %}
              {% is_array = ivar_type.type_vars.size > 0 && ivar_type.name.split("(")[0] == "Array" %}
              {% if is_hash %}
                sz += Binarizator.hash_field_size({{value[:id]}}, @{{name}})
              {% elsif is_array %}
                sz += Binarizator.collection_field_size({{value[:id]}}, @{{name}})
              {% else %}
                sz += Binarizator.compute_tag_size({{value[:id]}},
                  {% if ivar_type == Int32 || ivar_type == Int64 || ivar_type == Int8 || ivar_type == Int16 || ivar_type == UInt32 || ivar_type == UInt64 || ivar_type == UInt8 || ivar_type == UInt16 || ivar_type == Bool || ivar_type == Time || ivar_type < Enum %}
                    Binarizator::WireType::Varint
                  {% elsif ivar_type == Float64 %}
                    Binarizator::WireType::Fixed64
                  {% elsif ivar_type == Float32 %}
                    Binarizator::WireType::Fixed32
                  {% else %}
                    Binarizator::WireType::LengthDelimited
                  {% end %}
                )
                sz += Binarizator.compute_size(@{{name}})
              {% end %}
            {% end %}
          {% end %}
          sz
          {% end %}
        {% end %}
      end

      def __bin_write_to_bytes(buf : UInt8*) : Int32
        {% verbatim do %}
          {% begin %}
          {% fields = {} of Nil => Nil %}
          {% next_id = 1 %}
          {% for ivar in @type.instance_vars %}
            {% ann = ivar.annotation(Binarizator::Field) %}
            {% ign = (ann && ann[:ignore]) || ivar.annotation(Binarizator::Ignore) %}
            {% unless ign %}
              {% id = ann && ann[:id] %}
              {% unless id %}
                {% id = next_id %}
              {% end %}
              {% next_id = id + 1 %}
              {% fields[ivar.id] = {id: id, type: ivar.type} %}
            {% end %}
          {% end %}

          ptr = buf
          {% for name, value in fields %}
            {% ivar_type = value[:type] %}
            {% if ivar_type.union? %}
              {% non_nil_u = [] of Nil %}{% for t in ivar_type.union_types %}{% unless t == Nil %}{% non_nil_u << t %}{% end %}{% end %}
              {% if non_nil_u.size > 1 %}
                {% for t, idx in non_nil_u %}
                if (__v = @{{name}}).is_a?({{t}})
                  __inner_sz = Binarizator.compute_size(__v.as({{t}})) + 1
                  ptr += Binarizator.write_tag(ptr, {{value[:id]}}, Binarizator::WireType::LengthDelimited)
                  ptr += Binarizator.encode_varint(ptr, __inner_sz.to_u64!)
                  ptr[0] = {{idx}}_u8; ptr += 1
                  ptr += Binarizator.write_to_ptr(ptr, __v.as({{t}}))
                end
                {% end %}
              {% else %}
                if (__v = @{{name}}).nil?
                else
                  {% non_nil_t = non_nil_u[0] %}
                  {% is_hash = non_nil_t.type_vars.size == 2 && non_nil_t.name.split("(")[0] == "Hash" %}
                  {% is_array = non_nil_t.type_vars.size > 0 && non_nil_t.name.split("(")[0] == "Array" %}
                  {% if is_hash %}
                    ptr += Binarizator.write_hash_field(ptr, {{value[:id]}}, __v.as({{non_nil_t}}))
                  {% elsif is_array %}
                    ptr += Binarizator.write_collection_field(ptr, {{value[:id]}}, __v.as({{non_nil_t}}))
                  {% else %}
                    ptr += Binarizator.write_tag(ptr, {{value[:id]}},
                      {% if non_nil_t == Int32 || non_nil_t == Int64 || non_nil_t == Int8 || non_nil_t == Int16 || non_nil_t == UInt32 || non_nil_t == UInt64 || non_nil_t == UInt8 || non_nil_t == UInt16 || non_nil_t == Bool || non_nil_t == Time || non_nil_t < Enum %}
                        Binarizator::WireType::Varint
                      {% elsif non_nil_t == Float64 %}
                        Binarizator::WireType::Fixed64
                      {% elsif non_nil_t == Float32 %}
                        Binarizator::WireType::Fixed32
                      {% else %}
                        Binarizator::WireType::LengthDelimited
                      {% end %}
                    )
                    ptr += Binarizator.write_to_ptr(ptr, __v.as({{non_nil_t}}))
                  {% end %}
                end
              {% end %}
            {% else %}
              {% is_hash = ivar_type.type_vars.size == 2 && ivar_type.name.split("(")[0] == "Hash" %}
              {% is_array = ivar_type.type_vars.size > 0 && ivar_type.name.split("(")[0] == "Array" %}
              {% if is_hash %}
                ptr += Binarizator.write_hash_field(ptr, {{value[:id]}}, @{{name}})
              {% elsif is_array %}
                ptr += Binarizator.write_collection_field(ptr, {{value[:id]}}, @{{name}})
              {% else %}
                ptr += Binarizator.write_tag(ptr, {{value[:id]}},
                  {% if ivar_type == Int32 || ivar_type == Int64 || ivar_type == Int8 || ivar_type == Int16 || ivar_type == UInt32 || ivar_type == UInt64 || ivar_type == UInt8 || ivar_type == UInt16 || ivar_type == Bool || ivar_type == Time || ivar_type < Enum %}
                    Binarizator::WireType::Varint
                  {% elsif ivar_type == Float64 %}
                    Binarizator::WireType::Fixed64
                  {% elsif ivar_type == Float32 %}
                    Binarizator::WireType::Fixed32
                  {% else %}
                    Binarizator::WireType::LengthDelimited
                  {% end %}
                )
                ptr += Binarizator.write_to_ptr(ptr, @{{name}})
              {% end %}
            {% end %}
          {% end %}
          (ptr - buf).to_i32!
          {% end %}
        {% end %}
      end

      def to_bin : Bytes
        io = IO::Memory.new
        to_bin(io)
        io.to_slice
      end

      def to_bytes : Bytes
        sz = __bin_compute_serialized_size
        buf = Bytes.new(sz)
        __bin_write_to_bytes(buf.to_unsafe)
        buf
      end

      def self.from_bin(io : IO) : self
        new(io)
      end

      def self.from_bin(bytes : Bytes) : self
        from_bin(IO::Memory.new(bytes))
      end

      def self.from_bytes(bytes : Bytes) : self
        {% if @type.is_a?(StructType) %}
          from_bin(bytes)
        {% else %}
          obj = allocate
          obj.__bin_deserialize_from_ptr(bytes.to_unsafe, bytes.to_unsafe + bytes.size)
          obj
        {% end %}
      end

      def __bin_deserialize_from_ptr(ptr : UInt8*, end_ptr : UInt8*)
        {% verbatim do %}
          {% begin %}
          {% fields = {} of Nil => Nil %}
          {% next_id = 1 %}
          {% for ivar in @type.instance_vars %}
            {% ann = ivar.annotation(Binarizator::Field) %}
            {% ign = (ann && ann[:ignore]) || ivar.annotation(Binarizator::Ignore) %}
            {% unless ign %}
              {% id = ann && ann[:id] %}
              {% unless id %}
                {% id = next_id %}
              {% end %}
              {% next_id = id + 1 %}
              {% fields[ivar.id] = {id: id, type: ivar.type} %}
            {% end %}
          {% end %}

          while ptr < end_ptr
            field_id, wire_type, tag_size = Binarizator.read_tag(ptr)
            ptr += tag_size
            case field_id
            {% for name, value in fields %}
            when {{value[:id]}}
              {% ivar_type = value[:type] %}
              {% if ivar_type.union? %}
                {% non_nil_u = [] of Nil %}{% for t in ivar_type.union_types %}{% unless t == Nil %}{% non_nil_u << t %}{% end %}{% end %}
                {% if non_nil_u.size > 1 %}
                  len_tmp, n_tmp = Binarizator.decode_varint(ptr); ptr += n_tmp
                  disc_tmp = ptr[0]; ptr += 1
                  case disc_tmp
                  {% for t, idx in non_nil_u %}
                  when {{idx}}_u8
                    val_tmp, n_tmp = Binarizator.read_from_ptr(ptr, {{t}}); @{{name}} = val_tmp; ptr += n_tmp
                  {% end %}
                  else; raise "unknown discriminator"
                  end
                {% else %}
                  val_tmp, n_tmp = Binarizator.read_from_ptr(ptr, {{non_nil_u[0]}}); @{{name}} = val_tmp; ptr += n_tmp
                {% end %}
              {% elsif ivar_type == Int32 %}
                val_tmp, n_tmp = Binarizator.read_from_ptr(ptr, Int32); @{{name}} = val_tmp; ptr += n_tmp
              {% elsif ivar_type == Int64 %}
                val_tmp, n_tmp = Binarizator.read_from_ptr(ptr, Int64); @{{name}} = val_tmp; ptr += n_tmp
              {% elsif ivar_type == Int16 %}
                val_tmp, n_tmp = Binarizator.read_from_ptr(ptr, Int16); @{{name}} = val_tmp; ptr += n_tmp
              {% elsif ivar_type == Int8 %}
                val_tmp, n_tmp = Binarizator.read_from_ptr(ptr, Int8); @{{name}} = val_tmp; ptr += n_tmp
              {% elsif ivar_type == UInt32 %}
                val_tmp, n_tmp = Binarizator.read_from_ptr(ptr, UInt32); @{{name}} = val_tmp; ptr += n_tmp
              {% elsif ivar_type == UInt64 %}
                val_tmp, n_tmp = Binarizator.read_from_ptr(ptr, UInt64); @{{name}} = val_tmp; ptr += n_tmp
              {% elsif ivar_type == UInt16 %}
                val_tmp, n_tmp = Binarizator.read_from_ptr(ptr, UInt16); @{{name}} = val_tmp; ptr += n_tmp
              {% elsif ivar_type == UInt8 %}
                val_tmp, n_tmp = Binarizator.read_from_ptr(ptr, UInt8); @{{name}} = val_tmp; ptr += n_tmp
              {% elsif ivar_type == Float32 %}
                val_tmp, n_tmp = Binarizator.read_from_ptr(ptr, Float32); @{{name}} = val_tmp; ptr += n_tmp
              {% elsif ivar_type == Float64 %}
                val_tmp, n_tmp = Binarizator.read_from_ptr(ptr, Float64); @{{name}} = val_tmp; ptr += n_tmp
              {% elsif ivar_type == Bool %}
                val_tmp, n_tmp = Binarizator.read_from_ptr(ptr, Bool); @{{name}} = val_tmp; ptr += n_tmp
              {% elsif ivar_type == String %}
                val_tmp, n_tmp = Binarizator.read_from_ptr(ptr, String); @{{name}} = val_tmp; ptr += n_tmp
              {% elsif ivar_type == Bytes || ivar_type == Slice(UInt8) %}
                val_tmp, n_tmp = Binarizator.read_from_ptr(ptr, Bytes); @{{name}} = val_tmp; ptr += n_tmp
              {% elsif ivar_type == Time || ivar_type < Time %}
                val_tmp, n_tmp = Binarizator.read_from_ptr(ptr, Time); @{{name}} = val_tmp; ptr += n_tmp
              {% elsif ivar_type < Enum %}
                val_tmp, n_tmp = Binarizator.decode_varint(ptr); @{{name}} = {{ivar_type}}.new(val_tmp.to_u8!); ptr += n_tmp
              {% elsif ivar_type < Binarizator::Serializable %}
                len_tmp, n_tmp = Binarizator.decode_varint(ptr); ptr += n_tmp
                @{{name}} = {{ivar_type}}.allocate
                @{{name}}.__bin_deserialize_from_ptr(ptr, ptr + len_tmp)
                ptr += len_tmp
              {% elsif ivar_type.type_vars.size == 2 && ivar_type.name.split("(")[0] == "Hash" %}
                len_tmp, n_tmp = Binarizator.decode_varint(ptr); ptr += n_tmp
                ptr_end = ptr + len_tmp
                @{{name}} = {} of {{ivar_type.type_vars[0]}} => {{ivar_type.type_vars[1]}}
                while ptr < ptr_end
                  k_tmp, sk_tmp = Binarizator.read_from_ptr(ptr, {{ivar_type.type_vars[0]}}); ptr += sk_tmp
                  v_tmp, sv_tmp = Binarizator.read_from_ptr(ptr, {{ivar_type.type_vars[1]}}); ptr += sv_tmp
                  @{{name}}[k_tmp] = v_tmp
                end
              {% elsif ivar_type.type_vars.size > 0 && ivar_type.name.split("(")[0] == "Array" %}
                len_tmp, n_tmp = Binarizator.decode_varint(ptr); ptr += n_tmp
                arr_tmp, consumed = Binarizator.read_from_ptr(ptr, {{ivar_type}})
                @{{name}} = arr_tmp; ptr += consumed
              {% else %}
                {% raise "Binarizator: __bin_deserialize_from_ptr unsupported type #{ivar_type}" %}
              {% end %}
            {% end %}
            else
              raise "Binarizator: unknown field id #{field_id}"
            end
          end
          {% end %}
        {% end %}
      end
    end
  end
end
