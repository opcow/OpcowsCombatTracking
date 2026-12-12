-- Opcow's Combat Tracking: switches minimap tracking by what you target.
-- Switching tracking costs a global cooldown in Forever (found in game 2026-12-04), so by default
-- nothing is switched in combat (db.inCombat turns that on).
--   Enemy targeted: the tracking for its creature type, ex: Track Undead for a skeleton (see
--   "creature kinds" below), or a tracking type you pick, or the last one you fought with, ex:
--   Track Humanoids for a Survival hunter's damage bonus, or no change.
--   No enemy targeted for DELAY seconds, after you targeted one or after a fight: no change,
--   nothing, or a tracking type you pick, ex: Find Herbs.
-- C_Minimap.SetTracking works from an addon with no key press (tried in game).

local OCT = {}
_G.OpcowsCombatTracking = OCT

local PREFIX = "|cff66ccffCombat Tracking:|r "
-- seconds with no enemy targeted before tracking goes back
local DELAY = 2
-- how often that's checked
local TICK = 0.25
-- seconds after being revived before the revive choice is turned on
local REVIVE_DELAY = 1

-- db.combat: with an enemy targeted, "kind" (the tracking for its creature type, no change when
-- that isn't known or you have no such track), "last", "same" (no change) or a tracking type's name
-- db.leave: with no enemy targeted, "same" (no change), "off" (nothing) or a tracking type's name
-- db.lastCombat: the type that was on when the last fight ended
-- db.inCombat: switch for the target in combat too, at the cost of a global cooldown
-- db.unknown: with combat "kind", for an enemy whose type can't be told (every mob in an instance,
-- where Forever hides GUIDs too): "same" (no change), "last" or a tracking type's name
-- db.revive: after you're revived (resurrected, spirit healer, back to your corpse), "same" (no
-- change) or a tracking type's name, turned on REVIVE_DELAY seconds later, after combat unless
-- db.inCombat
-- db.chosen: true once you've picked a choice in the options. Until then nothing ever switches:
-- every choice defaults to no change.
local DEFAULTS = {
    enabled = true, combat = "same", leave = "same", inCombat = false, unknown = "same", revive = "same",
    minimap = { angle = 200 },
}

local db

function OCT.DB()
    return db
end

function OCT.Print(msg)
    print(PREFIX .. msg)
end

-- tracking types ----------------------------------------------------------------------------------

-- name, active, icon and spell of tracking type i. GetTrackingInfo returns a table on newer
-- clients, and name, texture, active, category, nested, spellID on older ones. spell is true for
-- types that come from a spell (hunter tracks, Find Herbs ...), not the town ones (flight master,
-- banker ...).
local function Info(i)
    local a, b, c, d, _, f = C_Minimap.GetTrackingInfo(i)
    if type(a) == "table" then
        return a.name, a.active and true or false, a.texture, a.type == "spell" or (a.spellID or 0) > 0
    end
    return a, c and true or false, b, d == "spell" or (tonumber(f) or 0) > 0
end

-- { index, name, active, icon } for each tracking type that comes from a spell
function OCT.Types()
    local list = {}
    for i = 1, C_Minimap.GetNumTrackingTypes() do
        local name, active, icon, spell = Info(i)
        if name and spell then
            list[#list + 1] = { index = i, name = name, active = active, icon = icon }
        end
    end
    return list
end

local function Find(name)
    for _, t in ipairs(OCT.Types()) do
        if t.name == name then
            return t
        end
    end
end

local function Set(t, on)
    if t and t.active ~= on then
        C_Minimap.SetTracking(t.index, on)
    end
end

-- the type an enemy switches to when one is picked: the picked type, or the last one fought with
function OCT.CombatChoice()
    if db.combat == "last" then
        return db.lastCombat
    end
    if db.combat == "kind" or db.combat == "same" then
        return nil
    end
    return db.combat
end

-- with combat "kind", the type an enemy of unknown type switches to, or nil for no change
function OCT.UnknownChoice()
    if db.combat ~= "kind" or db.unknown == "same" then
        return nil
    end
    if db.unknown == "last" then
        return db.lastCombat
    end
    return db.unknown
end

-- the enemy-targeted choice in words, for tooltips
function OCT.CombatText()
    if db.combat == "kind" then
        return "its creature type, else " .. (OCT.UnknownChoice() or "no change")
    elseif db.combat == "same" then
        return "no change"
    end
    return OCT.CombatChoice() or "none yet"
end

-- creature kinds ---------------------------------------------------------------------------------
-- Forever keeps a live hostile mob's creature type secret, but a dead or neutral mob's type, any
-- mob's GUID and a beast's family ("Spider") can be read (tried in game 2026-12-04). So the type is
-- learned by NPC ID whenever it can be read, in OpcowsCombatTrackingKinds for all characters, and
-- looked up when it can't.

local kinds
local issecret = issecretvalue or function() return false end

-- demons with a creature family, which would otherwise look like beasts
local DEMON_FAMILIES = {
    Imp = true, Voidwalker = true, Succubus = true, Incubus = true, Felhunter = true,
    Felguard = true, Doomguard = true, Infernal = true, ["Fel Imp"] = true, Shivarra = true,
    Observer = true, Wrathguard = true, Voidlord = true,
}

local function NpcID(unit)
    local guid = UnitGUID(unit)
    if not guid or issecret(guid) then
        return nil
    end
    local id = guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)") or guid:match("^Vehicle%-%d+%-%d+%-%d+%-%d+%-(%d+)")
    return tonumber(id)
