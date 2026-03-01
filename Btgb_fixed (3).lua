task.wait(3)
repeat task.wait() until game:IsLoaded()

--[[
╔═══════════════════════════════════════════════════════════════╗
║   SHADOW JOINER  ·  GALAXY EDITION  ·  v1.0                  ║
║   UI: Syndicate Galaxy  ·  Core: Shadow Joiner (Fixed)       ║
╚═══════════════════════════════════════════════════════════════╝
]]

local Players          = game:GetService("Players")
local TweenService     = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local TeleportService  = game:GetService("TeleportService")
local HttpService      = game:GetService("HttpService")
local SoundService     = game:GetService("SoundService")

local player = Players.LocalPlayer
local spawn  = task.spawn

local IS_MOBILE = UserInputService.TouchEnabled and not UserInputService.MouseEnabled
local IS_PC     = not IS_MOBILE
local viewport  = workspace.CurrentCamera.ViewportSize
local screenW, screenH = viewport.X, viewport.Y

-- ====================================================================
-- EXECUTOR COMPATIBILITY CHECK
-- ====================================================================
local hasFileSupport = false
local hasWebSocketSupport = false

pcall(function()
writefile("_shadow_joiner_test.txt", "test")
local test = readfile("_shadow_joiner_test.txt")
delfile("_shadow_joiner_test.txt")
hasFileSupport = (test == "test")
end)

pcall(function() hasWebSocketSupport = (syn and syn.websocket) or (typeof(WebSocket) ~= "nil" and WebSocket ~= nil) end)

print("=== Shadow Joiner Galaxy ===")
print("File I/O Support:", hasFileSupport and "✓ YES" or "✗ NO")
print("WebSocket Support:", hasWebSocketSupport and "✓ YES" or "✗ NO")

-- ====================================================================
-- CONFIGURATION & CONSTANTS
-- ====================================================================
local WEBSOCKET_URL = "ws://127.0.0.1:8081/ws"
local SAVE_FILES = {
WHITELIST = "shadow_joiner_whitelist.json",
LOGS      = "shadow_joiner_logs.json",
SETTINGS  = "shadow_joiner_settings.json"
}

-- ====================================================================
-- CORE STATE
-- ====================================================================
local autoJoinEnabled                = false
local autoJoinWasEnabledBeforeTeleport = false
local retries                        = 150
local jobHistory                     = {}
local spamJoining                    = {}
local pendingJobs                    = {}
local savedLogs                      = {}
local minMoneyThreshold              = 50000000
local toggleKeybind                  = Enum.KeyCode.Z
local shadowButtonPosition           = UDim2.new(0, 10, 0.5, -17.5)
local logExpiryTime                  = 120
local activeLogEntries               = {}
local jobCount                       = 0
local totalJoined                    = 0

local settingsData = {
toggleKeybind   = IS_MOBILE and "M" or "RightControl",
autoJoinKeybind = "X",
autoJoinEnabled = false,
minimumValue    = 0,
}
local positionData = {}

-- ====================================================================
-- BRAINROT DATABASE
-- ====================================================================
local ogBrainrots = {
{name = "Meowl",               enabled = false, minMoney = 0},
{name = "Skibidi Toilet",      enabled = false, minMoney = 0},
{name = "Strawberry Elephant", enabled = false, minMoney = 0},
}

local secretBrainrots = {
{name = "1x1x1x1",                        enabled = false, minMoney = 0},
{name = "67",                              enabled = false, minMoney = 0},
{name = "Agarrini la Palini",              enabled = false, minMoney = 0},
{name = "Bacuru and Egguru",               enabled = false, minMoney = 0},
{name = "Blackhole Goat",                  enabled = false, minMoney = 0},
{name = "Burguro and Fryuro",              enabled = false, minMoney = 0},
{name = "Burrito Bandito",                 enabled = false, minMoney = 0},
{name = "Capitano Moby",                   enabled = false, minMoney = 0},
{name = "Celularcini Viciosini",           enabled = true,  minMoney = 50000000},
{name = "Cerberus",                        enabled = false, minMoney = 0},
{name = "Chicleteira Bicicleteira",        enabled = false, minMoney = 0},
{name = "Chicleteira Noelteira",           enabled = false, minMoney = 0},
{name = "Chill Puppy",                     enabled = false, minMoney = 0},
{name = "Chimpanzini Spiderini",           enabled = false, minMoney = 0},
{name = "Chillin Chili",                   enabled = true,  minMoney = 50000000},
{name = "Chipso and Queso",                enabled = true,  minMoney = 50000000},
{name = "Cooki and Milki",                 enabled = false, minMoney = 0},
{name = "Dragon Cannelloni",               enabled = true,  minMoney = 50000000},
{name = "Dragon Gingerini",                enabled = true,  minMoney = 50000000},
{name = "Dul Dul Dul",                     enabled = false, minMoney = 0},
{name = "Esok Sekolah",                    enabled = false, minMoney = 0},
{name = "Eviledon",                        enabled = true,  minMoney = 50000000},
{name = "Extinct Matteo",                  enabled = false, minMoney = 0},
{name = "Extinct Tralalero",               enabled = false, minMoney = 0},
{name = "Festive 67",                      enabled = false, minMoney = 0},
{name = "Fragrama and Chocrama",           enabled = false, minMoney = 0},
{name = "Garama and Madundung",            enabled = true,  minMoney = 50000000},
{name = "Graipuss Medussi",                enabled = false, minMoney = 0},
{name = "Ho Ho Ho Sahur",                  enabled = false, minMoney = 0},
{name = "Hydra Dragon Cannelloni",         enabled = true,  minMoney = 50000000},
{name = "Job Job Job Sahur",               enabled = false, minMoney = 0},
{name = "Jolly Jolly Sahur",               enabled = true,  minMoney = 50000000},
{name = "Karkerheart Luvkur",              enabled = false, minMoney = 0},
{name = "Karker Sahur",                    enabled = false, minMoney = 0},
{name = "Karkerkar Kurkur",                enabled = false, minMoney = 0},
{name = "Ketchuru and Musturu",            enabled = false, minMoney = 0},
{name = "Ketupat Bros",                    enabled = false, minMoney = 0},
{name = "Ketupat Kepat",                   enabled = true,  minMoney = 50000000},
{name = "La Casa Boo",                     enabled = false, minMoney = 0},
{name = "La Cucaracha",                    enabled = false, minMoney = 0},
{name = "La Extinct Grande",               enabled = false, minMoney = 0},
{name = "La Food Combinasion",             enabled = false, minMoney = 0},
{name = "La Ginger Sekolah",               enabled = true,  minMoney = 50000000},
{name = "La Grande",                       enabled = false, minMoney = 0},
{name = "La Grande Combinasion",           enabled = false, minMoney = 0},
{name = "La Jolly Grande",                 enabled = false, minMoney = 0},
{name = "La Karkerkar Combinasion",        enabled = false, minMoney = 0},
{name = "La Romantic Grande",              enabled = true,  minMoney = 50000000},
{name = "La Sahur Combinasion",            enabled = false, minMoney = 0},
{name = "La Secret Combinasion",           enabled = true,  minMoney = 50000000},
{name = "La Spooky Grande",                enabled = true,  minMoney = 50000000},
{name = "La Supreme Combinasion",          enabled = false, minMoney = 0},
{name = "La Taco Combinasion",             enabled = true,  minMoney = 50000000},
{name = "La Vacca Prese Presente",         enabled = false, minMoney = 0},
{name = "La Vacca Staturno Saturnita",     enabled = false, minMoney = 0},
{name = "Las Sis",                         enabled = true,  minMoney = 50000000},
{name = "Las Tralaleritas",                enabled = false, minMoney = 0},
{name = "Las Vaquitas Saturnitas",         enabled = false, minMoney = 0},
{name = "Lavadorito Spinito",              enabled = true,  minMoney = 50000000},
{name = "Los 25",                          enabled = false, minMoney = 0},
{name = "Los 67",                          enabled = false, minMoney = 0},
{name = "Los Amigos",                      enabled = false, minMoney = 0},
{name = "Los Bros",                        enabled = true,  minMoney = 50000000},
{name = "Los Candies",                     enabled = false, minMoney = 0},
{name = "Los Combinasionas",               enabled = false, minMoney = 0},
{name = "Los Hotspotsitos",                enabled = false, minMoney = 0},
{name = "Los Jobcitos",                    enabled = false, minMoney = 0},
{name = "Los Jolly Combinasionas",         enabled = false, minMoney = 0},
{name = "Los Matteos",                     enabled = false, minMoney = 0},
{name = "Los Mi Gatitos",                  enabled = false, minMoney = 0},
{name = "Los Mobilis",                     enabled = false, minMoney = 0},
{name = "Los Noo My Hotspotsitos",         enabled = false, minMoney = 0},
{name = "Los Nooo My Hotspotsitos",        enabled = false, minMoney = 0},
{name = "Los Planitos",                    enabled = false, minMoney = 0},
{name = "Los Primos",                      enabled = true,  minMoney = 50000000},
{name = "Los Puggies",                     enabled = false, minMoney = 0},
{name = "Los Quesadillas",                 enabled = false, minMoney = 0},
{name = "Los Sekolahs",                    enabled = false, minMoney = 0},
{name = "Los Spaghettis",                  enabled = true,  minMoney = 50000000},
{name = "Los Spyderrinis",                 enabled = false, minMoney = 0},
{name = "Los Sweethearts",                 enabled = false, minMoney = 0},
{name = "Los Tacoritas",                   enabled = true,  minMoney = 50000000},
{name = "Los Tortus",                      enabled = false, minMoney = 0},
{name = "Los Tralaleritos",                enabled = false, minMoney = 0},
{name = "Love Love Bear",                  enabled = false, minMoney = 0},
{name = "Lovin Rose",                      enabled = true,  minMoney = 50000000},
{name = "Mariachi Corazoni",               enabled = false, minMoney = 0},
{name = "Mieteteira Bicicleteira",         enabled = false, minMoney = 0},
{name = "Money Money Puggy",               enabled = true,  minMoney = 50000000},
{name = "Naughty Naughty",                 enabled = false, minMoney = 0},
{name = "Nooo My Hotspot",                 enabled = false, minMoney = 0},
{name = "Nuclearo Dinossauro",             enabled = true,  minMoney = 50000000},
{name = "Orcaledon",                       enabled = false, minMoney = 0},
{name = "Perrito Burrito",                 enabled = false, minMoney = 0},
{name = "Please my Present",               enabled = false, minMoney = 0},
{name = "Popcuru and Fizzuru",             enabled = false, minMoney = 0},
{name = "Pot Hotspot",                     enabled = false, minMoney = 0},
{name = "Quesadilla Crocodila",            enabled = false, minMoney = 0},
{name = "Reinito Sleighito",               enabled = false, minMoney = 0},
{name = "Rosetti Tualetti",                enabled = true,  minMoney = 50000000},
{name = "Rosey and Teddy",                 enabled = false, minMoney = 0},
{name = "Sammyini Spyderini",              enabled = false, minMoney = 0},
{name = "Sammyni Fattini",                 enabled = false, minMoney = 0},
{name = "Spaghetti Tualetti",              enabled = true,  minMoney = 50000000},
{name = "Spinny Hammy",                    enabled = false, minMoney = 0},
{name = "Spooky and Pumpky",               enabled = false, minMoney = 0},
{name = "Swag Soda",                       enabled = false, minMoney = 0},
{name = "Swaggy Bros",                     enabled = true,  minMoney = 50000000},
{name = "Tacorita Bicicleta",              enabled = false, minMoney = 0},
{name = "Tang Tang Keletang",              enabled = true,  minMoney = 50000000},
{name = "Tictac Sahur",                    enabled = true,  minMoney = 50000000},
{name = "To to to Sahur",                  enabled = false, minMoney = 0},
{name = "Torrtuginni Dragonfruitini",      enabled = false, minMoney = 0},
{name = "Tralaledon",                      enabled = true,  minMoney = 50000000},
{name = "W or L",                          enabled = true,  minMoney = 50000000},
}

-- ====================================================================
-- UTILITY FUNCTIONS
-- ====================================================================
local function formatNumberToDisplay(num)
if num >= 1000000000 then
return string.format("%.0fB", num / 1000000000)
elseif num >= 1000000 then
return string.format("%.0fM", num / 1000000)
elseif num >= 1000 then
return string.format("%.0fK", num / 1000)
else
return tostring(math.floor(num))
end
end

local function parseFormattedInput(input)
if not input or input == "" then return 0 end
local cleanInput = input:upper():gsub("%s+", "")
local num = tonumber(cleanInput:match("(%d+%.?%d*)"))
if not num then return 0 end
if cleanInput:find("B") then return num * 1000000000
elseif cleanInput:find("M") then return num * 1000000
elseif cleanInput:find("K") then return num * 1000
else return num end
end

-- ====================================================================
-- SAVE / LOAD SYSTEM
-- ====================================================================
local function safeReadFile(filename)
if not hasFileSupport then return nil end
local success, result = pcall(function() return readfile(filename) end)
return success and result or nil
end

