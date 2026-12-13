-- Claude Context: snapshot of this character for Claude to read.
-- Data is written to WTF/.../SavedVariables/ClaudeContext.lua on /reload or logout.
local ADDON = ...
local f = CreateFrame("Frame")

-- Calls fn and returns all of its results, or nothing if it is missing or errors.
-- (Passes every return through: GetFactionInfo returns 14 values.)
local function passOk(ok, ...)
  if ok then return ... end
end
local function safe(fn, ...)
  return passOk(pcall(fn, ...))
end

-- Quest log via the newer C_QuestLog API (retail-style clients) ...
local function questLogModern()
  if not (C_QuestLog and C_QuestLog.GetNumQuestLogEntries and C_QuestLog.GetInfo) then return nil end
  local n = safe(C_QuestLog.GetNumQuestLogEntries) or 0
  if n == 0 then return nil end
  local out, header = {}, nil
  for i = 1, n do
    local info = safe(C_QuestLog.GetInfo, i)
    if info and info.title then
      if info.isHeader then
        header = info.title
      elseif not info.isHidden then
        local id = info.questID
        local done = id and C_QuestLog.IsComplete and safe(C_QuestLog.IsComplete, id)
        local q = { title = info.title, level = info.level, id = id, zone = header,
                    complete = done and true or false, group = info.suggestedGroup, objectives = {} }
        local objs = id and C_QuestLog.GetQuestObjectives and safe(C_QuestLog.GetQuestObjectives, id)
        if type(objs) == "table" then
          for _, o in ipairs(objs) do
            if o.text then table.insert(q.objectives, { text = o.text, type = o.type, done = o.finished and true or false }) end
          end
        end
        table.insert(out, q)
      end
    end
  end
  return out
end

-- ... or the Classic API.
local function questLogClassic()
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

local function questLog()
  local q = questLogClassic()
  if #q == 0 then q = questLogModern() or q end
  return q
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
  -- Retail-style clients expose professions through GetProfessions instead.
  if #out == 0 and GetProfessions and GetProfessionInfo then
    local list = { safe(GetProfessions) }
    for i = 1, 6 do
      local idx = list[i]
      if idx then
        local name, _, rank, maxRank = safe(GetProfessionInfo, idx)
        if name then table.insert(out, { name = name, group = "Professions", rank = rank, max = maxRank }) end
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

-- Reputation. Prefers the Classic GetFactionInfo API and falls back to the
-- newer C_Reputation table API. Collapsed headers hide their factions; the
-- addon does not expand them (read-only), it records them in collapsedHeaders.
local function standingLabel(id)
  if not id then return nil end
  return _G["FACTION_STANDING_LABEL" .. id]
end

local function factionAt(i)
  if GetFactionInfo then
    local name, _, standingID, barMin, barMax, barValue, _, _, isHeader, isCollapsed, hasRep, _, _, factionID = safe(GetFactionInfo, i)
    if not name then return nil end
    return { name = name, standingID = standingID, min = barMin, max = barMax, value = barValue,
             isHeader = isHeader, isCollapsed = isCollapsed, hasRep = hasRep, id = factionID }
  elseif C_Reputation and C_Reputation.GetFactionDataByIndex then
    local d = safe(C_Reputation.GetFactionDataByIndex, i)
    if not (d and d.name) then return nil end
    return { name = d.name, standingID = d.reaction, min = d.currentReactionThreshold,
             max = d.nextReactionThreshold, value = d.currentStanding, isHeader = d.isHeader,
             isCollapsed = d.isCollapsed, hasRep = d.isHeaderWithRep, id = d.factionID }
  end
end

local function reputation()
  local out, collapsed = {}, {}
  local numFn = GetNumFactions or (C_Reputation and C_Reputation.GetNumFactions)
  local n = (numFn and safe(numFn)) or 0
  local header
  for i = 1, n do
    local d = factionAt(i)
    if d then
      if d.isHeader then
        header = d.name
        if d.isCollapsed then table.insert(collapsed, d.name) end
      end
      if (not d.isHeader or d.hasRep) and d.value and d.min and d.max then
        table.insert(out, { name = d.name, id = d.id, group = (not d.isHeader) and header or nil,
                            standing = standingLabel(d.standingID), standingID = d.standingID,
                            current = d.value - d.min, max = d.max - d.min, value = d.value })
      end
    end
  end
  return out, collapsed
end

-- Quest-related bag items: quest-class items and items that start a quest.
-- Uses C_Container when present, else the legacy global container API.
local QUEST_ITEM_CLASS = (Enum and Enum.ItemClass and Enum.ItemClass.Questitem) or LE_ITEM_CLASS_QUESTITEM or 12

