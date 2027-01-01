

--[[
    HelmetCam
    ESP + AimBot + Noclip
]]

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

local Rayfield = loadstring(game:HttpGet(
    "https://sirius.menu/rayfield"
))()

-- WINDOW

local Window = Rayfield:CreateWindow({
    Name = "HelmetCam",
    LoadingTitle = "HelmetCam",
    LoadingSubtitle = "Tactical Interface",
    Theme = "Amethyst",

    ConfigurationSaving = {
        Enabled = false
    },

    DisableRayfieldPrompts = true,
    DisableBuildWarnings = true
})

-- TABS

local ESPTab = Window:CreateTab("ESP", 4483362458)
local CombatTab = Window:CreateTab("Combat", 4483362458)
local MovementTab = Window:CreateTab("Movement", 4483362458)
local VisualTab = Window:CreateTab("Visuals", 4483362458)
local InfoTab = Window:CreateTab("Info", 4483362458)

-- SETTINGS

local Settings = {
    Enabled = false,
    TeamCheck = true,
    ShowNames = true,
    ShowDistance = false,

    EnemyColor = Color3.fromRGB(255, 65, 65),
    FFAColor = Color3.fromRGB(255, 190, 65),

    TextSize = 14,
    MaxDistance = 2000,

    AimEnabled = false,
    AimPart = "Head",
    FOV = 200,
    Smoothness = 8,

    NoclipEnabled = false
}

local Tracked = {}
local OriginalCollisions = {}

local UpdateInterval = 0.5
local elapsed = 0

-- TEAM DETECTION

local function GetTeamColor(model)
    local armband = model:FindFirstChild("TeamArmband")
    if not armband then return nil end

    local handle = armband:FindFirstChild("Handle")
    if not handle then return nil end

    local mesh = handle:FindFirstChild("Mesh")

    if not mesh or not mesh:IsA("SpecialMesh") then
        return nil
    end

    local color = mesh.VertexColor

    if color.X > 0.65
        and color.Y < 0.3
        and color.Z < 0.3 then
        return "RED"
    end

    if color.Z > 0.65
        and color.X < 0.3
        and color.Y < 0.55 then
        return "BLUE"
    end

    return nil
end

local function GetLocalModel()
    local model = Workspace:FindFirstChild(LocalPlayer.Name)

    if model and model:IsA("Model")
        and model:FindFirstChildOfClass("Humanoid") then
        return model
    end

    return nil
end

local function IsDead(model)
    local corpses = Workspace:FindFirstChild("Corpses")

    if corpses and model:IsDescendantOf(corpses) then
        return true
    end

    return model:GetAttribute("BodyState") == "Dead"
end

local function IsValidModel(model, localModel)
    if not model:IsA("Model") then return false end
    if model == localModel then return false end
    if IsDead(model) then return false end

    if not model:FindFirstChildOfClass("Humanoid") then
        return false
    end

    if not model:FindFirstChild("TeamArmband") then
        return false
    end

    return true
end

local function GetRoot(model)
    return model:FindFirstChild("HumanoidRootPart")
        or model.PrimaryPart
        or model:FindFirstChildWhichIsA("BasePart")
end

local function IsEnemy(model, localTeam)
    if not Settings.TeamCheck then
        return true
    end

    local enemyTeam = GetTeamColor(model)

    if not localTeam then
        return true
    end

    if not enemyTeam then
        return false
    end

    return enemyTeam ~= localTeam
end

-- ESP SYSTEM

local function RemoveESP(model)
    local data = Tracked[model]
    if not data then return end

    if data.Highlight then
        data.Highlight:Destroy()
    end

    if data.Billboard then
        data.Billboard:Destroy()
    end

    Tracked[model] = nil
end

local function CreateESP(model)
    if Tracked[model] then return end

    local root = GetRoot(model)
    if not root then return end

    local highlight = Instance.new("Highlight")
    highlight.Name = "HelmetCam_ESP"
    highlight.Adornee = model
    highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    highlight.FillTransparency = 0.85
    highlight.OutlineTransparency = 0
    highlight.Enabled = false
    highlight.Parent = model

    local billboard = Instance.new("BillboardGui")
    billboard.Name = "HelmetCam_Name"
    billboard.Adornee = root
    billboard.Size = UDim2.fromOffset(180, 35)
    billboard.StudsOffset = Vector3.new(0, 3, 0)
    billboard.AlwaysOnTop = true
    billboard.Enabled = false
    billboard.Parent = model

    local label = Instance.new("TextLabel")
    label.Size = UDim2.fromScale(1, 1)
    label.BackgroundTransparency = 1
    label.Font = Enum.Font.GothamBold
    label.TextSize = Settings.TextSize
    label.TextStrokeTransparency = 0.2
    label.Parent = billboard

    Tracked[model] = {
        Highlight = highlight,
        Billboard = billboard,
        Label = label
    }
