# Satchel

## v0.3.10

- **Leftover quest items glow red.** If you turned in or abandoned a quest and its item is still in your bags, it now glows red so you know you can delete it. This replaces the blue and green marks and the `1/8` progress on items you still need. Turn it off in the gear menu or with `/satchel questitems`.

## v0.3.9

- **Consumables blocked after combat.** Opening your bags for the first time in combat could leave items giving "Satchel has been blocked from an action only available to the Blizzard UI" until you reloaded. Bag slots are now set up before combat.

## v0.3.8

- **Quest items to keep glow.** Quest items your quests still need glow blue, so anything without the glow is safe to delete. Hover one to see which quest needs it. Satchel now also finds items a quest has you use, like a spear, and items you deliver, like a letter.

## v0.3.7

- Items for your quests are marked in blue now, and the game's gold quest border no longer shows under the mark.
- **Quest items move out for good.** Drag a quest item out of Quest Items, to a category, the Bags header or any other slot, and it stays where you put it.

## v0.3.6

- **Quest items you still need.** Items a quest in your log asks for get a gold border and your progress, like `1/8`, turning green once you have enough. Turn it off in the gear menu or with `/satchel questitems`.

## v0.3.5

- **Item counts in tooltips.** Hover a consumable or crafting reagent to see how many you carry across all your stacks, and how many counting your bank too. Turn it off in the gear menu or with `/satchel counts`.

## v0.3.4

- **Your bags, in the backpack.** A row along the bottom of the backpack shows the bags you have equipped and how many free slots each has. Hover one for its tooltip, drag it off to take it out, or drop a bag on a slot to equip or swap it. Turn it off in the gear menu.

## v0.3.3

- Swapping two items now swaps their categories too. Drop an item from Bags onto one in Tanking and the new one joins Tanking, while the old one goes back to Bags. Turn it off in the gear menu.

## v0.3.2

- Talking to a banker opens your bags too, and closes them again when you leave if they weren't already open.

## v0.3.1

- **Your bank, anywhere.** Satchel saves a copy of your bank each time you visit a banker. Open it from the bag button next to Sort, or `/satchel bank`, to see and search your bank from anywhere.

## v0.3.0

- **Bank tabs.** The bank window has a row of bank tabs. Drop a bag on a tab to add its slots, drag it off to take it out, and buy the next tab from the plus.
- **Masque support.** Skin the Backpack and Bank groups from Masque's options.

## v0.2.1

- **Quest Items section.** Quest items gather in their own section at the bottom of your bags. Turn it off in the gear menu or with `/satchel quest`.
- Fixed a blue glow on every slot after a reload.
- New items glow until you hover them.
- Satchel no longer saves performance logs. `/satchel perf` shows live numbers only.

## v0.2.0

- One window for your backpack and bags, with search, sort, free slots and gold.
- A bank window.
- Your own categories, like "Tanking": Alt+right-click an item or drag it onto a header. Move sections up and down from their header's right-click menu.
- Pin items to a slot so they stay put after sorting.
- Optional reagent bag and keyring sections.
