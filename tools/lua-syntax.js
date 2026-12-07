// Lightweight Lua 5.1 syntax sanity check (no dependencies). Called by tools/lint.ps1 when node exists.
// Not a full parser: it tokenizes (strings, long strings, comments, numbers, names) and checks
//  - unterminated strings / long strings / block comments
//  - a string literal directly followed by a non-keyword name (e.g. "…„Aktual." drücken" – a straight
//    quote closing the string too early; the client reports "'=' expected near …")
//  - balanced () {} [] and block keywords (function/if/do/while/for/repeat vs end/until)
// Usage: node lua-syntax.js <file>...   Output: "file:line: message" per problem, exit code 1 if any.
"use strict";
const fs = require("fs");

const KEYWORDS = new Set(["and", "break", "do", "else", "elseif", "end", "false", "for", "function",
    "if", "in", "local", "nil", "not", "or", "repeat", "return", "then", "true", "until", "while"]);

function check(file) {
    const src = fs.readFileSync(file, "utf8");
    const problems = [];
    let i = src.charCodeAt(0) === 0xFEFF ? 1 : 0, line = 1;
    const n = src.length;
    const brackets = [];          // { ch, line }
    const blocks = [];            // { kw, line }
    let pendingLoop = 0;          // while/for waiting for their 'do'
    let prev = null;              // previous token { type, value, line }
    const add = (l, msg) => problems.push(`${file}:${l}: ${msg}`);

    function longBracketLevel(pos) { // at '[' : returns level or -1
        let j = pos + 1, level = 0;
        while (src[j] === "=") { level++; j++; }
        return src[j] === "[" ? level : -1;
    }
    function skipLong(pos, level, startLine, what) { // pos at first '['
        const close = "]" + "=".repeat(level) + "]";
        const start = pos + level + 2;
        const end = src.indexOf(close, start);
        if (end < 0) { add(startLine, `unterminated ${what}`); return n; }
        for (let k = pos; k < end; k++) if (src[k] === "\n") line++;
        return end + close.length;
    }
    function token(type, value, l) {
        if (prev && prev.type === "string" && prev.line === l && type === "name" && !KEYWORDS.has(value)) {
            add(l, `string followed by name '${value}' (quote closes the string too early?)`);
        }
        prev = { type, value, line: l };
    }

    while (i < n) {
        const c = src[i];
        if (c === "\n") { line++; i++; continue; }
        if (c === " " || c === "\t" || c === "\r") { i++; continue; }
        if (c === "-" && src[i + 1] === "-") {
            if (src[i + 2] === "[") {
                const level = longBracketLevel(i + 2);
                if (level >= 0) { i = skipLong(i + 2, level, line, "block comment"); continue; }
            }
            while (i < n && src[i] !== "\n") i++;
            continue;
        }
        if (c === '"' || c === "'") {
            const startLine = line;
            let j = i + 1, closed = false;
            while (j < n) {
                const d = src[j];
                if (d === "\\") { if (src[j + 1] === "\n") line++; j += 2; continue; }
                if (d === "\n") break;
                if (d === c) { closed = true; break; }
                j++;
            }
            if (!closed) { add(startLine, "unterminated string"); i = j; continue; }
            i = j + 1;
            token("string", "", startLine);
            continue;
        }
        if (c === "[") {
            const level = longBracketLevel(i);
            if (level >= 0) { const l = line; i = skipLong(i, level, line, "long string"); token("string", "", l); continue; }
        }
        if (/[A-Za-z_]/.test(c)) {
            let j = i;
            while (j < n && /[A-Za-z0-9_]/.test(src[j])) j++;
            const word = src.slice(i, j);
            token("name", word, line);
            i = j;
            if (word === "function" || word === "if" || word === "repeat") blocks.push({ kw: word, line });
            else if (word === "while" || word === "for") { blocks.push({ kw: word, line }); pendingLoop++; }
            else if (word === "do") { if (pendingLoop > 0) pendingLoop--; else blocks.push({ kw: "do", line }); }
            else if (word === "end") {
                const b = blocks.pop();
                if (!b || b.kw === "repeat") add(line, "'end' without matching block");
            } else if (word === "until") {
                const b = blocks.pop();
                if (!b || b.kw !== "repeat") add(line, "'until' without 'repeat'");
            }
            continue;
        }
        if (/[0-9]/.test(c) || (c === "." && /[0-9]/.test(src[i + 1] || ""))) {
            let j = i;
            if (c === "0" && /[xX]/.test(src[i + 1])) { j += 2; while (/[0-9a-fA-F]/.test(src[j] || "")) j++; }
            else {
                while (/[0-9.]/.test(src[j] || "")) j++;
                if (/[eE]/.test(src[j] || "")) { j++; if (/[+-]/.test(src[j])) j++; while (/[0-9]/.test(src[j] || "")) j++; }
            }
            token("number", src.slice(i, j), line);
            i = j;
            continue;
        }
        if (c === "(" || c === "{" || c === "[") { brackets.push({ ch: c, line }); token("op", c, line); i++; continue; }
        if (c === ")" || c === "}" || c === "]") {
            const open = { ")": "(", "}": "{", "]": "[" }[c];
            const b = brackets.pop();
            if (!b || b.ch !== open) add(line, `unbalanced '${c}'` + (b ? ` (open '${b.ch}' from line ${b.line})` : ""));
            token("op", c, line); i++; continue;
        }
        if (c.charCodeAt(0) > 127) {
            // Lua 5.1 allows non-ASCII only inside strings and comments.
            add(line, `non-ASCII character '${c}' outside a string (quote closes the string too early?)`);
            while (i < n && src[i] !== "\n") i++;
            continue;
        }
        token("op", c, line);
        i++;
    }
    for (const b of brackets) add(b.line, `unclosed '${b.ch}'`);
    for (const b of blocks) add(b.line, `unclosed '${b.kw}' block`);
    return problems;
}

let all = [];
for (const f of process.argv.slice(2)) {
    try { all = all.concat(check(f)); } catch (e) { all.push(`${f}:0: ${e.message}`); }
}
for (const p of all) console.log(p);
process.exit(all.length ? 1 : 0);
