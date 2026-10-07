# cr-binarizator

> [!NOTE]  
> Lots of this code written by AI

Компактная бинарная сериализация для Crystal без внешних зависимостей.

Формат — tagged varint-based (как protobuf wire format), оптимизированный для внутриприкладного использования: скорость, компактность, минимум аллокаций.

## Установка

```yaml
dependencies:
  cr-binarizator:
    github: your-github-user/cr-binarizator
```

```bash
shards install
```

## Быстрый старт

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
end

# Сериализация
person = Person.new("Alice", 30, "alice@example.com")
bytes = person.to_bin  # => Bytes

# Десериализация
restored = Person.from_bin(bytes)
restored.name  # => "Alice"
```

## Аннотации

### `@[Binarizator::Field(id: N)]`

Присваивает полю числовой идентификатор, который используется в бинарном формате.

```crystal
@[Binarizator::Field(id: 1)]
property name : String
```

**Правила нумерации:**
- Если `id` не указан, присваивается автоматически: 1, 2, 3… по порядку объявления полей.
- `id` должен быть уникальным в пределах класса/структуры.
- Рекомендуется указывать `id` явно — это позволяет переставлять поля без нарушения формата.

### `@[Binarizator::Field(ignore: true)]`

Исключает поле из сериализации и десериализации.

```crystal
@[Binarizator::Field(id: 1, ignore: true)]
property temp_data : String
```

### `@[Binarizator::Ignore]`

Сокращённая форма для игнорирования поля.

```crystal
@[Binarizator::Ignore]
property cache : Hash(String, String)
```

Оба варианта эквивалентны. Поля без аннотации `Field` и без `Ignore` участвуют в сериализации с автонумерацией.

## Поддерживаемые типы

| Crystal тип | Wire type | Размер в потоке |
|---|---|---|
| `Int8`, `Int16`, `Int32`, `Int64` | Varint (zigzag) | 1–10 байт |
| `UInt8`, `UInt16`, `UInt32`, `UInt64` | Varint | 1–10 байт |
| `Bool` | Varint | 1 байт |
| `Float32` | Fixed32 | 4 байта |
| `Float64` | Fixed64 | 8 байт |
| `String` | Length-delimited | varint(len) + UTF-8 data |
| `Bytes` / `Slice(UInt8)` | Length-delimited | varint(len) + raw data |
| `Time` | Varint (unix nanos, zigzag) | 1–10 байт |
| `Enum` | Varint (value) | 1–10 байт |
| `Array(T)` | Repeated tags | N × (tag + value) |
| `Hash(K, V)` | Length-delimited | varint(len) + N × (key + value) |
| `T | Nil` | Nilable: tag пропускается если nil | tag + value или ничего |
| `T | U | …` | Многотипный Union | Length-delimited wrapper + discriminator |

### Nilable-поля (`T | Nil`)

Если значение `nil` — тег поля не записывается. При десериализации отсутствующий тег оставляет поле равным `nil`.

```crystal
property middle_name : String?  # или String | Nil
```

### Многотипные Union (`Int32 | String | …`)

Значение упаковывается в LengthDelimited-контейнер: tag → varint(длина) → discriminator(1 байт) → значение.

Дискриминатор — индекс типа в объявлении Union (начиная с 0, Nil не учитывается). Например, для `Int32 | String`:
- `0` → Int32
- `1` → String

### Вложенные объекты

Поля-структуры/классы, включающие `Binarizator::Serializable`, сериализуются как LengthDelimited (tag → varint(длина) → вложенный поток).

### Массивы

Элементы сериализуются как repeated-поля: каждый элемент записывается с тем же `field_id`, что и весь массив.

```crystal
property tags : Array(String)
# → tag(1), value("a"), tag(1), value("b"), tag(1), value("c")
```

### Hash

Хэш сериализуется как LengthDelimited-блок, внутри которого последовательно записаны пары ключ→значение.

```crystal
property scores : Hash(String, Int32)
# → tag(1), varint(len), key("a"), value(1), key("b"), value(2)
```

## Интерфейс

### Сериализация

```crystal
# Запись в IO
obj.to_bin(io : IO) : Nil

# Получение Bytes
bytes = obj.to_bin : Bytes
```

### Десериализация

```crystal
# Из IO
obj = MyType.from_bin(io : IO) : self

# Из Bytes
obj = MyType.from_bin(bytes : Bytes) : self
```

## Скалярные значения и коллекции

Отдельные значения (включая `Array` и `Hash`) можно сериализовать **без обёртки в класс** через модульный API. Это удобно, когда нужно сохранить/прочитать ровно одно значение.

```crystal
require "cr-binarizator"

arr = [1_u64, 2_u64, 3_u64, UInt64::MAX]

# Сериализация в Bytes
bytes = Binarizator.to_bytes(arr)
# => Bytes[0x04, 0x01, 0x02, 0x03, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0x01]
#    count(varint) └ элементы (varint) ─────────────────────────────────┘

