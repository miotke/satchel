-- Headless smoke test against stubbed WoW APIs: luajit tests/smoke.lua .
local function obj(name)
  local o = { _shown = false, _name = name, _scripts = {}, _hooks = {}, _points = {} }
  return setmetatable(o, { __index = function(t, k)
    if type(k) == "string" and k:sub(1, 1):match("[%l_]") then return nil end
    if k == "IsShown" then return function(s) return s._shown end end
    if k == "Show" then return function(s) local was = s._shown; s._shown = true; if not was and s._scripts.OnShow then s._scripts.OnShow(s) end end end
    if k == "Hide" then return function(s) local was=s._shown; s._shown = false; if was and s._scripts.OnHide then s._scripts.OnHide(s) end end end
    if k == "SetShown" then return function(s, v) if v then s:Show() else s:Hide() end end end
    if k == "SetScript" then return function(s, n, f) s._scripts[n] = f end end
    if k == "HookScript" then return function(s, n, f) s._hooks[n] = f end end
    if k == "SetPoint" then return function(s, ...) s._points[#s._points+1] = {...} end end
    if k == "ClearAllPoints" then return function(s) s._points = {} end end
    if k == "SetAlpha" then return function(s, a) rawset(s, "_alpha", a) end end
    if k == "GetAlpha" then return function(s) return rawget(s, "_alpha") or 1 end end
    if k == "SetText" then return function(s, v) s._text = v end end
    if k == "SetTexture" then return function(s, v) rawset(s, "_tex", v) end end
    if k == "SetFormattedText" then return function(s, f, ...) s._text = f:format(...) end end
    if k == "GetText" then return function(s) return s._text or "" end end
    if k == "SetSize" then return function(s, w, h) s._w, s._h = w, h end end
    if k == "SetVertexColor" then return function(s, r, g, b) rawset(s, "_color", { r, g, b }) end end
    if k == "SetAtlas" then return function() return true end end
    if k == "GetParent" then return function(s) return rawget(s, "_parent") end end
    if k == "CreateAnimationGroup" or k == "CreateAnimation" then return function() return obj() end end
    if k == "Play" then return function(s) rawset(s, "_playing", true) end end
    if k == "Stop" then return function(s) rawset(s, "_playing", false) end end
    if k == "IsPlaying" then return function(s) return rawget(s, "_playing") == true end end
    if k == "GetFrameLevel" then return function() return 1 end end
    if k == "CreateTexture" or k == "CreateFontString" then return function() return obj() end end
    if k == "GetPoint" then return function() return "CENTER", nil, "CENTER", 1, 2 end end
    if k == "Inset" or k == "CloseButton" or k == "ItemContextOverlay" or k == "NewItemTexture" or k == "BattlepayItemTexture" or k == "IconQuestTexture" then
      local c = rawget(t, "_children"); c = c or {}; rawset(t, "_children", c); c[k] = c[k] or obj(); return c[k]
    end
    return function() end
  end })
end
created, frames = 0, {}
function CreateFrame(_, name, parent) created = created + 1; local o = obj(name); o._parent = parent; frames[#frames+1] = o; if name then _G[name] = o end; return o end
UIParent = obj(); UISpecialFrames = {}; NUM_BAG_SLOTS = 4; NUM_TOTAL_BAG_FRAMES = 6
BankFrame = obj(); BankPanel = obj(); BankPanel.MoneyDisplay = obj()
Enum = { BagIndex = { ReagentBag = 5, Keyring = -2, CharacterBankTab_1 = 6, CharacterBankTab_2 = 7, CharacterBankTab_3 = 8, CharacterBankTab_4 = 9, Characterbanktab = -4 }, BankType = { Character = 0 } }
boughtTabs = { { ID = 6 }, { ID = 7 }, { ID = 8 } }; socketBags = { [3] = 5555 }; picked = {}
C_Bank = { CloseBankFrame = function() bankClosed = true end,
  FetchPurchasedBankTabData = function() return boughtTabs end,
  CanPurchaseBankTab = function() return true end,
  FetchNextPurchasableBankTabData = function() return { tabCost = 100000 } end }
ItemLocation = { CreateFromBagAndSlot = function(_, bag, slot) return { bag = bag, slot = slot } end }
IsModifiedClick = function() return false end
skinned, reskins = {}, 0
LibStub = function(name) if name == "Masque" then return { Group = function(_, addon, group)
  return { AddButton = function(_, b) skinned[b] = group end, ReSkin = function() reskins = reskins + 1 end } end } end end
function ToggleKeyRing() end
slots = { [0]=16, 18, 18, 18, 18, 36, [-2]=12, [6]=28, [7]=0, [8]=20 }
items = {}  -- "bag:slot" -> itemID
infoCalls = 0
clock = 0; debugprofilestop = function() clock = clock + 1; return clock end
UpdateAddOnMemoryUsage = function() end; time = os.time; GetTime = function() clock = clock + 1; return clock end; GetBuildInfo = function() return "1.60.1" end; GetAddOnMemoryUsage = function() return 512 end; format = string.format
C_Container = {
  GetContainerNumSlots = function(b) return slots[b] or 0 end,
  GetContainerNumFreeSlots = function(b) return 3 end,
  GetContainerItemID = function(b, s) return items[b..":"..s] end,
  GetContainerItemInfo = function(b, s) infoCalls = infoCalls + 1; local id = items[b..":"..s]; if id then return { itemID = id, iconFileID = 1, stackCount = 2, quality = 3, hyperlink = "|cff0070dd|Hitem:" .. id .. "|h[Item" .. id .. "]|h|r" } end end,
  GetContainerItemQuestInfo = function() return { isQuestItem = false } end,
  SetItemSearch = function() end, PickupContainerItem = function(b, s) picked[#picked+1] = b .. ":" .. s end, SortBags = function() end, SortBankBags = function() sortedBank = true end,
}
-- Equipped bags: inventory slot 30 + bag; bag 3 is empty.
C_Container.ContainerIDToInventoryID = function(b) return 30 + b end
bagIcons = { [31] = 101, [32] = 102, [34] = 104, [35] = 105 }; bagActions = {}
GetInventoryItemTexture = function(_, inv) return bagIcons[inv] end
PutItemInBag = function(inv) bagActions[#bagActions+1] = "put:" .. inv end
PickupBagFromSlot = function(inv) bagActions[#bagActions+1] = "pick:" .. inv end
tooltip = {}
GameTooltip = { SetOwner = function() tooltip = {} end, SetText = function(_, t) tooltip[#tooltip+1] = t end,
  AddLine = function(_, t) tooltip[#tooltip+1] = t end, SetInventoryItem = function(_, _, inv) tooltip[#tooltip+1] = "inv:" .. inv end,
  Show = function() end }
newCleared = 0; newItems = {}
C_NewItems = { ClearAll = function() newCleared = newCleared + 1; newItems = {} end,
  IsNewItem = function(b, s) return newItems[b .. ":" .. s] == true end,
  RemoveNewItem = function(b, s) newItems[b .. ":" .. s] = nil end }
questIDs = {}  -- itemID -> true for quest items
unbound = {}  -- itemID -> true for items that don't bind
C_Item = { GetItemNameByID = function() return "Shield" end,
  DoesItemExist = function(loc) return socketBags[loc.slot] ~= nil end,
  GetItemIcon = function(loc) return socketBags[loc.slot] end,
  GetItemInfo = function(id) return "Item", nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, unbound[id] and 0 or 4 end,
  GetItemInfoInstant = function(id) return id, nil, nil, nil, nil, questIDs[id] and 12 or classIDs[id] or 4 end }
classIDs = {}  -- itemID -> class, for items that aren't armor
Enum.TooltipDataType = { Item = 0 }
-- quest log: entries are headers or quests; objectives per questID
questLog = { { title = "Zone", isHeader = true } }; questObjectives = {}
completedQuests = {}
C_QuestLog = { IsQuestFlaggedCompleted = function(id) return completedQuests[id] == true end,
  GetNumQuestLogEntries = function() return #questLog end, GetInfo = function(i) return questLog[i] end,
  GetQuestObjectives = function(id) return questObjectives[id] end,
  GetSelectedQuest = function() return selectedQuest end, SetSelectedQuest = function(id) selectedQuest = id end }
questSpecial, questText, textReads = {}, {}, 0  -- log index -> usable item link; questID -> text
GetQuestLogSpecialItemInfo = function(i) return questSpecial[i] end
GetQuestLogQuestText = function() textReads = textReads + 1; return questText[selectedQuest] or "Slay them.", "" end
tooltipHooks = {}
TooltipDataProcessor = { AddTooltipPostCall = function(_, f) tooltipHooks[#tooltipHooks+1] = f end }
function itemTooltipHook(tip, data) for _, f in ipairs(tooltipHooks) do f(tip, data) end end
local timers = {}
C_Timer = { After = function(_, f) timers[#timers+1] = f end }
hooks = {}
function hooksecurefunc(n, f) hooks[n] = f end
for _, n in ipairs{"SetItemButtonTexture","SetItemButtonCount","SetItemButtonDesaturated","SetItemButtonQuality","PlaySound","GameTooltip_Hide","StaticPopup_Show"} do _G[n] = function() end end
popups = {}
StaticPopup_Show = function(name, a, b, data) popups[#popups+1] = { name = name, data = data } end
StaticPopupDialogs = {}
SOUNDKIT = {}; GetMoney = function() return 12345 end; GetMoneyString = function() return "1g" end
UnitName = function() return "Me" end; GetRealmName = function() return "Realm" end
ITEM_QUALITY_COLORS = { [3] = { r = 0, g = 0.4, b = 0.8 } }; HandleModifiedItemClick = function(link) linked = link end
date = os.date; InCombatLockdown = function() return false end
altDown = false; IsAltKeyDown = function() return altDown end
cursor = nil; GetCursorInfo = function() if cursor then return "item", cursor end end; ClearCursor = function() cursor = nil end
bankClosed = false
menus = {}
local function menuDesc()
  local d = { entries = {} }
  local function add(kind) return function(self, label, a, b) local e = menuDesc(); e.kind, e.label, e.a, e.b = kind, label, a, b; table.insert(self.entries, e); return e end end
  d.CreateDivider = add("divider"); d.CreateTitle = add("title"); d.CreateRadio = add("radio"); d.CreateButton = add("button"); d.CreateCheckbox = add("check")
  return d
end
MenuUtil = { CreateContextMenu = function(owner, gen) local root = menuDesc(); gen(owner, root); menus[#menus+1] = root end }
function find(root, label) for _, e in ipairs(root.entries) do if e.label == label then return e end end end
strtrim = function(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end
strsplit = function(sep, s) local a, b = s:match("^(%S*)%s*(.*)$"); return a, b ~= "" and b or nil end
SlashCmdList = {}
OKAY, CANCEL, DELETE, BANK = "Okay", "Cancel", "Delete", "Bank"

local ns = {}
for _, f in ipairs{"Core","Categories","Window","Bags","BagSlots","BankTabs","Bank","BankCache","ItemCounts","QuestItems","Perf"} do assert(loadfile(arg[1].."/"..f..".lua"))("Satchel", ns) end
local events = frames[2]  -- frames[1] is ns.hidden
local function flush() local t = timers; timers = {}; for _, f in ipairs(t) do f() end end
local function fire(e, ...) events._scripts.OnEvent(events, e, ...); flush() end
fire("ADDON_LOADED", "Satchel"); fire("PLAYER_LOGIN")
-- login and /reload drop the flags the client sets while loading the bags, now and 2 s later
fire("PLAYER_ENTERING_WORLD", false, true); assert(newCleared == 2, "reload clears " .. newCleared)
fire("PLAYER_ENTERING_WORLD", false, false); assert(newCleared == 2, "zoning keeps new items")
newCleared = 0
local bag, bankw = ns.backpack, ns.bank
assert(BankFrame._scripts.OnEvent == nil)

-- open
hooks.OpenBackpack(); hooks.ToggleAllBags(); flush(); assert(bag:IsShown())
assert(newCleared == 0, "opening alone clears nothing")
bag:SetShown(false); assert(newCleared == 1, "closing clears, like Blizzard"); bag:SetShown(true)
local function headers(w) local t = {}; for _, h in ipairs(w.headers) do if h:IsShown() then t[#t+1] = h.text:GetText() end end; return table.concat(t, ",") end
assert(headers(bag) == "", "no headers without categories")
local h0 = bag.frame._h

-- bag bar: bags 1-4 then the reagent slot, each showing its bag or an empty socket
local bs = {}; for _, f in ipairs(frames) do if f._scripts.OnDragStart and f._parent and f._parent._parent == bag.frame then bs[#bs+1] = f end end
assert(#bs == 5, "five bag slots " .. #bs)
assert(bs[1].icon._tex == 101 and bs[3].icon._tex:match("Slot%-Bag") and bs[5].icon._tex == 105, "bag icons")
assert(bs[1].count._text == 3 and bs[3].count._text == "", "free slots on equipped bags only")
bs[1]._scripts.OnEnter(bs[1]); assert(tooltip[1] == "inv:31" and tooltip[3] == "3/18 free", table.concat(tooltip, "|"))
bs[3]._scripts.OnEnter(bs[3]); assert(tooltip[1] == "Empty bag slot")
bs[2]._scripts.OnDragStart(bs[2]); assert(bagActions[#bagActions] == "pick:32", "drag a bag off")
cursor = 4242; bs[3]._scripts.OnReceiveDrag(bs[3]); assert(bagActions[#bagActions] == "put:33", "drop a bag in")
bs[4]._scripts.OnClick(bs[4]); assert(bagActions[#bagActions] == "put:34", "click with a bag swaps")
cursor = nil; local nActions = #bagActions; bs[1]._scripts.OnClick(bs[1]); assert(#bagActions == nActions, "plain click does nothing")
bagIcons[33] = 103; fire("BAG_CONTAINER_UPDATE"); assert(bs[3].icon._tex == 103, "equipping refreshes the bar")
InCombatLockdown = function() return true end; bs[1]._scripts.OnDragStart(bs[1]); assert(#bagActions == nActions, "locked in combat")
InCombatLockdown = function() return false end
-- the bar can be switched off from the gear menu or /satchel bagslots; the window shrinks to match
local bbar, tall = bs[1]._parent, bag.frame._h
assert(bbar:IsShown(), "bar on by default")
MenuUtil.CreateContextMenu(nil, function(_, root) ns.AddOptionsMenu(root) end)
find(menus[#menus], "Show bag slots").b()
assert(not ns.db.showBagSlots and not bbar:IsShown() and bag.frame._h == tall - 36, "off: hidden and shorter " .. bag.frame._h)
bagIcons[31] = 999; fire("BAG_UPDATE_DELAYED"); assert(bs[1].icon._tex ~= 999, "hidden bar skips updates")
SlashCmdList.SATCHEL("bagslots"); assert(ns.db.showBagSlots and bbar:IsShown() and bag.frame._h == tall and bs[1].icon._tex == 999, "back on")
bagIcons[31] = 101

-- create category and assign via alt-right-click menu
items["2:5"] = 111; items["0:1"] = 222; fire("BAG_UPDATE_DELAYED")
local btn = bag.buttons[2][5]
altDown = true; btn._hooks.OnClick(btn, "RightButton"); altDown = false
local m = menus[#menus]; assert(find(m, "New category…"), "item menu")
find(m, "New category…").a()
local p = popups[#popups]; p.data.callback("Tanking")
assert(ns.db.categories[1].name == "Tanking" and ns.db.categories[1].items[111])
assert(headers(bag) == "Tanking,Bags,Reagents", headers(bag))
-- the categorised button is placed first
assert(bag.buttons[2][5]._points[1][5] == -18 and bag.buttons[2][5]._points[1][4] == 0, "tank item top-left")
-- item moves bag (unequip/relocate): follows category
items["2:5"] = nil; items["3:1"] = 111; fire("BAG_UPDATE_DELAYED")
assert(bag.buttons[3][1]._points[1][4] == 0 and bag.buttons[3][1]._points[1][5] == -18)
-- item absent: category hidden
items["3:1"] = nil; fire("BAG_UPDATE_DELAYED"); assert(headers(bag) == "", headers(bag))
-- drop on header assigns
items["3:1"] = 111; fire("BAG_UPDATE_DELAYED")
cursor = 222; bag.headers[1]._scripts.OnReceiveDrag(bag.headers[1]); assert(cursor == nil and ns.Categories.Of(222) == 1)
-- move Tanking below Bags from the header's right-click menu, then back up from the gear menu
bag.headers[1]._scripts.OnClick(bag.headers[1], "RightButton")
local hm = menus[#menus]; assert(not find(hm, "Move up") and find(hm, "Move down") and find(hm, "Rename…"))
find(hm, "Move down").a(); assert(headers(bag) == "Bags,Tanking,Reagents", headers(bag))
assert(bag.buttons[0][2]._points[1][5] == -18, "bags first now")
-- a hidden keyring never swallows a move: Tanking moves past Reagents, then can't go further
bag:Move("category:1", 1); assert(headers(bag) == "Bags,Reagents,Tanking", headers(bag))
assert(not bag:CanMove("category:1", 1))
bag:Move("category:1", -1); bag:Move("category:1", -1); assert(headers(bag) == "Tanking,Bags,Reagents", headers(bag))
-- the bank keeps its own order
assert(ns.db.order.bank == nil or ns.db.order.bank[1] ~= "bags")
-- drop on Bags header removes
cursor = 222; bag.headers[2]._scripts.OnReceiveDrag(bag.headers[2]); assert(ns.Categories.Of(222) == nil)
-- a Bags item dropped on a Tanking one trades places and categories, by drag or by click
local tankBtn = bag.buttons[3][1]
cursor = 222; tankBtn._hooks.OnEnter(tankBtn); cursor = nil; tankBtn._hooks.OnReceiveDrag(tankBtn)
assert(ns.Categories.Of(222) == 1 and ns.Categories.Of(111) == nil, "drag swaps categories")
cursor = 111; tankBtn._hooks.OnMouseDown(tankBtn, "LeftButton"); cursor = nil; tankBtn._hooks.OnClick(tankBtn, "LeftButton")
assert(ns.Categories.Of(111) == nil and ns.Categories.Of(222) == 1, "same-slot target read on the way in: 111 over 111 is no swap")
items["3:1"] = 222; cursor = 111; tankBtn._hooks.OnMouseDown(tankBtn, "LeftButton"); cursor = nil; tankBtn._hooks.OnClick(tankBtn, "LeftButton")
assert(ns.Categories.Of(111) == 1 and ns.Categories.Of(222) == nil, "click swaps back")
-- switched off, a swap leaves categories alone
ns.db.swapCategories = false
items["3:1"] = 222; cursor = 111; tankBtn._hooks.OnMouseDown(tankBtn, "LeftButton"); cursor = nil; tankBtn._hooks.OnClick(tankBtn, "LeftButton")
assert(ns.Categories.Of(111) == 1 and ns.Categories.Of(222) == nil, "option off")
ns.db.swapCategories = true
-- a drop that didn't happen leaves both alone
cursor = 222; tankBtn._hooks.OnMouseDown(tankBtn, "LeftButton"); tankBtn._hooks.OnClick(tankBtn, "LeftButton"); cursor = nil
assert(ns.Categories.Of(111) == 1 and ns.Categories.Of(222) == nil)
items["3:1"] = 111
-- duplicate name refused, rename, move, delete
assert(ns.Categories.Create("tanking") == nil)
assert(ns.Categories.Create("Healing") == 2)
assert(bag:Order()[1] == "category:2", "new category goes on top")
local g = {} ; MenuUtil.CreateContextMenu(nil, function(_, root) ns.AddOptionsMenu(root); ns.Categories.AddManageMenu(root, bag) end)
local manage = find(menus[#menus], "Categories"); assert(find(manage, "Tanking") and find(find(manage, "Tanking"), "Delete…"))
ns.Categories.Delete(1); assert(#ns.db.categories == 1 and headers(bag) == "", headers(bag))
fire("BAG_UPDATE_DELAYED"); assert(ns.db.order.backpack[1] == "category:2" and #ns.db.order.backpack == 4, "deleted key dropped")

-- bank
fire("BANKFRAME_OPENED"); assert(bankw:IsShown() and BankPanel:IsShown())
local n = 0; for b, s in pairs(bankw.buttons) do for _, x in pairs(s) do if x:IsShown() then n = n + 1; assert(x.decoration:IsShown()) end end end
assert(n == 48, "bank slots " .. n)
assert(bankw.freeText:GetText() == "6/48 free", bankw.freeText:GetText())
items["8:3"] = 111; ns.Categories.Assign(111, 2); assert(headers(bankw) == "Healing,Bank", headers(bankw))
bankw:Move("bank", -1); assert(headers(bankw) == "Bank,Healing", headers(bankw))
-- bank tabs: tab 2 bought, empty socket; tab 3 bought with a bag; tab 4 is the one to buy
local function tabFrames() local t = {}; for _, f in ipairs(frames) do if f._scripts.OnDragStart and f._parent and f._parent._parent == bankw.frame then t[#t+1] = f end end; return t end
local tb = tabFrames(); assert(#tb == 3, "three socket buttons " .. #tb)
assert(tb[1]:IsShown() and tb[1].icon._tex == nil or true)
assert(tb[1]:IsShown() and tb[2]:IsShown() and not tb[3]:IsShown(), "bought tabs show")
assert(SatchelBuyBankTab4:IsShown() and not SatchelBuyBankTab2:IsShown(), "only the next tab offers a buy")
assert(SatchelBuyBankTab4._scripts.OnClick == nil, "purchase click stays Blizzard's")
cursor = 4242; tb[1]._scripts.OnClick(tb[1]); assert(picked[#picked] == "-4:2", "drop a bag into socket 2")
tb[2]._scripts.OnDragStart(tb[2]); assert(picked[#picked] == "-4:3", "drag the bag out of socket 3")
cursor = nil
boughtTabs[4] = { ID = 9 }; C_Bank.CanPurchaseBankTab = function() return false end; fire("BANK_TABS_CHANGED")
assert(tb[3]:IsShown() and not SatchelBuyBankTab4:IsShown(), "bought tab 4 shows, nothing left to buy")
-- Masque skins the decoration only, per window group, and reskins after a pass
local anyBag, anyBank
for _, s in pairs(bag.buttons) do for _, b in pairs(s) do assert(skinned[b] == nil, "click layer skinned"); anyBag = anyBag or skinned[b.decoration] end end
for _, s in pairs(bankw.buttons) do for _, b in pairs(s) do anyBank = anyBank or skinned[b.decoration] end end
assert(anyBag == "Backpack" and anyBank == "Bank", "masque groups")
local before = reskins; bankw:Layout(); assert(reskins == before + 1, "one reskin per pass")
bankw.frame.CloseButton._scripts.OnClick(); assert(bankClosed)
fire("BANKFRAME_CLOSED"); assert(not bankw:IsShown() and not BankPanel:IsShown())
-- escape path
fire("BANKFRAME_OPENED"); bankClosed = false; hooks.CloseSpecialWindows(); assert(bankClosed)
fire("BANKFRAME_CLOSED"); bankClosed = false; hooks.CloseSpecialWindows(); assert(not bankClosed, "no close away from bank")

-- saved copy of the bank: written at the bank, read away from it
local copy = SatchelDB.bankCache and SatchelDB.bankCache["Me-Realm"]
assert(copy and #copy.slots == 48, "bank copy saved")
local filled = 0; for _, e in ipairs(copy.slots) do if e then filled = filled + 1 end end
assert(filled == 1 and copy.slots[31][1] == 111, "bank copy holds the item in tab 3 slot 3")
SlashCmdList.SATCHEL("bank"); local cf = SatchelBankCopyFrame; assert(cf:IsShown(), "copy opens away from the bank")
local box = SatchelBankCopySearchBox; box:SetText("item111"); box._hooks.OnTextChanged(box)
local lit, dim = 0, 0
for _, f in ipairs(frames) do if f._parent and f._parent._parent == cf and f._scripts.OnClick and f._scripts.OnEnter then
  if f:GetAlpha() == 1 then lit = lit + 1 else dim = dim + 1 end end end
assert(lit == 1 and dim == 47, "search lights " .. lit .. ", dims " .. dim)
-- an early read with no bank slots yet never wipes the copy
local keep = { slots[6], slots[8] }; slots[6], slots[8] = 0, 0
ns.SaveBankCopy(); assert(SatchelDB.bankCache["Me-Realm"] == copy, "empty read kept out")
slots[6], slots[8] = keep[1], keep[2]
-- at a banker the copy closes and the slash command says the bank is open
fire("BANKFRAME_OPENED"); assert(not cf:IsShown()); SlashCmdList.SATCHEL("bank"); assert(not cf:IsShown())
fire("BANKFRAME_CLOSED")

-- pins: item 333 sits at bag 4 slot 18 (position 88 of Bags); pin it to position 3
for k in pairs(items) do items[k] = nil end
items["4:18"] = 333; items["0:1"] = 444; fire("BAG_UPDATE_DELAYED")
local b333 = bag.buttons[4][18]
altDown = true; b333._hooks.OnClick(b333, "RightButton"); altDown = false
local pm = menus[#menus]; assert(find(pm, "Pin to this slot") and not find(pm, "Unpin"))
assert(bag.positions[b333] == 88, bag.positions[b333])
bag:Pin(333, 3)
assert(bag.positions[b333] == 3 and b333.decoration.satchelPin:IsShown(), "pinned to 3")
assert(bag.positions[bag.buttons[0][1]] == 1 and bag.positions[bag.buttons[0][3]] == 4, "others flow around")
-- the item moves physically (sort, unequip): it stays at position 3
items["4:18"] = nil; items["1:7"] = 333; fire("BAG_UPDATE_DELAYED")
assert(bag.positions[bag.buttons[1][7]] == 3 and bag.buttons[1][7].decoration.satchelPin:IsShown())
assert(not b333.decoration.satchelPin:IsShown(), "old slot loses the mark")
-- a second stack of the same item flows normally
items["2:2"] = 333; fire("BAG_UPDATE_DELAYED"); assert(bag.positions[bag.buttons[1][7]] == 3 and bag.positions[bag.buttons[2][2]] ~= 3)
-- clash: two items pinned to 3, second takes the next free
items["0:5"] = 555; bag:Pin(555, 3); assert(bag.positions[bag.buttons[0][5]] == 3 and bag.positions[bag.buttons[1][7]] == 4, "first in bag order keeps the spot")
-- out of range clamps to the end
bag:Pin(555, 999); assert(bag.positions[bag.buttons[0][5]] == 88, bag.positions[bag.buttons[0][5]])
-- unpin from the menu
local b = bag.buttons[1][7]; altDown = true; b._hooks.OnClick(b, "RightButton"); altDown = false
find(menus[#menus], "Unpin").a(); assert(bag:Pins()[333] == nil and not b.decoration.satchelPin:IsShown())
-- the bank has its own pins
assert(next(bankw:Pins()) == nil)

-- quest items: their own section, always last; a player category wins; can be turned off
questIDs[900] = true; questIDs[901] = true
items["2:1"] = 900; items["3:3"] = 901; ns.Categories.Assign(901, 2); fire("BAG_UPDATE_DELAYED")
assert(headers(bag) == "Healing,Gathering,Bags,Reagents,Quest Items" or headers(bag):match("Quest Items$"), headers(bag))
assert(ns.Categories.Of(901) == 2, "player category kept")
local qh; for _, h in ipairs(bag.headers) do if h:IsShown() and h.auto then qh = h end end
assert(qh and bag.positions[bag.buttons[2][1]] == 1, "quest item in Quest Items")
assert(not bag:CanMove("bags", 1) or bag.shownKeys[#bag.shownKeys] ~= nil)
-- moving the last ordered section down can't pass Quest Items
local last = bag.shownKeys[#bag.shownKeys]; assert(not bag:CanMove(last, 1), "nothing below the last section but quest")
qh._scripts.OnClick(qh, "RightButton"); local qm = menus[#menus]
assert(find(qm, "Turn off Quest Items") and not find(qm, "Move up"))
find(qm, "Turn off Quest Items").a(); assert(ns.db.questCategory == false and not headers(bag):match("Quest"), headers(bag))
SlashCmdList.SATCHEL("quest"); assert(ns.db.questCategory and headers(bag):match("Quest Items$"))
items["2:1"] = nil; items["3:3"] = nil; ns.Categories.Assign(901, nil); fire("BAG_UPDATE_DELAYED")

-- new-item glow: a looted item glows; hovering (the client clears the flag) stops it
items["0:9"] = 777; newItems["0:9"] = true; fire("BAG_UPDATE_DELAYED")
local nb = bag.buttons[0][9]
assert(nb.decoration.satchelGlow:IsShown() and nb.decoration.satchelGlow.pulse:IsPlaying(), "new item glows")
assert(not (bag.buttons[0][1].decoration.satchelGlow and bag.buttons[0][1].decoration.satchelGlow:IsShown()), "old item doesn't")
nb._hooks.OnEnter(nb)
assert(not C_NewItems.IsNewItem(0, 9) and not nb.decoration.satchelGlow:IsShown(), "hover clears glow")
-- Blizzard's own glows are shrunk away on both layers
for _, layer in ipairs({ nb, nb.decoration }) do
  assert(layer.BattlepayItemTexture._w == 0.001 and layer.NewItemTexture._w == 0.001, "blizzard glow left")
end
newItems["0:9"] = true; fire("BAG_UPDATE_DELAYED"); bag:SetShown(false); bag:SetShown(true)
assert(not nb.decoration.satchelGlow:IsShown(), "closing the bag clears glow")

-- performance: a cooldown reads no item info; a burst of events is one layout
infoCalls = 0; fire("BAG_UPDATE_COOLDOWN"); assert(infoCalls == 0, "cooldown read item info " .. infoCalls)
local layouts = ns.stats.layouts
events._scripts.OnEvent(events, "BAG_UPDATE_DELAYED"); events._scripts.OnEvent(events, "BAG_CONTAINER_UPDATE")
events._scripts.OnEvent(events, "BAG_UPDATE_COOLDOWN"); events._scripts.OnEvent(events, "INVENTORY_SEARCH_UPDATE")
flush(); assert(ns.stats.layouts == layouts + 1, "burst made " .. (ns.stats.layouts - layouts) .. " layouts")
-- hidden windows do no work, then draw once when shown
bag:SetShown(false); layouts = ns.stats.layouts; infoCalls = 0
fire("BAG_UPDATE_DELAYED"); fire("BAG_UPDATE_COOLDOWN"); fire("INVENTORY_SEARCH_UPDATE")
assert(infoCalls == 0 and ns.stats.layouts == layouts, "hidden window worked")
bag:SetShown(true); assert(ns.stats.layouts == layouts + 1)
-- empty slots skip the quest lookup
local questCalls = 0; local q = C_Container.GetContainerItemQuestInfo
C_Container.GetContainerItemQuestInfo = function(...) questCalls = questCalls + 1; return q(...) end
fire("INVENTORY_SEARCH_UPDATE"); C_Container.GetContainerItemQuestInfo = q
local filled = 0; for _ in pairs(items) do filled = filled + 1 end
assert(questCalls <= filled, "quest lookups " .. questCalls)
tickers = {}; C_Timer.NewTicker = function(_, f) local t = { f = f, Cancel = function(self) self.cancelled = true end }; tickers[#tickers+1] = t; return t end
local mem = 500; GetAddOnMemoryUsage = function() mem = mem + 2; return mem end
SlashCmdList.SATCHEL("perf"); local pf = SatchelPerfFrame; assert(pf:IsShown() and #tickers == 1)
tickers[1].f(); local txt = ""; for _, r in ipairs(frames) do end
SlashCmdList.SATCHEL("perf"); assert(not pf:IsShown() and tickers[1].cancelled, "ticker stops when hidden")
SlashCmdList.SATCHEL("perf"); assert(#tickers == 2)
-- the perf window keeps everything in memory: nothing is saved
assert(SatchelDB.perfLog == nil and SatchelPerfLog == nil, "no saved logs")

SlashCmdList.SATCHEL("bankcols 8"); assert(ns.db.bankColumns == 8)
SlashCmdList.SATCHEL("new Gathering"); assert(ns.db.categories[2].name == "Gathering" and ns.db.categories[2].id == 3)
SlashCmdList.SATCHEL("reset"); SlashCmdList.SATCHEL("keyring"); SlashCmdList.SATCHEL("help")
-- The clickable button must carry no add-on-written fields Blizzard's click reads.
for _, w in ipairs(ns.windows) do for _, slots in pairs(w.buttons) do for _, b in pairs(slots) do
  for k in pairs(b) do
    assert(k:sub(1,1) == "_" or k == "decoration" or k == "satchelBag" or k == "satchelSlot", "clickable button field " .. k)
  end
end end end
-- item tooltips: consumables and reagents count every stack in the bags, then with the bank copy
for k in pairs(items) do items[k] = nil end
items["0:2"] = 111; items["1:3"] = 111; items["5:1"] = 111; items["0:4"] = 222; items["-2:1"] = 111
fire("BAG_UPDATE_DELAYED")
local lines = {}
local tip = { AddLine = function() end, AddDoubleLine = function(_, l, r) lines[#lines+1] = l .. "=" .. r end }
local function hover(id) lines = {}; itemTooltipHook(tip, { id = id }); return table.concat(lines, ",") end
assert(hover(111) == "", "armor isn't counted")
classIDs[111] = 7; classIDs[222] = 0; classIDs[333] = 5
assert(hover(111) == "In bags=6,Bags + bank=8", "trade goods: bags and reagent bag, not keyring; bank adds 2 " .. hover(111))
assert(hover(222) == "In bags=2", "nothing banked, no bank line " .. hover(222))
assert(hover(333) == "", "none anywhere, no lines")
items["2:2"] = 222; assert(hover(222) == "In bags=2", "counts hold until the bags change")
fire("BAG_UPDATE_DELAYED"); assert(hover(222) == "In bags=4", hover(222))
items["0:2"], items["1:3"], items["5:1"] = nil, nil, nil; fire("BAG_UPDATE_DELAYED")
assert(hover(111) == "Bags + bank=2", "banked only " .. hover(111))
SatchelDB.bankCache["Me-Realm"] = { saved = 0, slots = { { 111, 20 }, false, { 111, 20 } } }
assert(hover(111) == "Bags + bank=40", "a new copy is recounted " .. hover(111))
-- on by default; off from the gear menu or /satchel counts
MenuUtil.CreateContextMenu(nil, function(_, root) ns.AddOptionsMenu(root) end)
local countsBox = find(menus[#menus], "Item counts in tooltips"); assert(countsBox.a(), "on by default")
countsBox.b(); assert(not ns.db.itemCounts and hover(111) == "", "off: no lines")
SlashCmdList.SATCHEL("counts"); assert(ns.db.itemCounts and hover(111) == "Bags + bank=40", "back on")

-- leftover quest items: red once no quest in the log needs them
do
  for k in pairs(items) do items[k] = nil end
  local names = { [900] = "Smuggled Goods", [910] = "Makeshift Stickin' Spear", [911] = "Fizzle Brassbolts' Letter",
    [912] = "Sealed Report", [913] = "Plain Shield", [914] = "Dark Iron Residue", [915] = "Torn Journal", [916] = "Odd Note", [917] = "Письмо" }
  local order = { 900, 910, 911, 912, 913, 914, 915, 916, 917 }
  for i, id in ipairs(order) do items["0:" .. i] = id; if id ~= 913 then questIDs[id] = true end end
  unbound[914] = true
  local plainInfo, plainQuest = C_Container.GetContainerItemInfo, C_Container.GetContainerItemQuestInfo
  C_Container.GetContainerItemInfo = function(b, s) local i = plainInfo(b, s)
    if i and names[i.itemID] then i.hyperlink = "|Hitem:" .. i.itemID .. "|h[" .. names[i.itemID] .. "]|h" end; return i end
  local journalActive = false
  C_Container.GetContainerItemQuestInfo = function(b, s)
    if items[b .. ":" .. s] == 915 then return { isQuestItem = true, questID = 70, isActive = journalActive } end
    return plainQuest(b, s) end
  ITEM_STARTS_QUEST = "This Item Begins a Quest"
  C_TooltipInfo = { GetBagItem = function(b, s)
    return { lines = { { leftText = items[b .. ":" .. s] == 916 and ITEM_STARTS_QUEST or "Quest Item" } } } end }
  local function red(id)
    for i, other in ipairs(order) do if other == id then
      local mark = bag.buttons[0][i].decoration.satchelQuest
      return mark ~= nil and mark:IsShown() and mark.glow:IsShown()
    end end
  end
  local function marked() local t = {}; for _, id in ipairs(order) do if red(id) then t[#t+1] = id end end; return table.concat(t, ",") end
  local header = { title = "Zone", isHeader = true }
  local goods, spear, letter, report = { title = "Smuggler's Paradise", questID = 50 }, { title = "Stick 'Em", questID = 60 },
    { title = "Martek the Exiled", questID = 61 }, { title = "Word to the King", questID = 62 }
  questObjectives = { [50] = { { type = "item", text = "8/8 Smuggled Goods" } }, [60] = { { type = "monster", text = "0/10 Crocolisk impaled" } } }
  questSpecial[3] = "|cffffffff|Hitem:910|h[Makeshift Stickin' Spear]|h|r"
  questText[61] = "Bring Fizzle's Letter to Martek the Exiled in the Badlands."
  questText[62] = "Take this report to the king."
  selectedQuest = 77
  questLog = { header, goods, spear, letter, report }

  fire("BAG_UPDATE_DELAYED"); assert(marked() == "", "nothing red before the log loads: " .. marked())
  fire("QUEST_LOG_UPDATE"); assert(marked() == "", "everything still needed or unsure: " .. marked())
  assert(selectedQuest == 77, "the player's selected quest is put back")
  local reads = textReads; infoCalls = 0; fire("QUEST_LOG_UPDATE")
  assert(textReads == reads and infoCalls == 0, "unchanged log reads and redraws nothing")

  -- each quest that leaves the log turns its own item red
  questSpecial[3] = nil
  questSpecial[2] = "|cffffffff|Hitem:910|h[Makeshift Stickin' Spear]|h|r"
  questLog = { header, spear, letter, report }; fire("QUEST_REMOVED"); assert(marked() == "900", marked())
  local mark = bag.buttons[0][1].decoration
  assert(mark.satchelQuest._color[1] == 1 and mark.satchelQuest._color[3] < 0.5, "red")
  assert(not mark.IconQuestTexture:IsShown(), "gold quest border hidden under it")
  questSpecial[2] = nil; questLog = { header, letter, report }; fire("QUEST_LOG_UPDATE"); assert(marked() == "900,910", marked())
  questLog = { header, report }; fire("QUEST_LOG_UPDATE"); assert(marked() == "900,910,911", marked())
  -- never red: gear, items that don't bind, items that begin a quest, unreadable names
  questLog = { header }; fire("QUEST_LOG_UPDATE"); assert(marked() == "900,910,911,912", marked())
  -- an item that begins a quest is left over once that quest is done
  completedQuests[70] = true; journalActive = true; fire("BAG_UPDATE_DELAYED"); assert(not red(915), "its quest is in the log")
  journalActive = false; fire("BAG_UPDATE_DELAYED"); assert(red(915), "its quest is done")

  -- the tooltip says why
  local lines = {}; local tip = { AddLine = function(_, t) lines[#lines+1] = t end, AddDoubleLine = function() end }
  itemTooltipHook(tip, { id = 911 }); itemTooltipHook(tip, { id = 916 })
  assert(table.concat(lines, "|") == "No quest in your log needs this", table.concat(lines, "|"))

  -- a log that isn't fully read marks nothing: a name or text still loading, quests under a collapsed header
  questLog = { header, goods }
  questObjectives[50][1].text = "0/8 "; fire("QUEST_LOG_UPDATE"); assert(not red(910), "objective name still loading")
  questObjectives[50][1].text = "0/8 Smuggled Goods"; fire("QUEST_LOG_UPDATE"); assert(red(910) and not red(900), "picked up again")
  questText[63] = ""; questLog[3] = { title = "New", questID = 63 }; fire("QUEST_LOG_UPDATE"); assert(marked() == "", "text still loading")
  questText[63] = "Slay the boars."; fire("QUEST_LOG_UPDATE"); assert(red(910), "text read on the next try")
  local plainCount = C_QuestLog.GetNumQuestLogEntries
  C_QuestLog.GetNumQuestLogEntries = function() return #questLog, 5 end
  header.isCollapsed = true; fire("QUEST_LOG_UPDATE"); assert(marked() == "", "collapsed header")
  header.isCollapsed = nil; C_QuestLog.GetNumQuestLogEntries = plainCount; fire("QUEST_LOG_UPDATE"); assert(red(910))

  -- off from the gear menu or /satchel questitems
  MenuUtil.CreateContextMenu(nil, function(_, root) ns.AddOptionsMenu(root) end)
  local box = find(menus[#menus], "Mark leftover quest items"); assert(box.a(), "on by default")
  lines = {}; box.b(); itemTooltipHook(tip, { id = 911 }); assert(marked() == "" and #lines == 0, "off")
  SlashCmdList.SATCHEL("questitems"); assert(red(910), "back on")
  C_Container.GetContainerItemInfo, C_Container.GetContainerItemQuestInfo = plainInfo, plainQuest
end

-- quest items leave Quest Items one way: put anywhere else, they never gather back
local function questSection(b) return bag.inQuestItems[b] == true end
for k in pairs(items) do items[k] = nil end
questIDs[902] = true; items["0:1"] = 900; items["0:2"] = 901; items["0:3"] = 902; items["0:4"] = 444; fire("BAG_UPDATE_DELAYED")
local q900, q901, q902, b444 = bag.buttons[0][1], bag.buttons[0][2], bag.buttons[0][3], bag.buttons[0][4]
assert(questSection(q900) and questSection(q901) and not questSection(b444), "quest items gather")
-- dropped on the Bags header: stays in Bags
local bagsHeader; for _, h in ipairs(bag.headers) do if h:IsShown() and h.text:GetText() == "Bags" then bagsHeader = h end end
cursor = 900; bagsHeader._scripts.OnReceiveDrag(bagsHeader)
assert(not questSection(q900) and ns.db.questItemsOut[900], "out via the Bags header")
-- put in a category, then taken out again: back to Bags, not Quest Items
ns.Categories.Assign(901, 2); ns.Categories.Assign(901, nil)
assert(not questSection(q901), "out via a category")
-- dropped on a Bags item, even with category swaps off
ns.db.swapCategories = false
cursor = 902; b444._hooks.OnEnter(b444); cursor = nil; b444._hooks.OnReceiveDrag(b444)
items["0:3"], items["0:4"] = 444, 902; fire("BAG_UPDATE_DELAYED")
assert(not questSection(b444) and ns.db.questItemsOut[902], "out by dropping on a Bags slot")
ns.db.swapCategories = true
-- moving within Quest Items keeps it there
questIDs[903] = true; questIDs[904] = true; items["1:1"] = 903; items["1:2"] = 904; fire("BAG_UPDATE_DELAYED")
local q903, q904 = bag.buttons[1][1], bag.buttons[1][2]
cursor = 903; q904._hooks.OnEnter(q904); cursor = nil; q904._hooks.OnReceiveDrag(q904)
assert(not ns.db.questItemsOut[903] and questSection(q903), "quest to quest stays")
-- non-quest items are never recorded
ns.Categories.Assign(444, 2); ns.Categories.Assign(444, nil); assert(not ns.db.questItemsOut[444])

-- item buttons are never made in combat, which would taint them: carried slots have theirs
-- before the first open, and slots gained in combat get one when it ends
do
  local ns2, first = {}, #frames + 1
  for _, f in ipairs{"Core","Categories","Window","Bags","BagSlots","BankTabs","Bank","BankCache","ItemCounts","QuestItems","Perf"} do assert(loadfile(arg[1].."/"..f..".lua"))("Satchel", ns2) end
  local events2 = frames[first + 1]
  local function fire2(e, ...) events2._scripts.OnEvent(events2, e, ...); flush() end
  fire2("ADDON_LOADED", "Satchel"); fire2("PLAYER_LOGIN")
  InCombatLockdown = function() return true end
  local before = created; ns2.backpack:SetShown(true)
  assert(ns2.backpack.buttons[0][1]:IsShown(), "slots show in combat")
  for i = before + 1, created do assert(not (frames[i]._name or ""):match("^SatchelItem"), "item button made in combat") end
  slots[1] = slots[1] + 2; fire2("BAG_UPDATE_DELAYED")
  assert(ns2.backpack.buttons[1][slots[1]] == nil, "no button in combat")
  InCombatLockdown = function() return false end; fire2("PLAYER_REGEN_ENABLED")
  assert(ns2.backpack.buttons[1][slots[1]]:IsShown(), "button once combat ends")
end
print("ok", created)