local function slotInfo(bag, slot)
  if C_Container and C_Container.GetContainerItemInfo then
    local t = safe(C_Container.GetContainerItemInfo, bag, slot)
    if not t then return nil end
    return t.itemID, t.stackCount, t.hyperlink, t.itemName
  elseif GetContainerItemInfo then
    local _, count, _, _, _, _, link, _, _, itemID = safe(GetContainerItemInfo, bag, slot)
    return itemID, count, link
  end
end

local function slotQuest(bag, slot)
  if C_Container and C_Container.GetContainerItemQuestInfo then
    local t = safe(C_Container.GetContainerItemQuestInfo, bag, slot)
    if t then return t.isQuestItem, t.questID, t.isActive end
  elseif GetContainerItemQuestInfo then
    return safe(GetContainerItemQuestInfo, bag, slot)
  end
end

local function bagItems()
  local out, byID = {}, {}
  local numSlots = (C_Container and C_Container.GetContainerNumSlots) or GetContainerNumSlots
  if not numSlots then return out end
  local lastBag = NUM_BAG_SLOTS or 4
  for bag = 0, lastBag do
    local slots = safe(numSlots, bag) or 0
    for slot = 1, slots do
      local itemID, count, link, name = slotInfo(bag, slot)
      if not itemID and link then itemID = tonumber(string.match(link, "item:(%d+)")) end
      if itemID then
        local isQuestItem, startsQuest, isActive = slotQuest(bag, slot)
        local classID
        if GetItemInfoInstant then classID = select(6, safe(GetItemInfoInstant, itemID)) end
        if isQuestItem or startsQuest or classID == QUEST_ITEM_CLASS then
          local e = byID[itemID]
          if e then
            e.count = e.count + (count or 1)
          else
            name = name or (link and string.match(link, "%[(.-)%]")) or safe(GetItemInfo, itemID)
            e = { id = itemID, name = name, count = count or 1, startsQuest = startsQuest }
            if startsQuest then e.questActive = isActive and true or false end
            byID[itemID] = e
            table.insert(out, e)
          end
        end
      end
    end
  end
  return out
end

-- Talent tabs. Classic Era returns name, icon, pointsSpent, ...; later
-- Classic clients return id, name, description, icon, pointsSpent, ...
local function talents()
  if not (GetNumTalentTabs and GetTalentTabInfo) then return nil end
  local out = {}
  local n = safe(GetNumTalentTabs) or 0
  for i = 1, n do
    local a, b, c, d, e = safe(GetTalentTabInfo, i)
    local name, points
    if type(a) == "string" then name, points = a, c else name, points = b, e end
    if type(points) ~= "number" and GetNumTalents and GetTalentInfo then
      points = 0
      for j = 1, (safe(GetNumTalents, i) or 0) do
        local _, _, _, _, rank = safe(GetTalentInfo, i, j)
        points = points + (tonumber(rank) or 0)
      end
    end
    if name then table.insert(out, { name = name, points = points }) end
  end
  local unspent = UnitCharacterPoints and safe(UnitCharacterPoints, "player")
  return { tabs = out, unspent = unspent }
end

-- Travel options: teleport/portal spells from the spellbook, hearthstone, and the
-- flight paths this character knows (recorded whenever a flight map is opened).
local function isTravelSpell(name)
  return type(name) == "string" and (name:find("^Teleport") or name:find("^Portal") or name == "Astral Recall")
end

local function travelSpells()
  local out, seen = {}, {}
  local function add(name) if isTravelSpell(name) and not seen[name] then seen[name] = true; table.insert(out, name) end end
  -- Newer clients: C_SpellBook skill lines.
  if C_SpellBook and C_SpellBook.GetNumSpellBookSkillLines and C_SpellBook.GetSpellBookSkillLineInfo then
    local bank = (Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player) or 0
    for t = 1, safe(C_SpellBook.GetNumSpellBookSkillLines) or 0 do
      local info = safe(C_SpellBook.GetSpellBookSkillLineInfo, t)
      if type(info) == "table" and info.itemIndexOffset and info.numSpellBookItems then
        for i = info.itemIndexOffset + 1, info.itemIndexOffset + info.numSpellBookItems do
          local name = C_SpellBook.GetSpellBookItemName and safe(C_SpellBook.GetSpellBookItemName, i, bank)
          if not name and C_SpellBook.GetSpellBookItemInfo then
            local item = safe(C_SpellBook.GetSpellBookItemInfo, i, bank)
            name = type(item) == "table" and item.name or nil
          end
          add(name)
        end
      end
    end
  end
  -- Classic clients: spell tabs.
  local book = BOOKTYPE_SPELL or "spell"
  for t = 1, safe(GetNumSpellTabs) or 0 do
    local _, _, offset, num = safe(GetSpellTabInfo, t)
    if offset and num then
      for i = offset + 1, offset + num do
        add(safe(GetSpellBookItemName, i, book) or safe(GetSpellName, i, book))
      end
    end
  end
  return out
