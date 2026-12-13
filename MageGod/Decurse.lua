local _, ns = ...
local L = ns.L

-- Curses on your party, as Decursive (asked for on 13 Dec 2026): five thin strips, you and the four with
-- you, and one lights up while that one carries a curse, with its icon, its time and the player's
-- name; a click removes it (Remove Lesser Curse). Nothing shows while there's nothing to remove.
-- Forever hides the others' auras from addons in a fight, so the game draws them itself: an aura
-- container per party member, set to curses only, and the game shows the button when one comes. The
-- clicks are secure buttons, one per place in the party, set out of combat; they can't come or go in
-- a fight, so they stay there (bare) while you're grouped: a click on an empty place only gets the
-- game's "nothing to remove". In a raid (asked for on 13 Dec 2026) the same, forty strips: a row
-- for each raid group, five in a row, the first row where the party's is and the rest under it; each
-- strip goes to its place out of combat, as the groups are then. Off until you turn it on
local SPELL = 475 -- Remove Lesser Curse
local UNITS = { "player", "party1", "party2", "party3", "party4" }
local RAID = {}
for i = 1, 40 do RAID[i] = "raid" .. i end
local WIDTH, HEIGHT, GAP = 72, 14, 4 -- thin strips side by side
local CURSE = { 0.64, 0.19, 0.79 } -- the game's colour for curses
local DEFAULT_POINT = { "CENTER", "CENTER", 0, 160 }

local db, holder
local boxes = {}
local raidBoxes = {}
local pending -- a change asked for in a fight, done after it
local MakeContainer

local function Plain(value)
	if ns.IsSecret(value) then return nil end
	return value
end

local function Name(unit)
	if not UnitName then return "" end
	local name = Plain(UnitName(unit))
	return type(name) == "string" and name or ""
end

-- The button the game shows with a curse: a thin purple strip with the curse's icon at its left
-- and the player's name, and the time left drawn over the icon (asked for thin on 13 Dec 2026)
local function Style(button, box)
	button:SetAllPoints(box)
	button:EnableMouse(false) -- the click is the secure button's, over it
	local edge = button:CreateTexture(nil, "BACKGROUND")
	edge:SetPoint("TOPLEFT", -1, 1)
	edge:SetPoint("BOTTOMRIGHT", 1, -1)
	edge:SetColorTexture(CURSE[1], CURSE[2], CURSE[3], 1)
	local fill = button:CreateTexture(nil, "BORDER")
	fill:SetAllPoints(button)
	fill:SetColorTexture(CURSE[1] * 0.35, CURSE[2] * 0.35, CURSE[3] * 0.35, 0.95)
	local icon = button:CreateTexture(nil, "ARTWORK")
	icon:SetPoint("TOPLEFT")
	icon:SetPoint("BOTTOMLEFT")
	icon:SetWidth(HEIGHT)
	icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	pcall(button.SetIcon, button, icon)
	local ok, cooldown = pcall(CreateFrame, "Cooldown", nil, button, "CooldownFrameTemplate")
	if ok and cooldown then
		cooldown:SetAllPoints(icon)
		pcall(cooldown.SetDrawEdge, cooldown, false)
		pcall(cooldown.SetHideCountdownNumbers, cooldown, true) -- too small for numbers
		pcall(cooldown.SetUseAuraDisplayTime, cooldown, true)
		pcall(button.SetDurationCooldown, button, cooldown)
	end
	local label = button:CreateFontString(nil, "OVERLAY")
	label:SetPoint("LEFT", icon, "RIGHT", 4, 0)
	label:SetPoint("RIGHT", button, "RIGHT", -3, 0)
	label:SetJustifyH("LEFT")
	label:SetWordWrap(false)
	ns.ThinFont(label, 11)
	label:SetTextColor(1, 0.9, 1)
	-- The game's button is forbidden to addons once built: the name goes in now and is never touched
	-- again. When someone else takes that place in the party, Update builds a new container
	box.styledName = Name(box.unit)
	label:SetText(box.styledName)
end

-- The game's aura container for one square, curses only. Built again (a new slot key) when the one
-- in that place changes, since the name on the old button can't be rewritten
local built = 0
MakeContainer = function(box, i)
	if box.container then
		pcall(box.container.SetEnabled, box.container, false)
		pcall(box.container.Hide, box.container)
		box.container = nil
	end
	box.styledName = nil
	if not (CustomAuraContainerAuraProcessingPolicy and C_UnitAuras) then return end
	local ok, container = pcall(CreateFrame, "AuraContainer", nil, box, "CustomAuraContainerTemplate")
	if not (ok and container) then return end
	built = built + 1
	container:SetAllPoints(box)
	container:SetEnabled(false)
	container:SetAuraProcessingPolicy(CustomAuraContainerAuraProcessingPolicy.None)
	if pcall(container.AddAuraSlot, container, "MageGodDecurse" .. i .. "_" .. built, "HARMFUL", {
		candidateFilters = { includeDispelTypes = { Curse = true } },
		initializeFrame = function(button) Style(button, box) end,
	}) then
		container:SetUnit(box.unit)
		box.container = container
	end