end

local function Learn(unit)
    if not kinds or not UnitExists(unit) then
        return
    end
    local id = NpcID(unit)
    if not id then
        return
    end
    local kind = UnitCreatureType(unit)
    if kind and not issecret(kind) then
        kinds[id] = kind
    end
end

-- shapeshift forms and the creature type they make a player. Unconfirmed in Forever: the animal
-- forms as Beast is the classic rule, Moonkin as Beast and Tree of Life as Elemental are guesses.
local FORMS = {
    { "Cat Form", "Beast" }, { "Bear Form", "Beast" }, { "Dire Bear Form", "Beast" },
    { "Travel Form", "Beast" }, { "Aquatic Form", "Beast" }, { "Ghost Wolf", "Beast" },
    { "Moonkin Form", "Beast" }, { "Tree of Life", "Elemental" },
}
local SHIFTERS = { DRUID = true, SHAMAN = true }

-- whether the unit has a buff named name: true, false, or nil when that can't be read (secret)
local function HasBuff(unit, name)
    if not (C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName) then
        return nil
    end
    local ok, aura = pcall(C_UnitAuras.GetAuraDataBySpellName, unit, name, "HELPFUL")
    if not ok or issecret(aura) then
        return nil
    end
    return aura ~= nil
end

-- a player's creature type: Humanoid, the form's type for a shapeshifted druid or shaman, or nil
-- when a druid's or shaman's form can't be read
local function PlayerKind(unit)
    local _, class = UnitClass(unit)
    if issecret(class) then
        return nil
    end
    if not SHIFTERS[class] then
        return "Humanoid", "player"
    end
    for _, form in ipairs(FORMS) do
        local has = HasBuff(unit, form[1])
        if has == nil then
            return nil
        elseif has then
            return form[2], form[1]
        end
    end
    return "Humanoid", "player"
end

-- the unit's creature type: read, else learned, else Beast when it has a beast family
function OCT.KindOf(unit)
    if not UnitExists(unit) then
        return nil
    end
    local kind = UnitCreatureType(unit)
    if kind and not issecret(kind) then
        return kind
    end
    -- players have no NPC ID to learn by: humanoids, unless shapeshifted
    local guid = UnitGUID(unit)
    if guid and not issecret(guid) and guid:find("^Player%-") then
        return PlayerKind(unit)
    end
    local id = NpcID(unit)
    if id and kinds[id] then
        return kinds[id], "learned"
    end
    local family = UnitCreatureFamily(unit)
    if family and not issecret(family) and not DEMON_FAMILIES[family] then
        return "Beast", "family"
    end
end

function OCT.KnownCount()
    local n = 0
    for _ in pairs(kinds or {}) do
        n = n + 1
    end
    return n
end

-- the tracking type for a creature type: Track Beasts, Track Undead ...
local function TrackFor(kind)
    return kind and (Find("Track " .. kind) or Find("Track " .. kind .. "s"))
end

-- switching ----------------------------------------------------------------------------------------

-- the name of the type turned on for the target's kind, so it isn't remembered as last fought with
local kindPick
-- tracking was switched for a target, or a fight ended: go back once no enemy is targeted
local owed
-- when the target stopped being a live enemy, or nil while it is one
local noEnemySince

-- a live enemy is targeted
local function EnemyTargeted()
    if not UnitExists("target") then
        return false
    end
    local enemy = UnitCanAttack("player", "target")
    if issecret(enemy) or not enemy then
        return false
    end
    local dead = UnitIsDeadOrGhost("target")
    return issecret(dead) or not dead
end

-- what's on can be switched away from: a Find type, or one this addon turns on
local function Switchable(name)
    return name:find("^Find ") or name == db.leave or name == OCT.CombatChoice()
        or name == OCT.UnknownChoice() or name == kindPick or name == db.revive
end

