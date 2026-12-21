# Reads the value at ENVIRON["AMBESON_PATH"] (JSON array of segments) from stdin; src/jq.ab mirrors it.
# Modes: valid, get, text, num, keys, items, len, index. Exits 1 if missing, 2 if invalid, 4 on wrong type.
BEGIN {
    for (i = 1; i < 256; i++) ord[sprintf("%c", i)] = i
    hex = "0123456789abcdef"
    # Valid JSON never holds a raw U+0001, so the whole input is one record.
    RS = sprintf("%c", 1)
}

{ doc = doc sep $0; sep = RS }

function bad_json() { exit 2 }

function ws(    c) {
    while (pos <= n) {
        c = substr(s, pos, 1)
        if (c != " " && c != "\t" && c != "\n" && c != "\r") return
        pos++
    }
}

function hex4(    i, c, v, d) {
    v = 0
    for (i = 0; i < 4; i++) {
        c = tolower(substr(s, pos + i, 1))
        d = index(hex, c)
        if (c == "" || d == 0) bad_json()
        v = v * 16 + d - 1
    }
    pos += 4
    return v
}

# Writes code point cp the way jq does: short escapes, \u00XX for other controls, else UTF-8.
function encode(cp) {
    if (cp == 34) return "\\\""
    if (cp == 92) return "\\\\"
    if (cp == 8) return "\\b"
    if (cp == 9) return "\\t"
    if (cp == 10) return "\\n"
    if (cp == 12) return "\\f"
    if (cp == 13) return "\\r"
    if (cp < 32 || cp == 127) return sprintf("\\u%04x", cp)
    if (cp < 128) return sprintf("%c", cp)
    if (cp < 2048) return sprintf("%c%c", 192 + int(cp / 64), 128 + cp % 64)
    if (cp < 65536) return sprintf("%c%c%c", 224 + int(cp / 4096), 128 + int(cp / 64) % 64, 128 + cp % 64)
    return sprintf("%c%c%c%c", 240 + int(cp / 262144), 128 + int(cp / 4096) % 64, 128 + int(cp / 64) % 64, 128 + cp % 64)
}

# Reads a string literal; with `b` set, returns it re-encoded the way jq writes it.
function parse_string(b,    out, c, o, cp, lo, piece) {
    pos++
    out = ""
    while (1) {
        if (pos > n) bad_json()
        c = substr(s, pos, 1)
        o = ord[c]
        if (c == "\"") {
            pos++
            return b ? "\"" out "\"" : ""
        }
        if (c == "\\") {
            c = substr(s, pos + 1, 1)
            pos += 2
            if (c == "\"") piece = "\\\""
            else if (c == "\\") piece = "\\\\"
            else if (c == "/") piece = "/"
            else if (c == "b") piece = "\\b"
            else if (c == "f") piece = "\\f"
            else if (c == "n") piece = "\\n"
            else if (c == "r") piece = "\\r"
            else if (c == "t") piece = "\\t"
            else if (c == "u") {
                cp = hex4()
                if (cp >= 55296 && cp <= 56319) {
                    if (substr(s, pos, 2) != "\\u") bad_json()
                    pos += 2
                    lo = hex4()
                    if (lo < 56320 || lo > 57343) bad_json()
                    cp = 65536 + (cp - 55296) * 1024 + (lo - 56320)
                } else if (cp >= 56320 && cp <= 57343) cp = 65533
                piece = b ? encode(cp) : ""
            } else bad_json()
            if (b) out = out piece
            continue
        }
        if (o < 32) bad_json()
        if (b) out = out (o == 127 ? "\\u007f" : c)
        pos++
    }
}

