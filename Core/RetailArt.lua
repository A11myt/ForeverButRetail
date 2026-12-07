local addonName, ns = ...

-- Forever keeps the original Retail HUD texture files but maps the Retail atlas names to its own
-- classic art. ns.retailAtlas (Data/RetailAtlas.lua, generated from the Retail client) holds the
-- original file IDs and coordinates, so a texture can be pointed back at the Retail art.
-- Only textures are touched (SetTexture/SetTexCoord) – safe on secure frames and in combat.
--
-- Every retailized texture remembers its owner (a module name). Re-apply hooks only act while
-- that owner has Retail art switched on (ns:SetRetailArtOwner), so modules don't interfere.

local FILE, WIDTH, HEIGHT, LEFT, RIGHT, TOP, BOTTOM = 1, 2, 3, 4, 5, 6, 7
local BUTTON_ATLAS_SETTERS = { "SetNormalAtlas", "SetPushedAtlas", "SetHighlightAtlas", "SetCheckedAtlas", "SetDisabledAtlas" }
local BUTTON_TEXTURE_GETTERS = { "GetNormalTexture", "GetPushedTexture", "GetHighlightTexture", "GetCheckedTexture", "GetDisabledTexture" }

local activeOwners = {}
-- True while we call SetAtlas ourselves (restore/fallback), so our own hooks ignore it.
local suspended = false

-- For the self-test: true if any module currently uses Retail art.
ns.retailArtActive = false

function ns:SetRetailArtOwner(owner, active)
    activeOwners[owner] = active and true or nil
    self.retailArtActive = next(activeOwners) ~= nil
end

local function IsOwnerActive(owner)
    return owner ~= nil and activeOwners[owner] == true
end

function ns:GetRetailAtlas(name)
    return name and self.retailAtlas and self.retailAtlas[name:lower()]
end

function ns:HasRetailArt()
    return self.retailAtlas ~= nil and next(self.retailAtlas) ~= nil
end

-- Points texture at the Retail version of an atlas. useAtlasSize also sets the native size.
-- Returns false if the atlas is unknown or the file is missing, so callers can fall back.
function ns:SetRetailAtlas(texture, name, useAtlasSize)
    local atlas = self:GetRetailAtlas(name)
    if not atlas or not texture:SetTexture(atlas[FILE]) then
        return false
    end
    texture:SetTexCoord(atlas[LEFT], atlas[RIGHT], atlas[TOP], atlas[BOTTOM])
    if useAtlasSize then
        texture:SetSize(atlas[WIDTH], atlas[HEIGHT])
    end
    return true
end

local function IsTexture(region)
    return region and region.GetObjectType and region:GetObjectType() == "Texture"
end

-- A status bar recalculates its fill texture's coordinates on every value change, which would
-- show the whole Retail sheet instead of the atlas part. Fill textures are left alone.
local function IsStatusBarFill(texture)
    local parent = texture:GetParent()
    return parent and parent.GetStatusBarTexture and parent:GetStatusBarTexture() == texture
end

-- Bar pieces (heal/cost prediction, temp HP loss, cast fill) get their tex coords from Blizzard Lua
-- while the bar changes, and flipbook animations (rest "Zzz", procs, GCD) step through frames by
-- tex coords – with the Retail sheet both show wrong parts, so their atlases are skipped by name.
-- cornerembellishment: Forever draws its own player-frame corner piece; the Retail part lands wrong.
-- portraiton-type: the target's name background; Retail's piece is sized for Retail's frame and sticks
-- out of Forever's (seen 2026-11-08 after the full atlas dump).
-- common-insideframe: Retail's file (8033663) is missing in Forever; SetTexture still succeeds and the
-- texture shows solid green (profession recipe details, 2026-11-10).
-- common-dropdown / auctionhouse-itemicon: Forever ships a different version of these files (5412379,
-- 3046538), the Retail coordinates hit the wrong part – filter buttons turned black/empty, the
-- quality-tinted item border a green block (professions, auction house, 2026-11-11).
-- "scrollbar": Blizzard's MinimalScrollBar thumb reads its own atlas back (OnSizeChanged →
-- GetAtlasInfo(self.Middle:GetAtlas())). If we swap the thumb to a file texture, GetAtlas() turns nil
-- and Blizzard's own code errors – so never retexture scrollbar parts.
local SKIPPED_ATLAS_PATTERNS = { "%-bar%-", "filling", "flipbook", "cornerembellishment", "portraiton%-type",
    "scrollbar", "^common%-insideframe$", "^common%-dropdown", "^auctionhouse%-itemicon" }

