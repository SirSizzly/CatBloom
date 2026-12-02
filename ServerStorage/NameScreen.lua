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
-- Returns both forms: the bare letters, and the same with runs squashed. Some
-- words only survive one of the two, so both are needed (see RAW_ANYWHERE).
local function forms(text)
	local letters, squashed = {}, {}
	local last = nil
	for i = 1, #text do
		local ch = string.lower(string.sub(text, i, i))
		ch = SUBSTITUTES[ch] or ch
		if ch >= "a" and ch <= "z" then
			table.insert(letters, ch)
			if ch ~= last then
				table.insert(squashed, ch)
			end
			last = ch
		end
	end
	return table.concat(letters), table.concat(squashed)
end

local function flatten(text)
	local _, squashed = forms(text)
	return squashed
end

-- Roots that are offensive wherever they turn up, because no name anybody
-- wants contains one. Written as the plain word and flattened below, so an
-- entry can never fall out of step with the flattener.
local BANNED_ANYWHERE = {
	"nigger", "nigga", "nigra", "negro", "kike", "wetback", "chink", "gook",
	"tranny", "trannie", "faggot", "fagget", "retard", "mongoloid",
	"fuck", "shit", "bitch", "whore", "slut", "rapist", "molest", "incest",
	"penis", "vagina", "pussy", "boner", "titty", "asshole",
	"nazi", "hitler", "klansman", "pedo", "pedophile",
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

-- Words the squash destroys, so they are checked against the bare letters
-- instead. "kkk" squashes to "k", and a one letter root matches every name with
-- a k in it, which is how Socks, Pumpkin, Pickle and Dickens were all refused.
local RAW_ANYWHERE = { "kkk" }

-- Flatten both lists the same way the input is flattened, once at load rather
-- than on every check. Anything too short for how it is matched is dropped with
-- a warning naming it, because a screen that refuses every name is as broken as
-- one that refuses none. A root matched anywhere inside a name needs three
-- letters to be worth anything; one matched as a whole word only needs two,
-- since "as" there refuses a cat called Ass and nothing else.
local function flattenList(words, label, shortest)
	local flat = {}
	for _, word in ipairs(words) do
		local f = flatten(word)
		if #f < shortest then
			warn(("[NameScreen] %s entry %q flattens to %q, too short to match on, so it is being skipped")
				:format(label, word, f))
		else
			flat[#flat + 1] = f
		end
	end
	return flat
end
BANNED_ANYWHERE = flattenList(BANNED_ANYWHERE, "BANNED_ANYWHERE", 3)
BANNED_ALONE = flattenList(BANNED_ALONE, "BANNED_ALONE", 2)

-- Checks a name. Returns nil when it is fine, or a reason to show the player.
-- The reason never repeats what they typed and never says which word tripped
-- it, because an exact answer is a tool for finding out what does get through.
function NameScreen.Check(text)
	if type(text) ~= "string" then
		return "That is not a name."
	end
	-- The whole thing with the gaps taken out, which is how a word spelled out
	-- one letter per space gets caught
	local letters, whole = forms(text)
	if whole == "" then
		return nil
	end
	for _, root in ipairs(BANNED_ANYWHERE) do
		if string.find(whole, root, 1, true) then
			return "Pick a kinder name."
		end
	end
	for _, root in ipairs(RAW_ANYWHERE) do
		if string.find(letters, root, 1, true) then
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
