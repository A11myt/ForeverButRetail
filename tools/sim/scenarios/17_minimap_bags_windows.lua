-- Frames groups beyond unit frames (Modules/Frames/Minimap.lua, Bags.lua, Windows.lua): Retail atlases on
-- the minimap header buttons (and back on hover, when Blizzard re-sets them), Retail arrangement of the
-- header (zone, calendar, mail, addon button) with Edit Mode's "header underneath", waiting for the end of
-- a fight, bag and window art on show, load-on-demand windows, switching off/on without stacking hooks,
-- and stepping back for other UI add-ons (ElvUI, Bagnon, SexyMap/BasicMinimap; runs with dummies in run.sh;
-- the SexyMap dummy places the header buttons itself, and those anchors must survive every re-apply).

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

-- All textures of a frame tree, incl. button state textures (same idea as 16_bars_frames).
local function CollectTextures(frame, list)
    list = list or {}
    local regions = { frame:GetRegions() }
    for _, getter in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetHighlightTexture" }) do
        if frame[getter] then
            regions[#regions + 1] = frame[getter](frame)
        end
    end
    for _, region in ipairs(regions) do
        if region and region.GetObjectType and region:GetObjectType() == "Texture" then
            list[#list + 1] = region
        end
    end
    for _, child in ipairs({ frame:GetChildren() }) do
        CollectTextures(child, list)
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

-- Anchors as comparable text; relativeTo by identity.
local function Points(frame)
    local parts = {}
    for index = 1, frame:GetNumPoints() do
        local point, relativeTo, relativePoint, x, y = frame:GetPoint(index)
        parts[index] = ("%s>%s.%s(%s,%s)"):format(tostring(point), tostring(relativeTo), tostring(relativePoint),
            tostring(x), tostring(y))
    end
    return table.concat(parts, " ")
end

local function SameList(a, b)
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

-- Minimap --------------------------------------------------------------------------------------------

local function SwapTextures(env)
    local cluster = env.MinimapCluster
    local list = {}
    local function Add(texture)
        if texture and texture.comfySwapFrom then
            list[#list + 1] = texture
        end
    end
    for _, button in ipairs({ cluster.ZoneTextButton, cluster.Tracking and cluster.Tracking.Button,
        env.GameTimeFrame, env.AddonCompartmentFrame }) do
        if button then
            Add(button.StateTexture)
            Add(button.AddTexture)
        end
    end
    local mail = cluster.IndicatorFrame and cluster.IndicatorFrame.MailFrame
    Add(mail and mail.MailIcon)
    return list
end

-- Forever's atlas is gone: Retail file/atlas or (header button) no texture at all.
local function ShowsForever(texture)
    local atlas = texture:GetAtlas()
    return atlas ~= nil and atlas:lower() == texture.comfySwapFrom
end

local function LayoutFrames(env)
    local cluster = env.MinimapCluster
    return {
        zone = cluster.ZoneTextButton,
        calendar = env.GameTimeFrame,
        indicator = cluster.IndicatorFrame,
        compartment = env.AddonCompartmentFrame,
    }
end

local function LayoutSnapshot(env)
    local snapshot = {}
    for key, frame in pairs(LayoutFrames(env)) do
        snapshot[key] = Points(frame) .. (" %dx%d"):format(frame:GetWidth(), frame:GetHeight())
    end
    return snapshot
end

local function CheckLayout(t, expected, label)
    local now = LayoutSnapshot(t.env)
    for key, value in pairs(expected) do
        t:Check(now[key] == value, ("%s: %s steht an %s statt %s"):format(label, key, now[key], value))
    end
end

local function IsArranged(env)
    local zone = env.MinimapCluster.ZoneTextButton
    local point, relativeTo, relativePoint, x, y = zone:GetPoint(1)
    return point == "BOTTOM" and relativeTo == env.Minimap and relativePoint == "TOP" and x == -10 and y == 26
        and zone:GetWidth() == 175 and zone:GetHeight() == 12
end

local function MinimapHooks(env, textures)
    local cluster = env.MinimapCluster
    local snapshot = { cluster.SetHeaderUnderneath, cluster.UpdateMinimapConfig, env.MiniMapIndicatorFrame_UpdatePosition }
    for _, texture in ipairs(textures) do
        snapshot[#snapshot + 1] = texture.SetAtlas
    end
    return snapshot
end

-- Header buttons a minimap add-on places itself (the SexyMap dummy does so after login); the indicator
-- is left out because Blizzard's own MiniMapIndicatorFrame_UpdatePosition re-anchors it.
local function OwnedSnapshot(env)
    local snapshot = {}
    for key, frame in pairs(LayoutFrames(env)) do
        if key ~= "indicator" then
            snapshot[key] = Points(frame) .. (" %dx%d"):format(frame:GetWidth(), frame:GetHeight())
        end
    end
    return snapshot
end

local function CheckMinimapSteppedBack(t)
    local ns, env = t.ns, t.env
    local Frames = t:Module("Frames")
    local conflict = tostring(ns:GetConflict("minimap"))
    t:Check(#SwapTextures(env) == 0 or not SwapTextures(env)[1].comfySwapped,
        "Minimap trotz Konflikt umgestaltet (" .. conflict .. ")")
    t:Check(not IsArranged(env), "Minimap-Kopfleiste trotz Konflikt in Retail-Anordnung")
    t:Check(env.MinimapCompassTexture.comfyRetailAtlas == nil, "Minimap-Ring trotz Konflikt mit Retail-Grafik")

    -- Everything that would re-arrange without the conflict: the other add-on's anchors must survive it.
    -- With the SexyMap dummy they are known (fixtures/compat/SexyMap/Buttons.lua), otherwise Blizzard's.
    local owned = OwnedSnapshot(env)
    if t:Loaded("SexyMap") then
        local minimap = tostring(env.Minimap)
        owned = {
            zone = ("TOP>%s.TOP(0,18) 140x14"):format(minimap),
            calendar = ("TOPRIGHT>%s.TOPRIGHT(6,6) 24x24"):format(minimap),
            compartment = ("BOTTOMRIGHT>%s.BOTTOMRIGHT(4,-4) 20x20"):format(minimap),
        }
    end
    local function Keep(label)
        local now = OwnedSnapshot(env)
        for key, value in pairs(owned) do
            t:Check(now[key] == value, ("%s (%s): %s verschoben auf %s statt %s"):format(label, conflict, key,
                now[key], value))
        end
    end
    Keep("nach dem Login")
    if env.MiniMapIndicatorFrame_UpdatePosition then
        env.MiniMapIndicatorFrame_UpdatePosition()
        t:Advance(0.1)
        Keep("MiniMapIndicatorFrame_UpdatePosition")
    end
    Set(t, Frames, "minimapButtons", false)
    Set(t, Frames, "minimapButtons", true)
    Keep("minimapButtons aus/an")
    Set(t, Frames, "minimap", false)
    Set(t, Frames, "minimap", true)
    Keep("minimap aus/an")
    ns:SetModuleEnabled("Frames", false)
    t:Advance(0.1)
    ns:SetModuleEnabled("Frames", true)
    t:Advance(0.1)
    Keep("Frames aus/an")
    t:Combat(true)
    Set(t, Frames, "minimapButtons", false)
    Set(t, Frames, "minimapButtons", true)
    t:Combat(false)
    t:Advance(0.5)
    Keep("nach dem Kampf")
end

local function CheckMinimap(t)
    local ns, env = t.ns, t.env
    local Frames = t:Module("Frames")
    local cluster = env.MinimapCluster
    if not t:Check(cluster and cluster.ZoneTextButton and env.GameTimeFrame, "MinimapCluster/ZoneTextButton fehlt") then
        return
    end
    local textures = SwapTextures(env)
    t:Check(#textures >= 5, ("nur %d Minimap-Knopftexturen erfasst"):format(#textures))

    -- Retail art: every Forever header atlas swapped, the ring at Retail size.
    for _, texture in ipairs(textures) do
        t:Check(texture.comfySwapped and not ShowsForever(texture),
            "Minimap: Forever-Atlas nicht getauscht: " .. texture.comfySwapFrom)
    end
    local compass = env.MinimapCompassTexture
    t:Check(compass.comfyRetailAtlas == "ui-hud-minimap-frame", "Minimap-Ring ohne Retail-Grafik")
    t:Check(compass:GetWidth() == 215 and compass:GetHeight() == 226,
        ("Minimap-Ring %dx%d statt 215x226"):format(compass:GetWidth(), compass:GetHeight()))
    t:Check(Frames.MinimapArt.Describe():find("header=%a+") and not Frames.MinimapArt.Describe():find("header=none"),
        "Retail-Kopfleiste fehlt")

    -- Hover/press: the Camelot mixins re-set Forever's atlas, the hook swaps it straight back; the
    -- calendar's hover overlay follows its state texture.
    for _, texture in ipairs(textures) do
        texture:SetAtlas(texture.comfySwapFrom)
        t:Check(not ShowsForever(texture), "Hover stellt Forever-Atlas zurück: " .. texture.comfySwapFrom)
    end
    local add = env.GameTimeFrame.AddTexture
    if add and add.comfySwapFrom then
        env.GameTimeFrame.StateTexture:SetAtlas(env.GameTimeFrame.StateTexture.comfySwapFrom)
        t:Check(not ShowsForever(add), "Kalender: Hover-Overlay zeigt wieder Forevers Atlas")
    end

    -- Arrangement: Blizzard's layout is what "buttons off" leaves behind; on/off must round-trip exactly.
    t:Check(IsArranged(env), "Minimap-Kopfleiste nicht in Retail-Anordnung")
    Set(t, Frames, "minimapButtons", false)
    t:Check(not IsArranged(env), "minimapButtons aus: Kopfleiste bleibt in Retail-Anordnung")
    local blizzard = LayoutSnapshot(env)
    Set(t, Frames, "minimapButtons", true)
    t:Check(IsArranged(env), "minimapButtons an: keine Retail-Anordnung")
    -- Blizzard's anchors differ from the Retail ones, so "off" must really put each frame back.
    local arranged = LayoutSnapshot(env)
    for key, value in pairs(arranged) do
        t:Check(value ~= blizzard[key], "minimapButtons aus: " .. key .. " bleibt in Retail-Anordnung")
    end
    t:Check(Points(env.GameTimeFrame):find("LEFT>" .. tostring(cluster.ZoneTextButton) .. ".RIGHT", 1, true) ~= nil,
        "Kalender nicht rechts an der Zonenleiste")
    Set(t, Frames, "minimapButtons", false)
    CheckLayout(t, blizzard, "minimapButtons aus/an/aus")
    -- Art and arrangement are independent.
    for _, texture in ipairs(textures) do
        t:Check(texture.comfySwapped, "minimapButtons aus nimmt Retail-Grafik zurück: " .. texture.comfySwapFrom)
    end
    Set(t, Frames, "minimapButtons", true)

    -- Edit Mode "header underneath": Blizzard owns the header, only our calendar anchor/zone size go back.
    cluster:SetHeaderUnderneath(true)
    t:Advance(0.1)
    t:Check(Frames.MinimapArt.Describe():find("underneath=true", 1, true) ~= nil, "Kopfleiste unten nicht erkannt")
    local now = LayoutSnapshot(env)
    t:Check(now.calendar == blizzard.calendar, "Kopfleiste unten: Kalender nicht zurück an Blizzards Anker")
    t:Check(not IsArranged(env), "Kopfleiste unten: Zonenleiste behält Retail-Größe")
    Set(t, Frames, "minimapButtons", false)
    Set(t, Frames, "minimapButtons", true)
    t:Check(LayoutSnapshot(env).calendar == blizzard.calendar, "Kopfleiste unten: Option an ordnet trotzdem an")
    cluster:SetHeaderUnderneath(false)
    t:Advance(0.1)
    t:Check(IsArranged(env), "Kopfleiste wieder oben: keine Retail-Anordnung")

    -- In combat the arrangement waits (RunOutOfCombat), textures switch immediately.
    t:Combat(true)
    Set(t, Frames, "minimapButtons", false)
    t:Check(IsArranged(env), "minimapButtons im Kampf: Anordnung sofort geändert")
    t:Combat(false)
    t:Advance(0.5)
    CheckLayout(t, blizzard, "nach dem Kampf")
    Set(t, Frames, "minimapButtons", true)

    local hooks = MinimapHooks(env, textures)

    -- Art off: Forever's atlases, Forever's ring size; Blizzard's re-set stays Forever's.
    Set(t, Frames, "minimap", false)
    for _, texture in ipairs(textures) do
        t:Check(not texture.comfySwapped and ShowsForever(texture),
            "minimap aus: Forever-Atlas nicht zurück: " .. texture.comfySwapFrom)
        texture:SetAtlas(texture.comfySwapFrom)
        t:Check(ShowsForever(texture), "minimap aus: Hook tauscht trotzdem: " .. texture.comfySwapFrom)
    end
    t:Check(compass.comfyRetailAtlas == nil and not compass.comfyResized, "minimap aus: Ring bleibt Retail")
    t:Check(IsArranged(env), "minimap aus: Anordnung (eigene Option) mit abgeschaltet")
    t:Check(Frames.MinimapArt.Describe():find("art=false", 1, true) ~= nil, "minimap aus: Describe meldet art=true")
    -- Blizzard re-applies the ring (rotate option): no Retail size while off.
    cluster:UpdateMinimapConfig()
    t:Check(not compass.comfyResized, "minimap aus: UpdateMinimapConfig setzt Retail-Größe")
    Set(t, Frames, "minimap", true)
    for _, texture in ipairs(textures) do
        t:Check(texture.comfySwapped and not ShowsForever(texture), "minimap wieder an: nicht getauscht: "
            .. texture.comfySwapFrom)
    end

    -- Module off: everything Blizzard's, off/on repeatedly without a second hook.
    ns:SetModuleEnabled("Frames", false)
    t:Advance(0.1)
    CheckLayout(t, blizzard, "Frames aus")
    t:Check(not textures[1].comfySwapped, "Frames aus: Minimap-Grafik bleibt")
    for _ = 1, 3 do
        ns:SetModuleEnabled("Frames", true)
        t:Advance(0.1)
        ns:SetModuleEnabled("Frames", false)
        t:Advance(0.1)
    end
    ns:SetModuleEnabled("Frames", true)
    t:Advance(0.1)
    t:Check(IsArranged(env) and textures[1].comfySwapped, "Frames wieder an: Minimap nicht umgestaltet")
    t:Check(SameList(hooks, MinimapHooks(env, textures)), "Minimap aus/an: Hooks doppelt gesetzt")
    t:Check(#SwapTextures(env) == #textures, "Minimap aus/an: Texturen doppelt erfasst")
end

-- Bags -------------------------------------------------------------------------------------------------

local function CheckBags(t)
    local env = t.env
    local Frames = t:Module("Frames")
    local bag = env.ContainerFrameCombinedBags
    if not t:Check(bag ~= nil, "ContainerFrameCombinedBags fehlt") then
        return
    end
    local conflict = t.ns:GetConflict("bags")
    if conflict then
        t:Show("ContainerFrameCombinedBags")
        t:Check(CountRetail(CollectTextures(bag)) == 0, "Taschen trotz Konflikt umgestaltet (" .. conflict .. ")")
        t:Check(not bag.comfyBagHooked, "Taschen trotz Konflikt gehookt (" .. conflict .. ")")
        t:Hide("ContainerFrameCombinedBags")
        return
    end
    t:Check(bag.comfyBagHooked and env.ContainerFrame1.comfyBagHooked, "Taschenfenster nicht überwacht")
    local textures = CollectTextures(bag)
    t:Show("ContainerFrameCombinedBags")
    local before = CountRetail(textures)
    t:Check(before > 0, "Taschen: keine Textur auf Retail-Grafik")
    local hooks = { bag.UpdateItemLayout, bag.UpdateFrameSize }

    Set(t, Frames, "bags", false)
    t:Check(CountRetail(textures) == 0, "bags aus: Retail-Grafik bleibt")
    -- Re-opening while off (OnShow hook stays installed) must not restyle.
    t:Hide("ContainerFrameCombinedBags")
    t:Show("ContainerFrameCombinedBags")
    t:Check(CountRetail(textures) == 0, "bags aus: Öffnen gestaltet wieder um")
    if bag.UpdateItemLayout then
        bag:UpdateItemLayout()
        t:Check(CountRetail(textures) == 0, "bags aus: UpdateItemLayout gestaltet wieder um")
    end
    for _ = 1, 3 do
        Set(t, Frames, "bags", true)
        Set(t, Frames, "bags", false)
    end
    Set(t, Frames, "bags", true)
    t:Check(CountRetail(textures) == before, ("bags wieder an: %d statt %d Retail-Texturen")
        :format(CountRetail(textures), before))
    t:Check(SameList(hooks, { bag.UpdateItemLayout, bag.UpdateFrameSize }), "Taschen aus/an: Hooks doppelt gesetzt")
    t:Hide("ContainerFrameCombinedBags")
end

-- Windows ----------------------------------------------------------------------------------------------

local function CheckWindows(t)
    local env = t.env
    local Frames = t:Module("Frames")
    local window = env.CharacterFrame
    if not t:Check(window ~= nil, "CharacterFrame fehlt") then
        return
    end
    local textures = CollectTextures(window)
    local conflict = t.ns:GetConflict("windows")
    t:Show("CharacterFrame")
    if conflict then
        t:Check(CountRetail(textures) == 0, "Fenster trotz Konflikt umgestaltet (" .. conflict .. ")")
        t:Hide("CharacterFrame")
        return
    end
    -- Applied on show (lists/tabs are built then).
    local before = CountRetail(textures)
    t:Check(window.comfyWindowHooked and before > 0, "Charakterfenster beim Öffnen nicht umgestaltet")

    Set(t, Frames, "windows", false)
    t:Check(CountRetail(textures) == 0, "windows aus: Charakterfenster bleibt Retail")
    t:Hide("CharacterFrame")
    t:Show("CharacterFrame")
    t:Check(CountRetail(textures) == 0, "windows aus: Öffnen gestaltet wieder um")
    t:Hide("CharacterFrame")

    -- Closed windows are styled when they open, not on switching on.
    Set(t, Frames, "windows", true)
    t:Show("CharacterFrame")
    t:Check(CountRetail(textures) == before, ("windows wieder an: %d statt %d Retail-Texturen")
        :format(CountRetail(textures), before))
    t:Hide("CharacterFrame")

    -- Load-on-demand window: watched as soon as its add-on loads.
    local trainer = env.ClassTrainerFrame
    if trainer then
        env.C_AddOns.LoadAddOn("Blizzard_TrainerUI")
        t:Advance(0.1)
        if env.C_AddOns.IsAddOnLoaded("Blizzard_TrainerUI") then
            t:Check(trainer.comfyWindowHooked, "Lehrerfenster nach dem Laden nicht überwacht")
        end
    end
end

return {
    name = "minimap_bags_windows",
    run = function(t)
        local Frames = t:Module("Frames")
        if not (Frames and Frames.enabled and t.ns:HasRetailArt()) then
            return
        end
        if t.ns:GetConflict("minimap") then
            CheckMinimapSteppedBack(t)
        else
            CheckMinimap(t)
        end
        CheckBags(t)
        CheckWindows(t)
    end,
}
