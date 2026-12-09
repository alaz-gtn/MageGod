local _, ns = ...
local L = ns.L

-- The rotation: one icon with the spell to cast now, by your priorities (asked for on 9 Dec 2026):
-- 1. Arcane Wrath, whenever it's ready
-- 2. Arcane Missiles with Missile Barrage up
-- 3. Arcane Blast until it has 2 charges, so the mana lasts (each charge doubles its cost)
-- 4. Pyroblast with the 3 charges of Heating Up
-- 5. Fire Blast
-- 6. Scorch, to fill
-- Each step is a layer and the higher one covers the ones under it: what shows is the first one on.
-- In combat Forever hides your buffs from addons, so the two that hang on a buff (Missile Barrage,
-- Heating Up) are drawn by the game, inside an aura container's button, as the procs are: the
-- addon builds them and the game shows them. The others the addon works out: whether the spell is
-- cooling down (the game says that much in a fight, though the global cooldown makes every spell
-- look so), whether you have the mana, and Arcane Blast's charges, from its buff out of combat,
-- from its cost (each charge doubles it) or by counting your casts. If none of that can be read,
-- Arcane Blast shows without the 2-charge rule
local DEFAULT_POINT = { "CENTER", "CENTER", 0, -110 }
local TICK = 0.1
local GAP = 10 -- frame levels between two steps
local BASE_LEVEL = 5
local BLAST_CHARGES = 2 -- Arcane Blast up to this many charges
local BLAST_SECONDS = 15 -- how long its charges last, until the addon sees them

local STEPS = {
	{ key = "wrath", ids = { 1326079, 1326080, 1326081, 1326082 }, cd = 6 }, -- Arcane Wrath (Forever)
	{ key = "missiles", ids = { 5143, 5144, 5145, 8416, 8417, 10211, 10212, 25345 },
		aura = { 400589, 401736, 467409 }, from = "missiles" }, -- with Missile Barrage
	{ key = "blast", ids = { 400574, 1239696, 1239697, 1239699, 1239700 } }, -- Arcane Blast
	{ key = "pyro", ids = { 11366, 12505, 12522, 12523, 12524, 12525, 12526, 18809 },
		aura = { 400625 }, charges = 3, from = "heating" }, -- with 3 charges of Heating Up
	{ key = "fireBlast", ids = { 2136, 2137, 2138, 8412, 8413, 10197, 10199 }, cd = 8 }, -- Fire Blast
	{ key = "scorch", ids = { 2948, 8444, 8445, 8446, 10205, 10206, 10207 } }, -- Scorch
}
ns.ROTATION_STEPS = STEPS
local byKey = {}
for i, s in ipairs(STEPS) do
	s.order = i
	byKey[s.key] = s
end
-- Spells with no cooldown of their own: one of them cooling down is the global cooldown
local GCD_REFS = { "scorch", "blast" }

local db
local place, spot
local pending -- out of combat, build and fit it again
local blast = { charges = 0 } -- Arcane Blast's charges: count, since (the first one), how (aura, cost, casts)

local function Plain(value)
	if ns.IsSecret(value) then return nil end
	return value
end

-- The rank you know, by number, or by its name in your spellbook if Forever gave it another
local function Resolve(ids)
	for _, id in ipairs(ids) do
		local known = IsPlayerSpell and IsPlayerSpell(id)
		if known and not ns.IsSecret(known) then return id end
	end
	local name = ns.SpellName(ids[1])
	local info = name and C_Spell and C_Spell.GetSpellInfo and C_Spell.GetSpellInfo(name)
	if type(info) == "table" and not ns.IsSecret(info) then return Plain(info.spellID) end
end

-- Cooling down? nil when the game won't say
local function Cooling(spell)
	local info = C_Spell.GetSpellCooldown(spell)
	if info == nil then return false end -- nothing running
	if type(info) ~= "table" or ns.IsSecret(info) then return nil end
	local active = Plain(info.isActive)
	if active == nil then
		local duration = Plain(info.duration)
		if duration == nil then return nil end
		active = duration > 0
	end
	return active and true or false, info
end

-- The global cooldown: true when a spell with no cooldown of its own is cooling down
local function GlobalRunning()
	for _, key in ipairs(GCD_REFS) do
		local spell = byKey[key].spell
		if spell then
			local cooling = Cooling(spell)
			if cooling ~= nil then return cooling end
		end
	end
