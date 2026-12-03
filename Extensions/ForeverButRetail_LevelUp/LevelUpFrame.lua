local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

local L = ns.L
local LevelUp = ns:GetModule("LevelUp")

local WIDTH = 520
local GOLD = { 1, 0.82, 0 }
local TRAINER_COLOR = { 0.4, 0.8, 1 }

-- Atlases of Blizzard's own level-up toast (Blizzard_FrameXML/EventToastManager.xml).
local ART = {
    bar = "levelup-bar-gold",
    glow = "levelup-glow-gold",
    dot = "levelup-dot-gold",
}

-- Horizontal band that fades out to both sides (Retail banner look), built from two gradients.
local function CreateFadedBand(parent, layer, height, r, g, b, alpha)
    local clear = CreateColor(r, g, b, 0)
    local solid = CreateColor(r, g, b, alpha)
    local left = parent:CreateTexture(nil, layer)
    left:SetColorTexture(1, 1, 1, 1)
    left:SetSize(WIDTH / 2, height)
    left:SetGradient("HORIZONTAL", clear, solid)
    local right = parent:CreateTexture(nil, layer)
    right:SetColorTexture(1, 1, 1, 1)
    right:SetSize(WIDTH / 2, height)
    right:SetGradient("HORIZONTAL", solid, clear)
    right:SetPoint("LEFT", left, "RIGHT")
    return left, right
end

-- Retail art from Data/RetailAtlas.lua first, then the client's own atlas of the same name.
-- Returns false if neither exists, so the caller keeps the gradient look.
local function ApplyArt(texture, atlasName)
    if ns.SetRetailAtlas and ns:SetRetailAtlas(texture, atlasName, true) then
        return true
    end
    if C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(atlasName) then
        texture:SetAtlas(atlasName, true)
        return true
    end
    return false
end

local function CreateArt(frame)
    local art = {}
    art.top = frame:CreateTexture(nil, "BORDER", nil, 1)
    art.top:SetPoint("CENTER", frame, "TOP")
    art.bottom = frame:CreateTexture(nil, "BORDER", nil, 1)
    art.bottom:SetPoint("CENTER", frame, "BOTTOM")
    art.dot = frame:CreateTexture(nil, "BORDER", nil, 2)
    art.dot:SetPoint("CENTER", art.top)
    art.glow = frame:CreateTexture(nil, "ARTWORK")
    art.glow:SetPoint("CENTER", frame.level)
    art.glow:SetAlpha(0.6)
    frame.art = art
end

-- Decides once per banner build; the option can be toggled any time and applies on the next show.
local function ApplyStyle(frame, useRetail)
    local art = frame.art
    local ok = useRetail and ApplyArt(art.top, ART.bar) and ApplyArt(art.bottom, ART.bar)
    if ok then
        art.top:SetWidth(WIDTH)
        art.bottom:SetWidth(WIDTH)
        local hasDot = ApplyArt(art.dot, ART.dot)
        art.dot:SetShown(hasDot)
        local hasGlow = ApplyArt(art.glow, ART.glow)
        art.glow:SetShown(hasGlow)
        if hasGlow then
            art.glow:SetSize(WIDTH * 0.7, 110)
        end
    else
        art.dot:Hide()
        art.glow:Hide()
    end
    art.top:SetShown(ok)
    art.bottom:SetShown(ok)
    for _, line in ipairs(frame.goldLines) do
        line:SetShown(not ok)
    end
end

local function CreateText(frame, template, width)
    local text = frame:CreateFontString(nil, "OVERLAY", template)
    text:SetWidth(width or (WIDTH - 80))
    text:SetSpacing(3)
    return text
end

local function CreateBanner()
    local frame = CreateFrame("Frame", nil, UIParent)
    frame:SetSize(WIDTH, 200)
    -- Upper third of the screen, deliberately not centered – below Blizzard's own level-up toast
    -- (EventToastManagerFrame: TOP -190, at least 72 high), which shows at the same time.
    frame:SetPoint("TOP", UIParent, "TOP", 0, -290)
    frame:SetFrameStrata("HIGH")
    frame:EnableMouse(true)
    frame:SetScript("OnMouseDown", function() LevelUp:HideBanner() end)
    frame:Hide()

    local close = CreateFrame("Button", nil, frame, "UIPanelCloseButtonNoScripts")
    close:SetPoint("TOPRIGHT", -40, -6)
    close:SetScript("OnClick", function() LevelUp:HideBanner() end)

    frame.bands = { CreateFadedBand(frame, "BACKGROUND", 200, 0, 0, 0, 0.75) }
    frame.bands[1]:SetPoint("TOPLEFT")
    local topLeft, topRight = CreateFadedBand(frame, "BORDER", 2, GOLD[1], GOLD[2], GOLD[3], 0.9)
    topLeft:SetPoint("TOPLEFT")
    local bottomLeft, bottomRight = CreateFadedBand(frame, "BORDER", 2, GOLD[1], GOLD[2], GOLD[3], 0.9)
    bottomLeft:SetPoint("BOTTOMLEFT")
    frame.goldLines = { topLeft, topRight, bottomLeft, bottomRight }

    frame.title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    frame.title:SetPoint("TOP", 0, -14)
    frame.title:SetText(L["LevelUp_Title"])

    frame.level = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge4Outline")
    frame.level:SetPoint("TOP", frame.title, "BOTTOM", 0, -4)

    frame.gains = CreateText(frame, "GameFontHighlight")
    frame.gains:SetPoint("TOP", frame.level, "BOTTOM", 0, -8)

    frame.talents = CreateText(frame, "GameFontNormal")
    frame.trainerHeader = CreateText(frame, "GameFontNormal")
    frame.trainerHeader:SetText(L["LevelUp_Trainer"])
    frame.trainerHeader:SetTextColor(TRAINER_COLOR[1], TRAINER_COLOR[2], TRAINER_COLOR[3])
    frame.trainerCount = CreateText(frame, "GameFontHighlight")
    frame.trainerSpells = CreateText(frame, "GameFontHighlightSmall")

    CreateArt(frame)

    frame.fadeIn = frame:CreateAnimationGroup()
    local alphaIn = frame.fadeIn:CreateAnimation("Alpha")
    alphaIn:SetFromAlpha(0)
    alphaIn:SetToAlpha(1)
    alphaIn:SetDuration(0.4)

    frame.fadeOut = frame:CreateAnimationGroup()
    local alphaOut = frame.fadeOut:CreateAnimation("Alpha")
    alphaOut:SetFromAlpha(1)
    alphaOut:SetToAlpha(0)
    alphaOut:SetDuration(0.6)
    frame.fadeOut:SetScript("OnFinished", function() frame:Hide() end)
    return frame
