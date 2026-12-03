-- Collects errors, warnings and scenario checks; prints the summary.
local Report = {
    errors = {},
    warnings = {},
    checks = { passed = 0, failed = {} },
    scenario = "load",
    verbose = false,
}

local seenErrors, seenWarnings = {}, {}

-- Same error from the same place is reported once (e.g. an OnUpdate error every frame).
function Report:Error(kind, message, trace)
    local key = kind .. "|" .. tostring(message)
    if seenErrors[key] then
        seenErrors[key].count = seenErrors[key].count + 1
        return
    end
    local entry = { kind = kind, message = tostring(message), trace = trace, scenario = self.scenario, count = 1 }
    seenErrors[key] = entry
    self.errors[#self.errors + 1] = entry
    if self.verbose then
        io.stderr:write(("[%s] %s: %s\n"):format(self.scenario, kind, tostring(message)))
    end
end

-- allow: tools/sim/allow.lua, names whose warning is expected (defensive probes), with a reason.
Report.allow = {}
Report.allowed = 0

function Report:Warn(kind, key, message)
    if self.allow[key] then
        if not seenWarnings["allow|" .. key] then
            seenWarnings["allow|" .. key] = true
            self.allowed = self.allowed + 1
        end
        return
    end
    key = kind .. "|" .. key
    if seenWarnings[key] then
        return
    end
    seenWarnings[key] = true
    self.warnings[#self.warnings + 1] = { kind = kind, message = message, scenario = self.scenario }
end

function Report:Check(ok, message)
    if ok then
        self.checks.passed = self.checks.passed + 1
    else
        self.checks.failed[#self.checks.failed + 1] = { scenario = self.scenario, message = message }
    end
    return ok
end

local function Indent(text)
    return (text:gsub("\n", "\n        "))
end

function Report:Print(label, showWarnings)
    local out = io.stdout
    out:write(("== %s: %d Fehler, %d fehlgeschlagene Prüfungen, %d Prüfungen ok, %d Warnungen (+%d erlaubt)%s\n"):format(
        label, #self.errors, #self.checks.failed, self.checks.passed, #self.warnings, self.allowed,
        self.checks.skipped and (", %d Szenarien übersprungen"):format(self.checks.skipped) or ""))
    for _, e in ipairs(self.errors) do
        out:write(("  FEHLER [%s] %s: %s%s\n"):format(e.scenario, e.kind, e.message,
            e.count > 1 and (" (x%d)"):format(e.count) or ""))
        if e.trace and self.verbose then
            out:write("        " .. Indent(e.trace) .. "\n")
        end
    end
    for _, c in ipairs(self.checks.failed) do
        out:write(("  PRÜFUNG [%s] %s\n"):format(c.scenario, c.message))
    end
    if showWarnings then
        for _, w in ipairs(self.warnings) do
            out:write(("  warn [%s] %s: %s\n"):format(w.scenario, w.kind, w.message))
        end
    elseif #self.warnings > 0 then
        out:write("  (Warnungen mit --warnings anzeigen)\n")
    end
end

function Report:Failed()
    return #self.errors > 0 or #self.checks.failed > 0
end

return Report
