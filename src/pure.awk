# Finds the value at ENVIRON["AMBESON_PATH"] (a JSON array of segments) in the JSON on stdin.
# Prints it as compact JSON in the form jq 1.7 prints; exits 1 if missing, 2 if invalid.
BEGIN {
    for (i = 1; i < 256; i++) ord[sprintf("%c", i)] = i
    hex = "0123456789abcdef"
}

{ doc = doc sep $0; sep = "\n" }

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

function parse_string(    out, c, o, cp, lo) {
    pos++
    out = ""
    while (1) {
        if (pos > n) bad_json()
        c = substr(s, pos, 1)
        o = ord[c]
        if (c == "\"") {
            pos++
            return "\"" out "\""
        }
        if (c == "\\") {
            c = substr(s, pos + 1, 1)
            pos += 2
            if (c == "\"") out = out "\\\""
            else if (c == "\\") out = out "\\\\"
            else if (c == "/") out = out "/"
            else if (c == "b") out = out "\\b"
            else if (c == "f") out = out "\\f"
            else if (c == "n") out = out "\\n"
            else if (c == "r") out = out "\\r"
            else if (c == "t") out = out "\\t"
            else if (c == "u") {
                cp = hex4()
                if (cp >= 55296 && cp <= 56319) {
                    if (substr(s, pos, 2) != "\\u") bad_json()
                    pos += 2
                    lo = hex4()
                    if (lo < 56320 || lo > 57343) bad_json()
                    cp = 65536 + (cp - 55296) * 1024 + (lo - 56320)
                } else if (cp >= 56320 && cp <= 57343) cp = 65533
                out = out encode(cp)
            } else bad_json()
            continue
        }
        if (o < 32) bad_json()
        if (o == 127) out = out "\\u007f"
        else out = out c
        pos++
    }
}

# Formats a number like decNumber's to-scientific-string, as jq 1.7 does.
function parse_number(    lit, c, sign, ip, fp, e, coef, ex, adj, p, i) {
    lit = ""
    while (pos <= n) {
        c = substr(s, pos, 1)
        if (index("0123456789+-.eE", c) == 0) break
        lit = lit c
        pos++
    }
    if (lit !~ /^-?(0|[1-9][0-9]*)(\.[0-9]+)?([eE][-+]?[0-9]+)?$/) bad_json()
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

# Returns the value at pos in compact form. `matching` means the path so far equals target[1..depth].
function parse_value(depth, matching,    c, k, v, cm, cnt, out, keys, vals, at, want, starts, save, i) {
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
            k = parse_string()
            ws()
            if (substr(s, pos, 1) != ":") bad_json()
            pos++
            cm = matching && depth < tlen && target[depth + 1] == k
            if (cm && depth + 1 < tlen) found = 0
            v = parse_value(depth + 1, cm)
            if (cm && depth + 1 == tlen) { found = 1; result = v }
            if (k in at) vals[at[k]] = v
            else { cnt++; keys[cnt] = k; vals[cnt] = v; at[k] = cnt }
            ws()
            c = substr(s, pos, 1)
            pos++
            if (c == "}") break
            if (c != ",") bad_json()
        }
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
            v = parse_value(depth + 1, cm)
            if (cm && depth + 1 == tlen) { found = 1; result = v }
            out = out (cnt ? "," : "") v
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
            v = parse_value(depth + 1, 1)
            if (depth + 1 == tlen) { found = 1; result = v }
            pos = save
        }
        return "[" out "]"
    }
    if (c == "\"") return parse_string()
    if (c == "t") return literal("true")
    if (c == "f") return literal("false")
    if (c == "n") return literal("null")
    if (c == "-" || index("0123456789", c)) return parse_number()
    bad_json()
}

END {
    s = ENVIRON["AMBESON_PATH"]; n = length(s); pos = 1; tlen = 0
    ws()
    if (substr(s, pos, 1) != "[") exit 3
    pos++
    ws()
    if (substr(s, pos, 1) == "]") pos++
    else while (1) {
        target[++tlen] = parse_value(0, 0)
        ws()
        c = substr(s, pos, 1)
        pos++
        if (c == "]") break
        if (c != ",") exit 3
    }
    s = doc; n = length(s); pos = 1; found = (tlen == 0)
    v = parse_value(0, 1)
    ws()
    if (pos <= n) bad_json()
    if (tlen == 0) result = v
    if (!found) exit 1
    printf "%s", result
}