-- you're dead or a ghost: nothing switches until you're revived
local function PlayerDead()
    local dead = UnitIsDeadOrGhost("player")
    return not issecret(dead) and dead and true or false
end

-- an enemy targeted: the tracking for its type, or the enemy-targeted choice
local function SwitchForTarget()
    local want = OCT.CombatChoice()
    if db.combat == "kind" then
        local kind = OCT.KindOf("target")
        if kind then
            -- no change when there's no track for it (no Track Humanoids yet)
            local pick = TrackFor(kind)
            if pick then
                Set(pick, true)
                kindPick = pick.name
                owed = true
            end
            return
        end
        -- type unknown: the unknown-type choice, like a picked type below
        want = OCT.UnknownChoice()
    end
    local t = want and Find(want)
    if not t or t.active then
        return
    end
    -- a type you picked yourself stays
    for _, o in ipairs(OCT.Types()) do
        if o.active and not Switchable(o.name) then
            return
        end
    end
    Set(t, true)
    kindPick = nil
    owed = true
end

-- no enemy targeted for a while: the no-enemy choice
local function SwitchBack()
    owed = nil
    kindPick = nil
    if db.leave == "same" then
        return
    end
    if db.leave == "off" then
        for _, t in ipairs(OCT.Types()) do
            Set(t, false)
        end
        return
    end
    local t = Find(db.leave)
    if t and not t.active then
        Set(t, true)
    end
end

-- revived: the revive choice, which then stands in for going back after the fight you died in
local function Revived()
    if not db.enabled or db.revive == "same" then
        return
    end
    owed = nil
    kindPick = nil
    local t = Find(db.revive)
    if t and not t.active then
        Set(t, true)
    end
end

local function TargetChanged()
    Learn("target")
    if not db.enabled or PlayerDead() or (InCombatLockdown() and not db.inCombat) then
        return
    end
    if EnemyTargeted() then
        noEnemySince = nil
        SwitchForTarget()
    end
end

local function CombatEnd()
    -- the target is often your kill now, whose type can be read
    Learn("target")
    -- what you fought with, unless it was picked for the target's kind
    for _, t in ipairs(OCT.Types()) do
        if t.active and not t.name:find("^Find ") and t.name ~= db.leave then
            if t.name ~= kindPick then
                db.lastCombat = t.name
            end
            break
        end
    end
    owed = true
    -- a new enemy already targeted: its tracking now that switching is safe again
    if db.enabled and EnemyTargeted() then
        SwitchForTarget()
    end
end

-- a fight starts: with switching in combat on, the target's tracking (if the switch on targeting
-- didn't happen, ex: pulled with no target)
local function CombatStart()
    if db.enabled and db.inCombat and EnemyTargeted() then
        SwitchForTarget()
    end
end

-- died, then when revived: GetTime() the revive choice is due at
local wasDead, reviveAt

-- going back waits for the fight to end, in combat it would only cost another global cooldown
local function Tick()
    if not db then
        return
    end
    if reviveAt and GetTime() >= reviveAt and not PlayerDead()
        and (not InCombatLockdown() or db.inCombat) then
        reviveAt = nil
        Revived()
    end
    if not db.enabled or InCombatLockdown() or PlayerDead() then
        noEnemySince = nil
        return
    end
    if EnemyTargeted() then
        noEnemySince = nil
        return
    end
    local now = GetTime()
    noEnemySince = noEnemySince or now
    if owed and now - noEnemySince >= DELAY then
        SwitchBack()
    end
end

