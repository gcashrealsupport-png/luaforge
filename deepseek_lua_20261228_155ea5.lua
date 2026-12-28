--[[
    KAKU ALKEDION BYPASS — FULL EDITION
    Features: AntiKick, Godmode, Speed, Noclip, TPCam, SilentAim, ESP, Chams, Hitbox, FOVCircle
    Nothing removed. Errors fixed. Anti-kick stacked.
]]

repeat task.wait() until game:IsLoaded()

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")
local UserInputService = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

local Config = {
    AntiKick = true,
    Godmode = false,
    SpeedEnabled = false,
    SpeedValue = 32,
    Noclip = false,
    TPCam = false,
    SilentAim = false,
    ESP = true,
    Chams = true,
    Hitbox = false,
    HitboxSize = 20,
    FOV = 90,
    FOVCircle = true,
    MaxLagback = 35,
    MaxVelocity = 75,
}

-- ============================================
-- FORWARD DECLARATIONS
-- ============================================
local getNearestTarget
local smoothTeleport

-- ============================================
-- ANTI-KICK LAYER 1: GLOBAL NAMECALL HOOK
-- ============================================
local oldNamecall
pcall(function()
    oldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
        if not checkcaller() and Config.AntiKick then
            local method = getnamecallmethod()

            -- block kicks
            if method == "Kick" then
                return nil
            end

            -- block humanoid death state
            if method == "ChangeState" and self:IsA("Humanoid") then
                local state = ...
                if state == Enum.HumanoidStateType.Dead then
                    return nil
                end
            end

            -- block lagback teleports via PivotTo
            if method == "PivotTo" and self:IsA("Model") then
                local cf = ...
                if typeof(cf) == "CFrame" then
                    local current = self:GetPivot()
                    local dist = (current.Position - cf.Position).Magnitude
                    if dist > Config.MaxLagback then
                        return nil
                    end
                end
            end

            -- block anticheat remote reports
            if method == "FireServer" or method == "InvokeServer" or method == "FireTouchInterest" then
                local n = tostring(self.Name):lower()
                if n:find("anticheat") or n:find("alkedion") or n:find("reportmovement")
                   or n:find("suspicious") or n:find("ac_") or n:find("detect")
                   or n:find("ban") or n:find("movement") then
                    return nil
                end
            end

            -- silent aim: redirect mouse location to target
            if method == "GetMouseLocation" and Config.SilentAim then
                local target = getNearestTarget()
                if target then
                    local pos, onScreen = Camera:WorldToViewportPoint(target.Position)
                    if onScreen then
                        return Vector2.new(pos.X, pos.Y)
                    end
                end
            end
        end
        return oldNamecall(self, ...)
    end))
end)

-- ============================================
-- ANTI-KICK LAYER 2: __newindex HEALTH BLOCK
-- ============================================
local oldNewIndex
pcall(function()
    oldNewIndex = hookmetamethod(game, "__newindex", newcclosure(function(self, key, value)
        if not checkcaller() and Config.AntiKick then
            if key == "Health" and self:IsA("Humanoid") and typeof(value) == "number" and value <= 0 then
                return
            end
        end
        return oldNewIndex(self, key, value)
    end))
end)

-- ============================================
-- ANTI-KICK LAYER 3: WORKSPACE ATTRIBUTE SPOOF
-- ============================================
task.spawn(function()
    while task.wait(0.5) do
        if Config.AntiKick then
            pcall(function()
                Workspace:SetAttribute("ClientObbyAntiTp", false)
                Workspace:SetAttribute("AnticheatSuspendedRegion", nil)
            end)
        end
    end
end)

-- ============================================
-- ANTI-KICK LAYER 4: KICK GUI CLEANER
-- ============================================
task.spawn(function()
    while task.wait(0.5) do
        if Config.AntiKick then
            pcall(function()
                local parents = {CoreGui, LocalPlayer:FindFirstChild("PlayerGui")}
                for _, gui in ipairs(parents) do
                    if gui then
                        for _, desc in ipairs(gui:GetDescendants()) do
                            if desc:IsA("TextLabel") or desc:IsA("TextButton") then
                                local txt = tostring(desc.Text):lower()
                                if txt:find("kicked") or txt:find("disconnected") or txt:find("suspicious") then
                                    local p = desc.Parent
                                    if p then pcall(function() p:Destroy() end) end
                                end
                            end
                        end
                    end
                end
            end)
        end
    end
end)

