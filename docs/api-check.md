# API-Check – WoW Forever

Stand: 2026-11-07

## Quelle

- `blizzard-ui/` = flacher Klon von `github.com/Gethe/wow-ui-source`, Branch **`forever`**
  (zuletzt aktualisiert 2026-11-22, `version.txt` = **1.60.1.71037**; frühere Checks gegen 1.60.1.70862).
- Das entspricht exakt der installierten Version (`World of Warcraft\.build.info`, Produkt `wowf`).
- Aktualisieren: `git -C blizzard-ui pull`. Alternativ der eigene Export per `-console` → `exportInterfaceFiles code`.
- Pfade unten sind relativ zu `blizzard-ui/Interface/AddOns/`. `APIDoc/` steht für `Blizzard_APIDocumentationGenerated/`.

## Spieltyp „camelot“ (wichtig für alle Module)

Forever lädt Blizzard-Dateien als Spieltyp **`camelot`**. Gefunden wurde das über die `AllowLoadGameType`-Tags in den TOCs:

- `camelot` gehört zur **mainline-Familie**. Beispiel: `Blizzard_AchievementUI` ist `mainline, …` getaggt und hat einen eigenen `Camelot/`-Ordner. `[Family]` = `Mainline`, `[Game]` = `Camelot`.
- `camelot` ist **weder `standard`** (das ist Retail) **noch `classic`**. Beleg: Header wie `standard, camelot` und `classic, camelot` nennen camelot jeweils separat.
- Folge: Ist eine Blizzard-Datei nur mit `standard` getaggt, wird sie in Forever **nicht** geladen.

## Tabelle