local function safeWriteFile(filename, content)
if not hasFileSupport then return false end
local success = pcall(function() writefile(filename, content) end)
return success
end

local function safeJSONDecode(jsonString)
if not jsonString or jsonString == "" then return nil end
local success, result = pcall(function() return HttpService:JSONDecode(jsonString) end)
return success and result or nil
end

local function safeJSONEncode(data)
local success, result = pcall(function() return HttpService:JSONEncode(data) end)
return success and result or nil
end

local function loadWhitelist()
local fileContent = safeReadFile(SAVE_FILES.WHITELIST)
if not fileContent then return false end
local data = safeJSONDecode(fileContent)
if not data then return false end
if data.og and type(data.og) == "table" then
for _, brainrot in ipairs(ogBrainrots) do
if data.og[brainrot.name] and type(data.og[brainrot.name]) == "table" then
brainrot.enabled  = data.og[brainrot.name].enabled == true
brainrot.minMoney = tonumber(data.og[brainrot.name].minMoney) or 0
end
end
end
if data.secret and type(data.secret) == "table" then
for _, brainrot in ipairs(secretBrainrots) do
if data.secret[brainrot.name] and type(data.secret[brainrot.name]) == "table" then
brainrot.enabled  = data.secret[brainrot.name].enabled == true
brainrot.minMoney = tonumber(data.secret[brainrot.name].minMoney) or 0
end
end
end
return true
end

local function saveWhitelist()
local data = { og = {}, secret = {}, version = 1, lastSaved = os.time() }
for _, b in ipairs(ogBrainrots) do
data.og[b.name] = { enabled = b.enabled, minMoney = b.minMoney }
end
for _, b in ipairs(secretBrainrots) do
data.secret[b.name] = { enabled = b.enabled, minMoney = b.minMoney }
end
local json = safeJSONEncode(data)
if json then safeWriteFile(SAVE_FILES.WHITELIST, json) end
end

local function loadSettings()
local fileContent = safeReadFile(SAVE_FILES.SETTINGS)
if not fileContent then return false end
local data = safeJSONDecode(fileContent)
if not data then return false end
if type(data.autoJoinEnabled) == "boolean" then
autoJoinWasEnabledBeforeTeleport = data.autoJoinEnabled
autoJoinEnabled = false
end
if type(data.retries) == "number" then retries = math.max(1, math.floor(data.retries)) end
if type(data.minMoneyThreshold) == "number" then minMoneyThreshold = data.minMoneyThreshold end
if type(data.toggleKeybind) == "string" then
local ok, kc = pcall(function() return Enum.KeyCode[data.toggleKeybind] end)
if ok and kc then toggleKeybind = kc end
settingsData.toggleKeybind = data.toggleKeybind
end
if type(data.logExpiryTime) == "number" then
logExpiryTime = math.max(10, math.floor(data.logExpiryTime))
end
if type(data.positionX) == "number" and type(data.positionY) == "number" then
positionData.x = data.positionX
positionData.y = data.positionY
end
return true
end

local function saveSettings()
local data = {
autoJoinEnabled  = autoJoinEnabled,
retries          = retries,
minMoneyThreshold = minMoneyThreshold,
toggleKeybind    = toggleKeybind.Name,
logExpiryTime    = logExpiryTime,
positionX        = positionData.x,
positionY        = positionData.y,
version          = 1,
lastSaved        = os.time(),
}
local json = safeJSONEncode(data)
if json then safeWriteFile(SAVE_FILES.SETTINGS, json) end
end

local function loadLogs()
local fileContent = safeReadFile(SAVE_FILES.LOGS)
if not fileContent then return false end
local data = safeJSONDecode(fileContent)
if not data or type(data) ~= "table" then return false end
local currentTime = os.time()
local validLogs = {}
for _, log in ipairs(data) do
if type(log) == "table" and log.timestamp and log.jobId and log.pets then
if currentTime - log.timestamp < 120 then
table.insert(validLogs, log)
end
end
end
savedLogs = validLogs
return true
end