# Formats a number like decNumber's to-scientific-string, as jq 1.7 does.
function parse_number(b,    lit, c, sign, ip, fp, e, coef, ex, adj, p, i) {
    lit = ""
    while (pos <= n) {
        c = substr(s, pos, 1)
        if (index("0123456789+-.eE", c) == 0) break
        lit = lit c
        pos++
    }
    if (lit !~ /^-?(0|[1-9][0-9]*)(\.[0-9]+)?([eE][-+]?[0-9]+)?$/) bad_json()
    if (!b) return ""
    sign = ""
    if (substr(lit, 1, 1) == "-") { sign = "-"; lit = substr(lit, 2) }
    e = 0
    p = index(tolower(lit), "e")
    if (p) { e = substr(lit, p + 1) + 0; lit = substr(lit, 1, p - 1) }
    p = index(lit, ".")
    ip = lit; fp = ""
    if (p) { ip = substr(lit, 1, p - 1); fp = substr(lit, p + 1) }
    coef = ip fp
    ex = e - length(fp)
    sub(/^0+/, "", coef)
    if (coef == "") coef = "0"
    adj = ex + length(coef) - 1
    if (ex <= 0 && adj >= -6) {
        if (ex == 0) return sign coef
        p = length(coef) + ex
        if (p > 0) return sign substr(coef, 1, p) "." substr(coef, p + 1)
        lit = "0."
        for (i = p; i < 0; i++) lit = lit "0"
        return sign lit coef
    }
    lit = substr(coef, 1, 1)
    if (length(coef) > 1) lit = lit "." substr(coef, 2)
    return sign lit "E" (adj >= 0 ? "+" : "-") (adj >= 0 ? adj : -adj)
}

function literal(word) {
    if (substr(s, pos, length(word)) != word) bad_json()
    pos += length(word)
    return word
}

# Parses the value at pos; `matching` means the path so far equals target[1..depth].
# With `build` set, also returns the value in compact form; otherwise only checks it.
function parse_value(depth, matching, build,    c, k, v, cm, cnt, out, keys, vals, at, want, starts, save, i) {
    ws()
    c = substr(s, pos, 1)
    if (c == "{") {
        pos++
        ws()
        if (substr(s, pos, 1) == "}") { pos++; return "{}" }
        cnt = 0
        while (1) {
            ws()
            if (substr(s, pos, 1) != "\"") bad_json()
            k = parse_string(build || (matching && depth < tlen))
            ws()
            if (substr(s, pos, 1) != ":") bad_json()
            pos++
            cm = matching && depth < tlen && target[depth + 1] == k
            if (cm && depth + 1 < tlen) found = 0
            v = parse_value(depth + 1, cm, build || (cm && depth + 1 == tlen))
            if (cm && depth + 1 == tlen) { found = 1; result = v }
            if (build && k in at) vals[at[k]] = v
            else if (build) { cnt++; keys[cnt] = k; vals[cnt] = v; at[k] = cnt }
            ws()
            c = substr(s, pos, 1)
            pos++
            if (c == "}") break
            if (c != ",") bad_json()
        }
        if (!build) return ""
        out = ""
        for (i = 1; i <= cnt; i++) out = out (i > 1 ? "," : "") keys[i] ":" vals[i]
        return "{" out "}"
    }
    if (c == "[") {
        pos++
        ws()
        if (substr(s, pos, 1) == "]") { pos++; return "[]" }
        want = ""
        if (matching && depth < tlen && substr(target[depth + 1], 1, 1) != "\"") want = target[depth + 1] + 0
        cnt = 0
        out = ""
        while (1) {
            ws()
            starts[cnt] = pos
            cm = want != "" && want == cnt
            v = parse_value(depth + 1, cm, build || (cm && depth + 1 == tlen))
            if (cm && depth + 1 == tlen) { found = 1; result = v }
            if (build) out = out (cnt ? "," : "") v
            cnt++
            ws()
            c = substr(s, pos, 1)
            pos++
            if (c == "]") break
            if (c != ",") bad_json()
        }
        if (want != "" && want < 0 && cnt + want >= 0) {
            save = pos
            pos = starts[cnt + want]
            v = parse_value(depth + 1, 1, build || depth + 1 == tlen)
            if (depth + 1 == tlen) { found = 1; result = v }
            pos = save
        }
        return build ? "[" out "]" : ""
    }
    if (c == "\"") return parse_string(build)
    if (c == "t") return literal("true")
    if (c == "f") return literal("false")
    if (c == "n") return literal("null")
    if (c == "-" || index("0123456789", c)) return parse_number(build)
    bad_json()
}

