-- NameScreen.lua (ModuleScript in ServerStorage)
-- A local screen for anything a player types that other players will see.
--
-- Roblox's own TextService filter is the real gate and the one that stays
-- maintained, so this never replaces it. It sits in front of it for two
-- reasons. The filter is a pass through in Studio, so without this there is no
-- way to test that an offensive name is refused until the game is live. And a
-- single remote gate is a single point of failure: if the call is slow, soft on
-- a spelling, or down, a name reaches other players unchecked.
--
-- This module lives in ServerStorage on purpose. A word list that replicates to
-- clients is a ready made dictionary for anybody who opens the game's files.
--
-- It is deliberately small. A long list invites false positives, and the aim is
-- to catch the obvious attempt rather than to be exhaustive, because the thing
-- behind it already is.

local NameScreen = {}

-- Characters that get typed in place of letters to slip a word past a screen
local SUBSTITUTES = {
	["0"] = "o", ["1"] = "i", ["!"] = "i", ["3"] = "e", ["4"] = "a",
	["5"] = "s", ["$"] = "s", ["7"] = "t", ["@"] = "a", ["8"] = "b",
	["|"] = "i", ["+"] = "t", ["("] = "c",
}

-- Flatten what was typed down to bare letters: fold the case, swap the usual
-- stand in characters back, drop everything that is not a letter, and squash a
-- run of the same letter to one. "N 1 g g 3 rrr" and "nigger" come out alike.
local function flatten(text)
	local lowered = string.lower(text)
	local swapped = {}
	for i = 1, #lowered do
		local ch = string.sub(lowered, i, i)
		table.insert(swapped, SUBSTITUTES[ch] or ch)
	end
	local letters = string.gsub(table.concat(swapped), "[^a-z]", "")
	local squashed = string.gsub(letters, "(.)%1+", "%1")
	return squashed
end

-- Roots that are offensive wherever they turn up, because no name anybody
-- wants contains one. Written here as they come out of flatten, so a word with
-- a doubled letter loses it: "fagott" is covered by "fagot".
local BANNED_ANYWHERE = {
	"niger", "nigor", "nigra", "negro", "kike", "wetback", "chink", "gook",
	"tranie", "trany", "fagot", "faget", "retard", "mongloid",
	"fuck", "shit", "bich", "whore", "slut", "rapist", "molest", "incest",
	"penis", "vagina", "pussy", "boner", "titty",
	"nazi", "hitler", "kkk", "klansman", "pedo", "pedophile",
	"killurself", "kysef",
}

-- Words that are a problem on their own but sit inside perfectly good names.
-- Checked against each word of the name rather than the whole of it, so Spice,
-- Cumulus, Janus, Grape and Dickens all come through and Spic, Cum, Anus, Rape
-- and Dick do not.
local BANNED_ALONE = {
	"as", "hel", "damn", "crap", "piss", "jiz", "jizm",
	"sex", "sexy", "hoe", "thot", "simp",
	"coon", "jap", "paki", "gyp", "wog", "spic", "dyke",
	"cum", "anus", "anal", "cunt", "cock", "dick", "tits",
	"rape", "kys", "suicide",
}

-- Checks a name. Returns nil when it is fine, or a reason to show the player.
-- The reason never repeats what they typed and never says which word tripped
-- it, because an exact answer is a tool for finding out what does get through.
function NameScreen.Check(text)
	if type(text) ~= "string" then
		return "That is not a name."
	end
	-- The whole thing with the gaps taken out, which is how a word spelled out
	-- one letter per space gets caught
	local whole = flatten(text)
	if whole == "" then
		return nil
	end
	for _, root in ipairs(BANNED_ANYWHERE) do
		if string.find(whole, root, 1, true) then
			return "Pick a kinder name."
		end
	end
	-- Then each word on its own
	for word in string.gmatch(text, "[^%s'%-]+") do
		local flat = flatten(word)
		for _, banned in ipairs(BANNED_ALONE) do
			if flat == banned then
				return "Pick a kinder name."
			end
		end
	end
	-- And the whole thing as one word, for a name that is a single word anyway
	for _, banned in ipairs(BANNED_ALONE) do
		if whole == banned then
			return "Pick a kinder name."
		end
	end
	return nil
end

-- Exposed for tests, so a test can show what a name flattens to without
-- needing to know how the flattening works.
function NameScreen.Flatten(text)
	return flatten(text)
end

return NameScreen