local function saveLogs()
local logsToSave = {}
local startIndex = math.max(1, #savedLogs - 99)
for i = startIndex, #savedLogs do table.insert(logsToSave, savedLogs[i]) end
local json = safeJSONEncode(logsToSave)
if json then safeWriteFile(SAVE_FILES.LOGS, json) end
end

-- Debounced saves
local saveDebounceTimers = { whitelist = nil, settings = nil, logs = nil }
local function debouncedSaveWhitelist()
if saveDebounceTimers.whitelist then saveDebounceTimers.whitelist:Cancel() end
saveDebounceTimers.whitelist = task.delay(1, function()
saveWhitelist(); saveDebounceTimers.whitelist = nil
end)
end
local function debouncedSaveSettings()
if saveDebounceTimers.settings then saveDebounceTimers.settings:Cancel() end
saveDebounceTimers.settings = task.delay(1, function()
saveSettings(); saveDebounceTimers.settings = nil
end)
end
local function debouncedSaveLogs()
if saveDebounceTimers.logs then saveDebounceTimers.logs:Cancel() end
saveDebounceTimers.logs = task.delay(2, function()
saveLogs(); saveDebounceTimers.logs = nil
end)
end

-- Load on startup
loadWhitelist(); loadSettings(); loadLogs()

-- ====================================================================
-- COLORS
-- ====================================================================
local C = {
BG        = Color3.fromRGB(5,    5,  12),
SURFACE   = Color3.fromRGB(11,  11,  20),
CARD      = Color3.fromRGB(16,  16,  28),
CARD2     = Color3.fromRGB(22,  22,  38),
CARD3     = Color3.fromRGB(28,  28,  48),
CYAN      = Color3.fromRGB(0,   220, 255),
CYAN_DIM  = Color3.fromRGB(0,    90, 120),
CYAN_SOFT = Color3.fromRGB(0,   170, 210),
BLUE      = Color3.fromRGB(35,  125, 255),
BLUE_DIM  = Color3.fromRGB(5,    45, 130),
BLUE_DEEP = Color3.fromRGB(8,    20,  70),
GAL_A     = Color3.fromRGB(155,  40, 255),
GAL_B     = Color3.fromRGB(255,  45, 175),
GAL_C     = Color3.fromRGB(190,  70, 255),
GAL_D     = Color3.fromRGB(55,   75, 255),
GAL_DARK  = Color3.fromRGB(10,    3,  45),
GREEN     = Color3.fromRGB(0,   255, 160),
GREEN_DIM = Color3.fromRGB(0,    65,  45),
GREEN_MID = Color3.fromRGB(0,   140,  90),
RED       = Color3.fromRGB(255,  50,  85),
RED_DIM   = Color3.fromRGB(70,    0,  20),
RED_MID   = Color3.fromRGB(160,  25,  55),
ORANGE    = Color3.fromRGB(255,  165,   0),
ORANGE_DIM= Color3.fromRGB(80,   50,   0),
GOLD      = Color3.fromRGB(255,  210,  55),
PURPLE    = Color3.fromRGB(190,   80, 255),
TXT_HI    = Color3.fromRGB(225,  242, 255),
TXT_MID   = Color3.fromRGB(90,   130, 175),
TXT_LO    = Color3.fromRGB(42,    60,  90),
TXT_CYAN  = Color3.fromRGB(0,    220, 255),
TXT_GREEN = Color3.fromRGB(0,    255, 160),
LINE      = Color3.fromRGB(20,   30,  58),
LINE2     = Color3.fromRGB(36,   50,  88),
WHITE     = Color3.new(1, 1, 1),
}

local T_BLACK  = Color3.fromRGB(0,   0,   0)
local T_WHITE  = Color3.fromRGB(255, 255, 255)
local T_WHITE2 = Color3.fromRGB(200, 225, 255)
local T_CYAN   = Color3.fromRGB(0,   220, 255)
local T_CYAN2  = Color3.fromRGB(0,   140, 200)
local T_PURP   = Color3.fromRGB(160,  60, 255)
local T_PURP2  = Color3.fromRGB(90,   20, 200)
local T_SPARK  = Color3.fromRGB(200, 240, 255)

-- ====================================================================
-- SOUND
-- ====================================================================
local notificationSound = Instance.new("Sound")
notificationSound.SoundId = "rbxassetid://7383525713"
notificationSound.Volume  = 1
notificationSound.Name    = "NotificationSound"
notificationSound.Parent  = SoundService

local function ping()
local s = Instance.new("Sound"); s.SoundId = "rbxassetid://117595964675930"
s.Volume = 0.4; s.Parent = workspace; s:Play(); game.Debris:AddItem(s, 5)
end

-- ====================================================================
-- HELPERS
-- ====================================================================
local function Corner(p, r) Instance.new("UICorner", p).CornerRadius = UDim.new(0, r or 8) end
local function Stroke(p, col, th, tr)
local s = Instance.new("UIStroke", p)
s.Color = col or C.LINE; s.Thickness = th or 1
s.Transparency = tr or 0.4; s.LineJoinMode = Enum.LineJoinMode.Round
return s
end
local function TW(obj, t, props, sty, dir)
return TweenService:Create(obj, TweenInfo.new(t,
sty or Enum.EasingStyle.Quad,
dir or Enum.EasingDirection.Out), props)
end

local function StartGalaxyGradient(label, gradient, speedMult)
speedMult = speedMult or 1
spawn(function()
local t = 0
while label and label.Parent do
t = (t + 0.007 * speedMult) % 1
local gf = 0.5 + math.sin(t * math.pi * 2) * 0.5
local galLeft = Color3.new(
T_WHITE2.R*(1-gf)+T_PURP2.R*gf,
T_WHITE2.G*(1-gf)+T_PURP2.G*gf,
T_WHITE2.B*(1-gf)+T_PURP2.B*gf)
local galRight = Color3.new(
T_CYAN.R*(1-gf)+T_PURP.R*gf,
T_CYAN.G*(1-gf)+T_PURP.G*gf,
T_CYAN.B*(1-gf)+T_PURP.B*gf)
local sweep = (t * 2.8 * speedMult) % 1
local bw = 0.22
local lo = sweep - bw/2; local hi = sweep + bw/2
local function clamp(v, mn, mx) return math.max(mn, math.min(mx, v)) end
local stops = {
ColorSequenceKeypoint.new(0,    T_WHITE),
ColorSequenceKeypoint.new(0.05, galLeft),
ColorSequenceKeypoint.new(0.50, Color3.new(
(galLeft.R+galRight.R)/2,
(galLeft.G+galRight.G)/2,
(galLeft.B+galRight.B)/2)),
ColorSequenceKeypoint.new(0.95, galRight),
ColorSequenceKeypoint.new(1,    T_PURP2),
}
if sweep > 0.05 and sweep < 0.95 then
local c1 = clamp(lo,    0.01, 0.97)
local c2 = clamp(sweep, 0.02, 0.98)
local c3 = clamp(hi,    0.03, 0.99)
local clean = {}
for _, kp in ipairs(stops) do
if math.abs(kp.Time-c1)>0.015
and math.abs(kp.Time-c2)>0.015
and math.abs(kp.Time-c3)>0.015 then
table.insert(clean, kp)
end
end
table.sort(clean, function(a, b) return a.Time < b.Time end)
table.insert(clean, ColorSequenceKeypoint.new(c1, galLeft))
table.insert(clean, ColorSequenceKeypoint.new(c2, T_SPARK))
table.insert(clean, ColorSequenceKeypoint.new(c3, galRight))
table.sort(clean, function(a, b) return a.Time < b.Time end)
pcall(function() gradient.Color = ColorSequence.new(clean) end)
else
pcall(function() gradient.Color = ColorSequence.new(stops) end)
end
task.wait(0.04)
end
end)
end

-- ====================================================================
-- GUI ROOT
-- ====================================================================
local gui = Instance.new("ScreenGui")
gui.Name = "ShadowJoinerGalaxy"; gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 999
local ok_pg = pcall(function() gui.Parent = player:WaitForChild("PlayerGui") end)
if not ok_pg then
    local ok_cg = pcall(function() gui.Parent = game:GetService("CoreGui") end)
    if not ok_cg then gui.Parent = game.CoreGui end
end
gui.Enabled = true

local mainW, mainH
if IS_MOBILE then
mainW = math.floor(math.max(310, math.min(screenW*0.93, 400)))
mainH = math.floor(math.max(380, math.min(screenH*0.54, 460)))
end
local PAD = 3

-- Galaxy border
local BorderFrame = Instance.new("Frame", gui)
BorderFrame.BackgroundColor3 = C.GAL_A
BorderFrame.BorderSizePixel = 0; BorderFrame.Active = true
Corner(BorderFrame, 14)

local bfSize, bfPos
if IS_PC then
bfSize = UDim2.fromScale(0.26, 0.42); bfPos = UDim2.fromScale(0.5, 0.5)
else
bfSize = UDim2.fromOffset(mainW+PAD*2, mainH+PAD*2)
bfPos  = UDim2.fromOffset(
math.floor((screenW-mainW-PAD*2)/2),
math.floor((screenH-mainH-PAD*2)/2))
end
BorderFrame.Size = bfSize
BorderFrame.AnchorPoint = IS_PC and Vector2.new(0.5, 0.5) or Vector2.new(0, 0)
if positionData.x then
BorderFrame.Position = UDim2.fromOffset(positionData.x, positionData.y)
BorderFrame.AnchorPoint = Vector2.new(0, 0)
else
BorderFrame.Position = bfPos
end

local bfGrad = Instance.new("UIGradient", BorderFrame)
bfGrad.Color = ColorSequence.new{
ColorSequenceKeypoint.new(0,    C.GAL_DARK),
ColorSequenceKeypoint.new(0.10, C.GAL_A),
ColorSequenceKeypoint.new(0.22, C.GAL_B),
ColorSequenceKeypoint.new(0.38, C.CYAN),
ColorSequenceKeypoint.new(0.52, C.GAL_C),
ColorSequenceKeypoint.new(0.66, C.GAL_D),
ColorSequenceKeypoint.new(0.80, C.GAL_B),
ColorSequenceKeypoint.new(1,    C.GAL_DARK),
}
bfGrad.Rotation = 0
spawn(function()
while BorderFrame and BorderFrame.Parent do
bfGrad.Rotation = (bfGrad.Rotation + 2.2) % 360; task.wait(0.02)
end
end)

-- Main panel
local Main = Instance.new("Frame", BorderFrame)
Main.Size     = UDim2.new(1, -PAD*2, 1, -PAD*2)
Main.Position = UDim2.fromOffset(PAD, PAD)
Main.BackgroundColor3 = C.BG; Main.BorderSizePixel = 0; Main.Active = true
Corner(Main, 12)

local topGlow = Instance.new("Frame", Main)
topGlow.Size = UDim2.new(1, 0, 0, 48); topGlow.BackgroundColor3 = C.GAL_A
topGlow.BackgroundTransparency = 0.92; topGlow.BorderSizePixel = 0; topGlow.ZIndex = 1
Corner(topGlow, 12)

-- Particles
local pColors = {C.GAL_A, C.GAL_B, C.GAL_C, C.GAL_D, C.CYAN,
Color3.fromRGB(210,185,255), Color3.fromRGB(255,255,255)}
local function animP(f)
local x = math.random(3, 96); local y = math.random(8, 108)
local dx = (math.random()-0.5)*0.025
local spd = math.random(IS_MOBILE and 10 or 12, IS_MOBILE and 20 or 26)
f.Position = UDim2.fromScale(x/100, y/100)
f.BackgroundTransparency = math.random(55, 80)/100
TW(f, spd, {Position=UDim2.fromScale(x/100+dx, (y/100)-1.3), BackgroundTransparency=1}, Enum.EasingStyle.Linear):Play()
task.delay(spd, function() if f and f.Parent then animP(f) end end)
end
for _ = 1, IS_MOBILE and 14 or 30 do
local f = Instance.new("Frame", Main); local sz = math.random(1, 3)
f.Size = UDim2.fromOffset(sz, sz); f.BorderSizePixel = 0
f.BackgroundColor3 = pColors[math.random(1, #pColors)]
f.BackgroundTransparency = 0.7; f.ZIndex = 2; f.Active = false; f.Selectable = false
Corner(f, 4)
task.delay(math.random(0, 40)*0.18, function() if f and f.Parent then animP(f) end end)
end

-- Drag
local dragging, dragInput, dragStart, startPos
local function setupDragOn(frame)
frame.InputBegan:Connect(function(inp)
if inp.UserInputType == Enum.UserInputType.MouseButton1
or inp.UserInputType == Enum.UserInputType.Touch then
local abs = BorderFrame.AbsolutePosition
BorderFrame.AnchorPoint = Vector2.new(0, 0)
BorderFrame.Position = UDim2.fromOffset(abs.X, abs.Y)
dragging = true; dragStart = inp.Position; startPos = BorderFrame.Position
inp.Changed:Connect(function()
if inp.UserInputState == Enum.UserInputState.End then
dragging = false
positionData.x = math.floor(BorderFrame.AbsolutePosition.X)
positionData.y = math.floor(BorderFrame.AbsolutePosition.Y)
debouncedSaveSettings()
end
end)
end
end)
frame.InputChanged:Connect(function(inp)
if inp.UserInputType == Enum.UserInputType.MouseMovement
or inp.UserInputType == Enum.UserInputType.Touch then dragInput = inp end
end)
end
UserInputService.InputChanged:Connect(function(inp)
if inp == dragInput and dragging then
local d = inp.Position - dragStart
BorderFrame.Position = UDim2.fromOffset(startPos.X.Offset+d.X, startPos.Y.Offset+d.Y)
end
end)

-- Layout
local FS = {
hero  = IS_PC and 15 or 14, sub   = IS_PC and 10 or 10,
tab   = IS_PC and 10 or 10, label = IS_PC and 11 or 11,
body  = IS_PC and 13 or 13, pet   = IS_PC and 12 or 12,
small = IS_PC and 10 or 10, micro = IS_PC and  9 or  9,
pill  = IS_PC and  9 or  9,
}
local HDR_H          = IS_MOBILE and 34 or 36
local TABBAR_H       = IS_MOBILE and 28 or 28
local TABBAR_Y       = IS_MOBILE and 38 or 40
local CONT_Y         = IS_MOBILE and 72 or 74
local BOTTOM_RESERVE = IS_MOBILE and 46 or 0
local CPAD           = IS_MOBILE and  6 or 10

-- ====================================================================
-- HEADER
-- ====================================================================
local Header = Instance.new("Frame", Main)
Header.Size = UDim2.new(1, 0, 0, HDR_H)
Header.BackgroundColor3 = C.SURFACE; Header.BorderSizePixel = 0; Header.ZIndex = 5
Corner(Header, 12)

local hdrBot = Instance.new("Frame", Header)
hdrBot.Size = UDim2.new(1, 0, 0.5, 0); hdrBot.Position = UDim2.new(0, 0, 0.5, 0)
hdrBot.BackgroundColor3 = C.SURFACE; hdrBot.BorderSizePixel = 0; hdrBot.ZIndex = 5

local hdrLine = Instance.new("Frame", Header)
hdrLine.Size = UDim2.new(1, -12, 0, 1); hdrLine.Position = UDim2.new(0, 6, 1, -1)
hdrLine.BackgroundColor3 = C.LINE2; hdrLine.BackgroundTransparency = 0.3
hdrLine.BorderSizePixel = 0; hdrLine.ZIndex = 6

local TITLE_X = IS_MOBILE and 8 or 12
local TITLE_Y = IS_MOBILE and 5 or 6
local TITLE_W = IS_MOBILE and -110 or -100
local TITLE_H = IS_MOBILE and 16 or 18

local TitleLbl = Instance.new("TextLabel", Header)
TitleLbl.Size = UDim2.new(1, TITLE_W, 0, TITLE_H)
TitleLbl.Position = UDim2.fromOffset(TITLE_X, TITLE_Y)
TitleLbl.BackgroundTransparency = 1; TitleLbl.Text = "SHADOW JOINER"
TitleLbl.Font = Enum.Font.GothamBlack; TitleLbl.TextSize = FS.hero
TitleLbl.TextColor3 = T_WHITE
TitleLbl.TextXAlignment = Enum.TextXAlignment.Left; TitleLbl.ZIndex = 6

local titleGrad = Instance.new("UIGradient", TitleLbl)
titleGrad.Rotation = 0
StartGalaxyGradient(TitleLbl, titleGrad, 1)

local titleGlow = Instance.new("Frame", Header)
titleGlow.Size = UDim2.new(1, TITLE_W, 0, 2)
titleGlow.Position = UDim2.fromOffset(TITLE_X, TITLE_Y+TITLE_H+1)
titleGlow.BackgroundColor3 = T_CYAN; titleGlow.BackgroundTransparency = 0.2
titleGlow.BorderSizePixel = 0; titleGlow.ZIndex = 6; Corner(titleGlow, 2)
local glowGrad = Instance.new("UIGradient", titleGlow)
glowGrad.Color = ColorSequence.new{
ColorSequenceKeypoint.new(0,    T_BLACK),
ColorSequenceKeypoint.new(0.15, T_CYAN2),
ColorSequenceKeypoint.new(0.40, T_CYAN),
ColorSequenceKeypoint.new(0.60, T_PURP),
ColorSequenceKeypoint.new(0.85, T_PURP2),
ColorSequenceKeypoint.new(1,    T_BLACK),
}
spawn(function()
local r = 0; local pt = 0
while titleGlow and titleGlow.Parent do
r = (r+2.0)%360; glowGrad.Rotation = r
pt = (pt+0.05)%1
local pulse = 0.15+math.abs(math.sin(pt*math.pi))*0.25
titleGlow.BackgroundTransparency = pulse
local bw = 0.96+math.sin(pt*math.pi)*0.04
titleGlow.Size = UDim2.new(bw, TITLE_W, 0, 2)
task.wait(0.04)
end
end)

local titleAccent = Instance.new("Frame", Header)
titleAccent.Size = UDim2.new(1, TITLE_W, 0, 1)
titleAccent.Position = UDim2.fromOffset(TITLE_X, TITLE_Y+TITLE_H+4)
titleAccent.BackgroundColor3 = T_PURP2; titleAccent.BackgroundTransparency = 0.55
titleAccent.BorderSizePixel = 0; titleAccent.ZIndex = 6; Corner(titleAccent, 1)

local SubLbl = Instance.new("TextLabel", Header)
SubLbl.Size = UDim2.new(0.5, 0, 0, 10)
SubLbl.Position = UDim2.fromOffset(TITLE_X, IS_MOBILE and 23 or 27)
SubLbl.BackgroundTransparency = 1; SubLbl.Text = "v1.0  ·  GALAXY EDITION"
SubLbl.Font = Enum.Font.Gotham; SubLbl.TextSize = FS.micro
SubLbl.TextColor3 = C.TXT_LO; SubLbl.TextXAlignment = Enum.TextXAlignment.Left; SubLbl.ZIndex = 6

setupDragOn(Header)

-- Status badge
local BDGW = IS_MOBILE and 58 or 62; local BDGH = IS_MOBILE and 18 or 20
local StatusBadge = Instance.new("Frame", Header)
StatusBadge.Size = UDim2.fromOffset(BDGW, BDGH)
StatusBadge.Position = UDim2.new(1, IS_MOBILE and -(BDGW+30) or -(BDGW+8), 0.5, -BDGH/2)
StatusBadge.BackgroundColor3 = C.CARD2; StatusBadge.BackgroundTransparency = 0.1
StatusBadge.BorderSizePixel = 0; StatusBadge.ZIndex = 6; Corner(StatusBadge, 9)
local bdgStroke = Stroke(StatusBadge, C.LINE2, 1.5, 0.6)

local ripple = Instance.new("Frame", StatusBadge)
ripple.Size = UDim2.fromOffset(8, 8); ripple.BackgroundColor3 = C.CYAN
ripple.BackgroundTransparency = 1; ripple.BorderSizePixel = 0; ripple.ZIndex = 5
ripple.Position = UDim2.fromOffset(6, BDGH/2-4); Corner(ripple, 8)

local SDot = Instance.new("Frame", StatusBadge)
SDot.Size = UDim2.fromOffset(7, 7); SDot.Position = UDim2.fromOffset(7, BDGH/2-3)
SDot.BackgroundColor3 = C.TXT_LO; SDot.BorderSizePixel = 0; SDot.ZIndex = 7; Corner(SDot, 4)

local STxt = Instance.new("TextLabel", StatusBadge)
STxt.Size = UDim2.new(1, -20, 1, 0); STxt.Position = UDim2.fromOffset(18, 0)
STxt.BackgroundTransparency = 1; STxt.Text = "OFF"
STxt.Font = Enum.Font.GothamBlack; STxt.TextSize = 10
STxt.TextColor3 = C.TXT_LO; STxt.TextXAlignment = Enum.TextXAlignment.Left; STxt.ZIndex = 6

-- WebSocket connection indicator (separate, right of badge)
local WSBadge = Instance.new("Frame", Header)
WSBadge.Size = UDim2.fromOffset(78, BDGH)
WSBadge.Position = UDim2.new(1, -(BDGW + 8 + 78 + 6), 0.5, -BDGH/2)
WSBadge.BackgroundColor3 = C.CARD2; WSBadge.BackgroundTransparency = 0.1
WSBadge.BorderSizePixel = 0; WSBadge.ZIndex = 6; Corner(WSBadge, 9)
Stroke(WSBadge, C.LINE2, 1.5, 0.6)

local WSDot = Instance.new("Frame", WSBadge)
WSDot.Size = UDim2.fromOffset(7, 7); WSDot.Position = UDim2.fromOffset(7, BDGH/2-3)
WSDot.BackgroundColor3 = C.RED; WSDot.BorderSizePixel = 0; WSDot.ZIndex = 7; Corner(WSDot, 4)

local WSTxt = Instance.new("TextLabel", WSBadge)
WSTxt.Size = UDim2.new(1, -20, 1, 0); WSTxt.Position = UDim2.fromOffset(18, 0)
WSTxt.BackgroundTransparency = 1; WSTxt.Text = "disconnected"
WSTxt.Font = Enum.Font.Gotham; WSTxt.TextSize = 9
WSTxt.TextColor3 = C.RED; WSTxt.TextXAlignment = Enum.TextXAlignment.Left; WSTxt.ZIndex = 6

local function updateStatus(connected)
WSDot.BackgroundColor3 = connected and C.GREEN or C.RED
WSTxt.Text = connected and "connected" or "disconnected"
WSTxt.TextColor3 = connected and C.GREEN or C.RED
end

-- Close button (mobile)
local closeBtn = Instance.new("TextButton", Header)
closeBtn.Size = UDim2.fromOffset(22, 22); closeBtn.Position = UDim2.new(1, -26, 0.5, -11)
closeBtn.BackgroundColor3 = C.CARD3; closeBtn.BackgroundTransparency = 0
closeBtn.Text = "✕"; closeBtn.TextColor3 = C.TXT_MID; closeBtn.TextSize = 8
closeBtn.Font = Enum.Font.GothamBlack; closeBtn.BorderSizePixel = 0
closeBtn.AutoButtonColor = false; closeBtn.ZIndex = 7; closeBtn.Visible = IS_MOBILE
Corner(closeBtn, 5); Stroke(closeBtn, C.LINE2, 1, 0.55)
closeBtn.MouseButton1Click:Connect(function()
TW(BorderFrame, 0.18, {Size=UDim2.fromOffset(0,0), Position=UDim2.new(0.5,0,0.5,0)},
Enum.EasingStyle.Back, Enum.EasingDirection.In):Play()
task.delay(0.2, function()
BorderFrame.Visible = false; BorderFrame.Size = bfSize; BorderFrame.Position = bfPos
end)
end)

-- Auto-join pulse
spawn(function()
while StatusBadge and StatusBadge.Parent do
if autoJoinEnabled then
TW(SDot, 0.65, {BackgroundTransparency=0.1}, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut):Play()
task.wait(0.67)
TW(SDot, 0.65, {BackgroundTransparency=0.65}, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut):Play()
task.wait(0.67)
else
SDot.BackgroundTransparency = 0; task.wait(0.3)
end
end
end)

local configToggleSetter = nil
local fabAJLbl = nil
local fabAJBtn = nil

local function setAutoJoin(on)
autoJoinEnabled = on
STxt.Text = on and "ON" or "OFF"
TW(STxt,        0.2, {TextColor3       = on and C.CYAN  or C.TXT_LO}):Play()
TW(SDot,        0.2, {BackgroundColor3 = on and C.CYAN  or C.TXT_LO}):Play()
TW(bdgStroke,   0.2, {Color=on and C.CYAN or C.LINE2, Transparency=on and 0.1 or 0.6}):Play()
TW(StatusBadge, 0.2, {BackgroundColor3 = on and Color3.fromRGB(0,28,42) or C.CARD2}):Play()
if on then
ripple.Size = UDim2.fromOffset(8, 8); ripple.Position = UDim2.fromOffset(6, BDGH/2-4)
ripple.BackgroundTransparency = 0.2
TW(ripple, 0.5, {Size=UDim2.fromOffset(26,26),
Position=UDim2.fromOffset(6-9, BDGH/2-13),
BackgroundTransparency=1}, Enum.EasingStyle.Quad, Enum.EasingDirection.Out):Play()
end
if configToggleSetter then configToggleSetter(on) end
if fabAJLbl then fabAJLbl.Text = on and "AUTO ON" or "AUTO OFF" end
if fabAJBtn then TW(fabAJBtn, 0.2, {BackgroundColor3=on and C.CYAN_DIM or C.BLUE_DIM}):Play() end
if not on then for id in pairs(spamJoining) do spamJoining[id] = false end end
debouncedSaveSettings()
end

-- ====================================================================
-- TAB BAR
-- ====================================================================
local TabBar = Instance.new("Frame", Main)
TabBar.Size = UDim2.new(1, IS_MOBILE and -12 or -20, 0, TABBAR_H)
TabBar.Position = UDim2.fromOffset(IS_MOBILE and 6 or 10, TABBAR_Y)
TabBar.BackgroundColor3 = C.SURFACE; TabBar.BorderSizePixel = 0; TabBar.ZIndex = 5
Corner(TabBar, IS_MOBILE and 8 or 7); Stroke(TabBar, C.LINE2, 1)

local tbLayout = Instance.new("UIListLayout", TabBar)
tbLayout.FillDirection = Enum.FillDirection.Horizontal
tbLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
tbLayout.Padding = UDim.new(0, 3)
local tbPad = Instance.new("UIPadding", TabBar)
tbPad.PaddingLeft = UDim.new(0, 3); tbPad.PaddingRight = UDim.new(0, 3)
tbPad.PaddingTop = UDim.new(0, 3); tbPad.PaddingBottom = UDim.new(0, 3)

local function MakeTab(label, icon, widthScale)
widthScale = widthScale or 0.24
local btn = Instance.new("TextButton", TabBar)
btn.Size = UDim2.fromScale(widthScale, 1); btn.Text = ""
btn.BackgroundColor3 = C.CARD; btn.BackgroundTransparency = 0.55
btn.BorderSizePixel = 0; btn.AutoButtonColor = false; btn.ZIndex = 5
Corner(btn, IS_MOBILE and 6 or 5)
local bs = Stroke(btn, C.LINE, 1, 0.5)
local underline = Instance.new("Frame", btn)
underline.Size = UDim2.new(0.7, 0, 0, 2); underline.Position = UDim2.new(0.15, 0, 1, -2)
underline.BackgroundColor3 = C.CYAN; underline.BorderSizePixel = 0
underline.BackgroundTransparency = 1; underline.ZIndex = 6; Corner(underline, 1)
local row = Instance.new("Frame", btn)
row.Size = UDim2.new(1, 0, 1, 0); row.BackgroundTransparency = 1; row.ZIndex = 5; row.Active = false
local ic = Instance.new("TextLabel", row)
ic.Size = UDim2.fromOffset(14, 14); ic.Position = UDim2.new(0, 4, 0.5, -7)
ic.BackgroundTransparency = 1; ic.Text = icon
ic.Font = Enum.Font.GothamBold; ic.TextSize = FS.tab; ic.TextColor3 = C.TXT_MID; ic.ZIndex = 5
local lbl = Instance.new("TextLabel", row)
lbl.Size = UDim2.new(1, -20, 1, 0); lbl.Position = UDim2.fromOffset(18, 0)
lbl.BackgroundTransparency = 1; lbl.Text = label
lbl.Font = Enum.Font.GothamBold; lbl.TextSize = FS.tab; lbl.TextColor3 = C.TXT_MID; lbl.ZIndex = 5
return btn, lbl, bs, ic, underline
end

local btnE, lblE, bsE, icE, ulE = MakeTab("EVENTS", "⚡", 0.245)
local btnF, lblF, bsF, icF, ulF = MakeTab("OG",     "◆", 0.18)
local btnS, lblS, bsS, icS, ulS = MakeTab("SECRET", "★", 0.245)
local btnC, lblC, bsC, icC, ulC = MakeTab("CONFIG", "⚙", 0.245)

-- ====================================================================
-- CONTENT AREA
-- ====================================================================
local Content = Instance.new("Frame", Main)
Content.Size = UDim2.new(1, -CPAD*2, 1, -(CONT_Y+CPAD+BOTTOM_RESERVE))
Content.Position = UDim2.fromOffset(CPAD, CONT_Y)
Content.BackgroundTransparency = 1; Content.ClipsDescendants = true; Content.ZIndex = 4

local function MakeSection()
local sec = Instance.new("Frame", Content)
sec.Size = UDim2.new(1, 0, 1, 0); sec.BackgroundTransparency = 1; sec.Visible = false; sec.ZIndex = 4
local sc = Instance.new("ScrollingFrame", sec)
sc.Size = UDim2.new(1, 0, 1, 0); sc.BackgroundTransparency = 1; sc.BorderSizePixel = 0
sc.ScrollBarThickness = 3; sc.ScrollBarImageColor3 = C.CYAN_DIM
sc.CanvasSize = UDim2.fromScale(0, 0); sc.ZIndex = 4
sc.ScrollingDirection = Enum.ScrollingDirection.Y
local lay = Instance.new("UIListLayout", sc)
lay.SortOrder = Enum.SortOrder.LayoutOrder; lay.Padding = UDim.new(0, 5)
lay:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
sc.CanvasSize = UDim2.fromOffset(0, lay.AbsoluteContentSize.Y + 10)
end)
return sec, sc
end

local function MakeCard(parent, h)
local f = Instance.new("Frame", parent)
f.Size = UDim2.new(1, 0, 0, h or 44); f.BackgroundColor3 = C.CARD
f.BackgroundTransparency = 0; f.BorderSizePixel = 0; f.ZIndex = 5; Corner(f, 9)
local cg = Instance.new("UIGradient", f)
cg.Color = ColorSequence.new{
ColorSequenceKeypoint.new(0, Color3.fromRGB(22,22,40)),
ColorSequenceKeypoint.new(1, Color3.fromRGB(14,14,24)),
}; cg.Rotation = 0
return f, Stroke(f, C.LINE, 1, 0.4)
end

local function MakeToggle(parent, text, note, val, cb)
local h = IS_MOBILE and 44 or 42
local card, _ = MakeCard(parent, h)
local lbl = Instance.new("TextLabel", card)
lbl.Size = UDim2.new(1, -(IS_MOBILE and 68 or 62), 0, 16)
lbl.Position = UDim2.fromOffset(12, IS_MOBILE and 8 or 7)
lbl.BackgroundTransparency = 1; lbl.Text = text
lbl.Font = Enum.Font.GothamBold; lbl.TextSize = FS.label
lbl.TextColor3 = C.TXT_HI; lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.ZIndex = 5
if note then
local nl = Instance.new("TextLabel", card)
nl.Size = UDim2.new(1, -(IS_MOBILE and 68 or 62), 0, 12)
nl.Position = UDim2.fromOffset(12, IS_MOBILE and 26 or 22)
nl.BackgroundTransparency = 1; nl.Text = note
nl.Font = Enum.Font.Gotham; nl.TextSize = FS.micro
nl.TextColor3 = C.TXT_LO; nl.TextXAlignment = Enum.TextXAlignment.Left; nl.ZIndex = 5
end
local TW2 = 40; local TH2 = 22
local tog = Instance.new("TextButton", card)
tog.Size = UDim2.fromOffset(TW2, TH2); tog.Position = UDim2.new(1, -(TW2+10), 0.5, -TH2/2)
tog.BackgroundColor3 = val and C.CYAN or C.LINE2
tog.BorderSizePixel = 0; tog.Text = ""; tog.AutoButtonColor = false; tog.ZIndex = 6; Corner(tog, 11)
local KS = 16
local knob = Instance.new("Frame", tog)
knob.Size = UDim2.fromOffset(KS, KS); knob.BackgroundColor3 = C.WHITE
knob.BorderSizePixel = 0; knob.ZIndex = 7; Corner(knob, 8)
local function kOn() return UDim2.new(1, -(KS+3), 0.5, -KS/2) end
local function kOff() return UDim2.fromOffset(3, 3) end
knob.Position = val and kOn() or kOff()
local cur = val
local function externalSet(s)
cur = s
TW(tog, 0.15, {BackgroundColor3=s and C.CYAN or C.LINE2}):Play()
TW(knob, 0.15, {Position=s and kOn() or kOff()}, Enum.EasingStyle.Back):Play()
end
tog.MouseButton1Click:Connect(function()
cur = not cur
TW(tog, 0.2, {BackgroundColor3=cur and C.CYAN or C.LINE2}):Play()
TW(knob, 0.2, {Position=cur and kOn() or kOff()}, Enum.EasingStyle.Back):Play()
if cb then cb(cur) end
end)
return card, externalSet
end

local function MakeInput(parent, ltext, ph, def)
local h = IS_MOBILE and 56 or 54
local card, _ = MakeCard(parent, h)
local ll = Instance.new("TextLabel", card)
ll.Size = UDim2.new(1, -20, 0, 13); ll.Position = UDim2.fromOffset(12, 6)
ll.BackgroundTransparency = 1; ll.Text = ltext
ll.Font = Enum.Font.Gotham; ll.TextSize = FS.micro; ll.TextColor3 = C.TXT_MID
ll.TextXAlignment = Enum.TextXAlignment.Left; ll.ZIndex = 5
local box = Instance.new("TextBox", card)
box.Size = UDim2.new(1, -24, 0, 26); box.Position = UDim2.fromOffset(12, 22)
box.BackgroundColor3 = C.SURFACE; box.BackgroundTransparency = 0.15
box.BorderSizePixel = 0; box.Text = def or ""; box.PlaceholderText = ph or ""
box.TextColor3 = C.TXT_HI; box.PlaceholderColor3 = C.TXT_LO
box.TextSize = FS.small; box.Font = Enum.Font.Gotham
box.ClearTextOnFocus = false; box.ZIndex = 6; Corner(box, 6)
local bs = Stroke(box, C.LINE, 1, 0.5)
box.Focused:Connect(function()   TW(bs, 0.18, {Color=C.CYAN, Transparency=0.1}):Play() end)
box.FocusLost:Connect(function() TW(bs, 0.18, {Color=C.LINE, Transparency=0.5}):Play() end)
return card, box
end

local function SecHdr(parent, txt, order)
local f = Instance.new("Frame", parent)
f.Size = UDim2.new(1, 0, 0, 22); f.BackgroundTransparency = 1; f.LayoutOrder = order; f.ZIndex = 5
local bar = Instance.new("Frame", f)
bar.Size = UDim2.new(0, 3, 0, 12); bar.Position = UDim2.new(0, 0, 0.5, -6)
bar.BackgroundColor3 = C.CYAN; bar.BorderSizePixel = 0; bar.ZIndex = 5; Corner(bar, 2)
local l = Instance.new("TextLabel", f)
l.Size = UDim2.new(1, -12, 1, 0); l.Position = UDim2.fromOffset(10, 0)
l.BackgroundTransparency = 1; l.Text = txt
l.Font = Enum.Font.GothamBlack; l.TextSize = FS.sub; l.TextColor3 = C.TXT_CYAN
l.TextXAlignment = Enum.TextXAlignment.Left; l.ZIndex = 5
return f
end

-- ====================================================================
-- EVENTS TAB
-- ====================================================================
local Events, EvtScroll = MakeSection()
local joinerLogs = {}

-- Live Events header with galaxy gradient
local evtHdr = Instance.new("Frame", EvtScroll)
evtHdr.Size = UDim2.new(1, 0, 0, 28); evtHdr.BackgroundTransparency = 1
evtHdr.LayoutOrder = 1; evtHdr.ZIndex = 5

local evtBar = Instance.new("Frame", evtHdr)
evtBar.Size = UDim2.new(0, 3, 0, 14); evtBar.Position = UDim2.new(0, 0, 0.5, -7)
evtBar.BackgroundColor3 = C.CYAN; evtBar.BorderSizePixel = 0; evtBar.ZIndex = 6; Corner(evtBar, 2)

local EvtCount = Instance.new("TextLabel", evtHdr)
EvtCount.Size = UDim2.new(1, -10, 1, 0)
EvtCount.Position = UDim2.fromOffset(10, 0)
EvtCount.BackgroundTransparency = 1; EvtCount.Text = "LIVE EVENTS  ·  0"
EvtCount.Font = Enum.Font.GothamBlack; EvtCount.TextSize = FS.label+1
EvtCount.TextColor3 = T_WHITE
EvtCount.TextXAlignment = Enum.TextXAlignment.Left; EvtCount.ZIndex = 5

local evtGrad = Instance.new("UIGradient", EvtCount)
evtGrad.Rotation = 0
StartGalaxyGradient(EvtCount, evtGrad, 1.4)

local evtUnderline = Instance.new("Frame", evtHdr)
evtUnderline.Size = UDim2.new(0.55, 0, 0, 1)
evtUnderline.Position = UDim2.fromOffset(10, 26)
evtUnderline.BackgroundColor3 = C.CYAN; evtUnderline.BackgroundTransparency = 0.6
evtUnderline.BorderSizePixel = 0; evtUnderline.ZIndex = 5; Corner(evtUnderline, 1)
local evtULGrad = Instance.new("UIGradient", evtUnderline)
evtULGrad.Color = ColorSequence.new{
ColorSequenceKeypoint.new(0,   T_BLACK),
ColorSequenceKeypoint.new(0.3, T_CYAN),
ColorSequenceKeypoint.new(0.7, T_PURP),
ColorSequenceKeypoint.new(1,   T_BLACK),
}
spawn(function()
local r = 0
while evtUnderline and evtUnderline.Parent do
r = (r+1.5)%360; evtULGrad.Rotation = r; task.wait(0.04)
end
end)

-- Top controls row
local ctrlCard, _ = MakeCard(EvtScroll, 36)
ctrlCard.LayoutOrder = 2

local autoJoinLbl = Instance.new("TextLabel", ctrlCard)
autoJoinLbl.Size = UDim2.new(0, 65, 1, 0); autoJoinLbl.Position = UDim2.fromOffset(8, 0)
autoJoinLbl.BackgroundTransparency = 1; autoJoinLbl.Text = "autojoin"
autoJoinLbl.TextColor3 = C.TXT_MID; autoJoinLbl.TextSize = FS.small
autoJoinLbl.Font = Enum.Font.GothamBold; autoJoinLbl.TextXAlignment = Enum.TextXAlignment.Left; autoJoinLbl.ZIndex = 6

local retriesLbl = Instance.new("TextLabel", ctrlCard)
retriesLbl.Size = UDim2.new(0, 40, 1, 0); retriesLbl.Position = UDim2.fromOffset(150, 0)
retriesLbl.BackgroundTransparency = 1; retriesLbl.Text = "retries"
retriesLbl.TextColor3 = C.TXT_MID; retriesLbl.TextSize = FS.small
retriesLbl.Font = Enum.Font.Gotham; retriesLbl.TextXAlignment = Enum.TextXAlignment.Left; retriesLbl.ZIndex = 6

local retriesBox = Instance.new("TextBox", ctrlCard)
retriesBox.Size = UDim2.fromOffset(50, 22); retriesBox.Position = UDim2.new(0, 194, 0.5, -11)
retriesBox.BackgroundColor3 = C.SURFACE; retriesBox.BackgroundTransparency = 0.15
retriesBox.BorderSizePixel = 0; retriesBox.Text = tostring(retries)
retriesBox.TextColor3 = C.CYAN; retriesBox.TextSize = FS.small
retriesBox.Font = Enum.Font.GothamBold; retriesBox.TextXAlignment = Enum.TextXAlignment.Center
retriesBox.ZIndex = 6; Corner(retriesBox, 5)
Stroke(retriesBox, C.LINE2, 1, 0.4)

retriesBox.FocusLost:Connect(function()
local num = tonumber(retriesBox.Text)
if num and num >= 1 then
retries = math.floor(num); retriesBox.Text = tostring(retries)
debouncedSaveSettings()
else
retriesBox.Text = tostring(retries)
end
end)

local clearBtn = Instance.new("TextButton", ctrlCard)
clearBtn.Size = UDim2.fromOffset(50, 22); clearBtn.Position = UDim2.new(1, -60, 0.5, -11)
clearBtn.BackgroundColor3 = C.RED_DIM; clearBtn.BackgroundTransparency = 0.1
clearBtn.Text = "CLEAR"; clearBtn.TextColor3 = C.RED; clearBtn.TextSize = FS.micro
clearBtn.Font = Enum.Font.GothamBold; clearBtn.BorderSizePixel = 0; clearBtn.AutoButtonColor = false; clearBtn.ZIndex = 6
Corner(clearBtn, 5); Stroke(clearBtn, C.RED, 1, 0.4)

-- Toggle for autojoin (small pill)
local AJTogW = 40; local AJTogH = 20
local AJTog = Instance.new("TextButton", ctrlCard)
AJTog.Size = UDim2.fromOffset(AJTogW, AJTogH); AJTog.Position = UDim2.new(0, 78, 0.5, -AJTogH/2)
AJTog.BackgroundColor3 = C.LINE2; AJTog.BorderSizePixel = 0; AJTog.Text = ""; AJTog.AutoButtonColor = false; AJTog.ZIndex = 6
Corner(AJTog, 11)
local AJKnob = Instance.new("Frame", AJTog)
AJKnob.Size = UDim2.fromOffset(16, 16); AJKnob.Position = UDim2.fromOffset(2, 2)
AJKnob.BackgroundColor3 = C.WHITE; AJKnob.BorderSizePixel = 0; AJKnob.ZIndex = 7; Corner(AJKnob, 8)

AJTog.MouseButton1Click:Connect(function()
setAutoJoin(not autoJoinEnabled)
TW(AJTog, 0.2, {BackgroundColor3 = autoJoinEnabled and C.CYAN or C.LINE2}):Play()
TW(AJKnob, 0.2, {Position = autoJoinEnabled and UDim2.new(1,-18,0,2) or UDim2.fromOffset(2,2)}, Enum.EasingStyle.Back):Play()
end)

-- Min money
local minMonCard, _ = MakeCard(EvtScroll, 42)
minMonCard.LayoutOrder = 3

local minMonLbl = Instance.new("TextLabel", minMonCard)
minMonLbl.Size = UDim2.new(0.5, 0, 0, 14); minMonLbl.Position = UDim2.fromOffset(10, 4)
minMonLbl.BackgroundTransparency = 1; minMonLbl.Text = "Min Money Filter"
minMonLbl.TextColor3 = C.TXT_HI; minMonLbl.TextSize = FS.small
minMonLbl.Font = Enum.Font.GothamBold; minMonLbl.TextXAlignment = Enum.TextXAlignment.Left; minMonLbl.ZIndex = 6

local minMonBox = Instance.new("TextBox", minMonCard)
minMonBox.Size = UDim2.fromOffset(110, 22); minMonBox.Position = UDim2.fromOffset(10, 18)
minMonBox.BackgroundColor3 = C.SURFACE; minMonBox.BackgroundTransparency = 0.15
minMonBox.BorderSizePixel = 0; minMonBox.Text = formatNumberToDisplay(minMoneyThreshold)
minMonBox.PlaceholderText = "e.g. 50M, 1B, 0"
minMonBox.TextColor3 = C.CYAN; minMonBox.PlaceholderColor3 = C.TXT_LO
minMonBox.TextSize = FS.small; minMonBox.Font = Enum.Font.Gotham
minMonBox.ClearTextOnFocus = false; minMonBox.ZIndex = 6; Corner(minMonBox, 5)
Stroke(minMonBox, C.LINE2, 1, 0.4)

local minMonClearBtn = Instance.new("TextButton", minMonCard)
minMonClearBtn.Size = UDim2.fromOffset(50, 22); minMonClearBtn.Position = UDim2.fromOffset(126, 18)
minMonClearBtn.BackgroundColor3 = C.BLUE_DIM; minMonClearBtn.BackgroundTransparency = 0.1
minMonClearBtn.Text = "Clear"; minMonClearBtn.TextColor3 = C.TXT_HI; minMonClearBtn.TextSize = FS.micro
minMonClearBtn.Font = Enum.Font.GothamBold; minMonClearBtn.BorderSizePixel = 0; minMonClearBtn.AutoButtonColor = false; minMonClearBtn.ZIndex = 6
Corner(minMonClearBtn, 5)

minMonBox.FocusLost:Connect(function()
local parsed = parseFormattedInput(minMonBox.Text)
minMoneyThreshold = parsed
minMonBox.Text = formatNumberToDisplay(minMoneyThreshold)
debouncedSaveSettings()
end)
minMonClearBtn.MouseButton1Click:Connect(function()
minMoneyThreshold = 0; minMonBox.Text = "0"
debouncedSaveSettings()
end)

local noEventsLbl = Instance.new("TextLabel", EvtScroll)
noEventsLbl.Size = UDim2.new(1, 0, 0, 30); noEventsLbl.BackgroundTransparency = 1
noEventsLbl.Text = "no events yet"; noEventsLbl.TextColor3 = C.TXT_LO
noEventsLbl.TextSize = FS.small; noEventsLbl.Font = Enum.Font.Gotham
noEventsLbl.LayoutOrder = 99; noEventsLbl.ZIndex = 5

local function refreshCount()
local n = 0
for _, e in ipairs(joinerLogs) do if e and e.Parent then n = n+1 end end
EvtCount.Text = string.format("LIVE EVENTS  ·  %d", n)
noEventsLbl.Visible = (n == 0)
end

-- ====================================================================
-- FILTER LOGIC (whitelist check)
-- ====================================================================
local function parseMoneyValue(moneyStr)
if not moneyStr then return 0 end
local num = tonumber(string.match(moneyStr, "(%d+%.?%d*)"))
if not num then return 0 end
local u = moneyStr:upper()
if u:find("K") then return num / 1000
elseif u:find("M") then return num
elseif u:find("B") then return num * 1000
end
return num
end

local function isPetWhitelisted(petName, petMoney)
local moneyValueM = parseMoneyValue(petMoney)
local minM = minMoneyThreshold / 1000000
if moneyValueM < minM then return false end

for _, brainrot in ipairs(ogBrainrots) do
    if brainrot.enabled and petName:lower():find(brainrot.name:lower(), 1, true) then
        if moneyValueM >= brainrot.minMoney / 1000000 then return true end
    end
end
for _, brainrot in ipairs(secretBrainrots) do
    if brainrot.enabled and petName:lower():find(brainrot.name:lower(), 1, true) then
        if moneyValueM >= brainrot.minMoney / 1000000 then return true end
    end
end
return false

end

-- ====================================================================
-- SHOW JOIN NOTIFICATION (toast)
-- ====================================================================
local function showJoinNotification(petName, money)
local notif = Instance.new("Frame", gui)
notif.Size = UDim2.new(0, 380, 0, 48)
notif.Position = UDim2.new(0.5, -190, 0, -60)
notif.BackgroundColor3 = C.BG; notif.BorderSizePixel = 0; notif.ZIndex = 2000
Corner(notif, 8); Stroke(notif, C.CYAN, 1.5, 0.2)
local bar = Instance.new("Frame", notif)
bar.Size = UDim2.new(0, 3, 1, 0); bar.BackgroundColor3 = C.CYAN; bar.BorderSizePixel = 0; bar.ZIndex = 2001
Corner(bar, 3)
local txt = Instance.new("TextLabel", notif)
txt.Size = UDim2.new(1, -18, 1, 0); txt.Position = UDim2.fromOffset(12, 0)
txt.BackgroundTransparency = 1; txt.Text = "✓ Joined " .. petName .. " — " .. money
txt.TextColor3 = C.TXT_HI; txt.TextSize = FS.label; txt.Font = Enum.Font.GothamBold
txt.TextXAlignment = Enum.TextXAlignment.Left; txt.ZIndex = 2001
notif:TweenPosition(UDim2.new(0.5, -190, 0, 18), Enum.EasingDirection.Out, Enum.EasingStyle.Back, 0.4, true)
spawn(function()
task.wait(3)
notif:TweenPosition(UDim2.new(0.5, -190, 0, -60), Enum.EasingDirection.In, Enum.EasingStyle.Quad, 0.3, true)
task.wait(0.3); notif:Destroy()
end)
end

-- ====================================================================
-- CORE: CREATE EVENT ENTRY
-- ====================================================================
local function joinJob(jobId)
local success = pcall(function()
TeleportService:TeleportToPlaceInstance(game.PlaceId, jobId, Players.LocalPlayer)
end)
return success
end

local function startSpamJoin(jobId, button)
if spamJoining[jobId] then
spamJoining[jobId] = false
button.Text = "SPAM"; button.TextColor3 = C.TXT_MID
TW(button, 0.18, {BackgroundColor3=C.CARD2}):Play()
return
end
spamJoining[jobId] = true
button.Text = "STOP"; button.TextColor3 = C.RED
TW(button, 0.18, {BackgroundColor3=C.RED_DIM}):Play()
spawn(function()
local attempts = 0
while spamJoining[jobId] and attempts < retries do
attempts = attempts + 1
pcall(function()
TeleportService:TeleportToPlaceInstance(game.PlaceId, jobId, Players.LocalPlayer)
end)
task.wait(0.1)
end
if spamJoining[jobId] then
spamJoining[jobId] = false
button.Text = "SPAM"; button.TextColor3 = C.TXT_MID
TW(button, 0.18, {BackgroundColor3=C.CARD2}):Play()
end
end)
end

local function createJobEntry(petsData, jobId, showNotif)
if not jobId or not petsData or #petsData == 0 then return end

-- Filter to whitelisted pets
local whitelistedPets = {}
for _, petData in ipairs(petsData) do
    if isPetWhitelisted(petData.name, petData.money) then
        table.insert(whitelistedPets, petData)
    end
end
if #whitelistedPets == 0 then return end

-- Find highest value pet
local highestPet = whitelistedPets[1]
for _, petData in ipairs(whitelistedPets) do
    if parseMoneyValue(petData.money) > parseMoneyValue(highestPet.money) then
        highestPet = petData
    end
end

local petNamesList = {}
for _, petData in ipairs(whitelistedPets) do table.insert(petNamesList, petData.name) end
local allPetNames = table.concat(petNamesList, ", ")

jobCount = jobCount + 1

-- Save to logs
table.insert(savedLogs, { pets = whitelistedPets, jobId = jobId, timestamp = os.time() })
debouncedSaveLogs()

if showNotif ~= false then
    showJoinNotification(highestPet.name, highestPet.money)
end

ping()
if SoundService:FindFirstChild("NotificationSound") then
    SoundService.NotificationSound:Play()
end

-- Build card
local EH = 76; local BW = IS_MOBILE and 80 or 84
local BTH = 26; local PAD2 = 12; local GAP = BW + 8

local card, csk = MakeCard(EvtScroll, EH)
card.LayoutOrder = jobCount + 10

local entryData = { frame = card, expiryThread = nil }
activeLogEntries[jobId] = entryData

local function startExpiryTimer()
    if entryData.expiryThread then task.cancel(entryData.expiryThread) end
    entryData.expiryThread = task.delay(logExpiryTime, function()
        if card and card.Parent then
            card:Destroy()
            jobCount = math.max(0, jobCount - 1)
            activeLogEntries[jobId] = nil
            refreshCount()
        end
    end)
end
startExpiryTimer()

-- Flash accent on new entry
TW(csk, 0.07, {Color=C.CYAN, Transparency=0}):Play()
task.delay(0.6, function() TW(csk, 0.8, {Color=C.LINE, Transparency=0.45}):Play() end)

local accent = Instance.new("Frame", card)
accent.Size = UDim2.new(0, 3, 1, -14); accent.Position = UDim2.fromOffset(0, 7)
accent.BackgroundColor3 = C.CYAN; accent.BorderSizePixel = 0; accent.ZIndex = 6; Corner(accent, 2)

-- Pet name
local petLbl = Instance.new("TextLabel", card)
petLbl.Size = UDim2.new(1, -GAP, 0, 22); petLbl.Position = UDim2.fromOffset(PAD2, 4)
petLbl.BackgroundTransparency = 1; petLbl.Text = highestPet.name .. " — " .. highestPet.money
petLbl.TextColor3 = C.WHITE; petLbl.TextSize = FS.body + 2
petLbl.Font = Enum.Font.GothamBlack
petLbl.TextXAlignment = Enum.TextXAlignment.Left
petLbl.TextTruncate = Enum.TextTruncate.AtEnd; petLbl.ZIndex = 6

-- All pets
local allLbl = Instance.new("TextLabel", card)
allLbl.Size = UDim2.new(1, -GAP, 0, 26); allLbl.Position = UDim2.fromOffset(PAD2, 28)
allLbl.BackgroundTransparency = 1; allLbl.Text = "All: " .. allPetNames
allLbl.TextColor3 = C.TXT_MID; allLbl.TextSize = FS.small - 1
allLbl.Font = Enum.Font.Gotham; allLbl.TextXAlignment = Enum.TextXAlignment.Left
allLbl.TextWrapped = true; allLbl.TextYAlignment = Enum.TextYAlignment.Top; allLbl.ZIndex = 6

-- Job ID
local idStr = tostring(jobId)
local jobLbl = Instance.new("TextLabel", card)
jobLbl.Size = UDim2.new(1, -GAP, 0, 12); jobLbl.Position = UDim2.fromOffset(PAD2, 58)
jobLbl.BackgroundTransparency = 1
jobLbl.Text = (#idStr > 24 and idStr:sub(1, 24).."…" or idStr)
jobLbl.TextColor3 = C.TXT_LO; jobLbl.TextSize = FS.micro
jobLbl.Font = Enum.Font.Gotham; jobLbl.TextXAlignment = Enum.TextXAlignment.Left; jobLbl.ZIndex = 6

-- Button container
local bCon = Instance.new("Frame", card)
bCon.Size = UDim2.fromOffset(BW, EH-8); bCon.Position = UDim2.new(1, -(BW+4), 0, 4)
bCon.BackgroundTransparency = 1; bCon.ZIndex = 6

-- JOIN button
local jBtn = Instance.new("TextButton", bCon)
jBtn.Size = UDim2.new(1, 0, 0, BTH); jBtn.BackgroundColor3 = C.BLUE
jBtn.BackgroundTransparency = 0.05; jBtn.Text = "▶  JOIN"
jBtn.TextColor3 = C.TXT_HI; jBtn.TextSize = FS.small+1
jBtn.Font = Enum.Font.GothamBold; jBtn.BorderSizePixel = 0; jBtn.AutoButtonColor = false; jBtn.ZIndex = 6
Corner(jBtn, 7); Stroke(jBtn, C.CYAN, 1, 0.3)
jBtn.MouseButton1Click:Connect(function()
    TW(jBtn, 0.1, {BackgroundColor3=C.CYAN}):Play()
    task.delay(0.2, function() TW(jBtn, 0.2, {BackgroundColor3=C.BLUE}):Play() end)
    startExpiryTimer()
    joinJob(jobId)
end)

-- SPAM button
local sBtn = Instance.new("TextButton", bCon)
sBtn.Size = UDim2.new(1, 0, 0, BTH); sBtn.Position = UDim2.fromOffset(0, BTH+4)
sBtn.BackgroundColor3 = C.CARD2; sBtn.BackgroundTransparency = 0.1
sBtn.Text = "SPAM"; sBtn.TextColor3 = C.TXT_MID; sBtn.TextSize = FS.small
sBtn.Font = Enum.Font.GothamBlack; sBtn.BorderSizePixel = 0; sBtn.AutoButtonColor = false; sBtn.ZIndex = 6
Corner(sBtn, 7); Stroke(sBtn, C.LINE2, 1, 0.55)
sBtn.MouseButton1Click:Connect(function()
    startExpiryTimer()
    startSpamJoin(jobId, sBtn)
end)

-- COPY button
local cBtn = Instance.new("TextButton", bCon)
cBtn.Size = UDim2.new(1, 0, 0, BTH); cBtn.Position = UDim2.fromOffset(0, (BTH+4)*2)
cBtn.BackgroundColor3 = C.CARD3; cBtn.BackgroundTransparency = 0.1
cBtn.Text = "📋  COPY"; cBtn.TextColor3 = C.TXT_MID; cBtn.TextSize = FS.micro
cBtn.Font = Enum.Font.GothamBold; cBtn.BorderSizePixel = 0; cBtn.AutoButtonColor = false; cBtn.ZIndex = 6
Corner(cBtn, 7)
cBtn.MouseButton1Click:Connect(function()
    pcall(function()
        if setclipboard then setclipboard(tostring(jobId))
        elseif toclipboard then toclipboard(tostring(jobId)) end
    end)
    cBtn.Text = "✓  COPIED"; cBtn.TextColor3 = C.GREEN
    TW(cBtn, 0.2, {BackgroundColor3=C.GREEN_DIM}):Play()
    task.delay(1, function()
        cBtn.Text = "📋  COPY"; cBtn.TextColor3 = C.TXT_MID
        TW(cBtn, 0.2, {BackgroundColor3=C.CARD3}):Play()
    end)
end)

table.insert(joinerLogs, 1, card)
if #joinerLogs > 30 then
    local old = table.remove(joinerLogs)
    if old and old.Parent then old:Destroy() end
end
refreshCount()

-- Auto-join
if autoJoinEnabled then
    spawn(function()
        task.wait(0.3)
        local attempts = 0
        while attempts < retries do
            attempts = attempts + 1
            local ok = joinJob(jobId)
            if ok then totalJoined = totalJoined + 1; break end
            task.wait(0.5)
        end
    end)
end

end

-- Clear button
clearBtn.MouseButton1Click:Connect(function()
for jid, entryData in pairs(activeLogEntries) do
if entryData.expiryThread then task.cancel(entryData.expiryThread) end
if entryData.frame and entryData.frame.Parent then entryData.frame:Destroy() end
end
activeLogEntries = {}
joinerLogs = {}
for id in pairs(spamJoining) do spamJoining[id] = false end
savedLogs = {}; saveLogs()
jobCount = 0; refreshCount()
end)

-- ====================================================================
-- OG BRAINROT TAB
-- ====================================================================
local OGSection, OGScroll = MakeSection()

local function buildBrainrotTab(scroll, brainrotList, catName)
-- Search bar
local sbCard = Instance.new("Frame", scroll)
sbCard.Size = UDim2.new(1, 0, 0, 36); sbCard.BackgroundTransparency = 1; sbCard.LayoutOrder = 1

local searchBox = Instance.new("TextBox", sbCard)
searchBox.Size = UDim2.new(1, 0, 0, 28); searchBox.Position = UDim2.fromOffset(0, 4)
searchBox.BackgroundColor3 = C.CARD2; searchBox.BackgroundTransparency = 0
searchBox.BorderSizePixel = 0; searchBox.PlaceholderText = "search pets..."
searchBox.PlaceholderColor3 = C.TXT_LO; searchBox.Text = ""
searchBox.TextColor3 = C.TXT_HI; searchBox.TextSize = FS.small; searchBox.Font = Enum.Font.Gotham
searchBox.ClearTextOnFocus = false; searchBox.ZIndex = 5; Corner(searchBox, 8)
Stroke(searchBox, C.LINE2, 1, 0.4)

local entries = {}

for pi, brainrot in ipairs(brainrotList) do
    local row = Instance.new("Frame", scroll)
    row.Size = UDim2.new(1, 0, 0, 36); row.BackgroundColor3 = C.CARD
    row.BackgroundTransparency = 0; row.BorderSizePixel = 0; row.LayoutOrder = pi+1; row.ZIndex = 5
    Corner(row, 8); Stroke(row, C.LINE, 1, 0.55)

    local dot = Instance.new("Frame", row)
    dot.Size = UDim2.fromOffset(6, 6); dot.Position = UDim2.new(0, 8, 0.5, -3)
    dot.BackgroundColor3 = brainrot.enabled and C.GREEN or C.TXT_LO
    dot.BorderSizePixel = 0; dot.ZIndex = 6; Corner(dot, 3)

    local nm = Instance.new("TextLabel", row)
    nm.Size = UDim2.new(1, -160, 1, 0); nm.Position = UDim2.fromOffset(20, 0)
    nm.BackgroundTransparency = 1; nm.Text = brainrot.name
    nm.TextColor3 = brainrot.enabled and C.TXT_HI or C.TXT_MID
    nm.TextSize = FS.pet; nm.Font = Enum.Font.GothamBold
    nm.TextXAlignment = Enum.TextXAlignment.Left; nm.ZIndex = 6

    local minMonInput = Instance.new("TextBox", row)
    minMonInput.Size = UDim2.fromOffset(52, 22); minMonInput.Position = UDim2.new(1, -102, 0.5, -11)
    minMonInput.BackgroundColor3 = C.SURFACE; minMonInput.BackgroundTransparency = 0.2
    minMonInput.BorderSizePixel = 0; minMonInput.Text = formatNumberToDisplay(brainrot.minMoney)
    minMonInput.PlaceholderText = "0"; minMonInput.TextColor3 = C.TXT_MID
    minMonInput.PlaceholderColor3 = C.TXT_LO; minMonInput.TextSize = FS.micro; minMonInput.Font = Enum.Font.Gotham
    minMonInput.TextXAlignment = Enum.TextXAlignment.Center; minMonInput.ClearTextOnFocus = false
    minMonInput.ZIndex = 6; Corner(minMonInput, 5)
    Stroke(minMonInput, C.LINE2, 1, 0.5)
    minMonInput.FocusLost:Connect(function()
        local v = parseFormattedInput(minMonInput.Text)
        brainrot.minMoney = v; minMonInput.Text = formatNumberToDisplay(v)
        debouncedSaveWhitelist()
    end)

    local togBtn = Instance.new("TextButton", row)
    togBtn.Size = UDim2.fromOffset(44, 22); togBtn.Position = UDim2.new(1, -48, 0.5, -11)
    togBtn.BackgroundColor3 = brainrot.enabled and C.BLUE or C.CARD3
    togBtn.BackgroundTransparency = 0.05; togBtn.BorderSizePixel = 0
    togBtn.Text = brainrot.enabled and "ON" or "OFF"
    togBtn.TextColor3 = brainrot.enabled and C.CYAN or C.TXT_LO
    togBtn.TextSize = FS.micro; togBtn.Font = Enum.Font.GothamBlack
    togBtn.AutoButtonColor = false; togBtn.ZIndex = 6; Corner(togBtn, 5)
    togBtn.MouseButton1Click:Connect(function()
        brainrot.enabled = not brainrot.enabled
        TW(togBtn, 0.18, {BackgroundColor3=brainrot.enabled and C.BLUE or C.CARD3}):Play()
        TW(togBtn, 0.18, {TextColor3=brainrot.enabled and C.CYAN or C.TXT_LO}):Play()
        togBtn.Text = brainrot.enabled and "ON" or "OFF"
        TW(dot, 0.18, {BackgroundColor3=brainrot.enabled and C.GREEN or C.TXT_LO}):Play()
        TW(nm,  0.18, {TextColor3=brainrot.enabled and C.TXT_HI or C.TXT_MID}):Play()
        debouncedSaveWhitelist()
    end)

    table.insert(entries, { frame = row, name = brainrot.name:lower() })
end

searchBox:GetPropertyChangedSignal("Text"):Connect(function()
    local q = searchBox.Text:lower()
    for _, e in ipairs(entries) do
        e.frame.Visible = (q == "" or e.name:find(q, 1, true) ~= nil)
    end
end)

end

buildBrainrotTab(OGScroll, ogBrainrots, "OG")

-- ====================================================================
-- SECRET BRAINROT TAB
-- ====================================================================
local SecretSection, SecretScroll = MakeSection()
buildBrainrotTab(SecretScroll, secretBrainrots, "SECRET")

-- ====================================================================
-- CONFIG TAB
-- ====================================================================
local Config, CfgScroll = MakeSection()

local kLabels = {
LeftControl="L.Ctrl", RightControl="R.Ctrl", LeftShift="L.Shift", RightShift="R.Shift",
LeftAlt="L.Alt", RightAlt="R.Alt",
X="X", Z="Z", C="C", V="V", B="B", N="N", M="M", J="J", K="K", L="L",
F1="F1", F2="F2", F3="F3", F4="F4",
}
local kbTogDrop, kbAJDrop

local function MakeKeybind(parent, lbl, cur, cb, isAJ)
local card, _ = MakeCard(parent, IS_MOBILE and 54 or 54)
local ll = Instance.new("TextLabel", card)
ll.Size = UDim2.new(0.55, 0, 0, 14); ll.Position = UDim2.fromOffset(12, 7)
ll.BackgroundTransparency = 1; ll.Text = lbl; ll.Font = Enum.Font.Gotham
ll.TextSize = FS.micro; ll.TextColor3 = C.TXT_MID; ll.TextXAlignment = Enum.TextXAlignment.Left; ll.ZIndex = 5
local drop = Instance.new("TextButton", card)
drop.Size = UDim2.new(0.42, 0, 0, IS_MOBILE and 28 or 28); drop.Position = UDim2.new(0.55, 0, 0, IS_MOBILE and 20 or 18)
drop.BackgroundColor3 = C.SURFACE; drop.BackgroundTransparency = 0.1
drop.Text = kLabels[cur] or cur; drop.TextColor3 = C.CYAN
drop.TextSize = FS.small; drop.Font = Enum.Font.GothamBold
drop.BorderSizePixel = 0; drop.AutoButtonColor = true; drop.ZIndex = 6
Corner(drop, IS_MOBILE and 7 or 6); Stroke(drop, C.LINE2, 1, 0.4)
if isAJ then kbAJDrop = drop else kbTogDrop = drop end
local sel = false
drop.MouseButton1Click:Connect(function()
if sel then return end; sel = true
local orig = drop.Text; drop.Text = "▸ press key"; drop.TextColor3 = C.ORANGE
local conn
conn = UserInputService.InputBegan:Connect(function(inp)
if sel and inp.UserInputType == Enum.UserInputType.Keyboard then
sel = false
local kn = tostring(inp.KeyCode):gsub("Enum.KeyCode.", "")
local valid = (#kn == 1 and kn:match("[A-Z]")) or kLabels[kn]
drop.Text = valid and (kLabels[kn] or kn) or orig
drop.TextColor3 = valid and C.CYAN or C.TXT_MID
if valid and cb then cb(kn) end; conn:Disconnect()
end
end)
end)
return card
end

local function refreshKBDisplays()
if kbTogDrop then kbTogDrop.Text = kLabels[settingsData.toggleKeybind]   or settingsData.toggleKeybind   end
if kbAJDrop  then kbAJDrop.Text  = kLabels[settingsData.autoJoinKeybind] or settingsData.autoJoinKeybind end
end

do
SecHdr(CfgScroll, "⚙  GENERAL", 1)
local atCard, toggleSetter = MakeToggle(CfgScroll, "Auto Join Events",
"Automatically teleports on every live event", false, function(s) setAutoJoin(s) end)
atCard.LayoutOrder = 2
configToggleSetter = toggleSetter

local expiryCard, expiryBox = MakeInput(CfgScroll, "LOG EXPIRY TIME (seconds)", "e.g. 120", tostring(logExpiryTime))
expiryCard.LayoutOrder = 3
expiryBox.FocusLost:Connect(function()
    local v = tonumber(expiryBox.Text)
    if v and v >= 10 then
        logExpiryTime = math.floor(v); expiryBox.Text = tostring(logExpiryTime)
        debouncedSaveSettings()
    else
        expiryBox.Text = tostring(logExpiryTime)
    end
end)

local reconnCard, _ = MakeCard(CfgScroll, 40)
reconnCard.LayoutOrder = 4
local reconnLbl = Instance.new("TextLabel", reconnCard)
reconnLbl.Size = UDim2.new(0.55, 0, 1, 0); reconnLbl.Position = UDim2.fromOffset(10, 0)
reconnLbl.BackgroundTransparency = 1; reconnLbl.Text = "WebSocket Connection"
reconnLbl.TextColor3 = C.TXT_HI; reconnLbl.TextSize = FS.small
reconnLbl.Font = Enum.Font.GothamBold; reconnLbl.TextXAlignment = Enum.TextXAlignment.Left; reconnLbl.ZIndex = 6

local reconnBtn = Instance.new("TextButton", reconnCard)
reconnBtn.Size = UDim2.fromOffset(90, 24); reconnBtn.Position = UDim2.new(1, -98, 0.5, -12)
reconnBtn.BackgroundColor3 = C.BLUE_DIM; reconnBtn.BackgroundTransparency = 0.1
reconnBtn.Text = "Reconnect"; reconnBtn.TextColor3 = C.CYAN; reconnBtn.TextSize = FS.micro
reconnBtn.Font = Enum.Font.GothamBold; reconnBtn.BorderSizePixel = 0; reconnBtn.AutoButtonColor = false; reconnBtn.ZIndex = 6
Corner(reconnBtn, 6); Stroke(reconnBtn, C.CYAN, 1, 0.4)

SecHdr(CfgScroll, "⌨  KEYBINDS", 5)
local kt = MakeKeybind(CfgScroll, "Toggle UI Visibility", settingsData.toggleKeybind, function(k)
    settingsData.toggleKeybind = k; debouncedSaveSettings(); refreshKBDisplays()
end, false)
kt.LayoutOrder = 6
local ka = MakeKeybind(CfgScroll, "Toggle Auto Join", settingsData.autoJoinKeybind, function(k)
    settingsData.autoJoinKeybind = k; debouncedSaveSettings(); refreshKBDisplays()
end, true)
ka.LayoutOrder = 7
refreshKBDisplays()

SecHdr(CfgScroll, "🎮  MANUAL JOIN", 8)
local jc, ji = MakeInput(CfgScroll, "JOB ID", "Paste Job ID here", "")
jc.LayoutOrder = 9

local ManSpamBtn, ManSpamBsk; local ManSpamming = false
local btnRow = Instance.new("Frame", CfgScroll)
btnRow.Size = UDim2.new(1, 0, 0, IS_MOBILE and 34 or 32)
btnRow.BackgroundTransparency = 1; btnRow.LayoutOrder = 10; btnRow.ZIndex = 5

local function mkActionBtn(parent, txt, xPos, color, cb2)
    local b = Instance.new("TextButton", parent)
    b.Size = UDim2.new(0.48, -4, 1, 0); b.Position = xPos
    b.BackgroundColor3 = color; b.BackgroundTransparency = 0.1
    b.Text = txt; b.TextColor3 = C.TXT_HI; b.TextSize = FS.small
    b.Font = Enum.Font.GothamBold; b.BorderSizePixel = 0; b.AutoButtonColor = false; b.ZIndex = 6
    Corner(b, IS_MOBILE and 8 or 7); local bsk = Stroke(b, C.CYAN, 1, 0.4)
    b.MouseButton1Click:Connect(function() if cb2 then cb2() end end)
    return b, bsk
end

mkActionBtn(btnRow, "▶  JOIN ONCE", UDim2.fromOffset(0, 0), C.BLUE, function()
    local id = ji.Text:gsub("%s+", "")
    if id ~= "" then pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, id, player) end) end
end)
ManSpamBtn, ManSpamBsk = mkActionBtn(btnRow, "SPAM JOIN", UDim2.new(0.52, 4, 0, 0), C.BLUE_DIM, function()
    local id = ji.Text:gsub("%s+", ""); if id == "" then return end
    ManSpamming = not ManSpamming
    ManSpamBtn.Text = ManSpamming and "✕  STOP" or "SPAM JOIN"
    TW(ManSpamBtn, 0.2, {BackgroundColor3=ManSpamming and C.RED_DIM or C.BLUE_DIM}):Play()
    TW(ManSpamBsk, 0.2, {Color=ManSpamming and C.RED or C.CYAN}):Play()
    if ManSpamming then
        spawn(function()
            while ManSpamming do
                pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, id, player) end)
                task.wait(0.1)
            end
        end)
    end
end)