end

local HEARTHSTONE = 6948

local function hearthCooldown()
  local getCd = (C_Container and C_Container.GetItemCooldown) or GetItemCooldown
  local start, dur = safe(getCd, HEARTHSTONE)
  if type(start) == "number" and start > 0 and type(dur) == "number" then
    return math.max(0, math.floor(start + dur - GetTime()))
  end
  return 0
end

local function recordFlightPaths()
  ClaudeContextSettings.flightPaths = ClaudeContextSettings.flightPaths or {}
  local known = ClaudeContextSettings.flightPaths
  -- Newer clients: C_TaxiMap node list for the open map.
  if C_TaxiMap and C_TaxiMap.GetAllTaxiNodes then
    local mapID = (GetTaxiMapID and safe(GetTaxiMapID)) or (C_Map and safe(C_Map.GetBestMapForUnit, "player"))
    local nodes = mapID and safe(C_TaxiMap.GetAllTaxiNodes, mapID)
    if type(nodes) == "table" then
      local states = Enum and Enum.FlightPathState or {}
      for _, n in ipairs(nodes) do
        if n.name and (n.state == (states.Current or 0) or n.state == (states.Reachable or 1)) then known[n.name] = true end
      end
    end
  end
  -- Classic clients.
  for i = 1, safe(NumTaxiNodes) or 0 do
    local name, kind = safe(TaxiNodeName, i), safe(TaxiNodeGetType, i)
    if name and (kind == "CURRENT" or kind == "REACHABLE") then known[name] = true end
  end
end

local function travel()
  local fps = {}
  for name in pairs((ClaudeContextSettings and ClaudeContextSettings.flightPaths) or {}) do table.insert(fps, name) end
  table.sort(fps)
  return {
    spells = travelSpells(),
    hearth = safe(GetBindLocation),
    hearthCooldown = hearthCooldown(),
    flightPaths = fps,
  }
end

local KEEP = { "quests", "skills", "reputation", "bagItems" }

local function snapshot(reason)
  local prev = ClaudeContextDB
  local _, class = UnitClass("player")
  ClaudeContextDB = {
    version = 1,
    addonVersion = safe(C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata, ADDON, "Version"),
    gameVersion = safe(GetBuildInfo),
    interface = select(4, safe(GetBuildInfo)),
    savedAt = date("%Y-%m-%d %H:%M:%S"),
    reason = reason,
    name = UnitName("player"),
    realm = (safe(GetRealmName) ~= "" and safe(GetRealmName)) or safe(GetNormalizedRealmName) or "",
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
    -- Newer collectors run under safe() so an API that behaves differently on
    -- Forever drops that section instead of the whole snapshot.
    bagItems = safe(bagItems) or {},
    talents = safe(talents),
    travel = safe(travel),
  }
  local rep, collapsed = safe(reputation)
  ClaudeContextDB.reputation = rep or {}
  ClaudeContextDB.collapsedHeaders = collapsed or {}
  -- At logout the client may already have emptied the quest log and skill list.
  -- Keep the last good copy instead of overwriting it with nothing.
  if type(prev) == "table" then
    for _, k in ipairs(KEEP) do
      local new, old = ClaudeContextDB[k], prev[k]
      if type(new) == "table" and #new == 0 and type(old) == "table" and #old > 0 then
        ClaudeContextDB[k] = old
        ClaudeContextDB.kept = ClaudeContextDB.kept or {}
        table.insert(ClaudeContextDB.kept, k)
      end
    end
  end
end

local pending = false
local function later(reason)
  if pending then return end
  pending = true
  C_Timer.After(2, function() pending = false; snapshot(reason) end)
end

-- RegisterEvent errors on events a client doesn't know, so wrap each one.
for _, ev in ipairs({ "PLAYER_ENTERING_WORLD", "QUEST_LOG_UPDATE", "QUEST_TURNED_IN",
                      "PLAYER_LEVEL_UP", "SKILL_LINES_CHANGED", "UPDATE_FACTION",
                      "BAG_UPDATE_DELAYED", "CHARACTER_POINTS_CHANGED", "PLAYER_LOGOUT" }) do
  safe(f.RegisterEvent, f, ev)
end
f:SetScript("OnEvent", function(_, event)
  if event == "PLAYER_LOGOUT" then snapshot("logout") else later(event) end
end)

local function summary()
  local db = ClaudeContextDB or {}
  local function n(t) return type(t) == "table" and #t or 0 end
  return string.format("%d quests in log, %d completed, %d skills, %d factions, %d quest items",
    n(db.quests), n(db.completedQuestIDs), n(db.skills), n(db.reputation), n(db.bagItems))
