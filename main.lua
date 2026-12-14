-- cuttay by Dot210 (CTH) - Full Blox Fruits 2-Column Hub
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Stats = game:GetService("Stats")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local CollectionService = game:GetService("CollectionService")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local HUB_NAME = "cuttay by Dot210"
local TOGGLE_SYMBOL = "CTH"
local CONFIG_FILE_NAME = "cuttay_by_dot210_config.json"

-- ==========================================
-- CẤU HÌNH CHÍNH (TÙY CHỈNH TẠI ĐÂY)
-- ==========================================
local WEBHOOK_URL = ""
local TWEEN_SPEED = 240
local MIN_SPEED = 100
local MAX_SPEED = 350
local TARGET_HOP_WAIT = 4
local SPAWN_CYCLE_SECONDS = 4 * 3600
local MIN_FRUIT_BELI_VALUE = 1000000 -- 1M Beli
local AIM_SKILL_MAX_RANGE = 350

local FRUIT_BELI_VALUES = {
    ["rocket"] = 5000,
    ["kilo"] = 5000,
    ["spin"] = 7500,
    ["blade"] = 30000,
    ["chop"] = 30000,
    ["spring"] = 60000,
    ["bomb"] = 80000,
    ["smoke"] = 100000,
    ["spike"] = 180000,
    ["flame"] = 250000,
    ["ice"] = 350000,
    ["sand"] = 420000,
    ["dark"] = 500000,
    ["eagle"] = 550000,
    ["falcon"] = 300000,
    ["diamond"] = 600000,
    ["light"] = 650000,
    ["rubber"] = 750000,
    ["ghost"] = 940000,
    ["revive"] = 550000,
    ["magma"] = 960000,
    ["barrier"] = 800000,
    ["quake"] = 1000000,
    ["buddha"] = 1200000,
    ["love"] = 1300000,
    ["creation"] = 1400000,
    ["spider"] = 1500000,
    ["string"] = 1500000,
    ["sound"] = 1700000,
    ["phoenix"] = 1800000,
    ["portal"] = 1900000,
    ["lightning"] = 2100000,
    ["rumble"] = 2100000,
    ["pain"] = 2300000,
    ["paw"] = 2300000,
    ["blizzard"] = 2400000,
    ["gravity"] = 2500000,
    ["mammoth"] = 2700000,
    ["t-rex"] = 2700000,
    ["trex"] = 2700000,
    ["dough"] = 2800000,
    ["shadow"] = 2900000,
    ["venom"] = 3000000,
    ["control"] = 3200000,
    ["gas"] = 3200000,
    ["spirit"] = 3400000,
    ["soul"] = 3400000,
    ["leopard"] = 5000000,
    ["tiger"] = 5000000,
    ["yeti"] = 5000000,
    ["kitsune"] = 8000000,
    ["dragon"] = 15000000,
    ["east dragon"] = 15000000,
    ["west dragon"] = 15000000
}

if PlayerGui:FindFirstChild("BF_ServerStatus") then
    PlayerGui.BF_ServerStatus:Destroy()
end
if Workspace:FindFirstChild("BF_ESP_Folder") then
    Workspace.BF_ESP_Folder:Destroy()
end

local ESPFolder = Instance.new("Folder")
ESPFolder.Name = "BF_ESP_Folder"
ESPFolder.Parent = Workspace

local ESPState = {
    Players = false,
    Fruits = true,
    Chests = true,
    MirageChests = true,
    Flowers = false,
    SpecialItems = true,
    LegendarySwords = true
}

local FarmState = {
    AutoChest = false,
    AutoMirageChest = false,
    AutoFruit = false,
    AimSkill = false,
    BoostFPS = false,
    AutoStore = true,
    AutoSpecial = true,
    AutoTweenSwordDealer = false,
    AutoTweenHakiDealer = false,
    IgnorePlayerDrop = false,
    IgnoreUnder1MBeli = false,
    HopLowPing = true,
    HopMirage = false,
    HopKeyChalice = false,
    HopFruit = false,
    HopHaki = false,
    HopLegSword = false
}

local FarmStatusText = "Trạng thái: Đang chờ"
local activeTween = nil
local knownToolSpawnTime = {}
local recentDropBurstTracker = {}
local alertedKeys = {}
local visitedChestCooldown = {}
local failedChestCount = {}
local failedHopJobIds = {}
local visitedHopJobIds = {[tostring(game.JobId)] = true}
local lastTargetCheckTime = os.clock()
local isHopping = false
local menuVisible = true
local scannedChestDebugCount = 0
local fps = 60

local SPECIAL_ITEM_KEYWORDS = {
    "fist of darkness",
    "god's chalice",
    "gods chalice"
}

-- ==========================================
-- TIỆN ÍCH CHUNG
-- ==========================================
local uidMap = setmetatable({}, {__mode = "k"})
local uidCounter = 0
local function getUid(inst)
    local id = uidMap[inst]
    if not id then
        uidCounter = uidCounter + 1
        id = "U" .. tostring(uidCounter)
        uidMap[inst] = id
    end
    return id
end

local storeCooldown = {}

local function trimText(str)
    return (string.gsub(tostring(str or ""), "^%s*(.-)%s*$", "%1"))
end

local function formatBeliShort(val)
    if typeof(val) ~= "number" or val <= 0 then
        return "?"
    end
    if val >= 1000000 then
        local m = val / 1000000
        if m == math.floor(m) then
            return string.format("%dM", m)
        end
        return string.format("%.2fM", m):gsub("0+$", ""):gsub("%.$", "")
    elseif val >= 1000 then
        local k = val / 1000
        if k == math.floor(k) then
            return string.format("%dK", k)
        end
        return string.format("%.1fK", k)
    end
    return tostring(val)
end

local function getFruitBeliValue(obj)
    if not obj then return nil end
    for _, attrName in ipairs({"Price", "Value", "Beli", "Cost"}) do
        local v = obj:GetAttribute(attrName)
        if typeof(v) == "number" and v > 0 then
            return v
        end
    end

    local rawName = tostring(obj.Name or "")
    local fruitVal = obj:FindFirstChild("Fruit")
    if fruitVal and fruitVal:IsA("StringValue") and fruitVal.Value ~= "" then
        rawName = fruitVal.Value
    end

    local lower = string.lower(trimText(rawName))
    lower = string.gsub(lower, "%s*fruit$", "")
    if string.find(lower, "-", 1, true) then
        local firstPart = string.match(lower, "^([^%-]+)")
        if firstPart and FRUIT_BELI_VALUES[trimText(firstPart)] then
            return FRUIT_BELI_VALUES[trimText(firstPart)]
        end
    end

    if FRUIT_BELI_VALUES[lower] then
        return FRUIT_BELI_VALUES[lower]
    end

    for k, price in pairs(FRUIT_BELI_VALUES) do
        if string.find(lower, k, 1, true) then
            return price
        end
    end
    return nil
end

-- ==========================================
-- WEBHOOK DISCORD
-- ==========================================
local WEBHOOK_PATTERNS = {
    "^https://discord%.com/api/webhooks/%d+/[%w_%-]+",
    "^https://discordapp%.com/api/webhooks/%d+/[%w_%-]+",
    "^https://canary%.discord%.com/api/webhooks/%d+/[%w_%-]+",
    "^https://ptb%.discord%.com/api/webhooks/%d+/[%w_%-]+"
}

local function isValidWebhookUrl(url)
    if typeof(url) ~= "string" then return false end
    url = trimText(url)
    for _, pat in ipairs(WEBHOOK_PATTERNS) do
        if string.find(url, pat) then
            return true
        end
    end
    return false
end

local function getHttpRequestFunc()
    if typeof(request) == "function" then return request end
    if typeof(http_request) == "function" then return http_request end
    if typeof(syn) == "table" and typeof(syn.request) == "function" then return syn.request end
    if typeof(http) == "table" and typeof(http.request) == "function" then return http.request end
    return nil
end

local function sendWebhook(title, description, colorDecimal, onResult)
    local function report(ok, msg)
        if onResult then pcall(onResult, ok, msg) end
    end

    if not isValidWebhookUrl(WEBHOOK_URL) then
        report(false, "Chưa có Webhook hợp lệ - hãy dán link Discord Webhook rồi bấm Lưu.")
        return
    end
    local req = getHttpRequestFunc()
    if not req then
        report(false, "Executor không hỗ trợ gửi request (request / http_request).")
        return
    end

    local url = trimText(WEBHOOK_URL)
    task.spawn(function()
        local ok, res = pcall(function()
            local payload = HttpService:JSONEncode({
                username = HUB_NAME,
                embeds = {{
                    title = tostring(title),
                    description = string.sub(tostring(description), 1, 4000),
                    color = colorDecimal or 3447003,
                    footer = {
                        text = HUB_NAME .. " | " .. LocalPlayer.Name .. " | Job: " .. tostring(game.JobId)
                    },
                    timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ")
                }}
            })
            return req({
                Url = url,
                Method = "POST",
                Headers = {["Content-Type"] = "application/json"},
                Body = payload
            })
        end)

        if not ok then
            report(false, "Lỗi gửi webhook: " .. tostring(res))
            return
        end

        local code = nil
        if typeof(res) == "table" then
            code = tonumber(res.StatusCode or res.status_code)
        end
        if code == nil or (code >= 200 and code < 300) then
            report(true, "Đã gửi webhook thành công!")
        elseif code == 404 then
            report(false, "Webhook không tồn tại (404) - hãy tạo link mới.")
        elseif code == 429 then
            report(false, "Discord giới hạn tốc độ (429) - thử lại sau vài giây.")
        else
            report(false, "Discord trả về mã lỗi " .. tostring(code) .. ".")
        end
    end)
end

-- ==========================================
-- TIỆN ÍCH NHÂN VẬT, RƯƠNG BẠC/VÀNG/KC, ÔNG BÁN KIẾM LEGEND & AIM SKILL
-- ==========================================
local function getCharacter()
    return LocalPlayer.Character
end

local function getRoot()
    local char = getCharacter()
    return char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso") or char:FindFirstChild("UpperTorso"))
end

local function getHumanoid()
    local char = getCharacter()
    return char and char:FindFirstChildOfClass("Humanoid")
end

local function getDistance(targetPos)
    local root = getRoot()
    if not root or not targetPos then return math.huge end
    return (root.Position - targetPos).Magnitude
end

local function findNearestAimTarget()
    local root = getRoot()
    if not root then return nil end

    local bestPos = nil
    local bestDist = AIM_SKILL_MAX_RANGE

    local enemiesFolder = Workspace:FindFirstChild("Enemies")
    if enemiesFolder then
        for _, mob in ipairs(enemiesFolder:GetChildren()) do
            if mob:IsA("Model") then
                local hum = mob:FindFirstChildOfClass("Humanoid")
                local hrp = mob:FindFirstChild("HumanoidRootPart") or mob:FindFirstChild("Head") or mob:FindFirstChildWhichIsA("BasePart")
                if hum and hum.Health > 0 and hrp and hrp.Parent then
                    local d = (hrp.Position - root.Position).Magnitude
                    if d < bestDist then
                        bestDist = d
                        bestPos = hrp.Position
                    end
                end
            end
        end
    end

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and plr.Character then
            local hum = plr.Character:FindFirstChildOfClass("Humanoid")
            local hrp = plr.Character:FindFirstChild("HumanoidRootPart") or plr.Character:FindFirstChild("Head")
            if hum and hum.Health > 0 and hrp and hrp.Parent then
                local d = (hrp.Position - root.Position).Magnitude
                if d < bestDist then
                    bestDist = d
                    bestPos = hrp.Position
                end
            end
        end
    end

    return bestPos, bestDist
end

local function applyAimSkill()
    if not FarmState.AimSkill then return end
    local targetPos = findNearestAimTarget()
    if not targetPos then return end

    local cam = Workspace.CurrentCamera
    local root = getRoot()
    if cam then
        pcall(function()
            local camPos = cam.CFrame.Position
            cam.CFrame = CFrame.lookAt(camPos, targetPos)
        end)
    end
    if root then
        pcall(function()
            local lookFlat = Vector3.new(targetPos.X, root.Position.Y, targetPos.Z)
            if (lookFlat - root.Position).Magnitude > 0.1 then
                root.CFrame = CFrame.lookAt(root.Position, lookFlat)
            end
        end)
    end
end

local function applyBoostFPS()
    if not FarmState.BoostFPS then return end
    pcall(function()
        Lighting.GlobalShadows = false
        Lighting.FogEnd = 100000
        Lighting.Brightness = 1.5
        if settings().Rendering then
            settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
        end
    end)
    pcall(function()
        for _, v in ipairs(Lighting:GetChildren()) do
            if v:IsA("PostEffect") or v:IsA("Atmosphere") or v:IsA("Clouds") then
                v.Enabled = false
            end
        end
    end)
    pcall(function()
        for _, obj in ipairs(Workspace:GetDescendants()) do
            if obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam") or obj:IsA("Fire") or obj:IsA("Smoke") or obj:IsA("Sparkles") then
                obj.Enabled = false
            elseif obj:IsA("BasePart") then
                obj.CastShadow = false
                if obj.Material == Enum.Material.Glass or obj.Material == Enum.Material.Neon or obj.Material == Enum.Material.Water then
                    obj.Material = Enum.Material.SmoothPlastic
                end
            end
        end
    end)
end

local function clearMapEnvironment()
    local removedCount = 0
    local safeFolders = {
        ["BF_ESP_Folder"] = true,
        ["Characters"] = true,
        ["Enemies"] = true,
        ["NPCs"] = true,
        ["Map"] = true,
        ["_WorldOrigin"] = true
    }

    pcall(function()
        for _, obj in ipairs(Workspace:GetChildren()) do
            if not safeFolders[obj.Name] and Players:GetPlayerFromCharacter(obj) == nil then
                if obj:IsA("Accessory") or obj:IsA("Decal") or obj:IsA("ParticleEmitter") or obj:IsA("Smoke") or obj:IsA("Fire") or obj:IsA("Sparkles") then
                    obj:Destroy()
                    removedCount = removedCount + 1
                elseif obj:IsA("BasePart") and not obj.Anchored and obj.Name ~= "Baseplate" then
                    local lower = string.lower(obj.Name)
                    if not string.find(lower, "chest", 1, true) and not string.find(lower, "fruit", 1, true) then
                        obj:Destroy()
                        removedCount = removedCount + 1
                    end
                end
            end
        end
    end)

    pcall(function()
        for _, eff in ipairs(Workspace:GetDescendants()) do
            if eff:IsA("ParticleEmitter") or eff:IsA("Trail") or eff:IsA("Beam") or eff:IsA("Explosion") or eff:IsA("Fire") or eff:IsA("Smoke") then
                pcall(function()
                    eff.Enabled = false
                    if eff:IsA("Explosion") then eff:Destroy() end
                end)
                removedCount = removedCount + 1
            elseif eff:IsA("Decal") or eff:IsA("Texture") then
                pcall(function()
                    eff.Transparency = 1
                end)
            end
        end
    end)

    pcall(function()
        Lighting.GlobalShadows = false
        for _, v in ipairs(Lighting:GetChildren()) do
            if v:IsA("PostEffect") or v:IsA("BloomEffect") or v:IsA("SunRaysEffect") or v:IsA("DepthOfFieldEffect") or v:IsA("ColorCorrectionEffect") then
                v.Enabled = false
            end
        end
    end)

    return removedCount
