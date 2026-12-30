-- Leftover quest items: bound quest items that no quest in the log needs any more, because it
-- was turned in or abandoned. Forever's quest items don't say which quest they belong to, so
-- Satchel looks for each one in the quest log:
--   item objectives   "1/8 Smuggled Goods": by name
--   usable items      GetQuestLogSpecialItemInfo: the spear, the call
--   the quest's text  delivery items, which the text names loosely ("Fizzle's Letter" for
--                     Fizzle Brassbolts' Letter)
-- The mark invites deleting the item, so every doubt leaves it unmarked: a missed leftover
-- costs a bag slot, a wrong mark costs a quest.

local _, ns = ...

-- item name -> true, from objectives and usable items.
local needed = {}
-- One word set per quest in the log, for delivery items.
local questWords = {}
-- questID -> its text's word set. A quest's text never changes, so it is read once.
local textCache = {}
-- itemID -> whether it was last drawn as left over, for its tooltip.
local leftovers = {}
-- itemID -> whether its tooltip says it begins a quest.
local starters = {}
-- Whether every quest in the log has been read. Until then nothing is left over.
local ready = false
local signature = ""

local STOP_WORDS = { the = true, ["and"] = true }

local function Words(text)
	local set = {}
	text = text:lower():gsub("'s%f[%A]", ""):gsub("'", "")
	for word in text:gmatch("%a+") do set[word] = true end
	return set
end

local function ObjectiveName(text)
	return text:match("^%d+%s*/%s*%d+%s+(.+)$") or text:match("^(.-):%s*%d+%s*/%s*%d+$") or text
end

-- Reading a quest's text means selecting it in the log, so the player's selection is put back.
local function QuestText(questID)
	if textCache[questID] then return textCache[questID] end
	local log = C_QuestLog
	if not (log.SetSelectedQuest and GetQuestLogQuestText) then return nil end
	local selected = log.GetSelectedQuest and log.GetSelectedQuest()
	log.SetSelectedQuest(questID)
	local description, objectives = GetQuestLogQuestText()
	if selected then log.SetSelectedQuest(selected) end
	local text = (description or "") .. " " .. (objectives or "")
	-- Not loaded yet: try again on the next log update.
	if not text:find("%S") then return nil end
	textCache[questID] = Words(text)
	return textCache[questID]
end

-- Returns whether anything a window draws changed.
local function Rebuild(loaded)
	local names, words, parts = {}, {}, {}
	local log = C_QuestLog
	local complete = loaded and log ~= nil and log.GetNumQuestLogEntries ~= nil
	if complete then
		local entries, total = log.GetNumQuestLogEntries()
		local quests, collapsed = 0, false
		for index = 1, entries do
			local quest = log.GetInfo(index)
			if quest and quest.isHeader then
				collapsed = collapsed or quest.isCollapsed
			elseif quest and quest.questID then
				quests = quests + 1
				parts[#parts + 1] = quest.questID
				words[#words + 1] = Words(quest.title or "")
				for _, objective in ipairs(log.GetQuestObjectives(quest.questID) or {}) do
					local name = ObjectiveName(objective.text or "")
					words[#words + 1] = Words(name)
					if objective.type == "item" then
						names[name] = true
						parts[#parts + 1] = name
						-- "0/8 " until the client has loaded the item's name.
						if not name:find("[^%d%s%p]") then complete = false end
					end
				end
				local link = GetQuestLogSpecialItemInfo and GetQuestLogSpecialItemInfo(index)
				local name = link and link:match("|h%[(.-)%]|h")
				if name then
					names[name] = true
					parts[#parts + 1] = name
				end
				local text = QuestText(quest.questID)
				if text then
					words[#words + 1] = text
				elseif not quest.isHidden then
					complete = false
				end
			end
		end
		-- Quests under a collapsed header may not be listed.
		if collapsed and total and quests < total then complete = false end
	end
	needed, questWords, ready = names, words, complete
	parts[#parts + 1] = tostring(complete)
	local new = table.concat(parts, ";")
	if new == signature then return false end
	signature = new
	leftovers = {}
	return true
end

-- Whether a quest's text may mean this item: it has at least half the words of its name.
-- A name with no words Satchel can read (another alphabet) always may.
local function Mentioned(name)
	local wanted = {}
	for word in pairs(Words(name)) do
		if #word >= 3 and not STOP_WORDS[word] then wanted[#wanted + 1] = word end
	end
	if #wanted == 0 then return true end
	for _, words in ipairs(questWords) do
		local hits = 0
		for _, word in ipairs(wanted) do
			if words[word] then hits = hits + 1 end
		end
		if hits * 2 >= #wanted then return true end
	end
	return false
end

local function BeginsQuest(itemID, bag, slot)
	if starters[itemID] ~= nil then return starters[itemID] end
	local data = ITEM_STARTS_QUEST and C_TooltipInfo and C_TooltipInfo.GetBagItem(bag, slot)
	if not data then return false end
	local begins = false
	for _, line in ipairs(data.lines or {}) do
		if line.leftText == ITEM_STARTS_QUEST then begins = true end
	end
	starters[itemID] = begins
	return begins
end

local function IsLeftover(info, quest, bag, slot)
	local itemID = info.itemID
	-- Only items that begin a quest have a questID: left over once that quest is done.
	if quest.questID then
		return not quest.isActive and C_QuestLog.IsQuestFlaggedCompleted(quest.questID)
	end
	local _, _, _, _, _, classID = C_Item.GetItemInfoInstant(itemID)
	if not quest.isQuestItem and classID ~= (Enum.ItemClass and Enum.ItemClass.Questitem or 12) then return false end
	-- Quest items that don't bind can be traded or kept for repeatable turn-ins.
	local bind = select(14, C_Item.GetItemInfo(itemID))
	if not bind or bind == 0 then return false end
	local name = (info.hyperlink or ""):match("|h%[(.-)%]|h")
	if not name or name == "" or needed[name] or Mentioned(name) then return false end
	return not BeginsQuest(itemID, bag, slot)
end

-- info and quest are the slot's GetContainerItemInfo and GetContainerItemQuestInfo.
function ns.IsQuestLeftover(info, quest, bag, slot)
	if not ns.db.questHighlight or not ready then return false end
	local leftover = IsLeftover(info, quest, bag, slot)
	leftovers[info.itemID] = leftover
	return leftover
end

local function AddTooltipLines(tooltip, itemID)
	if itemID and ns.db.questHighlight and leftovers[itemID] then
		tooltip:AddLine("No quest in your log needs this", 1, 0.3, 0.3)
	end
end

-- The quest log loads a moment after login, and QUEST_LOG_UPDATE says when. It fires often
-- after that, so windows redraw only when a quest or what it asks for changed.
ns.On("PLAYER_LOGIN", function()
	for _, event in ipairs({ "QUEST_LOG_UPDATE", "QUEST_ACCEPTED", "QUEST_REMOVED" }) do
		pcall(ns.On, event, function()
			if Rebuild(ready or event == "QUEST_LOG_UPDATE") then ns.UpdateAllWindows() end
		end)
	end
	if TooltipDataProcessor and Enum.TooltipDataType then
		TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip, data)
			if tooltip.AddLine and data then AddTooltipLines(tooltip, data.id) end
		end)
	else
		GameTooltip:HookScript("OnTooltipSetItem", function(tooltip)
			local _, link = tooltip:GetItem()
			AddTooltipLines(tooltip, link and tonumber(link:match("item:(%d+)")))
		end)
	end
end)