end

-- Writing to disk only happens on a UI reload or logout, so "sync" = snapshot + reload.
local function sync()
  snapshot("sync")
  print("|cff4fd39aClaude Context|r: saved " .. summary() .. ". Reloading to write it to disk...")
  ReloadUI()
end

-- Minimap button: left-click syncs, right-click prints what's saved, drag to move.
ClaudeContextSettings = ClaudeContextSettings or {}
local btn = CreateFrame("Button", "ClaudeContextMinimapButton", Minimap)
btn:SetSize(31, 31)
btn:SetFrameStrata("MEDIUM")
btn:SetFrameLevel(8)
btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
btn:RegisterForDrag("LeftButton")
btn:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
local icon = btn:CreateTexture(nil, "BACKGROUND")
icon:SetTexture("Interface\\Icons\\INV_Misc_Map_01")
icon:SetSize(20, 20)
icon:SetPoint("TOPLEFT", 7, -5)
icon:SetTexCoord(0.05, 0.95, 0.05, 0.95)
local border = btn:CreateTexture(nil, "OVERLAY")
border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
border:SetSize(53, 53)
border:SetPoint("TOPLEFT")

-- Sit on the minimap's rim the way LibDBIcon does: radius from the minimap's
-- actual size, clamped to the corners when the minimap is square.
local function place()
  local a = math.rad(ClaudeContextSettings.angle or 200)
  local x, y = math.cos(a), math.sin(a)
  local w = (Minimap:GetWidth() / 2) + 5
  local h = (Minimap:GetHeight() / 2) + 5
  local shape = GetMinimapShape and safe(GetMinimapShape) or "ROUND"
  if shape == "SQUARE" then
    local m = math.max(math.abs(x), math.abs(y))
    x, y = x / m * w, y / m * h
  else
    x, y = x * w, y * h
  end
  btn:ClearAllPoints()
  btn:SetPoint("CENTER", Minimap, "CENTER", x, y)
end

btn:SetScript("OnDragStart", function(self)
  self:SetScript("OnUpdate", function()
    local mx, my = Minimap:GetCenter()
    local cx, cy = GetCursorPosition()
    local s = Minimap:GetEffectiveScale()
    ClaudeContextSettings.angle = math.deg(math.atan2(cy / s - my, cx / s - mx))
    place()
  end)
end)
btn:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
btn:SetScript("OnClick", function(_, button)
  if button == "RightButton" then
    snapshot("button")
    print("|cff4fd39aClaude Context|r: " .. summary() .. " (not on disk until you left-click or /reload).")
  else
    sync()
  end
end)
-- Route Claude writes into ClaudeRoute.lua; reloading the UI picks up a new one.
-- A step can carry questID plus action ("turnin", "pickup" or "complete"); the addon
-- then ticks it off by itself, drops its TomTom arrow and announces the next step.
local function route()
  local r = ClaudeContextRoute
  if type(r) == "table" and type(r.steps) == "table" then return r end
end

local function routeKey(r) return r.id or r.title or "route" end

local function doneTable(r)
  ClaudeContextSettings.routeDone = ClaudeContextSettings.routeDone or {}
  local key = routeKey(r)
  ClaudeContextSettings.routeDone[key] = ClaudeContextSettings.routeDone[key] or {}
  return ClaudeContextSettings.routeDone[key]
end

local function questTurnedIn(id)
  if C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted then
    return safe(C_QuestLog.IsQuestFlaggedCompleted, id) and true or false
  end
  if IsQuestFlaggedCompleted then return safe(IsQuestFlaggedCompleted, id) and true or false end
  return false
end

-- Looks the quest up in the current log: returns inLog, isComplete.
local function questInLog(id)
  if C_QuestLog and C_QuestLog.GetLogIndexForQuestID then
    local idx = safe(C_QuestLog.GetLogIndexForQuestID, id)
    if idx then
      local done = C_QuestLog.IsComplete and safe(C_QuestLog.IsComplete, id)
      return true, done and true or false
    end
  end
  local n = safe(GetNumQuestLogEntries) or 0
  for i = 1, n do
    local _, _, _, isHeader, _, isComplete, _, qid = safe(GetQuestLogTitle, i)
    if not isHeader and qid == id then return true, isComplete == 1 end
  end
  return false, false
end

