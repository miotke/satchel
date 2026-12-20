-- Items a quest in the log still asks for. Forever's quest items say nothing about their
-- quest (C_Container.GetContainerItemQuestInfo gives no questID), so they are matched by
-- name against the log's item objectives, whose text reads "1/8 Smuggled Goods". Items a
-- quest only mentions, like a letter to deliver, have no item objective and aren't matched.

local _, ns = ...

-- item name -> { fulfilled, required }, rebuilt when the quest log changes.
local objectives = {}
local signature = ""

local function ObjectiveName(text)
	return text:match("^%d+%s*/%s*%d+%s+(.+)$") or text:match("^(.-):%s*%d+%s*/%s*%d+$") or text
end

-- Returns whether anything a window draws changed.
local function Rebuild()
	local found, parts = {}, {}
	local log = C_QuestLog
	if log and log.GetNumQuestLogEntries then
		for index = 1, log.GetNumQuestLogEntries() do
			local quest = log.GetInfo(index)
			if quest and not quest.isHeader and quest.questID then
				for _, objective in ipairs(log.GetQuestObjectives(quest.questID) or {}) do
					if objective.type == "item" and objective.text then
						local name = ObjectiveName(objective.text)
						local known = found[name]
						-- Two quests wanting one item: show the one still short of it.
						if not known or known[1] >= known[2] then
							found[name] = { objective.numFulfilled or 0, objective.numRequired or 1 }
						end
					end
				end
			end
		end
	end
	for name, progress in pairs(found) do parts[#parts + 1] = name .. progress[1] .. "/" .. progress[2] end
	table.sort(parts)
	local new = table.concat(parts, ";")
	objectives = found
	if new == signature then return false end
	signature = new
	return true
end

-- fulfilled, required for an item a quest in the log asks for, or nil.
function ns.QuestObjective(link)
	if not ns.db.questHighlight or not link then return nil end
	local progress = objectives[link:match("|h%[(.-)%]|h") or ""]
	if progress then return progress[1], progress[2] end
end

-- The quest log loads a moment after login and changes with each objective's progress;
-- QUEST_LOG_UPDATE fires often, so windows redraw only when an objective changed.
ns.On("PLAYER_LOGIN", function()
	Rebuild()
	for _, event in ipairs({ "QUEST_LOG_UPDATE", "QUEST_ACCEPTED", "QUEST_REMOVED" }) do
		pcall(ns.On, event, function()
			if Rebuild() then ns.UpdateAllWindows() end
		end)
	end
end)
