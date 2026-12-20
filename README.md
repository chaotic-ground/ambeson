# ambeson

A JSON library for [Amber](https://amber-lang.com).

It reads values out of JSON text by path and builds JSON from Amber values.
It uses [jq](https://jqlang.org) when it is installed, and a portable awk parser
otherwise, with the same results either way.

Under construction: building JSON and the basic readers work so far, with the awk parser only.

## Usage

Add it to your `amethyst.ini`:

```ini
[dependencies]
ambeson = https://github.com/chaotic-ground/ambeson.git
```

Then import from the entry file:

```ab
import { json_object, json_string } from "./vendor/ambeson/ambeson.ab"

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

Paths are a subset of jq paths: `.`, `.key`, `.["any key"]`, `[0]` and `[-1]`, chained as in `.items[0].name`.

## License

[MPL-2.0](LICENSE)