end

local function isFruitTool(tool)
    if not tool or not tool:IsA("Tool") then return false end
    local lowerName = string.lower(tool.Name)
    return string.find(lowerName, "fruit") ~= nil or tool:FindFirstChild("Fruit") ~= nil or tool:FindFirstChild("EatRemote") ~= nil
end

local function isDroppedFruitObj(obj)
    if obj:IsA("Tool") then
        return isFruitTool(obj)
    end
    if obj:IsA("Model") and not obj:FindFirstChildOfClass("Humanoid") then
        return string.find(string.lower(obj.Name), "fruit", 1, true) ~= nil
    end
    return false
end

local function isFistOrGodChaliceTool(tool)
    if not tool or not tool:IsA("Tool") then return false end
    if isFruitTool(tool) then return false end
    local lower = string.lower(tool.Name)
    for _, kw in ipairs(SPECIAL_ITEM_KEYWORDS) do
        if string.find(lower, kw, 1, true) then
            return true
        end
    end
    return false
end

local function isLegendarySwordDealerNpc(obj)
    if not obj or not obj:IsA("Model") then return false end
    if obj:IsA("Tool") or obj:FindFirstAncestorOfClass("Tool") then return false end
    local lname = string.lower(trimText(obj.Name))
    if lname == "" then return false end
    if not (string.find(lname, "legendary sword dealer", 1, true) ~= nil or string.find(lname, "sword dealer", 1, true) ~= nil) then
        return false
    end
    local npcFolder = Workspace:FindFirstChild("NPCs")
    local inNpcFolder = npcFolder ~= nil and obj:IsDescendantOf(npcFolder)
    return inNpcFolder or (obj:FindFirstChildOfClass("Humanoid") ~= nil)
end

local function getChestPart(obj)
    if not obj then return nil end
    if obj:IsA("BasePart") then
        return obj
    elseif obj:IsA("Model") then
        return obj.PrimaryPart
            or obj:FindFirstChild("Root")
            or obj:FindFirstChild("Hitbox")
            or obj:FindFirstChild("Base")
            or obj:FindFirstChildWhichIsA("BasePart", true)
    end
    return nil
end

local function getChestTierInfo(obj)
    local rawName = tostring(obj and obj.Name or "")
    local lower = string.lower(rawName)
    local part = getChestPart(obj)

    local attrType = tostring(
        (obj and (obj:GetAttribute("ChestType") or obj:GetAttribute("Tier") or obj:GetAttribute("Type")))
        or (part and (part:GetAttribute("ChestType") or part:GetAttribute("Tier") or part:GetAttribute("Type")))
        or ""
    )
    local attrLower = string.lower(attrType)

    if rawName == "Chest3" or string.find(lower, "diamond", 1, true) or string.find(attrLower, "diamond", 1, true) or string.find(attrLower, "3", 1, true) then
        return "Diamond", "Rương Kim Cương", Color3.fromRGB(75, 240, 255)
    end
    if rawName == "Chest2" or string.find(lower, "gold", 1, true) or string.find(attrLower, "gold", 1, true) or string.find(attrLower, "2", 1, true) then
        return "Gold", "Rương Vàng", Color3.fromRGB(255, 205, 65)
    end
    if rawName == "Chest1" or string.find(lower, "silver", 1, true) or string.find(attrLower, "silver", 1, true) or string.find(attrLower, "1", 1, true) then
        return "Silver", "Rương Bạc", Color3.fromRGB(205, 218, 238)
    end

    local samplePart = part
    if obj and obj:IsA("Model") then
        for _, child in ipairs(obj:GetChildren()) do
            if child:IsA("BasePart") and child.Name ~= "Root" and child.Name ~= "Hitbox" then
                samplePart = child
                break
            end
        end
    end

    if samplePart and samplePart:IsA("BasePart") then
        local c = samplePart.Color
        local r, g, b = c.R * 255, c.G * 255, c.B * 255
        if b > 195 and g > 195 and r < 140 then
            return "Diamond", "Rương Kim Cương", Color3.fromRGB(75, 240, 255)
        elseif r > 195 and g > 145 and b < 95 then
            return "Gold", "Rương Vàng", Color3.fromRGB(255, 205, 65)
        elseif r > 155 and g > 160 and b > 170 then
            return "Silver", "Rương Bạc", Color3.fromRGB(205, 218, 238)
        end
    end

    return "Silver", "Rương Bạc", Color3.fromRGB(205, 218, 238)
end

local function isMoneyChestName(name)
    if typeof(name) ~= "string" then return false end
    local lower = string.lower(name)
    if string.find(lower, "rengoku", 1, true)
        or string.find(lower, "special", 1, true)
        or string.find(lower, "halloween", 1, true)
        or string.find(lower, "event", 1, true)
        or string.find(lower, "holiday", 1, true)
        or string.find(lower, "quest", 1, true) then
        return false
    end
    return name == "Chest1"
        or name == "Chest2"
        or name == "Chest3"
        or string.find(name, "^Chest[_%d]*$") ~= nil
        or lower == "chest"
        or lower == "gold chest"
        or lower == "silver chest"
        or lower == "diamond chest"
        or string.find(lower, "chest", 1, true) ~= nil
end

local function isChestValid(obj)
    if not obj or not obj.Parent or not obj:IsDescendantOf(Workspace) then
        return false
    end
    if obj:IsDescendantOf(ESPFolder) or (LocalPlayer.Character and obj:IsDescendantOf(LocalPlayer.Character)) then
        return false
    end
    local part = getChestPart(obj)
    if not part or not part.Parent or not part:IsDescendantOf(Workspace) then
        return false
    end
    if part:IsA("BasePart") and part.Transparency >= 0.99 then
        local hasTouch = part:FindFirstChildOfClass("TouchTransmitter") ~= nil
        local hasClick = part:FindFirstChildOfClass("ClickDetector") ~= nil
        local hasPrompt = part:FindFirstChildOfClass("ProximityPrompt") ~= nil
        if not (hasTouch or hasClick or hasPrompt) then
            return false
        end
    end
    local cd = part:FindFirstChildOfClass("ClickDetector")
    if cd and cd.MaxActivationDistance <= 0 then
        return false
    end
    return true
end

local function triggerChestTouch(chestObj, chestPart)
    local root = getRoot()
    if not root or not chestPart or not chestPart.Parent then return end

    local partsToTouch = {}
    if chestPart:IsA("BasePart") then
        table.insert(partsToTouch, chestPart)
    end
    if chestObj and chestObj:IsA("Model") then
        for _, d in ipairs(chestObj:GetDescendants()) do
            if d:IsA("BasePart") and d ~= chestPart then
                table.insert(partsToTouch, d)
            end
        end
    end

    pcall(function()
        root.CanTouch = true
    end)

    for _, p in ipairs(partsToTouch) do
        pcall(function()
            p.CanTouch = true
        end)
        if typeof(firetouchinterest) == "function" then
            pcall(function()
                firetouchinterest(root, p, 0)
                task.wait(0.025)
                firetouchinterest(root, p, 1)
            end)
        end
        local prompt = p:FindFirstChildOfClass("ProximityPrompt") or (chestObj and chestObj:FindFirstChildWhichIsA("ProximityPrompt", true))
        if prompt and typeof(fireproximityprompt) == "function" then
            pcall(function()
                fireproximityprompt(prompt)
            end)
        end
        local cd = p:FindFirstChildOfClass("ClickDetector") or (chestObj and chestObj:FindFirstChildWhichIsA("ClickDetector", true))
        if cd and typeof(fireclickdetector) == "function" then
            pcall(function()
                fireclickdetector(cd)
            end)
        end
    end

    pcall(function()
        local baseCf = CFrame.new(chestPart.Position) * (root.CFrame - root.CFrame.Position)
        root.CFrame = baseCf
    end)
    task.wait(0.06)
end

local function getMirageIslandInfo()
    local map = Workspace:FindFirstChild("Map")
    if map then
        local mystic = map:FindFirstChild("MysticIsland") or map:FindFirstChild("Mirage Island")
        if mystic then
            local pos = nil
            if mystic:IsA("Model") then
                local pp = mystic.PrimaryPart or mystic:FindFirstChildWhichIsA("BasePart", true)
                if pp then pos = pp.Position end
            elseif mystic:IsA("BasePart") then
                pos = mystic.Position
            else
                local anyPart = mystic:FindFirstChildWhichIsA("BasePart", true)
                if anyPart then pos = anyPart.Position end
            end
            if pos then
                return true, pos, 550
            end
            return true, nil, 550
        end
    end

    local locations = Workspace:FindFirstChild("_WorldOrigin") and Workspace._WorldOrigin:FindFirstChild("Locations")
    if locations then
        local locObj = locations:FindFirstChild("Mirage Island") or locations:FindFirstChild("MysticIsland")
        if locObj then
            if locObj:IsA("BasePart") then
                return true, locObj.Position, 550
            elseif locObj:IsA("Model") then
                local pp = locObj.PrimaryPart or locObj:FindFirstChildWhichIsA("BasePart", true)
                if pp then return true, pp.Position, 550 end
            elseif locObj:IsA("ValueBase") and typeof(locObj.Value) == "Vector3" then
                return true, locObj.Value, 550
            end
            return true, nil, 550
        end
    end

    return false, nil, 550
end

local function hasMirageIsland()
    local found = getMirageIslandInfo()
    return found
end

local function isPartOnMirageIsland(partPos, miragePos, radius)
    if not partPos or not miragePos then return false end
    return (partPos - miragePos).Magnitude <= (radius or 550)
end

-- ==========================================
-- BỘ QUÉT CACHE
-- ==========================================
local Scan = {
    chests = {},
    mirageChests = {},
    specials = {},
    keyChalice = {},
    legSwordDealers = {},
    npc = {
        hasHaki = false, hakiInfo = "Không có",
        hasLegSword = false, legSwordInfo = "Không có",
        swordPos = nil, hakiPos = nil
    }
}
local scanBusy = false
local lastSwordRemoteCheck = -math.huge
local swordRemoteInfo = nil

local function isHeldByPlayer(tool)
    local parent = tool.Parent
    return parent ~= nil and Players:GetPlayerFromCharacter(parent) ~= nil
end

local function getToolHandle(tool)
    return tool:FindFirstChild("Handle") or tool:FindFirstChildWhichIsA("BasePart")
end

local function addChestCandidate(obj, seenSet, outChests, hasMirage, miragePos, mirageRadius, outMirageChests)
    if not obj or seenSet[obj] then return end
    if obj:IsDescendantOf(ESPFolder) or (LocalPlayer.Character and obj:IsDescendantOf(LocalPlayer.Character)) then
        return
    end
    if not isMoneyChestName(obj.Name) then return end

    local parent = obj.Parent
    local parentIsChest = parent ~= nil
        and (parent:IsA("Model") or parent:IsA("BasePart"))
        and isMoneyChestName(parent.Name)
    if parentIsChest then return end

    if not isChestValid(obj) then return end

    seenSet[obj] = true
    table.insert(outChests, obj)

    if hasMirage and miragePos then
        local cPart = getChestPart(obj)
        if cPart and isPartOnMirageIsland(cPart.Position, miragePos, mirageRadius) then
            table.insert(outMirageChests, obj)
        end
    end
end

local function refreshScan()
    if scanBusy then return end
    scanBusy = true

    local chests, mirageChests, specials, keyChalice, legSwordDealers = {}, {}, {}, {}, {}
    local seenChests = {}
    local seenDealerKeys = {}
    local hasMirage, miragePos, mirageRadius = getMirageIslandInfo()

    local npc = {
        hasHaki = false, hakiInfo = "Không có",
        hasLegSword = false, legSwordInfo = "Không có",
        swordPos = nil, hakiPos = nil
    }
    local hakiLoc, swordLoc = "", ""
    local npcFolder = Workspace:FindFirstChild("NPCs")

    pcall(function()
        local tags = {"Chest", "GoldChest", "SilverChest", "DiamondChest", "MoneyChest"}
        for _, tagName in ipairs(tags) do
            for _, tagged in ipairs(CollectionService:GetTagged(tagName)) do
                if tagged:IsDescendantOf(Workspace) then
                    addChestCandidate(tagged, seenChests, chests, hasMirage, miragePos, mirageRadius, mirageChests)
                end
            end
        end
    end)

    pcall(function()
        local list = Workspace:GetDescendants()
        for i = 1, #list do
            local obj = list[i]
            if not obj:IsDescendantOf(ESPFolder) then
                local cls = obj.ClassName

                if cls == "Tool" then
                    if not isHeldByPlayer(obj) and isFistOrGodChaliceTool(obj) then
                        local handle = getToolHandle(obj)
                        if handle then
                            local entry = {tool = obj, part = handle}
                            table.insert(specials, entry)
                            table.insert(keyChalice, entry)
                        end
                    end
                elseif cls == "Model" or obj:IsA("BasePart") then
                    if isMoneyChestName(obj.Name) then
                        addChestCandidate(obj, seenChests, chests, hasMirage, miragePos, mirageRadius, mirageChests)
                    end

                    if cls == "Model" then
                        local lname = string.lower(obj.Name)
                        local isHaki = string.find(lname, "barista cousin", 1, true)
                            or string.find(lname, "aura editor", 1, true)
                            or string.find(lname, "haki", 1, true)
                        local isSwordDealer = isLegendarySwordDealerNpc(obj)
                        if isHaki or isSwordDealer then
                            local inNpcFolder = npcFolder ~= nil and obj:IsDescendantOf(npcFolder)
                            if inNpcFolder or obj:FindFirstChildOfClass("Humanoid") then
                                local part = obj:FindFirstChild("HumanoidRootPart")
                                    or obj:FindFirstChild("Head")
                                    or obj:FindFirstChildWhichIsA("BasePart")
                                local distStr = part and (" (" .. tostring(math.floor(getDistance(part.Position))) .. "m)") or ""
                                if isHaki then
                                    npc.hasHaki = true
                                    hakiLoc = obj.Name .. distStr
                                    if part then npc.hakiPos = part.Position end
                                end
                                if isSwordDealer then
                                    npc.hasLegSword = true
                                    swordLoc = obj.Name .. distStr
                                    if part then
                                        npc.swordPos = part.Position
                                        local dk = getUid(obj)
                                        if not seenDealerKeys[dk] then
                                            seenDealerKeys[dk] = true
                                            table.insert(legSwordDealers, {obj = obj, part = part, name = obj.Name})
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end)

    if not npc.hasLegSword and swordRemoteInfo then
        npc.hasLegSword = true
        swordLoc = swordRemoteInfo
    end
    local commF = ReplicatedStorage:FindFirstChild("Remotes") and ReplicatedStorage.Remotes:FindFirstChild("CommF_")
    if commF and (os.clock() - lastSwordRemoteCheck) >= 20 then
        lastSwordRemoteCheck = os.clock()
        task.spawn(function()
            local info = nil
            pcall(function()
                local res = commF:InvokeServer("LegendarySwordDealer", "Check")
                if typeof(res) == "string" and string.lower(res) ~= "no" and string.lower(res) ~= "none" and res ~= "" then
                    info = tostring(res)
                elseif typeof(res) == "table" and next(res) ~= nil then
                    info = "Có mặt"
                end
            end)
            swordRemoteInfo = info
        end)
    end

    npc.hakiInfo = npc.hasHaki and ("Có mặt (" .. hakiLoc .. ")") or "Không có"
    npc.legSwordInfo = npc.hasLegSword and ("Có mặt (" .. swordLoc .. ")") or "Không có"

    Scan.chests = chests
    Scan.mirageChests = mirageChests
    Scan.specials = specials
    Scan.keyChalice = keyChalice
    Scan.legSwordDealers = legSwordDealers
    Scan.npc = npc
    scannedChestDebugCount = #chests
    scanBusy = false
