# ambeson

A JSON library for [Amber](https://amber-lang.com).

It reads values out of JSON text by path and builds JSON from Amber values.
It uses [jq](https://jqlang.org) when it is installed, and a pure Amber parser
otherwise, with the same results either way.

Under construction: only building JSON works so far.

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

## License

[MPL-2.0](LICENSE)
