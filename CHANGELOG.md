# Changelog

## 0.6.1 (beta, in Arbeit)

- **Fixes before the test session (automation):** AutoQuest no longer accepts PvP-flagging quests without
  Blizzard's confirmation and acknowledges auto-accept quests the way Blizzard's button does. Durability also warns
  when a single item is badly worn (one broken weapon used to hide behind a ~90% average). Restock buys whole vendor
  bundles. Clickable chat URLs no longer open two copy boxes when another chat add-on handles "url" links.
- **Fixes (map & navigation):** the Waypoint arrow's map-pin fallback now accounts for non-square zone maps and
  no longer follows a stale navigation position; distance also shows on the way to an intermediate stop in cities.
  World map size/opacity/position is undone after combat when the module is switched off in combat. Map markers on
  other maps no longer stay hidden when map data was not ready at login; `/fbr way` does nothing while MapMarkers is off.
- **Fixes (group finder):** the role filter no longer hides every raid listing, and a failed search no longer leaves
  the window stuck on "Searching…".
- **Fix (AltStock):** currency attachments in the mailbox no longer show up as "Mail" stock on an unrelated item.
- **Fix (XPView):** XP from a quest that crosses a level boundary is counted in full (it was mostly lost).
- **Bug report** (`/fbr report`, button on the main settings page): one text to copy into an issue – versions,
  enabled modules, other add-ons and ForeverButRetail's recent errors, without character name, realm or paths.
  Errors are kept across /reload (repeats counted, with the module they came from; BugGrabber's finds included),
  `/fbr list` shows the error count per module, and one chat line per session points to the report (can be turned off).
  Module tooltips in the settings show their error count; the report window has a button to switch off a failing
  module. Optional **error brake** (off by default): a module with 50 errors in one session switches itself off
  until /reload.
- An error in one of ForeverButRetail's hooks no longer breaks the Blizzard window it hooks into. Errors in timers and
  frame updates are logged too; a frame update that fails stops instead of repeating the error every frame.
- New extension **Statistics**: a Retail-style statistics window (`/fbr stats`) counting gold from quests,
  gold looted, vendor spending, quests completed, zones visited, flights, deaths, enemies slain, levels,
  biggest hit, honorable kills and items looted – per character and account-wide. Counts from install
  (Forever has no achievement statistics for camelot). Combat-log counting can be switched off.
- FlightTimer: unflown routes now count down too (estimate from the route length × your learned speed,
  shown with "~"), instead of counting up.
- Fixed green/black Retail art: profession recipe quality border and the filter/dropdown buttons
  (auction house, professions) keep Forever's own art (the files differ from Retail's).

- Minimap: with SexyMap, BasicMinimap or ElvUI loaded, the minimap header buttons are no longer moved into the
  Retail arrangement (the Retail art already stepped back, the arrangement did not).
- README: new table "Works with other UI add-ons" – which parts step back for ElvUI, Bartender, Bagnon, TipTac & co.
- Flight timer: the flight time now also shows in the tooltip of Retail's flight map (not only the classic one).
- Item level: the average in the character frame kept its old value after switching the extension off and on – fixed.
- Own add-on icon in the add-on list (gold-to-blue infinity loop) and a project banner in the README.
- **Reset settings**: a button at the end of every module page, **Reset all settings** on the main page and
  `/fbr reset <module|all>` (second click / second command to confirm). Only settings are reset – gathering spots,
  flight times, journal finds and the setup wizard's choices are kept.
- **`/fbr help`** lists every command of the loaded modules with a description (also after a mistyped command);
  the main settings page has buttons for the setup wizard and the command list.
- Every option now has a help text; wording unified in English and German (e.g. "settings", "Retail look").
- "Reset comfort settings" is now called "Restore previous game settings" (it brings back your own values).

## 0.6.0 (beta)

- Renamed from ForeverComfort to **ForeverButRetail** (folders `ForeverButRetail`, `ForeverButRetail_*`; chat command `/fbr`, `/comfy` still works).
  Updating from ForeverComfort: delete the old `ForeverComfort*` folders; settings start fresh unless copied over.
- Retail art for Blizzard windows (character, merchant, quest, mail, trainer, professions …), average item level in the character frame.
- XP bar text with percent ("XP: 11,737 / 34,000 (34%)"), Retail frame for XP and reputation bar.
- Gather: skill range of the zone on the world map (ores, herbs, fishing) for your professions.
- Less CPU: shared event dispatcher fast path, minimap pins only update when something moved.

## 0.5.0 (beta)

- New extension **Merchant**: auto repair (guild bank first), sell grey items, fast auto loot – each switchable.
- Journal: the **9 new Forever dungeons** (levels, zones, bosses and tips where known, Retail artwork),
  new **Quests** tab with keys/attunements and dungeon quests, prequest chains and progress (quest IDs checked
  against the server; unknown ones are hidden).
- Talents: paths for **Mage** and **Warlock** (point split from common Forever leveling guides).
- Respect other UI add-ons (ElvUI, Bartender, Bagnon, SexyMap, TipTac …): parts they take over stay untouched.
- Fixes: quest icons after scrolling, blocked-action logging for extensions.

## 0.4.0 (first public test version)

- Base: Retail look for action bars, unit frames, cast bar, minimap and bags; settings in Blizzard's
  options (Esc → Options → AddOns → ForeverButRetail).
- First-start setup: Retail Edit Mode layout and comfort settings only with your OK, undo in the options.
- Quest trackers (e.g. Questie) are kept clear of the right action bars.
- Extensions: Journal (dungeons, bosses, loot, tips, entrances, boss tooltips), Talents (paths and own plan),
  Trainer, LevelUp, Gather, Quests, Tooltips, ItemLevel, FlightTimer.
