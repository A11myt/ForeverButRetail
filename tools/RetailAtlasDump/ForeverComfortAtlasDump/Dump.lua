local addonName, ns = ...

-- Runs once on login in the Retail client and stores C_Texture.GetAtlasInfo for every name.
-- The data is written to WTF\Account\<account>\SavedVariables\ForeverComfortAtlasDump.lua on logout or /reload.
local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function()
    local version, build = GetBuildInfo()
    local atlases, found, missing = {}, 0, 0
    for _, name in ipairs(ns.atlasNames) do
        local info = C_Texture.GetAtlasInfo(name)
        if info and info.file then
            found = found + 1
            atlases[name] = {
                file = info.file,
                width = info.width,
                height = info.height,
                left = info.leftTexCoord,
                right = info.rightTexCoord,
                top = info.topTexCoord,
                bottom = info.bottomTexCoord,
                tilesH = info.tilesHorizontally,
                tilesV = info.tilesVertically,
            }
        else
            missing = missing + 1
        end
    end
    ForeverComfortAtlasDumpDB = { client = version, build = build, atlases = atlases }
    print(("|cff66ccffForeverComfort Atlas Dump|r: %d atlases saved, %d not found. Type /reload (or log out) to write the file."):format(found, missing))
end)