| API/Event | vorhanden | Fundstelle | Notiz |
|---|---|---|---|
| **TOC** `## Interface: 16001` | ja | `version.txt` 1.60.1; 49 installierte Forever-Addons | Version 1.60.1 → `16001`. |
| TOC-Suffix `_Camelot.toc` | ja (Indiz) | Spieltyp `camelot` in den TOCs; 22 installierte Addons haben `_Camelot.toc` | Passt zum Spieltyp-Namen. Die Basis-`ComfyUI.toc` reicht aber, weil wir nur einen Client bedienen. |
| TOC-Suffix `_Forever.toc` | unklar | nur Questie | Nicht nötig. |
| `PLAYER_LEVEL_UP` | ja | `APIDoc/UnitDocumentation.lua:3830` | Argumente: `level, healthDelta, powerDelta, numNewTalents, numNewPvpTalentSlots, strengthDelta, agilityDelta, staminaDelta, intellectDelta, spiritDelta`. **Spirit ist dabei** (anders als Retail). Kein Snapshot nötig. |
| `C_QuestLog.GetNextWaypoint` | ja | `APIDoc/QuestLogDocumentation.lua:251` | `(questID) → mapID, x, y`. |
| `C_QuestLog.GetNextWaypointForMap` / `GetNextWaypointText` | ja | `QuestLogDocumentation.lua:269/287`; genutzt in `Blizzard_ObjectiveTracker/Blizzard_QuestObjectiveTracker.lua:335`, `Blizzard_SharedMapDataProviders/QuestDataProvider.lua:147` | Blizzard nutzt die Wegpunkte selbst im Tracker und auf der Karte. |
| `C_QuestLog.GetQuestsOnMap` | ja | `QuestLogDocumentation.lua:579` | Quest-POIs auf der Karte. |
| `C_QuestLog.GetZoneStoryInfo` | ja | `QuestLogDocumentation.lua:693` | Ob Forever dafür Daten liefert, ist ungeprüft. Nur defensiv nutzen. |
| `C_TaskQuest`, `C_SuperTrack`, `C_Navigation` | ja | `QuestTaskInfoDocumentation.lua`, `SuperTrackManagerDocumentation.lua`, `InGameNavigationDocumentation.lua` | `C_SuperTrack.GetNextWaypointForMap` ist veraltet → `C_Navigation` (`Blizzard_Deprecated/Mainline/Deprecated_12_1_0.lua:8`). |
| `C_EncounterJournal` | ja (API) | `APIDoc/EncounterJournalDocumentation.lua` | u.a. `GetLootInfoByIndex`, `GetEncountersOnMap`, `GetInstanceForGameMap`, `GetDungeonEntrancesForMap`, `InstanceHasLoot`. |
| `EJ_*` (global) | ja (genutzt) | `Blizzard_EncounterJournal/Mainline/*` | `EJ_GetInstanceByIndex`, `EJ_SelectInstance`, `EJ_GetEncounterInfoByIndex`, `EJ_GetNumLoot`, `EJ_SelectTier` usw. |
| Blizzard-Encounter-Journal-UI | **nein** | `Blizzard_EncounterJournal/Blizzard_EncounterJournal.toc`: `AllowLoadGameType: standard, classic` | **Wird in Forever nicht geladen.** Die C-APIs existieren evtl. trotzdem, ihre Daten sind aber fraglich → ingame testen. |
| `C_EditMode` | ja | `APIDoc/EditModeManagerDocumentation.lua` | `ConvertLayoutInfoToString`, `ConvertStringToLayoutInfo`, `GetLayouts`, `GetAccountSettings`, `SaveLayouts`, `SetActiveLayout`, `SetAccountSetting`, `IsValidLayoutName`, `OnLayoutAdded/Deleted`, `OnEditModeExit`. |
| `C_EditMode`-Schutz | teilweise | dieselbe Datei, alle Funktionen | Alle tragen `SecretArguments = "AllowedWhenUntainted"`, eine echte Protected-Markierung gibt es nicht. `SaveLayouts`/`SetActiveLayout` aus Addon-Code tainten aber die Edit-Mode-Pipeline → wie geplant nur einen String anzeigen. |
| `C_CooldownViewer` | ja | `APIDoc/CooldownViewerDocumentation.lua` | `GetCooldownViewerCategorySet`, `GetCooldownViewerCooldownInfo`, `IsCooldownViewerAvailable`, `GetLayoutData`/`SetLayoutData`, `GetValidAlertTypes`, `GetGroupBuffItems`. Events `COOLDOWN_VIEWER_DATA_LOADED`, `COOLDOWN_VIEWER_SPELL_OVERRIDE_UPDATED`. |
| Cooldown-Manager-Frames | ja | `Blizzard_CooldownViewer` (TOC: `standard, camelot`) | `EssentialCooldownViewer`, `UtilityCooldownViewer`, `BuffIconCooldownViewer`, `BuffBarCooldownViewer`. |
| Atlas `UI-HUD-ActionBar-*` | ja | `Blizzard_ActionBar/Mainline/ActionButtonTemplate.xml` u.a. | `-IconFrame`, `-IconFrame-Down`, `-IconFrame-Mouseover`, `-IconFrame-Flash`, `-IconFrame-Border`, `-IconFrame-Mask`, `-IconFrame-Background`, `-IconFrame-AddRow(-Down)`, `ui-hud-actionbar-iconframe-slot`, `-Frame`, `-LoC`, `-GCD-Flipbook`, `-Proc-*-Flipbook`, `-Cast(ing)-*`, `-Channel-*`, `-Interrupt*`, `-Target*`; Endkappen `ui-hud-actionbar-gryphon-left/right` (`Camelot/MainMenuBarEndCaps.xml`). |
| **Standard-Optik der Buttons** | **schon Retail** | `Blizzard_ActionBar.toc`: `[Family]\ActionButtonTemplate.xml` → Mainline | Forever nutzt bereits das Retail-Button-Template. Camelot-Overrides sind winzig (`Camelot/*.lua`, 120 Zeilen insgesamt). |
| Button-Namen | ja | `Blizzard_ActionBar/Shared/ActionBar.lua:20-31` | `ActionButton1-12`, `MultiBarBottomLeftButton1-12`, `MultiBarBottomRightButton1-12`, `MultiBarRightButton1-12`, `MultiBarLeftButton1-12`, **`MultiBar5Button1-12`, `MultiBar6Button1-12`, `MultiBar7Button1-12`**, `StanceButton1-10`, `PetActionButton1-10`, `PossessButton1-2`. Name = `<BarName>.."Button"..i`. |
| Totem-Leiste | ja | `Shared/MultiCastActionBarFrame.*` (`camelot, wrath, cata`) | Klassisches Schamanen-Feature ist aktiv. |
| `C_TradeSkillUI` (moderne Berufe-API) | ja | `APIDoc/TradeSkillUIDocumentation.lua` | `GetFilteredRecipeIDs`, `GetRecipeInfo(:639)`, `GetRecipeSchematic(:753)`, `GetCraftableCount(:172)`, `CraftRecipe(:76)`. Reagenzien über `schematic.reagentSlotSchematics[].{reagentType, quantityRequired, reagents[].itemID}` (`Blizzard_FrameXMLUtil/ProfessionsUtil.lua:50,111,121`). (MasterCraft) |
| Berufe-Events | ja | `APIDoc/TradeSkillUIDocumentation.lua` | `TRADE_SKILL_SHOW/CLOSE/LIST_UPDATE`, `TRADE_SKILL_ITEM_CRAFTED_RESULT(:1353)`, `UPDATE_TRADESKILL_CAST_STOPPED(isScrapping, :1391)`, `NEW_RECIPE_LEARNED`. |
| Enum `CraftingReagentType.Basic` = 1 | ja | `APIDoc/ProfessionConstantsDocumentation.lua:203` | Pflicht-Reagenzien-Slot (Modifying = 0). |
| Blizzard-Berufe-UI (`ProfessionsFrame`) | **ja (camelot)** | `Blizzard_Professions/Blizzard_Professions.toc`: Dateien mit `[AllowLoadGameType camelot]`; `Blizzard_Professions/Camelot/Blizzard_ProfessionsFrame.xml:10` | Anders als das Encounter Journal **lädt** die moderne Berufe-UI. Altes Classic-`TradeSkillFrame`/`GetTradeSkillInfo`/`DoTradeSkill` existiert **nicht**. (MasterCraft) |
| `C_Item.GetItemCount(itemInfo, includeBank, …)` | ja | `APIDoc/ItemDocumentation.lua:451` | Item-/Reagenzien-Bestand; Bank nur, wenn diese Sitzung schon geöffnet. |
| `C_Item.GetItemStats(itemLink)` | ja | `APIDoc/ItemDocumentation.lua:1004` | Stat-Tabelle eines Items → Basis für Stat-Gewicht-Scoring (BiS/Upgrade-Advisor, geplant). |

