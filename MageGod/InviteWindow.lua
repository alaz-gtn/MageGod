local _, ns = ...
local L = ns.L

-- The players the invites brought in, in a small window of their own (asked for on 12 Dec 2026: "necesito
-- ver claro ... que pedía cada uno ... y un chat con él en una ventanita"). On the left, one row each:
-- who, what they asked for (the portal to which city, or mage water), how long ago, and whether they're
-- in your group yet. On the right, the one picked: the message they asked in, your whispers back and
-- forth, and a box to whisper them. It opens on its own with each invite (it can be turned off); /magegod
-- invites opens it any time. Only this session's: a reload starts it empty.
local WIDTH, HEIGHT = 520, 300
local LIST = 180 -- the list's width
local ROW = 34
local ROWS = 7
local KEEP = 20 -- the most players kept
local ACCENT = { 0.25, 0.78, 0.92 }
local TEXT = { 0.92, 0.94, 0.97 }
local MUTED = { 0.58, 0.62, 0.68 }
local JOINED = { 0.45, 0.85, 0.45 }
local WAITING = { 1, 0.78, 0.3 }
local THEM = { 1, 0.5, 1 } -- the game's whisper colour
local ME = { 0.85, 0.6, 1 }

local log = {} -- newest first: { name, short, wants, said, at, joined, lines = { { me, text } } }
ns.inviteLog = log
local window, rows, picked, view, header, wants, said, box, again

local function Rect(parent, layer, r, g, b, a, sublevel)
	local t = parent:CreateTexture(nil, layer, nil, sublevel)
	t:SetColorTexture(r, g, b, a or 1)
	return t
end

local function Text(parent, template, color)
	local fs = parent:CreateFontString(nil, "ARTWORK", template or "GameFontHighlight")
	fs:SetTextColor(unpack(color or TEXT))
	fs:SetJustifyH("LEFT")
	return fs
end

local function Ago(at)
	local minutes = floor((GetTime() - at) / 60)
	if minutes < 1 then return L.INVITE_NOW end
	return format(L.INVITE_AGO, minutes)
end

local function Find(name)
	for _, e in ipairs(log) do
		if e.name == name or e.short == name then return e end
	end
end

-- The rows, the one picked and its talk
local function Paint()
	if not window then return end
	for i, row in ipairs(rows) do
		local e = log[i]
		row:SetShown(e ~= nil)
		if e then
			row.name:SetText(e.short)
			row.wants:SetText(e.wants .. "  ·  " .. Ago(e.at))
			row.state:SetText(e.joined and L.INVITE_JOINED or e.taken and L.INVITE_TAKEN or L.INVITE_WAITING)
			row.state:SetTextColor(unpack(e.joined and JOINED or e.taken and MUTED or WAITING))
			row.mark:SetShown(e == picked)
		end
	end
	view:SetShown(picked ~= nil)
	if not picked then return end
	header:SetText(picked.short)
	wants:SetText(picked.wants)
	said:SetText(format(L.INVITE_SAID, picked.said or ""))
	again:SetShown(not picked.joined)
	view.talk:Clear()
	for _, line in ipairs(picked.lines) do
		local c = line[1] and ME or THEM
		local text = line[1] and format(L.INVITE_ME, line[2]) or format(L.INVITE_THEM, picked.short, line[2])
		view.talk:AddMessage(text, c[1], c[2], c[3])
	end
end

local function Pick(e)
	picked = e
	Paint()
end

local function Build()
	window = CreateFrame("Frame", "MageGodInvites", UIParent)
	window:SetSize(WIDTH, HEIGHT)
	window:SetPoint("CENTER", 0, 120)
	window:SetFrameStrata("HIGH")
	window:SetToplevel(true)
	window:EnableMouse(true)
	window:SetMovable(true)
	window:SetClampedToScreen(true)
	window:RegisterForDrag("LeftButton")
	window:SetScript("OnDragStart", window.StartMoving)
	window:SetScript("OnDragStop", window.StopMovingOrSizing)
	table.insert(UISpecialFrames, "MageGodInvites") -- Escape closes it
	local edge = Rect(window, "BACKGROUND", 0, 0, 0, 0.9, -8)
	edge:SetPoint("TOPLEFT", -1, 1)
	edge:SetPoint("BOTTOMRIGHT", 1, -1)
	Rect(window, "BACKGROUND", 0.06, 0.07, 0.09, 0.97, -7):SetAllPoints()
	local side = Rect(window, "BACKGROUND", 0.04, 0.05, 0.07, 0.98, -6)
	side:SetPoint("TOPLEFT", 0, -30)
	side:SetPoint("BOTTOMLEFT")
	side:SetWidth(LIST)
	local line = Rect(window, "ARTWORK", ACCENT[1], ACCENT[2], ACCENT[3], 0.5)
	line:SetPoint("TOPLEFT", 0, -30)
	line:SetPoint("TOPRIGHT", 0, -30)
	line:SetHeight(1)
	local title = window:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	title:SetPoint("TOPLEFT", 12, -9)
	title:SetTextColor(unpack(ACCENT))
	title:SetText(L.INVITE_TITLE)
	local close = CreateFrame("Button", nil, window, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", 2, 2)
	close:SetScript("OnClick", function() window:Hide() end)

	rows = {}
	for i = 1, ROWS do
		local row = CreateFrame("Button", nil, window)
		row:SetSize(LIST, ROW)
		row:SetPoint("TOPLEFT", 0, -31 - (i - 1) * ROW)
		local hl = row:CreateTexture(nil, "HIGHLIGHT")
		hl:SetAllPoints()
		hl:SetColorTexture(1, 1, 1, 0.05)
		row.mark = Rect(row, "BACKGROUND", ACCENT[1], ACCENT[2], ACCENT[3], 0.14)
		row.mark:SetAllPoints()
		row.name = Text(row, "GameFontHighlight")
		row.name:SetPoint("TOPLEFT", 10, -4)
		row.state = Text(row, "GameFontHighlightSmall")
		row.state:SetPoint("TOPRIGHT", -8, -5)
		row.state:SetJustifyH("RIGHT")
		row.wants = Text(row, "GameFontHighlightSmall", MUTED)
		row.wants:SetPoint("BOTTOMLEFT", 10, 4)
		row.wants:SetPoint("RIGHT", -8, 0)
		row:SetScript("OnClick", function() Pick(log[i]) end)
		rows[i] = row
	end

	view = CreateFrame("Frame", nil, window)
	view:SetPoint("TOPLEFT", LIST + 12, -38)
	view:SetPoint("BOTTOMRIGHT", -12, 10)
	header = view:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
	header:SetPoint("TOPLEFT")
	header:SetTextColor(unpack(TEXT))
	wants = Text(view, "GameFontHighlight", ACCENT)
	wants:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, -3)
	said = Text(view, "GameFontHighlightSmall", MUTED)
	said:SetPoint("TOPLEFT", wants, "BOTTOMLEFT", 0, -4)
	said:SetPoint("RIGHT", view, "RIGHT")
	again = CreateFrame("Button", nil, view, "UIPanelButtonTemplate")
	again:SetSize(110, 22)
	again:SetPoint("TOPRIGHT")
	again:SetText(L.INVITE_AGAIN)
	again:SetScript("OnClick", function()
		if picked then ns.InviteAgain(picked.name) end
	end)

	local talk = CreateFrame("ScrollingMessageFrame", nil, view)
	talk:SetPoint("TOPLEFT", 0, -64)
	talk:SetPoint("BOTTOMRIGHT", 0, 30)
	talk:SetFontObject(GameFontHighlightSmall)
	talk:SetJustifyH("LEFT")
	talk:SetFading(false)
	talk:SetMaxLines(100)
	talk:EnableMouseWheel(true)
	talk:SetScript("OnMouseWheel", function(self, delta)
		if delta > 0 then self:ScrollUp() else self:ScrollDown() end
	end)
	Rect(view, "BACKGROUND", 0, 0, 0, 0.25):SetPoint("TOPLEFT", talk, "TOPLEFT", -4, 4)
	view.talk = talk

	-- The box to whisper them: Enter sends, Escape lets go
	box = CreateFrame("EditBox", nil, view)
	box:SetPoint("BOTTOMLEFT", 0, 0)
	box:SetPoint("BOTTOMRIGHT", 0, 0)
	box:SetHeight(24)
	box:SetAutoFocus(false)
	box:SetFontObject(ChatFontNormal or GameFontHighlight)
	box:SetTextInsets(6, 6, 0, 0)
	box:SetMaxLetters(255)
	Rect(box, "BACKGROUND", 1, 1, 1, 0.06):SetAllPoints()
	box:SetScript("OnEnterPressed", function(self)
		local text = self:GetText()
		if picked and text and text ~= "" then
			SendChatMessage(text, "WHISPER", nil, picked.name)
		end
		self:SetText("")
		self:ClearFocus()
	end)
	box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	view.box = box
	window.box = box
	window:SetScript("OnShow", Paint)
	window:Hide()
end

function ns.ToggleInvites()
	if not window then Build() end
	if window:IsShown() then window:Hide() else window:Show() Paint() end
end
ns.commands.invites = function() ns.ToggleInvites() end
ns.commands.invitados = ns.commands.invites

-- A player just invited: first on the list, picked, and the window out (unless turned off)
function ns.InviteRecord(name, short, wantsText, said)
	local e = Find(name)
	if e then
		for i, other in ipairs(log) do
			if other == e then table.remove(log, i) break end
		end
	else
		e = { name = name, short = short, lines = {} }
	end
	e.wants, e.said, e.at, e.joined, e.taken = wantsText, said, GetTime(), false, false
	table.insert(log, 1, e)
	while #log > KEEP do table.remove(log) end
	if not window then Build() end
	picked = e
	if ns.db.invite.window then window:Show() end
	Paint()
end

-- The game said they're in a group already: another mage was quicker
function ns.InviteTaken(name)
	local e = Find(name) or Find(Ambiguate and Ambiguate(name, "none") or name)
	if not e then return end
	e.taken = true
	Paint()
end

-- Who's in your group now
local function Roster()
	local changed = false
	for _, e in ipairs(log) do
		local inside = UnitInParty and UnitInParty(e.short)
		local joined = inside == true
		if joined ~= e.joined then
			e.joined = joined
			if joined then e.taken = false end
			changed = true
		end
	end
	if changed then Paint() end
end

-- Whispers with them, both ways
local function Whisper(mine, text, name)
	if type(text) ~= "string" or ns.IsSecret(text) or type(name) ~= "string" or ns.IsSecret(name) then return end
	local e = Find(name) or Find(Ambiguate and Ambiguate(name, "none") or name)
	if not e then return end
	e.lines[#e.lines + 1] = { mine, text }
	if #e.lines > 100 then table.remove(e.lines, 1) end
	if e == picked then Paint() end
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(self, event, text, name)
	if event == "PLAYER_LOGIN" then
		for _, e in ipairs({ "GROUP_ROSTER_UPDATE", "CHAT_MSG_WHISPER", "CHAT_MSG_WHISPER_INFORM" }) do
			pcall(self.RegisterEvent, self, e)
		end
	elseif event == "GROUP_ROSTER_UPDATE" then
		Roster()
	elseif event == "CHAT_MSG_WHISPER" then
		Whisper(false, text, name)
	elseif event == "CHAT_MSG_WHISPER_INFORM" then
		Whisper(true, text, name)
	end
end)
