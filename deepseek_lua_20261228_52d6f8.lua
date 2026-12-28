--[[
    KAKU ANTI-KICK HUB — FULL EDITION
    Anti-kick 6 layers · Godmode safe · Speed · Noclip · TPCam · SilentAim
    ESP · Chams · Hitbox · FOV Circle
    Built for AlkedionAC movement detection.
]]

repeat task.wait() until game:IsLoaded()

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")
local UserInputService = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

local Config = {
    AntiKick = true,
    StealthVelocity = true,
    MaxSafeVelocity = 250,
    MaxLagback = 35,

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

    Verbose = false,
}

local function log(...)
    if Config.Verbose then warn("[KAKU]", ...) end
end

local function getHRP()
    local char = LocalPlayer.Character
    if not char then return nil end
    return char:FindFirstChild("HumanoidRootPart")
end

local function getHum()
    local char = LocalPlayer.Character
    if not char then return nil end
    return char:FindFirstChildOfClass("Humanoid")
end

-- ============================================================
-- ANTI-KICK LAYER 1: GLOBAL NAMECALL
-- ============================================================
local oldNamecall
pcall(function()
    oldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
        if not checkcaller() and Config.AntiKick then
            local method = getnamecallmethod()

            -- block Kick
            if method == "Kick" and (self == LocalPlayer or self == Players) then
                log("blocked Kick")
                return nil
            end

            -- block Humanoid Dead state
            if method == "ChangeState" and typeof(self) == "Instance"
               and self:IsA("Humanoid") then
                local state = ...
                if state == Enum.HumanoidStateType.Dead then
                    log("blocked ChangeState Dead")
                    return nil
                end
            end

            -- block PivotTo lagback
            if method == "PivotTo" and typeof(self) == "Instance"
               and self:IsA("Model") and self == LocalPlayer.Character then
                local cf = ...
                if typeof(cf) == "CFrame" then
                    local dist = (self:GetPivot().Position - cf.Position).Magnitude
                    if dist > Config.MaxLagback then
                        log("blocked lagback", math.floor(dist))
                        return nil
                    end
                end
            end

            -- block AC remote reports
            if method == "FireServer" or method == "InvokeServer" then
                if typeof(self) == "Instance" then
                    local n = tostring(self.Name):lower()
                    if n:find("anticheat") or n:find("alkedion")
                       or n:find("reportmovement") or n:find("suspicious")
                       or n:find("ac_") or n:find("detect") or n:find("movement")
                       or n:find("flag") or n:find("security") or n:find("kick")
                       or n:find("ban") then
                        log("swallowed remote", self.Name)
                        return nil
                    end
                end
            end

            -- silent aim: mouse location redirect
            if method == "GetMouseLocation" and Config.SilentAim then
                local target = nil
                local center = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
                local bestDist = Config.FOV
                for _, plr in ipairs(Players:GetPlayers()) do
                    if plr == LocalPlayer then continue end
                    local c = plr.Character
                    local h = c and c:FindFirstChild("Head")
                    if h then
                        local pos, on = Camera:WorldToViewportPoint(h.Position)
                        if on then
                            local d = (Vector2.new(pos.X, pos.Y) - center).Magnitude
                            if d < bestDist then
                                bestDist = d
                                target = pos
                            end
                        end
                    end
                end
                if target then
                    return Vector2.new(target.X, target.Y)
                end
            end
        end
        return oldNamecall(self, ...)
    end))
end)

-- ============================================================
-- ANTI-KICK LAYER 2: __newindex — health + velocity clamp
-- ============================================================
local oldNewindex
pcall(function()
    oldNewindex = hookmetamethod(game, "__newindex", newcclosure(function(self, key, value)
        if not checkcaller() and Config.AntiKick then
            if key == "Health" and typeof(self) == "Instance"
               and self:IsA("Humanoid") and typeof(value) == "number"
               and value <= 0 then
                log("blocked Health=0")
                return
            end

            if Config.StealthVelocity
               and (key == "Velocity" or key == "AssemblyLinearVelocity")
               and typeof(value) == "Vector3"
               and typeof(self) == "Instance"
               and self == getHRP()
               and value.Magnitude > Config.MaxSafeVelocity then
                value = value.Unit * Config.MaxSafeVelocity
            end
        end
        return oldNewindex(self, key, value)
    end))
end)

-- ============================================================
-- ANTI-KICK LAYER 3: direct Kick function hook
-- ============================================================
pcall(function()
    if hookfunction and LocalPlayer.Kick then
        hookfunction(LocalPlayer.Kick, function() return nil end)
    end
end)

-- ============================================================
-- ANTI-KICK LAYER 4: kick GUI cleaner
-- ============================================================
task.spawn(function()
    while task.wait(0.4) do
        if Config.AntiKick then
            pcall(function()
                local parents = {CoreGui}
                local pg = LocalPlayer:FindFirstChild("PlayerGui")
                if pg then table.insert(parents, pg) end
                for _, gui in ipairs(parents) do
                    for _, d in ipairs(gui:GetDescendants()) do
                        if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox") then
                            local t = tostring(d.Text):lower()
                            if t:find("kicked") or t:find("disconnected")
                               or t:find("suspicious movement")
                               or t:find("anticheat") then
                                local p = d.Parent
                                if p then pcall(function() p:Destroy() end) end
                            end
                        end
                    end
                end
            end)
        end
    end
end)

-- ============================================================
-- ANTI-KICK LAYER 5: workspace attribute spoof
-- ============================================================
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