local function IsSkippedAtlas(name)
    local lower = name:lower()
    for _, pattern in ipairs(SKIPPED_ATLAS_PATTERNS) do
        if lower:find(pattern) then
            return true
        end
    end
    return false
end

-- If Forever's atlas uses the same file as Retail, the art is either identical anyway or Forever
-- has repainted that file (seen with the player frame corner piece) – then the Retail coordinates
-- point at the wrong part. Only switch when Forever uses a different file.
local function UsesSameFileAsRetail(name, retailFile)
    local info = name and C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(name)
    return info ~= nil and info.file == retailFile
end

local function SetAtlasQuietly(texture, name)
    suspended = true
    texture:SetAtlas(name)
    suspended = false
end

local function WatchTexture(texture)
    if texture.comfyRetailHooked then
        return
    end
    texture.comfyRetailHooked = true
    -- Blizzard re-sets atlases (state changes, Edit Mode); switch back to Retail right after.
    hooksecurefunc(texture, "SetAtlas", function(t)
        if not suspended and IsOwnerActive(t.comfyRetailOwner) then
            ns:RetailizeTexture(t, t.comfyRetailOwner)
        end
    end)
end

function ns:RetailizeTexture(texture, owner)
    if not IsTexture(texture) or IsStatusBarFill(texture) then
        return false
    end
    local name = ns:GetAtlasName(texture)
    -- Blizzard may have switched to an atlas without Retail art (e.g. the rotating minimap ring);
    -- a stale marker would make RestoreTexture put back the previous atlas. No atlas = our Retail file
    -- is still shown (SetTexture clears the atlas), so the marker stays.
    if name then
        texture.comfyRetailAtlas = nil
    end
    local atlas = name and not IsSkippedAtlas(name) and self:GetRetailAtlas(name)
    if not atlas or UsesSameFileAsRetail(name, atlas[FILE]) then
        return false
    end
    texture.comfyRetailOwner = owner
    WatchTexture(texture)
    if self:SetRetailAtlas(texture, name) then
        texture.comfyRetailAtlas = name
        return true
    end
    -- File missing in this client: keep Forever's art instead of an empty texture.
    SetAtlasQuietly(texture, name)
    return false
end

function ns:RestoreTexture(texture)
    local name = IsTexture(texture) and texture.comfyRetailAtlas
    if name then
        texture.comfyRetailAtlas = nil
        SetAtlasQuietly(texture, name)
    end
end

-- Calls callback for each vararg value without building a table (GetRegions is walked for every
-- frame on every Retailize/Restore, so the per-frame table added up).
local function CallEach(callback, ...)
    for i = 1, select("#", ...) do
        callback((select(i, ...)))
    end
end

local function ForEachTexture(frame, callback)
    CallEach(callback, frame:GetRegions())
    for _, getter in ipairs(BUTTON_TEXTURE_GETTERS) do
        if frame[getter] then
            callback(frame[getter](frame))
        end
    end
end

local function WatchButton(button)
    if button.comfyRetailButtonHooked then
        return
    end
    button.comfyRetailButtonHooked = true
    for _, setter in ipairs(BUTTON_ATLAS_SETTERS) do
        if button[setter] then
            hooksecurefunc(button, setter, function(b)
                if not suspended and IsOwnerActive(b.comfyRetailOwner) then
                    ns:RetailizeFrame(b, false, b.comfyRetailOwner)
                end
            end)
        end
    end
end

-- Retailizes all textures of a frame (and optionally its child frames) for the given owner.
function ns:RetailizeFrame(frame, recursive, owner)
    if not frame or (frame.IsForbidden and frame:IsForbidden()) then -- e.g. a forbidden child in TradeFrame
        return
    end
    ForEachTexture(frame, function(texture)
        self:RetailizeTexture(texture, owner)
    end)
    if frame.SetNormalAtlas then
        frame.comfyRetailOwner = owner
        WatchButton(frame)
    end
    if recursive then
        for _, child in ipairs({ frame:GetChildren() }) do
            self:RetailizeFrame(child, true, owner)
        end
    end
end

function ns:RestoreFrame(frame, recursive)
    if not frame or (frame.IsForbidden and frame:IsForbidden()) then
        return
    end
    ForEachTexture(frame, function(texture)
        self:RestoreTexture(texture)
    end)
    if recursive then
        for _, child in ipairs({ frame:GetChildren() }) do
            self:RestoreFrame(child, true)
        end
    end
end
