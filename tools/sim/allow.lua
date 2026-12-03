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
}
