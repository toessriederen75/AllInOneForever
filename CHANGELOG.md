# Changelog

## 2.64.0 – New options window
- **New options window: one list of topics, every module on one line, settings open right below it**
- **Search and filter (only active / only switched off) through all topics**
- **Move elements: shows everything movable at once, also with `/aio move`**
- **Transfer settings to another computer as text, including mail contacts**
- **"New" mark on modules added by an update, gone once clicked**

## 2.63.5
- **Quest turn-in marks: gone at once when zooming into a zone**
- **Quest turn-in marks pause while Questie is active**

## 2.63.4
- **Quest tracker pauses while Questie's tracker is on**

## 2.63.3
- **Teleport, portal, blessing and seal buttons show a fixed symbol**

## 2.63.2
- **Fixed: Sparkles error "attempt to index a secret table value"**

## 2.63.1
- **Righteous Fury reminder for Protection paladins, like the Well Fed reminder**
- **Profession links: diagnostics**

## 2.63.0
- **New Mage tab: teleport and portal menus**

## 2.62.0 – Sparkles
- **New "Sparkles" menu: herbs, ore, quest objects, footlockers and corpses sparkle, each in its own colour**
- **Safe self-cast and hiding of interaction icons**

## 2.61.2
- **Fixed: buff times in minutes now written into Blizzard's own text**

## 2.61.1
- **Fixed: buff times not shown at all**

## 2.61.0
- **Buff times in minutes instead of hours**

## 2.60.7
- **Quest tracker: folding a place in the quest log no longer shows untracked quests**

