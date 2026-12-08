-- Markdown report of the in-game test session (/fbr test) from a SavedVariables file.
-- Usage: lua5.1 tools/testsession/report.lua <ForeverButRetail.lua> <repo root>
-- Reads only data: the SavedVariables file runs in an empty environment, the points come from
-- Core/TestSessionData.lua (same IDs as docs/testsession-checkliste.md).
local svPath, root = arg[1], arg[2] or "."

local function LoadSandboxed(path, env, ...)
    local chunk, err = loadfile(path)
    if not chunk then
        io.stderr:write(err, "\n")
        os.exit(2)
    end
    setfenv(chunk, env)
    local ok, runErr = pcall(chunk, ...)
    if not ok then
        io.stderr:write(path, ": ", tostring(runErr), "\n")
        os.exit(2)
    end
    return env
end

local sv = LoadSandboxed(svPath, {})
local session = type(sv.ForeverButRetailDB) == "table" and sv.ForeverButRetailDB.testSession
if type(session) ~= "table" or type(session.results) ~= "table" then
    io.stderr:write("Keine Testsession in ", svPath, " (ingame /fbr test öffnen, antworten, dann /reload).\n")
    os.exit(1)
end

local ns = {}
LoadSandboxed(root .. "/Core/TestSessionData.lua", {}, "ForeverButRetail", ns)

local function Cell(text)
    return (tostring(text or ""):gsub("|", "/"):gsub("\n", " "))
end

local results = session.results
local skipped = {}
for _, id in ipairs(type(session.skipped) == "table" and session.skipped or {}) do
    skipped[id] = true
end
local counts = { yes = 0, no = 0, open = 0, skipped = 0 }
local noLines, openIDs = {}, {}
local out = {}
local function Add(line) out[#out + 1] = line end

Add("# Testsession – Auswertung")
Add("")
Add(("Version %s · Client %s · gestartet %s"):format(Cell(session.version or "?"), Cell(session.client or "?"),
    session.started and os.date("!%Y-%m-%d %H:%M UTC", session.started) or "?"))
Add("")

for _, section in ipairs(ns.TEST_SESSION_SECTIONS) do
    Add("## " .. section.title)
    Add("")
    Add("| # | Modul | Ergebnis | Notiz | Punkt |")
    Add("|---|---|---|---|---|")
    for _, item in ipairs(ns.TEST_SESSION_ITEMS) do
        if item.section == section.key then
            local result = results[item.id] or {}
            local mark
            if result.s == "yes" then
                mark, counts.yes = "Ja", counts.yes + 1
            elseif result.s == "no" then
                mark, counts.no = "**Nein**", counts.no + 1
                noLines[#noLines + 1] = ("- **%s** (%s): %s – %s"):format(item.id, item.module or "Basis",
                    Cell(result.note or "ohne Notiz"), Cell(item.text))
            elseif skipped[item.id] then
                mark, counts.skipped = "übersprungen (Modul aus)", counts.skipped + 1
            else
                mark = "offen"
                if not item.optional then
                    counts.open = counts.open + 1
                    openIDs[#openIDs + 1] = item.id
                end
            end
            Add(("| %s | %s | %s | %s | %s |"):format(item.id, item.module or "–", mark, Cell(result.note), Cell(item.text)))
        end
    end
    Add("")
end

local summary = {
    ("**Ja:** %d · **Nein:** %d · **offen:** %d · **übersprungen:** %d"):format(counts.yes, counts.no, counts.open,
        counts.skipped),
    "",
}
if #noLines > 0 then
    summary[#summary + 1] = "### Nein – zu beheben"
    summary[#summary + 1] = ""
    for _, line in ipairs(noLines) do
        summary[#summary + 1] = line
    end
    summary[#summary + 1] = ""
end
if #openIDs > 0 then
    summary[#summary + 1] = "**Offen:** " .. table.concat(openIDs, ", ")
    summary[#summary + 1] = ""
end
for index = #summary, 1, -1 do
    table.insert(out, 5, summary[index])
end

-- Results that no longer match a point (renamed IDs) would silently disappear: name them.
local known = {}
for _, item in ipairs(ns.TEST_SESSION_ITEMS) do
    known[item.id] = true
end
for id in pairs(results) do
    if not known[id] then
        Add(("Hinweis: Antwort zu unbekanntem Punkt %s (ID geändert?)"):format(Cell(id)))
    end
end

print(table.concat(out, "\n"))