## Für Core verifiziert

| API/Event | Fundstelle |
|---|---|
| `ADDON_LOADED (addOnName, containsBindings)` | `APIDoc/AddOnsDocumentation.lua:391` |
| `PLAYER_LOGIN`, `PLAYER_ENTERING_WORLD (isInitialLogin, isReloadingUi)` | `APIDoc/SystemDocumentation.lua:136/153` |
| `PLAYER_REGEN_ENABLED` | `APIDoc/UnitDocumentation.lua:3893` |
| `InCombatLockdown` | `APIDoc/RestrictedActionsDocumentation.lua` |
| `C_Texture.GetAtlasInfo` | `APIDoc/TextureUtilsDocumentation.lua` |
| `Settings.RegisterCanvasLayoutCategory`, `RegisterVerticalLayoutCategory`, `RegisterAddOnCategory`, `OpenToCategory` | `Blizzard_Settings_Shared/Blizzard_Settings.lua:134-162` (TOC ohne Spieltyp-Einschränkung) |

## Offen (nur ingame prüfbar)

- Liefern `EJ_*` / `C_EncounterJournal` in Forever Daten, obwohl die UI fehlt? Test: `/dump EJ_GetNumTiers()`, `/dump EJ_GetInstanceByIndex(1, false)`.
- Liefert `C_QuestLog.GetNextWaypoint` für Classic-Quests echte Werte? Test: `/dump C_QuestLog.GetNextWaypoint(<questID>)`.
- `C_CooldownViewer.IsCooldownViewerAvailable()` → `/dump`.

## Bearbeitungsmodus & Classic-Optik (Nachtrag)

| Thema | Fundstelle | Notiz |
|---|---|---|
| Option „Leistengrafik ausblenden“ (`Enum.EditModeActionBarSetting.HideBarArt`) | `Blizzard_EditMode/Shared/EditModeSettingDisplayInfo.lua:114`, `EditModeSystemTemplates.lua:1112` | Blendet `MainActionBar.BorderArt` (Atlas `UI-HUD-ActionBar-Frame`) aus. In Camelot nicht gesperrt. |
| Greifen = eigenes Element im Bearbeitungsmodus (`Enum.EditModeSystem.MainActionBarEndCap`, Einstellung `Hidden`) | `EditModeSettingDisplayInfo.lua:1477`, `Blizzard_ActionBar/Camelot/MainMenuBarEndCaps.*` | Links und rechts getrennt ausblendbar und verschiebbar. |
| Vorlagen „Modern“ / „Klassisch“ | `Blizzard_EditMode/Shared/EditModePresetLayoutsManager.lua:8/18`, `Mainline/EditModePresetLayouts.lua:18/1042` | Beide Vorlagen sind definiert. |
| Standardpositionen in Camelot | `Blizzard_EditMode/Camelot/EditModePresetLayoutConstants.lua` | Hauptleiste hängt links am Mikromenü (Classic-Anordnung). Globale Blizzard-Werte, **nicht verändern**. |
| Atlas-Inhalt | – | Die Atlas-Namen sind wie in Retail, die Grafik dahinter wirkt in Forever klassisch (siehe Screenshot vom 2026-11-07). Neu setzen allein bringt daher keinen Retail-Look. |

