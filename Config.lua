-- Options window, minimap button and addon compartment entry. Built on first use.

local OCT = OpcowsCombatTracking
local ICON = "Interface\\Icons\\Ability_Tracking"
local ROW = 22
local COLUMN = 220

local config

local function Label(parent, text, font)
    local fs = parent:CreateFontString(nil, "ARTWORK", font or "GameFontNormal")
    fs:SetText(text)
    fs:SetJustifyH("LEFT")
    return fs
end

local function Check(parent, onClick)
    local c = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    c:SetSize(24, 24)
    c.label = Label(c, "", "GameFontHighlightSmall")
    c.label:SetPoint("LEFT", c, "RIGHT", 0, 1)
    c:SetHitRectInsets(0, -(COLUMN - 30), 0, 0)
    c:SetScript("OnClick", function(self) onClick(self) end)
    return c
end

-- a column of choices, one checked: { value, text } items, set(value) on a click
local function Choices(parent, title, set)
    local col = CreateFrame("Frame", nil, parent)
    col:SetWidth(COLUMN)
    col.title = Label(col, title)
    col.title:SetPoint("TOPLEFT", 0, 0)
    col.rows = {}
    function col:Fill(items, current)
        for i, item in ipairs(items) do
            local r = self.rows[i]
            if not r then
                r = Check(self, function(b)
                    set(b.value)
                    -- picked by you: from now on the choices are yours (see db.chosen)
                    OCT.DB().chosen = true
                    OCT.RefreshConfig()
                end)
                r:SetPoint("TOPLEFT", 0, -18 - (i - 1) * ROW)
                r:SetScript("OnEnter", function(b)
                    if b.tip then
                        GameTooltip:SetOwner(b, "ANCHOR_RIGHT")
                        GameTooltip:SetText(b.tip[1])
                        GameTooltip:AddLine(b.tip[2](), 1, 1, 1, true)
                        GameTooltip:Show()
                    end
                end)
                r:SetScript("OnLeave", function() GameTooltip:Hide() end)
                self.rows[i] = r
            end
            r.value = item.value
            r.tip = item.tip
            r.label:SetText(item.text)
            r:SetChecked(item.value == current)
            r:Show()
        end
        for i = #items + 1, #self.rows do
            self.rows[i]:Hide()
        end
        self:SetHeight(18 + #items * ROW)
    end
    return col
end

local function Name(t)
    local text = t.name
    if t.icon then
        text = "|T" .. t.icon .. ":14:14:0:0|t " .. text
    end
    if t.active then
        text = text .. " |cff40ff40(on)|r"
    end
    return text
end

local function CreateConfig()
    local f = CreateFrame("Frame", "OpcowsCombatTrackingConfig", UIParent, "BasicFrameTemplateWithInset")
    f:SetWidth(COLUMN * 2 + 40)
    f:SetPoint("CENTER")
    f:SetFrameStrata("HIGH")
    f:SetToplevel(true)
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f:Hide()
    table.insert(UISpecialFrames, "OpcowsCombatTrackingConfig")

    local title = f.TitleText
    if not title then
        title = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        title:SetPoint("TOP", 0, -5)
    end
    title:SetText("Opcow's Combat Tracking")

    local enabled = Check(f, function(b) OCT.DB().enabled = b:GetChecked() and true or false end)
    enabled:SetPoint("TOPLEFT", 14, -30)
    enabled.label:SetText("Switch tracking by what you target, out of combat")

    local minimap = Check(f, function(b)
        OCT.DB().minimap.hide = not b:GetChecked()
        OCT.UpdateMinimap()
    end)
    minimap:SetPoint("TOPLEFT", enabled, "BOTTOMLEFT", 0, -2)
    minimap.label:SetText("Minimap button")

    local function Tip(widget, title, text)
        widget:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(title)
            GameTooltip:AddLine(type(text) == "function" and text() or text, 1, 1, 1, true)
            GameTooltip:Show()
        end)
        widget:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end

    local inCombat = Check(f, function(b) OCT.DB().inCombat = b:GetChecked() and true or false end)
    inCombat:SetPoint("TOPLEFT", minimap, "BOTTOMLEFT", 0, -2)
    inCombat.label:SetText("Also switch in combat")
    Tip(inCombat, "Also switch in combat", "Switch when you target an enemy in combat, or when a "
        .. "fight starts. Each switch costs a global cooldown. Going back still waits for the fight "
        .. "to end.")

    local kindTip = { "Its creature type", function()
        return "Track Beasts for a beast, Track Undead for a skeleton ... No change when you have no "
            .. "track for its type. When its type isn't known, the \"Its type unknown\" choice: in an "
            .. "instance that's every mob, as Forever hides even which mob it is there."
            .. "\n\nForever hides a live enemy's type, "
            .. "so it's learned as you play: from corpses, neutral mobs and nameplates, for all your "
            .. "characters. Beasts with a family (Spider, Wolf ...) are known at once.\n\n"
            .. OCT.KnownCount() .. " kinds of mob learned so far. /oct kind shows your target's."
    end }

    local combat = Choices(f, "Enemy targeted", function(v) OCT.DB().combat = v end)
    combat:SetPoint("TOPLEFT", inCombat, "BOTTOMLEFT", 4, -12)
    -- shown only with "Its creature type" picked
    local unknown = Choices(f, "Its type unknown", function(v) OCT.DB().unknown = v end)
    unknown:SetPoint("TOPLEFT", combat, "TOPRIGHT", 10, 0)
    local leave = Choices(f, "No enemy targeted", function(v) OCT.DB().leave = v end)
    local revive = Choices(f, "After you're revived", function(v) OCT.DB().revive = v end)
    revive:SetPoint("TOPLEFT", leave, "TOPRIGHT", 10, 0)
    local reviveTip = { "After you're revived", function()
        return "Turned on a second after you're resurrected, take the spirit healer or get back to "
            .. "your corpse. In combat it waits for the fight to end, unless \"Also switch in "
            .. "combat\" is on. This replaces going back to \"No enemy targeted\" after the fight you "
            .. "died in."
    end }

    local note = Label(f, "", "GameFontDisableSmall")
    note:SetWidth(COLUMN * 2)
    note:SetWordWrap(true)

    function f:Refresh()
        local db = OCT.DB()
        enabled:SetChecked(db.enabled)
        minimap:SetChecked(not db.minimap.hide)
        inCombat:SetChecked(db.inCombat)
        local types = OCT.Types()
        local last = db.lastCombat and ("|cffffff00" .. db.lastCombat .. "|r") or "none yet"
        local c = {
            { value = "kind", text = "Its creature type", tip = kindTip },
            { value = "last", text = "Last fought with (" .. last .. ")" },
            { value = "same", text = "No change" },
        }
        local u = {
            { value = "same", text = "No change" },
            { value = "last", text = "Last fought with (" .. last .. ")" },
        }
        local l = { { value = "same", text = "No change" }, { value = "off", text = "Nothing" } }
        local r = { { value = "same", text = "No change", tip = reviveTip } }
        for _, t in ipairs(types) do
            c[#c + 1] = { value = t.name, text = Name(t) }
            u[#u + 1] = { value = t.name, text = Name(t) }
            l[#l + 1] = { value = t.name, text = Name(t) }
            r[#r + 1] = { value = t.name, text = Name(t), tip = reviveTip }
        end
        if #types == 0 then
            note:SetText("|cffff6060No tracking spells found.|r Type /oct list and send what it prints.")
        else
            note:SetText("Each switch costs a global cooldown, so target before you pull. Tracking "
                .. "goes back 2 seconds after you stop targeting an enemy, or after a fight. A type "
                .. "you picked yourself stays, unless the enemy's creature type is tracked.")
        end
        combat:Fill(c, db.combat)
        unknown:Fill(u, db.unknown)
        leave:Fill(l, db.leave)
        revive:Fill(r, db.revive)
        local byKind = db.combat == "kind"
        unknown:SetShown(byKind)
        leave:ClearAllPoints()
        leave:SetPoint("TOPLEFT", byKind and unknown or combat, "TOPRIGHT", 10, 0)
        local columns = byKind and 4 or 3
        self:SetWidth(COLUMN * columns + 20 + 10 * columns)
        note:SetWidth(COLUMN * columns + 10 * (columns - 1))
        local tallest = math.max(combat:GetHeight(), leave:GetHeight(), revive:GetHeight(),
            byKind and unknown:GetHeight() or 0)
        note:ClearAllPoints()
        note:SetPoint("TOPLEFT", combat, "TOPLEFT", 0, -tallest - 8)
        self:SetHeight(30 + 78 + 12 + tallest + 8 + 30 + 12)
    end

    f:SetScript("OnShow", function(self) self:Refresh() end)
    return f
end

function OCT.RefreshConfig()
    if config and config:IsShown() then
        config:Refresh()
    end
end

function OCT.ToggleConfig()
    config = config or CreateConfig()
    config:SetShown(not config:IsShown())
end

-- addon compartment (the addons button by the minimap) -------------------------------------------

function OpcowsCombatTracking_OnAddonCompartmentClick()
    OCT.ToggleConfig()
end

function OpcowsCombatTracking_OnAddonCompartmentEnter(_, button)
    local db = OCT.DB()
    GameTooltip:SetOwner(button, "ANCHOR_LEFT")
    GameTooltip:SetText("Opcow's Combat Tracking")
    GameTooltip:AddLine("Click: options", 1, 1, 1)
    if not db.enabled then
        GameTooltip:AddLine("Off", 0.5, 0.5, 0.5)
    else
        local leave = db.leave == "same" and "no change" or db.leave == "off" and "nothing" or db.leave
        GameTooltip:AddLine("Enemy targeted: " .. OCT.CombatText(), 0.5, 0.5, 0.5)
        GameTooltip:AddLine("No enemy targeted: " .. leave, 0.5, 0.5, 0.5)
        GameTooltip:AddLine("After you're revived: " .. (db.revive == "same" and "no change" or db.revive),
            0.5, 0.5, 0.5)
    end
    GameTooltip:Show()
end

function OpcowsCombatTracking_OnAddonCompartmentLeave()
    GameTooltip:Hide()
end

-- minimap button, drag to move it around the minimap ---------------------------------------------

local minimapButton

local function PlaceMinimapButton()
    local angle = math.rad(OCT.DB().minimap.angle or 200)
    local w, h = Minimap:GetWidth() / 2 + 5, Minimap:GetHeight() / 2 + 5
    minimapButton:ClearAllPoints()
    minimapButton:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * w, math.sin(angle) * h)
end

local function CreateMinimapButton()
    local b = CreateFrame("Button", "OpcowsCombatTrackingMinimapButton", Minimap)
    -- same layout as LibDBIcon so it matches other addons' buttons
    b:SetSize(31, 31)
    b:SetFrameStrata("MEDIUM")
    b:SetFrameLevel(8)
    b:RegisterForClicks("AnyUp")
    b:RegisterForDrag("LeftButton")
    b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    local bg = b:CreateTexture(nil, "BACKGROUND")
    bg:SetSize(24, 24)
    bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    bg:SetPoint("CENTER")
    local icon = b:CreateTexture(nil, "ARTWORK")
    icon:SetSize(18, 18)
    icon:SetTexture(ICON)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    icon:SetPoint("CENTER")
    if b.CreateMaskTexture then
        local mask = b:CreateMaskTexture()
        mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        mask:SetAllPoints(icon)
        icon:AddMaskTexture(mask)
    end
    local border = b:CreateTexture(nil, "OVERLAY")
    border:SetSize(50, 50)
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetPoint("TOPLEFT")

    b:SetScript("OnClick", function() OCT.ToggleConfig() end)
    b:SetScript("OnEnter", function(self) OpcowsCombatTracking_OnAddonCompartmentEnter(nil, self) end)
    b:SetScript("OnLeave", OpcowsCombatTracking_OnAddonCompartmentLeave)
    b:SetScript("OnDragStart", function(self)
        GameTooltip:Hide()
        self:SetScript("OnUpdate", function()
            local mx, my = Minimap:GetCenter()
            local cx, cy = GetCursorPosition()
            local scale = Minimap:GetEffectiveScale()
            OCT.DB().minimap.angle = math.deg(math.atan2(cy / scale - my, cx / scale - mx))
            PlaceMinimapButton()
        end)
    end)
    b:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
    return b
end

function OCT.UpdateMinimap()
    if not Minimap then return end
    local hide = OCT.DB().minimap.hide
    if hide and not minimapButton then return end
    minimapButton = minimapButton or CreateMinimapButton()
    PlaceMinimapButton()
    minimapButton:SetShown(not hide)
end