end

local function readScanList(list)
    local out = {}
    for _, e in ipairs(list) do
        if e.tool.Parent and e.part.Parent and e.tool:IsDescendantOf(Workspace) and not isHeldByPlayer(e.tool) then
            table.insert(out, e)
        end
    end
    return out
end

local function findKeyOrChaliceItems()
    return readScanList(Scan.keyChalice)
end

local function findSpecialItems()
    return readScanList(Scan.specials)
end

local function findNpcPositionByKeywords(keywords)
    local searchRoots = {
        Workspace:FindFirstChild("NPCs"),
        Workspace
    }
    for _, container in ipairs(searchRoots) do
        if container then
            for _, obj in ipairs(container:GetDescendants()) do
                if obj:IsA("Model") and not obj:IsA("Tool") and not obj:FindFirstAncestorOfClass("Tool") then
                    local n = string.lower(obj.Name)
                    for _, kw in ipairs(keywords) do
                        if string.find(n, kw, 1, true) then
                            local part = obj:FindFirstChild("HumanoidRootPart") or obj:FindFirstChild("Head") or obj:FindFirstChildWhichIsA("BasePart")
                            if part then
                                return part.Position, obj.Name
                            end
                        end
                    end
                end
            end
        end
    end
    return nil, nil
end

local function findSwordDealerPosition()
    return findNpcPositionByKeywords({"legendary sword dealer", "sword dealer"})
end

local function findHakiDealerPosition()
    return findNpcPositionByKeywords({"barista cousin", "aura editor", "haki"})
end

local function scanSpecialNPCs()
    return Scan.npc
end

-- ==========================================
-- PHÂN LOẠI TRÁI: SPAWN / PLAYER DROP / SPAM
-- ==========================================
local function classifyFruitSource(tool, part)
    local key = getUid(tool)
    local now = os.clock()

    if not knownToolSpawnTime[key] then
        local nearestPlayer = nil
        local bestDist = 35
        if part then
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LocalPlayer and plr.Character then
                    local pRoot = plr.Character:FindFirstChild("HumanoidRootPart")
                    if pRoot then
                        local d = (pRoot.Position - part.Position).Magnitude
                        if d <= bestDist then
                            bestDist = d
                            nearestPlayer = plr.Name
                        end
                    end
                end
            end
        end

        local isBurstSpam = false
        if nearestPlayer then
            local bucket = recentDropBurstTracker[nearestPlayer]
            if not bucket or (now - bucket.lastTime) > 15 then
                bucket = {count = 1, lastTime = now}
            else
                bucket.count = bucket.count + 1
                bucket.lastTime = now
            end
            recentDropBurstTracker[nearestPlayer] = bucket
            if bucket.count >= 4 then
                isBurstSpam = true
            end
        end

        knownToolSpawnTime[key] = {
            firstSeen = now,
            isPlayerDrop = (nearestPlayer ~= nil),
            isSpam = isBurstSpam
        }
    end

    local info = knownToolSpawnTime[key]
    if info.isSpam then
        return "Spam"
    end
    if info.isPlayerDrop then
        return "Player Drop"
    end
    return "Spawn"
end

local function getSeaName()
    local id = tonumber(game.PlaceId) or 0
    if id == 2753915549 then return "Sea 1"
    elseif id == 4442272183 then return "Sea 2"
    elseif id == 7449423635 then return "Sea 3"
    else return "Sea (" .. tostring(id) .. ")" end
end

local function formatTime(seconds)
    seconds = math.max(0, math.floor(tonumber(seconds) or 0))
    local h = math.floor(seconds / 3600)
    local m = math.floor((seconds % 3600) / 60)
    local s = seconds % 60
    return string.format("%dh %dm %ds", h, m, s)
end

local function getNextFourHourSpawnRemaining(serverAgeSeconds)
    local age = math.max(0, tonumber(serverAgeSeconds) or 0)
    local rem = SPAWN_CYCLE_SECONDS - (age % SPAWN_CYCLE_SECONDS)
    if rem >= SPAWN_CYCLE_SECONDS then
        rem = 0
    end
    return rem
end

local function getServerElapsedSeconds()
    local dgt = tonumber(Workspace.DistributedGameTime) or 0
    for _, attrName in ipairs({"ServerUptime", "Uptime", "ElapsedTime"}) do
        local v = Workspace:GetAttribute(attrName) or ReplicatedStorage:GetAttribute(attrName)
        if typeof(v) == "number" and v > dgt and v < (14 * 86400) then
            return v
        end
    end
    for _, startName in ipairs({"ServerStartTime", "StartTime", "CreatedAt"}) do
        local st = Workspace:GetAttribute(startName) or ReplicatedStorage:GetAttribute(startName)
        if typeof(st) == "number" and st > 1e9 then
            local diff = os.time() - st
            if diff > dgt and diff < (14 * 86400) then
                return diff
            end
        end
    end
    return dgt
end

local function getMoonStatus()
    local sky = Lighting:FindFirstChildOfClass("Sky")
    if not sky then return "Bình thường" end
    local tex = tostring(sky.MoonTextureId or "")
    if string.find(tex, "9709149431") then return "Full Moon (100%)"
    elseif string.find(tex, "9709149052") then return "75% Moon"
    elseif string.find(tex, "9709143733") then return "50% Moon"
    elseif string.find(tex, "9709150401") then return "25% Moon"
    elseif string.find(tex, "9709135895") then return "New Moon (0%)"
    end
    return "Bình thường"
end

local function hasPrehistoricIsland()
    local map = Workspace:FindFirstChild("Map")
    local locations = Workspace:FindFirstChild("_WorldOrigin") and Workspace._WorldOrigin:FindFirstChild("Locations")
    return (map and (map:FindFirstChild("PrehistoricIsland") ~= nil or map:FindFirstChild("DinoIsland") ~= nil))
        or (locations and (locations:FindFirstChild("Prehistoric Island") ~= nil or locations:FindFirstChild("Dino Island") ~= nil))
end

local function checkWorldEvents()
    local events = {}
    if hasMirageIsland() then table.insert(events, "Đảo Bí Ẩn (Mirage)") end
    if hasPrehistoricIsland() then table.insert(events, "Đảo Tiền Sử") end
    local map = Workspace:FindFirstChild("Map")
    local locations = Workspace:FindFirstChild("_WorldOrigin") and Workspace._WorldOrigin:FindFirstChild("Locations")
    if (map and map:FindFirstChild("KitsuneIsland")) or (locations and locations:FindFirstChild("Kitsune Island")) then
        table.insert(events, "Kitsune Island")
    end

    local bossNames = {
        ["rip_indra True Form"] = "Rip Indra",
        ["Dough King"] = "Dough King",
        ["Cake Prince"] = "Cake Prince",
        ["Darkbeard"] = "Darkbeard",
        ["Soul Reaper"] = "Soul Reaper",
        ["Cursed Captain"] = "Cursed Captain"
    }

    local enemies = Workspace:FindFirstChild("Enemies")
    for rawName, displayName in pairs(bossNames) do
        local found = (enemies and enemies:FindFirstChild(rawName)) or ReplicatedStorage:FindFirstChild(rawName)
        if found then
            table.insert(events, displayName)
        end
    end

    return #events == 0 and "Không có" or table.concat(events, ", ")
end

-- ==========================================
-- HOP ÍT NGƯỜI + PING THẤP & JOIN JOBID
-- ==========================================
local lastAttemptedServerId = nil
local hopServerQueue = {}
local hopLockReleaseTask = nil
local lastTeleportFailClock = 0

local function releaseHopLock(delaySec)
    if hopLockReleaseTask then
        task.cancel(hopLockReleaseTask)
        hopLockReleaseTask = nil
    end
    hopLockReleaseTask = task.delay(delaySec or 4, function()
        isHopping = false
        hopLockReleaseTask = nil
    end)
end

TeleportService.TeleportInitFailed:Connect(function(player, teleportResult, errorMessage)
    if player ~= LocalPlayer then return end
    local nowT = os.clock()
    if (nowT - lastTeleportFailClock) < 0.75 then
        return
    end
    lastTeleportFailClock = nowT

    if lastAttemptedServerId then
        failedHopJobIds[tostring(lastAttemptedServerId)] = true
    end
    local errText = tostring(errorMessage or teleportResult or "")
    if string.find(errText, "773", 1, true) or string.find(string.lower(errText), "restricted", 1, true) then
        FarmStatusText = "Trạng thái: Lỗi 773 - Thử server khác..."
    else
        FarmStatusText = "Trạng thái: Teleport lỗi, chuyển server kế tiếp..."
    end

    while #hopServerQueue > 0 do
        local nextEntry = table.remove(hopServerQueue, 1)
        local nextId = typeof(nextEntry) == "table" and tostring(nextEntry.id or "") or tostring(nextEntry or "")
        if nextId ~= "" and nextId ~= tostring(game.JobId) and not failedHopJobIds[nextId] then
            lastAttemptedServerId = nextId
            visitedHopJobIds[nextId] = true
            releaseHopLock(5)
            task.delay(0.25, function()
                pcall(function()
                    TeleportService:TeleportToPlaceInstance(game.PlaceId, nextId, LocalPlayer)
                end)
            end)
            return
        end
    end

    releaseHopLock(3)
    task.delay(0.4, function()
        pcall(function()
            TeleportService:Teleport(game.PlaceId, LocalPlayer)
        end)
    end)
end)

local function fetchServerListHttp(cursor)
    local url = string.format(
        "https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100%s",
        game.PlaceId,
        (cursor and cursor ~= "") and ("&cursor=" .. HttpService:UrlEncode(cursor)) or ""
    )

    local okGet, raw = pcall(function()
        return game:HttpGet(url)
    end)
    if okGet and typeof(raw) == "string" and raw ~= "" then
        local okDec, decoded = pcall(function()
            return HttpService:JSONDecode(raw)
        end)
        if okDec and typeof(decoded) == "table" then
            return decoded
        end
    end

    local req = getHttpRequestFunc()
    if typeof(req) == "function" then
        local okReq, res = pcall(function()
            return req({
                Url = url,
                Method = "GET",
                Headers = {["Accept"] = "application/json"}
            })
        end)
        if okReq and typeof(res) == "table" and typeof(res.Body) == "string" and res.Body ~= "" then
            local okDec, decoded = pcall(function()
                return HttpService:JSONDecode(res.Body)
            end)
            if okDec and typeof(decoded) == "table" then
                return decoded
            end
        end
    end

    return nil
end

local function joinSpecificJobId(targetJobId)
    local cleaned = trimText(targetJobId)
    if cleaned == "" then
        return false, "Vui lòng nhập JobID trước khi Join."
    end
    isHopping = true
    lastAttemptedServerId = cleaned
    releaseHopLock(5)
    local ok, err = pcall(function()
        TeleportService:TeleportToPlaceInstance(game.PlaceId, cleaned, LocalPlayer)
    end)
    if ok then
        return true, "Đang Join JobID: " .. cleaned
    end
    isHopping = false
    return false, "Join lỗi: " .. tostring(err)
end