-- ============================================
-- ANTI-KICK LAYER 5: VELOCITY CLAMP
-- ============================================
RunService.Heartbeat:Connect(function()
    if not Config.AntiKick then return end
    local char = LocalPlayer.Character
    if not char then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    local v = hrp.AssemblyLinearVelocity
    if v.Magnitude > Config.MaxVelocity then
        hrp.AssemblyLinearVelocity = v.Unit * Config.MaxVelocity
    end
end)

-- ============================================
-- SMOOTH TELEPORT (safe, tweened)
-- ============================================
smoothTeleport = function(targetCF, duration)
    duration = duration or 0.15
    local char = LocalPlayer.Character
    if not char then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    local startCF = hrp.CFrame
    local t0 = tick()
    local conn
    conn = RunService.RenderStepped:Connect(function()
        local alpha = math.clamp((tick() - t0) / duration, 0, 1)
        hrp.CFrame = startCF:Lerp(targetCF, alpha)
        if alpha >= 1 then
            conn:Disconnect()
        end
    end)
end

-- ============================================
-- SILENT AIM TARGET FINDER
-- ============================================
getNearestTarget = function()
    local center = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
    local best, bestDist = nil, Config.FOV
    for _, player in ipairs(Players:GetPlayers()) do
        if player == LocalPlayer then continue end
        local char = player.Character
        if not char then continue end
        local head = char:FindFirstChild("Head")
        if not head then continue end
        local pos, onScreen = Camera:WorldToViewportPoint(head.Position)
        if not onScreen then continue end
        local screenPos = Vector2.new(pos.X, pos.Y)
        local dist = (screenPos - center).Magnitude
        if dist < bestDist then
            bestDist = dist
            best = head
        end
    end
    return best
end

-- ============================================
-- GODMODE — health lock loop
-- ============================================
RunService.Heartbeat:Connect(function()
    if not Config.Godmode then return end
    local char = LocalPlayer.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum and hum.MaxHealth > 0 then
        if hum.Health < hum.MaxHealth then
            hum.Health = hum.MaxHealth
        end
    end
end)

-- ============================================
-- SPEED
-- ============================================
RunService.Heartbeat:Connect(function()
    if not Config.SpeedEnabled then return end
    local char = LocalPlayer.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum then
        hum.WalkSpeed = Config.SpeedValue
    end
end)

-- ============================================
-- NOCLIP
-- ============================================
RunService.Stepped:Connect(function()
    if not Config.Noclip then return end
    local char = LocalPlayer.Character
    if not char then return end
    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") then
            part.CanCollide = false
        end
    end
end)

-- ============================================
-- TP CAM — right-click teleport to cursor
-- ============================================
UserInputService.InputBegan:Connect(function(input, gpe)
    if gpe then return end
    if Config.TPCam and input.UserInputType == Enum.UserInputType.MouseButton2 then
        local mouseLoc = UserInputService:GetMouseLocation()
        local ray = Camera:ViewportPointToRay(mouseLoc.X, mouseLoc.Y)
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = {LocalPlayer.Character}
        local result = Workspace:Raycast(ray.Origin, ray.Direction * 1000, params)
        if result then
            local pos = result.Position + Vector3.new(0, 3, 0)
            smoothTeleport(CFrame.new(pos))
        end
    end
end)

-- ============================================
-- CHAMS + HITBOX MANAGEMENT
-- ============================================
RunService.Heartbeat:Connect(function()
    for _, player in ipairs(Players:GetPlayers()) do
        if player == LocalPlayer then continue end
        local char = player.Character
        if not char then continue end

        -- Chams via Highlight
        if Config.Chams then
            if not char:FindFirstChild("KakuHighlight") then
                local h = Instance.new("Highlight")
                h.Name = "KakuHighlight"
                h.FillColor = Color3.fromRGB(0, 200, 255)
                h.OutlineColor = Color3.fromRGB(255, 255, 255)
                h.FillTransparency = 0.5
                h.OutlineTransparency = 0
                h.Parent = char
            end
        else
            local h = char:FindFirstChild("KakuHighlight")
            if h then h:Destroy() end
        end

        -- Hitbox
        local hrp = char:FindFirstChild("HumanoidRootPart")
        if hrp then
            if Config.Hitbox then
                hrp.Size = Vector3.new(Config.HitboxSize, Config.HitboxSize, Config.HitboxSize)
                hrp.Transparency = 0.5
                hrp.CanCollide = false
                hrp.Massless = true
            end
        end
    end
end)

