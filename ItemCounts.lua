-- Item tooltips for consumables and crafting reagents show how many you carry across every
-- stack, and how many with the bank's saved copy (BankCache.lua) added in.

local _, ns = ...

local COUNTED_CLASSES = {
	[Enum.ItemClass and Enum.ItemClass.Consumable or 0] = true,
	[Enum.ItemClass and Enum.ItemClass.Reagent or 5] = true,
	[Enum.ItemClass and Enum.ItemClass.Tradegoods or 7] = true,
}

-- itemID -> total, rebuilt on the next tooltip after the bags change. Hovering reads these
-- often, so the bags are walked once per change rather than once per tooltip.
local bagCounts, bagsDirty = {}, true
-- The bank copy is replaced, never edited, each time it is saved, so its totals hold until
-- the copy is a different table.
local bankCounts, countedCopy = {}, nil

local function CarriedBags()
	local bags = {}
	for bag = 0, NUM_BAG_SLOTS or 4 do bags[#bags + 1] = bag end
	if ns.REAGENT then bags[#bags + 1] = ns.REAGENT end
	return bags
end

local function BagCount(itemID)
	if bagsDirty then
		bagCounts = {}
		for _, bag in ipairs(CarriedBags()) do
			for slot = 1, C_Container.GetContainerNumSlots(bag) do
				local info = C_Container.GetContainerItemInfo(bag, slot)
				if info then bagCounts[info.itemID] = (bagCounts[info.itemID] or 0) + info.stackCount end
			end
		end
		bagsDirty = false
	end
	return bagCounts[itemID] or 0
end

local function BankCount(itemID)
	local copy = ns.BankCopy()
	if not copy then return 0 end
	if copy ~= countedCopy then
		bankCounts = {}
		for _, entry in ipairs(copy.slots) do
			if entry then bankCounts[entry[1]] = (bankCounts[entry[1]] or 0) + (entry[2] or 1) end
		end
		countedCopy = copy
	end
	return bankCounts[itemID] or 0
end

local function IsCounted(itemID)
	local _, _, _, _, _, classID = C_Item.GetItemInfoInstant(itemID)
	return COUNTED_CLASSES[classID] == true
end

-- The bank line shows only when the bank holds some; otherwise it would repeat the bag count.
local function AddCounts(tooltip, itemID)
	if not ns.db.itemCounts or not itemID or not IsCounted(itemID) then return end
	local bags, bank = BagCount(itemID), BankCount(itemID)
	if bags == 0 and bank == 0 then return end
	tooltip:AddLine(" ")
	if bags > 0 then tooltip:AddDoubleLine("In bags", bags, 1, 0.82, 0, 1, 1, 1) end
	if bank > 0 then tooltip:AddDoubleLine("Bags + bank", bags + bank, 1, 0.82, 0, 1, 1, 1) end
end

ns.On("PLAYER_LOGIN", function()
	ns.On("BAG_UPDATE_DELAYED", function() bagsDirty = true end)
	if TooltipDataProcessor and Enum.TooltipDataType then
		TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip, data)
			if tooltip.AddDoubleLine and data then AddCounts(tooltip, data.id) end
		end)
	else
		GameTooltip:HookScript("OnTooltipSetItem", function(tooltip)
			local _, link = tooltip:GetItem()
			AddCounts(tooltip, link and tonumber(link:match("item:(%d+)")))
		end)
	end
end)
