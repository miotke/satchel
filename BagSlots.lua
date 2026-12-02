-- The backpack's bag bar: one button per equipped bag slot (bags 1-4, then the reagent bag
-- slot where there is one), so the bags you carry show while Blizzard's bag bar may be
-- hidden. A slot takes a bag by drop or click and gives it back by drag, like Blizzard's.

local _, ns = ...

local SIZE = 28
local EMPTY_BAG = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Bag"

ns.BAG_SLOTS_HEIGHT = SIZE + 8

-- { bag = container ID, button }
local slots = {}
local bar

local function InventoryID(slot)
	return C_Container.ContainerIDToInventoryID(slot.bag)
end

-- Picks up the slot's bag, equips the cursor's bag in it, or swaps the two.
local function PickupBag(slot)
	if InCombatLockdown() then
		ns.Print("bags can't be changed in combat")
		return
	end
	if GetCursorInfo() == "item" then
		PutItemInBag(InventoryID(slot))
	else
		PickupBagFromSlot(InventoryID(slot))
	end
end

local function OnEnter(button)
	local slot = button.slot
	GameTooltip:SetOwner(button, "ANCHOR_TOP")
	if GetInventoryItemTexture("player", InventoryID(slot)) then
		GameTooltip:SetInventoryItem("player", InventoryID(slot))
		local total = C_Container.GetContainerNumSlots(slot.bag)
		local free = C_Container.GetContainerNumFreeSlots(slot.bag) or 0
		GameTooltip:AddLine(" ")
		GameTooltip:AddLine(string.format("%d/%d free", free, total), 1, 1, 1)
		GameTooltip:AddLine("Drag to take this bag off. Drop a bag here to swap it.", 0.8, 0.8, 0.8, true)
	else
		GameTooltip:SetText("Empty bag slot", 1, 1, 1)
		GameTooltip:AddLine("Drop a bag here to equip it.", 0.8, 0.8, 0.8, true)
	end
	GameTooltip:Show()
end

local function OnClick(button)
	if GetCursorInfo() == "item" or IsModifiedClick("PICKUPITEM") then PickupBag(button.slot) end
end

local function OnDrag(button)
	PickupBag(button.slot)
end

function ns.CreateBagSlots(window)
	local bags = {}
	for bag = 1, NUM_BAG_SLOTS or 4 do bags[#bags + 1] = bag end
	if ns.REAGENT then bags[#bags + 1] = ns.REAGENT end

	bar = CreateFrame("Frame", nil, window.frame)
	bar:SetPoint("BOTTOMLEFT", 12, 30)
	bar:SetSize(1, SIZE)
	for index, bag in ipairs(bags) do
		local slot = { bag = bag }
		local button = CreateFrame("Button", nil, bar)
		button:SetSize(SIZE, SIZE)
		-- The reagent bag slot sits a little apart, as on Blizzard's bar.
		local gap = bag == ns.REAGENT and 8 or 0
		button:SetPoint("LEFT", (index - 1) * (SIZE + 4) + gap, 0)
		button.icon = button:CreateTexture(nil, "ARTWORK")
		button.icon:SetAllPoints()
		button.count = button:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
		button.count:SetPoint("BOTTOMRIGHT", -2, 2)
		button:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
		button:RegisterForDrag("LeftButton")
		button:SetScript("OnClick", OnClick)
		button:SetScript("OnDragStart", OnDrag)
		button:SetScript("OnReceiveDrag", OnDrag)
		button:SetScript("OnEnter", OnEnter)
		button:SetScript("OnLeave", GameTooltip_Hide)
		button.slot = slot
		slot.button = button
		slots[#slots + 1] = slot
	end
end

-- Each slot shows its bag's icon and free slots, or an empty socket. The whole bar hides
-- with the Show bag slots option off.
function ns.UpdateBagSlots()
	if not bar then return end
	bar:SetShown(ns.db.showBagSlots)
	if not ns.db.showBagSlots then return end
	for _, slot in ipairs(slots) do
		local texture = GetInventoryItemTexture("player", InventoryID(slot))
		slot.button.icon:SetTexture(texture or EMPTY_BAG)
		if texture and C_Container.GetContainerNumSlots(slot.bag) > 0 then
			slot.button.count:SetText(C_Container.GetContainerNumFreeSlots(slot.bag) or 0)
		else
			slot.button.count:SetText("")
		end
	end
end