## Ingame bestätigt (Selbsttest / Dumps, 2026-11-07)

| Thema | Ergebnis | Folge |
|---|---|---|
| Encounter Journal | `EJ_GetNumTiers()` = 0, keine Dungeons | Journal mit eigenen Daten + selbst gelernter Beute |
| Quest-Wegpunkte | `C_QuestLog.GetNextWaypoint` = nil für alle Quests | Kein Wegpunkt-Pfeil; Quest-Helfer ohne Wegpunkte |
| Cooldown-Manager | `C_CooldownViewer.IsCooldownViewerAvailable()` = true | Viewer per Layout positioniert |
| `C_SpellBook.GetCurrentLevelSpells(level)` | nur Stufe 1 liefert Daten | Neue Zauber nicht vorab abfragbar; Lehrer-Liste als Quelle |
| Spezialisierung | **1 Spec pro Klasse** (Paladin 1486); Heilig/Schutz/Vergeltung = Talent-Gruppen eines `C_Traits`-Baums (Paladin-Baum 1100, Gruppen 11486/11541/11559) | Spec = Baum mit den meisten Punkten |
| Talentbaum | **neu gestaltet**, nicht Classic 1.12: andere Talente, andere IDs, 7 Stufen | Talentdaten nur aus dem Ingame-Dump (`treeDump`) pflegen |
| Retail-Grafik | Retail-HUD-Dateien im Client vorhanden; Forever biegt Atlas-Namen um, teils auf eigene, teils auf umgemalte Dateien | `Data/RetailAtlas.lua` aus Retail-Client; Balken, Flipbooks, Eck-Ornament ausgenommen |
| Bearbeitungsmodus | Vorlage „Modern“ nutzt Camelot-Konstanten (= Classic-Anordnung) | Eigene Retail-Anker im automatischen Layout |

## Optionsfenster (verifiziert 2026-11-07)

| API/Template | Fundstelle | Notiz |
|---|---|---|
| `Settings.RegisterCanvasLayoutCategory(frame, name)`, `RegisterAddOnCategory` | `Blizzard_Settings_Shared/Blizzard_Settings.lua:134/162`, Leitfaden `Blizzard_ImplementationReadme.lua:11` | Kleine Canvas-Seite mit Button |
| `SettingsPanel:Close(skipTransition)` | `Blizzard_Settings_Shared/Blizzard_SettingsPanel.lua:256`, genutzt in `Blizzard_DamageMeter/DamageMeterSessionWindow.lua:476` | Nur außerhalb des Kampfes aufgerufen |
| `NineSlicePanelTemplate` + Layout `ButtonFrameTemplateNoPortrait` | `Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.xml:381`, `Mainline/NineSliceLayouts.lua:43` (Camelot-Overrides in `Camelot/NineSliceLayoutOverrides.lua`) | Wie im Journal |
| `UIPanelCloseButtonNoScripts` | `SharedUIPanelTemplates.xml:134` | Keine `$parent`-Namen |
| `UIPanelButtonTemplate` | `SecureUIPanelTemplates.xml` | **Nicht genutzt**: Kind `name="$parentText"` |
| `WowStyle1DropdownTemplate`, `SetupMenu`, `GenerateMenu`, `rootDescription:CreateRadio` | `Blizzard_Menu/Mainline/MenuTemplates.xml:3`, `Blizzard_Menu/DropdownButton.lua:237/255`, genutzt in `Blizzard_AddOnList/AddonList.lua:645` | Menü-Strata `FULLSCREEN_DIALOG` (`Menu.lua:2248`) liegt über unserem `DIALOG`-Fenster |
| Slider: `SetMinMaxValues`, `SetValueStep`, `SetObeyStepOnDrag`, `SetOrientation`, `SetThumbTexture` | `APIDoc/SimpleSliderAPIDocumentation.lua` | |
| `SetClipsChildren` | `APIDoc/SimpleFrameAPIDocumentation.lua:1218` | Scrollbereich ohne ScrollFrame |
| `SetPropagateKeyboardInput` | `APIDoc/SimpleFrameAPIDocumentation.lua:1426` (`HasRestrictions`) | Nur außerhalb des Kampfes |
| `EnableKeyboard` | `APIDoc/SimpleFrameAPIDocumentation.lua:247` (`IsProtectedFunction`) | Eigener, ungeschützter Frame; trotzdem nur außerhalb des Kampfes |
| `Texture:SetMask` | `APIDoc/SimpleTextureBaseAPIDocumentation.lua:461`; Maske `Interface\CharacterFrame\TempPortraitAlphaMask` (`Blizzard_ArtifactUI/Blizzard_ArtifactPerks.lua:1360`) | Runde Schalter/Punkte |
| `C_AddOns.DoesAddOnExist`, `IsAddOnLoaded`, `GetAddOnMetadata` | `APIDoc/AddOnsDocumentation.lua:32/322/165` | Übersicht |
| `GetCursorPosition` | `APIDoc/InputDocumentation.lua:30` | Minimap-Button ziehen, Scroll-Daumen |
| `SOUNDKIT.IG_MAINMENU_OPEN/CLOSE`, `IG_MAINMENU_OPTION_CHECKBOX_ON/OFF` | `Blizzard_SharedXML/Mainline/SoundKitConstants.lua:42/43/48/49` | |
| Atlanten `Options_List_Active`, `Options_List_Hover` | `Blizzard_Settings_Shared/Blizzard_CategoryList.lua:49/63` | Mit `C_Texture.GetAtlasInfo` geprüft, sonst Farbe |
| Atlas `GM-icon-settings` | `Blizzard_CompactRaidFrames/Mainline/Blizzard_CompactRaidFrameManager.xml:269` | Minimap-Icon, Rückfall `Interface\Icons\INV_Misc_Wrench_01` |

