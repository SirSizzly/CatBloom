-- JournalPages.lua (ReplicatedStorage)
-- The pages a harvest sometimes turns up in the dirt, in the order they are
-- found. They are the journal of whoever gardened this lot before the
-- player, and between them they say why the museum stood empty, where the
-- fairies came from, and what the Curator has not been saying. Shared with
-- the client so the Book can show the text without asking the server for it;
-- the server only ever sends the count found.
--
-- Written to be read one at a time, weeks apart. Each page stands alone, and
-- none of them explains everything. No em dashes anywhere in here.

local Pages = {
	{
		title = "Page 1",
		text = "First frost missed us again. Eight squares turned over and a Petalune in every one, because a Petalune forgives you. The cat on the wall watched the whole time and did not come down. Tomorrow, then.",
	},
	{
		title = "Page 2",
		text = "The grey one came down. Sat on the second square with her tail over the seed and would not be moved, so that square is hers now. I have started calling her Wall. She has not objected.",
	},
	{
		title = "Page 3",
		text = "Planted the Dewdrop next to the Petalune the way the pedlar told me to. He said side by side, and to be patient, and that patience was the whole trick. I asked what would come up. He said that was the other half of the trick.",
	},
	{
		title = "Page 4",
		text = "Something came up between them that was neither. Silver, and lighter than it should be, and the whole garden smelled of rain for an hour. Wall sat and looked at it like she had been expecting it. I think she had.",
	},
	{
		title = "Page 5",
		text = "Took the silver one to the museum. The Curator turned it over for a long time and put it in a case by himself, in the Botanical Hall, which was empty but for it. He said the hall had been full once. He did not say what happened to it, and I did not ask twice.",
	},
	{
		title = "Page 6",
		text = "There is a light in the mushroom at the bottom of the garden at night. Not a lamp. It moves. Wall will not go near it and Wall is not afraid of anything, so I have left it alone, and this morning the squares I had not got to were watered.",
	},
	{
		title = "Page 7",
		text = "I left a saucer of milk by the mushroom and felt foolish. The milk was gone and the Frostbell I had given up on had opened. I am not going to write down what I think it is. I am going to keep leaving milk.",
	},
	{
		title = "Page 8",
		text = "The butterflies have found us. Four kinds in a week, and one of them so blue it looked wet. The Curator has a net he says he has not used in years and would not let me borrow. He said the Conservatory had been his favourite. Had been.",
	},
	{
		title = "Page 9",
		text = "Asked the pedlar about the museum. He packed up early. On his way out he said the last gardener had filled it to the roof and then one spring did not come back, and the Curator gave every last piece away rather than keep it behind glass for nobody. He said it kindly. It still landed hard.",
	},
	{
		title = "Page 10",
		text = "Wall brought a friend. Ginger, and enormous, and he sat on the Cat Lounge steps when I went to the museum as if he had sat there before. The Curator saw him and went quiet and then said, that one used to live here. I did not ask whose cat he had been.",
	},
	{
		title = "Page 11",
		text = "Nine cases filled now. The Curator has started saying good morning before I say it. I think he is afraid of me stopping. I am not going to stop. But I have started leaving this journal in the ground, a page at a time, in case whoever comes after me needs to know that it fills.",
	},
	{
		title = "Page 12",
		text = "If you are reading this you are digging where I dug. The milk goes by the mushroom. The grey cat likes the second square. The pedlar's cart comes twice a day and he will not tell you what grows between two flowers, so find out. And when the museum is full, which it will be, tell him it was you. He needs to hear that it was you.",
	},
}

function Pages.Count()
	return #Pages
end

function Pages.Get(index)
	return Pages[index]
end

return Pages