# Decodes a string literal from parse_string, followed by "." so trailing newlines survive.
function decode(lit,    out, i, c, l) {
    out = ""
    l = length(lit) - 1
    for (i = 2; i < l + 1; i++) {
        c = substr(lit, i, 1)
        if (c == "\\") {
            i++
            c = substr(lit, i, 1)
            if (c == "b") c = sprintf("%c", 8)
            else if (c == "f") c = sprintf("%c", 12)
            else if (c == "n") c = "\n"
            else if (c == "r") c = "\r"
            else if (c == "t") c = "\t"
            else if (c == "u") {
                pos = 1; s = substr(lit, i + 1, 4); i += 4
                c = hex4()
                c = c ? sprintf("%c", c) : ""
            }
        }
        out = out c
    }
    return out "."
}

# Writes a number from parse_number without an exponent.
function plain(num,    sign, p, digits, at, out, i) {
    p = index(num, "E")
    if (!p) return num
    sign = ""
    if (substr(num, 1, 1) == "-") { sign = "-"; num = substr(num, 2); p-- }
    digits = substr(num, 1, p - 1)
    sub(/\./, "", digits)
    at = 1 + substr(num, p + 1)
    if (digits ~ /^0+$/) return "0"
    if (at >= length(digits)) {
        out = digits
        for (i = length(digits); i < at; i++) out = out "0"
        return sign out
    }
    if (at > 0) return sign substr(digits, 1, at) "." substr(digits, at + 1)
    out = "0."
    for (i = at; i < 0; i++) out = out "0"
    return sign out digits
}

# Prints the keys (as string literals) or the items of the container in `s`, one per line.
function members(    c, v, cnt) {
    pos = 1; n = length(s); cnt = 0
    c = substr(s, 1, 1)
    pos++
    if (substr(s, pos, 1) == "}" || substr(s, pos, 1) == "]") return 0
    while (1) {
        if (c == "{") {
            v = parse_string(1)
            pos++
            parse_value(1, 0, 0)
        } else v = parse_value(1, 0, mode == "items")
        if (mode != "len") print v
        cnt++
        if (substr(s, pos, 1) != ",") return cnt
        pos++
    }
}

# Records every value of compact `s` from pos as "segments<TAB>value", in document order.
function walk(seg,    slot, start, c, k, i) {
    slot = ++lines
    start = pos
    c = substr(s, pos, 1)
    if (c == "{" || c == "[") {
        pos++
        i = 0
        if (substr(s, pos, 1) == (c == "{" ? "}" : "]")) pos++
        else while (1) {
            if (c == "{") {
                k = parse_string(1)
                pos++
            } else k = i++
            walk(seg (seg == "" ? "" : ",") k)
            if (substr(s, pos++, 1) != ",") break
        }
    } else parse_value(1, 0, 0)
    line[slot] = "[" seg "]\t" substr(s, start, pos - start)
}

END {
    s = ENVIRON["AMBESON_PATH"]; n = length(s); pos = 1; tlen = 0
    ws()
    if (substr(s, pos, 1) != "[") exit 3
    pos++
    ws()
    if (substr(s, pos, 1) == "]") pos++
    else while (1) {
        target[++tlen] = parse_value(0, 0, 1)
        ws()
        c = substr(s, pos, 1)
        pos++
        if (c == "]") break
        if (c != ",") exit 3
    }
    s = doc; n = length(s); pos = 1; found = (tlen == 0)
    v = parse_value(0, 1, tlen == 0 && mode != "valid")
    ws()
    if (pos <= n) bad_json()
    if (tlen == 0) result = v
    if (!found) exit 1
    c = substr(result, 1, 1)
    if (mode == "valid") exit 0
    if (mode == "index") {
        s = result; n = length(s); pos = 1; lines = 0
        walk("")
        for (i = 1; i <= lines; i++) printf "%s%s", (i > 1 ? "\n" : ""), line[i]
        exit 0
    }
    if (mode == "" || mode == "get") printf "%s", result
    else if (mode == "text") {
        if (c != "\"") exit 4
        printf "%s", decode(result)
    } else if (mode == "num") {
        if (c != "-" && index("0123456789", c) == 0) exit 4
        printf "%s", plain(result)
    } else if (mode == "keys" || mode == "items" || mode == "len") {
        if (mode == "keys" && c != "{") exit 4
        if (mode == "items" && c != "[") exit 4
        if (mode == "len" && c != "{" && c != "[") exit 4
        s = result
        v = members()
        if (mode == "len") printf "%d", v
    } else exit 3
}