-- ============================================================
-- ANTI-KICK LAYER 6: health + velocity guard every heartbeat
-- ============================================================
RunService.Heartbeat:Connect(function()
    if not Config.AntiKick then return end
    local hum = getHum()
    if hum and hum.Health <= 0 then
        hum.Health = hum.MaxHealth
    end
    local hrp = getHRP()
    if hrp and Config.StealthVelocity then
        local v = hrp.AssemblyLinearVelocity
        if v.Magnitude > Config.MaxSafeVelocity then
            hrp.AssemblyLinearVelocity = v.Unit * Config.MaxSafeVelocity
        end
    end
end)

-- ============================================================
-- SMOOTH TELEPORT
-- ============================================================
local function smoothTeleport(targetCF, duration)
    duration = duration or 0.15
    local hrp = getHRP()
    if not hrp then return end
    local startCF = hrp.CFrame
    local t0 = tick()
    local conn
    conn = RunService.RenderStepped:Connect(function()
        local alpha = math.clamp((tick() - t0) / duration, 0, 1)
        hrp.CFrame = startCF:Lerp(targetCF, alpha)
        if alpha >= 1 then conn:Disconnect() end
    end)
end

-- ============================================================
-- GODMODE — safe health lock (no velocity spam)
-- ============================================================
RunService.Heartbeat:Connect(function()
    if not Config.Godmode then return end
    local hum = getHum()
    if hum and hum.MaxHealth > 0 and hum.Health < hum.MaxHealth then
        hum.Health = hum.MaxHealth
    end
end)

-- ============================================================
-- SPEED
-- ============================================================
RunService.Heartbeat:Connect(function()
    if not Config.SpeedEnabled then return end
    local hum = getHum()
    if hum then hum.WalkSpeed = Config.SpeedValue end
end)

-- ============================================================
-- NOCLIP
-- ============================================================
RunService.Stepped:Connect(function()
    if not Config.Noclip then return end
    local char = LocalPlayer.Character
    if not char then return end
    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") then part.CanCollide = false end
    end
end)

-- ============================================================
-- TP CAM — right click to teleport
-- ============================================================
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

-- ============================================================
-- CHAMS + HITBOX
-- ============================================================
RunService.Heartbeat:Connect(function()
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr == LocalPlayer then continue end
        local char = plr.Character
        if not char then continue end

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

-- ============================================================
-- ESP
-- ============================================================
local ESPObjects = {}
local hasDrawing = pcall(function() return Drawing.new("Square") end)

local function updateESP()
    if not hasDrawing then return end
    if not Config.ESP then
        for _, objs in pairs(ESPObjects) do
            for _, obj in pairs(objs) do
                if typeof(obj) == "table" and obj.Visible ~= nil then obj.Visible = false end
            end
        end
        return
    end
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr == LocalPlayer then continue end
        local char = plr.Character
        if not char then continue end
        local head = char:FindFirstChild("Head")
        local hrp = char:FindFirstChild("HumanoidRootPart")
        local hum = char:FindFirstChildOfClass("Humanoid")
        if not (head and hrp and hum) then continue end

        local objs = ESPObjects[plr]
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
            ESPObjects[plr] = objs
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
            objs.name.Text = string.format("%s [%d]", plr.Name, math.floor(hum.Health))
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

-- ============================================================
-- FOV CIRCLE
-- ============================================================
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

-- ============================================================
-- CHARACTER SETUP
-- ============================================================
local function onCharacter(char)
    char:WaitForChild("Humanoid", 5)
end
if LocalPlayer.Character then onCharacter(LocalPlayer.Character) end
LocalPlayer.CharacterAdded:Connect(onCharacter)

-- ============================================================
-- UI
-- ============================================================
local guiParent = LocalPlayer:WaitForChild("PlayerGui")
pcall(function()
    if gethui then guiParent = gethui() end
end)

local screen = Instance.new("ScreenGui")
screen.Name = "KakuBypassUI"
screen.ResetOnSpawn = false
screen.Parent = guiParent

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 260, 0, 440)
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
    if input.UserInputType == Enum.UserInputType.MouseButton1
       or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = frame.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then dragging = false end
        end)
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
       or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        frame.Position = UDim2.new(
            startPos.X.Scale, startPos.X.Offset + delta.X,
            startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end)

local scroll = Instance.new("ScrollingFrame")
scroll.Size = UDim2.new(1, 0, 1, -34)
scroll.Position = UDim2.new(0, 0, 0, 34)
scroll.BackgroundTransparency = 1
scroll.BorderSizePixel = 0
scroll.ScrollBarThickness = 4
scroll.CanvasSize = UDim2.new(0, 0, 0, 700)
scroll.Parent = frame

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 6)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = scroll

local toggles = {
    {"AntiKick", "AntiKick"},
    {"Stealth Velocity", "StealthVelocity"},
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
    if n then Config.SpeedValue = math.clamp(n, 16, 200) end
    speedBox.Text = "Speed Value: " .. tostring(Config.SpeedValue)
end)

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
    if n then Config.FOV = math.clamp(n, 20, 400) end
    fovBox.Text = "FOV: " .. tostring(Config.FOV)
end)

pcall(function()
    StarterGui:SetCore("SendNotification", {
        Title = "KAKU ALKEDION BYPASS",
        Text = "Loaded. 6-layer anti-kick active.",
        Duration = 5,
    })
end)

print("[KAKU] Full hub loaded. AntiKick=" .. tostring(Config.AntiKick)
    .. " StealthVelocity=" .. tostring(Config.StealthVelocity))