local function hopServer(reasonText)
    if isHopping then return false end
    isHopping = true
    hopServerQueue = {}
    releaseHopLock(6)
    FarmStatusText = "Trạng thái: " .. (reasonText or "Đang tìm sv ít người & ping thấp...")

    local candidates = {}
    local seenIds = {}
    local cursor = ""
    local curJob = tostring(game.JobId)

    for _ = 1, 10 do
        local data = fetchServerListHttp(cursor)
        if data and typeof(data.data) == "table" then
            for _, srv in ipairs(data.data) do
                local sid = tostring(srv.id or "")
                local playing = tonumber(srv.playing) or 0
                local maxPlr = tonumber(srv.maxPlayers) or 12
                local pingVal = tonumber(srv.ping)
                if sid ~= ""
                    and sid ~= curJob
                    and not failedHopJobIds[sid]
                    and not visitedHopJobIds[sid]
                    and not seenIds[sid]
                    and playing > 0
                    and playing < maxPlr then
                    seenIds[sid] = true
                    local effectivePing = (pingVal and pingVal > 0) and pingVal or 999
                    table.insert(candidates, {
                        id = sid,
                        playing = playing,
                        maxPlayers = maxPlr,
                        ping = pingVal,
                        score = (playing * 1000) + effectivePing
                    })
                end
            end
            if typeof(data.nextPageCursor) == "string" and data.nextPageCursor ~= "" then
                cursor = data.nextPageCursor
            else
                break
            end
        else
            break
        end
    end

    if #candidates == 0 then
        visitedHopJobIds = {[curJob] = true}
        failedHopJobIds = {}
        local retryCursor = ""
        for _ = 1, 5 do
            local data = fetchServerListHttp(retryCursor)
            if data and typeof(data.data) == "table" then
                for _, srv in ipairs(data.data) do
                    local sid = tostring(srv.id or "")
                    local playing = tonumber(srv.playing) or 0
                    local maxPlr = tonumber(srv.maxPlayers) or 12
                    local pingVal = tonumber(srv.ping)
                    if sid ~= "" and sid ~= curJob and not seenIds[sid] and playing > 0 and playing < maxPlr then
                        seenIds[sid] = true
                        table.insert(candidates, {
                            id = sid,
                            playing = playing,
                            maxPlayers = maxPlr,
                            ping = pingVal
                        })
                    end
                end
                if typeof(data.nextPageCursor) == "string" and data.nextPageCursor ~= "" then
                    retryCursor = data.nextPageCursor
                else
                    break
                end
            else
                break
            end
        end
    end

    if #candidates > 0 then
        if FarmState.HopLowPing then
            table.sort(candidates, function(a, b)
                if a.playing ~= b.playing then
                    return a.playing < b.playing
                end
                local pa = (a.ping and a.ping > 0) and a.ping or 9999
                local pb = (b.ping and b.ping > 0) and b.ping or 9999
                if pa ~= pb then
                    return pa < pb
                end
                return a.id < b.id
            end)
        else
            local startIdx = math.random(1, #candidates)
            local rotated = {}
            for i = 1, #candidates do
                local idx = ((startIdx + i - 2) % #candidates) + 1
                table.insert(rotated, candidates[idx])
            end
            candidates = rotated
        end

        hopServerQueue = {}
        for i = 1, math.min(#candidates, 25) do
            table.insert(hopServerQueue, candidates[i])
        end

        local firstSrv = table.remove(hopServerQueue, 1)
        lastAttemptedServerId = firstSrv.id
        visitedHopJobIds[firstSrv.id] = true
        local pingTxt = (firstSrv.ping and firstSrv.ping > 0) and (tostring(math.floor(firstSrv.ping)) .. "ms") or "auto"
        FarmStatusText = string.format("Trạng thái: Hop sv %d/%d ng | Ping %s...", firstSrv.playing, firstSrv.maxPlayers, pingTxt)

        local okTry = pcall(function()
            TeleportService:TeleportToPlaceInstance(game.PlaceId, firstSrv.id, LocalPlayer)
        end)
        if okTry then
            return true
        end
    end

    FarmStatusText = "Trạng thái: Đang chuyển server ngẫu nhiên..."
    local okRand = pcall(function()
        TeleportService:Teleport(game.PlaceId, LocalPlayer)
    end)
    if not okRand then
        isHopping = false
    end
    return okRand
end

-- ==========================================
-- DROP TRÁI ĐÃ CÓ TRONG TÚI / ĐANG CẦM
-- ==========================================
local function dropOwnedFruits()
    local backpack = LocalPlayer:FindFirstChild("Backpack")
    local char = getCharacter()
    local hum = getHumanoid()
    local root = getRoot()
    if not char or not hum or not root then
        return false, "Không tìm thấy nhân vật để thả trái."
    end

    local fruitTools = {}
    for _, item in ipairs(char:GetChildren()) do
        if isFruitTool(item) then
            table.insert(fruitTools, item)
        end
    end
    if backpack then
        for _, item in ipairs(backpack:GetChildren()) do
            if isFruitTool(item) then
                table.insert(fruitTools, item)
            end
        end
    end

    if #fruitTools == 0 then
        return false, "Bạn đang không cầm hoặc có trái nào trong túi để thả."
    end

    local droppedCount = 0
    for _, tool in ipairs(fruitTools) do
        if tool and tool.Parent then
            local fruitName = tool.Name
            pcall(function()
                if tool.Parent ~= char then
                    hum:EquipTool(tool)
                end
            end)
            task.wait(0.15)

            local droppedOk = false
            pcall(function()
                if tool.Parent == char then
                    tool.Parent = Workspace
                    droppedOk = true
                end
            end)
            task.wait(0.1)

            local handle = tool:FindFirstChild("Handle") or tool:FindFirstChildWhichIsA("BasePart")
            if handle then
                pcall(function()
                    handle.CFrame = root.CFrame * CFrame.new(0, 1.5, -4)
                    handle.AssemblyLinearVelocity = Vector3.zero
                end)
            end

            if droppedOk and tool.Parent == Workspace then
                droppedCount = droppedCount + 1
                knownToolSpawnTime[getUid(tool)] = {
                    firstSeen = os.clock(),
                    isPlayerDrop = true,
                    isSpam = false
                }
                FarmStatusText = "Trạng thái: Đã thả trái " .. fruitName
            end
            task.wait(0.15)
        end
    end

    if droppedCount > 0 then
        return true, string.format("Đã thả %d trái ra ngoài!", droppedCount)
    end
    return false, "Game chặn thả trực tiếp trái này (không thể drop)."
end

-- ==========================================
-- HỆ THỐNG ESP
-- ==========================================
local function createTag(adornee, tagName, titleText, color)
    if not adornee or not adornee.Parent then return end
    local existing = ESPFolder:FindFirstChild(tagName)
    if existing then
        if existing.Adornee ~= adornee then
            existing.Adornee = adornee
        end
        local label = existing:FindFirstChild("TextLabel")
        if label then
            label.Text = titleText
            label.TextColor3 = color
        end
        return
    end

    local bb = Instance.new("BillboardGui")
    bb.Name = tagName
    bb.Adornee = adornee
    bb.Size = UDim2.new(0, 220, 0, 38)
    bb.StudsOffset = Vector3.new(0, 2.5, 0)
    bb.AlwaysOnTop = true
    bb.Parent = ESPFolder

    local lbl = Instance.new("TextLabel")
    lbl.Name = "TextLabel"
    lbl.Size = UDim2.new(1, 0, 1, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = titleText
    lbl.TextColor3 = color
    lbl.TextStrokeTransparency = 0.25
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 12
    lbl.Parent = bb
end

local function updateESP()
    if not ESPFolder.Parent then
        ESPFolder.Parent = Workspace
    end

    local activeTags = {}
    local hasMirage, miragePos, mirageRadius = getMirageIslandInfo()

    if ESPState.Players then
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer and plr.Character then
                local head = plr.Character:FindFirstChild("Head")
                local hum = plr.Character:FindFirstChildOfClass("Humanoid")
                if head and hum and hum.Health > 0 then
                    local tagId = "ESP_Plr_" .. plr.Name
                    activeTags[tagId] = true
                    local dist = math.floor(getDistance(head.Position))
                    local hp = math.floor(hum.Health)
                    createTag(head, tagId, string.format("%s [%d HP]\n(%dm)", plr.DisplayName, hp, dist), Color3.fromRGB(255, 95, 95))
                end
            end
        end
    end

    if ESPState.Fruits then
        for _, obj in ipairs(Workspace:GetChildren()) do
            if isDroppedFruitObj(obj) then
                local handle = obj:FindFirstChild("Handle") or obj:FindFirstChildWhichIsA("BasePart")
                if handle and handle.Parent then
                    local tagId = "ESP_Fruit_" .. getUid(obj)
                    activeTags[tagId] = true
                    local dist = math.floor(getDistance(handle.Position))
                    local srcTag = classifyFruitSource(obj, handle)
                    local beliVal = getFruitBeliValue(obj)
                    local beliTag = beliVal and ("$" .. formatBeliShort(beliVal)) or "$?"
                    local col = Color3.fromRGB(255, 215, 70)
                    if srcTag == "Player Drop" then
                        col = Color3.fromRGB(255, 130, 215)
                    elseif srcTag == "Spam" then
                        col = Color3.fromRGB(165, 175, 195)
                    end
                    createTag(handle, tagId, string.format("[%s] %s [%s]\n(%dm)", srcTag, obj.Name, beliTag, dist), col)
                end
            end
        end
    end

    if ESPState.SpecialItems then
        for _, e in ipairs(findSpecialItems()) do
            local tagId = "ESP_Spec_" .. getUid(e.tool)
            activeTags[tagId] = true
            local dist = math.floor(getDistance(e.part.Position))
            createTag(e.part, tagId, string.format("[FIST / CHALICE] %s\n(%dm)", e.tool.Name, dist), Color3.fromRGB(80, 255, 175))
        end
    end

    if ESPState.LegendarySwords then
        for _, dl in ipairs(Scan.legSwordDealers) do
            if dl.obj and dl.obj.Parent and isLegendarySwordDealerNpc(dl.obj) and dl.part and dl.part.Parent then
                local tagId = "ESP_LegSwordDealer_" .. getUid(dl.obj)
                activeTags[tagId] = true
                local dist = math.floor(getDistance(dl.part.Position))
                createTag(dl.part, tagId, string.format("[ÔNG BÁN KIẾM LEGEND]\n(%dm)", dist), Color3.fromRGB(255, 135, 235))
            end
        end
    end

    if ESPState.MirageChests and hasMirage and miragePos then
        for _, obj in ipairs(Scan.mirageChests) do
            if isChestValid(obj) then
                local part = getChestPart(obj)
                if part and isPartOnMirageIsland(part.Position, miragePos, mirageRadius) then
                    local tagId = "ESP_MirageChest_" .. getUid(obj)
                    activeTags[tagId] = true
                    local dist = math.floor(getDistance(part.Position))
                    local _, tierLabel = getChestTierInfo(obj)
                    createTag(part, tagId, string.format("[ĐẢO BÍ ẨN - %s]\n(%dm)", tierLabel, dist), Color3.fromRGB(255, 180, 70))
                end
            end
        end
    end

    if ESPState.Chests then
        for _, obj in ipairs(Scan.chests) do
            if isChestValid(obj) then
                local part = getChestPart(obj)
                if part then
                    local onMirage = hasMirage and miragePos and isPartOnMirageIsland(part.Position, miragePos, mirageRadius)
                    if not (ESPState.MirageChests and onMirage) then
                        local dist = math.floor(getDistance(part.Position))
                        if dist <= 5000 then
                            local tagId = "ESP_Chest_" .. getUid(obj)
                            activeTags[tagId] = true
                            local _, chestLabel, chestColor = getChestTierInfo(obj)
                            createTag(part, tagId, string.format("%s (%dm)", chestLabel, dist), chestColor)
                        end
                    end
                end
            end
        end
    end

    if ESPState.Flowers then
        local flowerMap = {
            ["Flower1"] = {name = "Hoa Xanh (Blue)", color = Color3.fromRGB(80, 170, 255)},
            ["Flower2"] = {name = "Hoa Đỏ (Red)", color = Color3.fromRGB(255, 80, 80)},
            ["Flower3"] = {name = "Hoa Vàng (Yellow)", color = Color3.fromRGB(255, 230, 80)}
        }
        for rawName, info in pairs(flowerMap) do
            local fl = Workspace:FindFirstChild(rawName)
            if fl and fl:IsA("BasePart") and fl.Transparency < 1 then
                local tagId = "ESP_Fl_" .. rawName
                activeTags[tagId] = true
                local dist = math.floor(getDistance(fl.Position))
                createTag(fl, tagId, string.format("%s (%dm)", info.name, dist), info.color)
            end
        end
    end

    for _, child in ipairs(ESPFolder:GetChildren()) do
        if not activeTags[child.Name] then
            child:Destroy()
        elseif string.sub(child.Name, 1, 10) == "ESP_Chest_" or string.sub(child.Name, 1, 16) == "ESP_MirageChest_" then
            local part = child.Adornee
            if not part or not part.Parent then
                child:Destroy()
            end
        end
    end
end

-- ==========================================
-- HEARTBEAT CFRAME MOVER
-- ==========================================
local function stopCurrentTween()
    if activeTween then
        pcall(function()
            activeTween:Cancel()
        end)
        activeTween = nil
    end
    local root = getRoot()
    if root then
        local bv = root:FindFirstChild("CutTay_BodyVel")
        if bv then bv:Destroy() end
        pcall(function()
            root.AssemblyLinearVelocity = Vector3.zero
            root.AssemblyAngularVelocity = Vector3.zero
        end)
    end
    local hum = getHumanoid()
    if hum and hum.Health > 0 then
        pcall(function()
            hum.PlatformStand = false
            if hum:GetState() == Enum.HumanoidStateType.Physics then
                hum:ChangeState(Enum.HumanoidStateType.GettingUp)
            end
        end)
    end
end

local function setCharacterNoClip(enabled)
    local char = getCharacter()
    if not char then return end
    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") then
            pcall(function()
                part.CanCollide = not enabled
            end)
        end
    end
end

local function ensureHoverVelocity(root)
    if not root or not root.Parent then return nil end
    local bv = root:FindFirstChild("CutTay_BodyVel")
    if not bv then
        bv = Instance.new("BodyVelocity")
        bv.Name = "CutTay_BodyVel"
        bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
        bv.Velocity = Vector3.zero
        bv.Parent = root
    end
    return bv
end

local function tweenToPosition(targetPos, cancelCheck, opts)
    opts = opts or {}
    local yOffset = opts.yOffset or 0
    local stopRadius = opts.stopRadius or 0
    local dwell = opts.dwell or 0.06

    local root = getRoot()
    local hum = getHumanoid()
    if not root or not hum or hum.Health <= 0 or not targetPos then
        return false
    end

    stopCurrentTween()

    local goalPos = targetPos + Vector3.new(0, yOffset, 0)
    if stopRadius > 0 then
        local delta = goalPos - root.Position
        if delta.Magnitude <= stopRadius then
            return true
        end
        goalPos = goalPos - delta.Unit * stopRadius
    end

    local origCollide = {}
    local noclipParts = {}
    local char = getCharacter()
    if char then
        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") then
                origCollide[part] = part.CanCollide
                table.insert(noclipParts, part)
            end
        end
    end

    local bv = ensureHoverVelocity(root)
    pcall(function()
        if hum.Sit then hum.Sit = false end
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
    end)

    local currentPos = root.Position
    local rotOnly = root.CFrame - root.CFrame.Position
    local arrived = false
    local cancelled = false
    local startClock = os.clock()
    local maxDuration = math.max(2.0, ((goalPos - currentPos).Magnitude / math.clamp(TWEEN_SPEED, MIN_SPEED, MAX_SPEED)) + 4.0)

    local hbConn
    hbConn = RunService.Heartbeat:Connect(function(dt)
        if cancelled or arrived then return end

        if (os.clock() - startClock) > maxDuration then
            cancelled = true
            return
        end
        if cancelCheck and cancelCheck() then
            cancelled = true
            return
        end

        local curChar = getCharacter()
        local curHum = getHumanoid()
        local curRoot = curChar and (curChar:FindFirstChild("HumanoidRootPart") or curChar:FindFirstChild("Torso") or curChar:FindFirstChild("UpperTorso"))
        if not curRoot or not curHum or curHum.Health <= 0 then
            cancelled = true
            return
        end
        root = curRoot
        hum = curHum

        for _, p in ipairs(noclipParts) do
            if p.Parent then p.CanCollide = false end
        end

        local stepDist = math.clamp(TWEEN_SPEED, MIN_SPEED, MAX_SPEED) * math.min(dt, 0.1)
        local toGoal = goalPos - currentPos
        local distLeft = toGoal.Magnitude

        if distLeft <= math.max(2.5, stepDist) then
            currentPos = goalPos
            arrived = true
        else
            currentPos = currentPos + toGoal.Unit * stepDist
        end

        pcall(function()
            root.AssemblyLinearVelocity = Vector3.zero
            root.AssemblyAngularVelocity = Vector3.zero
            root.CFrame = CFrame.new(currentPos) * rotOnly
        end)
    end)

    while not arrived and not cancelled do
        task.wait(0.03)
    end

    if hbConn then
        hbConn:Disconnect()
    end
    if bv and bv.Parent then
        bv:Destroy()
    end

    for part, wasCollide in pairs(origCollide) do
        pcall(function() part.CanCollide = wasCollide end)
    end

    pcall(function()
        if arrived and root and root.Parent then
            root.CFrame = CFrame.new(goalPos) * rotOnly
            root.AssemblyLinearVelocity = Vector3.zero
        end
    end)

    if arrived and not cancelled then
        local t0 = os.clock()
        while (os.clock() - t0) < dwell do
            task.wait(0.03)
        end
    end

    return arrived and not cancelled
end

local function teleportToMirageIsland()
    local found, miragePos = getMirageIslandInfo()
    if not found then
        FarmStatusText = "Trạng thái: Server hiện tại chưa có Đảo Bí Ẩn"
        return false
    end
    if not miragePos then
        FarmStatusText = "Trạng thái: Đã thấy Đảo Bí Ẩn nhưng chưa lấy được tọa độ"
        return false
    end
    FarmStatusText = string.format("Trạng thái: Đang bay tới Đảo Bí Ẩn (%.0fm)", getDistance(miragePos))
    local ok = tweenToPosition(miragePos, function() return false end, {yOffset = 35, stopRadius = 15, dwell = 0.25})
    FarmStatusText = ok and "Trạng thái: Đã tới Đảo Bí Ẩn!" or "Trạng thái: Bay tới Đảo Bí Ẩn bị hủy"
    return ok
end

local function findNearestChestFromList(list, mirageOnly)
    local bestObj, bestPart = nil, nil
    local bestDist = math.huge
    local now = os.clock()
    local hasMirage, miragePos, mirageRadius = getMirageIslandInfo()

    for _, obj in ipairs(list) do
        if isChestValid(obj) then
            local part = getChestPart(obj)
            if part then
                local okZone = true
                if mirageOnly then
                    okZone = hasMirage and miragePos and isPartOnMirageIsland(part.Position, miragePos, mirageRadius)
                end
                if okZone then
                    local uid = getUid(obj)
                    local cdUntil = visitedChestCooldown[uid] or 0
                    if now >= cdUntil and (failedChestCount[uid] or 0) < 5 then
                        local d = getDistance(part.Position)
                        if d < bestDist then
                            bestDist = d
                            bestObj = obj
                            bestPart = part
                        end
                    end
                end
            end
        end
    end

    return bestObj, bestPart, bestDist
end

local function findNearestMoneyChest()
    return findNearestChestFromList(Scan.chests, false)
end

local function findNearestMirageChest()
    if #Scan.mirageChests > 0 then
        local o, p, d = findNearestChestFromList(Scan.mirageChests, true)
        if o and p then return o, p, d end
    end
    return findNearestChestFromList(Scan.chests, true)
end

local function isFruitIgnoredByBeli(obj)
    if not FarmState.IgnoreUnder1MBeli then
        return false
    end
    local beliVal = getFruitBeliValue(obj)
    if typeof(beliVal) == "number" and beliVal < MIN_FRUIT_BELI_VALUE then
        return true
    end
    return false
end

local function findDroppedFruits()
    local fruits = {}
    for _, obj in ipairs(Workspace:GetChildren()) do
        if isDroppedFruitObj(obj) then
            local handle = obj:FindFirstChild("Handle") or obj:FindFirstChildWhichIsA("BasePart")
            if handle and handle.Parent then
                local src = classifyFruitSource(obj, handle)
                local dist = getDistance(handle.Position)
                local beliVal = getFruitBeliValue(obj)
                local skipUnder1MBeli = isFruitIgnoredByBeli(obj)
                local skipPlayerDrop = FarmState.IgnorePlayerDrop and (src == "Player Drop" or src == "Spam")
                if not skipUnder1MBeli and not skipPlayerDrop then
                    table.insert(fruits, {
                        tool = obj,
                        part = handle,
                        source = src,
                        distance = dist,
                        beli = beliVal
                    })
                end
            end
        end
    end
    table.sort(fruits, function(a, b)
        return (a.distance or math.huge) < (b.distance or math.huge)
    end)
    return fruits
end

local function getFruitStoreId(tool)
    if not tool then return nil end
    local fruitVal = tool:FindFirstChild("Fruit")
    if fruitVal and fruitVal:IsA("StringValue") and fruitVal.Value ~= "" then
        return fruitVal.Value
    end
    local cleanName = string.gsub(tool.Name, "%s*Fruit$", "")
    if string.find(cleanName, "-") then
        return cleanName
    end
    return cleanName .. "-" .. cleanName
end

local function equipAndStoreFruits()
    if not FarmState.AutoStore then return end
    local backpack = LocalPlayer:FindFirstChild("Backpack")
    local char = getCharacter()
    local hum = getHumanoid()
    if not backpack or not char or not hum then return end

    local commF = ReplicatedStorage:FindFirstChild("Remotes") and ReplicatedStorage.Remotes:FindFirstChild("CommF_")

    local candidates = {}
    for _, item in ipairs(char:GetChildren()) do
        if isFruitTool(item) then table.insert(candidates, item) end
    end
    for _, item in ipairs(backpack:GetChildren()) do
        if isFruitTool(item) then table.insert(candidates, item) end
    end

    for _, tool in ipairs(candidates) do
        if not FarmState.AutoStore then break end
        if tool and tool.Parent and (storeCooldown[getUid(tool)] or 0) <= os.clock() then
            local fruitName = tool.Name
            FarmStatusText = "Trạng thái: Đang cầm " .. fruitName
            pcall(function()
                if tool.Parent == backpack then hum:EquipTool(tool) end
            end)
            task.wait(0.25)

            FarmStatusText = "Trạng thái: Đang Store " .. fruitName
            local storedOk = false
            if commF then
                pcall(function()
                    commF:InvokeServer("StoreFruit", getFruitStoreId(tool), tool)
                end)
            end
            task.wait(0.35)

            if not tool.Parent or (tool.Parent ~= backpack and tool.Parent ~= char) then
                storedOk = true
            else
                storeCooldown[getUid(tool)] = os.clock() + 8
            end

            local alertKey = "Store_" .. fruitName .. "_" .. tostring(math.floor(os.clock() / 5))
            if storedOk and not alertedKeys[alertKey] then
                alertedKeys[alertKey] = true
                sendWebhook(
                    "Đã Store Trái Ác Quỷ Thành Công",
                    string.format("**Trái:** %s\n**Khu vực:** %s", fruitName, getSeaName()),
                    16766720
                )
            end
        end
    end
end

local function checkCollectedSpecialItems()
    local containers = {LocalPlayer:FindFirstChild("Backpack"), getCharacter()}
    for _, container in ipairs(containers) do
        if container then
            for _, item in ipairs(container:GetChildren()) do
                if item:IsA("Tool") and isFistOrGodChaliceTool(item) then
                    local uniqueKey = "Picked_" .. item.Name .. "_" .. getUid(item)
                    if not alertedKeys[uniqueKey] then
                        alertedKeys[uniqueKey] = true
                        FarmStatusText = "Trạng thái: Đã nhặt " .. item.Name
                        sendWebhook(
                            "Nhặt Được Fist of Darkness / God's Chalice!",
                            string.format("**Vật phẩm:** %s\n**Khu vực:** %s", item.Name, getSeaName()),
                            3066993
                        )
                    end
                end
            end
        end
    end
end

-- ==========================================
-- EXPORT / IMPORT & FILE CONFIG
-- ==========================================
local function buildConfigString(includeWebhook)
    local data = {
        hub = HUB_NAME,
        speed = math.clamp(TWEEN_SPEED, MIN_SPEED, MAX_SPEED),
        webhook = includeWebhook and WEBHOOK_URL or nil,
        esp = ESPState,
        farm = FarmState
    }
    return HttpService:JSONEncode(data)
end

local function saveConfigToDeviceFile()
    if typeof(writefile) ~= "function" then
        return false, "Executor không hỗ trợ writefile để lưu file."
    end
    local ok, err = pcall(function()
        writefile(CONFIG_FILE_NAME, buildConfigString(true))
    end)
    if ok then
        return true, "Đã tạo & lưu file: " .. CONFIG_FILE_NAME
    end
    return false, "Lỗi lưu file: " .. tostring(err)
end

local function loadConfigFromDeviceFile()
    if typeof(readfile) ~= "function" then
        return false, "Executor không hỗ trợ readfile để đọc file."
    end
    if typeof(isfile) == "function" then
        local exists = false
        pcall(function() exists = isfile(CONFIG_FILE_NAME) end)
        if not exists then
            return false, "Chưa có file " .. CONFIG_FILE_NAME .. " trên thiết bị."
        end
    end
    local ok, content = pcall(function()
        return readfile(CONFIG_FILE_NAME)
    end)
    if not ok or not content or content == "" then
        return false, "Không đọc được nội dung file " .. CONFIG_FILE_NAME
    end
    return true, content
end

-- ==========================================
-- GIAO DIỆN 2 CỘT + NÚT TRÒN "CTH"
-- ==========================================
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "BF_ServerStatus"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = PlayerGui

local ToggleMenuBtn = Instance.new("TextButton")
ToggleMenuBtn.Name = "ToggleMenuBtn"
ToggleMenuBtn.Size = UDim2.new(0, 44, 0, 44)
ToggleMenuBtn.Position = UDim2.new(0, 14, 0, 46)
ToggleMenuBtn.BackgroundColor3 = Color3.fromRGB(24, 27, 34)
ToggleMenuBtn.Text = TOGGLE_SYMBOL
ToggleMenuBtn.TextColor3 = Color3.fromRGB(255, 224, 102)
ToggleMenuBtn.Font = Enum.Font.GothamBold
ToggleMenuBtn.TextSize = 12
ToggleMenuBtn.Active = true
ToggleMenuBtn.Draggable = true
ToggleMenuBtn.Parent = ScreenGui
Instance.new("UICorner", ToggleMenuBtn).CornerRadius = UDim.new(1, 0)
local ToggleStroke = Instance.new("UIStroke", ToggleMenuBtn)
ToggleStroke.Color = Color3.fromRGB(255, 200, 75)
ToggleStroke.Thickness = 1.5

local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.new(0, 470, 0, 290)
MainFrame.Position = UDim2.new(0.5, -235, 0.5, -145)
MainFrame.BackgroundColor3 = Color3.fromRGB(20, 22, 27)
MainFrame.BackgroundTransparency = 0.06
MainFrame.BorderSizePixel = 0
MainFrame.Active = true
MainFrame.Draggable = true
MainFrame.Visible = menuVisible
MainFrame.Parent = ScreenGui
Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0, 10)
local MainStroke = Instance.new("UIStroke", MainFrame)
MainStroke.Color = Color3.fromRGB(58, 64, 78)
MainStroke.Thickness = 1.2

local TopBar = Instance.new("Frame")
TopBar.Size = UDim2.new(1, 0, 0, 30)
TopBar.BackgroundColor3 = Color3.fromRGB(26, 29, 36)
TopBar.BorderSizePixel = 0
TopBar.Parent = MainFrame
Instance.new("UICorner", TopBar).CornerRadius = UDim.new(0, 10)

local HubTitle = Instance.new("TextLabel")
HubTitle.Size = UDim2.new(1, -80, 1, 0)
HubTitle.Position = UDim2.new(0, 12, 0, 0)
HubTitle.BackgroundTransparency = 1
HubTitle.Text = HUB_NAME .. " (" .. TOGGLE_SYMBOL .. ")"
HubTitle.TextColor3 = Color3.fromRGB(255, 218, 95)
HubTitle.Font = Enum.Font.GothamBold
HubTitle.TextSize = 12
HubTitle.TextXAlignment = Enum.TextXAlignment.Left
HubTitle.Parent = TopBar

local MinBtn = Instance.new("TextButton")
MinBtn.Size = UDim2.new(0, 24, 0, 22)
MinBtn.Position = UDim2.new(1, -54, 0.5, -11)
MinBtn.BackgroundColor3 = Color3.fromRGB(42, 47, 58)
MinBtn.Text = "-"
MinBtn.TextColor3 = Color3.fromRGB(240, 240, 240)
MinBtn.Font = Enum.Font.GothamBold
MinBtn.TextSize = 13
MinBtn.Parent = TopBar
Instance.new("UICorner", MinBtn).CornerRadius = UDim.new(0, 5)

local CloseBtn = Instance.new("TextButton")
CloseBtn.Size = UDim2.new(0, 24, 0, 22)
CloseBtn.Position = UDim2.new(1, -26, 0.5, -11)
CloseBtn.BackgroundColor3 = Color3.fromRGB(165, 52, 52)
CloseBtn.Text = "X"
CloseBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.TextSize = 11
CloseBtn.Parent = TopBar
Instance.new("UICorner", CloseBtn).CornerRadius = UDim.new(0, 5)

local LeftSidebar = Instance.new("Frame")
LeftSidebar.Size = UDim2.new(0, 152, 1, -36)
LeftSidebar.Position = UDim2.new(0, 6, 0, 33)
LeftSidebar.BackgroundColor3 = Color3.fromRGB(24, 27, 33)
LeftSidebar.BorderSizePixel = 0
LeftSidebar.Parent = MainFrame
Instance.new("UICorner", LeftSidebar).CornerRadius = UDim.new(0, 8)

local SearchBox = Instance.new("TextBox")
SearchBox.Size = UDim2.new(1, -12, 0, 24)
SearchBox.Position = UDim2.new(0, 6, 0, 6)
SearchBox.BackgroundColor3 = Color3.fromRGB(34, 38, 47)
SearchBox.TextColor3 = Color3.fromRGB(235, 240, 245)
SearchBox.PlaceholderText = "Search mục..."
SearchBox.PlaceholderColor3 = Color3.fromRGB(145, 152, 165)
SearchBox.Text = ""
SearchBox.ClearTextOnFocus = false
SearchBox.Font = Enum.Font.GothamMedium
SearchBox.TextSize = 10
SearchBox.TextXAlignment = Enum.TextXAlignment.Left
SearchBox.Parent = LeftSidebar
Instance.new("UICorner", SearchBox).CornerRadius = UDim.new(0, 6)

local NavList = Instance.new("ScrollingFrame")
NavList.Size = UDim2.new(1, -8, 1, -36)
NavList.Position = UDim2.new(0, 4, 0, 34)
NavList.BackgroundTransparency = 1
NavList.ScrollBarThickness = 2
NavList.CanvasSize = UDim2.new(0, 0, 0, 0)
NavList.AutomaticCanvasSize = Enum.AutomaticSize.Y
NavList.Parent = LeftSidebar

local NavLayout = Instance.new("UIListLayout", NavList)
NavLayout.Padding = UDim.new(0, 4)

local RightPanel = Instance.new("Frame")
RightPanel.Size = UDim2.new(1, -168, 1, -36)
RightPanel.Position = UDim2.new(0, 162, 0, 33)
RightPanel.BackgroundColor3 = Color3.fromRGB(26, 29, 36)
RightPanel.BorderSizePixel = 0
RightPanel.Parent = MainFrame
Instance.new("UICorner", RightPanel).CornerRadius = UDim.new(0, 8)

local SectionHeader = Instance.new("TextLabel")
SectionHeader.Size = UDim2.new(1, -16, 0, 24)
SectionHeader.Position = UDim2.new(0, 10, 0, 4)
SectionHeader.BackgroundTransparency = 1
SectionHeader.Text = "Trạng thái và máy chủ"
SectionHeader.TextColor3 = Color3.fromRGB(245, 247, 250)
SectionHeader.Font = Enum.Font.GothamBold
SectionHeader.TextSize = 12
SectionHeader.TextXAlignment = Enum.TextXAlignment.Left
SectionHeader.Parent = RightPanel

local function makeContentPage()
    local sf = Instance.new("ScrollingFrame")
    sf.Size = UDim2.new(1, -14, 1, -32)
    sf.Position = UDim2.new(0, 7, 0, 29)
    sf.BackgroundTransparency = 1
    sf.ScrollBarThickness = 3
    sf.CanvasSize = UDim2.new(0, 0, 0, 0)
    sf.AutomaticCanvasSize = Enum.AutomaticSize.Y
    sf.Visible = false
    sf.Parent = RightPanel
    local lay = Instance.new("UIListLayout", sf)
    lay.Padding = UDim.new(0, 5)
    return sf
end

local PageStatus = makeContentPage()
PageStatus.Visible = true
local PageFarm = makeContentPage()
local PageHop = makeContentPage()
local PageEsp = makeContentPage()
local PageNpc = makeContentPage()
local PageSetting = makeContentPage()
local PageWebhook = makeContentPage()
local PageConfig = makeContentPage()

local pages = {
    Status = {frame = PageStatus, title = "Trạng thái và máy chủ"},
    Farm = {frame = PageFarm, title = "Farm"},
    Hop = {frame = PageHop, title = "Hop Ít Người / Ping Thấp & Đảo Bí Ẩn"},
    Esp = {frame = PageEsp, title = "ESP hiển thị"},
    Npc = {frame = PageNpc, title = "NPC & Tween bay"},
    Setting = {frame = PageSetting, title = "Setting"},
    Webhook = {frame = PageWebhook, title = "Discord Webhook"},
    Config = {frame = PageConfig, title = "File & Copy Config"}
}

local navButtons = {}
local function selectPage(key)
    for k, info in pairs(pages) do
        info.frame.Visible = (k == key)
    end
    if pages[key] then
        SectionHeader.Text = pages[key].title
    end
    for k, btn in pairs(navButtons) do
        local active = (k == key)
        btn.BackgroundColor3 = active and Color3.fromRGB(44, 49, 60) or Color3.fromRGB(24, 27, 33)
        btn.TextColor3 = active and Color3.fromRGB(255, 222, 95) or Color3.fromRGB(185, 192, 205)
        local bar = btn:FindFirstChild("ActiveBar")
        if bar then bar.Visible = active end
    end
end

local function createNavButton(key, labelText)
    local btn = Instance.new("TextButton")
    btn.Name = "Nav_" .. key
    btn.Size = UDim2.new(1, 0, 0, 28)
    btn.BackgroundColor3 = Color3.fromRGB(24, 27, 33)
    btn.Text = labelText
    btn.TextColor3 = Color3.fromRGB(185, 192, 205)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 10
    btn.TextXAlignment = Enum.TextXAlignment.Left
    btn.Parent = NavList
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)

    local pad = Instance.new("UIPadding", btn)
    pad.PaddingLeft = UDim.new(0, 10)

    local bar = Instance.new("Frame")
    bar.Name = "ActiveBar"
    bar.Size = UDim2.new(0, 3, 0.65, 0)
    bar.Position = UDim2.new(0, 2, 0.175, 0)
    bar.BackgroundColor3 = Color3.fromRGB(255, 215, 80)
    bar.BorderSizePixel = 0
    bar.Visible = false
    bar.Parent = btn
    Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)

    btn.MouseButton1Click:Connect(function()
        selectPage(key)
    end)
    navButtons[key] = btn
end

createNavButton("Status", "Trạng thái và máy chủ")
createNavButton("Farm", "Farm")
createNavButton("Hop", "Hop Ít Ng & Ping Thấp")
createNavButton("Esp", "ESP hiển thị")
createNavButton("Npc", "Ông bán Kiếm & Haki")
createNavButton("Setting", "Setting")
createNavButton("Webhook", "Discord Webhook")
createNavButton("Config", "File & Copy Config")

local function makeInfoCard(parent, initialText, height)
    local card = Instance.new("Frame")
    card.Size = UDim2.new(1, 0, 0, height or 26)
    card.BackgroundColor3 = Color3.fromRGB(35, 39, 48)
    card.BorderSizePixel = 0
    card.Parent = parent
    Instance.new("UICorner", card).CornerRadius = UDim.new(0, 6)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -14, 1, 0)
    lbl.Position = UDim2.new(0, 8, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = initialText
    lbl.TextColor3 = Color3.fromRGB(228, 232, 238)
    lbl.Font = Enum.Font.GothamMedium
    lbl.TextSize = 10
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.TextWrapped = true
    lbl.RichText = true
    lbl.Parent = card
    return lbl
end

local toggleRefreshers = {}
local function createRowToggle(parent, labelText, stateTable, key, defaultOn, onToggle)
    local row = Instance.new("TextButton")
    row.Size = UDim2.new(1, 0, 0, 28)
    row.BackgroundColor3 = Color3.fromRGB(35, 39, 48)
    row.Text = ""
    row.Parent = parent
    Instance.new("UICorner", row).CornerRadius = UDim.new(0, 6)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -56, 1, 0)
    lbl.Position = UDim2.new(0, 8, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = labelText
    lbl.TextColor3 = Color3.fromRGB(232, 236, 242)
    lbl.Font = Enum.Font.GothamMedium
    lbl.TextSize = 10
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = row

    local badge = Instance.new("TextLabel")
    badge.Size = UDim2.new(0, 40, 0, 18)
    badge.Position = UDim2.new(1, -46, 0.5, -9)
    badge.Font = Enum.Font.GothamBold
    badge.TextSize = 9
    badge.Parent = row
    Instance.new("UICorner", badge).CornerRadius = UDim.new(0, 5)

    local function refresh()
        if stateTable[key] then
            badge.Text = "ON"
            badge.BackgroundColor3 = Color3.fromRGB(46, 168, 92)
            badge.TextColor3 = Color3.fromRGB(255, 255, 255)
        else
            badge.Text = "OFF"
            badge.BackgroundColor3 = Color3.fromRGB(58, 63, 75)
            badge.TextColor3 = Color3.fromRGB(195, 200, 210)
        end
    end

    stateTable[key] = defaultOn or false
    refresh()
    table.insert(toggleRefreshers, refresh)

    row.MouseButton1Click:Connect(function()
        stateTable[key] = not stateTable[key]
        refresh()
        if not FarmState.AutoChest and not FarmState.AutoMirageChest and not FarmState.AutoFruit and not FarmState.AutoSpecial and not FarmState.AutoTweenSwordDealer and not FarmState.AutoTweenHakiDealer then
            stopCurrentTween()
            setCharacterNoClip(false)
        end
        if onToggle then pcall(onToggle) end
    end)
end

local function createActionBtn(parent, text, bgColor, onClick)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, 0, 0, 27)
    b.BackgroundColor3 = bgColor or Color3.fromRGB(52, 98, 195)
    b.Text = text
    b.TextColor3 = Color3.fromRGB(255, 255, 255)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 10
    b.Parent = parent
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
    b.MouseButton1Click:Connect(onClick)
    return b
