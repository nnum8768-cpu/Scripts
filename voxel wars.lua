
--// RED VS BLUE - RAYFIELD
--// ESP + BOX + TRACERS + AIM ASSIST

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

--// SETTINGS

local Settings = {
    ESP = true,
    Boxes = true,
    Names = true,
    Distance = true,
    Tracers = true,
    Highlights = true,

    AimEnabled = false,
    AimFOV = 150,
    AimSmoothness = 0.18,
    AimPart = "Head",
    
    TeamCheck = true
}

local Objects = {}
local AimTarget = nil
local RightMouseDown = false

--// RAYFIELD

local Rayfield = loadstring(game:HttpGet(
    "https://sirius.menu/rayfield"
))()

local Window = Rayfield:CreateWindow({
    Name = "Voxel Wars | Combat",
    LoadingTitle = "Voxel Wars",
    LoadingSubtitle = "ESP & Aim Assist",
    ConfigurationSaving = {
        Enabled = false
    },
    KeySystem = false
})

local ESPTab = Window:CreateTab("Visuals", 4483362458)
local AimTab = Window:CreateTab("Aim Assist", 4483362458)

--// TEAM CHECK

local function IsEnemy(player)
    if player == LocalPlayer then
        return false
    end

    if not Settings.TeamCheck then
        return true
    end

    local myTeam = LocalPlayer.Team
    local enemyTeam = player.Team

    if not myTeam or not enemyTeam then
        return false
    end

    return myTeam ~= enemyTeam
end

local function GetEnemyColor(player)
    if not IsEnemy(player) then
        return Color3.fromRGB(255,255,255)
    end

    local name = string.lower(player.Team.Name)

    if name:find("red") or name:find("крас") then
        return Color3.fromRGB(255,55,55)
    end

    if name:find("blue") or name:find("син") then
        return Color3.fromRGB(60,145,255)
    end

    return Color3.fromRGB(255,190,60)
end

--// DRAWING OBJECTS

local DrawingAvailable = pcall(function()
    local test = Drawing.new("Line")
    test:Remove()
end)

local function NewDrawing(type)
    if not DrawingAvailable then
        return nil
    end

    local success, object = pcall(function()
        return Drawing.new(type)
    end)

    if success then
        return object
    end

    return nil
end

local function CreateObjects(player)
    if Objects[player] then
        return
    end

    local data = {
        Box = NewDrawing("Square"),
        Tracer = NewDrawing("Line"),
        Name = NewDrawing("Text"),
        Distance = NewDrawing("Text"),
        Highlight = nil
    }

    if data.Box then
        data.Box.Thickness = 1.5
        data.Box.Filled = false
        data.Box.Visible = false
    end

    if data.Tracer then
        data.Tracer.Thickness = 1.5
        data.Tracer.Visible = false
    end

    if data.Name then
        data.Name.Size = 14
        data.Name.Center = true
        data.Name.Outline = true
        data.Name.Visible = false
    end

    if data.Distance then
        data.Distance.Size = 13
        data.Distance.Center = true
        data.Distance.Outline = true
        data.Distance.Visible = false
    end

    Objects[player] = data
end

--// REMOVE OBJECTS

local function HideObject(data)
    if data.Box then data.Box.Visible = false end
    if data.Tracer then data.Tracer.Visible = false end
    if data.Name then data.Name.Visible = false end
    if data.Distance then data.Distance.Visible = false end

    if data.Highlight then
        data.Highlight:Destroy()
        data.Highlight = nil
    end
end

local function RemovePlayer(player)
    local data = Objects[player]

    if not data then
        return
    end

    HideObject(data)

    for _, object in pairs(data) do
        if typeof(object) == "userdata" then
            pcall(function()
                object:Remove()
            end)
        end
    end

    Objects[player] = nil
end

--// HIGHLIGHT

