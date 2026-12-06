-- Widget objects (frames, textures, font strings, animations) for the simulator.
-- Methods come from the generated widget documentation (data/api.lua): every documented method exists as a
-- stub with plausible return values; the ones that matter for addon logic are implemented with state below.
-- Methods that are not documented for a widget type do not exist (calling them fails like in the client).
return function(Sim)
    local api, fx = Sim.api, Sim.fx
    local S = {} -- widget -> internal state (strong: the client never garbage-collects frames)
    Sim.widgetState = S

    -- Widget type -> documented APIs (ScriptObject names in Blizzard_APIDocumentationGenerated).
    local REGION = { "SimpleObjectAPI", "SimpleFrameScriptObjectAPI", "SimpleScriptRegionAPI",
        "SimpleScriptRegionResizingAPI", "SimpleAnimatableObjectAPI", "SimpleRegionAPI" }
    local FRAME = { "SimpleObjectAPI", "SimpleFrameScriptObjectAPI", "SimpleScriptRegionAPI",
        "SimpleScriptRegionResizingAPI", "SimpleAnimatableObjectAPI", "SimpleFrameAPI" }
    local function With(base, ...)
        local list = { unpack(base) }
        for i = 1, select("#", ...) do
            list[#list + 1] = select(i, ...)
        end
        return list
    end
    local ANIM = { "SimpleObjectAPI", "SimpleFrameScriptObjectAPI", "SimpleAnimAPI" }
    local TYPES = {
        Frame = { apis = FRAME },
        Button = { apis = With(FRAME, "SimpleButtonAPI"), base = "Frame" },
        CheckButton = { apis = With(FRAME, "SimpleButtonAPI", "SimpleCheckboxAPI"), base = "Button" },
        StatusBar = { apis = With(FRAME, "SimpleStatusBarAPI"), base = "Frame" },
        Slider = { apis = With(FRAME, "SimpleSliderAPI"), base = "Frame" },
        EditBox = { apis = With(FRAME, "SimpleEditBoxAPI"), base = "Frame" },
        ScrollFrame = { apis = With(FRAME, "SimpleScrollFrameAPI"), base = "Frame" },
        GameTooltip = { apis = With(FRAME, "FrameAPITooltip"), base = "Frame" },
        Cooldown = { apis = With(FRAME, "FrameAPICooldown"), base = "Frame" },
        Minimap = { apis = With(FRAME, "MinimapFrameAPI"), base = "Frame" },
        Model = { apis = With(FRAME, "SimpleModelAPI"), base = "Frame" },
        PlayerModel = { apis = With(FRAME, "SimpleModelAPI", "FrameAPICharacterModelBase"), base = "Model" },
        DressUpModel = { apis = With(FRAME, "SimpleModelAPI", "FrameAPICharacterModelBase", "FrameAPIDressUpModel"),
            base = "PlayerModel" },
        ModelScene = { apis = With(FRAME, "FrameAPIModelSceneFrame"), base = "Frame" },
        MessageFrame = { apis = With(FRAME, "SimpleMessageFrameAPI"), base = "Frame" },
        ScrollingMessageFrame = { apis = With(FRAME, "SimpleMessageFrameAPI"), base = "Frame" },
        SimpleHTML = { apis = With(FRAME, "SimpleHTMLAPI"), base = "Frame" },
        ColorSelect = { apis = With(FRAME, "SimpleColorSelectAPI"), base = "Frame" },
        Texture = { apis = With(REGION, "SimpleTextureBaseAPI", "SimpleTextureAPI"), base = "Region" },
        MaskTexture = { apis = With(REGION, "SimpleTextureBaseAPI", "SimpleMaskTextureAPI"), base = "Region" },
        Line = { apis = With(REGION, "SimpleTextureBaseAPI", "SimpleLineAPI"), base = "Region" },
        FontString = { apis = With(REGION, "SimpleFontStringAPI"), base = "Region" },
        Font = { apis = { "SimpleObjectAPI", "SimpleFrameScriptObjectAPI", "SimpleFontAPI" } },
        AnimationGroup = { apis = { "SimpleObjectAPI", "SimpleFrameScriptObjectAPI", "SimpleAnimGroupAPI" } },
        Animation = { apis = ANIM },
        Alpha = { apis = With(ANIM, "SimpleAnimAlphaAPI"), base = "Animation" },
        Scale = { apis = With(ANIM, "SimpleAnimScaleAPI"), base = "Animation" },
        LineScale = { apis = With(ANIM, "SimpleAnimScaleLineAPI"), base = "Animation" },
        Translation = { apis = With(ANIM, "SimpleAnimTranslationAPI"), base = "Animation" },
        LineTranslation = { apis = With(ANIM, "SimpleAnimTranslationLineAPI"), base = "Animation" },
        Rotation = { apis = With(ANIM, "SimpleAnimRotationAPI"), base = "Animation" },
        Path = { apis = With(ANIM, "SimpleAnimPathAPI"), base = "Animation" },
        FlipBook = { apis = With(ANIM, "SimpleAnimFlipBookAPI"), base = "Animation" },
        VertexColor = { apis = With(ANIM, "SimpleAnimVertexColorAPI"), base = "Animation" },
        TextureCoordTranslation = { apis = With(ANIM, "SimpleAnimTextureCoordTranslationAPI"), base = "Animation" },
    }
    -- XML-only frame types that behave like one of the above.
    local ALIASES = { EventFrame = "Frame", EventButton = "Button", DropdownButton = "Button",
        ContainedAlertFrame = "Frame", OffScreenFrame = "Frame", MovieFrame = "Frame", Browser = "Frame",
        Checkout = "Frame", FogOfWarFrame = "Frame", QuestPOIFrame = "Frame", ArchaeologyDigSiteFrame = "Frame",
        ScenarioPOIFrame = "Frame", UnitPositionFrame = "Frame", TabardModel = "PlayerModel",
        CinematicModel = "PlayerModel" }
    -- Real client methods that the generated documentation does not list (C methods of GameTooltip).
    local UNDOCUMENTED = {
        GameTooltip = { "AddLine", "AddDoubleLine", "AddTexture", "AppendText", "ClearLines", "FadeOut", "GetItem",
            "GetOwner", "GetSpell", "GetUnit", "IsOwned", "NumLines", "SetOwner", "SetAnchorType", "GetAnchorType",
            "SetMinimumWidth", "SetPadding", "SetHyperlink", "SetUnit", "SetBagItem", "SetInventoryItem",
            "SetItemByID", "SetSpellByID", "SetTrainerService", "SetMerchantItem", "SetLootItem", "SetUnitAura",
            "SetAction", "SetText" },
    }
    local SCRIPT_TYPES = {}

    local function IsA(kind, target)
        while kind do
            if kind == target then
                return true
            end
            local info = TYPES[kind]
            kind = info and info.base
        end
        return target == "Region" or target == "Object" or target == "ScriptObject"
    end

    local function Real(kind)
        return ALIASES[kind] or kind
    end

    -- Hand implementations --------------------------------------------------------------------------
    local M = {}
    Sim.widgetMethods = M

    local function St(self)
        local state = S[self]
        if not state then
            error("widget method called on a non-widget (use ':' instead of '.')", 3)
        end
        return state
    end

    -- Protected frames (secure templates, Blizzard action bars/unit frames) refuse layout changes from
    -- add-on code in combat: report like ADDON_ACTION_BLOCKED and skip the call.
    local function Blocked(self, method)
        local state = St(self)
        if not (state.protected and Sim.world.inCombat) then
            return false
        end
        local addon, where = Sim:AddonCaller(3, true)
        if not addon then
            return false
        end
        Sim.report:Error("blocked", ("ADDON_ACTION_BLOCKED: %s ruft %s:%s() im Kampf (%s)"):format(addon,
            state.name or state.type, method, where))
        Sim:FireEvent("ADDON_ACTION_BLOCKED", addon, method)
        return true
    end

    local function RunScript(self, script, ...)
        local state = S[self]
        local handler = state and state.scripts[script]
        if handler then
            Sim:SafeCall(script .. " " .. (state.name or state.type), handler, self, ...)
        end
        local hooks = state and state.hooks[script]
        if hooks then
            for _, hook in ipairs(hooks) do
                Sim:SafeCall(script .. " hook " .. (state.name or state.type), hook, self, ...)
            end
        end
    end
    Sim.RunScript = function(_, frame, script, ...)
        RunScript(frame, script, ...)
    end

    local function IsVisible(self)
        local state = S[self]
        while state do
            if not state.shown then
                return false
            end
            if not state.parent then
                return true
            end
            state = S[state.parent]
        end
        return true
    end

    -- Fires OnShow/OnHide for a frame and its shown descendants when its visibility changes.
    local function PropagateVisibility(self, visible)
        RunScript(self, visible and "OnShow" or "OnHide")
        for _, child in ipairs(S[self].children) do
            if S[child].shown then
                PropagateVisibility(child, visible)
            end
        end
    end

    local function SetShownState(self, shown)
        local state = St(self)
        shown = shown and true or false
        if state.shown == shown then
            return
        end
        local wasVisible = IsVisible(self)
        state.shown = shown
        local nowVisible = IsVisible(self)
        if wasVisible ~= nowVisible and state.isFrame then
            PropagateVisibility(self, nowVisible)
        end
    end

    function M:Show()
        if Blocked(self, "Show") then return end
        SetShownState(self, true)
    end
    function M:Hide()
        if Blocked(self, "Hide") then return end
        SetShownState(self, false)
    end
    function M:SetShown(shown)
        if Blocked(self, "SetShown") then return end
        SetShownState(self, shown)
    end
    function M:IsShown() return St(self).shown end
    function M:IsVisible() return IsVisible(self) end
    function M:GetName() return St(self).name end
    function M:GetDebugName() return St(self).name or ("<" .. St(self).type .. ">") end
    function M:GetObjectType() return St(self).type end
    function M:IsObjectType(kind) return IsA(St(self).type, kind) end
    function M:IsForbidden() return false end
    function M:GetParent() return St(self).parent end

    local function Detach(self)
        local state = S[self]
        local parent = state.parent and S[state.parent]
        if not parent then
            return
        end
        local list = state.isFrame and parent.children or parent.regions
        for i, item in ipairs(list) do
            if item == self then
                table.remove(list, i)
                break
            end
        end
    end

    local function Attach(self, parent)
        local state = S[self]
        state.parent = parent
        local parentState = parent and S[parent]
        if parentState then
            local list = state.isFrame and parentState.children or parentState.regions
            list[#list + 1] = self
        end
    end

    function M:SetParent(parent)
        if Blocked(self, "SetParent") then return end
        if type(parent) == "string" then
            parent = Sim.env[parent]
        end
        Detach(self)
        Attach(self, parent)
    end

    local POINTS = { TOPLEFT = true, TOPRIGHT = true, BOTTOMLEFT = true, BOTTOMRIGHT = true, TOP = true,
        BOTTOM = true, LEFT = true, RIGHT = true, CENTER = true }

    function M:SetPoint(point, relativeTo, relativePoint, x, y)
        if Blocked(self, "SetPoint") then return end
        if not POINTS[point] then
            error(("SetPoint: invalid anchor point %s"):format(tostring(point)), 2)
        end
        if type(relativeTo) == "number" then
            relativeTo, relativePoint, x, y = nil, nil, relativeTo, relativePoint
        elseif type(relativeTo) == "string" and not POINTS[relativeTo] then
            local name = relativeTo
            relativeTo = Sim.env[name]
            if relativeTo == nil then
                error(("SetPoint: Couldn't find region named '%s'"):format(name), 2)
            end
        elseif type(relativeTo) == "string" then
            relativeTo, relativePoint, x, y = nil, relativeTo, relativePoint, x
        end
        if type(relativePoint) == "number" then
            relativePoint, x, y = nil, relativePoint, x
        end
        if relativeTo == self then
            error("SetPoint: cannot anchor to itself", 2)
        end
        local state = St(self)
        for i, p in ipairs(state.points) do
            if p[1] == point then
                table.remove(state.points, i)
                break
            end
        end
        table.insert(state.points, { point, relativeTo or state.parent, relativePoint or point, x or 0, y or 0 })
    end
    function M:SetAllPoints(relativeTo)
        if Blocked(self, "SetAllPoints") then return end
        local state = St(self)
        state.points = { { "TOPLEFT", relativeTo or state.parent, "TOPLEFT", 0, 0 },
            { "BOTTOMRIGHT", relativeTo or state.parent, "BOTTOMRIGHT", 0, 0 } }
    end
    function M:ClearAllPoints()
        if Blocked(self, "ClearAllPoints") then return end
        St(self).points = {}
    end
    function M:ClearPoint(point)
        local state = St(self)
        for i, p in ipairs(state.points) do
            if p[1] == point then
                table.remove(state.points, i)
                return
            end
        end
    end
    function M:GetNumPoints() return #St(self).points end
    function M:GetPoint(index)
        local p = St(self).points[index or 1]
        if p then
            return p[1], p[2], p[3], p[4], p[5]
        end
    end
    function M:GetPointByName(name)
        for _, p in ipairs(St(self).points) do
            if p[1] == name then
                return p[1], p[2], p[3], p[4], p[5]
            end
        end
    end
    function M:AdjustPointsOffset(dx, dy)
        for _, p in ipairs(St(self).points) do
            p[4], p[5] = p[4] + (dx or 0), p[5] + (dy or 0)
        end
    end
    function M:SetSize(w, h)
        if Blocked(self, "SetSize") then return end
        local state = St(self)
        state.width, state.height = w or 0, h or w or 0
    end
    function M:SetWidth(w)
        if Blocked(self, "SetWidth") then return end
        St(self).width = w or 0
    end
    function M:SetHeight(h)
        if Blocked(self, "SetHeight") then return end
        St(self).height = h or 0
    end
    function M:GetWidth() return St(self).width end
    function M:GetHeight() return St(self).height end
    function M:GetSize() local s = St(self) return s.width, s.height end
    function M:GetScale() return St(self).scale end
    function M:SetScale(scale)
        if Blocked(self, "SetScale") then return end
        if type(scale) ~= "number" or scale <= 0 then
            error("SetScale: scale must be > 0", 2)
        end
        St(self).scale = scale
    end
    function M:GetEffectiveScale()
        local scale, frame = 1, self
        while frame and S[frame] do
            scale = scale * (S[frame].scale or 1)
            frame = S[frame].parent
        end
        return scale
    end
    -- No layout engine: anchored widgets report the screen center, unanchored ones nil (like the client).
    function M:GetCenter()
        local s = St(self)
        if #s.points == 0 and s.name ~= "UIParent" then
            return nil
        end
        return 960, 540
    end
    function M:GetLeft() local x = self:GetCenter() return x and x - St(self).width / 2 end
    function M:GetRight() local x = self:GetCenter() return x and x + St(self).width / 2 end
    function M:GetTop() local _, y = self:GetCenter() return y and y + St(self).height / 2 end
    function M:GetBottom() local _, y = self:GetCenter() return y and y - St(self).height / 2 end
    function M:GetRect()
        local left, bottom = self:GetLeft(), self:GetBottom()
        if left then
            return left, bottom, St(self).width, St(self).height
        end
    end
    function M:GetScaledRect() return self:GetRect() end
    function M:SetAlpha(alpha) St(self).alpha = alpha end
    function M:GetAlpha() return St(self).alpha end
    function M:GetEffectiveAlpha() return St(self).alpha end
    function M:SetFrameStrata(strata) St(self).strata = strata end
    function M:GetFrameStrata() return St(self).strata end
    function M:SetFrameLevel(level) St(self).level = level end
    function M:GetFrameLevel() return St(self).level end
    function M:SetID(id) St(self).id = id end
    function M:GetID() return St(self).id or 0 end
    function M:EnableMouse(enable) St(self).mouse = enable and true or false end
    function M:IsMouseEnabled() return St(self).mouse or false end
    function M:IsMouseOver() return false end
    function M:SetAttribute(key, value)
        if Blocked(self, "SetAttribute") then return end
        St(self).attributes[key] = value
        RunScript(self, "OnAttributeChanged", key, value)
    end
    function M:GetAttribute(key) return St(self).attributes[key] end

    -- Scripts ----------------------------------------------------------------------------------------
    local function CheckScript(self, script)
        if type(script) ~= "string" then
            error("script name must be a string", 3)
        end
        local state = St(self)
        if script:sub(1, 2) ~= "On" then
            error(("%s doesn't have a %q script"):format(state.type, script), 3)
        end
        if script == "OnEvent" and not state.isFrame then
            error(("%s doesn't have a %q script"):format(state.type, script), 3)
        end
    end
    function M:SetScript(script, handler)
        CheckScript(self, script)
        if handler ~= nil and type(handler) ~= "function" then
            error("SetScript: handler must be a function or nil", 2)
        end
        St(self).scripts[script] = handler
        if script == "OnUpdate" then
            Sim.onUpdate[self] = (handler or St(self).hooks.OnUpdate) and true or nil
        end
    end
    function M:GetScript(script) return St(self).scripts[script] end
    function M:HookScript(script, handler)
        CheckScript(self, script)
        local hooks = St(self).hooks
        hooks[script] = hooks[script] or {}
        table.insert(hooks[script], handler)
        if script == "OnUpdate" then
            Sim.onUpdate[self] = true
        end
    end
    function M:HasScript(script) return type(script) == "string" and script:sub(1, 2) == "On" end

    -- Events -----------------------------------------------------------------------------------------
    local function CheckEvent(event)
        if type(event) ~= "string" or not api.events[event] then
            error(("Attempt to register unknown event %q"):format(tostring(event)), 3)
        end
    end
    function M:RegisterEvent(event)
        CheckEvent(event)
        Sim:SubscribeEvent(self, event, nil)
        return true
    end
    function M:RegisterUnitEvent(event, ...)
        CheckEvent(event)
        local units = {}
        for i = 1, select("#", ...) do
            units[select(i, ...)] = true
        end
        Sim:SubscribeEvent(self, event, units)
        return true
    end
    function M:UnregisterEvent(event)
        Sim:UnsubscribeEvent(self, event)
    end
    function M:UnregisterAllEvents()
        Sim:UnsubscribeEvent(self, nil)
    end
    function M:IsEventRegistered(event)
        return Sim:IsSubscribed(self, event)
    end

    -- Children ---------------------------------------------------------------------------------------
    function M:CreateTexture(name, layer, template, subLevel)
        local tex = Sim:CreateWidget("Texture", name, self, template)
        S[tex].layer, S[tex].subLevel = layer or "ARTWORK", subLevel or 0
        return tex
    end
    function M:CreateMaskTexture(name, layer, template)
        return Sim:CreateWidget("MaskTexture", name, self, template)
    end
    function M:CreateLine(name, layer, template)
        return Sim:CreateWidget("Line", name, self, template)
    end
    function M:CreateFontString(name, layer, template)
        local fs = Sim:CreateWidget("FontString", name, self, nil)
        if template then
            fs:SetFontObject(template)
        end
        S[fs].layer = layer or "ARTWORK"
        return fs
    end
    function M:CreateAnimationGroup(name, template)
        return Sim:CreateWidget("AnimationGroup", name, self, template)
    end
    function M:CreateAnimation(kind, name, template)
        kind = kind or "Animation"
        if not TYPES[kind] then
            error(("CreateAnimation: unknown animation type %s"):format(tostring(kind)), 2)
        end
        local anim = Sim:CreateWidget(kind, name, self, template)
        table.insert(St(self).animations, anim)
        return anim
    end
    function M:GetAnimations() return unpack(St(self).animations) end
    function M:GetRegions() return unpack(St(self).regions) end
    function M:GetNumRegions() return #St(self).regions end
    function M:GetChildren() return unpack(St(self).children) end
    function M:GetNumChildren() return #St(self).children end

    -- Textures ---------------------------------------------------------------------------------------
    function M:SetTexture(texture)
        local s = St(self)
        s.texture, s.atlas = texture, nil
        return true
    end
    function M:GetTexture() return St(self).texture end
    function M:GetTextureFileID() local t = St(self).texture return type(t) == "number" and t or nil end
    function M:GetTextureFilePath() local t = St(self).texture return type(t) == "string" and t or nil end
    function M:SetAtlas(atlas, useAtlasSize)
        if type(atlas) ~= "string" and atlas ~= nil then
            error("SetAtlas: atlas must be a string", 2)
        end
        local s = St(self)
        s.atlas = atlas
        s.texture = atlas and Sim:AtlasFile(atlas) or nil
        return true
    end
    function M:GetAtlas() return St(self).atlas end
    function M:SetColorTexture(r, g, b, a)
        local s = St(self)
        s.texture, s.atlas, s.color = "color", nil, { r, g, b, a or 1 }
    end
    function M:SetVertexColor(r, g, b, a) St(self).vertex = { r or 1, g or 1, b or 1, a or 1 } end
    function M:GetVertexColor() local v = St(self).vertex return v[1], v[2], v[3], v[4] end
    function M:SetTexCoord(...) St(self).texCoord = { ... } end
    function M:GetTexCoord()
        local c = St(self).texCoord
        if #c == 4 then
            return c[1], c[3], c[1], c[4], c[2], c[3], c[2], c[4]
        elseif #c == 8 then
            return unpack(c)
        end
        return 0, 0, 0, 1, 1, 0, 1, 1
    end
    function M:SetDrawLayer(layer, subLevel) local s = St(self) s.layer, s.subLevel = layer, subLevel or 0 end
    function M:GetDrawLayer() local s = St(self) return s.layer or "ARTWORK", s.subLevel or 0 end
    function M:SetDesaturated(on) St(self).desaturated = on and true or false end
    function M:IsDesaturated() return St(self).desaturated or false end

    -- Text -------------------------------------------------------------------------------------------
    local function TextTarget(self)
        local s = St(self)
        if s.type == "Button" or s.type == "CheckButton" then
            if not s.fontString then
                s.fontString = Sim:CreateWidget("FontString", nil, self, nil)
            end
            return S[s.fontString]
        end
        return s
    end
    function M:SetText(text)
        if text ~= nil and type(text) ~= "string" and type(text) ~= "number" then
            error("SetText: text must be a string or number", 2)
        end
        TextTarget(self).text = text ~= nil and tostring(text) or nil
    end
    function M:GetText() return TextTarget(self).text end
    function M:SetFormattedText(fmt, ...) TextTarget(self).text = fmt:format(...) end
    function M:GetStringWidth() return #(St(self).text or "") * 6 end
    function M:GetUnboundedStringWidth() return #(St(self).text or "") * 6 end
    function M:GetStringHeight() return 12 end
    function M:GetNumLines() return St(self).text and 1 or 0 end
    function M:SetFont(path, height, flags)
        St(self).font = { path, height, flags }
        return true
    end
    function M:GetFont()
        local f = St(self).font
        if f then
            return f[1], f[2], f[3]
        end
        return "Fonts\\FRIZQT__.TTF", 12, ""
    end
    function M:SetFontObject(font)
        if type(font) == "string" then
            local name = font
            font = Sim.env[name]
            if not font then
                error(("SetFontObject: unknown font object %s"):format(name), 2)
            end
        end
        St(self).fontObject = font
    end
    function M:GetFontObject() return St(self).fontObject end
    function M:SetTextColor(r, g, b, a) St(self).textColor = { r, g, b, a or 1 } end
    function M:GetTextColor() local c = St(self).textColor or { 1, 1, 1, 1 } return c[1], c[2], c[3], c[4] end
    function M:CopyFontObject(font) St(self).fontObject = font end

    -- Buttons ----------------------------------------------------------------------------------------
    local function SlotTexture(slot)
        return function(self, texture)
            local s = St(self)
            if type(texture) == "table" and S[texture] then
                s.slots[slot] = texture
                return
            end
            local tex = s.slots[slot]
            if not tex then
                tex = Sim:CreateWidget("Texture", nil, self, nil)
                s.slots[slot] = tex
            end
            if texture then
                tex:SetTexture(texture)
            end
        end, function(self)
            return St(self).slots[slot]
        end, function(self, atlas)
            local s = St(self)
            if not s.slots[slot] then
                s.slots[slot] = Sim:CreateWidget("Texture", nil, self, nil)
            end
            s.slots[slot]:SetAtlas(atlas)
        end
    end
    for _, slot in ipairs({ "NormalTexture", "PushedTexture", "HighlightTexture", "DisabledTexture",
        "CheckedTexture", "DisabledCheckedTexture", "StatusBarTexture", "ThumbTexture" }) do
        M["Set" .. slot], M["Get" .. slot], M["Set" .. slot:gsub("Texture$", "Atlas")] = SlotTexture(slot)
    end
    function M:GetFontString()
        local s = St(self)
        if not s.fontString then
            s.fontString = Sim:CreateWidget("FontString", nil, self, nil)
        end
        return s.fontString
    end
    function M:SetFontString(fs) St(self).fontString = fs end
    function M:Click(button, down)
        local s = St(self)
        if s.enabled == false then
            return
        end
        if s.type == "CheckButton" then
            s.checked = not s.checked
        end
        RunScript(self, "PreClick", button or "LeftButton", down or false)
        RunScript(self, "OnClick", button or "LeftButton", down or false)
        RunScript(self, "PostClick", button or "LeftButton", down or false)
    end
    function M:Enable() St(self).enabled = true end
    function M:Disable() St(self).enabled = false end
    function M:SetEnabled(on) St(self).enabled = on and true or false end
    function M:IsEnabled() return St(self).enabled ~= false end
    function M:SetChecked(on) St(self).checked = on and true or false end
    function M:GetChecked() return St(self).checked or false end
    function M:RegisterForClicks(...)
        if Blocked(self, "RegisterForClicks") then return end
    end

    -- Status bars, sliders ---------------------------------------------------------------------------
    function M:SetMinMaxValues(min, max)
        if type(min) ~= "number" or type(max) ~= "number" then
            error("SetMinMaxValues: numbers expected", 2)
        end
        local s = St(self)
        s.min, s.max = min, max
    end
    function M:GetMinMaxValues() local s = St(self) return s.min or 0, s.max or 1 end
    function M:SetValue(value)
        if type(value) ~= "number" then
            error("SetValue: number expected", 2)
        end
        local s = St(self)
        local old = s.value
        s.value = value
        if old ~= value then
            RunScript(self, "OnValueChanged", value)
        end
    end
    function M:GetValue() return St(self).value or 0 end
    function M:SetStatusBarColor(r, g, b, a) St(self).barColor = { r, g, b, a or 1 } end
    function M:GetStatusBarColor() local c = St(self).barColor or { 1, 1, 1, 1 } return c[1], c[2], c[3], c[4] end

    -- Scroll frames, edit boxes ----------------------------------------------------------------------
    function M:SetScrollChild(child) St(self).scrollChild = child end
    function M:GetScrollChild() return St(self).scrollChild end
    function M:SetVerticalScroll(v) St(self).vscroll = v end
    function M:GetVerticalScroll() return St(self).vscroll or 0 end
    function M:GetVerticalScrollRange() return 0 end
    function M:SetFocus() St(self).focus = true end
    function M:ClearFocus() St(self).focus = false end
    function M:HasFocus() return St(self).focus or false end

    -- Animations: finish on the next simulated tick ---------------------------------------------------
    function M:Play()
        local s = St(self)
        s.playing = true
        Sim.playingAnimations[self] = true
        RunScript(self, "OnPlay")
    end
    function M:Stop()
        local s = St(self)
        if s.playing then
            s.playing = false
            Sim.playingAnimations[self] = nil
            RunScript(self, "OnStop")
        end
    end
    function M:IsPlaying() return St(self).playing or false end
    function M:Finish() Sim:FinishAnimation(self) end

    -- Tooltips ---------------------------------------------------------------------------------------
    function M:SetOwner(owner, anchor)
        local s = St(self)
        s.owner, s.anchor, s.lines, s.unit, s.item = owner, anchor or "ANCHOR_LEFT", {}, nil, nil
    end
    function M:GetOwner() return St(self).owner end
    function M:IsOwned(frame) return St(self).owner == frame end
    function M:SetAnchorType(anchor) St(self).anchor = anchor end
    function M:GetAnchorType() return St(self).anchor end
    local function AddTooltipLine(self, left, right)
        local s = St(self)
        s.lines = s.lines or {}
        table.insert(s.lines, { left = left, right = right })
        local index = #s.lines
        -- Blizzard names the line font strings <Tooltip>TextLeft<n>.
        if s.name then
            for _, side in ipairs({ "Left", "Right" }) do
                local key = s.name .. "Text" .. side .. index
                local fs = rawget(Sim.G, key) or Sim:CreateWidget("FontString", key, self, nil)
                fs:SetText(side == "Left" and left or right)
            end
        end
    end
    function M:AddLine(text) AddTooltipLine(self, text) end
    function M:AddDoubleLine(left, right) AddTooltipLine(self, left, right) end
    function M:NumLines() return #(St(self).lines or {}) end
    function M:ClearLines() St(self).lines = {} end
    function M:GetUnit()
        local unit = St(self).unit
        if unit then
            return Sim.env.UnitName(unit), unit
        end
    end
    function M:GetItem()
        local item = St(self).item
        if item then
            local name, link = Sim.env.C_Item.GetItemInfo(item)
            return name, link, item
        end
    end
    function M:SetUnit(unit)
        local s = St(self)
        s.lines, s.unit = {}, unit
        AddTooltipLine(self, Sim.env.UnitName(unit))
        Sim:TooltipPostCall(self, "Unit", { type = Sim.env.Enum.TooltipDataType.Unit,
            guid = Sim.env.UnitGUID(unit), lines = {} })
        self:Show()
    end
    function M:SetItemByID(itemID)
        local s = St(self)
        s.lines, s.item = {}, itemID
        AddTooltipLine(self, (Sim.env.C_Item.GetItemInfo(itemID)))
        Sim:TooltipPostCall(self, "Item", { type = Sim.env.Enum.TooltipDataType.Item, id = itemID, lines = {} })
        self:Show()
    end
    function M:SetHyperlink(link)
        local itemID = tonumber(tostring(link):match("item:(%d+)"))
        if itemID then
            return self:SetItemByID(itemID)
        end
    end

    -- Building the method tables ----------------------------------------------------------------------
    local stubCache = {}
    local function DocStub(kind, method, returns)
        local key = kind .. ":" .. method
        if not stubCache[key] then
            stubCache[key] = function(self, ...)
                if not S[self] then
                    error(("%s:%s called with a non-widget self (use ':')"):format(kind, method), 2)
                end
                Sim:RecordCall(kind .. ":" .. method, ...)
                return Sim:Defaults(returns)
            end
        end
        return stubCache[key]
    end

    local classes = {}
    local function Class(kind)
        if classes[kind] then
            return classes[kind]
        end
        local info = TYPES[kind]
        if not info then
            error("unknown widget type " .. tostring(kind))
        end
        local methods = {}
        for _, apiName in ipairs(info.apis) do
            for method, returns in pairs(api.widgets[apiName] or {}) do
                methods[method] = M[method] or DocStub(kind, method, returns)
            end
        end
        for _, method in ipairs(UNDOCUMENTED[kind] or {}) do
            methods[method] = M[method] or DocStub(kind, method, {})
        end
        local guard = function(self, key, value)
            -- Overwriting a client method on a Blizzard widget taints it (hooksecurefunc instead).
            local state = S[self]
            if state and state.blizzard and type(value) == "function" and methods[key] and key ~= "__hooked" then
                local addon, where = Sim:AddonCaller(2)
                if addon then
                    Sim.report:Error("taint", ("%s überschreibt %s:%s (%s) – hooksecurefunc verwenden"):format(addon,
                        state.name or kind, key, where))
                end
            end
            rawset(self, key, value)
        end
        classes[kind] = { __index = methods, __newindex = guard, __tostring = function(self)
            return ("%s %s"):format(kind, S[self] and S[self].name or "?")
        end, methods = methods }
        return classes[kind]
    end
    Sim.WidgetClass = Class

    function Sim:IsWidgetType(kind)
        return TYPES[Real(kind)] ~= nil
    end

    -- Creating widgets ----------------------------------------------------------------------------------
    local REGION_TYPES = { Texture = true, MaskTexture = true, Line = true, FontString = true }
    local ANIMATION_TYPES = { AnimationGroup = true }

    function Sim:CreateWidget(kind, name, parent, template, blizzard)
        kind = Real(kind)
        local class = Class(kind)
        local obj = setmetatable({}, class)
        local isFrame = not REGION_TYPES[kind] and not ANIMATION_TYPES[kind] and not IsA(kind, "Animation")
            and kind ~= "Font"
        local state = {
            type = kind, isFrame = isFrame, shown = true, points = {}, width = 0, height = 0, scale = 1, alpha = 1,
            scripts = {}, hooks = {}, regions = {}, children = {}, animations = {}, attributes = {}, slots = {},
            vertex = { 1, 1, 1, 1 }, texCoord = {}, blizzard = blizzard or false, level = 1, strata = "MEDIUM",
        }
        S[obj] = state
        if type(parent) == "string" then
            parent = Sim.env[parent]
        end
        if parent ~= nil and not S[parent] then
            error(("CreateFrame: parent is not a widget (%s)"):format(type(parent)), 3)
        end
        if isFrame or REGION_TYPES[kind] then
            Attach(obj, parent)
        else
            state.parent = parent
        end
        if name and name ~= "" then
            if parent and name:find("$parent", 1, true) then
                name = name:gsub("%$parent", S[parent].name or "")
            end
            state.name = name
            rawset(Sim.G, name, obj)
        end
        if kind == "GameTooltip" then
            state.shown = false
        end
        if template and template ~= "" then
            Sim:ApplyTemplates(obj, template, blizzard)
        end
        if state.protected == nil then
            state.protected = false
        end
        if isFrame then
            RunScript(obj, "OnLoad")
        end
        return obj
    end

    -- Templates from the Blizzard XML (data/framexml.lua): mixins, key values and parentKey children.
    -- Mixin methods have no Blizzard code behind them; they are stubs that return nothing.
    function Sim:ApplyTemplates(obj, templates, blizzard)
        for templateName in tostring(templates):gmatch("[^,%s]+") do
            local def = fx.templates[templateName]
            if not def then
                error(("CreateFrame: unknown template %q (not in the Forever Blizzard UI)"):format(templateName), 4)
            end
            if templateName:find("Secure") then
                S[obj].protected = true
            end
            self:ApplyDefinition(obj, def, blizzard)
        end
    end

    -- Blizzard's Lua does not run, but a few OnLoad scripts only wire up keys our add-ons read.
    -- Emulated here, by mixin name (source in the comment).
    local BLIZZARD_ONLOAD = {
        -- Blizzard_ActionBar/Shared/ActionButton.lua: hotkey/count live in an overlay frame since 11.x.
        ActionButtonTextOverlayContainerMixin = function(frame, parent)
            rawset(parent, "HotKey", rawget(frame, "HotKey"))
            rawset(parent, "Count", rawget(frame, "Count"))
        end,
    }

    function Sim:ApplyDefinition(obj, def, blizzard)
        for _, inherited in ipairs(def.inh or {}) do
            local parentDef = fx.templates[inherited]
            if inherited:find("Secure") then
                S[obj].protected = true
            end
            if parentDef then
                self:ApplyDefinition(obj, parentDef, blizzard)
            end
        end
        for _, mixin in ipairs(def.mx or {}) do
            self:ApplyMixin(obj, mixin)
        end
        for key, entry in pairs(def.kv or {}) do
            local value, kind = entry[1], entry[2]
            if kind == "number" then
                value = tonumber(value)
            elseif kind == "boolean" then
                value = value == "true"
            elseif kind == "global" then
                value = Sim.env[value]
            end
            rawset(obj, key, value)
        end
        if def.hidden then
            S[obj].shown = false
        end
        if def.atlas and obj.SetAtlas then
            obj:SetAtlas(def.atlas)
        elseif def.file and obj.SetTexture then
            obj:SetTexture(def.file)
        end
        if def.text and S[obj].type ~= "Frame" then
            local text = Sim.env[def.text]
            pcall(obj.SetText, obj, type(text) == "string" and text or def.text)
        end
        for _, child in ipairs(def.k or {}) do
            self:CreateChild(obj, child, blizzard)
        end
    end

    function Sim:ApplyMixin(obj, mixinName)
        local mixin = Sim:ResolveGlobal(mixinName, true)
        if type(mixin) ~= "table" then
            return
        end
        local classMethods = getmetatable(obj).methods
        for key, value in pairs(mixin) do
            -- Methods the simulator implements with behaviour (e.g. GameTooltip:GetItem, which is Lua in
            -- the client) win over the empty stubs that stand in for Blizzard's mixin code.
            local implemented = M[key] and classMethods[key] == M[key]
            if rawget(obj, key) == nil and not implemented then
                rawset(obj, key, value)
            end
        end
    end

    function Sim:CreateChild(parent, def, blizzard)
        local kind = def.t and Real(def.t)
        if not kind or not TYPES[kind] then
            return
        end
        local name = def.n
        if name and name:find("$parent", 1, true) then
            name = name:gsub("%$parent", S[parent].name or "")
            if name == "" or name:find("^%u") == nil then
                name = nil
            end
        end
        local child
        if def.slot then
            child = self:CreateWidget(kind, name, parent, nil, blizzard)
            local setter = parent["Set" .. def.slot]
            if def.slot == "ButtonText" then
                S[parent].fontString = child
            elseif setter then
                S[parent].slots[def.slot] = child
            end
        else
            child = self:CreateWidget(kind, name, parent, nil, blizzard)
        end
        if def.t == "AnimationGroup" or IsA(kind, "Animation") then
            if IsA(kind, "Animation") then
                table.insert(S[parent].animations, child)
            end
        end
        self:ApplyDefinition(child, def, blizzard)
        if S[parent].protected and S[child].isFrame then
            S[child].protected = true
        end
        if def.pk then
            local key = def.pk
            if key:find("^%$parent%.") then
                -- parentKey="$parent.Foo" stores on the grandparent.
                local target = S[parent].parent or parent
                rawset(target, key:sub(9), child)
            else
                rawset(parent, key, child)
            end
        end
        if def.pa then
            local list = rawget(parent, def.pa) or {}
            rawset(parent, def.pa, list)
            list[#list + 1] = child
        end
        for _, mixin in ipairs(def.mx or {}) do
            if BLIZZARD_ONLOAD[mixin] then
                BLIZZARD_ONLOAD[mixin](child, parent)
            end
        end
        return child
    end

    -- Named Blizzard frame from XML, with its whole child tree.
    function Sim:InstantiateBlizzardFrame(name)
        local def = fx.frames[name]
        if not def then
            return nil
        end
        local kind = Real(def.t or "Frame")
        local parent = name ~= "UIParent" and name ~= "WorldFrame" and rawget(self.G, "UIParent") or nil
        if parent == nil and name ~= "UIParent" and name ~= "WorldFrame" then
            parent = self.env.UIParent
        end
        local frame = self:CreateWidget(kind, name, parent, nil, true)
        if self.protectedFrames and self.protectedFrames[name] then
            S[frame].protected = true
        end
        self:ApplyDefinition(frame, def, true)
        return frame
    end

    function Sim:FinishAnimation(group)
        local s = S[group]
        if s and s.playing then
            s.playing = false
            self.playingAnimations[group] = nil
            RunScript(group, "OnFinished")
        end
    end

    -- CreateFrame --------------------------------------------------------------------------------------
    local CREATABLE = {}
    for kind in pairs(TYPES) do
        if not REGION_TYPES[kind] and not ANIMATION_TYPES[kind] and not IsA(kind, "Animation") and kind ~= "Font" then
            CREATABLE[kind] = true
        end
    end
    for alias in pairs(ALIASES) do
        CREATABLE[alias] = true
    end

    function Sim.CreateFrame(kind, name, parent, template, id)
        if type(kind) ~= "string" or not CREATABLE[kind] then
            error(("CreateFrame: Unknown frame type '%s'"):format(tostring(kind)), 2)
        end
        if name ~= nil and type(name) ~= "string" then
            error("CreateFrame: name must be a string or nil", 2)
        end
        local frame = Sim:CreateWidget(kind, name, parent, template, false)
        if id then
            frame:SetID(id)
        end
        return frame
    end

    function Sim:CreateFont(name)
        local font = self:CreateWidget("Font", name, nil, nil, true)
        return font
    end

    Sim.IsWidget = function(_, value)
        return type(value) == "table" and S[value] ~= nil
    end
    Sim.IsFrameVisible = function(_, frame)
        return IsVisible(frame)
    end
end