end

local function FormatTalentLine(info)
    local hint = info.talentHint
    if hint and hint.done then
        return L["LevelUp_TalentPathDone"]:format(hint.tree or "?")
    elseif hint then
        return L["LevelUp_TalentHint"]:format(hint.step or "?", hint.tree or "?")
    elseif info.talents > 0 then
        return L["LevelUp_Talents"]:format(info.talents)
    end
end

local function FormatTrainerCount(trainer)
    if trainer.buy > 0 then
        return L["LevelUp_TrainerCountBuy"]:format(trainer.count, trainer.buy)
    end
    return L["LevelUp_TrainerCount"]:format(trainer.count)
end

local function FormatTrainerSpells(trainer)
    local parts = {}
    for _, spell in ipairs(trainer.spells) do
        local color = spell.color
        if color then
            parts[#parts + 1] = ("|cff%02x%02x%02x%s|r"):format(math.floor(color[1] * 255),
                math.floor(color[2] * 255), math.floor(color[3] * 255), spell.name)
        else
            parts[#parts + 1] = spell.name
        end
    end
    if trainer.count > #trainer.spells then
        parts[#parts + 1] = "..."
    end
    return table.concat(parts, ", ")
end

-- Shows text below anchor (or hides it) and returns the new anchor and the added height.
local function PlaceLine(fontString, anchor, text, gap)
    fontString:SetShown(text ~= nil)
    if not text then
        return anchor, 0
    end
    fontString:SetText(text)
    fontString:ClearAllPoints()
    fontString:SetPoint("TOP", anchor, "BOTTOM", 0, -gap)
    return fontString, gap + fontString:GetStringHeight()
end

-- Lays out the optional sections top-down and returns the total height.
local function LayoutContent(frame, info)
    local height = 14 + frame.title:GetStringHeight() + 4 + frame.level:GetStringHeight()
        + 8 + frame.gains:GetStringHeight() + 20
    local anchor, added = PlaceLine(frame.talents, frame.gains, FormatTalentLine(info), 8)
    height = height + added

    local trainer = info.trainer
    anchor, added = PlaceLine(frame.trainerHeader, anchor, trainer and L["LevelUp_Trainer"], 12)
    height = height + added
    anchor, added = PlaceLine(frame.trainerCount, anchor, trainer and FormatTrainerCount(trainer), 3)
    height = height + added
    local spellText = trainer and #trainer.spells > 0 and FormatTrainerSpells(trainer) or nil
    local _, lastAdded = PlaceLine(frame.trainerSpells, anchor, spellText, 3)
    return height + lastAdded
end

local function ResizeBands(frame, height)
    frame:SetHeight(height)
    for _, band in ipairs(frame.bands) do
        band:SetHeight(height)
    end
end

-- info = { level, gains, talents, talentHint, trainer } (built by LevelUp:Present).
function LevelUp:ShowBanner(info)
    self.banner = self.banner or CreateBanner()
    local frame = self.banner
    ApplyStyle(frame, self.db.retailArt)
    frame.level:SetText(info.level)
    frame.gains:SetText(table.concat(info.gains, "    "))
    ResizeBands(frame, LayoutContent(frame, info))

    frame.fadeOut:Stop()
    frame:SetAlpha(1)
    frame:Show()
    frame.fadeIn:Play()

    -- Token so an older timer cannot close a newer banner.
    self.bannerToken = (self.bannerToken or 0) + 1
    local token = self.bannerToken
    C_Timer.After(self.db.duration, function()
        if self.bannerToken == token then
            self:HideBanner()
        end
    end)
end

function LevelUp:HideBanner()
    local frame = self.banner
    if frame and frame:IsShown() and not frame.fadeOut:IsPlaying() then
        frame.fadeOut:Play()
    end
end
