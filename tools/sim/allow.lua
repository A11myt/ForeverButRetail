-- Expected simulator warnings: globals/API the add-ons only probe defensively (if X then ... end).
-- Key = the global or "C_Namespace.Function" from the warning; value = why it is fine.
-- Keep this list short: a new entry needs a reason, otherwise fix the code.
return {
    Questie_BaseFrame = "TrackerAvoid: optional foreign add-on (Questie), only hooked when present",
    StableFrame = "Windows: Retail stable window, missing in Forever (Standard-only Blizzard_StableUI)",
    EJ_GetInstanceByIndex = "SelfTest: probes whether Forever has Encounter Journal data (AGENTS.md: it has not)",
    EJ_GetNumTiers = "SelfTest: Encounter Journal probe",
    EJ_GetCurrentTier = "SelfTest: Encounter Journal probe",
    EJ_SelectTier = "SelfTest: Encounter Journal probe",
    GetLootSourceInfo = "Journal: TODO(verify) probe of a Retail API, guarded with if GetLootSourceInfo",
    -- C functions without API documentation that Forever's own Blizzard UI calls (so they exist); all guarded.
    ["C_LFGList.GetAvailableCategories"] = "LFG/SelfTest: called by Blizzard_GroupFinder_VanillaStyle (loads for camelot)",
    ["C_LFGList.GetAvailableActivities"] = "LFG: called by Blizzard_GroupFinder_VanillaStyle (loads for camelot)",
    ["C_LFGList.RequestAvailableActivities"] = "LFG: called by Blizzard_GroupFinder_VanillaStyle (loads for camelot)",
    ["C_LFGList.GetSearchResultMemberCounts"] = "LFG: called by Blizzard_GroupFinder_VanillaStyle (loads for camelot)",
    ["C_TradeSkillUI.GetFilteredRecipeIDs"] = "MasterCraft: called by Blizzard_ProfessionsTemplates",
    -- TODO(verify) probes: only Retail code (Mainline) or GlobalStrings know them; guarded.
    ["C_LFGList.GetAvailableLanguageSearchFilter"] = "LFG: Mainline LFGList only, guarded (empty list without it)",
    INSTANCE_RESET_SUCCESS = "InstanceLimit: GlobalStrings text (not in wow-ui-source), guarded with if",
    IsSpellKnown = "SkillPlan: deprecation fallback, only after C_SpellBook.IsSpellKnown, guarded",
    IsPlayerSpell = "SkillPlan: deprecation fallback, guarded",
    BugGrabber = "Diagnostics/Report: optional foreign add-on (BugGrabber), its error DB is only read when present",
}
