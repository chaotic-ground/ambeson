# ambeson

A JSON library for [Amber](https://amber-lang.com).

It reads values out of JSON text by path and builds JSON from Amber values.
It uses [jq](https://jqlang.org) when it is installed, and a portable awk parser
otherwise, with the same results either way.

## Usage

Add it to your `Jura.toml` and run `jura install` ([Jura](https://github.com/chaotic-ground/jura)),
which also fetches the packages ambeson depends on:

```toml
[dependencies]
"github.com/chaotic-ground/ambeson" = "main"
```

Then import from the entry file:

```ab
import { json_object, json_string } from "github.com/chaotic-ground/ambeson/ambeson.ab"

main {
    echo(trust json_object(["name", "lang"], [json_string("ambeson"), json_string("Amber")]))
}
```

The readers fail if the value is missing or has another type.

Each reader parses `doc` again. To read many values from one document, parse it once with
`json_index(doc)` and pass the result to the `_in` form of any reader, such as `json_get_text_in(idx, path)`:

```ab
const idx = trust json_index(doc)
echo(trust json_get_text_in(idx, ".owner.login"))
echo(trust json_len_in(idx, ".topics"))
```

The index is text with one `segments<TAB>value` line per value, the path as a JSON array and the value
as compact JSON. A lookup is a string search in the shell, with no new process, except for paths with
negative indexes or escaped keys, which are read from the whole document again.
Readers that decode or list values (`_text`, `_int`, `_num`, `_keys`, `_items`, `_len`) still run the
backend, but on the value found rather than on the whole document.

Paths are a subset of jq paths: `.`, `.key`, `.["any key"]`, `[0]` and `[-1]`, chained as in `.items[0].name`.

## Functions

This list is generated from the doc comments by `scripts/docs.sh`, which runs `amber docs`.

<!-- docs start -->

### `json_string`

```ab
pub fun json_string(text: Text): Text
```

Returns `text` as a JSON string literal, quotes included.

### `json_array`

```ab
pub fun json_array(items: [Text]): Text
```

Returns a JSON array of `items`, each already JSON text.

### `json_object`

```ab
pub fun json_object(keys: [Text], values: [Text]): Text?
```

Returns a JSON object pairing each of `keys` with the JSON text at the same place in `values`.
Fails when the two arrays differ in length.

### `json_get`

```ab
pub fun json_get(doc: Text, path: Text): Text?
```

Returns the value at `path` in `doc` as compact JSON, with strings still quoted.

### `json_get_bool`

```ab
pub fun json_get_bool(doc: Text, path: Text): Bool?
```

Returns the boolean at `path`. Fails if it is not `true` or `false`.

### `json_get_bool_in`

```ab
pub fun json_get_bool_in(idx: Text, path: Text): Bool?
```

Like `json_get_bool`, on an index from `json_index`.

### `json_get_in`

```ab
pub fun json_get_in(idx: Text, path: Text): Text?
```

Like `json_get`, on an index from `json_index`.

### `json_get_int`

```ab
pub fun json_get_int(doc: Text, path: Text): Int?
```

Returns the number at `path` as an `Int`. Fails if it is not a whole number.

### `json_get_int_in`

```ab
pub fun json_get_int_in(idx: Text, path: Text): Int?
```

Like `json_get_int`, on an index from `json_index`.

### `json_get_num`

```ab
pub fun json_get_num(doc: Text, path: Text): Num?
```

Returns the number at `path` as a `Num`. Fails if it is not a number.

### `json_get_num_in`

```ab
pub fun json_get_num_in(idx: Text, path: Text): Num?
```

Like `json_get_num`, on an index from `json_index`.

### `json_get_text`

```ab
pub fun json_get_text(doc: Text, path: Text): Text?
```

Returns the string at `path` with its escapes decoded. Fails if it is not a string.

### `json_get_text_in`

```ab
pub fun json_get_text_in(idx: Text, path: Text): Text?
```

Like `json_get_text`, on an index from `json_index`.

### `json_has`

```ab
pub fun json_has(doc: Text, path: Text): Bool
```

Tells whether `doc` has a value, `null` included, at `path`.

### `json_has_in`

```ab
pub fun json_has_in(idx: Text, path: Text): Bool
```

Like `json_has`, on an index from `json_index`.

### `json_index`

```ab
pub fun json_index(doc: Text): Text?
```

Parses `doc` once for the `_in` readers: one `segments<TAB>value` line per value, in document order.
Fails with status 2 if `doc` is invalid.

### `json_items`

```ab
pub fun json_items(doc: Text, path: Text): [Text]?
```

Returns each item of the array at `path` as compact JSON.

### `json_items_in`

```ab
pub fun json_items_in(idx: Text, path: Text): [Text]?
```

Like `json_items`, on an index from `json_index`.

### `json_keys`

```ab
pub fun json_keys(doc: Text, path: Text): [Text]?
```

Returns the keys of the object at `path` in document order.

### `json_keys_in`

```ab
pub fun json_keys_in(idx: Text, path: Text): [Text]?
```

Like `json_keys`, on an index from `json_index`.

### `json_len`

```ab
pub fun json_len(doc: Text, path: Text): Int?
```

Returns the length of the array, or the number of keys of the object, at `path`.

### `json_len_in`

```ab
pub fun json_len_in(idx: Text, path: Text): Int?
```

Like `json_len`, on an index from `json_index`.

### `json_type`

```ab
pub fun json_type(doc: Text, path: Text): Text?
```

Returns the type of the value at `path`: object, array, string, number, bool or null.

### `json_type_in`

```ab
pub fun json_type_in(idx: Text, path: Text): Text?
```

Like `json_type`, on an index from `json_index`.

### `json_valid`

```ab
pub fun json_valid(doc: Text): Bool
```

Tells whether `doc` is a single valid JSON value.

<!-- docs end -->

## Backends

ambeson picks a backend once per script, from the `AMBESON_BACKEND` environment variable:

- `auto` (default): jq if jq 1.6 or later is installed, otherwise the awk parser.
- `jq`: always jq.
- `pure`: always the awk parser, which needs only a POSIX awk.

Both give the same results, and the tests run on each.
jq 1.6 rounds numbers, so with it, values that may hold numbers are read with the awk parser.
jq is faster on large documents. It is also more lenient: it accepts numbers such as `01` and `nan`
that the awk parser rejects as invalid JSON.

## Layout

String escaping and the path parser are packages of their own,
[amber-json-escape](https://github.com/chaotic-ground/amber-json-escape) and
[amber-json-path](https://github.com/chaotic-ground/amber-json-path), declared in `Jura.toml`.
`src/` holds the builders, the readers and the awk and jq backends.

## License

[MPL-2.0](LICENSE)