local function UpdateHighlight(player, data, character, color)
    if not Settings.Highlights then
        if data.Highlight then
            data.Highlight:Destroy()
            data.Highlight = nil
        end
        return
    end

    if not data.Highlight then
        local highlight = Instance.new("Highlight")
        highlight.Name = "EnemyHighlight"
        highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        highlight.FillTransparency = 0.75
        highlight.OutlineTransparency = 0
        highlight.Parent = character

        data.Highlight = highlight
    end

    data.Highlight.Adornee = character
    data.Highlight.FillColor = color
    data.Highlight.OutlineColor = color
end

--// ESP UPDATE

local function UpdatePlayer(player, data)
    if not Settings.ESP or not IsEnemy(player) then
        HideObject(data)
        return
    end

    local character = player.Character

    if not character then
        HideObject(data)
        return
    end

    local humanoid = character:FindFirstChildOfClass("Humanoid")
    local root = character:FindFirstChild("HumanoidRootPart")
    local head = character:FindFirstChild("Head")

    if not humanoid or humanoid.Health <= 0 or not root then
        HideObject(data)
        return
    end

    local color = GetEnemyColor(player)

    UpdateHighlight(player, data, character, color)

    local position, visible = Camera:WorldToViewportPoint(root.Position)

    if not visible or position.Z <= 0 then
        if data.Box then data.Box.Visible = false end
        if data.Tracer then data.Tracer.Visible = false end
        if data.Name then data.Name.Visible = false end
        if data.Distance then data.Distance.Visible = false end
        return
    end

    -- BOX ESP

    if Settings.Boxes and data.Box then
        local height = math.clamp(
            3000 / position.Z,
            20,
            400
        )

        local width = height * 0.55

        data.Box.Size = Vector2.new(width, height)
        data.Box.Position = Vector2.new(
            position.X - width / 2,
            position.Y - height / 2
        )

        data.Box.Color = color
        data.Box.Visible = true
    elseif data.Box then
        data.Box.Visible = false
    end

    -- TRACERS

    if Settings.Tracers and data.Tracer then
        local viewport = Camera.ViewportSize

        data.Tracer.From = Vector2.new(
            viewport.X / 2,
            viewport.Y
        )

        data.Tracer.To = Vector2.new(
            position.X,
            position.Y
        )

        data.Tracer.Color = color
        data.Tracer.Visible = true
    elseif data.Tracer then
        data.Tracer.Visible = false
    end

    -- NAME

    if Settings.Names and data.Name then
        data.Name.Text = player.DisplayName
        data.Name.Position = Vector2.new(
            position.X,
            position.Y - 35
        )
        data.Name.Color = color
        data.Name.Visible = true
    elseif data.Name then
        data.Name.Visible = false
    end

    -- DISTANCE

    if Settings.Distance and data.Distance then
        local distance = math.floor(
            (Camera.CFrame.Position - root.Position).Magnitude
        )

        data.Distance.Text = tostring(distance) .. "m"
        data.Distance.Position = Vector2.new(
            position.X,
            position.Y + 20
        )
        data.Distance.Color = Color3.fromRGB(255,255,255)
        data.Distance.Visible = true
    elseif data.Distance then
        data.Distance.Visible = false
    end
end

--// AIM ASSIST

local function GetClosestEnemy()
    local closest = nil
    local shortestDistance = Settings.AimFOV

    local viewport = Camera.ViewportSize
    local center = Vector2.new(
        viewport.X / 2,
        viewport.Y / 2
    )

    for _, player in ipairs(Players:GetPlayers()) do
        if IsEnemy(player) then
            local character = player.Character
            local humanoid = character and character:FindFirstChildOfClass("Humanoid")
            local part = character and character:FindFirstChild(Settings.AimPart)

            if humanoid and humanoid.Health > 0 and part then
                local point, visible = Camera:WorldToViewportPoint(part.Position)

                if visible and point.Z > 0 then
                    local screenPosition = Vector2.new(point.X, point.Y)
                    local distance = (screenPosition - center).Magnitude

                    if distance < shortestDistance then
                        shortestDistance = distance
                        closest = part
                    end
                end
            end
        end
    end

    return closest
end

