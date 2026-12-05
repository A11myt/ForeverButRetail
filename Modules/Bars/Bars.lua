local addonName, ns = ...

-- Retail look for the HUD bars. Styling lives in ButtonStyle.lua and HudArt.lua;
-- this file holds settings, button lists and when to (re)apply.
local Bars = ns:RegisterModule("Bars", {
    defaults = {
        modernButtons = true,
        retailArt = true,
        squareIcons = false,
        styleBags = true,
        hideBarArt = true,
        hideEndCaps = true,
        gryphons = "retail",
        cleanMicroMenu = true,
        modernXPBar = true,
        xpColor = true,
        xpText = true,
    },
    options = {
        { type = "header", label = "Bars_HeaderButtons" },
        { key = "modernButtons", label = "Bars_OptModern", tooltip = "Bars_OptModernTip" },
        { key = "retailArt", label = "Bars_OptRetailArt", tooltip = "Bars_OptRetailArtTip",
            parent = "modernButtons", disabled = function(m) return not m.db.modernButtons or not ns:HasRetailArt() end },
        { key = "squareIcons", label = "Bars_OptSquare", tooltip = "Bars_OptSquareTip",
            parent = "modernButtons", disabled = function(m) return not m.db.modernButtons end },
        { key = "styleBags", label = "Bars_OptBags", tooltip = "Bars_OptBagsTip",
            parent = "modernButtons", disabled = function(m) return not m.db.modernButtons end },
        { type = "header", label = "Bars_HeaderHud" },
        { key = "hideBarArt", label = "Bars_OptBarArt", tooltip = "Bars_OptBarArtTip" },
        -- Forever's own end caps stay hidden (hideEndCaps); the Retail ones come from HudArt.
        { type = "select", key = "gryphons", label = "Bars_OptGryphons", tooltip = "Bars_OptGryphonsTip",
            values = { { "retail", "Bars_GryphonsRetail" }, { "none", "Bars_GryphonsNone" } } },
        { key = "cleanMicroMenu", label = "Bars_OptMicro", tooltip = "Bars_OptMicroTip" },
        { key = "modernXPBar", label = "Bars_OptXP", tooltip = "Bars_OptXPTip" },
        { key = "xpColor", label = "Bars_OptXPColor", tooltip = "Bars_OptXPColorTip" },
        { key = "xpText", label = "Bars_OptXPText", tooltip = "Bars_OptXPTextTip" },
        { type = "description", label = "Bars_HudNote" },
    },
})

local ACTION_BARS = {
    { prefix = "ActionButton", count = 12 },
    { prefix = "MultiBarBottomLeftButton", count = 12 },
    { prefix = "MultiBarBottomRightButton", count = 12 },
    { prefix = "MultiBarRightButton", count = 12 },
    { prefix = "MultiBarLeftButton", count = 12 },
    { prefix = "MultiBar5Button", count = 12 },
    { prefix = "MultiBar6Button", count = 12 },
    { prefix = "MultiBar7Button", count = 12 },
    { prefix = "PetActionButton", count = 10 },
    { prefix = "StanceButton", count = 10 },
}

local BAG_BUTTONS = {
    "MainMenuBarBackpackButton",
    "CharacterBag0Slot",
    "CharacterBag1Slot",
    "CharacterBag2Slot",
    "CharacterBag3Slot",
    "CharacterReagentBag0Slot",
    "KeyRingButton",
}

local function ForEachActionButton(callback)
    for _, bar in ipairs(ACTION_BARS) do
        for i = 1, bar.count do
            local button = _G[bar.prefix .. i]
            if button then
                callback(button)
            end
        end
    end
end

local function ForEachBagButton(callback)
    for _, name in ipairs(BAG_BUTTONS) do
        local button = _G[name]
        if button then
            callback(button)
        end
    end
end

-- "retail" = original Retail files (needs Data/RetailAtlas.lua), "textured" = own Media art, "square" = flat.
function Bars:GetMode()
    if self.db.squareIcons then
        return "square"
    end
    if self.db.retailArt and ns:HasRetailArt() then
        return "retail"
    end
    return "textured"
end

-- Buttons are styled unless off or another add-on (Bartender, ElvUI, Masque, ...) skins them (Core/Compat.lua).
function Bars:StylesButtons()
    return self.enabled and self.db.modernButtons and not ns:GetConflict("actionBars")
end

function Bars:UsesRetailArt()
    return self:StylesButtons() and self:GetMode() == "retail"
end

function Bars:StyleActionButton(button)
    if self:StylesButtons() then
        self.ButtonStyle.Apply(button, self:GetMode())
    else
        self.ButtonStyle.Restore(button)
    end
end

function Bars:StyleBagButton(button)
    if self:StylesButtons() and self.db.styleBags then
        self.ButtonStyle.Apply(button, self:GetMode())
    else
        self.ButtonStyle.Restore(button)
    end
end

-- Blizzard re-applies its art in UpdateButtonArt (e.g. after Edit Mode changes); re-style afterwards.
function Bars:HookButtons()
    if self.hooked then
        return
    end
    self.hooked = true
    ForEachActionButton(function(button)
        if button.UpdateButtonArt then
            hooksecurefunc(button, "UpdateButtonArt", function(b)
                Bars:StyleActionButton(b)
            end)
        end
    end)
end

function Bars:ApplyHud()
    local active = self.enabled and not ns:GetConflict("hud")
    local db = self.db
    local retail = self:UsesRetailArt()
    self.Hud.ApplyRetailArt(retail)
    self.Hud.ApplyBarArt(active and db.hideBarArt)
    self.Hud.ApplyEndCaps(active and db.hideEndCaps)
    self.Hud.ApplyGryphons(active and db.gryphons == "retail")
    self.Hud.ApplyMicroMenu(active and db.cleanMicroMenu)
    self.Hud.ApplyXPBar(active and db.modernXPBar)
    self.Hud.ApplyXPColor(active and db.xpColor)
    self.Hud.ApplyXPText(active and db.xpText)
end

function Bars:Refresh()
    -- Set first: restoring Forever art must not be caught by the Retail re-apply hooks.
    ns:SetRetailArtOwner("Bars", self:UsesRetailArt())
    ForEachActionButton(function(button)
        Bars:StyleActionButton(button)
    end)
    ForEachBagButton(function(button)
        Bars:StyleBagButton(button)
    end)
    self:ApplyHud()
end

-- Creating textures on secure buttons is kept out of combat to be safe.
local function RefreshSafely(key)
    ns:RunOutOfCombat(function()
        Bars:HookButtons()
        Bars:Refresh()
    end, key)
end

-- Pandaren choose their faction later: switch gryphon/wyvern then. Registered here, because
-- disabling the module unregisters all its events.
local function OnFactionChosen()
    Bars.Hud.ApplyGryphons(Bars.db.gryphons == "retail")
end

function Bars:OnEnable()
    ns:RegisterEvent("NEUTRAL_FACTION_SELECT_RESULT", self, OnFactionChosen)
    RefreshSafely("Bars:Enable")
end

function Bars:OnDisable()
    RefreshSafely("Bars:Disable")
end


function Bars:OnOptionChanged()
    RefreshSafely("Bars:Refresh")
end
