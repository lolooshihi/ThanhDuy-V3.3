local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer

local currentCharacter = nil
local currentHumanoid = nil
local currentRootPart = nil

local lastTriggerTick = 0
local cooldownSeconds = 0.3
local toggleEnabled = true
local inCooldown = false

local discordLink = "https://discord.gg/RsxcaHhRqb"

-- Các giá trị cấu hình cho Legit V2
local LEGIT_CONFIG = {
    DASH_DURATION = 0.15,
    FOLLOW_OFFSET = 2.5,
    ANGLE_TILT = math.rad(55),
    STICK_RANGE = 18,
    ANIMATION_IDS = {
        "10503381238",
        "13379003796"
    }
}

local function findClosestModelWithRootPart()
    if not currentRootPart then
        return nil
    end

    local closestModel = nil
    local smallestDistance = LEGIT_CONFIG.STICK_RANGE

    for _, descendant in pairs(workspace:GetDescendants()) do
        if descendant:IsA("Model") and descendant:FindFirstChild("HumanoidRootPart") and descendant ~= currentCharacter then
            local ok, distance = pcall(function()
                return (currentRootPart.Position - descendant.HumanoidRootPart.Position).Magnitude
            end)

            if ok and distance and distance < smallestDistance then
                closestModel = descendant
                smallestDistance = distance
            end
        end
    end

    return closestModel
end

local function sendDashAndRemoveVelocity()
    pcall(function()
        local payload = {
            {
                Dash = Enum.KeyCode.W,
                Key = Enum.KeyCode.Q,
                Goal = "KeyPress"
            }
        }
        if currentCharacter and currentCharacter:FindFirstChild("Communicate") then
            currentCharacter.Communicate:FireServer(unpack(payload))
        end
    end)

    local function findNilInstanceByNameClass(name, className)
        for _, inst in pairs(getnilinstances()) do
            if inst.ClassName == className and inst.Name == name then
                return inst
            end
        end
        return nil
    end

    pcall(function()
        local payload = {
            {
                Goal = "delete bv",
                BV = findNilInstanceByNameClass("moveme", "BodyVelocity")
            }
        }
        if currentCharacter and currentCharacter:FindFirstChild("Communicate") then
            currentCharacter.Communicate:FireServer(unpack(payload))
        end
    end)
end