local function AimAt(target)
    if not target or not target.Parent then
        return
    end

    local cameraPosition = Camera.CFrame.Position
    local direction = (target.Position - cameraPosition).Unit

    local targetCFrame = CFrame.lookAt(
        cameraPosition,
        cameraPosition + direction
    )

    Camera.CFrame = Camera.CFrame:Lerp(
        targetCFrame,
        Settings.AimSmoothness
    )
end

--// FOV CIRCLE

local FOVCircle = NewDrawing("Circle")

if FOVCircle then
    FOVCircle.Thickness = 1.5
    FOVCircle.NumSides = 64
    FOVCircle.Filled = false
    FOVCircle.Color = Color3.fromRGB(100,160,255)
    FOVCircle.Visible = false
end

--// INPUT

UserInputService.InputBegan:Connect(function(input, processed)
    if processed then return end

    if input.UserInputType == Enum.UserInputType.MouseButton2 then
        RightMouseDown = true
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton2 then
        RightMouseDown = false
    end
end)

--// RENDER LOOP

RunService.RenderStepped:Connect(function()
    Camera = Workspace.CurrentCamera

    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            CreateObjects(player)
            UpdatePlayer(player, Objects[player])
        end
    end

    for player in pairs(Objects) do
        if not player.Parent then
            RemovePlayer(player)
        end
    end

    -- AIM

    local viewport = Camera.ViewportSize

    if FOVCircle then
        FOVCircle.Position = Vector2.new(
            viewport.X / 2,
            viewport.Y / 2
        )

        FOVCircle.Radius = Settings.AimFOV
        FOVCircle.Visible = Settings.AimEnabled
    end

    if Settings.AimEnabled and RightMouseDown then
        AimTarget = GetClosestEnemy()

        if AimTarget then
            AimAt(AimTarget)
        end
    else
        AimTarget = nil
    end
end)

--// ESP UI

ESPTab:CreateSection("ESP Settings")

ESPTab:CreateToggle({
    Name = "Enable ESP",
    CurrentValue = true,
    Callback = function(value)
        Settings.ESP = value
    end
})

ESPTab:CreateToggle({
    Name = "Box ESP",
    CurrentValue = true,
    Callback = function(value)
        Settings.Boxes = value
    end
})

ESPTab:CreateToggle({
    Name = "Player Names",
    CurrentValue = true,
    Callback = function(value)
        Settings.Names = value
    end
})

ESPTab:CreateToggle({
    Name = "Distance",
    CurrentValue = true,
    Callback = function(value)
        Settings.Distance = value
    end
})

ESPTab:CreateToggle({
    Name = "Tracers",
    CurrentValue = true,
    Callback = function(value)
        Settings.Tracers = value
    end
})

ESPTab:CreateToggle({
    Name = "Wall Highlight",
    CurrentValue = true,
    Callback = function(value)
        Settings.Highlights = value
    end
})

ESPTab:CreateToggle({
    Name = "Team Check",
    CurrentValue = true,
    Callback = function(value)
        Settings.TeamCheck = value
    end
})

--// AIM UI

AimTab:CreateSection("Aim Settings")

AimTab:CreateToggle({
    Name = "Enable Aim Assist",
    CurrentValue = false,
    Callback = function(value)
        Settings.AimEnabled = value
    end
})

AimTab:CreateSlider({
    Name = "Aim FOV",
    Range = {30, 500},
    Increment = 5,
    CurrentValue = 150,
    Callback = function(value)
        Settings.AimFOV = value
    end
})

AimTab:CreateSlider({
    Name = "Aim Smoothness",
    Range = {1, 100},
    Increment = 1,
    CurrentValue = 18,
    Callback = function(value)
        Settings.AimSmoothness = value / 100
    end
})

AimTab:CreateDropdown({
    Name = "Aim Part",
    Options = {"Head", "HumanoidRootPart"},
    CurrentOption = {"Head"},
    MultipleOptions = false,
    Callback = function(value)
        if typeof(value) == "table" then
            Settings.AimPart = value[1]
        else
            Settings.AimPart = value
        end
    end
})

--// NOTIFICATION

Rayfield:Notify({
    Title = "RED VS BLUE",
    Content = "ESP and Aim Assist loaded!",
    Duration = 5
})
