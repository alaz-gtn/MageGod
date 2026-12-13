local _, ns = ...
local L = ns.L

-- The rotation: one icon with the spell to cast now, by your priorities (asked for on 9 Dec 2026;
-- this order since 13 Dec 2026, after the user's raid guide):
-- 1. Pyroblast with the 3 charges of Heating Up (only then: no opener, boss or not)
-- 2. Fire Blast, whenever it's ready (under Pyroblast: with 3 charges that's what's asked for)
-- 3. Arcane Wrath, whenever it's ready
-- 4. Arcane Missiles with Missile Barrage up
-- 5. Arcane Blast until it has the charges you set (2 at first, so the mana lasts: each charge
--    doubles its cost; the guide keeps 4)
-- 6. Scorch, to fill
-- Each step is a layer and the higher one covers the ones under it: what shows is the first one on.
-- In combat Forever hides your buffs from addons, so the two that hang on a buff (Missile Barrage,
-- Heating Up) are drawn by the game, inside an aura container's button, as the procs are: the
-- addon builds them and the game shows them. The others the addon works out: whether the spell is
-- cooling down (the game says that much in a fight, though the global cooldown makes every spell
-- look so), whether you have the mana, and Arcane Blast's charges, from its buff out of combat,
-- from its cost (each charge doubles it) or by counting your casts. If none of that can be read,
-- Arcane Blast shows without the 2-charge rule.
-- Beside it, half its size, the next one (asked for on 9 Dec 2026): what would be first once you've
-- cast this one (its cooldown starts, the proc goes, Arcane Blast gets one more charge), counting the
-- cooldowns over by then. That one the addon draws itself, so it needs the procs' state: out of a
-- fight from the buffs, in one from the glow the game puts on the spell, once the addon has seen that
-- the glow goes with the buff (out of combat). Without it, in a fight it takes the proc as not up
local DEFAULT_POINT = { "CENTER", "CENTER", 0, -110 }
local TICK = 0.1
local GAP = 10 -- frame levels between two steps
local BASE_LEVEL = 5
local BLAST_CHARGES = 2 -- Arcane Blast up to this many charges, unless you set it otherwise
local BLAST_SECONDS = 18 -- how long its charges last, until the addon sees them (the guide says 18)

local STEPS = {
	{ key = "pyro", ids = { 11366, 12505, 12522, 12523, 12524, 12525, 12526, 18809 },
		aura = { 400625 }, charges = 3, from = "heating" }, -- with 3 charges of Heating Up
	{ key = "fireBlast", ids = { 2136, 2137, 2138, 8412, 8413, 10197, 10199 }, cd = 8 }, -- Fire Blast
	{ key = "wrath", ids = { 1326079, 1326080, 1326081, 1326082 }, cd = 6 }, -- Arcane Wrath (Forever)
	{ key = "missiles", ids = { 5143, 5144, 5145, 8416, 8417, 10211, 10212, 25345 },
		aura = { 400589, 401736, 467409 }, from = "missiles" }, -- with Missile Barrage
	{ key = "blast", ids = { 400574, 1239696, 1239697, 1239699, 1239700 } }, -- Arcane Blast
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

local NEXT_GAP = 4 -- between the icon and the next one
local SWIPE_ALPHA = 0.8 -- the sweep's darkness
local GLOW_MISSES = 3 -- the glow said otherwise this many times: it isn't trusted

local db
local place, spot, after, sweep
local GCD_SPELL = 61304 -- the global cooldown, as a spell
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

-- Seconds left of the global cooldown, from the game's own timer for it; nil when it won't say.
-- Only this greys the icons: the spells' own cooldowns look like it and greyed what you could cast
local QUEUE = 0.4 -- this close to the end the game already takes the next spell
local function GlobalLeft(now)
	local info = C_Spell.GetSpellCooldown(GCD_SPELL)
	if info == nil then return 0 end
	if type(info) ~= "table" or ns.IsSecret(info) then return nil end
	local start, duration = Plain(info.startTime), Plain(info.duration)
	if start == nil or duration == nil then return nil end
	if duration <= 0 then return 0 end
	return max(start + duration - now, 0)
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

-- Enough mana? Only a clear no leaves it out, unless all it lacks is mana: then it stays, in blue
local function Usable(spell)
	if not (C_Spell and C_Spell.IsSpellUsable) then return true, false end
	local usable, noMana = C_Spell.IsSpellUsable(spell)
	usable, noMana = Plain(usable), Plain(noMana)
	if usable == false and noMana == true then return true, true end
	return usable ~= false, false
end

-- The colours of the game's action buttons: blue without the mana, red out of range (nothing when
-- the game keeps the range secret)
local NO_MANA = { 0.5, 0.5, 1 }
local OUT_OF_RANGE = { 0.8, 0.1, 0.1 }

local function OutOfRange(spell)
	if not (C_Spell and C_Spell.IsSpellInRange) or not UnitExists("target") then return false end
	-- By name, as your spellbook has it: the number can miss the reach your talents give it
	local within = Plain(C_Spell.IsSpellInRange(ns.SpellName and ns.SpellName(spell) or spell, "target"))
	return within == false or within == 0
end

-- Colours an icon for its spell: "mana", "range" or nil
local function Tint(icon, spell)
	local _, noMana = Usable(spell)
	local why = noMana and "mana" or (OutOfRange(spell) and "range") or nil
	local c = why == "mana" and NO_MANA or why == "range" and OUT_OF_RANGE or nil
	if c then icon:SetVertexColor(c[1], c[2], c[3]) else icon:SetVertexColor(1, 1, 1) end
	return why
end

-- A spell with a cooldown (Arcane Wrath, Fire Blast): ready? While the global cooldown runs every
-- spell looks cooling down: then it keeps what it was, unless you just cast it
local function Ready(s, now, gcd)
	local cooling, info = Cooling(s.spell)
	local cd = db.cd[s.key] or s.cd
	-- How long until it's back, for the next icon: from the game, or from your cast
	s.left = s.castAt and cd - (now - s.castAt) or nil
	if info then
		-- Its own cooldown, as long as the game says it (talents shorten Fire Blast's)
		local duration, start = Plain(info.duration), Plain(info.startTime)
		if duration and duration > 1.6 then
			db.cd[s.key] = duration
			cd = duration
			if start then s.left = start + duration - now end
		end
	end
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
	local name = ns.SpellName(byKey.blast.ids[1])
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

-- The glow the game puts on a spell (a proc up): true, false, or nil when it won't say
local function Glow(spell)
	local check = C_SpellActivationOverlay and C_SpellActivationOverlay.IsSpellOverlayed or IsSpellOverlayed
	if not check then return nil end
	local ok, glowing = pcall(check, spell)
	if not ok then return nil end
	glowing = Plain(glowing)
	if glowing == nil then return nil end
	return glowing and true or false
end

-- The buff a game-drawn step hangs on, with the charges it asks for: out of combat only
local function BuffUp(s)
	if C_Secrets and C_Secrets.ShouldAurasBeSecret and C_Secrets.ShouldAurasBeSecret() then return end
	if not (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex and s.spells) then return end
	for i = 1, 40 do
		local aura = C_UnitAuras.GetAuraDataByIndex("player", i, "HELPFUL")
		if not aura then break end
		if ns.IsSecret(aura) then return end
		local id = Plain(aura.spellId)
		if id and s.spells[id] then
			return (Plain(aura.applications) or 1) >= (s.charges or 1)
		end
	end
	return false
end

-- A game-drawn step on now? From its buff out of combat (and then the addon learns whether its glow
-- goes with it), from its glow in a fight if it does. nil: can't tell
local function ProcUp(s)
	if not s.container then return false end -- the game doesn't draw it: never first
	local glow = Glow(s.spell)
	local seen = BuffUp(s)
	local learned = db.glow[s.key] or {}
	if seen ~= nil then
		if glow ~= nil and (seen or glow) then
			if glow == seen then
				learned.yes = min((learned.yes or 0) + 1, 1000)
			else
				learned.no = min((learned.no or 0) + 1, 1000)
			end
			db.glow[s.key] = learned
		end
		return seen
	end
	if glow ~= nil and (learned.yes or 0) > 0 and (learned.no or 0) < GLOW_MISSES then return glow end
end

local function GlowTrusted(s)
	local learned = db.glow[s.key] or {}
	return (learned.yes or 0) > 0 and (learned.no or 0) < GLOW_MISSES
end

-- How long a spell takes to cast, for what's back by then: the global cooldown at least
local function CastTime(spell)
	local info = C_Spell and C_Spell.GetSpellInfo and C_Spell.GetSpellInfo(spell)
	local ms = type(info) == "table" and not ns.IsSecret(info) and Plain(info.castTime) or nil
	return max((ms or 0) / 1000, 1.5)
end

-- A cooldown sweep over a frame: the game counts down what the addon may not read in a fight
local function Timer(frame, numbers)
	local ok, cooldown = pcall(CreateFrame, "Cooldown", nil, frame, "CooldownFrameTemplate")
	if not ok or not cooldown then return end
	cooldown:SetAllPoints(frame)
	if cooldown.SetDrawEdge then cooldown:SetDrawEdge(false) end
	if cooldown.SetDrawBling then cooldown:SetDrawBling(false) end
	if cooldown.SetHideCountdownNumbers then cooldown:SetHideCountdownNumbers(not numbers) end
	-- Dark, so the wait shows: the game's is too faint over an icon
	if cooldown.SetSwipeColor then cooldown:SetSwipeColor(0, 0, 0, SWIPE_ALPHA) end
	return cooldown
end

-- What a spell waits for: the game's timer (its cooldown, or the global one), else what the addon
-- worked out (left of total), else nothing
local function Sweep(cooldown, spell, left, total, now)
	if not cooldown then return end
	if cooldown.SetCooldownFromDurationObject and C_Spell.GetSpellCooldownDuration then
		if pcall(function()
			cooldown:SetCooldownFromDurationObject(C_Spell.GetSpellCooldownDuration(spell, false), true)
		end) then return end
	end
	local info = C_Spell.GetSpellCooldown(spell)
	local start = type(info) == "table" and not ns.IsSecret(info) and Plain(info.startTime) or nil
	local duration = type(info) == "table" and not ns.IsSecret(info) and Plain(info.duration) or nil
	if start and duration and duration > 0 then
		cooldown:SetCooldown(start, duration)
	elseif left and left > 0 and total and total > 0 then
		cooldown:SetCooldown(now + left - total, total)
	elseif cooldown.Clear then
		cooldown:Clear()
	end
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
	s.spells = spells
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
		-- The next one's place too, with a sample
		after.square.icon:SetTexture(ns.SpellIcon(byKey.blast.ids[1]))
		after:SetShown(db.next and true or false)
		return
	end
	spot:Hide()
	place:SetShown(show)
	-- The game's steps stay out whenever the rotation is on: they can only be shown out of combat, and
	-- shown only with a target they missed every fight started without one (1.7.3: Missile Barrage up,
	-- Arcane Blast on top). They draw nothing until their buff is up
	if not InCombatLockdown() then
		local keep = db.enabled and ns.IsMage() and true or false
		for _, s in ipairs(STEPS) do
			if s.aura and s.layer then s.layer:SetShown(keep) end
		end
	end
	if not show then return end
	local now = GetTime()
	local gcd = GlobalRunning()
	local left = GlobalLeft(now)
	local grey = left ~= nil and left > QUEUE
	local charges
	for _, s in ipairs(STEPS) do
		if s.aura then
			s.on = ProcUp(s)
		elseif s.square then
			local on = s.spell ~= nil and Usable(s.spell)
			s.usable = on
			if on and s.cd then on = Ready(s, now, gcd) end
			if on and s.key == "blast" then
				charges = BlastCharges(now)
				on = charges == nil or charges < (db.blastStacks or BLAST_CHARGES)
			end
			s.square:SetShown(on and true or false)
			-- In grey while the global cooldown runs (the game's own steps can't be touched in a fight)
			s.square.icon:SetDesaturated(grey)
			s.tint = on and Tint(s.square.icon, s.spell) or nil
			s.on = on
		else
			s.on = false
		end
	end
	-- Over whichever step shows: the global cooldown
	Sweep(sweep.cooldown, GCD_SPELL, nil, nil, now)
	ns.UpdateNext(now, charges)
end

-- The next one: the first step on once you've cast the one shown now
function ns.UpdateNext(now, charges)
	local first
	for _, s in ipairs(STEPS) do
		if s.on then
			first = s
			break
		end
	end
	local soon = first and CastTime(first.spell) or 0
	local nextStep
	for _, s in ipairs(STEPS) do
		local on = s.on and true or false
		if s == first then
			-- Cast: its cooldown starts and the proc goes; Arcane Blast one charge more; Scorch stays
			if s.key == "blast" then
				on = charges == nil or charges + 1 < (db.blastStacks or BLAST_CHARGES)
			elseif s.key ~= "scorch" then
				on = false
			end
		elseif not on and s.cd and s.usable and s.left and s.left > 0 and s.left <= soon then
			on = true -- back by the time this one's cast
		end
		if on then
			nextStep = s
			break
		end
	end
	ns.rotationNext = nextStep and nextStep.key or nil
	if not (after and db.next and first and nextStep) then
		if after then after:Hide() end
		return
	end
	after.square.icon:SetTexture(ns.SpellIcon(nextStep.spell))
	-- In grey while its own cooldown runs
	after.square.icon:SetDesaturated(nextStep.cd ~= nil and not nextStep.on and true or false)
	ns.rotationNextTint = Tint(after.square.icon, nextStep.spell)
	-- Its wait: its own cooldown, or the global one
	Sweep(after.cooldown, nextStep.spell, nextStep.left, db.cd[nextStep.key] or nextStep.cd, now)
	after:Show()
end

function ns.StyleRotation()
	if not place then return end
	if InCombatLockdown() then
		pending = true
		return
	end
	place:SetSize(db.size, db.size)
	after:SetSize(floor(db.size / 2 + 0.5), floor(db.size / 2 + 0.5))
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
			state = s.container and format(L.ROTATION_WATCHING, s.watching) .. " " .. (GlowTrusted(s) and L.ROTATION_GLOW or L.ROTATION_NO_GLOW)
				or L.ROTATION_REFUSED
		else
			state = s.on and L.ROTATION_ON or L.ROTATION_WAITING
		end
		ns.Print(format("%d. %s: %s", s.order, name, state))
	end
	ns.Print(format(L.ROTATION_BLAST, L["ROTATION_HOW_" .. (blast.how or "none")]))
	local nextStep = ns.rotationNext and byKey[ns.rotationNext]
	ns.Print(format(L.ROTATION_NEXT, nextStep and nextStep.spell and ns.SpellName(nextStep.spell) or "-"))
end
ns.commands.rotation = Report
ns.commands.rotacion = Report
ns.commands.consumables = function() ns.ConsumablesReport() end
ns.commands.consumibles = ns.commands.consumables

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
		-- The next one: half its size, to its right
		after = CreateFrame("Frame", "MageGodRotationNext", place)
		after:SetPoint("LEFT", place, "RIGHT", NEXT_GAP, 0)
		after:SetSize(floor(db.size / 2 + 0.5), floor(db.size / 2 + 0.5))
		after.square = Square(after, byKey.blast.ids[1])
		after.cooldown = Timer(after.square, true)
		-- The global cooldown over the icon, above every step's layer
		sweep = CreateFrame("Frame", "MageGodRotationSweep", place)
		sweep:SetAllPoints(place)
		sweep:SetFrameStrata("MEDIUM")
		sweep:SetFrameLevel(BASE_LEVEL + (#STEPS + 1) * GAP)
		sweep.cooldown = Timer(sweep, false)
		after:Hide()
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