# Десериализация (тип передаётся явно вторым аргументом)
restored = Binarizator.from_bytes(bytes, Array(UInt64))
restored.should eq(arr)
```

Поддерживаются те же типы, что и в полях `Serializable`: все целые, `Float32`/`Float64`, `Bool`, `String`, `Bytes`, `Time`, `Array(T)`, `Hash(K, V)`.

```crystal
Binarizator.to_bytes(-123456789_i64)          # => Bytes
Binarizator.from_bytes(.., Int64)             # => -123456789_i64

hash = {"a" => 1, "b" => 2}
Binarizator.from_bytes(Binarizator.to_bytes(hash), Hash(String, Int32))
```

### Отличия от сериализации полей

Одиночное значение кодируется **без LengthDelimited-обёртки**:

- `Array(T)` → `varint(count) + N × element` (без префикса длины).
- `Hash(K, V)` → `N × (key + value)` (без префикса длины и без счётчика).

Внутри `Serializable`-объекта поле-массив/хэш, напротив, упаковывается как `tag + varint(длина) + содержимое` — форматы **не совпадают**.

Поэтому, если нужно записать в один буфер несколько значений подряд, длину каждого блока придётся отслеживать самостоятельно — bare-формат длины не несёт.

### Потоковая обработка массивов (итератор)

Если сериализованный массив большой и его не нужно держать в памяти целиком (декодированный `Array` размером `8 × N` байт), можно обходить элементы **по одному, без аллокации массива**. Для значимых типов (`UInt64`, `Int*`, `Float*`) накладные расходы на элемент — только декодирование varint, аллокаций нет.

```crystal
require "cr-binarizator"

arr = [1_u64, 2_u64, 3_u64, UInt64::MAX]
bytes = Binarizator.to_bytes(arr)

# Курсор над буфером в памяти — не аллоцирует Array
cursor = Binarizator::ArrayCursor(UInt64).new(bytes)
cursor.each { |x| process(x) }

# Или сразу в блок (удобно для одноразового прохода)
Binarizator.each_array(bytes, Array(UInt64)) { |x| process(x) }

# Пакетная обработка: переиспользуемый буфер, меньше вызовов блока (= эффективнее по CPU)
Binarizator.each_array_batch(bytes, Array(UInt64), batch_size: 256) do |batch|
  # batch : Array(UInt64) — тот же буфер между вызовами, не копируйте его без надобности
  process_batch(batch)
end
```

Для данных, которые **не помещаются в память целиком** (файл/сокет), есть IO-вариант — он читает элементы по мере поступления и не держит сырой буфер:

```crystal
io = File.open("big_array.bin")
Binarizator.each_array(io, Array(UInt64)) { |x| process(x) }
Binarizator.each_array_batch(io, Array(UInt64), 256) { |batch| process_batch(batch) }
io.close
```

`ArrayCursor(T)` поддерживает `next : T?` (ручная итерация, `nil` в конце), `count : Int64` (число элементов) и `each_batch`. Он включает `Enumerable(T)`, поэтому доступны и `sum`, `map_with_index` и т.п. — но методы вроде `to_a`/`map` сами аллоцируют полный массив и ломают memory-цель, используйте их осознанно.

Элементный тип `T` должен совпадать с типом, которым массив был сериализован. Поддерживаются те же типы, что и у `read_from_ptr`/`read_inner`: все целые, `Float32`/`Float64`, `Bool`, `String`, `Bytes`, `Time`, `Array(T)`, `Hash(K, V)` (но **не** `Enum` и **не** `Serializable`).

## Wire-формат (спецификация)

Формат основан на protobuf wire format с упрощениями.

### Varint

Беззнаковое целое кодируется base-128 varint: каждый байт хранит 7 бит данных + MSB-флаг продолжения.

```
Число 300: 10101100 00000010
```

Знаковые целые кодируются zigzag перед varint:
```
n → (n << 1) ^ (n >> 63)  # Int64
```

### Tag

Каждое поле начинается с тега — varint, закодированного как `(field_id << 3) | wire_type`.

Для `field_id ≤ 15` тег занимает 1 байт.

### Wire types

| Тип | Значение | Назначение |
|---|---|---|
| `Varint` | 0 | Целые, Bool, Enum |
| `Fixed64` | 1 | Float64 |
| `LengthDelimited` | 2 | String, Bytes, вложенные объекты, Union |
| `Fixed32` | 5 | Float32 |

### Union-дискриминатор

Для Union с двумя и более не-nil типами:
1. Tag с wire_type = LengthDelimited (2)
2. Varint-длина внутреннего блока
3. Дискриминатор (UInt8) — индекс типа в объявлении Union
4. Значение, сериализованное согласно типу

### Обработка ошибок

Неизвестный `field_id` при десериализации вызывает `raise`. Все поля должны быть описаны в классе.

## Разработка

```bash
crystal spec
```

Требуется Crystal ≥ 1.21.0 (проверено на 1.21.0). Сторонних зависимостей нет.

## Лицензия

MIT