local function performStickDash()
    if not currentCharacter or not currentHumanoid or not currentRootPart then
        return
    end

    local targetModel = findClosestModelWithRootPart()
    if not targetModel then
        return
    end

    local targetRoot = targetModel:FindFirstChild("HumanoidRootPart")
    if not targetRoot then
        return
    end

    local savedState = {}
    pcall(function()
        savedState.WalkSpeed = currentHumanoid.WalkSpeed
        savedState.JumpPower = currentHumanoid.JumpPower
        savedState.PlatformStand = currentHumanoid.PlatformStand
        if currentHumanoid:GetAttribute("AutoRotate") ~= nil then
            savedState.AutoRotate = currentHumanoid.AutoRotate
        else
            pcall(function()
                savedState.AutoRotate = currentHumanoid.AutoRotate
            end)
        end
    end)

    local heartbeatConnection = nil

    local function restoreCharacterState()
        if heartbeatConnection and heartbeatConnection.Disconnect then
            pcall(function()
                heartbeatConnection:Disconnect()
            end)
        end

        pcall(function()
            if currentHumanoid then
                currentHumanoid.WalkSpeed = savedState.WalkSpeed or 16
                currentHumanoid.JumpPower = savedState.JumpPower or 50
                currentHumanoid.PlatformStand = savedState.PlatformStand or false
                if savedState.AutoRotate ~= nil then
                    pcall(function()
                        currentHumanoid.AutoRotate = savedState.AutoRotate
                    end)
                end
            end

            if currentRootPart then
                currentRootPart.Velocity = Vector3.new(0, 0, 0)
                currentRootPart.RotVelocity = Vector3.new(0, 0, 0)
            end
        end)
    end

    do
        if currentHumanoid and currentRootPart and currentCharacter then
            pcall(function()
                currentHumanoid.WalkSpeed = 0
                currentHumanoid.JumpPower = 0
                currentHumanoid.PlatformStand = true
                pcall(function()
                    currentHumanoid.AutoRotate = false
                end)

                currentRootPart.Velocity = Vector3.new(0, 0, 0)
                currentRootPart.RotVelocity = Vector3.new(0, 0, 0)
            end)

            for _, d in pairs(currentCharacter:GetDescendants()) do
                local className = d.ClassName
                if className == "BodyVelocity"
                    or className == "BodyPosition"
                    or className == "BodyGyro"
                    or className == "VectorForce"
                    or className == "AlignPosition"
                    or className == "AlignOrientation"
                    or className == "LinearVelocity"
                    or className == "AngularVelocity" then
                    pcall(function()
                        d:Destroy()
                    end)
                end
            end

            heartbeatConnection = RunService.Heartbeat:Connect(function()
                if currentRootPart then
                    pcall(function()
                        currentRootPart.Velocity = Vector3.new(0, 0, 0)
                        currentRootPart.RotVelocity = Vector3.new(0, 0, 0)
                    end)
                end
                if currentHumanoid and currentHumanoid.WalkSpeed then
                    pcall(function()
                        currentHumanoid.WalkSpeed = 0
                    end)
                end
            end)
        end
    end

    pcall(sendDashAndRemoveVelocity)
    task.wait(0.2)
    pcall(function()
        if currentHumanoid then
            currentHumanoid:ChangeState(Enum.HumanoidStateType.Physics)
        end
    end)

    if currentRootPart then
        currentRootPart.CFrame = currentRootPart.CFrame * CFrame.Angles(LEGIT_CONFIG.ANGLE_TILT, 0, 0)
    end

    local followDuration = LEGIT_CONFIG.DASH_DURATION
    local startTick = tick()
    local followConnection = nil

    followConnection = RunService.Heartbeat:Connect(function()
        if followDuration > tick() - startTick then
            local ok, targetCFrame = pcall(function()
                local direction = (targetRoot.Position - currentRootPart.Position).Unit
                local offsetPosition = targetRoot.Position - direction * LEGIT_CONFIG.FOLLOW_OFFSET
                return CFrame.new(offsetPosition) * CFrame.Angles(LEGIT_CONFIG.ANGLE_TILT, 0, 0)
            end)
            if ok and targetCFrame and currentRootPart then
                pcall(function()
                    currentRootPart.CFrame = targetCFrame
                end)
            end
        else
            if followConnection and followConnection.Disconnect then
                pcall(function()
                    followConnection:Disconnect()
                end)
            end
        end
    end)

    repeat
        task.wait()
    until followDuration <= tick() - startTick

    pcall(function()
        if currentHumanoid then
            currentHumanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
        end
    end)

    restoreCharacterState()
end

-- ==================== GIAO DIỆN LOADING MỚI ====================
local loadingGui = Instance.new("ScreenGui")
loadingGui.Name = "SupaLegitV2_LoadingGui"
loadingGui.ResetOnSpawn = false
loadingGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
loadingGui.IgnoreGuiInset = true
loadingGui.DisplayOrder = 10000
loadingGui.Parent = LocalPlayer:WaitForChild("PlayerGui")

-- Khung chính của loading screen
local loadingFrame = Instance.new("Frame")
loadingFrame.Name = "LoadingFrame"
loadingFrame.Size = UDim2.new(0, 300, 0, 180)
loadingFrame.Position = UDim2.new(0.5, -150, 0.5, -90)
loadingFrame.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
loadingFrame.BorderSizePixel = 0
loadingFrame.ClipsDescendants = true
loadingFrame.Parent = loadingGui

local loadingCorner = Instance.new("UICorner")
loadingCorner.CornerRadius = UDim.new(0, 12)
loadingCorner.Parent = loadingFrame

-- Gradient viền màu sắc (cầu vồng)
local borderGradient = Instance.new("UIGradient")
borderGradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 0, 0)),     -- Đỏ
    ColorSequenceKeypoint.new(0.2, Color3.fromRGB(255, 165, 0)), -- Cam
    ColorSequenceKeypoint.new(0.4, Color3.fromRGB(255, 255, 0)), -- Vàng
    ColorSequenceKeypoint.new(0.6, Color3.fromRGB(0, 255, 0)),   -- Xanh lá
    ColorSequenceKeypoint.new(0.8, Color3.fromRGB(0, 0, 255)),   -- Xanh dương
    ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 0, 255))    -- Tím
})
borderGradient.Rotation = 45

local borderFrame = Instance.new("Frame")
borderFrame.Name = "BorderFrame"
borderFrame.Size = UDim2.new(1, 6, 1, 6)
borderFrame.Position = UDim2.new(0, -3, 0, -3)
borderFrame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
borderFrame.BorderSizePixel = 0
borderFrame.ClipsDescendants = true
borderFrame.Parent = loadingFrame