-- Stop all spam keybind Z
UserInputService.InputBegan:Connect(function(inp, gp)
    if not gp and inp.KeyCode == Enum.KeyCode.Z then
        for id in pairs(spamJoining) do spamJoining[id] = false end
        ManSpamming = false
        if ManSpamBtn then
            ManSpamBtn.Text = "SPAM JOIN"
            TW(ManSpamBtn, 0.2, {BackgroundColor3=C.BLUE_DIM}):Play()
            TW(ManSpamBsk, 0.2, {Color=C.CYAN}):Play()
        end
    end
end)

-- Wire reconnect button to actual WS reconnect (defined later)
_G.ShadowJoinerReconnect = nil
reconnBtn.MouseButton1Click:Connect(function()
    reconnBtn.Text = "..."
    if _G.ShadowJoinerReconnect then _G.ShadowJoinerReconnect() end
    task.wait(0.5); reconnBtn.Text = "Reconnect"
end)

end

-- ====================================================================
-- MOBILE FAB
-- ====================================================================
if IS_MOBILE then
local fab = Instance.new("Frame", Main)
fab.Size = UDim2.new(1, -12, 0, 38); fab.Position = UDim2.new(0, 6, 1, -42)
fab.BackgroundColor3 = C.SURFACE; fab.BorderSizePixel = 0; fab.ZIndex = 7
Corner(fab, 10); Stroke(fab, C.LINE2, 1)
local fabLayout = Instance.new("UIListLayout", fab)
fabLayout.FillDirection = Enum.FillDirection.Horizontal
fabLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
fabLayout.VerticalAlignment = Enum.VerticalAlignment.Center; fabLayout.Padding = UDim.new(0, 5)
local function FabBtn(icon, label, color, cb)
local b = Instance.new("TextButton", fab)
b.Size = UDim2.fromOffset(95, 26); b.BackgroundColor3 = color
b.BackgroundTransparency = 0.12; b.BorderSizePixel = 0; b.AutoButtonColor = false; b.ZIndex = 7
Corner(b, 7); Stroke(b, C.LINE2, 1, 0.5)
local row = Instance.new("Frame", b)
row.Size = UDim2.new(1, 0, 1, 0); row.BackgroundTransparency = 1; row.ZIndex = 7; row.Active = false
local il = Instance.new("TextLabel", row)
il.Size = UDim2.fromOffset(14, 14); il.Position = UDim2.new(0, 6, 0.5, -7)
il.BackgroundTransparency = 1; il.Text = icon; il.TextSize = 11
il.Font = Enum.Font.GothamBold; il.TextColor3 = C.TXT_HI; il.ZIndex = 7
local ll = Instance.new("TextLabel", row)
ll.Size = UDim2.new(1, -22, 1, 0); ll.Position = UDim2.fromOffset(20, 0)
ll.BackgroundTransparency = 1; ll.Text = label; ll.TextSize = 9
ll.Font = Enum.Font.GothamBold; ll.TextColor3 = C.TXT_HI; ll.ZIndex = 7
b.MouseButton1Click:Connect(function()
TW(b, 0.07, {BackgroundTransparency=0.45}):Play()
task.delay(0.1, function() TW(b, 0.1, {BackgroundTransparency=0.12}):Play() end)
if cb then cb() end
end)
return b, ll
end
local _fab, _lbl
_fab, _lbl = FabBtn("⚡", "AUTO OFF", C.BLUE_DIM, function() setAutoJoin(not autoJoinEnabled) end)
fabAJBtn = _fab; fabAJLbl = _lbl
FabBtn("✕", "STOP SPAM", C.RED_DIM, function()
for id in pairs(spamJoining) do spamJoining[id] = false end
end)
FabBtn("—", "HIDE", C.CARD, function()
TW(BorderFrame, 0.18, {Size=UDim2.fromOffset(0,0), Position=UDim2.new(0.5,0,0.5,0)},
Enum.EasingStyle.Back, Enum.EasingDirection.In):Play()
task.delay(0.22, function() BorderFrame.Visible=false; BorderFrame.Size=bfSize; BorderFrame.Position=bfPos end)
end)
end