end

local function Wanted()
	if not (db.enabled and ns.IsMage()) then return false end
	if ns.unlocked then return true end
	return IsInGroup() and ns.Knows({ SPELL }) or false
end

-- Where a strip goes: its place in a row, the row (0 is the top one, where the party's are)
local function Place(box, column, row)
	box:ClearAllPoints()
	box:SetPoint("TOPLEFT", holder, "TOPLEFT", column * (WIDTH + GAP), -row * (HEIGHT + GAP))
end

-- One strip, out of combat: shown or not, its container on or off, its click
local function Set(box, i, here, spell)
	if box.styledName and box.styledName ~= Name(box.unit) then MakeContainer(box, box.key) end
	if box.container then pcall(box.container.SetEnabled, box.container, here) end
	box.sample:SetShown(ns.unlocked and here and true or false)
	local click = box.click
	if here and spell and not ns.unlocked then
		click:SetAttribute("spell1", spell)
		click:Show()
	else
		click:Hide()
	end
	box:SetShown(here)
end

-- Out of combat: the squares and their clicks for who's in the party now
local function Update()
	if not holder then return end
	if InCombatLockdown() then
		pending = true
		return
	end
	pending = false
	local want = Wanted()
	local spell = ns.SpellName(SPELL)
	local raid = IsInRaid and IsInRaid() and true or false
	for i, box in ipairs(boxes) do
		local here = want and not raid and (ns.unlocked or box.unit == "player" or UnitExists(box.unit)) and true or false
		Set(box, i, here, spell)
	end
	-- In a raid: a row per raid group, each in the order the game lists them
	local used = {}
	for i, box in ipairs(raidBoxes) do
		local here, group = false, nil
		if want and raid and UnitExists(box.unit) then
			local subgroup
			if GetRaidRosterInfo then subgroup = select(3, GetRaidRosterInfo(i)) end
			group = (type(subgroup) == "number" and not ns.IsSecret(subgroup)) and subgroup or 1
			here = true
		end
		if here then
			used[group] = (used[group] or 0) + 1
			Place(box, (used[group] - 1) % #UNITS, group - 1)
		end
		Set(box, i, here, spell)
	end
	holder:SetShown(want)
end
ns.UpdateDecurse = Update

local function Build()
	holder = CreateFrame("Frame", "MageGodDecurse", UIParent)
	holder:SetSize(#UNITS * WIDTH + (#UNITS - 1) * GAP, HEIGHT)
	holder:SetFrameStrata("MEDIUM")
	holder:Hide()
	local all = {}
	for i, unit in ipairs(UNITS) do all[#all + 1] = { unit = unit, list = boxes, i = i } end
	for i, unit in ipairs(RAID) do all[#all + 1] = { unit = unit, list = raidBoxes, i = i } end
	for n, entry in ipairs(all) do
		local unit, i = entry.unit, n
		local box = CreateFrame("Frame", nil, holder)
		box:SetSize(WIDTH, HEIGHT)
		box.unit = unit
		box.key = n
		Place(box, (entry.i - 1) % #UNITS, entry.list == boxes and 0 or math.floor((entry.i - 1) / #UNITS))
		-- While you move it: where each square goes
		box.sample = box:CreateTexture(nil, "BACKGROUND")
		box.sample:SetAllPoints()
		box.sample:SetColorTexture(CURSE[1], CURSE[2], CURSE[3], 0.5)
		box.sample:Hide()
		MakeContainer(box, i)
		local click = CreateFrame("Button", "MageGodDecurseClick" .. i, box, "SecureActionButtonTemplate")
		click:SetAllPoints(box)
		click:SetFrameLevel(box:GetFrameLevel() + 20)
		click:RegisterForClicks("AnyUp", "AnyDown")
		click:SetAttribute("type1", "spell")
		click:SetAttribute("unit1", unit)
		click:Hide()
		box.click = click
		box:Hide()
		entry.list[entry.i] = box
	end
	ns.Movable(holder, "decurse", DEFAULT_POINT, L.DECURSE)
end

function ns.DecurseState()
	return { holder = holder, boxes = boxes, raidBoxes = raidBoxes }
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(self, event)
	if event == "PLAYER_LOGIN" then
		db = ns.db.decurse
		Build()
		for _, e in ipairs({ "GROUP_ROSTER_UPDATE", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED", "SPELLS_CHANGED" }) do
			pcall(self.RegisterEvent, self, e)
		end
		table.insert(ns.refreshers, Update)
		Update()
	elseif event == "PLAYER_REGEN_ENABLED" then
		if pending then Update() end
	else
		Update()
	end
end)