end

-- ==========================================
-- NỘI DUNG TRANG 1: TRẠNG THÁI VÀ MÁY CHỦ
-- ==========================================
local CardServerAge = makeInfoCard(PageStatus, "Server đã hoạt động: 0h 0m 0s", 24)
local CardSessionTime = makeInfoCard(PageStatus, "Thời gian phiên: 0h 0m 0s", 24)
local CardChalice = makeInfoCard(PageStatus, "Fist of Darkness hoặc God's Chalice xuất hiện sau: Đang tính...", 28)
local CardEvents = makeInfoCard(PageStatus, "Đảo Bí Ẩn: ✗ | Đảo Tiền Sử: ✗ | Boss: Không có", 26)
local CardServerMeta = makeInfoCard(PageStatus, "Khu vực: ... | Người: ... | Trăng: ... | Ping/FPS: ...", 26)
local CardJobId = makeInfoCard(PageStatus, "JobID: " .. tostring(game.JobId), 26)

local JobRow = Instance.new("Frame")
JobRow.Size = UDim2.new(1, 0, 0, 28)
JobRow.BackgroundTransparency = 1
JobRow.Parent = PageStatus

local CopyJobBtn = Instance.new("TextButton")
CopyJobBtn.Size = UDim2.new(0.30, -2, 1, 0)
CopyJobBtn.Position = UDim2.new(0, 0, 0, 0)
CopyJobBtn.BackgroundColor3 = Color3.fromRGB(52, 105, 205)
CopyJobBtn.Text = "Sao chép Jobid"
CopyJobBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
CopyJobBtn.Font = Enum.Font.GothamBold
CopyJobBtn.TextSize = 10
CopyJobBtn.Parent = JobRow
Instance.new("UICorner", CopyJobBtn).CornerRadius = UDim.new(0, 6)