-- ====================================================================
-- TAB SWITCHING
-- ====================================================================
local tabData = {
{sec=Events,        btn=btnE, lbl=lblE, bsk=bsE, ic=icE, ul=ulE},
{sec=OGSection,     btn=btnF, lbl=lblF, bsk=bsF, ic=icF, ul=ulF},
{sec=SecretSection, btn=btnS, lbl=lblS, bsk=bsS, ic=icS, ul=ulS},
{sec=Config,        btn=btnC, lbl=lblC, bsk=bsC, ic=icC, ul=ulC},
}
local currentSection = Events; Events.Visible = true

local function setTabActive(data, active)
if active then
TW(data.btn, 0.18, {BackgroundTransparency=0.0}):Play()
data.lbl.TextColor3 = C.WHITE
data.bsk.Color = C.CYAN; data.bsk.Transparency = 0.2
data.ic.TextColor3 = C.CYAN
TW(data.ul, 0.2, {BackgroundTransparency=0.3}):Play()
else
TW(data.btn, 0.18, {BackgroundTransparency=0.55}):Play()
data.lbl.TextColor3 = C.TXT_MID
data.bsk.Color = C.LINE; data.bsk.Transparency = 0.5
data.ic.TextColor3 = C.TXT_MID
TW(data.ul, 0.2, {BackgroundTransparency=1}):Play()
end
end