local borderInnerFrame = Instance.new("Frame")
borderInnerFrame.Size = UDim2.new(1, -6, 1, -6)
borderInnerFrame.Position = UDim2.new(0, 3, 0, 3)
borderInnerFrame.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
borderInnerFrame.BorderSizePixel = 0
borderInnerFrame.Parent = borderFrame

local borderInnerCorner = Instance.new("UICorner")
borderInnerCorner.CornerRadius = UDim.new(0, 12)
borderInnerCorner.Parent = borderInnerFrame

borderGradient.Parent = borderFrame

-- Tiêu đề
local titleLabel = Instance.new("TextLabel")
titleLabel.Name = "TitleLabel"
titleLabel.Size = UDim2.new(1, 0, 0, 30)
titleLabel.Position = UDim2.new(0, 0, 0, 20)
titleLabel.Text = "SUPA LEGIT V2"
titleLabel.Font = Enum.Font.GothamBlack
titleLabel.TextScaled = true
titleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
titleLabel.TextStrokeTransparency = 0.7
titleLabel.TextStrokeColor3 = Color3.fromRGB(0, 255, 200)
titleLabel.BackgroundTransparency = 1
titleLabel.ZIndex = 2
titleLabel.Parent = loadingFrame

-- Chữ "LOADING..."
local loadingTextLabel = Instance.new("TextLabel")
loadingTextLabel.Name = "LoadingTextLabel"
loadingTextLabel.Size = UDim2.new(1, 0, 0, 25)
loadingTextLabel.Position = UDim2.new(0, 0, 0, 55)
loadingTextLabel.Text = "LOADING..."
loadingTextLabel.Font = Enum.Font.GothamBold
loadingTextLabel.TextScaled = true
loadingTextLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
loadingTextLabel.BackgroundTransparency = 1
loadingTextLabel.ZIndex = 2
loadingTextLabel.Parent = loadingFrame

-- Thanh loading
local loadingBarBackground = Instance.new("Frame")
loadingBarBackground.Name = "LoadingBarBackground"
loadingBarBackground.Size = UDim2.new(0.8, 0, 0, 8)
loadingBarBackground.Position = UDim2.new(0.1, 0, 0, 90)
loadingBarBackground.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
loadingBarBackground.BorderSizePixel = 0
loadingBarBackground.ZIndex = 2
loadingBarBackground.Parent = loadingFrame

local loadingBarCorner = Instance.new("UICorner")
loadingBarCorner.CornerRadius = UDim.new(0, 4)
loadingBarCorner.Parent = loadingBarBackground

local loadingBar = Instance.new("Frame")
loadingBar.Name = "LoadingBar"
loadingBar.Size = UDim2.new(0, 0, 1, 0)
loadingBar.BackgroundColor3 = Color3.fromRGB(0, 255, 200)
loadingBar.BorderSizePixel = 0
loadingBar.ZIndex = 3
loadingBar.Parent = loadingBarBackground

local loadingBarCorner2 = Instance.new("UICorner")
loadingBarCorner2.CornerRadius = UDim.new(0, 4)
loadingBarCorner2.Parent = loadingBar

-- Gradient cho loading bar
local loadingBarGradient = Instance.new("UIGradient")
loadingBarGradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(0, 255, 200)),
    ColorSequenceKeypoint.new(0.5, Color3.fromRGB(150, 255, 255)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(0, 255, 100))
})
loadingBarGradient.Parent = loadingBar

-- Phần trăm loading
local percentLabel = Instance.new("TextLabel")
percentLabel.Name = "PercentLabel"
percentLabel.Size = UDim2.new(1, 0, 0, 20)
percentLabel.Position = UDim2.new(0, 0, 0, 105)
percentLabel.Text = "0%"
percentLabel.Font = Enum.Font.GothamBold
percentLabel.TextScaled = true
percentLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
percentLabel.BackgroundTransparency = 1
percentLabel.ZIndex = 2
percentLabel.Parent = loadingFrame

-- Dòng chữ nhỏ phía dưới
local subTextLabel = Instance.new("TextLabel")
subTextLabel.Name = "SubTextLabel"
subTextLabel.Size = UDim2.new(1, 0, 0, 18)
subTextLabel.Position = UDim2.new(0, 0, 0, 135)
subTextLabel.Text = "Initializing systems..."
subTextLabel.Font = Enum.Font.Gotham
subTextLabel.TextScaled = true
subTextLabel.TextColor3 = Color3.fromRGB(150, 150, 150)
subTextLabel.BackgroundTransparency = 1
subTextLabel.ZIndex = 2
subTextLabel.Parent = loadingFrame

