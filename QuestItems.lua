-- Quest items to keep: anything a quest in the log still needs. Forever's quest items say
-- nothing about their quest (C_Container.GetContainerItemQuestInfo gives no questID), so
-- Satchel finds the link three ways, from the quest log:
--   item objectives   "1/8 Smuggled Goods": by name, with progress
--   usable items      GetQuestLogSpecialItemInfo: the spear, the call
--   the quest's text  delivery items, which the text names loosely ("Fizzle's Letter" for
--                     Fizzle Brassbolts' Letter), so only quest items are matched this way
-- Each only adds a highlight, so a loose match costs a mark, never a deleted item.

local _, ns = ...

-- item name -> { quests = { title, ... }, fulfilled, required }, from objectives and usable items.
local byName = {}
-- { { title, words = { [word] = true } } } per quest in the log, for delivery items.
local questWords = {}
-- questID -> its text's word set. A quest's text never changes, so it is read once.
local textCache = {}
-- item name -> its needs or false, from the quest text; cleared when the log changes.
local textMatches = {}
local signature = ""

local STOP_WORDS = { the = true, ["of"] = true, ["and"] = true, a = true, an = true }

local function Words(text)
	local set = {}
	text = text:lower():gsub("'s%f[%A]", ""):gsub("'", "")
	for word in text:gmatch("%a+") do set[word] = true end
	return set
end

local function NameWords(name)
	local list = {}
	for word in pairs(Words(name)) do
		if #word >= 3 and not STOP_WORDS[word] then list[#list + 1] = word end
	end
	return list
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
	textCache[questID] = Words((description or "") .. " " .. (objectives or ""))
	return textCache[questID]
end

local function Need(found, name, title)
	local need = found[name]
	if not need then
		need = { quests = {} }
		found[name] = need
	end
	for _, known in ipairs(need.quests) do
		if known == title then return need end
	end
	need.quests[#need.quests + 1] = title
	return need
end

-- Returns whether anything a window draws changed.
local function Rebuild()
	local found, words, parts = {}, {}, {}
	local log = C_QuestLog
	if log and log.GetNumQuestLogEntries then
		for index = 1, log.GetNumQuestLogEntries() do
			local quest = log.GetInfo(index)
			if quest and not quest.isHeader and quest.questID then
				local title = quest.title or ""
				parts[#parts + 1] = quest.questID
				for _, objective in ipairs(log.GetQuestObjectives(quest.questID) or {}) do
					if objective.type == "item" and objective.text then
						local need = Need(found, ObjectiveName(objective.text), title)
						local fulfilled, required = objective.numFulfilled or 0, objective.numRequired or 1
						-- Two quests wanting one item: show the one still short of it.
						if not need.required or need.fulfilled >= need.required then
							need.fulfilled, need.required = fulfilled, required
						end
						parts[#parts + 1] = fulfilled .. "/" .. required
					end
				end
				local link = GetQuestLogSpecialItemInfo and GetQuestLogSpecialItemInfo(index)
				local name = link and link:match("|h%[(.-)%]|h")
				if name then Need(found, name, title) end
				local text = QuestText(quest.questID)
				if text then words[#words + 1] = { title = title, words = text } end
			end
		end
	end
	byName, questWords, textMatches = found, words, {}
	local new = table.concat(parts, ";")
	if new == signature then return false end
	signature = new
	return true
end

-- A delivery item: every word of its name in the quest's text, or all but one for names of
-- three words or more.
local function TextMatch(name)
	local known = textMatches[name]
	if known ~= nil then return known or nil end
	local wanted = NameWords(name)
	local need = false
	if #wanted > 0 then
		for _, quest in ipairs(questWords) do
			local hits = 0
			for _, word in ipairs(wanted) do
				if quest.words[word] then hits = hits + 1 end
			end
			if hits == #wanted or (#wanted >= 3 and hits >= #wanted - 1) then
				need = need or { quests = {} }
				need.quests[#need.quests + 1] = quest.title
			end
		end
	end
	textMatches[name] = need
	return need or nil
end

local function IsQuestClass(itemID)
	local _, _, _, _, _, classID = C_Item.GetItemInfoInstant(itemID)
	return classID == (Enum.ItemClass and Enum.ItemClass.Questitem or 12)
end

-- What the quests in the log need of an item, or nil: { quests, fulfilled, required }, the
-- last two only for item objectives.
function ns.QuestNeed(name, itemID)
	if not ns.db.questHighlight or not name or name == "" then return nil end
	local need = byName[name]
	if need then return need end
	if itemID and (ns.IsQuestItemID(itemID) or IsQuestClass(itemID)) then return TextMatch(name) end
end

local function AddTooltipLines(tooltip, itemID)
	if not itemID then return end
	local need = ns.QuestNeed(C_Item.GetItemNameByID(itemID), itemID)
	if not need then return end
	for _, title in ipairs(need.quests) do
		tooltip:AddLine("Needed for: " .. title, 0.35, 0.7, 1)
	end
end

-- The quest log loads a moment after login and changes with each objective's progress;
-- QUEST_LOG_UPDATE fires often, so windows redraw only when a quest or objective changed.
ns.On("PLAYER_LOGIN", function()
	Rebuild()
	for _, event in ipairs({ "QUEST_LOG_UPDATE", "QUEST_ACCEPTED", "QUEST_REMOVED" }) do
		pcall(ns.On, event, function()
			if Rebuild() then ns.UpdateAllWindows() end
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