local function Switch(td)
if currentSection == td.sec then return end
for _, d in ipairs(tabData) do d.sec.Visible = false; setTabActive(d, false) end
currentSection = td.sec; currentSection.Visible = true; setTabActive(td, true)
end

btnE.MouseButton1Click:Connect(function() Switch(tabData[1]) end)
btnF.MouseButton1Click:Connect(function() Switch(tabData[2]) end)
btnS.MouseButton1Click:Connect(function() Switch(tabData[3]) end)
btnC.MouseButton1Click:Connect(function() Switch(tabData[4]) end)
setTabActive(tabData[1], true)
for i = 2, #tabData do setTabActive(tabData[i], false) end

-- ====================================================================
-- KEYBINDS
-- ====================================================================
local togConn, ajConn
local function setupKeys()
if togConn then togConn:Disconnect() end
if ajConn  then ajConn:Disconnect()  end
togConn = UserInputService.InputBegan:Connect(function(inp, gp)
if not gp then
local ok, kc = pcall(function() return Enum.KeyCode[settingsData.toggleKeybind] end)
if ok and kc and inp.KeyCode == kc then BorderFrame.Visible = not BorderFrame.Visible end
end
end)
ajConn = UserInputService.InputBegan:Connect(function(inp, gp)
if not gp then
local ok, kc = pcall(function() return Enum.KeyCode[settingsData.autoJoinKeybind] end)
if ok and kc and inp.KeyCode == kc then setAutoJoin(not autoJoinEnabled) end
end
end)
refreshKBDisplays()
end
setupKeys()

