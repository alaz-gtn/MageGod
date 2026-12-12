local _, ns = ...
local L = ns.L

-- Invites whoever asks in the chat for a portal or for mage water (asked for on 12 Dec 2026): "LF portal",
-- "LFM mage water", "need port to IF", "busco agua"... Off until you turn it on, like the rotation.
-- It takes both halves: someone asking (LF, LFM, need, WTB, busco...) and what a mage gives (portal,
-- port, water, agua). "Portal" or "mage water" alone don't do it, nor anyone selling (WTS, selling,
-- vendo, LFW): they may be other mages offering theirs. A portal only if you know one, and when they
-- name a city ("WTB darnassus portal"), only with the portal to that city (12 Dec 2026: it invited for
-- Darnassus a mage without it).
-- Only someone where you are (12 Dec 2026: "si no los mensajes del general, de otras ciudades, tambien
-- lo hacen"): what's said or yelled near you, and the channels of your zone, by their name ("General -
-- Ironforge" in Ironforge). Not channels with no zone, whispers or the guild: who knows where they are.
-- Trade (one channel for every city) only if you turn it on (12 Dec 2026: other mages invited from it
-- first): you only hear it in a city, and the whisper can say where you are (%z).
-- Never inside a dungeon, never someone in your group already, never with your group full or when
-- you aren't its leader, and the same player at most once every two minutes.
local AGAIN = 120 -- seconds before the same player can be invited again
local PORTALS = { 10059, 11416, 11419, 11417, 11418, 11420 } -- Stormwind, Ironforge, Darnassus, Orgrimmar, Undercity, Thunder Bluff
-- Each city's portal and how people write it. "if" only as "to if" or "if port": it's an English word too
local CITIES = {
	{ 10059, { "stormwind", "%f[%a]sw%f[%A]", "ventormenta" } },
	{ 11416, { "ironforge", "to if%f[%A]", "%f[%a]if port", "forjaz" } },
	{ 11419, { "darnassus", "%f[%a]darn%a*" } },
	{ 11417, { "orgrimmar", "%f[%a]org%f[%A]", "%f[%a]orgri%a*" } },
	{ 11418, { "undercity", "%f[%a]uc%f[%A]", "entra[^%s]*as" } },
	{ 11420, { "thunder ?bluff", "%f[%a]tb%f[%A]", "cima del trueno" } },
}
local WATER = { 5504, 5505, 5506, 6127, 10138, 10139, 10140 } -- Conjure Water

local CHATS = { "CHAT_MSG_CHANNEL", "CHAT_MSG_SAY", "CHAT_MSG_YELL" }

-- Someone asking (whole words, %f marks where a word starts or ends)
local ASKING = {
	"%f[%a]lf%f[%A]", "%f[%a]lfm%f[%A]", "%f[%a]lfg%f[%A]", "%f[%a]need%a*%f[%A]", "%f[%a]wtb%f[%A]",
	"looking for", "%f[%a]anyone%f[%A]", "%f[%a]any mage", "%f[%a]busco%f[%A]", "%f[%a]necesito%f[%A]",
	"%f[%a]compro%f[%A]", "%f[%a]alg[uú]n mago",
	-- Written out (12 Dec 2026: "WANT TO BUY PORTAL TO DARNASSUS" went by)
	"%f[%a]want%f[%A]", "%f[%a]wanna%f[%A]", "%f[%a]buy%f[%A]", "%f[%a]buying%f[%A]", "%f[%a]can someone",
	"%f[%a]can anyone", "%f[%a]can i get", "%f[%a]could someone", "%f[%a]someone%f[%A]", "%f[%a]quiero%f[%A]",
	"%f[%a]alguien%f[%A]", "%f[%a]please%f[%A]", "%f[%a]plz%f[%A]", "%f[%a]pls%f[%A]",
}
-- Someone offering: then nothing
local OFFERING = {
	"%f[%a]wts%f[%A]", "%f[%a]sell%a*", "%f[%a]lfw%f[%A]", "%f[%a]vendo%f[%A]", "%f[%a]ofrezco%f[%A]",
	"%f[%a]offering%f[%A]",
	-- Asking for it free: not worth it (12 Dec 2026: "si dice free no invitamos")
	"%f[%a]free%f[%A]", "%f[%a]gratis%f[%A]",
}
local PORTAL_WORDS = { "%f[%a]portal%a*", "%f[%a]port%f[%A]", "%f[%a]ports%f[%A]" }
local WATER_WORDS = { "%f[%a]waters?%f[%A]", "%f[%a]agua%f[%A]" }

local db
local lastInvite = {} -- by player: when they were invited

local function Any(text, patterns)
	for _, p in ipairs(patterns) do
		if text:find(p) then return true end
	end
	return false
end

local function Knows(ids)
	for _, id in ipairs(ids) do
		local known = IsPlayerSpell and IsPlayerSpell(id)
		if known and not ns.IsSecret(known) then return true end
	end
	return false
end

-- What the message asks for: "portal", "water" or nil, and for a portal the cities it names (their
-- portals' numbers; none: any). Links and colours out, lower case
function ns.InviteAsks(text)
	if type(text) ~= "string" or ns.IsSecret(text) then return nil end
	text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H.-|h(.-)|h", "%1"):lower()
	if not Any(text, ASKING) or Any(text, OFFERING) then return nil end
	if Any(text, PORTAL_WORDS) then
		local cities = {}
		for _, city in ipairs(CITIES) do
			if Any(text, city[2]) then cities[#cities + 1] = city[1] end
		end
		return "portal", cities
	end
	if Any(text, WATER_WORDS) then return "water" end
	return nil
end

-- Can you take one more in? Alone, or leading a party with room
local function Room()
	if IsInRaid and IsInRaid() then return false end
	local members = GetNumGroupMembers and GetNumGroupMembers() or 0
	if ns.IsSecret(members) then return false end
	if members == 0 then return true end
	if members >= 5 then return false end
	local leader = UnitIsGroupLeader and UnitIsGroupLeader("player")
	return leader == true
end

local function Me(name)
	local mine = UnitName("player")
	return name == mine or (Ambiguate and Ambiguate(name, "short") == mine)
end

local function Invite(name)
	if C_PartyInfo and C_PartyInfo.InviteUnit then
		C_PartyInfo.InviteUnit(name)
	elseif InviteUnit then
		InviteUnit(name)
	end
end

-- The game's number for the Trade channel (General is 1)
local TRADE_CHANNEL = 2

local function Trade(channel, zoneChannel)
	if zoneChannel == TRADE_CHANNEL then return true end
	if type(channel) ~= "string" then return false end
	local name = channel:gsub("^%d+%.%s*", ""):lower()
	return name:find("^trade") ~= nil or name:find("^comercio") ~= nil
end

-- Said where you are? Say and yell only reach near you; a channel, if its name ends in your zone's.
-- Trade too when you want it
function ns.InviteNearby(event, channel, zoneChannel)
	if event == "CHAT_MSG_SAY" or event == "CHAT_MSG_YELL" then return true end
	if event ~= "CHAT_MSG_CHANNEL" or type(channel) ~= "string" or ns.IsSecret(channel) then return false end
	if ns.IsSecret(zoneChannel) then zoneChannel = nil end
	if Trade(channel, zoneChannel) then return db and db.trade and true or false end
	for _, get in ipairs({ GetRealZoneText, GetZoneText }) do
		local zone = get and get()
		if type(zone) == "string" and not ns.IsSecret(zone) and zone ~= ""
			and channel:sub(-(#zone + 3)) == " - " .. zone then
			return true
		end
	end
	return false
end

-- What they asked for, in words: the portals to the cities they named, any portal, or water
local function Wants(asks, cities)
	if asks == "water" then return L.INVITE_WANTS_WATER end
	local names = {}
	for _, id in ipairs(cities or {}) do
		names[#names + 1] = ns.SpellName(id) or tostring(id)
	end
	if #names == 0 then return L.INVITE_WANTS_PORTAL end
	return table.concat(names, " / ")
end

-- The whisper that goes with the invite, if you want one (12 Dec 2026: other mages invite as fast, so
-- a word tips who they accept): your text, or the default one; %s is what they asked for, %z where you
-- are (what you wrote for it, or your zone)
local function Where()
	local where = db and db.where
	if type(where) == "string" and strtrim(where) ~= "" then return strtrim(where) end
	local zone = GetRealZoneText and GetRealZoneText()
	if type(zone) == "string" and not ns.IsSecret(zone) then return zone end
	return ""
end

function ns.InviteWhisperText(wantsText)
	local text = db and db.whisperText
	if type(text) ~= "string" or strtrim(text) == "" then text = L.INVITE_WHISPER_DEFAULT end
	local what = (wantsText or ""):gsub("^%u", string.lower)
	text = text:gsub("%%s", (what:gsub("%%", "%%%%")))
	return (text:gsub("%%z", (Where():gsub("%%", "%%%%"))))
end

-- The window's button: invite them again (the first one may have run out)
function ns.InviteAgain(name)
	Invite(name)
end

-- "X is already in a group.": another mage got there first. Who it says, or nil
local WHISPER_WAIT = 0.8 -- the whisper waits this long for that answer
local taken = {} -- by short name: when the game said they were in a group already
local function AlreadyGrouped(text)
	if type(text) ~= "string" or ns.IsSecret(text) then return nil end
	local pattern = "^" .. (ERR_ALREADY_IN_GROUP_S or "%s is already in a group.")
		:gsub("[%(%)%.%+%-%*%?%[%]%^%$]", "%%%0"):gsub("%%s", "(.+)") .. "$"
	return text:match(pattern)
end

local function OnChat(event, text, sender, channel, zoneChannel)
	if not (db and db.enabled and ns.IsMage()) then return end
	if not ns.InviteNearby(event, channel, zoneChannel) then return end
	if type(sender) ~= "string" or ns.IsSecret(sender) or sender == "" or Me(sender) then return end
	local asks, cities = ns.InviteAsks(text)
	if not asks then return end
	if asks == "portal" and not Knows(cities and #cities > 0 and cities or PORTALS) then return end
	if asks == "water" and not Knows(WATER) then return end
	local inside = IsInInstance and IsInInstance()
	if inside == true then return end
	local short = Ambiguate and Ambiguate(sender, "none") or sender
	local together = UnitInParty and UnitInParty(short)
	if together == true then return end
	if not Room() then return end
	local now = GetTime()
	if lastInvite[sender] and now - lastInvite[sender] < AGAIN then return end
	lastInvite[sender] = now
	Invite(sender)
	ns.Print(format(asks == "portal" and L.INVITED_PORTAL or L.INVITED_WATER, short))
	if ns.InviteRecord then
		local said = type(text) == "string" and text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H.-|h(.-)|h", "%1") or ""
		ns.InviteRecord(sender, short, Wants(asks, cities), said)
	end
	if db.whisper and SendChatMessage then
		-- A moment later, and only if the game didn't answer they're in a group already
		local message = ns.InviteWhisperText(Wants(asks, cities))
		taken[short] = nil
		C_Timer.After(WHISPER_WAIT, function()
			if taken[short] then return end
			pcall(SendChatMessage, message, "WHISPER", nil, sender)
		end)
	end
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(self, event, text, sender, _, channel, _, _, zoneChannel)
	if event == "PLAYER_LOGIN" then
		db = ns.db.invite
		for _, chat in ipairs(CHATS) do pcall(self.RegisterEvent, self, chat) end
		pcall(self.RegisterEvent, self, "CHAT_MSG_SYSTEM")
		return
	end
	if event == "CHAT_MSG_SYSTEM" then
		local who = AlreadyGrouped(text)
		if who then
			taken[who] = true
			taken[Ambiguate and Ambiguate(who, "none") or who] = true
			if ns.InviteTaken then ns.InviteTaken(who) end
		end
		return
	end
	OnChat(event, text, sender, channel, zoneChannel)
end)
