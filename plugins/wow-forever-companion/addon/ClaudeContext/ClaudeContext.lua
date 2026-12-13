-- Claude Context: snapshot of this character for Claude to read.
-- Data is written to WTF/.../SavedVariables/ClaudeContext.lua on /reload or logout.
local ADDON = ...
local f = CreateFrame("Frame")

local function safe(fn, ...)
  local ok, a, b, c, d, e, g, h, i = pcall(fn, ...)
  if ok then return a, b, c, d, e, g, h, i end
end

local function questLog()
  local out = {}
  local n = safe(GetNumQuestLogEntries) or 0
  local header = nil
  local sel = safe(GetQuestLogSelection)
  for i = 1, n do
    local title, level, suggestedGroup, isHeader, _, isComplete, _, questID = safe(GetQuestLogTitle, i)
    if title then
      if isHeader then
        header = title
      else
        local q = { title = title, level = level, id = questID, zone = header,
                    complete = (isComplete == 1) and true or (isComplete == -1 and "failed") or false,
                    group = suggestedGroup, objectives = {} }
        safe(SelectQuestLogEntry, i)
        local no = safe(GetNumQuestLeaderBoards, i) or 0
        for j = 1, no do
          local text, otype, finished = safe(GetQuestLogLeaderBoard, j, i)
          if text then table.insert(q.objectives, { text = text, type = otype, done = finished and true or false }) end
        end
        table.insert(out, q)
      end
    end
  end
  if sel then safe(SelectQuestLogEntry, sel) end
  return out
end

local function completed()
  local ids = {}
  if C_QuestLog and C_QuestLog.GetAllCompletedQuestIDs then
    local t = safe(C_QuestLog.GetAllCompletedQuestIDs)
    if t then for _, id in ipairs(t) do table.insert(ids, id) end end
  elseif GetQuestsCompleted then
    local t = {}
    safe(GetQuestsCompleted, t)
    for id in pairs(t) do table.insert(ids, id) end
  end
  table.sort(ids)
  return ids
end

local function skills()
  local out = {}
  local n = safe(GetNumSkillLines) or 0
  local header
  for i = 1, n do
    local name, isHeader, _, rank, _, _, maxRank = safe(GetSkillLineInfo, i)
    if name then
      if isHeader then header = name
      elseif header ~= "Languages" then
        table.insert(out, { name = name, group = header, rank = rank, max = maxRank })
      end
    end
  end
  return out
end

local function position()
  if not (C_Map and C_Map.GetBestMapForUnit) then return nil end
  local map = safe(C_Map.GetBestMapForUnit, "player")
  if not map then return nil end
  local pos = safe(C_Map.GetPlayerMapPosition, map, "player")
  local info = safe(C_Map.GetMapInfo, map)
  local x, y
  if pos and pos.GetXY then x, y = pos:GetXY() end
  return { mapID = map, map = info and info.name, x = x and math.floor(x * 1000) / 10, y = y and math.floor(y * 1000) / 10 }
end

local function snapshot(reason)
  local _, class = UnitClass("player")
  ClaudeContextDB = {
    version = 1,
    addonVersion = safe(C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata, ADDON, "Version"),
    gameVersion = safe(GetBuildInfo),
    interface = select(4, safe(GetBuildInfo)),
    savedAt = date("%Y-%m-%d %H:%M:%S"),
    reason = reason,
    name = UnitName("player"),
    realm = GetRealmName(),
    race = UnitRace("player"),
    class = class,
    level = UnitLevel("player"),
    xp = UnitXP("player"), xpMax = UnitXPMax("player"), rested = GetXPExhaustion() or 0,
    money = GetMoney(),
    zone = GetRealZoneText(), subzone = GetSubZoneText(),
    position = position(),
    bindLocation = safe(GetBindLocation),
    quests = questLog(),
    completedQuestIDs = completed(),
    skills = skills(),
  }
end

local pending = false
local function later(reason)
  if pending then return end
  pending = true
  C_Timer.After(2, function() pending = false; snapshot(reason) end)
end

f:RegisterEvent("PLAYER_ENTERING_WORLD")
f:RegisterEvent("QUEST_LOG_UPDATE")
f:RegisterEvent("QUEST_TURNED_IN")
f:RegisterEvent("PLAYER_LEVEL_UP")
f:RegisterEvent("SKILL_LINES_CHANGED")
f:RegisterEvent("PLAYER_LOGOUT")
f:SetScript("OnEvent", function(_, event)
  if event == "PLAYER_LOGOUT" then snapshot("logout") else later(event) end
end)

SLASH_CLAUDECONTEXT1 = "/claude"
SLASH_CLAUDECONTEXT2 = "/cc"
SlashCmdList.CLAUDECONTEXT = function()
  snapshot("manual")
  local db = ClaudeContextDB
  print(string.format("|cff4fd39aClaude Context|r: saved %d quests in log, %d completed, %d skills. Type /reload to write it to disk.",
    #db.quests, #db.completedQuestIDs, #db.skills))
end