## 2.60.6
- **Fixed: characters shown twice when the game gives no realm name at all** (#7)

## 2.60.5
- **Fixed: other characters missing (surname taken for the realm)**

## 2.60.4
- **Fixed: characters listed twice when the game does not tell the realm name**

## 2.60.3
- **Fixed: items of a character listed twice in tooltips**

## 2.60.2
- **Fixed: characters counted twice in gold and item counts**

## 2.60.1
- **Characters with the same first name are kept apart; characters saved before the realm was known are found again**

## 2.60.0
- **Missing buffs: Righteous Fury reminder for Protection paladins**

## 2.59.2
- **Blizzard quest tracker no longer flashes up (e.g. when opening the map)**

## 2.59.1
- **Fixed: "Auras cannot be accessed … tainted by AllInOneForever" (Edit Mode)**

## 2.59.0
- **Quest turn-ins shown on the continent and world map**

## 2.58.0
- **Auto accept skips low-level (grey) quests**

## 2.57.8
- **Info bar: honor and arena points shown correctly**

## 2.57.7
- **Keyring: keys show their tooltip again and are no longer counted as bank items** (#6)

## 2.57.6
- **Quest tracker follows the quest log: untracked quests disappear**

## 2.57.5
- **Mail: "Open all" reports the money you really collected**

## 2.57.4
- **Threat and DoT preview pause when a nameplate add-on (Plater, Kui, Threat Plates …) is installed**

## 2.57.3
- **DoT preview: counts the ticks that really land**

## 2.57.2
- **DoT preview: grey bar shrinks again with the damage still to come**

## 2.57.1
- **DoT preview: grey bar shows the full damage of all your DoTs added up**

## 2.57.0
- **DoT preview: grey bar from the left with smooth animation (hatched style still selectable)**

## 2.56.2
- **DoT preview: finds your target's nameplate reliably**

## 2.56.1
- **DoT preview also works in combat (tracks your own casts)**

## 2.56.0 – DoT Preview
- **DoT damage shown hatched on enemy nameplates** – see when your DoTs alone will kill

## 2.55.0
- **New options tab "Paladin" with the blessing and seal menus (paladins only)**

## 2.54.2
- **Elite portrait: classic gold and silver dragon only**

## 2.54.1
- **Elite portrait sits right on the player frame**
- **New styles: boss with wings, classic dragons**

## 2.54.0 – Reveal the Map
- **Reveal the whole map** – unexplored parts shown tinted (off by default)

## 2.53.0 – Elite Portrait
- **Elite portrait** – frame your own portrait like an elite or rare mob (gold dragon, silver, silver dragon)

## 2.52.1 – Map & Chat Fixes
- **Map icons stay visible on explored areas**
- **Short channel names no longer hide General, Trade & Co.**

## 2.52.0 – Faster Sorting & Reagents
Sorting is now a matter of a moment, and reagents find their own way to where they belong. Thanks to **Zuklar** for all three changes!

**New**
- **Much faster sorting** – bags and bank are sorted about 15× faster: every move that doesn't get in the way of another one is sent at once. Same order as before; locked slots, *sort from the bottom* and *quest items first* work as usual.
- **Reagents into the reagent bag** – sorting first moves the reagents from your normal bags into the reagent bag, as far as there is room, then sorts as usual. Switch: *Options → Bags → Arrangement & sorting → Reagents into the reagent bag* (on).
- **Deposit reagents** – a new button in the bank's header puts all reagents from your bags into the bank with one click.

**Fixes**
- A move the game refuses now stops the sort right away with a message, instead of waiting two seconds.

## 2.51.0 – Threat on Nameplates
Know at a glance who's holding the mob. Every enemy you fight now shows your threat right on Blizzard's nameplate.

**New**
- **Threat in percent** on each enemy nameplate, next to the health bar.
- **Colours that follow your role:**
  - *Tank:* 🟢 holding it securely · 🟡 someone is catching up · 🔴 lost – time to taunt
  - *Damage / Healer:* 🟢 safe · 🟡 80 % and above – ease off · 🔴 you pulled aggro
- **Automatic role detection** from your group role, Defensive Stance, Bear Form or Righteous Fury – or set it by hand.
- **Options:** position (left of the bar, right of it or above the name), text size, and *only in a group*.
- **Colour test:** `/aio threat test` shows all six colours on the nameplates around you.

**Fixes**
- The number no longer hides behind the level badge.
- Works with the newer nameplate layout of WoW Forever.
- Handles values the client protects in combat, without errors.
- Blessing and seal menus and the quest tracker no longer throw errors when cooldowns are protected in combat.

**How to use:** *Options → Display → Threat on nameplates*

## 2.50.7
- Threat on nameplates: `/aio threat test` shows all six threat colours on the nameplates around you, one after another.

## 2.50.6
- New versions are now also announced in Discord, with these notes and a download link for installing by hand.

## 2.50.5
- Blessing and seal menu, quest tracker: no more errors in combat about a "secret number value" – on the newer client cooldown times can be protected; they now go to the cooldown spiral unchecked.

## 2.50.4
- Threat on nameplates: the number now stands left of the health bar – on the right the level box covered it, only "%" was left to see. "Right of the bar" places it past the level box.

## 2.50.3
- Threat on nameplates: keeps in the saved variables why the last plate showed no number, and what /aio threat saw – to find the cause without copying chat lines.

## 2.50.2
- Threat on nameplates: copes with protected answers of the newer client (then it goes by your own combat state). New: /aio threat tells what the module sees on your target, to find out why no number shows.
- Quest tracker: no "action blocked" in combat any more (a line's height was changed there); a click on an objective in combat no longer opens the map (that broke Blizzard's quest pins).

## 2.50.1
- Threat on nameplates: the percent now shows up – its frame had no place of its own on the nameplate, so the game drew nothing. Also finds the health bar of the newer nameplates, sits above them, and follows threat changes reported for "target" and the like.

## 2.50.0
- New: Threat on nameplates (Display). Blizzard's nameplates get your threat in percent on each enemy you fight, coloured for your role – tank: green holding it safely, yellow someone is close, red lost; damage/healer: green safe, yellow from 80 %, red you have it. Role automatic (assigned role, defensive stance, bear form, Righteous Fury) or set by hand; position right, left or above the name; text size; optionally only in a group.

## 2.49.0
- New: Seal menu (Buffs, paladins only) – like the blessing menu, its own button with every seal you know; a click casts it on yourself. Seals the client adds (WoW Forever) are found in your spell book by their name.
- Blessing menu: also finds blessings in your spell book that are not on its list.

## 2.48.0
- New: Blessing menu (Buffs, paladins only). One button opens a list of every blessing you know (Kings, Might, Wisdom, Salvation, Light, Sanctuary, Protection, Freedom, Sacrifice and, if wanted, the greater blessings); a click casts it on your target – on yourself without a friendly target. The button shows the blessing used last, the list shows cooldowns, works in combat and closes after casting (switchable). The list opens up, down, left or right; button size adjustable; Alt + drag moves it.

## 2.47.3
- Quest tracker: Blizzard's quest tracker is now reliably switched off while ours is on – it is put into a hidden frame, so the game can't show it again (in combat it is made invisible until combat ends). Also caught when the game builds its tracker later. Switching our tracker off brings Blizzard's back.

## 2.47.2
- Quest tracker: a click on an objective or on "Quest Complete!" opens the map at the quest – on clients with map and quest log in one window with the quest selected, otherwise the map of the quest's place (with Questie installed it marks quest givers and goals there).

## 2.47.1
- Quest tracker: dungeon, raid and elite tag also from the quest log's own text (older clients).

## 2.47.0
- New: Quest tracker (Quests). All quests of your log, grouped by place like the quest log (zone, dungeon, class, city – the current zone first), with level, dungeon/raid tag, objectives and "Quest Complete!". Quests that need an item get its button in front – one click uses it (with count and cooldown). Places folded in the quest log are read too. Click a place or quest to fold it, Shift-click to link the quest in the chat, right-click to hide a quest; click the title to fold all, Alt + drag to move it. Blizzard's tracker is hidden while it is on (switchable). Options: only watched quests, current zone first, quest items, finished objectives, width, height, text size.

## 2.46.1
- Map details: the icons (flight masters, zone crossings, dungeon entrances) lie above Blizzard's own map pins again – a learnt flight point got Blizzard's taxi pin on the same spot, which hid ours. The icons are also placed again a moment after the map opens or changes, when the map has its final size.

## 2.46.0
- Bags and bank: a padlock button next to Sort switches the slot lock mode on and off. At the bank the bank window opens with it, so bank slots can be kept out of sorting too (they get the small padlock and are skipped when the bank is sorted). The button is lit while lock mode is on.

## 2.45.4
- Battlegrounds and instances: no more chat errors ("secret string value", BattlegroundChatFilters, whisper target). On the newer client chat lines there carry protected values, and Blizzard's chat code fails as soon as an addon's code ran in between. The chat module therefore no longer replaces the chat windows' AddMessage, and its filters (clickable web addresses, short channel numbers) are taken out inside instances and put back outside. Short names for guild, party etc. ([G], [P]) are no longer possible on this client; channel numbers stay short.
- Error log: no longer replaces the game's error handler on the newer client (that made errors with protected text fail a second time in Blizzard's error window); it only looks at what the error window receives.

## 2.45.3
- Chat: "Copy character name" (and other entries) in the menu of a name in the chat no longer fail. Blizzard's link handling is not replaced any more for our web links (that tainted every click on a link); web links now use the game's own link type for addons.

## 2.45.2
- Well Fed reminder: new option "Not in PvP" (on): no reminder in battlegrounds and arenas.

## 2.45.1
- Well Fed reminder: shows only while you are not Well Fed. The time left can still be switched on in the options ("Show while Well Fed").

## 2.45.0
- New: Well Fed reminder (Buffs). A large icon of its own glows red while you are not Well Fed and shows the time left while you are; it turns yellow shortly before the buff runs out (2, 5 or 10 min, or off). Alt + drag moves it. Options: show only while missing, only in dungeons and raids, not in cities and inns, not in combat, size.

## 2.44.2
- Info bar: clicking durability, coordinates or guild no longer opens the window from our code (on the newer client that tainted the character window and gave an error about a "secret number value"); the segment clicks the game's own button of the micro menu instead. While in combat the bar only updates its texts and lays itself out again afterwards.

## 2.44.1
- Info bar: the ammunition segment shows only for hunters, warriors and rogues with a bow, gun or crossbow in the ranged slot (it showed for a paladin too). The slots are now asked from the game by name.

## 2.44.0
- Info bar: new segment "Reagents" – the reagents your class needs for its spells with how many you carry (0 in red), from the level the spell is learnt; of druid seeds, priest candles and the like only the one of your current rank. Hover for the names.
- Info bar: new segment "Ammunition" – how much of the equipped ammunition you carry (red under 200, yellow under 500); shown only with a bow, gun or crossbow or ammunition equipped.

## 2.43.0
- Map details: dungeon and raid entrances on zone maps (35 places, Forever's new dungeons included), with the instance's level range in the tooltip; Blackrock Mountain and Ahn'Qiraj list the instances inside. Switchable ("Instance entrances").
- Zone crossings and flight masters updated to Leatrix Maps 1.60.35 (124 crossings now).

## 2.42.1
- Bank: the first bank bag slot not bought yet is red too (the bank itself was counted as a bought slot), and "how many are left" is right. The button says "Buy bank slot".

## 2.42.0
- Bank: shows the real 48 slots again. WoW Forever keeps its bank in the first bank tab; the old bank container still answers with 32 slots nobody can use and is now left out (it made 80).
- Bank: the row of bank bag slots is back – drop a bag in, click to take it out, slots not bought yet are red. Below it "Buy bank slot" with how many are left and what the next one costs; the click goes to Blizzard's own buy button, so the game asks with the price.

## 2.41.0
- Bank window is back (switched on): opens by itself at a banker, with Forever's bank tabs. Away from a banker the bank button in the bag window shows the bank as last seen, also of your other characters.
- Blizzard's bank window is no longer moved off screen but put into a frame scaled down to nothing: the bank stays open for the game, takes no room and no clicks, and comes back as normal when our window is switched off.
- Buying a bank tab: Blizzard's own buy button lies invisibly over ours, so the game asks with its price and no action is blocked.
- New: a small error log. Lua errors of the addon or of a bank window, and every "action blocked" message, are kept (last 25) in the saved variables, to find problems without copying error windows.

## 2.40.1
- Finished quests in the party chat: fixed – nothing was announced in WoW Forever, because the quest log was read past AllInOne's stand-ins for the old quest functions, and chat now goes through C_ChatInfo where the game has it.

## 2.40.0
- Finished quests in the party chat: kill and explore quests are now announced too, as soon as the last objective is done. "Only quests with items" leaves them out again.

## 2.39.0
- New (Quests): tell the group about finished quests. As soon as you have looted the last item a quest asks for (6/6), "Quest -> Completed" goes to the party chat – only while you are in a group. Kill and explore quests too if wanted; in a raid optionally the raid chat.

## 2.38.0
- Bags: a hunter's quiver or ammo pouch (and other special bags such as soul bags) is no longer shown in the middle of the bags but as its own block underneath, like the reagent bag. "Free" counts only the bags that take any item.

## 2.37.0
- New: Map details (Maps). On the continent map the zone under the mouse shows its level range, coloured like quests, and the fishing skill it needs. On zone maps, arrows mark the crossings into the next zone (click one to open that zone) and every flight master gets the taxi icon – only your own faction's if wanted. Level ranges and places as in Leatrix Maps by Leatrix.

## 2.36.0
- Mail: "Open all" now opens the mails from the top, the newest first, down to the oldest.

## 2.35.0
- Item tooltips: the item counts per character show first name and surname (once the character has logged in with this version or since the surname was noted).

## 2.34.0
- Auto accept: a hotkey switches accepting and turning in quests on and off, with a line in the chat. Set it on the page of the module (click the button, press the key; Esc removes it) or in the game's Key Bindings under AddOns.

## 2.33.0
- Auto accept: escort quests are no longer accepted for you – the escort starts at once, and in a group everyone should be ready first. They are recognised by their objectives (Escort …, Eskortiert …, Begleitet … sicher …); a chat line says so, and you accept it yourself. Switch: Quests → "Leave escort quests to me".

## 2.32.0
- Removed: the glow and notice for herbs and veins and the gathering map. The game only lets addons see a node about 10 yards away, which is too close to help. Game settings changed for them are put back, the saved places are deleted.
- Kept: quest items glitter (Display → "Quest items glitter").

## 2.31.0
- Sparkles: a notice with icon, name and skill colour shows in a fixed place on screen whenever a herb or vein is near (Alt + drag to move it), with a short sound (can be switched off). Herbs and veins are now found all around you, not only straight ahead ("Search all around"); reach up to 60 yards. The glow on the node itself stays, where the game gives it a nameplate.

## 2.30.2
- Sparkles: German vein names as the game uses them (Kupfervorkommen, Zinnvorkommen …), so skill and icon are right. The node's nameplate is also taken when the game announces it, so the glow sits on the node more often. `/aio sparkle` also lists the nameplates that came up.

## 2.30.1
- Sparkles: the glow now finds herbs and veins also when WoW Forever hands out no readable name (by the node's object ID) and finds the node's nameplate in more ways. Without a nameplate the glow with name and icon shows above your character. `/aio sparkle` now also tells what the module sees in front of you.

## 2.30.0
- New: Gathering map (Maps). Every herb, mining vein and treasure chest you gather is noted with its place and shown on the world map and the minimap (with the icon of what it gives; pointing at it tells the name and how often you found it). All your characters fill the same map. Kinds, maps and pin size can be switched in the options. `/aio gather` tells what is known in your zone, `/aio gather clear` forgets the zone.

## 2.29.0
- New: Sparkles (Display). Quest items glitter again – the game's own glitter, which its outline setting hides. The herb or mining vein in front of you gets a golden glow with the icon of what it gives and its name in the colour of the skill-up chance (red with the skill needed when yours is too low). Only for your own professions if wanted; reach adjustable. Names not on the list are learnt the first time you gather them. Every game setting changed for it is put back when you switch it off.

## 2.28.0
- WoW Forever: no own guild bank window any more – the guild bank is Blizzard's again. The tabs you look at are still noted for the guild bank line in tooltips (if switched on).

## 2.27.0
- Bags: mark items. Alt + left click puts a yellow frame around an item (for all characters, every stack of it), Alt + right click takes it away. Marked items are never sold as junk; the tooltip says it is marked.

## 2.26.0
- Item tooltips: how many of the item each of your characters holds in bags and bank (switched on). The guild bank can be added in the options ("Include the guild bank", off by default).

## 2.25.1
- Bank (WoW Forever): Blizzard's bank window opens again. After closing the bank it was moved off screen and made invisible, so the next visit showed nothing.

## 2.25.0
- Info bar: a right click on the experience segment resets XP per hour; the tooltip shows how long it has been measured.

## 2.24.2
- Bags (WoW Forever): the bag window opens again. Blizzard's bag frames are now kept shown but invisible off screen, so the game sees them as open and our window follows.

## 2.24.1
- Skip gossip: no error when WoW Forever hands out the NPC as a "secret" value.

## 2.24.0
- WoW Forever: Blizzard's bag functions are no longer replaced but only followed. Replacing them "tainted" Blizzard's interface, so the game blocked actions such as buying a bank tab or using some items from the bags.

## 2.23.0
- WoW Forever: no own bank window any more – the bank with its bank tabs is Blizzard's again. Bags and guild bank stay. What lies in the bank is still noted for item counts.

## 2.22.1
- Bank (WoW Forever): bank tabs are recognised (all nine). "Buy bank tab" brings Blizzard's own bank window up next to ours, because only Blizzard's button may buy a tab; it goes away again by itself once the tab is bought. No more blocked-action message.

## 2.22.0
- Bank: a row of the bank bag slots at the bottom of the bank window – drop a bag in, click to take it out; slots not bought yet are red. Next to it the button to buy the next slot (works with bank bag slots and with bank tabs). /aio info also lists which bank functions the client has.

## 2.21.0
- Travel routes: every WoW Forever boat and zeppelin, with the exact dock positions – Stormwind Harbor, the Menethil–Southshore–Auberdine round trip (one way), Steamwheedle Port–Powderfuse Port, Zephras Isle from Dalaran and Skywatcher Plateau, Feathermoon, and the classic routes.

## 2.20.2
- Travel routes: Feathermoon ferry, and the WoW Forever routes from Skywatcher Plateau and Dalaran to Valanaar. /aio map here prints your map and position.

## 2.20.1
- Travel routes: zones are found by name when the client numbers its maps differently; new command /aio map shows what the map module sees.

## 2.20.0
- New "Map" tab: travel routes. Every boat dock and zeppelin tower gets a pin on the world map; pointing at it tells where it goes. On continent and world maps a coloured line joins both ends (blue Alliance, red Horde, gold neutral). Only your own faction by default.

## 2.19.0
- Options: one search box at the top right that searches everything – every tab, every helper and the names and descriptions of all their settings. Hits are listed under their tab; Esc clears the search.

## 2.18.3
- Glow on new items: works again in WoW Forever. Uses the game's own list of new items, so everything you just got (looted, bought, traded, mailed) shines, except junk; pointing at it or closing the bags takes the glow away.

## 2.18.2
- Options: the separate "Minimap button" page is gone. The AllInOne button is always there and is collected with the other addons' buttons under "Addon buttons".

## 2.18.1
- Header symbols of the bag windows now sit on small dark slate buttons with a bevelled edge, like Blizzard's own sort button; the edge turns gold under the mouse and while active.

## 2.18.0
- Mail: saved contacts under your characters on the send page. Type a name (or leave it empty to take the one in the "To:" field) and press "+"; a click fills in the recipient, a right click removes the contact. Shared by all your characters.

## 2.17.0
- Bag, bank and guild bank windows: new header symbols (sort, options, bank, keyring, character) as plain pale-gold line icons that glow under the mouse and while active.

## 2.16.0
- Bags: a bank button in the header opens the bank of the same character (live at a banker, otherwise as last seen); it stays lit while the bank is open.

## 2.15.0
- Missing buffs: gathering tracking. Find Minerals, Find Herbs and Find Fish show up while the search of a profession you have is switched off (Find Treasure for dwarves can be switched on). Click to switch it on.

## 2.14.2
- New logo: the AllInOne crest (bag, gold, quest scroll and cogwheel) in the addon list, the options window and on the minimap button.

## 2.14.1
- Releases now carry a release.json that marks them for WoW Forever (for WowUp Hub).

## 2.14.0
- First public release on GitHub / WowUp Hub.
- Reagent bag (WoW Forever): shown as its own block under the bags, with its free slots in the footer; sorted on its own.
- Bank: bank bag slots now start after the reagent bag slot, as WoW Forever counts them.
- Mail helper: the characters list fills in the whole "first last" name.
- Bags, bank and guild bank windows are switched on by default.
- Missing buffs: hold Alt to drag the whole row.
- Danger alarm (formerly "GTFO"): own detection without a spell list, own alarm sounds.
- Fixes for WoW Forever's "secret" values in tooltips and chat, for the minimap button collector and for the druid buff reminder (Omen of Clarity is passive now).
- A right click on an empty part of a window no longer opens the options.