-- Hiệu ứng chạy màu trên viền
task.spawn(function()
    while loadingGui and loadingGui.Parent do
        if borderGradient and borderGradient.Parent then
            pcall(function()
                borderGradient.Rotation = (borderGradient.Rotation + 0.5) % 360
            end)
        end
        task.wait(0.03)
    end
end)

-- Animation loading
local function startLoadingAnimation()
    local tweenInfo = TweenInfo.new(0.1, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut)
    local targetSize = UDim2.new(0.8, 0, 1, 0)
    local tween = TweenService:Create(loadingBar, tweenInfo, { Size = targetSize })

    local startTime = tick()
    local duration = 2.5 -- Tổng thời gian loading

    task.spawn(function()
        while tick() - startTime < duration do
            local elapsed = tick() - startTime
            local progress = math.min(elapsed / duration, 1)
            local percent = math.floor(progress * 100)

            -- Cập nhật phần trăm
            percentLabel.Text = percent .. "%"

            -- Cập nhật thanh loading
            local barSize = UDim2.new(progress * 0.8, 0, 1, 0)
            loadingBar.Size = barSize

            -- Đổi text trạng thái
            if percent < 30 then
                subTextLabel.Text = "Loading assets..."
            elseif percent < 60 then
                subTextLabel.Text = "Connecting to services..."
            elseif percent < 90 then
                subTextLabel.Text = "Almost ready..."
            else
                subTextLabel.Text = "Welcome! 🚀"
            end

            -- Đổi màu chữ title
            local hue = (tick() * 0.3) % 1
            local r, g, b = Color3.fromHSV(hue, 0.8, 1):ToRGB()
            titleLabel.TextColor3 = Color3.fromRGB(r, g, b)

            task.wait(0.05)
        end

        -- Hoàn thành loading
        percentLabel.Text = "100%"
        loadingBar.Size = UDim2.new(0.8, 0, 1, 0)

        -- Hiệu ứng kết thúc
        task.wait(0.3)
        for i = 10, 1, -1 do
            loadingFrame.BackgroundTransparency += 0.1
            borderFrame.BackgroundTransparency += 0.1
            task.wait(0.03)
        end
        loadingGui:Destroy()
    end)
end

startLoadingAnimation()

-- ==================== GIAO DIỆN MỚI ====================
local gui = Instance.new("ScreenGui")
gui.Name = "SupaLegitV2_Gui"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.IgnoreGuiInset = true
gui.DisplayOrder = 9999
gui.Parent = LocalPlayer:WaitForChild("PlayerGui")

-- Toggle Button chính
local toggleButton = Instance.new("TextButton")
toggleButton.Name = "MainToggle"
toggleButton.Size = UDim2.new(0, 140, 0, 28)
toggleButton.Position = UDim2.new(0.4, 0, 0.8, 0)
toggleButton.Text = "Supa Legit V2 / On"
toggleButton.Font = Enum.Font.GothamBold
toggleButton.TextScaled = true
toggleButton.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
toggleButton.TextColor3 = Color3.fromRGB(0, 255, 127) -- Xanh chuối (spring green)
toggleButton.TextStrokeTransparency = 0.7
toggleButton.TextStrokeColor3 = Color3.fromRGB(0, 200, 100)
toggleButton.AutoButtonColor = false
toggleButton.BorderSizePixel = 0
toggleButton.ZIndex = 9999
toggleButton.Parent = gui

local toggleCorner = Instance.new("UICorner")
toggleCorner.CornerRadius = UDim.new(0, 6)
toggleCorner.Parent = toggleButton

-- Hiệu ứng mưa trên chữ (TextStroke lấp lánh)
local rainGradient = Instance.new("UIGradient")
rainGradient.Name = "RainGradient"
rainGradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(0, 255, 127)),
    ColorSequenceKeypoint.new(0.5, Color3.fromRGB(150, 255, 200)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(0, 255, 127))
})
rainGradient.Rotation = 45
rainGradient.Parent = toggleButton

-- Animation mưa cho chữ
task.spawn(function()
    while gui and gui.Parent do
        if toggleButton and toggleButton.Parent then
            pcall(function()
                rainGradient.Rotation = (rainGradient.Rotation + 0.8) % 360
            end)
        end
        task.wait(0.03)
    end
end)

