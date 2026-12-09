local addonName, ns = ...

-- Retail art for Blizzard's windows (character, merchant, quest, mail, trainer, …). Forever uses
-- Retail's window templates (ButtonFrameTemplate/PortraitFrameTemplate) with repainted art: the
-- textures get the Retail files back (Core/RetailArt.lua), the metal frame its Retail sizes and
-- offsets (NineSlice.lua). Textures only, nothing is moved or shown/hidden.
local Frames = ns:GetModule("Frames")
local WindowArt = {}
Frames.WindowArt = WindowArt

local OWNER = Frames.GetArtOwner("windows")

-- [load-on-demand add-on or "" for always loaded] = window names. Windows with their own Forever-only
-- art (achievements, talents/spellbook with the Talents overlay) are left out, and the collections:
-- their appearance panel (progress bar, class dropdown) broke with Retail parts and also moves into the
-- transmogrifier window (2026-11-10).
local WINDOWS = {
    [""] = {
        "CharacterFrame", "FriendsFrame", "MerchantFrame", "QuestFrame", "GossipFrame", "MailFrame",
        "BankFrame", "DressUpFrame", "TradeFrame", "ItemTextFrame", "TabardFrame", "PetitionFrame",
        "StableFrame",
    },
    Blizzard_TrainerUI = { "ClassTrainerFrame" },
    Blizzard_Professions = { "ProfessionsFrame" },
    Blizzard_InspectUI = { "InspectFrame" },
    Blizzard_AuctionHouseUI = { "AuctionHouseFrame" },
    Blizzard_Communities = { "CommunitiesFrame" },
    Blizzard_MacroUI = { "MacroFrame" },
    Blizzard_ItemSocketingUI = { "ItemSocketingFrame" },
    -- Forever's premade Group Finder (the "eye", vanilla-style LFG) loads on demand for camelot.
    Blizzard_GroupFinder_VanillaStyle = { "LFGParentFrame" },
}

local active = false

local function ApplyFrame(frame)
    if active then
        ns:RetailizeFrame(frame, true, OWNER)
    else
        ns:RestoreFrame(frame, true)
    end
    -- Nested windows (e.g. the ignore list in FriendsFrame) have their own metal frame.
    Frames.NineSlice.UpdateTree(frame, active)
end

-- Lists and tabs build their rows when the window opens, so the art is applied on every show.
local function OnShow(frame)
    if active then
        ns:SafeCall(ApplyFrame, frame)
    end
end

local function WatchWindow(frame)
    if frame.comfyWindowHooked then
        return
    end
    frame.comfyWindowHooked = true
    ns:HookScript(frame, "OnShow", OnShow)
end

local function ApplyWindows(names)
    for _, name in ipairs(names) do
        local frame = _G[name]
        if frame and frame.HookScript then
            if active then
                WatchWindow(frame)
            end
            if (active and frame:IsShown()) or (not active and frame.comfyWindowHooked) then
                ApplyFrame(frame)
            end
        end
    end
end

local function IsLoaded(addon)
    return addon == "" or (C_AddOns.IsAddOnLoaded(addon) and true or false)
end

function WindowArt.Apply(enabled)
    active = enabled and true or false
    ns:SetRetailArtOwner(OWNER, active)
    for addon, names in pairs(WINDOWS) do
        if IsLoaded(addon) then
            ApplyWindows(names)
        end
    end
end

-- Load-on-demand windows (trainer, professions, …) appear later.
ns:RegisterEvent("ADDON_LOADED", WindowArt, function(_, _, loaded)
    local names = WINDOWS[loaded]
    if names and active then
        ApplyWindows(names)
    end
end)

-- Convenience opener for Forever's premade Group Finder (the vanilla-style "eye", in retail bound to I).
-- /fbr groups or /fbr lfg loads the on-demand Blizzard add-on and opens the Browse tab (find groups).
local function OpenGroupFinder()
    if C_AddOns and C_AddOns.LoadAddOn then
        ns:SafeCall(C_AddOns.LoadAddOn, "Blizzard_GroupFinder_VanillaStyle")
    end
    if type(LFGVanilla_ShowFrame) == "function" then
        ns:SafeCall(LFGVanilla_ShowFrame, 2)
    else
        ns:Print(ns.L["GroupFinderUnavailable"])
    end
end
ns:RegisterSlashCommand("groups", OpenGroupFinder)