end

-- Enough mana? Only a clear no hides it
local function Usable(spell)
	if not (C_Spell and C_Spell.IsSpellUsable) then return true end
	local usable = C_Spell.IsSpellUsable(spell)
	return Plain(usable) ~= false
end

-- A spell with a cooldown (Arcane Wrath, Fire Blast): ready? While the global cooldown runs every
-- spell looks cooling down: then it keeps what it was, unless you just cast it
local function Ready(s, now, gcd)
	local cooling, info = Cooling(s.spell)
	if info then
		-- Its own cooldown, as long as the game says it (talents shorten Fire Blast's)
		local duration = Plain(info.duration)
		if duration and duration > 1.6 then db.cd[s.key] = duration end
	end
	local cd = db.cd[s.key] or s.cd
	local fresh = s.castAt and now - s.castAt < cd
	if cooling == false then
		s.ready = true
	elseif cooling == true and gcd == false then
		s.ready = false
	elseif fresh then
		s.ready = false
	elseif s.castAt and not fresh and (cooling == nil or gcd) then
		s.ready = true
	end
	return s.ready ~= false
end

-- Arcane Blast's charges now: from its buff when the game shows it (out of combat), else from its
-- cost, else from your casts (they go once their time is over). nil when none of it can be read
local function BlastBuff()
	if C_Secrets and C_Secrets.ShouldAurasBeSecret and C_Secrets.ShouldAurasBeSecret() then return end
	if not (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex) then return end
	local name = ns.SpellName(STEPS[3].ids[1])
	if not name then return end
	local found = 0
	for _, filter in ipairs({ "HARMFUL", "HELPFUL" }) do
		for i = 1, 40 do
			local aura = C_UnitAuras.GetAuraDataByIndex("player", i, filter)
			if not aura then break end
			if ns.IsSecret(aura) then return end
			if Plain(aura.name) == name then
				local count, duration = Plain(aura.applications), Plain(aura.duration)
				if duration and duration > 0 then db.blastSeconds = duration end
				found = max(count or 1, 1)
			end
		end
	end
	return found
end

local function BlastCost(spell)
	if not (C_Spell and C_Spell.GetSpellPowerCost) then return end
	local costs = C_Spell.GetSpellPowerCost(spell)
	if type(costs) ~= "table" or ns.IsSecret(costs) then return end
	for _, c in ipairs(costs) do
		local kind, cost = Plain(c.type), Plain(c.cost)
		if kind == 0 and cost and cost > 0 then return cost end
	end
end

local function BlastCharges(now)
	local s = byKey.blast
	local seen = BlastBuff()
	local cost = BlastCost(s.spell)
	if seen then
		-- The buff says it: and with none, its cost is the base one
		blast.charges, blast.how = seen, "aura"
		blast.since = seen > 0 and (blast.since or now) or nil
		if seen == 0 and cost then db.blastCost[s.spell] = cost end
		return seen
	end
	local base = db.blastCost[s.spell]
	if cost and base then
		blast.how = "cost"
		return max(floor(cost / base - 1 + 0.5), 0)
	end
	if blast.counted then
		if blast.since and now - blast.since > (db.blastSeconds or BLAST_SECONDS) then
			blast.charges, blast.since = 0, nil
		end
		blast.how = "casts"
		return blast.charges
	end
	blast.how = nil
end

-- The icon of one step: a square with a thin dark edge
local function Square(parent, spell)
	local frame = CreateFrame("Frame", nil, parent)
	frame:SetAllPoints(parent)
	frame.edge = frame:CreateTexture(nil, "BACKGROUND")
	frame.edge:SetPoint("TOPLEFT", -1, 1)
	frame.edge:SetPoint("BOTTOMRIGHT", 1, -1)
	frame.edge:SetColorTexture(0, 0, 0, 0.9)
	frame.icon = frame:CreateTexture(nil, "ARTWORK")
	frame.icon:SetAllPoints()
	frame.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	frame.icon:SetTexture(ns.SpellIcon(spell))
	return frame
end

-- The buffs a step hangs on: Forever's numbers and any other the procs saw by that name
local function AuraList(s)
	local spells, ids = {}, {}
	local saved = s.from == "missiles" and ns.db.missiles or ns.db.procs
	local function Add(id)
		if spells[id] or (saved.ignored and saved.ignored[id]) then return end
		spells[id] = true
		ids[#ids + 1] = id
	end
	for _, id in ipairs(s.aura) do Add(id) end
	for id, key in pairs(saved.learned or {}) do
		if key == true or key == s.from then Add(id) end
	end
	table.sort(ids)
	return spells, table.concat(ids, ", ")
end

-- A step drawn by the game: its button exists while the buff is up, and with charges asked for
-- (Heating Up) the icon hangs from the bar the game shows only from that many on
local function DressAura(button, s)
	button:SetAllPoints(s.layer)
	button:EnableMouse(false)
	local parent = button
	if s.charges then
		local bar = CreateFrame("StatusBar", nil, button)
		bar:SetAllPoints(button)
		bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
		bar:SetStatusBarColor(0, 0, 0, 0)
		bar:SetMinMaxValues(0, 1)
		bar:SetValue(1)
		if not pcall(button.SetApplicationBar, button, bar, { minApplications = s.charges, maxApplications = s.charges }) then
			s.broken = true -- without the charges it would show with one: better not at all
			bar:Hide()
			return
		end
		parent = bar
	end
	s.square = Square(parent, s.spell)
	s.dressed = true
end

local function BuildAura(s)
	if s.container then
		pcall(s.container.SetEnabled, s.container, false)
		s.container:Hide()
		s.container, s.watching, s.dressed, s.square = nil, nil, nil, nil
	end
	if s.broken or not s.spell or not (CustomAuraContainerAuraProcessingPolicy and C_UnitAuras) then return end
	if s.from == "heating" and not (ns.HasProcTalent and ns.HasProcTalent("heating")) then return end
	local spells, list = AuraList(s)
	local ok, box = pcall(CreateFrame, "AuraContainer", nil, s.layer, "CustomAuraContainerTemplate")
	if not ok or not box then
		s.broken = true
		return
	end
	box:SetAllPoints(s.layer)
	box:SetEnabled(false)
	box:SetAuraProcessingPolicy(CustomAuraContainerAuraProcessingPolicy.None)
	if not pcall(box.AddAuraSlot, box, "MageGodRotation" .. s.key, "HELPFUL", {
		candidateFilters = { includeSpellIDs = spells },
		initializeFrame = function(button) DressAura(button, s) end,
	}) then
		s.broken = true
		return
	end
	box:SetUnit("player")
	box:SetEnabled(true)
	s.container, s.watching = box, list
end

-- Each step's layer, the first one on top; the spells you know, and the game's part
local function Build()
	if InCombatLockdown() then
		pending = true
		return
	end
	for _, s in ipairs(STEPS) do
		local spell = db.steps[s.key] ~= false and Resolve(s.ids) or nil
		if not s.layer then
			-- The game's steps can't hang from the frame the addon hides in a fight: they go apart,
			-- on top of it, and are only shown or hidden out of combat
			s.layer = CreateFrame("Frame", nil, s.aura and UIParent or place)
			s.layer:SetFrameStrata("MEDIUM")
			s.layer:SetAllPoints(place)
		end
		s.layer:SetFrameLevel(BASE_LEVEL + (#STEPS - s.order + 1) * GAP)
		local changed = spell ~= s.spell
		s.spell = spell
		if s.aura then
			local list = spell and select(2, AuraList(s)) or ""
			if changed or list ~= (s.watching or "") then BuildAura(s) end
		else
			if not s.square and spell then s.square = Square(s.layer, spell) end
			if s.square then
				s.square.icon:SetTexture(spell and ns.SpellIcon(spell))
				s.square:Hide()
			end
		end
	end
end

-- Shown: in a fight, or with an enemy you can attack targeted
local function Wanted()
	if not (db.enabled and ns.IsMage()) then return false end
	if InCombatLockdown() then return true end
	if not UnitExists("target") then return false end
	local enemy = Plain(UnitCanAttack("player", "target"))
	local dead = Plain(UnitIsDeadOrGhost("target"))
	return enemy == true and not dead
end

-- What the addon shows itself: each step's icon on or off. The game's steps show on their own,
-- over the ones under them
function ns.UpdateRotation()
	if not place then return end
	local show = Wanted()
	if ns.unlocked then
		spot:Show()
		place:Show()
		return
	end
	spot:Hide()
	place:SetShown(show)
	if not InCombatLockdown() then
		for _, s in ipairs(STEPS) do
			if s.aura and s.layer then s.layer:SetShown(show) end
		end
	end
	if not show then return end
	local now = GetTime()
	local gcd = GlobalRunning()
	for _, s in ipairs(STEPS) do
		if s.square and not s.aura then
			local on = s.spell ~= nil and Usable(s.spell)
			if on and s.cd then on = Ready(s, now, gcd) end
			if on and s.key == "blast" then
				local charges = BlastCharges(now)
				on = charges == nil or charges < BLAST_CHARGES
			end
			s.square:SetShown(on and true or false)
			s.on = on
		end
	end
end

function ns.StyleRotation()
	if not place then return end
	if InCombatLockdown() then
		pending = true
		return
	end
	place:SetSize(db.size, db.size)
	ns.PlaceFrame(place)
	Build()
	ns.UpdateRotation()
end

-- Your casts: the cooldowns start, and Arcane Blast's charges add up (when the game says which
-- spell it was)
local function Cast(spellID)
	local name = Plain(ns.SpellName(spellID))
	local now = GetTime()
	for _, s in ipairs(STEPS) do
		if s.spell and (spellID == s.spell or name and name == ns.SpellName(s.spell)) then
			s.castAt = now
			if s.cd then s.ready = false end
			if s.key == "blast" then
				if not blast.since or now - blast.since > (db.blastSeconds or BLAST_SECONDS) then
					blast.charges, blast.since = 0, now
				end
				blast.charges = min(blast.charges + 1, 4)
				blast.counted = true
			end
		end
	end
end

-- /magegod rotation: what each step is and how it's read
local function Report()
	if not ns.IsMage() then return end
	for _, s in ipairs(STEPS) do
		local name = s.spell and ns.SpellName(s.spell) or ns.SpellName(s.ids[1]) or s.key
		local state
		if db.steps[s.key] == false then
			state = L.ROTATION_OFF
		elseif not s.spell then
			state = L.ROTATION_UNKNOWN
		elseif s.aura then
			state = s.container and format(L.ROTATION_WATCHING, s.watching) or L.ROTATION_REFUSED
		else
			state = s.on and L.ROTATION_ON or L.ROTATION_WAITING
		end
		ns.Print(format("%d. %s: %s", s.order, name, state))
	end
	ns.Print(format(L.ROTATION_BLAST, L["ROTATION_HOW_" .. (blast.how or "none")]))
end
ns.commands.rotation = Report
ns.commands.rotacion = Report

-- For the tests
function ns.RotationState()
	return { place = place, steps = STEPS, blast = blast }
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(self, event, unit, _, spellID)
	if event == "PLAYER_LOGIN" then
		db = ns.db.rotation
		place = CreateFrame("Frame", "MageGodRotation", UIParent)
		place:SetFrameStrata("MEDIUM")
		place:SetFrameLevel(BASE_LEVEL)
		place:SetSize(db.size, db.size)
		place:Hide()
		-- While you move it: a sample
		spot = CreateFrame("Frame", nil, place)
		spot:SetAllPoints(place)
		spot:SetFrameLevel(BASE_LEVEL + (#STEPS + 2) * GAP)
		Square(spot, STEPS[1].ids[1])
		spot:Hide()
		ns.Movable(place, "rotation", DEFAULT_POINT, L.ROTATION_NAME)
		table.insert(ns.refreshers, ns.StyleRotation)
		self:RegisterEvent("PLAYER_REGEN_ENABLED")
		self:RegisterEvent("PLAYER_REGEN_DISABLED")
		self:RegisterEvent("PLAYER_TARGET_CHANGED")
		self:RegisterEvent("SPELLS_CHANGED")
		self:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
		pcall(self.RegisterEvent, self, "CHARACTER_POINTS_CHANGED")
		ns.StyleRotation()
		C_Timer.NewTicker(TICK, ns.UpdateRotation)
		return
	elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
		if unit == "player" and spellID and not ns.IsSecret(spellID) then Cast(spellID) end
	elseif event == "PLAYER_REGEN_ENABLED" then
		if pending then
			pending = false
			ns.StyleRotation()
		end
	elseif event == "SPELLS_CHANGED" or event == "CHARACTER_POINTS_CHANGED" then
		Build()
	end
	ns.UpdateRotation()
end)