local JobInput = Instance.new("TextBox")
JobInput.Size = UDim2.new(0.44, -2, 1, 0)
JobInput.Position = UDim2.new(0.31, 0, 0, 0)
JobInput.BackgroundColor3 = Color3.fromRGB(35, 39, 48)
JobInput.TextColor3 = Color3.fromRGB(235, 245, 255)
JobInput.PlaceholderText = "Nhập Jobid..."
JobInput.Text = ""
JobInput.ClearTextOnFocus = false
JobInput.Font = Enum.Font.Code
JobInput.TextSize = 9
JobInput.TextXAlignment = Enum.TextXAlignment.Left
JobInput.Parent = JobRow
Instance.new("UICorner", JobInput).CornerRadius = UDim.new(0, 6)

local JoinJobBtn = Instance.new("TextButton")
JoinJobBtn.Size = UDim2.new(0.24, 0, 1, 0)
JoinJobBtn.Position = UDim2.new(0.76, 0, 0, 0)
JoinJobBtn.BackgroundColor3 = Color3.fromRGB(46, 160, 92)
JoinJobBtn.Text = "Vào máy chủ"
JoinJobBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
JoinJobBtn.Font = Enum.Font.GothamBold
JoinJobBtn.TextSize = 9
JoinJobBtn.Parent = JobRow
Instance.new("UICorner", JoinJobBtn).CornerRadius = UDim.new(0, 6)

local JobFeedback = makeInfoCard(PageStatus, "Sẵn sàng Sao chép hoặc Vào máy chủ bằng Jobid.", 24)

CopyJobBtn.MouseButton1Click:Connect(function()
    local jid = tostring(game.JobId)
    JobInput.Text = jid
    local ok = false
    if typeof(setclipboard) == "function" then
        pcall(function() setclipboard(jid); ok = true end)
    elseif typeof(toclipboard) == "function" then
        pcall(function() toclipboard(jid); ok = true end)
    end
    JobFeedback.Text = ok and ("Đã sao chép Jobid: " .. jid) or ("Jobid: " .. jid .. " (đã điền vào ô)")
end)

JoinJobBtn.MouseButton1Click:Connect(function()
    local ok, msg = joinSpecificJobId(JobInput.Text)
    JobFeedback.Text = msg
end)

-- ==========================================
-- NỘI DUNG TRANG 2: FARM
-- ==========================================
createRowToggle(PageFarm, "Auto Farm Rương", FarmState, "AutoChest", false)
createRowToggle(PageFarm, "Auto Nhặt Rương Đảo Bí Ẩn", FarmState, "AutoMirageChest", false)
createRowToggle(PageFarm, "Auto Collect Fruit (Tween trái)", FarmState, "AutoFruit", false)
createRowToggle(PageFarm, "Aim Skill (Tự khóa mục tiêu)", FarmState, "AimSkill", false)
createRowToggle(PageFarm, "Bỏ qua trái dưới 1M Beli", FarmState, "IgnoreUnder1MBeli", false)
createRowToggle(PageFarm, "Bỏ qua trái Player Drop / Spam", FarmState, "IgnorePlayerDrop", false)
createActionBtn(PageFarm, "Thả Trái Đang Có (Drop Fruit)", Color3.fromRGB(195, 95, 52), function()
    task.spawn(function()
        local _, msg = dropOwnedFruits()
        FarmStatusText = "Trạng thái: " .. msg
    end)
end)
createRowToggle(PageFarm, "Auto Equip & Store + Webhook", FarmState, "AutoStore", true)
createRowToggle(PageFarm, "Auto Nhặt Fist / God's Chalice + Webhook", FarmState, "AutoSpecial", true)

local FarmStatusCard = makeInfoCard(PageFarm, FarmStatusText, 30)

-- ==========================================
-- NỘI DUNG TRANG 3: HOP ÍT NGƯỜI / PING THẤP & ĐẢO BÍ ẨN
-- ==========================================
createRowToggle(PageHop, "Ưu tiên Hop sv ít người & ping thấp", FarmState, "HopLowPing", true)
createRowToggle(PageHop, "Hop tìm Đảo Bí Ẩn (Mirage Island)", FarmState, "HopMirage", false)
createActionBtn(PageHop, "Tele tới Đảo Bí Ẩn (Mirage Island)", Color3.fromRGB(46, 155, 95), function()
    task.spawn(function()
        teleportToMirageIsland()
    end)
end)
createRowToggle(PageHop, "Hop tìm Fist of Darkness & God's Chalice", FarmState, "HopKeyChalice", false)
createRowToggle(PageHop, "Hop tìm Fruit", FarmState, "HopFruit", false)
createRowToggle(PageHop, "Hop tìm Haki (Ông bán Haki)", FarmState, "HopHaki", false)
createRowToggle(PageHop, "Hop tìm Kiếm Legend", FarmState, "HopLegSword", false)
createActionBtn(PageHop, "Hop sv ít người / ping thấp ngay", Color3.fromRGB(62, 92, 165), function()
    stopCurrentTween()
    setCharacterNoClip(false)
    isHopping = false
    hopServer("Đang tìm sv ít người & ping thấp...")
end)

-- ==========================================
-- NỘI DUNG TRANG 4: ESP
-- ==========================================
createRowToggle(PageEsp, "ESP Người chơi (Tên & HP)", ESPState, "Players", false, updateESP)
createRowToggle(PageEsp, "ESP Trái [Spawn / Drop / Giá Beli]", ESPState, "Fruits", true, updateESP)
createRowToggle(PageEsp, "ESP Fist of Darkness & God's Chalice", ESPState, "SpecialItems", true, updateESP)
createRowToggle(PageEsp, "ESP Ông bán Kiếm Legend", ESPState, "LegendarySwords", true, updateESP)
createRowToggle(PageEsp, "ESP Rương Bạc / Vàng / KC", ESPState, "Chests", true, updateESP)
createRowToggle(PageEsp, "ESP Rương Đảo Bí Ẩn", ESPState, "MirageChests", true, updateESP)
createRowToggle(PageEsp, "ESP Hoa Tộc V2", ESPState, "Flowers", false, updateESP)

-- ==========================================
-- NỘI DUNG TRANG 5: ÔNG BÁN KIẾM & ÔNG BÁN HAKI
-- ==========================================
createRowToggle(PageNpc, "Auto Tween tới Ông bán Kiếm Legend", FarmState, "AutoTweenSwordDealer", false)
createActionBtn(PageNpc, "Bay Tween 1 lần tới Ông bán Kiếm Legend", Color3.fromRGB(165, 112, 28), function()
    local pos, name = findSwordDealerPosition()
    if pos then
        task.spawn(function()
            FarmStatusText = "Trạng thái: Đang bay tới " .. tostring(name or "Ông bán Kiếm")
            local ok = tweenToPosition(pos, function() return false end, {stopRadius = 4})
            FarmStatusText = ok and "Trạng thái: Đã tới Ông bán Kiếm!" or "Trạng thái: Bay bị hủy"
        end)
    else
        FarmStatusText = "Trạng thái: Không thấy Ông bán Kiếm ở map này"
    end
end)

createRowToggle(PageNpc, "Auto Tween tới Ông bán Haki", FarmState, "AutoTweenHakiDealer", false)
createActionBtn(PageNpc, "Bay Tween 1 lần tới Ông bán Haki", Color3.fromRGB(115, 70, 175), function()
    local pos, name = findHakiDealerPosition()
    if pos then
        task.spawn(function()
            FarmStatusText = "Trạng thái: Đang bay tới " .. tostring(name or "Ông bán Haki")
            local ok = tweenToPosition(pos, function() return false end, {stopRadius = 4})
            FarmStatusText = ok and "Trạng thái: Đã tới Ông bán Haki!" or "Trạng thái: Bay bị hủy"
        end)
    else
        FarmStatusText = "Trạng thái: Không thấy Ông bán Haki ở map này"
    end
end)

