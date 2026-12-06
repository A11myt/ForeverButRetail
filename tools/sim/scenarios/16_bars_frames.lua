-- Bars + Frames styling (Modules/Bars, Modules/Frames, Core/RetailArt.lua): Retail art on the action
-- buttons and unit frames, the own-texture fallbacks ("textured", "square", no Retail atlas data),
-- restoring Forever's art, Blizzard re-setting atlases, and switching off/on repeatedly without
-- stacking hooks. Needs Blizzard's real ActionButtonTemplate (icon, SlotArt, NormalTexture ...).
local MEDIA = "Interface\\AddOns\\ForeverButRetail\\Media\\"

local function FindOption(module, key)
    for _, option in ipairs(module.options or {}) do
        if option.key == key then
            return option
        end
    end
end

local function Set(t, module, key, value)
    t.ns:SetOptionValue(module, FindOption(module, key), value)
    t:Advance(0.1)
end

-- Textures of a frame (regions + button state textures) that carry a Forever atlas with Retail art.
local function RetailCandidates(t, frame)
    local list = {}
    local regions = { frame:GetRegions() }
    for _, getter in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetHighlightTexture", "GetCheckedTexture" }) do
        if frame[getter] then
            regions[#regions + 1] = frame[getter](frame)
        end
    end
    for _, region in ipairs(regions) do
        if region and region.GetObjectType and region:GetObjectType() == "Texture" then
            list[#list + 1] = region
        end
    end
    return list
end

local function CountRetail(textures)
    local count = 0
    for _, texture in ipairs(textures) do
        if texture.comfyRetailAtlas then
            count = count + 1
        end
    end
    return count
end

-- Every retailized texture shows the Retail file ID from Data/RetailAtlas.lua, not Forever's atlas.
local function CheckRetailFiles(t, textures, label)
    for _, texture in ipairs(textures) do
        local name = texture.comfyRetailAtlas
        if name then
            local atlas = t.ns:GetRetailAtlas(name)
            t:Check(atlas and texture:GetTexture() == atlas[1] and texture:GetAtlas() == nil,
                ("%s: %s zeigt nicht die Retail-Datei"):format(label, name))
        end
    end
end

-- Function identity of every hookable method we know of: hooksecurefunc wraps once per call, so a
-- changed function after off/on means a second hook (the art would be re-applied twice per update).
local function HookSnapshot(button, textures)
    local snapshot = { button.UpdateButtonArt, button.SetNormalAtlas, button.SetPushedAtlas }
    for _, texture in ipairs(textures) do
        snapshot[#snapshot + 1] = texture.SetAtlas
    end
    return snapshot
end

local function SameHooks(a, b)
    if #a ~= #b then
        return false
    end
    for index = 1, #a do
        if a[index] ~= b[index] then
            return false
        end
    end
    return true
end

local function CheckBars(t)
    local ns, env = t.ns, t.env
    local Bars = t:Module("Bars")
    local button = env.ActionButton1
    if not t:Check(button and button.icon, "ActionButton1 ohne icon (ActionButtonTemplate im Simulator?)") then
        return
    end
    if not t:Check(Bars.enabled and Bars:GetMode() == "retail", "Bars nicht im Retail-Modus gestartet") then
        return
    end
    local textures = RetailCandidates(t, button)
    local originals = {}
    for _, texture in ipairs(textures) do
        originals[texture] = texture.comfyRetailAtlas or texture:GetAtlas()
    end

    -- Retail art: Blizzard's regions keep their place, only the file switches.
    t:Check(CountRetail(textures) > 0, "Retail-Modus: keine Textur von ActionButton1 auf Retail-Grafik")
    CheckRetailFiles(t, textures, "ActionButton1")
    t:Check(ns.retailArtActive, "ns.retailArtActive aus, obwohl Bars Retail-Grafik nutzt")
    t:Check(not (button.comfyFrame and button.comfyFrame:IsShown()), "Retail-Modus zeigt den eigenen Rahmen")
    local hotkeyFlags = select(3, button.HotKey:GetFont())
    t:Check(hotkeyFlags == "OUTLINE", "Tastenbelegung ohne Umriss")

    -- Blizzard re-sets an atlas (state change, Edit Mode): the hook switches back to Retail.
    local retailTexture
    for _, texture in ipairs(textures) do
        if texture.comfyRetailAtlas then
            retailTexture = texture
            break
        end
    end
    if retailTexture then
        local name = retailTexture.comfyRetailAtlas
        retailTexture:SetAtlas(name)
        t:Check(retailTexture.comfyRetailAtlas == name and retailTexture:GetAtlas() == nil,
            "Blizzards SetAtlas nicht wieder auf Retail-Grafik umgestellt: " .. name)
    end
    button:UpdateButtonArt()
    t:Check(CountRetail(textures) > 0, "nach UpdateButtonArt keine Retail-Grafik mehr")

    local hooks = HookSnapshot(button, textures)

    -- Own textures ("textured"): Forever's art hidden, metal frame from Media\Buttons shown.
    Set(t, Bars, "retailArt", false)
    t:Check(Bars:GetMode() == "textured", "retailArt aus, Modus nicht „textured“")
    t:Check(CountRetail(textures) == 0, "„textured“: Retail-Grafik nicht zurückgenommen")
    t:Check(button.comfyFrame and button.comfyFrame:IsShown()
        and button.comfyFrame:GetTexture() == MEDIA .. "Buttons\\Frame", "„textured“: eigener Rahmen fehlt")
    t:Check(button:GetNormalTexture():GetAlpha() == 0, "„textured“: Forevers Rahmen noch sichtbar")
    t:Check(button:GetHighlightTexture():GetTexture() == MEDIA .. "Buttons\\Highlight", "„textured“: Hover-Textur fehlt")

    -- A Blizzard SetAtlas now must stay Forever's art (owner inactive).
    if retailTexture then
        local name = originals[retailTexture]
        retailTexture:SetAtlas(name)
        t:Check(retailTexture:GetAtlas() == name, "Hook stellt trotz „textured“ auf Retail-Grafik um")
    end

    -- Flat square icons.
    Set(t, Bars, "squareIcons", true)
    t:Check(Bars:GetMode() == "square", "squareIcons an, Modus nicht „square“")
    t:Check(button.comfyRing and button.comfyRing:IsShown(), "„square“: Ring fehlt")
    t:Check(not button.comfyFrame:IsShown(), "„square“: Metallrahmen noch sichtbar")
    local left = button.icon:GetTexCoord()
    t:Check(left > 0, "„square“: Symbol nicht beschnitten")
    Set(t, Bars, "squareIcons", false)
    t:Check(select(1, button.icon:GetTexCoord()) == 0, "„square“ aus: Symbol bleibt beschnitten")
    t:Check(not button.comfyRing:IsShown(), "„square“ aus: Ring bleibt sichtbar")

    -- No Retail atlas data in this client: fallback to own textures even with retailArt on.
    Set(t, Bars, "retailArt", true)
    local atlasData = ns.retailAtlas
    ns.retailAtlas = nil
    Bars:Refresh()
    t:Check(not ns:HasRetailArt() and Bars:GetMode() == "textured", "ohne Atlas-Daten kein Rückfall auf „textured“")
    t:Check(CountRetail(textures) == 0 and button.comfyFrame:IsShown(), "ohne Atlas-Daten: eigener Rahmen fehlt")
    ns.retailAtlas = atlasData
    Bars:Refresh()
    t:Check(Bars:GetMode() == "retail" and CountRetail(textures) > 0, "Atlas-Daten zurück: keine Retail-Grafik")
    t:Check(not button.comfyFrame:IsShown(), "zurück auf Retail: eigener Rahmen bleibt sichtbar")
    t:Check(button:GetNormalTexture():GetAlpha() == 1, "zurück auf Retail: Forevers Rahmen bleibt unsichtbar")

    -- Module off: everything back to Forever's art, hotkey font restored.
    ns:SetModuleEnabled("Bars", false)
    t:Advance(0.1)
    t:Check(CountRetail(textures) == 0, "Bars aus: Retail-Grafik bleibt")
    for texture, name in pairs(originals) do
        if name and not t.ns:IsSecret(name) then
            t:Check(texture:GetAtlas() == name, "Bars aus: Atlas nicht wiederhergestellt: " .. name)
        end
    end
    t:Check(select(3, button.HotKey:GetFont()) ~= "OUTLINE", "Bars aus: Umriss der Tastenbelegung bleibt")

    -- Off/on several times and in combat (the refresh waits for the end of the fight).
    for _ = 1, 3 do
        ns:SetModuleEnabled("Bars", true)
        t:Advance(0.1)
        ns:SetModuleEnabled("Bars", false)
        t:Advance(0.1)
    end
    t:Combat(true)
    ns:SetModuleEnabled("Bars", true)
    t:Check(CountRetail(textures) == 0, "Bars im Kampf eingeschaltet: Knöpfe sofort umgestaltet")
    t:Combat(false)
    t:Advance(0.5)
    t:Check(CountRetail(textures) > 0, "Bars nach dem Kampf nicht umgestaltet")
    t:Check(SameHooks(hooks, HookSnapshot(button, textures)), "Bars aus/an: Hooks doppelt gesetzt")
end

local function CheckFrames(t)
    local ns, env = t.ns, t.env
    local Frames = t:Module("Frames")
    if not t:Check(Frames.enabled and Frames:IsGroupActive("unitFrames"), "Frames: Einheitenfenster nicht aktiv") then
        return
    end
    local frame = env.PlayerFrame
    local textures = {}
    local function Collect(f)
        for _, texture in ipairs(RetailCandidates(t, f)) do
            textures[#textures + 1] = texture
        end
        for _, child in ipairs({ f:GetChildren() }) do
            Collect(child)
        end
    end
    Collect(frame)
    local before = CountRetail(textures)
    t:Check(before > 0, "PlayerFrame: keine Textur auf Retail-Grafik")
    CheckRetailFiles(t, textures, "PlayerFrame")
    local hooks = {}
    for index, texture in ipairs(textures) do
        hooks[index] = texture.SetAtlas
    end

    -- Group off: restored, and its re-apply hook stays quiet although Bars still owns Retail art.
    Set(t, Frames, "unitFrames", false)
    t:Check(CountRetail(textures) == 0, "Einheitenfenster aus: Retail-Grafik bleibt")
    t:Check(ns.retailArtActive, "Frames-Gruppe aus schaltet auch Bars' Retail-Grafik ab")
    for _, texture in ipairs(textures) do
        local atlas = texture:GetAtlas()
        if atlas and not ns:IsSecret(atlas) then
            texture:SetAtlas(atlas)
            t:Check(texture.comfyRetailAtlas == nil, "Hook einer abgeschalteten Gruppe stellt um: " .. atlas)
        end
    end

    for _ = 1, 3 do
        ns:SetModuleEnabled("Frames", false)
        t:Advance(0.1)
        ns:SetModuleEnabled("Frames", true)
        t:Advance(0.1)
    end
    Set(t, Frames, "unitFrames", true)
    t:Check(CountRetail(textures) == before, ("Einheitenfenster wieder an: %d statt %d Retail-Texturen")
        :format(CountRetail(textures), before))
    local same = true
    for index, texture in ipairs(textures) do
        same = same and hooks[index] == texture.SetAtlas
    end
    t:Check(same, "Frames aus/an: SetAtlas-Hooks doppelt gesetzt")

    -- Health fill: own flat texture while healthColor is on, Blizzard's atlas after switching off.
    local main = env.TargetFrame and env.TargetFrame.TargetFrameContent
        and env.TargetFrame.TargetFrameContent.TargetFrameContentMain
    local bar = main and main.HealthBarsContainer and main.HealthBarsContainer.HealthBar
    -- Blizzard sets the fill at runtime (TargetFrame.lua), which the simulator does not run: do it here.
    local fill
    if t:Check(bar ~= nil, "TargetFrame-Lebensleiste fehlt im Simulator") then
        bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
        fill = bar:GetStatusBarTexture()
        fill:SetAtlas("UI-HUD-UnitFrame-Target-PortraitOn-Bar-Health")
        Frames:ApplyHealthColor()
    end
    if fill then
        t:Check(fill:GetTexture() == MEDIA .. "Bars\\Health", "healthColor: eigene Füllung fehlt")
        fill:SetAtlas("UI-HUD-UnitFrame-Target-PortraitOn-Bar-Health")
        t:Check(fill:GetTexture() == MEDIA .. "Bars\\Health", "Blizzards SetAtlas überschreibt die eigene Füllung")
        Set(t, Frames, "healthColor", false)
        t:Check(fill:GetAtlas() == "UI-HUD-UnitFrame-Target-PortraitOn-Bar-Health",
            "healthColor aus: Blizzards Füllung nicht zurück")
        Set(t, Frames, "healthColor", true)
    end
end

return {
    name = "bars_frames",
    run = function(t)
        -- Another UI add-on owning a part: styling steps back on purpose (checked in 01b_compat).
        if t:Module("Bars") and not t.ns:GetConflict("actionBars") then
            CheckBars(t)
        end
        if t:Module("Frames") and not t.ns:GetConflict("unitFrames") then
            CheckFrames(t)
        end
    end,
}