-- ============================================
-- ESP DRAWING
-- ============================================
local ESPObjects = {}
local hasDrawing = pcall(function() return Drawing.new("Square") end)

local function updateESP()
    if not hasDrawing then return end
    if not Config.ESP then
        for _, v in pairs(ESPObjects) do
            for _, obj in pairs(v) do
                if typeof(obj) == "table" and obj.Visible ~= nil then obj.Visible = false end
            end
        end
        return
    end
    for _, player in ipairs(Players:GetPlayers()) do
        if player == LocalPlayer then continue end
        local char = player.Character
        if not char then continue end
        local head = char:FindFirstChild("Head")
        local hrp = char:FindFirstChild("HumanoidRootPart")
        local hum = char:FindFirstChildOfClass("Humanoid")
        if not (head and hrp and hum) then continue end

        local objs = ESPObjects[player]
        if not objs then
            objs = {
                box = Drawing.new("Square"),
                name = Drawing.new("Text"),
                healthBg = Drawing.new("Square"),
                health = Drawing.new("Square"),
            }
            objs.box.Thickness = 1
            objs.box.Color = Color3.fromRGB(0, 255, 255)
            objs.box.Filled = false
            objs.name.Size = 14
            objs.name.Center = true
            objs.name.Outline = true
            objs.name.Color = Color3.fromRGB(255, 255, 255)
            objs.healthBg.Color = Color3.fromRGB(0, 0, 0)
            objs.healthBg.Filled = true
            objs.health.Color = Color3.fromRGB(0, 255, 0)
            objs.health.Filled = true
            ESPObjects[player] = objs
        end

        local headPos, headOn = Camera:WorldToViewportPoint(head.Position)
        local hrpPos, hrpOn = Camera:WorldToViewportPoint(hrp.Position)
        if headOn and hrpOn then
            local height = math.abs(hrpPos.Y - headPos.Y) * 2.1
            local width = height * 0.55
            local x = hrpPos.X - width / 2
            local y = hrpPos.Y - height / 2

            objs.box.Position = Vector2.new(x, y)
            objs.box.Size = Vector2.new(width, height)
            objs.box.Visible = true

            objs.name.Position = Vector2.new(hrpPos.X, y - 18)
            objs.name.Text = string.format("%s [%d]", player.Name, math.floor(hum.Health))
            objs.name.Visible = true

            local hp = math.clamp(hum.Health / hum.MaxHealth, 0, 1)
            local barX = x - 8
            local barH = height * hp
            objs.healthBg.Position = Vector2.new(barX, y)
            objs.healthBg.Size = Vector2.new(5, height)
            objs.healthBg.Visible = true
            objs.health.Position = Vector2.new(barX, y + height - barH)
            objs.health.Size = Vector2.new(5, barH)
            objs.health.Visible = true
        else
            objs.box.Visible = false
            objs.name.Visible = false
            objs.healthBg.Visible = false
            objs.health.Visible = false
        end
    end
end

-- ============================================
-- FOV CIRCLE
-- ============================================
local fovCircle
if hasDrawing then
    pcall(function()
        fovCircle = Drawing.new("Circle")
        fovCircle.Thickness = 2
        fovCircle.Color = Color3.fromRGB(0, 255, 255)
        fovCircle.Transparency = 0.7
        fovCircle.Radius = Config.FOV
    end)
end

RunService.RenderStepped:Connect(function()
    updateESP()
    if fovCircle then
        fovCircle.Visible = Config.FOVCircle
        fovCircle.Radius = Config.FOV
        fovCircle.Position = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
    end
end)

-- ============================================
-- CHARACTER SETUP
-- ============================================
local function onCharacter(char)
    char:WaitForChild("Humanoid", 5)
end

if LocalPlayer.Character then onCharacter(LocalPlayer.Character) end
LocalPlayer.CharacterAdded:Connect(onCharacter)

-- ============================================
-- UI — draggable menu
-- ============================================
local guiParent = LocalPlayer:WaitForChild("PlayerGui")
pcall(function()
    if gethui then guiParent = gethui() end
end)