-- Click effect
toggleButton.MouseButton1Click:Connect(function()
    toggleEnabled = not toggleEnabled
    if toggleEnabled then
        toggleButton.Text = "Supa Legit V2 / On"
        toggleButton.TextColor3 = Color3.fromRGB(0, 255, 127)
    else
        toggleButton.Text = "Supa Legit V2 / Off"
        toggleButton.TextColor3 = Color3.fromRGB(255, 80, 80)
    end
    -- Hiệu ứng nhấp nháy nhẹ
    toggleButton:TweenSize(UDim2.new(0, 136, 0, 26), "Out", "Quad", 0.05, true)
    task.wait(0.05)
    toggleButton:TweenSize(UDim2.new(0, 140, 0, 28), "Out", "Quad", 0.05, true)
end)

-- Kéo thả
local isDragging = false
local dragStart = nil
local startPos = nil

toggleButton.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        isDragging = true
        dragStart = input.Position
        startPos = toggleButton.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                isDragging = false
            end
        end)
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if isDragging and startPos then
        local delta = input.Position - dragStart
        toggleButton.Position = UDim2.new(
            startPos.X.Scale,
            startPos.X.Offset + delta.X,
            startPos.Y.Scale,
            startPos.Y.Offset + delta.Y
        )
    end
end)

-- Cooldown Label (riêng biệt, nhỏ gọn, màu trắng)
local cooldownLabel = Instance.new("TextLabel")
cooldownLabel.Name = "CooldownLabel"
cooldownLabel.Size = UDim2.new(0, 90, 0, 20)
cooldownLabel.Position = UDim2.new(0, 15, 1, -60)
cooldownLabel.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
cooldownLabel.BackgroundTransparency = 0.1
cooldownLabel.TextColor3 = Color3.fromRGB(40, 40, 40)
cooldownLabel.Text = "CD: 4"
cooldownLabel.Font = Enum.Font.GothamBold
cooldownLabel.TextScaled = true
cooldownLabel.TextStrokeTransparency = 1
cooldownLabel.Visible = false
cooldownLabel.ZIndex = 9998
cooldownLabel.BorderSizePixel = 0
cooldownLabel.Parent = gui

local cooldownCorner = Instance.new("UICorner")
cooldownCorner.CornerRadius = UDim.new(0, 5)
cooldownCorner.Parent = cooldownLabel

-- ==================== LOGIC ====================
local activeConnections = {}

local function clearConnections()
    for _, conn in pairs(activeConnections) do
        if conn and conn.Disconnect then
            pcall(function()
                conn:Disconnect()
            end)
        end
    end
    activeConnections = {}
end

local function triggerDashWithCooldown()
    if not toggleEnabled or inCooldown then
        return
    end

    if cooldownSeconds <= tick() - lastTriggerTick then
        lastTriggerTick = tick()
        inCooldown = true
        task.spawn(function()
            pcall(performStickDash)
        end)

        cooldownLabel.Position = UDim2.new(0, 15, 1, -25)
        cooldownLabel.Visible = true
        cooldownLabel.Text = "CD: 4"

        task.spawn(function()
            for i = 3, 1, -1 do
                task.wait(1)
                cooldownLabel.Text = "CD: " .. i
            end
            task.wait(1)
            inCooldown = false
            cooldownLabel.Visible = false
        end)
    end
end

local function handleAnimationPlayed(animationTrack)
    if animationTrack then
        animationTrack = animationTrack.Animation
    end
    if animationTrack then
        local animId = tostring(animationTrack.AnimationId or "")
        for _, id in ipairs(LEGIT_CONFIG.ANIMATION_IDS) do
            if string.find(animId, id, 1, true) then
                task.delay(0.3, triggerDashWithCooldown)
                return
            end
        end
    end
end

local function onCharacterAdded(character)
    clearConnections()
    currentCharacter = character
    currentHumanoid = character:WaitForChild("Humanoid")
    currentRootPart = character:WaitForChild("HumanoidRootPart")

    local ok, conn = pcall(function()
        return currentHumanoid.AnimationPlayed:Connect(handleAnimationPlayed)
    end)
    if ok and conn then
        table.insert(activeConnections, conn)
    end

    local animator = currentHumanoid:FindFirstChildOfClass("Animator")
    if animator then
        local ok2, conn2 = pcall(function()
            return animator.AnimationPlayed:Connect(handleAnimationPlayed)
        end)
        if ok2 and conn2 then
            table.insert(activeConnections, conn2)
        end
    end
end

LocalPlayer.CharacterAdded:Connect(onCharacterAdded)
if LocalPlayer.Character then
    onCharacterAdded(LocalPlayer.Character)
end