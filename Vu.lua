--// Services
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

--// Local Player
local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

--// Настройки
local Settings = {
    AimKey = Enum.KeyCode.Q,       -- Клавиша активации аима
    AimPart = "Head",               -- Часть тела для наведения
    Smoothness = 0.1,               -- Плавность (0 - мгновенно, 1 - очень плавно)
    FOV = 200,                      -- Радиус захвата цели
    FOVCircle = true,               -- Круг FOV
    TeamCheck = true,               -- Игнор своей команды
    WallCheck = true,               -- Проверка через стены
    VisibleCheck = true,            -- Проверка видимости
    Priority = "Distance",          -- Приоритет: "Distance" или "Health"
}

--// Переменные
local FOVCircle = Drawing.new("Circle")
FOVCircle.Visible = Settings.FOVCircle
FOVCircle.Thickness = 2
FOVCircle.Color = Color3.fromRGB(255, 0, 0)
FOVCircle.NumSides = 100
FOVCircle.Radius = Settings.FOV * 2
FOVCircle.Filled = false

local Target = nil
local IsAiming = false

--// Функции
local function UpdateFOV()
    FOVCircle.Position = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
    FOVCircle.Radius = Settings.FOV * 2
end

local function GetClosestPlayer()
    local ClosestPlayer = nil
    local ShortestDistance = Settings.FOV
    
    for _, Player in pairs(Players:GetPlayers()) do
        if Player ~= LocalPlayer and Player.Character and Player.Character:FindFirstChild("Humanoid") and Player.Character.Humanoid.Health > 0 then
            -- Team check
            if Settings.TeamCheck and Player.Team == LocalPlayer.Team then
                continue
            end
            
            local TargetPart = Player.Character:FindFirstChild(Settings.AimPart)
            if not TargetPart then continue end
            
            local ScreenPosition, OnScreen = Camera:WorldToViewportPoint(TargetPart.Position)
            
            if OnScreen then
                local Distance = (Vector2.new(ScreenPosition.X, ScreenPosition.Y) - Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)).Magnitude
                
                if Distance < ShortestDistance then
                    -- Wall check
                    if Settings.WallCheck then
                        local RaycastParams = RaycastParams.new()
                        RaycastParams.FilterDescendantsInstances = {LocalPlayer.Character, Player.Character}
                        RaycastParams.FilterType = Enum.RaycastFilterType.Blacklist
                        
                        local Ray = Workspace:Raycast(Camera.CFrame.Position, (TargetPart.Position - Camera.CFrame.Position).Unit * 1000, RaycastParams)
                        if Ray and Ray.Instance:IsDescendantOf(Player.Character) == false then
                            continue
                        end
                    end
                    
                    -- Visible check
                    if Settings.VisibleCheck then
                        if Camera:GetPartsObscuringTarget({TargetPart.Position}, {LocalPlayer.Character, Player.Character})[1] then
                            continue
                        end
                    end
                    
                    -- Priority check
                    if Settings.Priority == "Health" then
                        if not ClosestPlayer or Player.Character.Humanoid.Health < ClosestPlayer.Character.Humanoid.Health then
                            ClosestPlayer = Player
                            ShortestDistance = Distance
                        end
                    else
                        ClosestPlayer = Player
                        ShortestDistance = Distance
                    end
                end
            end
        end
    end
    
    return ClosestPlayer
end

local function AimAt(target)
    if target and target.Character then
        local AimPart = target.Character:FindFirstChild(Settings.AimPart)
        if AimPart then
            local TargetPosition = AimPart.Position
            local CameraCFrame = Camera.CFrame
            
            if Settings.Smoothness > 0 then
                local NewCFrame = CFrame.new(CameraCFrame.Position, TargetPosition)
                Camera.CFrame = CameraCFrame:Lerp(NewCFrame, 1 - Settings.Smoothness)
            else
                Camera.CFrame = CFrame.new(CameraCFrame.Position, TargetPosition)
            end
        end
    end
end

--// Keybind
UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    
    if input.KeyCode == Settings.AimKey then
        IsAiming = true
        Target = GetClosestPlayer()
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.KeyCode == Settings.AimKey then
        IsAiming = false
        Target = nil
    end
end)

--// Render Loop
RunService.RenderStepped:Connect(function()
    UpdateFOV()
    
    if IsAiming then
        if Settings.FOVCircle then
            FOVCircle.Color = Color3.fromRGB(0, 255, 0)
        end
        
        if not Target or not Target.Character or Target.Character:FindFirstChild("Humanoid").Health <= 0 then
            Target = GetClosestPlayer()
        end
        
        AimAt(Target)
    else
        if Settings.FOVCircle then
            FOVCircle.Color = Color3.fromRGB(255, 0, 0)
        end
        Target = nil
    end
end)

--// Cleanup
LocalPlayer.CharacterAdded:Connect(function()
    Target = nil
end)
