-- Error log (/fbr report, Core/Diagnostics.lua) from a SavedVariables file as Markdown.
-- Usage: lua5.1 tools/testsession/errors.lua <ForeverButRetail.lua> [--section]
--   --section: as a "##" section for the test session report (no own title, never fails).
-- Reads only data: the SavedVariables file runs in an empty environment. The stored texts are already
-- anonymised in game (no character name, realm or local paths).
local svPath, mode = arg[1], arg[2]
local asSection = mode == "--section"
local STACK_LINES = 4

local function Fail(message, code)
    if asSection then
        os.exit(0)
    end
    io.stderr:write(message, "\n")
    os.exit(code)
end

local chunk, err = loadfile(svPath or "")
if not chunk then
    Fail(tostring(err), 2)
end
local env = {}
setfenv(chunk, env)
local ok, runErr = pcall(chunk)
if not ok then
    Fail(svPath .. ": " .. tostring(runErr), 2)
end

local db = type(env.ForeverButRetailDB) == "table" and env.ForeverButRetailDB or nil
local diagnostics = db and type(db.diagnostics) == "table" and db.diagnostics or nil
local errors = diagnostics and type(diagnostics.errors) == "table" and diagnostics.errors or nil
if not errors then
    Fail("Kein Fehlerprotokoll in " .. tostring(svPath) .. " (ingame /reload, damit WoW die SavedVariables schreibt).", 1)
end

local function Cell(text)
    return (tostring(text or ""):gsub("|", "/"):gsub("\n", " "))
end

local function Time(stamp)
    return type(stamp) == "number" and stamp > 0 and os.date("!%Y-%m-%d %H:%M UTC", stamp) or "?"
end

local sorted, perModule, total = {}, {}, 0
for _, entry in ipairs(errors) do
    if type(entry) == "table" then
        sorted[#sorted + 1] = entry
        local module = entry.module or "?"
        local count = tonumber(entry.count) or 1
        perModule[module] = (perModule[module] or 0) + count
        total = total + count
    end
end
table.sort(sorted, function(a, b) return (tonumber(a.last) or 0) > (tonumber(b.last) or 0) end)

local out = {}
local function Add(line) out[#out + 1] = line end

Add(asSection and "## Fehlerprotokoll" or "# Fehlerprotokoll (/fbr report)")
Add("")
if #sorted == 0 then
    Add("Keine Fehler protokolliert.")
    print(table.concat(out, "\n"))
    os.exit(0)
end

local modules = {}
for module, count in pairs(perModule) do
    modules[#modules + 1] = { name = module, count = count }
end
table.sort(modules, function(a, b)
    if a.count ~= b.count then
        return a.count > b.count
    end
    return a.name < b.name
end)
local parts = {}
for _, item in ipairs(modules) do
    parts[#parts + 1] = ("%s %d"):format(Cell(item.name), item.count)
end
Add(("**%d verschiedene Fehler, %d insgesamt.** Je Modul: %s"):format(#sorted, total, table.concat(parts, ", ")))
Add("")
Add("| # | Modul | Anzahl | Quelle | Version | zuletzt | Fehler |")
Add("|---|---|---|---|---|---|---|")
for index, entry in ipairs(sorted) do
    Add(("| %d | %s | %d | %s | %s | %s | `%s` |"):format(index, Cell(entry.module or "?"), tonumber(entry.count) or 1,
        Cell(entry.source or "lua"), Cell(entry.version or "?"), Time(entry.last), (Cell(entry.text):gsub("`", "'"))))
end

local withStack = {}
for index, entry in ipairs(sorted) do
    if type(entry.stack) == "string" and entry.stack ~= "" then
        withStack[#withStack + 1] = { index = index, stack = entry.stack }
    end
end
if #withStack > 0 then
    Add("")
    Add("Stacks (erste Zeilen):")
    Add("")
    for _, item in ipairs(withStack) do
        Add(("%d)"):format(item.index))
        Add("```")
        local shown = 0
        for line in item.stack:gmatch("[^\n]+") do
            if shown >= STACK_LINES then
                break
            end
            Add(line)
            shown = shown + 1
        end
        Add("```")
    end
end

print(table.concat(out, "\n"))