end

local function UpdateESP()
    local localModel = GetLocalModel()
    local localTeam = localModel and GetTeamColor(localModel)
    local myRoot = localModel and GetRoot(localModel)

    for _, model in ipairs(Workspace:GetChildren()) do
        if model:IsA("Model")
            and IsValidModel(model, localModel) then

            if not Tracked[model] then
                CreateESP(model)
            end
        end
    end

    for model, data in pairs(Tracked) do
        if not model:IsDescendantOf(Workspace)
            or not IsValidModel(model, localModel) then

            RemoveESP(model)
            continue
        end

        local visible = Settings.Enabled
            and IsEnemy(model, localTeam)

        local root = GetRoot(model)
        local distance = 0

        if root and myRoot then
            distance = (root.Position - myRoot.Position).Magnitude
        end

        if distance > Settings.MaxDistance then
            visible = false
        end

        data.Highlight.Enabled = visible
        data.Billboard.Enabled = visible and Settings.ShowNames

        local color = localTeam
            and Settings.EnemyColor
            or Settings.FFAColor

        data.Highlight.FillColor = color
        data.Highlight.OutlineColor = color

        local name = model.Name
        local userId = model:GetAttribute("RagdollPilot")

        if userId then
            local player = Players:GetPlayerByUserId(
                tonumber(userId) or -1
            )

            if player then
                name = player.DisplayName
            end
        end

        if Settings.ShowDistance then
            name ..= " [" .. math.floor(distance) .. "m]"
        end

        data.Label.Text = name
        data.Label.TextColor3 = color
        data.Label.TextSize = Settings.TextSize

        if root then
            data.Billboard.Adornee = root
        end
    end
end

-- AIMBOT SYSTEM

local function GetAimPart(model)
    if Settings.AimPart == "Head" then
        return model:FindFirstChild("Head")
            or GetRoot(model)
    end

    return GetRoot(model)
end

local function GetClosestTarget()
    Camera = Workspace.CurrentCamera
    if not Camera then return nil end

    local localModel = GetLocalModel()
    local localTeam = localModel and GetTeamColor(localModel)
    local myRoot = localModel and GetRoot(localModel)

    if not myRoot then return nil end

    local viewport = Camera.ViewportSize

    local center = Vector2.new(
        viewport.X / 2,
        viewport.Y / 2
    )

    local closestTarget = nil
    local closestDistance = Settings.FOV

    for _, model in ipairs(Workspace:GetChildren()) do
        if model:IsA("Model")
            and IsValidModel(model, localModel)
            and IsEnemy(model, localTeam) then

            local root = GetRoot(model)
            local aimPart = GetAimPart(model)

            if root and aimPart then
                local worldDistance = (
                    root.Position - myRoot.Position
                ).Magnitude

                if worldDistance <= Settings.MaxDistance then
                    local screenPosition, onScreen =
                        Camera:WorldToViewportPoint(aimPart.Position)

                    if onScreen and screenPosition.Z > 0 then
                        local screenDistance = (
                            Vector2.new(
                                screenPosition.X,
                                screenPosition.Y
                            ) - center
                        ).Magnitude

                        if screenDistance < closestDistance then
                            closestDistance = screenDistance
                            closestTarget = aimPart
                        end
                    end
                end
            end
        end
    end

    return closestTarget
end

local function UpdateAim()
    if not Settings.AimEnabled then return end

    if not UserInputService:IsMouseButtonPressed(
        Enum.UserInputType.MouseButton2
    ) then
        return
    end

    local target = GetClosestTarget()
    if not target or not target.Parent then return end

    Camera = Workspace.CurrentCamera
    if not Camera then return end

    local targetCFrame = CFrame.lookAt(
        Camera.CFrame.Position,
        target.Position
    )

    local smoothFactor = math.clamp(
        1 / Settings.Smoothness,
        0.01,
        1
    )

    Camera.CFrame = Camera.CFrame:Lerp(
        targetCFrame,
        smoothFactor
    )
end

-- NOCLIP SYSTEM

local function RestoreCollisions()
    for part, originalValue in pairs(OriginalCollisions) do
        if part and part.Parent then
            part.CanCollide = originalValue
        end

        OriginalCollisions[part] = nil
    end
end

local function UpdateNoclip()
    local localModel = GetLocalModel()
    if not localModel then return end

    for _, object in ipairs(localModel:GetDescendants()) do
        if object:IsA("BasePart") then
            if OriginalCollisions[object] == nil then
                OriginalCollisions[object] = object.CanCollide
            end

            object.CanCollide = false
        end
    end
end

local function SetNoclip(value)
    Settings.NoclipEnabled = value

    if not value then
        RestoreCollisions()
    end
end

