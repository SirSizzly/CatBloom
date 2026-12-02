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
--
-- The run is squashed a character at a time rather than with a pattern, because
-- Luau's string.gsub has no back references: "(.)%1+" quietly matches nothing
-- and leaves every repeat in place, which is a screen that passes everything.
local function flatten(text)
	local out = {}
	local last = nil
	for i = 1, #text do
		local ch = string.lower(string.sub(text, i, i))
		ch = SUBSTITUTES[ch] or ch
		if ch >= "a" and ch <= "z" and ch ~= last then
			table.insert(out, ch)
			last = ch
		elseif ch >= "a" and ch <= "z" then
			-- same letter again, so it is dropped, but it is still the last one
			last = ch
		end
	end
	return table.concat(out)
end

-- Roots that are offensive wherever they turn up, because no name anybody
-- wants contains one. Written as the plain word and flattened below, so an
-- entry can never fall out of step with the flattener.
local BANNED_ANYWHERE = {
	"nigger", "nigga", "nigra", "negro", "kike", "wetback", "chink", "gook",
	"tranny", "trannie", "faggot", "fagget", "retard", "mongoloid",
	"fuck", "shit", "bitch", "whore", "slut", "rapist", "molest", "incest",
	"penis", "vagina", "pussy", "boner", "titty", "asshole",
	"nazi", "hitler", "kkk", "klansman", "pedo", "pedophile",
	"killyourself", "kysself",
}

-- Words that are a problem on their own but sit inside perfectly good names.
-- Checked against each word of the name rather than the whole of it, so Spice,
-- Cumulus, Janus, Grape and Dickens all come through and Spic, Cum, Anus, Rape
-- and Dick do not.
--
-- One slur is deliberately not here: the one that collapses to "con" once the
-- doubled letter goes, because it would block a cat called Maine Coon, which in
-- a game about cats is a name somebody will reasonably want. Roblox's filter
-- takes that one, which is the sort of call it exists to make.
local BANNED_ALONE = {
	"ass", "hell", "damn", "crap", "piss", "jizz",
	"sex", "sexy", "hoe", "thot", "simp",
	"jap", "paki", "gyp", "wog", "spic", "dyke", "fag",
	"cum", "anus", "anal", "cunt", "cock", "dick", "tits",
	"rape", "kys", "suicide",
}

-- Flatten both lists the same way the input is flattened. Written out once at
-- load rather than on every check.
local function flattenList(words)
	local flat = {}
	for _, word in ipairs(words) do
		local f = flatten(word)
		if f ~= "" then
			flat[#flat + 1] = f
		end
	end
	return flat
end
BANNED_ANYWHERE = flattenList(BANNED_ANYWHERE)
BANNED_ALONE = flattenList(BANNED_ALONE)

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