-- events -------------------------------------------------------------------------------------------

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("MINIMAP_UPDATE_TRACKING")
frame:RegisterEvent("PLAYER_REGEN_ENABLED")
frame:RegisterEvent("PLAYER_REGEN_DISABLED")
frame:RegisterEvent("PLAYER_TARGET_CHANGED")
frame:RegisterEvent("UPDATE_MOUSEOVER_UNIT")
frame:RegisterEvent("NAME_PLATE_UNIT_ADDED")
frame:RegisterEvent("LOOT_OPENED")
frame:RegisterEvent("PLAYER_DEAD")
frame:RegisterEvent("PLAYER_ALIVE")
frame:RegisterEvent("PLAYER_UNGHOST")
frame:SetScript("OnEvent", function(self, event, arg)
    if event == "ADDON_LOADED" then
        if arg ~= "OpcowsCombatTracking" then
            return
        end
        OpcowsCombatTrackingKinds = OpcowsCombatTrackingKinds or {}
        kinds = OpcowsCombatTrackingKinds
        OpcowsCombatTrackingDB = OpcowsCombatTrackingDB or {}
        db = OpcowsCombatTrackingDB
        -- from earlier builds
        if db.combat and db.combat ~= "last" and db.leave == nil then
            db.lastCombat, db.combat = db.combat, nil
        end
        if db.gather and db.leave == nil then
            db.leave = db.gather
        end
        -- the creature type checkbox became an enemy-targeted choice
        if db.byKind or db.beasts then
            db.combat = "kind"
        end
        db.beasts, db.byKind, db.retarget, db.gather, db.last, db.track = nil, nil, nil, nil, nil, nil
        -- before 0.2 "Last fought with" was the default and switched with nothing picked: a
        -- character still on it that never had a choice picked goes back to no change (once)
        if not db.chosen and not db.defaultsFixed and db.combat == "last" then
            db.combat = "same"
        end
        db.defaultsFixed = true
        for k, v in pairs(DEFAULTS) do
            if db[k] == nil then
                db[k] = v
            end
        end
        self:UnregisterEvent("ADDON_LOADED")
        C_Timer.NewTicker(TICK, Tick)
    elseif not db then
        return
    elseif event == "PLAYER_LOGIN" then
        -- logged in as a ghost: running back to your corpse still counts as being revived
        wasDead = PlayerDead()
        if OCT.UpdateMinimap then
            OCT.UpdateMinimap()
        end
    elseif event == "PLAYER_DEAD" then
        wasDead = true
        reviveAt = nil
    elseif event == "PLAYER_ALIVE" or event == "PLAYER_UNGHOST" then
        -- PLAYER_ALIVE also fires when you release your spirit, still a ghost
        if wasDead and not PlayerDead() then
            wasDead = nil
            reviveAt = GetTime() + REVIVE_DELAY
        end
    elseif event == "PLAYER_REGEN_ENABLED" then
        CombatEnd()
    elseif event == "PLAYER_REGEN_DISABLED" then
        CombatStart()
    elseif event == "PLAYER_TARGET_CHANGED" then
        TargetChanged()
    elseif event == "UPDATE_MOUSEOVER_UNIT" then
        Learn("mouseover")
    elseif event == "NAME_PLATE_UNIT_ADDED" then
        Learn(arg)
    elseif event == "LOOT_OPENED" then
        Learn("target")
        Learn("mouseover")
    elseif OCT.RefreshConfig then
        OCT.RefreshConfig()
    end
end)

-- slash command ------------------------------------------------------------------------------------

-- what the game says about each tracking type, to see what the addon sees
local function List()
    OCT.Print("tracking types (" .. C_Minimap.GetNumTrackingTypes() .. "):")
    for i = 1, C_Minimap.GetNumTrackingTypes() do
        local a, b, c, d, e, f = C_Minimap.GetTrackingInfo(i)
        local raw
        if type(a) == "table" then
            local parts = {}
            for k, v in pairs(a) do
                parts[#parts + 1] = k .. "=" .. tostring(v)
            end
            table.sort(parts)
            raw = "{" .. table.concat(parts, ", ") .. "}"
        else
            raw = strjoin(", ", tostring(a), tostring(b), tostring(c), tostring(d), tostring(e), tostring(f))
        end
        print(i .. ": " .. raw)
    end
end

SLASH_OPCOWSCOMBATTRACKING1 = "/oct"
SlashCmdList.OPCOWSCOMBATTRACKING = function(msg)
    local low = strtrim(msg or ""):lower()
    if low == "on" or low == "off" then
        db.enabled = low == "on"
        OCT.Print(db.enabled and "on." or "off.")
        if OCT.RefreshConfig then
            OCT.RefreshConfig()
        end
    elseif low == "list" then
        List()
    elseif low == "kind" then
        local kind, how = OCT.KindOf("target")
        OCT.Print("target: " .. (kind or "unknown") .. (how and " (" .. how .. ")" or "")
            .. ", NPC ID " .. tostring(NpcID("target")) .. ". " .. OCT.KnownCount() .. " kinds learned.")
        -- what can be read about the target, to see why it doesn't switch (ex: in an instance)
        local function Show(v)
            if issecret(v) then
                return "secret"
            end
            return tostring(v)
        end
        OCT.Print("enemy " .. tostring(EnemyTargeted()) .. ", in combat " .. tostring(InCombatLockdown())
            .. ", GUID " .. (issecret(UnitGUID("target")) and "secret" or "readable")
            .. ", can attack " .. Show(UnitCanAttack("player", "target"))
            .. ", dead " .. Show(UnitIsDeadOrGhost("target"))
            .. ", type " .. Show(UnitCreatureType("target"))
            .. ", family " .. Show(UnitCreatureFamily("target"))
            .. ", choice " .. tostring(db.combat) .. (db.enabled and "" or ", addon off"))
    elseif low == "" then
        OCT.ToggleConfig()
    else
        OCT.Print("/oct opens the options. /oct on | off | list | kind")
    end
end
