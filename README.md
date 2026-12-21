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

| Function | Returns |
| --- | --- |
| `json_string(text)` | `text` as a JSON string literal, quotes included |
| `json_array(items)` | A JSON array of `items`, each already JSON text |
| `json_object(keys, values)` | A JSON object of `keys` paired with `values` (JSON text); fails if the lengths differ |
| `json_valid(doc)` | Whether `doc` is a single valid JSON value |
| `json_get(doc, path)` | The value at `path` as compact JSON, formatted as `jq -c` does; fails if missing |
| `json_has(doc, path)` | Whether `doc` has a value, `null` included, at `path` |
| `json_type(doc, path)` | `object`, `array`, `string`, `number`, `bool` or `null`; fails if missing |
| `json_get_text(doc, path)` | The string at `path` with escapes decoded |
| `json_get_int(doc, path)` | The whole number at `path` as an `Int` |
| `json_get_num(doc, path)` | The number at `path` as a `Num` |
| `json_get_bool(doc, path)` | The boolean at `path` |
| `json_keys(doc, path)` | The keys of the object at `path`, in document order |
| `json_items(doc, path)` | The items of the array at `path`, each as compact JSON |
| `json_len(doc, path)` | The length of the array, or the number of keys of the object, at `path` |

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