## Minimap & Taschen (verifiziert 2026-11-07)

| Thema | Fundstelle | Notiz |
|---|---|---|
| Minimap = Mainline-XML + Camelot-Vorlagen | `Blizzard_Minimap/Blizzard_Minimap.toc`, `Mainline/Minimap.xml`, `Camelot/*.xml` | Kopfleiste, Verfolgung, Kalender, Post, Addon-Knopf aus Camelot-Vorlagen mit Forever-Atlanten (`ui-hud-minimap-header-button`, `-tracking-button`, `-calendar-button`, `-mail-icon`, `-addon-indicator`); Retail: `ui-hud-minimap-tracking-up`, `ui-hud-calendar-%d-up`, `ui-hud-minimap-mail-up`, `ui-hud-minimap-button`, Kopfleiste als Nine-Slice `ui-hud-minimap-button` (`Mainline/MinimapZoneTextButton.xml`) |
| Camelot setzt Atlanten bei jedem Hover neu | `Camelot/MinimapTrackingButton.lua`, `GameTimeFrame.lua`, `AddonCompartment.lua`, `MinimapZoneTextButton.lua` (`OnButtonStateChanged`) | Tausch per `hooksecurefunc(texture, "SetAtlas")` |
| Layout-Funktionen | `Camelot/Minimap.lua:31` `UpdateMinimapConfig`, `:68` `SetHeaderUnderneath`; `Mainline/Minimap.lua:490` `MiniMapIndicatorFrame_UpdatePosition`; Edit Mode `EditModeSystemTemplates.lua:1795` | Nur per `hooksecurefunc`; `MinimapCluster` selbst wird nie bewegt |
| `GameTimeFrame.calendarDay` | `Mainline/GameTime.lua:156` | Tagesdatum für den Retail-Kalender-Atlas |
| `NineSliceUtil.ApplyUniqueCornersLayout` | `Blizzard_SharedXML/NineSlice.lua:152`, Layout `Mainline/NineSliceLayouts.lua:399` | Setzt nur Teile, die `C_Texture.GetAtlasInfo` kennt |
| Taschenfenster | `Blizzard_UIPanels_Game/Mainline/ContainerFrame.xml:298-313` (`ContainerFrame1..`, `ContainerFrameCombinedBags`), `NUM_CONTAINER_FRAMES` (`ContainerFrame.lua:8`), `UpdateFrameSize`/`UpdateItemLayout` (`:977/:1080`) | Camelot ändert nur Porträt-Maske (`Camelot/ContainerFrame.lua`) |
| Forever-Eck-Versätze + Eck-Zuschnitt | `Blizzard_SharedXML/Camelot/NineSliceLayoutOverrides.lua`, `NineSlice.lua:263` `UpdateCornerCropping` | Mit Retail-Teilen werden die Mainline-Versätze von `HeldBagLayout` (`NineSliceLayouts.lua:361`) gebraucht |
| Lücke im Retail-Dump | `tools/RetailAtlasDump/.../Names.lua` | Laufzeit-Namen (Nine-Slice-Kits, Metallrahmen, `bags-icon-*`, Kalendertage) fehlten → `ExtraNames.lua` |