-- Objectives of one quest in the log, for the tracker's progress lines.
-- Classic leaderboard first, then C_QuestLog.GetQuestObjectives. Returns a list of
-- { text, have, need, done } (empty if the quest isn't in the log) and inLog.
local function questObjectives(id)
  local out = {}
  local n = safe(GetNumQuestLogEntries) or 0
  for i = 1, n do
    local _, _, _, isHeader, _, _, _, qid = safe(GetQuestLogTitle, i)
    if not isHeader and qid == id then
      local sel = safe(GetQuestLogSelection)
      safe(SelectQuestLogEntry, i)
      for j = 1, safe(GetNumQuestLeaderBoards, i) or 0 do
        local text, _, finished = safe(GetQuestLogLeaderBoard, j, i)
        if text then table.insert(out, { text = text, done = finished and true or false }) end
      end
      if sel then safe(SelectQuestLogEntry, sel) end
      if #out > 0 then return out, true end
      break
    end
  end
  -- GetQuestObjectives can answer for quests that aren't in the log; only trust it for ones that are.
  local inLog = questInLog(id)
  if inLog and C_QuestLog and C_QuestLog.GetQuestObjectives then
    local objs = safe(C_QuestLog.GetQuestObjectives, id)
    if type(objs) == "table" then
      for _, o in ipairs(objs) do
        if type(o) == "table" and o.text then
          table.insert(out, { text = o.text, have = o.numFulfilled, need = o.numRequired, done = o.finished and true or false })
        end
      end
    end
  end
  return out, inLog
end

-- "Blood Amber: 7/15" (Classic) and "7/15 Blood Amber" (newer) both become "Blood Amber 7/15".
local function objectiveText(o)
  local t = o.text or ""
  local name, have, need = t:match("^(.-):%s*(%d+)%s*/%s*(%d+)%s*$")
  if not name then have, need, name = t:match("^(%d+)%s*/%s*(%d+)%s+(.+)$") end
  if name and name ~= "" then return name .. " " .. have .. "/" .. need end
  if type(o.have) == "number" and type(o.need) == "number" and o.need > 1 then
    return t .. " " .. o.have .. "/" .. o.need
  end
  return t
end

-- Travel steps (kind = "teleport", "fly", "boat", "hearth", "walk") finish when the
-- player is in s.arrive.zone (and s.arrive.subzone if given).
local function arrived(a)
  if type(a) ~= "table" or not a.zone then return false end
  if safe(GetRealZoneText) ~= a.zone then return false end
  if not a.subzone then return true end
  return safe(GetSubZoneText) == a.subzone or safe(GetMinimapZoneText) == a.subzone
end

-- Is one quest action done? Shared by single-quest steps and area-step tasks.
local function questActionDone(id, action)
  if not id then return false end
  action = action or "turnin"
  if action == "turnin" then return questTurnedIn(id) end
  local inLog, complete = questInLog(id)
  if action == "pickup" then return inLog or questTurnedIn(id) end
  if action == "complete" then return complete or questTurnedIn(id) end
  return false
end

-- Area steps carry tasks = { {questID, action, label}, ... }. Their per-task state
-- persists per route: routeTasks[routeKey][step] = { [task] = true, arrived = true }.
local function taskState(r, i)
  ClaudeContextSettings.routeTasks = ClaudeContextSettings.routeTasks or {}
  local key = routeKey(r)
  local byRoute = ClaudeContextSettings.routeTasks[key] or {}
  ClaudeContextSettings.routeTasks[key] = byRoute
  byRoute[i] = byRoute[i] or {}
  return byRoute[i]
end

local function taskDone(r, i, j)
  local t = r.steps[i].tasks[j]
  if type(t) ~= "table" then return true end
  if t.done or taskState(r, i)[j] then return true end
  return questActionDone(t.questID, t.action)
end

local function allTasksDone(r, i)
  for j = 1, #r.steps[i].tasks do
    if not taskDone(r, i, j) then return false end
  end
  return true
end

local function stepDone(r, i)
  local s = r.steps[i]
  if s.done or doneTable(r)[i] then return true end
  if type(s.tasks) == "table" then
    -- An area step that is also a travel leg needs the arrival as well as its tasks.
    if s.arrive and not (taskState(r, i).arrived or arrived(s.arrive)) then return false end
    return allTasksDone(r, i)
  end
  if s.arrive then return arrived(s.arrive) end
  return questActionDone(s.questID, s.action)
end

local function nextStep(r)
  for i, s in ipairs(r.steps) do
    if not stepDone(r, i) then return i, s end
  end
end

local waypoints = {}

local function addStepWaypoint(i, s)
  if not (s.zone and s.x and s.y) then return false end
  local title = string.format("%d. %s", i, s.label or "")
  if TomTom and TomTom.AddWaypoint and s.mapID then
    -- crazy = false: TomTom would otherwise aim its arrow at every new waypoint,
    -- leaving it on the last step; pointArrow() aims it at the next open step.
    waypoints[i] = safe(TomTom.AddWaypoint, TomTom, s.mapID, s.x / 100, s.y / 100,
      { title = title, persistent = false, crazy = false, from = "Claude Context" })
    return waypoints[i] ~= nil
  end
  local way = SlashCmdList and SlashCmdList.TOMTOM_WAY
  if not way then return false end
  safe(way, string.format("%s %.1f %.1f %s", s.zone, s.x, s.y, title))
  return true
end

local function removeStepWaypoint(i)
  local uid = waypoints[i]
  if uid and TomTom and TomTom.RemoveWaypoint then safe(TomTom.RemoveWaypoint, TomTom, uid) end
  waypoints[i] = nil
end

-- Aims TomTom's arrow at the first open step that has a waypoint.
-- The arrow only ever shows the current step. If that step has no coordinates
-- (a teleport, a walk to another zone), the arrow is cleared rather than
-- pointing ahead at a later step, which reads as the wrong instruction.
local function pointArrow()
  local r = route()
  if not (r and TomTom and TomTom.SetCrazyArrow) then return end
  local i, s = nextStep(r)
  if i and waypoints[i] then
    local dist = TomTom.profile and TomTom.profile.arrow and TomTom.profile.arrow.arrival or 15
    safe(TomTom.SetCrazyArrow, TomTom, waypoints[i], dist, string.format("%d. %s", i, s.label or ""))
  elseif TomTom.ClearCrazyArrowPoint then
    safe(TomTom.ClearCrazyArrowPoint, TomTom, false)
  end
end

-- Adds the route's open steps as TomTom waypoints. Waypoints with a mapID are
-- session-only and re-added every login; others go in once per route.
local function addRoute(force)
  local r = route()
  if not r then return 0 end
  if not (TomTom or (SlashCmdList and SlashCmdList.TOMTOM_WAY)) then return -1 end
  local key = routeKey(r)
  local n = 0
  for i, s in ipairs(r.steps) do
    if not stepDone(r, i) and (force or s.mapID or ClaudeContextSettings.routeLoaded ~= key) then
      if waypoints[i] then removeStepWaypoint(i) end
      if addStepWaypoint(i, s) then n = n + 1 end
    end
  end
  ClaudeContextSettings.routeLoaded = key
  pointArrow()
  return n
end

-- On-screen tracker: the current step's instruction under the minimap.
local tracker = CreateFrame("Frame", "ClaudeContextTracker", UIParent)
tracker:SetSize(240, 44)
tracker:SetMovable(true)
tracker:EnableMouse(true)
tracker:RegisterForDrag("LeftButton")
tracker:SetClampedToScreen(true)
local trackerBg = tracker:CreateTexture(nil, "BACKGROUND")
trackerBg:SetAllPoints()
trackerBg:SetColorTexture(0, 0, 0, 0.45)
local trackerTitle = tracker:CreateFontString(nil, "OVERLAY", "GameFontNormal")
trackerTitle:SetPoint("TOPLEFT", 6, -5)
trackerTitle:SetPoint("RIGHT", -6, 0)
trackerTitle:SetJustifyH("LEFT")
-- Area-step tasks, one per line, between the title and the note.
local trackerTasks = tracker:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
trackerTasks:SetPoint("TOPLEFT", trackerTitle, "BOTTOMLEFT", 0, -3)
trackerTasks:SetPoint("RIGHT", -6, 0)
trackerTasks:SetJustifyH("LEFT")
local trackerNote = tracker:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
trackerNote:SetPoint("RIGHT", -6, 0)
trackerNote:SetJustifyH("LEFT")
tracker:SetScript("OnDragStart", function(self) self:StartMoving() end)
tracker:SetScript("OnDragStop", function(self)
  self:StopMovingOrSizing()
  local point, _, rel, x, y = self:GetPoint()
  ClaudeContextSettings.trackerPos = { point, rel, x, y }
end)

local KIND = { teleport = "Teleport", fly = "Fly", boat = "Boat", hearth = "Hearth", walk = "Travel", zeppelin = "Zeppelin" }

local CHECK = "|TInterface\\RaidFrame\\ReadyCheck-Ready:0|t"
local DIM = "|cff808080"

local function taskLabel(t)
  if t.label then return t.label end
  local id = t.questID
  for _, q in ipairs(questLog() or {}) do
    if q.id == id then return q.title end
  end
  return "Quest " .. tostring(id or "?")
end

-- One tracker line for task j of step i: dimmed with a check when done, otherwise
-- the objective progress (complete) or whether it's ready to hand in (turnin).
local function taskLine(r, i, j)
  local t = r.steps[i].tasks[j]
  if type(t) ~= "table" then return nil end
  local label = taskLabel(t)
  if taskDone(r, i, j) then return DIM .. CHECK .. " " .. label .. "|r" end
  local action = t.action or "turnin"
  local extra = ""
  if t.questID and action == "complete" then
    local objs, inLog = questObjectives(t.questID)
    if #objs > 0 then
      local parts = {}
      for _, o in ipairs(objs) do table.insert(parts, objectiveText(o)) end
      extra = ": " .. table.concat(parts, ", ")
    elseif not inLog then
      extra = " (not in quest log)"
    end
  elseif t.questID and action == "turnin" then
    local inLog, complete = questInLog(t.questID)
    if inLog and complete then extra = " (ready to turn in)" end
  end
  return "- " .. label .. extra
end

local function taskLines(r, i)
  local lines = {}
  local s = r.steps[i]
  if type(s.tasks) ~= "table" then return lines end
  for j = 1, #s.tasks do
    local line = taskLine(r, i, j)
    if line then table.insert(lines, line) end
  end
  return lines
end

local function updateTracker()
  local r = route()
  local i, s
  if r then i, s = nextStep(r) end
  if not s or ClaudeContextSettings.trackerHidden then tracker:Hide(); return end
  local prefix = s.kind and KIND[s.kind] and (KIND[s.kind] .. ": ") or ""
  trackerTitle:SetText(string.format("%d/%d  %s%s", i, #r.steps, prefix, s.label or ""))
  local lines = taskLines(r, i)
  trackerTasks:SetText(table.concat(lines, "\n"))
  trackerNote:SetText(s.note or "")
  trackerNote:ClearAllPoints()
  trackerNote:SetPoint("TOPLEFT", #lines > 0 and trackerTasks or trackerTitle, "BOTTOMLEFT", 0, #lines > 0 and -4 or -3)
  trackerNote:SetPoint("RIGHT", -6, 0)
  local h = 10 + trackerTitle:GetStringHeight()
  if #lines > 0 then h = h + 3 + trackerTasks:GetStringHeight(); trackerTasks:Show() else trackerTasks:Hide() end
  if (s.note or "") ~= "" then h = h + 4 + trackerNote:GetStringHeight() end
  tracker:SetHeight(h)
  tracker:Show()
end

local function placeTracker()
  tracker:ClearAllPoints()
  local p = ClaudeContextSettings.trackerPos
  if type(p) == "table" and p[1] then
    tracker:SetPoint(p[1], UIParent, p[2] or p[1], p[3] or 0, p[4] or 0)
  else
    tracker:SetPoint("TOPRIGHT", Minimap, "BOTTOMRIGHT", 0, -28)
  end
end

-- Re-checks every step; announces newly finished ones and the next step.
local function checkRoute()
  local r = route()
  if not r then updateTracker(); return end
  local done = doneTable(r)
  local changed, stepChanged = false, false
  local function finish(i, s)
    done[i] = true
    removeStepWaypoint(i)
    changed, stepChanged = true, true
    print(string.format("|cff4fd39aClaude Context|r: done: %s", s.label or ("step " .. i)))
  end
  for i, s in ipairs(r.steps) do
    if not done[i] and type(s.tasks) == "table" then
      -- Area step: announce each task once as it finishes, in any order.
      local state = taskState(r, i)
      for j, t in ipairs(s.tasks) do
        if not state[j] and taskDone(r, i, j) then
          state[j] = true
          changed = true
          print(string.format("|cff4fd39aClaude Context|r: done: %s", taskLabel(type(t) == "table" and t or {})))
        end
      end
      if s.arrive and not state.arrived and arrived(s.arrive) then state.arrived = true end
    end
    if not done[i] and stepDone(r, i) then
      finish(i, s)
      -- Anything before a finished step that only gets you somewhere is done too.
      -- A travel leg with tasks counts as arrived but still waits for its tasks.
      for j = 1, i - 1 do
        local sj = r.steps[j]
        if not done[j] and sj.kind then
          if type(sj.tasks) == "table" then
            taskState(r, j).arrived = true
            if allTasksDone(r, j) then finish(j, sj) end
          else
            done[j] = true; removeStepWaypoint(j)
          end
        end
      end
    end
  end
  if stepChanged then
    local i, s = nextStep(r)
    if s then
      print(string.format("|cff4fd39aClaude Context|r: next (%d/%d): %s", i, #r.steps, s.label or ""))
      pointArrow()
    else
      print("|cff4fd39aClaude Context|r: route finished. Save (minimap button) so Claude can plan the next one.")
    end
  end
  if changed then
    if PlaySound and SOUNDKIT and SOUNDKIT.IG_QUEST_LIST_COMPLETE then safe(PlaySound, SOUNDKIT.IG_QUEST_LIST_COMPLETE) end
  end
  updateTracker()
end

-- Marks the current step done by hand (for steps the addon can't detect).
local function skipStep()
  local r = route()
  if not r then return end
  local i = nextStep(r)
  if i then doneTable(r)[i] = true; removeStepWaypoint(i) end
  checkRoute()
  pointArrow()
  local j, s = nextStep(r)
  if s then print(string.format("|cff4fd39aClaude Context|r: next (%d/%d): %s", j, #r.steps, s.label or "")) end
end

local routeWatcher = CreateFrame("Frame")
for _, ev in ipairs({ "QUEST_TURNED_IN", "QUEST_ACCEPTED", "QUEST_LOG_UPDATE",
                      "ZONE_CHANGED", "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED_INDOORS", "TAXIMAP_OPENED" }) do
  safe(routeWatcher.RegisterEvent, routeWatcher, ev)
end
local checkPending = false
routeWatcher:SetScript("OnEvent", function(_, event)
  if event == "TAXIMAP_OPENED" then recordFlightPaths(); return end
  if checkPending then return end
  checkPending = true
  -- The completed-quest flag can lag the turn-in event by a moment.
  C_Timer.After(1, function() checkPending = false; checkRoute() end)
end)

btn:SetScript("OnEnter", function(self)
  GameTooltip:SetOwner(self, "ANCHOR_LEFT")
  GameTooltip:AddLine("Claude Context")
  local r = route()
  if r then
    if r.goal then GameTooltip:AddLine("Goal: " .. r.goal, 0.31, 0.83, 0.6, true) end
    local i, s = nextStep(r)
    if s then
      local prefix = s.kind and KIND[s.kind] and (KIND[s.kind] .. ": ") or ""
      GameTooltip:AddLine(string.format("Next (%d/%d): %s%s", i, #r.steps, prefix, s.label or ""), 1, 0.82, 0, true)
      for _, line in ipairs(taskLines(r, i)) do GameTooltip:AddLine(line, 1, 1, 1, true) end
      if s.note then GameTooltip:AddLine(s.note, 0.8, 0.8, 0.8, true) end
    end
    GameTooltip:AddLine(" ")
  end
  local db = ClaudeContextDB
  if type(db) == "table" and db.savedAt then
    GameTooltip:AddLine("Saved for Claude: " .. db.savedAt, 0.7, 0.7, 0.7)
  end
  GameTooltip:AddLine("Left-click: save for Claude (reloads UI)", 1, 1, 1)
  GameTooltip:AddLine("Right-click: show what's captured", 1, 1, 1)
  GameTooltip:AddLine("Drag: move", 0.7, 0.7, 0.7)
  GameTooltip:Show()
end)
btn:SetScript("OnLeave", function() GameTooltip:Hide() end)

-- AddOn Compartment entry (the addon dropdown by the minimap on Forever).
function ClaudeContext_OnCompartmentClick(_, button)
  if button == "RightButton" then
    snapshot("button")
    print("|cff4fd39aClaude Context|r: " .. summary() .. " (not on disk until you left-click or /reload).")
  else
    sync()
  end
end
function ClaudeContext_OnCompartmentEnter(_, frame)
  local handler = btn:GetScript("OnEnter")
  if handler then handler(frame or btn) end
end
function ClaudeContext_OnCompartmentLeave()
  GameTooltip:Hide()
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(_, _, name)
  if name ~= ADDON then return end
  ClaudeContextSettings = ClaudeContextSettings or {}
  if ClaudeContextSettings.hidden then btn:Hide() else btn:Show() end
  place()
  placeTracker()
  -- TomTom loads alongside us; give it a moment before adding waypoints.
  C_Timer.After(3, function()
    checkRoute()
    local n = addRoute(false)
    if n > 0 then print(string.format("|cff4fd39aClaude Context|r: added %d TomTom waypoints for \"%s\".", n, route().title or "route")) end
  end)
end)

SLASH_CLAUDECONTEXT1 = "/claude"
SLASH_CLAUDECONTEXT2 = "/cc"
SlashCmdList.CLAUDECONTEXT = function(msg)
  msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
  if msg == "sync" then
    sync()
  elseif msg == "route" then
    local n = addRoute(true)
    if n < 0 then print("|cff4fd39aClaude Context|r: TomTom isn't loaded.")
    elseif n == 0 then print("|cff4fd39aClaude Context|r: no route from Claude yet.")
    else print(string.format("|cff4fd39aClaude Context|r: added %d TomTom waypoints.", n)) end
  elseif msg == "skip" then
    skipStep()
  elseif msg == "tracker" then
    ClaudeContextSettings.trackerHidden = not ClaudeContextSettings.trackerHidden
    updateTracker()
  elseif msg == "button" then
    ClaudeContextSettings.hidden = not ClaudeContextSettings.hidden
    if ClaudeContextSettings.hidden then btn:Hide() else btn:Show() end
  else
    snapshot("manual")
    print("|cff4fd39aClaude Context|r: saved " .. summary() .. ". Type /cc sync (or click the minimap button) to write it to disk.")
  end
end
