local _, ns = ...
local L = ns.L

-- Invites whoever asks in the chat for a portal or for mage water (asked for on 12 Dec 2026): "LF portal",
-- "LFM mage water", "need port to IF", "busco agua"... Off until you turn it on, like the rotation.
-- It takes both halves: someone asking (LF, LFM, need, WTB, busco...) and what a mage gives (portal,
-- port, water, agua). "Portal" or "mage water" alone don't do it, nor anyone selling (WTS, selling,
-- vendo, LFW): they may be other mages offering theirs. A portal only if you know one.
-- Never inside a dungeon, never someone in your group already, never with your group full or when
-- you aren't its leader, and the same player at most once every two minutes.
local AGAIN = 120 -- seconds before the same player can be invited again
local PORTALS = { 10059, 11416, 11419, 11417, 11418, 11420 } -- Stormwind, Ironforge, Darnassus, Orgrimmar, Undercity, Thunder Bluff
local WATER = { 5504, 5505, 5506, 6127, 10138, 10139, 10140 } -- Conjure Water

local CHATS = { "CHAT_MSG_CHANNEL", "CHAT_MSG_SAY", "CHAT_MSG_YELL", "CHAT_MSG_WHISPER", "CHAT_MSG_GUILD" }

-- Someone asking (whole words, %f marks where a word starts or ends)
local ASKING = {
	"%f[%a]lf%f[%A]", "%f[%a]lfm%f[%A]", "%f[%a]lfg%f[%A]", "%f[%a]need%a*%f[%A]", "%f[%a]wtb%f[%A]",
	"looking for", "%f[%a]anyone%f[%A]", "%f[%a]any mage", "%f[%a]busco%f[%A]", "%f[%a]necesito%f[%A]",
	"%f[%a]compro%f[%A]", "%f[%a]alg[uú]n mago",
}
-- Someone offering: then nothing
local OFFERING = {
	"%f[%a]wts%f[%A]", "%f[%a]sell%a*", "%f[%a]lfw%f[%A]", "%f[%a]vendo%f[%A]", "%f[%a]ofrezco%f[%A]",
	"%f[%a]offering%f[%A]",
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

-- What the message asks for: "portal", "water" or nil. Links and colours out, lower case
function ns.InviteAsks(text)
	if type(text) ~= "string" or ns.IsSecret(text) then return nil end
	text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H.-|h(.-)|h", "%1"):lower()
	if not Any(text, ASKING) or Any(text, OFFERING) then return nil end
	if Any(text, PORTAL_WORDS) then return "portal" end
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

local function OnChat(text, sender)
	if not (db and db.enabled and ns.IsMage()) then return end
	if type(sender) ~= "string" or ns.IsSecret(sender) or sender == "" or Me(sender) then return end
	local asks = ns.InviteAsks(text)
	if not asks then return end
	if asks == "portal" and not Knows(PORTALS) then return end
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
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(self, event, text, sender)
	if event == "PLAYER_LOGIN" then
		db = ns.db.invite
		for _, chat in ipairs(CHATS) do pcall(self.RegisterEvent, self, chat) end
		return
	end
	OnChat(text, sender)
end)