local screen = Instance.new("ScreenGui")
screen.Name = "KakuBypassUI"
screen.ResetOnSpawn = false
screen.Parent = guiParent

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 260, 0, 420)
frame.Position = UDim2.new(0, 20, 0, 80)
frame.BackgroundColor3 = Color3.fromRGB(15, 18, 24)
frame.BorderSizePixel = 0
frame.Parent = screen

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 34)
title.BackgroundColor3 = Color3.fromRGB(0, 120, 200)
title.BorderSizePixel = 0
title.Text = "KAKU ALKEDION BYPASS"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.Font = Enum.Font.GothamBold
title.TextSize = 14
title.Parent = frame

local dragging = false
local dragStart, startPos
title.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = frame.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
            end
        end)
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end)

local scroll = Instance.new("ScrollingFrame")
scroll.Size = UDim2.new(1, 0, 1, -34)
scroll.Position = UDim2.new(0, 0, 0, 34)
scroll.BackgroundTransparency = 1
scroll.BorderSizePixel = 0
scroll.ScrollBarThickness = 4
scroll.CanvasSize = UDim2.new(0, 0, 0, 600)
scroll.Parent = frame

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 6)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = scroll

local toggles = {
    {"AntiKick", "AntiKick"},
    {"Godmode", "Godmode"},
    {"Speed", "SpeedEnabled"},
    {"Noclip", "Noclip"},
    {"TP Cam", "TPCam"},
    {"Silent Aim", "SilentAim"},
    {"ESP", "ESP"},
    {"Chams", "Chams"},
    {"Hitbox", "Hitbox"},
    {"FOV Circle", "FOVCircle"},
}

for _, pair in ipairs(toggles) do
    local label, key = pair[1], pair[2]
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -16, 0, 32)
    btn.Position = UDim2.new(0, 8, 0, 0)
    btn.BackgroundColor3 = Config[key] and Color3.fromRGB(0, 140, 90) or Color3.fromRGB(30, 34, 42)
    btn.BorderSizePixel = 0
    btn.Text = string.format("%s: %s", label, tostring(Config[key]))
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 13
    btn.Parent = scroll
    btn.MouseButton1Click:Connect(function()
        Config[key] = not Config[key]
        btn.Text = string.format("%s: %s", label, tostring(Config[key]))
        btn.BackgroundColor3 = Config[key] and Color3.fromRGB(0, 140, 90) or Color3.fromRGB(30, 34, 42)
    end)
end

-- Speed value box
local speedBox = Instance.new("TextBox")
speedBox.Size = UDim2.new(1, -16, 0, 32)
speedBox.Position = UDim2.new(0, 8, 0, 0)
speedBox.BackgroundColor3 = Color3.fromRGB(30, 34, 42)
speedBox.BorderSizePixel = 0
speedBox.Text = "Speed Value: " .. tostring(Config.SpeedValue)
speedBox.TextColor3 = Color3.fromRGB(255, 255, 255)
speedBox.Font = Enum.Font.GothamBold
speedBox.TextSize = 13
speedBox.Parent = scroll
speedBox.FocusLost:Connect(function()
    local n = tonumber(speedBox.Text:match("%d+"))
    if n then
        Config.SpeedValue = math.clamp(n, 16, 200)
    end
    speedBox.Text = "Speed Value: " .. tostring(Config.SpeedValue)
end)

-- FOV value box
local fovBox = Instance.new("TextBox")
fovBox.Size = UDim2.new(1, -16, 0, 32)
fovBox.Position = UDim2.new(0, 8, 0, 0)
fovBox.BackgroundColor3 = Color3.fromRGB(30, 34, 42)
fovBox.BorderSizePixel = 0
fovBox.Text = "FOV: " .. tostring(Config.FOV)
fovBox.TextColor3 = Color3.fromRGB(255, 255, 255)
fovBox.Font = Enum.Font.GothamBold
fovBox.TextSize = 13
fovBox.Parent = scroll
fovBox.FocusLost:Connect(function()
    local n = tonumber(fovBox.Text:match("%d+"))
    if n then
        Config.FOV = math.clamp(n, 20, 400)
    end
    fovBox.Text = "FOV: " .. tostring(Config.FOV)
end)

-- ============================================
-- STATUS NOTIFY
-- ============================================
pcall(function()
    StarterGui:SetCore("SendNotification", {
        Title = "KAKU ALKEDION BYPASS",
        Text = "Loaded. Anti-kick active.",
        Duration = 5,
    })
end)

print("[KAKU] Full bypass loaded. Anti-kick: " .. tostring(Config.AntiKick))