UserInputService.InputBegan:Connect(function(input, processed)
    if processed then return end

    if input.KeyCode == Enum.KeyCode.LeftAlt
        or input.KeyCode == Enum.KeyCode.RightAlt then

        SetNoclip(not Settings.NoclipEnabled)
    end
end)

-- ESP TAB

ESPTab:CreateSection("Main ESP")

ESPTab:CreateParagraph({
    Title = "Player Detection",
    Content = "Highlight enemy models and display their names."
})

ESPTab:CreateToggle({
    Name = "Enable ESP",
    CurrentValue = false,
    Callback = function(value)
        Settings.Enabled = value
        UpdateESP()
    end
})

ESPTab:CreateToggle({
    Name = "Team Check",
    CurrentValue = true,
    Callback = function(value)
        Settings.TeamCheck = value
        UpdateESP()
    end
})

ESPTab:CreateSection("Player Information")

ESPTab:CreateToggle({
    Name = "Show Names",
    CurrentValue = true,
    Callback = function(value)
        Settings.ShowNames = value
        UpdateESP()
    end
})

ESPTab:CreateToggle({
    Name = "Show Distance",
    CurrentValue = false,
    Callback = function(value)
        Settings.ShowDistance = value
        UpdateESP()
    end
})

ESPTab:CreateSection("ESP Range")

ESPTab:CreateSlider({
    Name = "Max Distance",
    Range = {100, 5000},
    Increment = 100,
    CurrentValue = 2000,
    Callback = function(value)
        Settings.MaxDistance = value
        UpdateESP()
    end
})

-- COMBAT TAB

CombatTab:CreateSection("Aim Assistance")

CombatTab:CreateParagraph({
    Title = "AimBot",
    Content = "Hold right mouse button to aim at the selected target part."
})

CombatTab:CreateToggle({
    Name = "Enable AimBot",
    CurrentValue = false,
    Callback = function(value)
        Settings.AimEnabled = value
    end
})

CombatTab:CreateDropdown({
    Name = "Target Part",
    Options = {"Head", "HumanoidRootPart"},
    CurrentOption = "Head",
    MultipleOptions = false,
    Callback = function(value)
        if type(value) == "table" then
            Settings.AimPart = value[1] or "Head"
        else
            Settings.AimPart = value
        end
    end
})

CombatTab:CreateSection("Aim Settings")

CombatTab:CreateSlider({
    Name = "FOV",
    Range = {50, 800},
    Increment = 10,
    CurrentValue = 200,
    Callback = function(value)
        Settings.FOV = value
    end
})

CombatTab:CreateSlider({
    Name = "Smoothness",
    Range = {1, 20},
    Increment = 1,
    CurrentValue = 8,
    Callback = function(value)
        Settings.Smoothness = value
    end
})

-- MOVEMENT TAB

MovementTab:CreateSection("Character Movement")

MovementTab:CreateParagraph({
    Title = "Noclip Controls",
    Content = "Press LEFT ALT or RIGHT ALT to toggle Noclip. The setting remains enabled after respawning."
})

MovementTab:CreateToggle({
    Name = "Enable Noclip",
    CurrentValue = false,
    Callback = function(value)
        SetNoclip(value)
    end
})

-- VISUAL TAB

VisualTab:CreateSection("ESP Colors")

VisualTab:CreateColorPicker({
    Name = "Enemy Color",
    Color = Settings.EnemyColor,
    Callback = function(value)
        Settings.EnemyColor = value
        UpdateESP()
    end
})

VisualTab:CreateColorPicker({
    Name = "FFA Color",
    Color = Settings.FFAColor,
    Callback = function(value)
        Settings.FFAColor = value
        UpdateESP()
    end
})

VisualTab:CreateSection("Text Settings")

VisualTab:CreateSlider({
    Name = "Text Size",
    Range = {8, 24},
    Increment = 1,
    CurrentValue = 14,
    Callback = function(value)
        Settings.TextSize = value
        UpdateESP()
    end
})

-- INFO TAB

InfoTab:CreateSection("About")

InfoTab:CreateParagraph({
    Title = "HelmetCam",
    Content = "Tactical player interface with ESP, AimBot and Movement features."
})

InfoTab:CreateParagraph({
    Title = "Controls",
    Content = "ALT - Toggle Noclip\nRight Mouse Button - AimBot"
})

InfoTab:CreateParagraph({
    Title = "Version",
    Content = "HelmetCam | Version 1.0"
})

-- MAIN LOOP

RunService.Heartbeat:Connect(function(dt)
    UpdateAim()

    if Settings.NoclipEnabled then
        UpdateNoclip()
    end

    if not Settings.Enabled then
        return
    end

    elapsed += dt

    if elapsed >= UpdateInterval then
        elapsed = 0
        UpdateESP()
    end
end)

Rayfield:Notify({
    Title = "HelmetCam",
    Content = "Tactical interface loaded!",
    Duration = 4
})