-- ====================================================================
-- MOBILE REOPEN BUTTON
-- ====================================================================
if IS_MOBILE then
local ReopenBtn = Instance.new("TextButton", gui)
ReopenBtn.Size = UDim2.fromOffset(44, 44); ReopenBtn.Position = UDim2.fromOffset(10, 10)
ReopenBtn.BackgroundColor3 = C.SURFACE; ReopenBtn.BackgroundTransparency = 0
ReopenBtn.Text = "⚡"; ReopenBtn.TextColor3 = C.CYAN
ReopenBtn.TextSize = 20; ReopenBtn.Font = Enum.Font.GothamBlack
ReopenBtn.BorderSizePixel = 0; ReopenBtn.AutoButtonColor = false
ReopenBtn.ZIndex = 998; ReopenBtn.Visible = false; Corner(ReopenBtn, 12)
local rbsk = Stroke(ReopenBtn, C.GAL_A, 2)
local rbGrad = Instance.new("UIGradient", rbsk)
rbGrad.Color = ColorSequence.new{
ColorSequenceKeypoint.new(0,    C.GAL_A), ColorSequenceKeypoint.new(0.33, C.GAL_B),
ColorSequenceKeypoint.new(0.66, C.GAL_C), ColorSequenceKeypoint.new(1,   C.GAL_A),
}
rbGrad.Rotation = 0
spawn(function()
while ReopenBtn and ReopenBtn.Parent do
rbGrad.Rotation = (rbGrad.Rotation+3)%360; task.wait(0.03)
end
end)
ReopenBtn.MouseButton1Click:Connect(function()
ReopenBtn.Visible = false; BorderFrame.Visible = true; BorderFrame.Size = bfSize
TW(BorderFrame, 0.2, {Size=bfSize}, Enum.EasingStyle.Back, Enum.EasingDirection.Out):Play()
end)
BorderFrame:GetPropertyChangedSignal("Visible"):Connect(function()
ReopenBtn.Visible = not BorderFrame.Visible
end)
end