-- ==========================================
-- NỘI DUNG TRANG 6: SETTING (BOOST FPS + CLEAR MAP + SLIDER & Ô NHẬP TỐC BAY)
-- ==========================================
createRowToggle(PageSetting, "Boost FPS (Giảm đồ họa & hiệu ứng)", FarmState, "BoostFPS", false, function()
    if FarmState.BoostFPS then
        pcall(applyBoostFPS)
    end
end)

local ClearMapFeedback = makeInfoCard(PageSetting, "Clear Map: Dọn hiệu ứng, decal & vật thể rác để giảm lag.", 26)
createActionBtn(PageSetting, "Clear Map (Dọn hiệu ứng & rác map)", Color3.fromRGB(185, 68, 68), function()
    local cnt = clearMapEnvironment()
    ClearMapFeedback.Text = string.format("Đã Clear Map (%d mục/hiệu ứng đã xử lý).", cnt)
end)

local SpeedSliderCard = Instance.new("Frame")
SpeedSliderCard.Size = UDim2.new(1, 0, 0, 48)
SpeedSliderCard.BackgroundColor3 = Color3.fromRGB(35, 39, 48)
SpeedSliderCard.Parent = PageSetting
Instance.new("UICorner", SpeedSliderCard).CornerRadius = UDim.new(0, 6)

local SpeedTitleLbl = Instance.new("TextLabel")
SpeedTitleLbl.Size = UDim2.new(1, -74, 0, 20)
SpeedTitleLbl.Position = UDim2.new(0, 8, 0, 3)
SpeedTitleLbl.BackgroundTransparency = 1
SpeedTitleLbl.Text = string.format("Tốc độ bay (%d-%d): %d", MIN_SPEED, MAX_SPEED, TWEEN_SPEED)
SpeedTitleLbl.TextColor3 = Color3.fromRGB(232, 236, 242)
SpeedTitleLbl.Font = Enum.Font.GothamMedium
SpeedTitleLbl.TextSize = 10
SpeedTitleLbl.TextXAlignment = Enum.TextXAlignment.Left
SpeedTitleLbl.Parent = SpeedSliderCard

local SpeedNumBox = Instance.new("TextBox")
SpeedNumBox.Size = UDim2.new(0, 58, 0, 20)
SpeedNumBox.Position = UDim2.new(1, -66, 0, 3)
SpeedNumBox.BackgroundColor3 = Color3.fromRGB(24, 27, 33)
SpeedNumBox.TextColor3 = Color3.fromRGB(255, 222, 95)
SpeedNumBox.Text = tostring(TWEEN_SPEED)
SpeedNumBox.ClearTextOnFocus = false
SpeedNumBox.Font = Enum.Font.GothamBold
SpeedNumBox.TextSize = 10
SpeedNumBox.TextXAlignment = Enum.TextXAlignment.Center
SpeedNumBox.Parent = SpeedSliderCard
Instance.new("UICorner", SpeedNumBox).CornerRadius = UDim.new(0, 5)

local SliderTrack = Instance.new("Frame")
SliderTrack.Size = UDim2.new(1, -16, 0, 10)
SliderTrack.Position = UDim2.new(0, 8, 0, 30)
SliderTrack.BackgroundColor3 = Color3.fromRGB(22, 25, 31)
SliderTrack.BorderSizePixel = 0
SliderTrack.Parent = SpeedSliderCard
Instance.new("UICorner", SliderTrack).CornerRadius = UDim.new(1, 0)

local SliderFill = Instance.new("Frame")
SliderFill.Size = UDim2.new(0.5, 0, 1, 0)
SliderFill.BackgroundColor3 = Color3.fromRGB(52, 145, 235)
SliderFill.BorderSizePixel = 0
SliderFill.Parent = SliderTrack
Instance.new("UICorner", SliderFill).CornerRadius = UDim.new(1, 0)

local SliderKnob = Instance.new("Frame")
SliderKnob.Size = UDim2.new(0, 14, 0, 14)
SliderKnob.Position = UDim2.new(0.5, -7, 0.5, -7)
SliderKnob.BackgroundColor3 = Color3.fromRGB(255, 224, 102)
SliderKnob.BorderSizePixel = 0
SliderKnob.Parent = SliderTrack
Instance.new("UICorner", SliderKnob).CornerRadius = UDim.new(1, 0)

local SliderHitBtn = Instance.new("TextButton")
SliderHitBtn.Size = UDim2.new(1, 0, 0, 20)
SliderHitBtn.Position = UDim2.new(0, 8, 0, 25)
SliderHitBtn.BackgroundTransparency = 1
SliderHitBtn.Text = ""
SliderHitBtn.Parent = SpeedSliderCard

local isDraggingSpeed = false

local function refreshSpeedUi(updateBoxText)
    TWEEN_SPEED = math.clamp(math.floor(tonumber(TWEEN_SPEED) or 240), MIN_SPEED, MAX_SPEED)
    local ratio = (TWEEN_SPEED - MIN_SPEED) / math.max(1, (MAX_SPEED - MIN_SPEED))
    ratio = math.clamp(ratio, 0, 1)
    SliderFill.Size = UDim2.new(ratio, 0, 1, 0)
    SliderKnob.Position = UDim2.new(ratio, -7, 0.5, -7)
    SpeedTitleLbl.Text = string.format("Tốc độ bay (%d-%d): %d", MIN_SPEED, MAX_SPEED, TWEEN_SPEED)
    if updateBoxText ~= false and not SpeedNumBox:IsFocused() then
        SpeedNumBox.Text = tostring(TWEEN_SPEED)
    end
end

local function setSpeedFromPointerX(inputX)
    local absPos = SliderTrack.AbsolutePosition.X
    local absSize = math.max(1, SliderTrack.AbsoluteSize.X)
    local alpha = math.clamp((inputX - absPos) / absSize, 0, 1)
    TWEEN_SPEED = math.floor(MIN_SPEED + alpha * (MAX_SPEED - MIN_SPEED) + 0.5)
    refreshSpeedUi(true)
end

SliderHitBtn.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        isDraggingSpeed = true
        setSpeedFromPointerX(input.Position.X)
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if isDraggingSpeed and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        setSpeedFromPointerX(input.Position.X)
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        isDraggingSpeed = false
    end
end)

SpeedNumBox.FocusLost:Connect(function()
    local parsed = tonumber(trimText(SpeedNumBox.Text))
    if parsed then
        TWEEN_SPEED = math.clamp(math.floor(parsed), MIN_SPEED, MAX_SPEED)
    end
    refreshSpeedUi(true)
end)

refreshSpeedUi(true)

-- ==========================================
-- NỘI DUNG TRANG 7: DISCORD WEBHOOK
-- ==========================================
local WebhookUi = {}
do
    makeInfoCard(PageWebhook, "Dán link Discord Webhook vào ô dưới rồi bấm Lưu.\nCách lấy: Discord > Cài đặt kênh > Tích hợp > Webhook > Sao chép URL.", 44)

    local box = Instance.new("TextBox")
    box.Name = "WebhookBox"
    box.Size = UDim2.new(1, 0, 0, 30)
    box.BackgroundColor3 = Color3.fromRGB(35, 39, 48)
    box.TextColor3 = Color3.fromRGB(220, 235, 250)
    box.PlaceholderText = "https://discord.com/api/webhooks/..."
    box.PlaceholderColor3 = Color3.fromRGB(145, 152, 165)
    box.Text = ""
    box.ClearTextOnFocus = false
    box.TextWrapped = false
    box.ClipsDescendants = true
    box.Font = Enum.Font.Code
    box.TextSize = 9
    box.TextXAlignment = Enum.TextXAlignment.Left
    box.Parent = PageWebhook
    Instance.new("UICorner", box).CornerRadius = UDim.new(0, 6)
    local boxPad = Instance.new("UIPadding", box)
    boxPad.PaddingLeft = UDim.new(0, 8)
    boxPad.PaddingRight = UDim.new(0, 8)
    WebhookUi.box = box

    WebhookUi.note = makeInfoCard(PageWebhook, "", 32)

    function WebhookUi.refresh()
        if isValidWebhookUrl(WEBHOOK_URL) then
            WebhookUi.note.Text = "Trạng thái: <font color='#52E58A'>✓ Đã có Webhook</font>"
        else
            WebhookUi.note.Text = "Trạng thái: <font color='#FF6B6B'>✗ Chưa có Webhook hợp lệ</font>"
        end
    end

    createActionBtn(PageWebhook, "Lưu Webhook", Color3.fromRGB(46, 155, 95), function()
        local url = trimText(box.Text)
        if url == "" then
            WebhookUi.note.Text = "Ô đang trống - hãy dán link Webhook vào trước."
            return
        end
        if not isValidWebhookUrl(url) then
            WebhookUi.note.Text = "<font color='#FF6B6B'>Link sai định dạng.</font> Phải dạng https://discord.com/api/webhooks/ID/TOKEN"
            return
        end
        WEBHOOK_URL = url
        box.Text = url
        local okSave, msg = saveConfigToDeviceFile()
        WebhookUi.refresh()
        WebhookUi.note.Text = WebhookUi.note.Text .. (okSave and "  (đã ghi vào file config)" or "  (chưa ghi file: " .. tostring(msg) .. ")")
    end)

    createActionBtn(PageWebhook, "Gửi tin Test", Color3.fromRGB(52, 105, 205), function()
        local url = trimText(box.Text)
        if url ~= "" and isValidWebhookUrl(url) then
            WEBHOOK_URL = url
        end
        WebhookUi.note.Text = "Đang gửi tin test..."
        sendWebhook("Test Webhook", "Kết nối thành công từ **" .. HUB_NAME .. "**", 3066993, function(ok, msg)
            WebhookUi.note.Text = (ok and "<font color='#52E58A'>" or "<font color='#FF6B6B'>") .. tostring(msg) .. "</font>"
        end)
    end)

    createActionBtn(PageWebhook, "Xóa Webhook", Color3.fromRGB(165, 52, 52), function()
        WEBHOOK_URL = ""
        box.Text = ""
        saveConfigToDeviceFile()
        WebhookUi.refresh()
    end)

    if WEBHOOK_URL == "" then
        local okLoad, raw = loadConfigFromDeviceFile()
        if okLoad then
            local okJson, data = pcall(function() return HttpService:JSONDecode(raw) end)
            if okJson and typeof(data) == "table" and isValidWebhookUrl(data.webhook) then
                WEBHOOK_URL = trimText(data.webhook)
            end
        end
    end
    box.Text = WEBHOOK_URL
    WebhookUi.refresh()
end

-- ==========================================
-- NỘI DUNG TRANG 8: CONFIG & FILE
-- ==========================================
local ConfigBox = Instance.new("TextBox")
ConfigBox.Size = UDim2.new(1, 0, 0, 82)
ConfigBox.BackgroundColor3 = Color3.fromRGB(35, 39, 48)
ConfigBox.TextColor3 = Color3.fromRGB(220, 235, 250)
ConfigBox.PlaceholderText = "Dán chuỗi Config JSON vào đây..."
ConfigBox.Text = ""
ConfigBox.MultiLine = true
ConfigBox.TextWrapped = true
ConfigBox.ClearTextOnFocus = false
ConfigBox.Font = Enum.Font.Code
ConfigBox.TextSize = 9
ConfigBox.TextXAlignment = Enum.TextXAlignment.Left
ConfigBox.TextYAlignment = Enum.TextYAlignment.Top
ConfigBox.Parent = PageConfig
Instance.new("UICorner", ConfigBox).CornerRadius = UDim.new(0, 6)

local function applyConfigString(rawText)
    if not rawText or string.gsub(rawText, "%s+", "") == "" then
        return false, "Lỗi: Ô Config trống!"
    end
    local ok, decoded = pcall(function() return HttpService:JSONDecode(rawText) end)
    if not ok or typeof(decoded) ~= "table" then
        return false, "Lỗi: JSON không hợp lệ!"
    end
    if typeof(decoded.speed) == "number" then
        TWEEN_SPEED = math.clamp(decoded.speed, MIN_SPEED, MAX_SPEED)
        refreshSpeedUi(true)
    end
    if typeof(decoded.webhook) == "string" and (decoded.webhook == "" or isValidWebhookUrl(decoded.webhook)) then
        WEBHOOK_URL = trimText(decoded.webhook)
        WebhookUi.box.Text = WEBHOOK_URL
        WebhookUi.refresh()
    end
    if typeof(decoded.esp) == "table" then
        for k, v in pairs(decoded.esp) do
            if ESPState[k] ~= nil and typeof(v) == "boolean" then ESPState[k] = v end
        end
    end
    if typeof(decoded.farm) == "table" then
        for k, v in pairs(decoded.farm) do
            if FarmState[k] ~= nil and typeof(v) == "boolean" then FarmState[k] = v end
        end
    end
    for _, fn in ipairs(toggleRefreshers) do pcall(fn) end
    if FarmState.BoostFPS then pcall(applyBoostFPS) end
    updateESP()
    return true, "Đã áp dụng Config!"
end

local ConfigNote = makeInfoCard(PageConfig, "File: " .. CONFIG_FILE_NAME, 26)

createActionBtn(PageConfig, "Copy Config", Color3.fromRGB(52, 105, 205), function()
    local enc = buildConfigString(true)
    ConfigBox.Text = enc
    local copied = false
    if typeof(setclipboard) == "function" then
        pcall(function() setclipboard(enc); copied = true end)
    elseif typeof(toclipboard) == "function" then
        pcall(function() toclipboard(enc); copied = true end)
    end
    ConfigNote.Text = copied and "Đã xuất & Copy Config!" or "Đã xuất Config ra ô trên."
end)

createActionBtn(PageConfig, "Dán & Áp Dụng Config", Color3.fromRGB(46, 155, 95), function()
    local _, msg = applyConfigString(ConfigBox.Text)
    ConfigNote.Text = msg
end)

createActionBtn(PageConfig, "Tạo & Lưu File Config", Color3.fromRGB(110, 80, 195), function()
    local _, msg = saveConfigToDeviceFile()
    ConfigNote.Text = msg
end)

createActionBtn(PageConfig, "Đọc File Config", Color3.fromRGB(200, 130, 35), function()
    local ok, res = loadConfigFromDeviceFile()
    if ok then
        ConfigBox.Text = res
        local _, msg = applyConfigString(res)
        ConfigNote.Text = msg
    else
        ConfigNote.Text = res
    end
end)

SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
    local q = string.lower(trimText(SearchBox.Text))
    local mapOrder = {
        {key = "Status", words = {"trang thai", "status", "jobid", "server", "ping", "fps", "chalice", "fist", "mirage", "bi an", "boss", "4h", "hoat dong"}},
        {key = "Farm", words = {"farm", "ruong", "bac", "vang", "kim cuong", "kc", "dao bi an", "mirage", "chest", "fruit", "store", "tween", "fist", "chalice", "drop", "tha trai", "1m", "beli", "aim", "skill"}},
        {key = "Hop", words = {"hop", "ping", "it nguoi", "tele", "dao bi an", "mirage", "doi may chu", "fist", "chalice", "haki", "kiem"}},
        {key = "Esp", words = {"esp", "nguoi", "hoa", "ruong", "bac", "vang", "kim cuong", "kc", "dao bi an", "fruit", "fist", "chalice", "beli", "legendary", "sword", "kiem"}},
        {key = "Npc", words = {"npc", "kiem", "haki", "legend", "tween"}},
        {key = "Setting", words = {"setting", "cai dat", "boost", "fps", "clear", "map", "toc do", "bay", "slider", "nhap"}},
        {key = "Webhook", words = {"webhook", "discord", "link", "thong bao", "test"}},
        {key = "Config", words = {"config", "file", "copy", "luu", "doc"}}
    }
    if q == "" then
        for _, btn in pairs(navButtons) do btn.Visible = true end
        return
    end
    local firstMatch = nil
    for _, item in ipairs(mapOrder) do
        local matched = string.find(string.lower(navButtons[item.key].Text), q, 1, true) ~= nil
        if not matched then
            for _, w in ipairs(item.words) do
                if string.find(w, q, 1, true) then
                    matched = true
                    break
                end
            end
        end
        navButtons[item.key].Visible = matched
        if matched and not firstMatch then firstMatch = item.key end
    end
    if firstMatch then selectPage(firstMatch) end
end)

-- ==========================================
-- VÒNG LẶP XỬ LÝ TWEEN, FARM, AIM SKILL, BOOST FPS, ĐẢO BÍ ẨN & HOP
-- ==========================================
local sessionStart = os.clock()

RunService.RenderStepped:Connect(function(dt)
    if typeof(dt) == "number" and dt > 0 then
        fps = math.floor(1 / dt)
    end
    if FarmState.AimSkill then
        pcall(applyAimSkill)
    end
end)

task.spawn(function()
    while ScreenGui and ScreenGui.Parent do
        scanBusy = false
        pcall(refreshScan)
        scanBusy = false
        if FarmState.BoostFPS then
            pcall(applyBoostFPS)
        end
        task.wait(1.0)
    end
end)

task.spawn(function()
    while ScreenGui and ScreenGui.Parent do
        local okMain, errMain = pcall(function()
            checkCollectedSpecialItems()

            if FarmState.AutoStore then
                equipAndStoreFruits()
            end

            local npcInfo = scanSpecialNPCs()
            local keyOrChaliceList = findKeyOrChaliceItems()
            local fruitsList = findDroppedFruits()
            local mirageExists = hasMirageIsland()

            if npcInfo.hasHaki and not alertedKeys["NPC_Haki"] then
                alertedKeys["NPC_Haki"] = true
                sendWebhook(
                    "Phát Hiện Ông Bán Haki (Barista Cousin / Aura Editor)!",
                    string.format("**Chi tiết:** %s\n**Khu vực:** %s", npcInfo.hakiInfo, getSeaName()),
                    10181046
                )
            end

            if npcInfo.hasLegSword and not alertedKeys["NPC_LegSword"] then
                alertedKeys["NPC_LegSword"] = true
                sendWebhook(
                    "Phát Hiện Ông Bán Kiếm Legend!",
                    string.format("**Chi tiết:** %s\n**Khu vực:** %s", npcInfo.legSwordInfo, getSeaName()),
                    15844367
                )
            end

            local handledAction = false
            if FarmState.AutoSpecial then
                local specials = findSpecialItems()
                if #specials > 0 then
                    handledAction = true
                    for _, sp in ipairs(specials) do
                        if not FarmState.AutoSpecial then break end
                        if sp.part and sp.part.Parent then
                            FarmStatusText = "Trạng thái: Bay nhặt " .. sp.tool.Name
                            tweenToPosition(sp.part.Position, function()
                                return (not FarmState.AutoSpecial) or (not sp.part.Parent)
                            end, {yOffset = 0.5, dwell = 0.2})
                            task.wait(0.25)
                            checkCollectedSpecialItems()
                        end
                    end
                end
            end

            if not handledAction and FarmState.AutoTweenSwordDealer and npcInfo.swordPos then
                local distSword = getDistance(npcInfo.swordPos)
                if distSword > 8 then
                    handledAction = true
                    FarmStatusText = string.format("Trạng thái: Bay tới Ông bán Kiếm (%.0fm)", distSword)
                    tweenToPosition(npcInfo.swordPos, function()
                        return not FarmState.AutoTweenSwordDealer or getDistance(npcInfo.swordPos) <= 8
                    end, {stopRadius = 4})
                end
            end

            if not handledAction and FarmState.AutoTweenHakiDealer and npcInfo.hakiPos then
                local distHaki = getDistance(npcInfo.hakiPos)
                if distHaki > 8 then
                    handledAction = true
                    FarmStatusText = string.format("Trạng thái: Bay tới Ông bán Haki (%.0fm)", distHaki)
                    tweenToPosition(npcInfo.hakiPos, function()
                        return not FarmState.AutoTweenHakiDealer or getDistance(npcInfo.hakiPos) <= 8
                    end, {stopRadius = 4})
                end
            end

            if not handledAction and FarmState.AutoFruit then
                if #fruitsList > 0 then
                    handledAction = true
                    for _, item in ipairs(fruitsList) do
                        if not FarmState.AutoFruit then break end
                        if item.part and item.part.Parent and not isFruitIgnoredByBeli(item.tool) then
                            local dNow = getDistance(item.part.Position)
                            local priceStr = item.beli and ("$" .. formatBeliShort(item.beli)) or "$?"
                            FarmStatusText = string.format("Trạng thái: [%s] Bay nhặt %s (%s | %.0fm)", item.source, item.tool.Name, priceStr, dNow)
                            tweenToPosition(item.part.Position, function()
                                return (not FarmState.AutoFruit) or (not item.part) or (not item.part.Parent) or isFruitIgnoredByBeli(item.tool)
                            end, {yOffset = 0.5, dwell = 0.2})
                            task.wait(0.2)
                            if FarmState.AutoStore then
                                equipAndStoreFruits()
                            end
                        end
                    end
                end
            end

            if not handledAction and FarmState.AutoMirageChest then
                local mChest, mPart, mDist = findNearestMirageChest()
                if mChest and mPart and isChestValid(mChest) then
                    local uid = getUid(mChest)
                    handledAction = true
                    FarmStatusText = string.format("Trạng thái: Bay nhặt Rương Đảo Bí Ẩn (%.0fm)", mDist)
                    local reached = tweenToPosition(mPart.Position, function()
                        return (not FarmState.AutoMirageChest) or (not isChestValid(mChest))
                    end, {yOffset = 0, dwell = 0.06})
                    triggerChestTouch(mChest, mPart)
                    if reached then
                        failedChestCount[uid] = 0
                        visitedChestCooldown[uid] = os.clock() + 1.2
                    else
                        failedChestCount[uid] = (failedChestCount[uid] or 0) + 1
                        visitedChestCooldown[uid] = os.clock() + 2.0
                    end
                    updateESP()
                    task.wait(0.1)
                end
            end

            if not handledAction and FarmState.AutoChest then
                local chestObj, chestPart, dist = findNearestMoneyChest()
                if chestObj and chestPart and isChestValid(chestObj) then
                    local uid = getUid(chestObj)
                    local _, chestTierName = getChestTierInfo(chestObj)
                    handledAction = true
                    FarmStatusText = string.format("Trạng thái: Bay tới %s (%.0fm) | Quét:%d", chestTierName, dist, scannedChestDebugCount)
                    local lastPriorityCheck = 0
                    local reached = tweenToPosition(chestPart.Position, function()
                        if not FarmState.AutoChest or not isChestValid(chestObj) then
                            return true
                        end
                        local nowT = os.clock()
                        if nowT - lastPriorityCheck >= 0.5 then
                            lastPriorityCheck = nowT
                            if FarmState.AutoSpecial and (#findSpecialItems() > 0) then
                                return true
                            end
                            if FarmState.AutoMirageChest and findNearestMirageChest() ~= nil then
                                return true
                            end
                            if FarmState.AutoFruit and (#findDroppedFruits() > 0) then
                                return true
                            end
                        end
                        return false
                    end, {yOffset = 0, dwell = 0.06})

                    triggerChestTouch(chestObj, chestPart)

                    if reached then
                        failedChestCount[uid] = 0
                        visitedChestCooldown[uid] = os.clock() + 1.2
                    else
                        failedChestCount[uid] = (failedChestCount[uid] or 0) + 1
                        visitedChestCooldown[uid] = os.clock() + 2.0
                    end
                    updateESP()
                    task.wait(0.1)
                else
                    FarmStatusText = string.format("Trạng thái: Không thấy rương hợp lệ (quét được: %d)", scannedChestDebugCount)
                end
            end

            local anyTargetHopEnabled = FarmState.HopMirage or FarmState.HopKeyChalice or FarmState.HopFruit or FarmState.HopHaki or FarmState.HopLegSword
            local targetFoundInServer = false

            if FarmState.HopMirage and mirageExists then targetFoundInServer = true end
            if FarmState.HopKeyChalice and #keyOrChaliceList > 0 then targetFoundInServer = true end
            if FarmState.HopFruit and #fruitsList > 0 then targetFoundInServer = true end
            if FarmState.HopHaki and npcInfo.hasHaki then targetFoundInServer = true end
            if FarmState.HopLegSword and npcInfo.hasLegSword then targetFoundInServer = true end

            if anyTargetHopEnabled then
                if targetFoundInServer then
                    lastTargetCheckTime = os.clock()
                    if not handledAction then
                        FarmStatusText = "Trạng thái: Đã thấy mục tiêu Hop trong server!"
                    end
                else
                    local hopReasons = {}
                    if FarmState.HopMirage then table.insert(hopReasons, "Đảo Bí Ẩn") end
                    if FarmState.HopKeyChalice then table.insert(hopReasons, "Fist/Chalice") end
                    if FarmState.HopFruit then table.insert(hopReasons, "Fruit") end
                    if FarmState.HopHaki then table.insert(hopReasons, "Haki") end
                    if FarmState.HopLegSword then table.insert(hopReasons, "Kiếm Legend") end
                    local reasonStr = table.concat(hopReasons, ", ")

                    local elapsedWait = os.clock() - lastTargetCheckTime
                    if not handledAction then
                        FarmStatusText = string.format("Trạng thái: Chưa có %s -> Hop sau %.0fs", reasonStr, math.max(0, TARGET_HOP_WAIT - elapsedWait))
                    end

                    if elapsedWait >= TARGET_HOP_WAIT and not isHopping then
                        hopServer("Hop (" .. reasonStr .. ") sv ít ng & ping thấp...")
                    end
                end
            else
                lastTargetCheckTime = os.clock()
                if not handledAction and not isHopping then
                    if not FarmState.AutoChest and not FarmState.AutoMirageChest and not FarmState.AutoFruit and not FarmState.AutoSpecial and not FarmState.AutoTweenSwordDealer and not FarmState.AutoTweenHakiDealer then
                        FarmStatusText = "Trạng thái: Đang tắt (Rương quét:" .. tostring(scannedChestDebugCount) .. ")"
                    elseif FarmState.AutoStore then
                        FarmStatusText = "Trạng thái: Đang chờ mục tiêu (Rương quét:" .. tostring(scannedChestDebugCount) .. ")"
                    end
                end
            end
        end)

        if not okMain then
            FarmStatusText = "Trạng thái: Lỗi script - " .. tostring(errMain)
            pcall(stopCurrentTween)
            pcall(setCharacterNoClip, false)
            task.wait(1)
        end

        task.wait(0.15)
    end
end)

local function setMenuVisibility(state)
    menuVisible = state
    MainFrame.Visible = menuVisible
end

ToggleMenuBtn.MouseButton1Click:Connect(function()
    setMenuVisibility(not menuVisible)
end)

local minimized = false
MinBtn.MouseButton1Click:Connect(function()
    minimized = not minimized
    LeftSidebar.Visible = not minimized
    RightPanel.Visible = not minimized
    MainFrame.Size = minimized and UDim2.new(0, 470, 0, 30) or UDim2.new(0, 470, 0, 290)
    MinBtn.Text = minimized and "+" or "-"
end)

CloseBtn.MouseButton1Click:Connect(function()
    setMenuVisibility(false)
end)

local function refreshStatusCards()
    local sea = "Unknown"
    pcall(function() sea = getSeaName() end)

    local playerCount = "0/12"
    pcall(function()
        playerCount = tostring(#Players:GetPlayers()) .. "/" .. tostring(Players.MaxPlayers)
    end)

    local runTime = "0h 0m 0s"
    pcall(function()
        runTime = formatTime(os.clock() - sessionStart)
    end)

    local serverAgeSec = 0
    pcall(function()
        serverAgeSec = tonumber(getServerElapsedSeconds()) or 0
    end)

    local serverAge = formatTime(serverAgeSec)
    local next4hRem = formatTime(getNextFourHourSpawnRemaining(serverAgeSec))

    local moon = "Bình thường"
    pcall(function() moon = getMoonStatus() end)

    local events = "Không có"
    pcall(function() events = checkWorldEvents() end)

    local keyChaliceFound = false
    pcall(function() keyChaliceFound = (#findKeyOrChaliceItems() > 0) end)

    local mirageFound = false
    local prehistoricFound = false
    pcall(function() mirageFound = hasMirageIsland() end)
    pcall(function() prehistoricFound = hasPrehistoricIsland() end)

    local ping = 0
    pcall(function()
        local netStats = Stats and Stats:FindFirstChild("Network")
        local pingItem = netStats and netStats:FindFirstChild("ServerStatsItem") and netStats.ServerStatsItem:FindFirstChild("Data Ping")
        if pingItem and typeof(pingItem.GetValue) == "function" then
            ping = math.floor(tonumber(pingItem:GetValue()) or 0)
        end
    end)

    local jobIdStr = tostring(game.JobId or "N/A")

    CardServerAge.Text = "Server đã hoạt động: <font color='#8BD3FF'>" .. serverAge .. "</font> (Rương:" .. tostring(scannedChestDebugCount) .. ")"
    CardSessionTime.Text = "Thời gian phiên: <font color='#E5E9F0'>" .. runTime .. "</font>"
    if keyChaliceFound then
        CardChalice.Text = "Fist of Darkness hoặc God's Chalice: <font color='#52E58A'>✓ Đã xuất hiện</font> (chu kỳ 4h: " .. next4hRem .. ")"
    else
        CardChalice.Text = "Fist of Darkness hoặc God's Chalice xuất hiện sau: <font color='#FFD166'>" .. next4hRem .. "</font>"
    end
    CardEvents.Text = string.format("Đảo Bí Ẩn: %s | Đảo Tiền Sử: %s | Boss: %s",
        mirageFound and "✓" or "✗",
        prehistoricFound and "✓" or "✗",
        events)
    CardServerMeta.Text = string.format("%s | Người: %s | Trăng: %s | %dms / %d FPS", sea, playerCount, moon, ping, fps)
    CardJobId.Text = "JobID: <font color='#8BD3FF'>" .. jobIdStr .. "</font>"
    FarmStatusCard.Text = tostring(FarmStatusText or "Trạng thái: Đang chờ")
end

task.spawn(function()
    while ScreenGui and ScreenGui.Parent do
        pcall(refreshStatusCards)
        task.wait(1)
    end
end)

task.spawn(function()
    while ScreenGui and ScreenGui.Parent do
        pcall(updateESP)
        task.wait(0.5)
    end
end)
