-- Minimal WoW API stubs for running ClaudeContext.lua under Lua 5.1 (lupa).
-- Only what the addon touches at load and in the route/tracker code; everything
-- else is either wrapped in safe() by the addon or a no-op method here.
--
-- SIM is the simulated game state the Python tests drive:
--   SIM.quests[id] = { title = "...", objectives = { { name = "Blood Amber", have = 7, need = 15 } } }
--   SIM.order       = { id, id, ... }  quest log order
--   SIM.completed[id] = true            turned in
--   SIM.zone, SIM.subzone               where the player is
--   SIM.api = "classic" | "modern"      which quest log API the client exposes

SIM = { quests = {}, order = {}, completed = {}, zone = "Felwood", subzone = "",
        api = "classic", printed = {}, timers = {}, frames = {}, arrow = nil,
        waypoints = {}, tooltip = {} }

print = function(...)
  local parts = {}
  for i = 1, select("#", ...) do parts[#parts + 1] = tostring((select(i, ...))) end
  table.insert(SIM.printed, table.concat(parts, " "))
end

-- Frames and font strings --------------------------------------------------
local Frame = {}
local function noop() end
local FrameMT = { __index = function(_, k) return Frame[k] or noop end }

local function newObject(kind, name)
  local o = setmetatable({ kind = kind, name = name, events = {}, scripts = {}, shown = true,
                           height = 0, children = {}, text = nil }, FrameMT)
  return o
end

function Frame:RegisterEvent(ev) self.events[ev] = true end
function Frame:UnregisterEvent(ev) self.events[ev] = nil end
function Frame:SetScript(n, fn) self.scripts[n] = fn end
function Frame:GetScript(n) return self.scripts[n] end
function Frame:Show() self.shown = true end
function Frame:Hide() self.shown = false end
function Frame:IsShown() return self.shown end
function Frame:SetHeight(h) self.height = h end
function Frame:GetHeight() return self.height end
function Frame:SetSize(w, h) self.width, self.height = w, h end
function Frame:GetWidth() return self.width or 140 end
function Frame:GetCenter() return 0, 0 end
function Frame:GetEffectiveScale() return 1 end
function Frame:GetPoint() return "CENTER", nil, "CENTER", 0, 0 end
function Frame:CreateTexture() return newObject("Texture") end
function Frame:CreateFontString()
  local fs = newObject("FontString")
  table.insert(self.children, fs)
  return fs
end
function Frame:SetText(t) self.text = t end
function Frame:GetText() return self.text end
-- 12 px per line, ignoring wrapping.
function Frame:GetStringHeight()
  local t = self.text or ""
  if t == "" then return 0 end
  local _, n = t:gsub("\n", "")
  return 12 * (n + 1)
end

function CreateFrame(kind, name)
  local o = newObject(kind, name)
  if name then _G[name] = o end
  table.insert(SIM.frames, o)
  return o
end

UIParent = newObject("Frame", "UIParent")
Minimap = newObject("Frame", "Minimap")
Minimap.width, Minimap.height = 140, 140
GameTooltip = newObject("GameTooltip", "GameTooltip")
function GameTooltip:AddLine(t) table.insert(SIM.tooltip, t) end
function GameTooltip:SetOwner() SIM.tooltip = {} end

C_Timer = { After = function(_, fn) table.insert(SIM.timers, fn) end }
function SIM.runTimers()
  local guard = 0
  while #SIM.timers > 0 and guard < 100 do
    local fns = SIM.timers
    SIM.timers = {}
    for _, fn in ipairs(fns) do fn() end
    guard = guard + 1
  end
end

function SIM.fire(event, ...)
  for _, fr in ipairs(SIM.frames) do
    local h = fr.scripts.OnEvent
    if fr.events[event] and h then h(fr, event, ...) end
  end
end

SlashCmdList = {}

-- Player and world -----------------------------------------------------------
function UnitClass() return "Mage", "MAGE" end
function UnitName() return "Tester" end
function UnitRace() return "Gnome" end
function UnitLevel() return 50 end
function UnitXP() return 0 end
function UnitXPMax() return 1 end
function GetXPExhaustion() return 0 end
function GetMoney() return 0 end
function GetTime() return 0 end
date = os.date
function ReloadUI() end
function GetCursorPosition() return 0, 0 end
function GetRealZoneText() return SIM.zone end
function GetSubZoneText() return SIM.subzone end
function GetMinimapZoneText() return SIM.subzone end

-- Quests -------------------------------------------------------------------
local function questComplete(q)
  if #q.objectives == 0 then return false end
  for _, o in ipairs(q.objectives) do
    if (o.have or 0) < (o.need or 1) then return false end
  end
  return true
end

function SIM.inLog(id)
  for _, qid in ipairs(SIM.order) do if qid == id then return true end end
  return false
end

function SIM.pickup(id) if not SIM.inLog(id) then table.insert(SIM.order, id) end end
function SIM.turnin(id)
  for i, qid in ipairs(SIM.order) do
    if qid == id then table.remove(SIM.order, i); break end
  end
  SIM.completed[id] = true
end
function SIM.progress(id, idx, have) SIM.quests[id].objectives[idx].have = have end

-- Log index 1 is a zone header; quests start at 2.
local selected = 0
local function classicApi()
  GetNumQuestLogEntries = function() return #SIM.order + 1 end
  GetQuestLogTitle = function(i)
    if i == 1 then return "Felwood", nil, nil, true end
    local id = SIM.order[i - 1]
    if not id then return nil end
    local q = SIM.quests[id]
    return q.title, 50, 0, false, false, questComplete(q) and 1 or nil, nil, id
  end
  GetNumQuestLeaderBoards = function(i)
    local id = SIM.order[(i or selected) - 1]
    return id and #SIM.quests[id].objectives or 0
  end
  GetQuestLogLeaderBoard = function(j, i)
    local id = SIM.order[(i or selected) - 1]
    local o = id and SIM.quests[id].objectives[j]
    if not o then return nil end
    return string.format("%s: %d/%d", o.name, o.have or 0, o.need or 1), "item", (o.have or 0) >= (o.need or 1)
  end
  SelectQuestLogEntry = function(i) selected = i end
  GetQuestLogSelection = function() return selected end
end

local function modernApi()
  GetNumQuestLogEntries, GetQuestLogTitle, GetNumQuestLeaderBoards = nil, nil, nil
  GetQuestLogLeaderBoard, SelectQuestLogEntry, GetQuestLogSelection = nil, nil, nil
  C_QuestLog.GetNumQuestLogEntries = function() return #SIM.order end
  C_QuestLog.GetInfo = function(i)
    local id = SIM.order[i]
    if not id then return nil end
    return { title = SIM.quests[id].title, questID = id, level = 50 }
  end
  C_QuestLog.GetLogIndexForQuestID = function(id)
    for i, qid in ipairs(SIM.order) do if qid == id then return i end end
    return nil
  end
  C_QuestLog.IsComplete = function(id) return SIM.inLog(id) and questComplete(SIM.quests[id]) end
  C_QuestLog.GetQuestObjectives = function(id)
    local out = {}
    for _, o in ipairs(SIM.quests[id] and SIM.quests[id].objectives or {}) do
      table.insert(out, { text = string.format("%d/%d %s", o.have or 0, o.need or 1, o.name),
                          numFulfilled = o.have or 0, numRequired = o.need or 1,
                          finished = (o.have or 0) >= (o.need or 1), type = "monster" })
    end
    return out
  end
end

C_QuestLog = { IsQuestFlaggedCompleted = function(id) return SIM.completed[id] and true or false end }

function SIM.useApi(kind)
  SIM.api = kind
  if kind == "modern" then modernApi() else classicApi() end
end
SIM.useApi("classic")

-- TomTom -------------------------------------------------------------------
local uid = 0
TomTom = {
  profile = { arrow = { arrival = 15 } },
  AddWaypoint = function(_, mapID, x, y, opts)
    uid = uid + 1
    SIM.waypoints[uid] = opts.title
    return uid
  end,
  RemoveWaypoint = function(_, id) SIM.waypoints[id] = nil end,
  SetCrazyArrow = function(_, id, _, title) SIM.arrow = title end,
  ClearCrazyArrowPoint = function() SIM.arrow = nil end,
}

-- SavedVariables round trip (simulates /reload) ------------------------------
function SIM.serialize(v)
  local t = type(v)
  if t == "string" then return string.format("%q", v) end
  if t ~= "table" then return tostring(v) end
  local parts = {}
  for k, val in pairs(v) do
    local key = type(k) == "string" and string.format("[%q]", k) or ("[" .. tostring(k) .. "]")
    table.insert(parts, key .. "=" .. SIM.serialize(val))
  end
  return "{" .. table.concat(parts, ",") .. "}"
end