-- ====================================================================
-- WEBSOCKET
-- ====================================================================
local ws
local function parseMsg(m)
local parts = {}
for p in m:gmatch("[^|]+") do table.insert(parts, p:match("^%s*(.-)%s*$")) end
if #parts >= 3 then return parts[1], parts[2], parts[3], parts[4] end
return nil, nil, nil, nil
end

local wsActive = true
local pendingJobsWS = {}

local function aggregatePetsByJob(petName, money, jobId)
if not pendingJobsWS[jobId] then
pendingJobsWS[jobId] = {}
task.spawn(function()
task.wait(0.5)
if pendingJobsWS[jobId] then
createJobEntry(pendingJobsWS[jobId], jobId)
pendingJobsWS[jobId] = nil
end
end)
end
table.insert(pendingJobsWS[jobId], {name = petName, money = money})
end

local function connectWS()
if not wsActive then return false end
local ok, r = pcall(function()
local hasSyn = pcall(function() return syn ~= nil end) and syn ~= nil
if hasSyn and syn.websocket then return syn.websocket.connect(WEBSOCKET_URL)
elseif typeof(WebSocket) ~= "nil" then return WebSocket.connect(WEBSOCKET_URL)
else error("no ws") end
end)
if not ok then
updateStatus(false)
return false
end
ws = r
updateStatus(true)

ws.OnMessage:Connect(function(m)
    if not wsActive then return end
    local sOk, d = pcall(function() return HttpService:JSONDecode(m) end)
    if sOk and type(d) == "table" then
        if d.type == "formatted" then
            local p, mv, j = parseMsg(d.message)
            if p and j then aggregatePetsByJob(p, mv, j) end
        elseif d.type == "job" then
            aggregatePetsByJob(d.name, "$"..(d.money or "?").."/s", d.jobid)
        end
    else
        local p, mv, j = parseMsg(m)
        if p and j then aggregatePetsByJob(p, mv, j) end
    end
end)

ws.OnClose:Connect(function()
    updateStatus(false)
    task.wait(3); if wsActive then connectWS() end
end)
return true

end

_G.ShadowJoinerReconnect = function()
if ws then pcall(function() ws:Close() end) end
task.wait(0.3); connectWS()
end

spawn(function()
pcall(connectWS)
while wsActive do
task.wait(30)
if not ws or not (pcall(function() return ws.Connected end) and ws.Connected) then
pcall(connectWS)
end
end
end)

-- ====================================================================
-- SERVER CHANGE CLEANUP
-- ====================================================================
local currentJobId = game.JobId
spawn(function()
while true do
task.wait(2)
if game.JobId ~= currentJobId then
currentJobId = game.JobId
for _, entryData in pairs(activeLogEntries) do
if entryData.expiryThread then task.cancel(entryData.expiryThread) end
if entryData.frame and entryData.frame.Parent then entryData.frame:Destroy() end
end
activeLogEntries = {}
joinerLogs = {}
for id in pairs(spamJoining) do spamJoining[id] = false end
savedLogs = {}; saveLogs()
jobCount = 0; refreshCount()
end
end
end)

-- ====================================================================
-- RESTORE SAVED LOGS
-- ====================================================================
spawn(function()
task.wait(1.5)
local currentTime = os.time()
local restored = 0
for _, log in ipairs(savedLogs) do
if currentTime - log.timestamp < 120 then
createJobEntry(log.pets, log.jobId, false)
restored = restored + 1
end
end
if restored > 0 then
print("[Shadow Joiner Galaxy] Restored", restored, "recent log entries")
end
end)

-- ====================================================================
-- LAUNCH
-- ====================================================================
BorderFrame.Visible = true
gui.Enabled = true

print("╔══════════════════════════════════════════════╗")
print("║  SHADOW JOINER  ·  GALAXY EDITION  ·  v1.0  ║")
print("║  Platform: "..(IS_MOBILE and "Mobile" or "PC    ").."  "..screenW.."×"..screenH.."           ║")
print("║  Auto-Join: OFF (always safe on launch)      ║")
print("║  File Save: "..(hasFileSupport and "ENABLED " or "DISABLED").."                         ║")
print("║  Toggle: "..settingsData.toggleKeybind.."  |  AJ: "..settingsData.autoJoinKeybind.."  |  StopSpam: Z     ║")
print("╚══════════════════════════════════════════════╝")