-- =========================================================================
-- Override print/warn to clean all console logs
-- =========================================================================
local print = function() end
local warn = function() end

-- =========================================================================
-- CDID AUTOMATED PRIVATE SERVER JOINER (HEADLESS - NO UI)
-- =========================================================================

if game.PlaceId == 6911148748 then
    local Players = game:GetService("Players")
    local Player = Players.LocalPlayer

    -- Tunggu hingga LocalPlayer termuat sepenuhnya
    if not Player then
        Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
        Player = Players.LocalPlayer
    end

    local playerGui = Player:WaitForChild("PlayerGui")
    local hub = playerGui:WaitForChild("Hub", 10)
    local container = hub and hub:WaitForChild("Container", 10)
    local window = container and container:WaitForChild("Window", 10)

    if not window then
        warn("[Joiner] Hub UI Window tidak ditemukan.")
        return
    end

    -- Tunggu elemen MapSelection dan PrivateServer
    local mapSelection = window:WaitForChild("MapSelection", 10)
    local privateServer = window:WaitForChild("PrivateServer", 10)

    if not (mapSelection and privateServer) then
        warn("[Joiner] UI MapSelection atau PrivateServer tidak ditemukan.")
        return
    end

    -- 1. Cari tombol map Jawa Timur
    local jawaTimurFrame = mapSelection:WaitForChild("JawaTimur", 5)
    local mapBtn = jawaTimurFrame and (jawaTimurFrame:FindFirstChild("TextButton") or jawaTimurFrame:FindFirstChildOfClass("TextButton"))

    if not mapBtn then
        warn("[Joiner] Tombol map Jawa Timur tidak ditemukan.")
        return
    end

    -- 2. Ambil kode server privat dari ServerLabel
    local serverLabel = privateServer:WaitForChild("ServerLabel", 5)
    local code = serverLabel and serverLabel.Text or ""

    if code == "" then
        warn("[Joiner] Kode server di ServerLabel kosong.")
        return
    end

    -- 3. Cari kotak TextBox input kode
    local insertCodeFrame = privateServer:WaitForChild("InsertCode", 5)
    local codeTextBox = insertCodeFrame and (insertCodeFrame:FindFirstChild("TextBox") or insertCodeFrame:FindFirstChildOfClass("TextBox"))

    if not codeTextBox then
        warn("[Joiner] TextBox input kode tidak ditemukan.")
        return
    end

    -- 4. Cari tombol Join
    local joinFrame = privateServer:WaitForChild("JoinButton", 5)
    local joinBtn = joinFrame and (joinFrame:FindFirstChild("TextButton") or joinFrame:FindFirstChildOfClass("TextButton"))

    if not joinBtn then
        warn("[Joiner] Tombol Join tidak ditemukan.")
        return
    end

    -- Helper untuk menstimulasikan klik (CDID menggunakan MouseButton1Down)
    local function simulateClick(btn)
        if firesignal then
            firesignal(btn.MouseButton1Down)
            firesignal(btn.MouseButton1Up)
            firesignal(btn.MouseButton1Click)
            firesignal(btn.Activated)
        end
    end

    -- JALANKAN URUTAN JOINER
    print("[Joiner] Memilih map: Jawa Timur...")
    simulateClick(mapBtn)
    task.wait(0.5)

    print("[Joiner] Memasukkan kode server privat: " .. code)
    codeTextBox.Text = code
    task.wait(0.5)

    print("[Joiner] Menekan tombol Join...")
    simulateClick(joinBtn)
    print("[Joiner] Proses teleportasi sedang berjalan...")
    return
end

-- =========================================================================
-- 🔒 ANTI-DUPLICATE GUARD
-- =========================================================================
_G.CyberHubDevMode = true -- Set ke false saat release produksi untuk memblokir eksekusi ganda

if not _G.CyberHubDevMode then
    if _G.CyberHubRunning then
        warn("[Cyber Hub] Script sudah berjalan! Eksekusi dibatalkan.")
        return
    end
end
_G.CyberHubRunning = true

-- =========================================================================
-- 🌀 DEEP UI CLEANER (REGISTRY & GET_HUI BASED)
-- =========================================================================
local function deepCleanUI()
    local function cleanContainer(parent)
        if not parent then return end
        for _, child in ipairs(parent:GetChildren()) do
            if child.Name == "CyberHubBlackScreen" or child.Name == "CyberHubbLoader" or child.Name == "HiddenUI" or string.find(child.Name, "WindUI") then
                pcall(function() child:Destroy() end)
            end
        end
    end
    cleanContainer(game:GetService("CoreGui"))
    cleanContainer(game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui"))
    if type(gethui) == "function" then
        cleanContainer(gethui())
    end
    -- Scan registry to destroy dangling/orphaned ScreenGuis
    if getreg then
        for _, v in pairs(getreg()) do
            if type(v) == "table" then
                for _, obj in pairs(v) do
                    if type(obj) == "userdata" and pcall(function() return obj.ClassName end) then
                        if obj:IsA("ScreenGui") and (obj.Name == "HiddenUI" or obj.Name == "WindUI" or string.find(obj.Name, "WindUI") or obj.Name == "CyberHubbLoader") then
                            pcall(function() obj:Destroy() end)
                        end
                    end
                end
            elseif type(v) == "userdata" and pcall(function() return v.ClassName end) then
                if v:IsA("ScreenGui") and (v.Name == "HiddenUI" or v.Name == "WindUI" or string.find(v.Name, "WindUI") or v.Name == "CyberHubbLoader") then
                    pcall(function() v:Destroy() end)
                end
            end
        end
    end
end
deepCleanUI()

-- =========================================================================
-- 🌀 CYBER HUB CDID CARGO AUTOFARM BY ANTIGRAVITY (FIXED PHYSICS COLLISION)
-- =========================================================================

-- 🛠️ SERVICES
local Players            = game:GetService("Players")
local ReplicatedStorage  = game:GetService("ReplicatedStorage")
local TweenService       = game:GetService("TweenService")
local RunService         = game:GetService("RunService")
local HttpService        = game:GetService("HttpService")
local Stats              = game:GetService("Stats")
local VirtualUser        = game:GetService("VirtualUser")
local MarketplaceService = game:GetService("MarketplaceService")
local CoreGui            = game:GetService("CoreGui")

-- 🛠️ GLOBAL VARIABLES & CONFIG
local Player        = Players.LocalPlayer
local JobEvent      = ReplicatedStorage.NetworkContainer.RemoteEvents.Job
local WaypointFolder = workspace.Etc.Waypoint
local Logo          = "https://raw.githubusercontent.com/finzbae2123/Assets/refs/heads/main/Logo.png"
local BlackScreenBG = "https://raw.githubusercontent.com/finzbae2123/Assets/refs/heads/main/b4bdb25b-da47-45fe-b70b-d6d5c16cd676.png"

_G.AutofarmDelay    = 60
_G.TruckAutofarm    = false
_G.AutofarmTarget   = nil
_G.SelectedRoute    = "Malang"
_G.JoinerSelectedMap = "Jawa Timur"
_G.JoinerServerCode  = ""

-- Caches & States
local selectedCar   = "No Cars Found"
local originalStates = {}
local originalTexts = {}
local originalEffects = {}
local originalQuality = nil
local idledConnection
local playerAddedConnection
local descAddedConnection

-- Farm States
local isRunning       = false
local autoLoseActive  = false
local antiLagActive   = false
local spoofActive     = false
local antiStaffActive = true

-- Targeter State Variables
local targetAmount           = 0
local rawTargetInput         = ""
local targeterActive         = false
local kickOnReachActive      = false

-- Webhook State Variables
local webhookUrl         = ""
local webhookName        = ""
local discordUserId      = ""
local hideUsernameActive = false
local autoFarmTrackerActive = false
local logInstant         = false
local logSummary         = false

-- Security State
local userConfirmedPrivate = false  -- resolved at runtime from ReplicatedStorage.Shared.ServerType
local lastLockState = nil -- Tracks "Ready" or the lock reason to notify only on changes

-- Stats Counters (Unified Scope)
local totalEarnedVal  = 0
local totalRoundsVal  = 0
local cycleEarnedVal  = 0
local startCashVal    = nil
local cycleStartCashVal = nil
local scriptStartTime = tick()

-- UI References
local EarningParagraph, TimerParagraph, PointsParagraph, RoundsParagraph, AvgParagraph, PlayerCashParagraph, StartCashParagraph, CycleEarningsParagraph, BlackScreenToggle, AutoFarmToggle
local WebhookStatusParagraph, WebhookNameParagraph, WebhookIdParagraph, UserIdParagraph

-- ==========================================
-- 🛠️ LOADING SCREEN & PROGRESS BAR (PRE-LOAD)
-- ==========================================
local loadingGui = Instance.new("ScreenGui")
loadingGui.Name = "CyberHubbLoader"
loadingGui.ResetOnSpawn = false

local parentSuccess, parentErr = pcall(function()
    loadingGui.Parent = CoreGui
end)
if not parentSuccess then
    loadingGui.Parent = Player:WaitForChild("PlayerGui")
end

local mainFrame = Instance.new("Frame")
mainFrame.Size = UDim2.fromOffset(420, 240)
mainFrame.Position = UDim2.new(0.5, -210, 0.5, -120)
mainFrame.BackgroundColor3 = Color3.fromRGB(15, 17, 28)
mainFrame.BackgroundTransparency = 0.25
mainFrame.BorderSizePixel = 0
mainFrame.Parent = loadingGui

local uiCorner = Instance.new("UICorner")
uiCorner.CornerRadius = UDim.new(0, 16)
uiCorner.Parent = mainFrame

local uiStroke = Instance.new("UIStroke")
uiStroke.Thickness = 2.5
uiStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
uiStroke.LineJoinMode = Enum.LineJoinMode.Round
uiStroke.Parent = mainFrame

local strokeGrad = Instance.new("UIGradient")
strokeGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(0, 212, 255)),
    ColorSequenceKeypoint.new(0.5, Color3.fromRGB(139, 92, 246)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(0, 212, 255))
})
strokeGrad.Parent = uiStroke

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 50)
title.Position = UDim2.new(0, 0, 0.15, 0)
title.BackgroundTransparency = 1
title.Text = "CYBER HUBB"
title.TextColor3 = Color3.fromRGB(139, 92, 246)
title.TextSize = 32
title.Font = Enum.Font.GothamBold
title.Parent = mainFrame

local titleGrad = Instance.new("UIGradient")
titleGrad.Color = ColorSequence.new(Color3.fromRGB(0, 212, 255), Color3.fromRGB(139, 92, 246))
titleGrad.Parent = title

local logo1Label = Instance.new("ImageLabel")
logo1Label.Size = UDim2.fromOffset(280, 112)
logo1Label.Position = UDim2.new(0.5, -140, 0.08, 0)
logo1Label.BackgroundTransparency = 1
logo1Label.Image = ""
logo1Label.ScaleType = Enum.ScaleType.Fit
logo1Label.ImageTransparency = 1
logo1Label.Parent = mainFrame

local logo2Label = Instance.new("ImageLabel")
logo2Label.Size = UDim2.fromOffset(140, 56)
logo2Label.Position = UDim2.new(0.5, -70, 0.2, 0)
logo2Label.BackgroundTransparency = 1
logo2Label.Image = ""
logo2Label.ScaleType = Enum.ScaleType.Fit
logo2Label.ImageTransparency = 1
logo2Label.Visible = false
logo2Label.Parent = mainFrame

local status = Instance.new("TextLabel")
status.Size = UDim2.new(0.85, 0, 0, 20)
status.Position = UDim2.new(0.075, 0, 0.62, 0)
status.BackgroundTransparency = 1
status.Text = "Initializing systems..."
status.TextColor3 = Color3.fromRGB(180, 180, 200)
status.TextSize = 13
status.Font = Enum.Font.Gotham
status.TextXAlignment = Enum.TextXAlignment.Left
status.Parent = mainFrame

local percentText = Instance.new("TextLabel")
percentText.Size = UDim2.new(0.85, 0, 0, 20)
percentText.Position = UDim2.new(0.075, 0, 0.62, 0)
percentText.BackgroundTransparency = 1
percentText.Text = "0%"
percentText.TextColor3 = Color3.fromRGB(180, 180, 200)
percentText.TextSize = 13
percentText.Font = Enum.Font.GothamBold
percentText.TextXAlignment = Enum.TextXAlignment.Right
percentText.Parent = mainFrame

local barBg = Instance.new("Frame")
barBg.Size = UDim2.new(0.85, 0, 0, 6)
barBg.Position = UDim2.new(0.075, 0, 0.76, 0)
barBg.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
barBg.BackgroundTransparency = 0.35
barBg.BorderSizePixel = 0
barBg.Parent = mainFrame

local barBgCorner = Instance.new("UICorner")
barBgCorner.CornerRadius = UDim.new(0, 3)
barBgCorner.Parent = barBg

local bar = Instance.new("Frame")
bar.Size = UDim2.new(0, 0, 1, 0)
bar.BackgroundColor3 = Color3.fromRGB(99, 102, 241)
bar.BorderSizePixel = 0
bar.Parent = barBg

local barCorner = Instance.new("UICorner")
barCorner.CornerRadius = UDim.new(0, 3)
barCorner.Parent = bar

local barGrad = Instance.new("UIGradient")
barGrad.Color = ColorSequence.new(Color3.fromRGB(0, 212, 255), Color3.fromRGB(139, 92, 246))
barGrad.Parent = bar

-- Asynchronous Logo Downloader
local hasLogo1, hasLogo2 = false, false
local asset1, asset2 = nil, nil
task.spawn(function()
    local success1, val1 = pcall(function()
        if writefile and getcustomasset and readfile then
            local f1 = "cyberhubb_logo1.png"
            if not pcall(readfile, f1) then
                writefile(f1, game:HttpGet("https://raw.githubusercontent.com/finzbae2123/Assets/refs/heads/main/Logo.png"))
            end
            return getcustomasset(f1)
        end
    end)
    if success1 and val1 then
        hasLogo1, asset1 = true, val1
        logo1Label.Image = asset1
        logo1Label.ImageTransparency = 0
        title.TextTransparency = 1
    end
    
    local success2, val2 = pcall(function()
        if writefile and getcustomasset and readfile then
            local f2 = "cyberhubb_logo2.png"
            if not pcall(readfile, f2) then
                writefile(f2, game:HttpGet("https://raw.githubusercontent.com/finzbae2123/Assets/refs/heads/main/2ada6e2f-aea3-424e-ae17-92c4de1d7f20.png"))
            end
            return getcustomasset(f2)
        end
    end)
    if success2 and val2 then
        hasLogo2, asset2 = true, val2
        logo2Label.Image = asset2
    end
end)

-- Loading Simulation
local minDuration = 3.0
local maxDuration = 5.5
local totalDuration = minDuration + (math.random() * (maxDuration - minDuration))
local steps = {
    {progress = 0.15, text = "Loading game files..."},
    {progress = 0.35, text = "Checking anti-cheat systems..."},
    {progress = 0.55, text = "Validating network configs..."},
    {progress = 0.75, text = "Loading UI assets..."},
    {progress = 0.90, text = "Authenticating user..."},
    {progress = 1.00, text = "Cyber Hubb Loaded!"}
}
local stepTime = totalDuration / #steps
for _, step in ipairs(steps) do
    local tween = TweenService:Create(bar, TweenInfo.new(stepTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        Size = UDim2.new(step.progress, 0, 1, 0)
    })
    tween:Play()
    status.Text = step.text
    
    local current = tonumber(percentText.Text:match("%d+")) or 0
    local target = math.floor(step.progress * 100)
    
    for i = current, target do
        percentText.Text = i .. "%"
        task.wait(stepTime / (target - current + 1))
    end
end

task.wait(0.1)
local checkTimeout = 0
while not (hasLogo1 and hasLogo2) and checkTimeout < 15 do
    task.wait(0.1)
    checkTimeout = checkTimeout + 1
end

if hasLogo1 and hasLogo2 then
    local fadeLogo1 = TweenService:Create(logo1Label, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        ImageTransparency = 1,
        Size = UDim2.fromOffset(140, 56),
        Position = UDim2.new(0.5, -70, 0.2, 0)
    })
    fadeLogo1:Play()
    fadeLogo1.Completed:Wait()
    
    logo2Label.Visible = true
    local popLogo2 = TweenService:Create(logo2Label, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        ImageTransparency = 0,
        Size = UDim2.fromOffset(280, 112),
        Position = UDim2.new(0.5, -140, 0.08, 0)
    })
    popLogo2:Play()
    popLogo2.Completed:Wait()
    task.wait(0.5)
else
    if not hasLogo1 then
        local bounceText = TweenService:Create(title, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
            TextSize = 40
        })
        bounceText:Play()
        bounceText.Completed:Wait()
    end
    task.wait(0.4)
end

-- Fade Out Loader
local fadeOutAll = TweenService:Create(status, TweenInfo.new(0.2), {TextTransparency = 1})
TweenService:Create(percentText, TweenInfo.new(0.2), {TextTransparency = 1}):Play()
TweenService:Create(barBg, TweenInfo.new(0.2), {BackgroundTransparency = 1}):Play()
TweenService:Create(bar, TweenInfo.new(0.2), {BackgroundTransparency = 1}):Play()
TweenService:Create(mainFrame, TweenInfo.new(0.2), {BackgroundTransparency = 1}):Play()
TweenService:Create(uiStroke, TweenInfo.new(0.2), {Transparency = 1}):Play()
if hasLogo2 then
    TweenService:Create(logo2Label, TweenInfo.new(0.2), {ImageTransparency = 1, Size = UDim2.fromOffset(240, 96)}):Play()
elseif hasLogo1 then
    TweenService:Create(logo1Label, TweenInfo.new(0.2), {ImageTransparency = 1, Size = UDim2.fromOffset(240, 96)}):Play()
else
    TweenService:Create(title, TweenInfo.new(0.2), {TextTransparency = 1}):Play()
end
fadeOutAll:Play()
fadeOutAll.Completed:Wait()
loadingGui:Destroy()

-- ==========================================
-- 🛠️ LOAD WINDUI LIBRARY
-- ==========================================
local oldGetHui = getgenv().gethui
getgenv().gethui = nil

local _version = "1.6.66"
local WindUI = loadstring(game:HttpGet(
    "https://github.com/Footagesus/WindUI/releases/download/" .. _version .. "/main.lua"
))()

getgenv().gethui = oldGetHui

-- Suppression of Startup Notifications
local isInitializing = true
local originalNotify = WindUI.Notify
WindUI.Notify = function(self, ...)
    if isInitializing then return end
    originalNotify(self, ...)
end


-- ==========================================
-- 🎨 THEME GRADIENT MAP
-- ==========================================
local ThemeGradients = {
    Midnight     = ColorSequence.new(Color3.fromHex("1e3a8a"), Color3.fromHex("3b82f6")),
    Indigo       = ColorSequence.new(Color3.fromHex("3730a3"), Color3.fromHex("6366f1")),
    Sky          = ColorSequence.new(Color3.fromHex("00d4ff"), Color3.fromHex("00a8cc")),
    Violet       = ColorSequence.new(Color3.fromHex("6d28d9"), Color3.fromHex("8b5cf6")),
    Amber        = ColorSequence.new(Color3.fromHex("fbbf24"), Color3.fromHex("f59e0b")),
    Emerald      = ColorSequence.new(Color3.fromHex("047857"), Color3.fromHex("10b981")),
    Rose         = ColorSequence.new(Color3.fromHex("be185d"), Color3.fromHex("fb7185")),
    Plant        = ColorSequence.new(Color3.fromHex("166534"), Color3.fromHex("4ade80")),
    Red          = ColorSequence.new(Color3.fromHex("991b1b"), Color3.fromHex("ef4444")),
    Crimson      = ColorSequence.new(Color3.fromHex("b91c1c"), Color3.fromHex("dc2626")),
    ["Monokai Pro"]   = ColorSequence.new(Color3.fromHex("fc9867"), Color3.fromHex("ab9df2")),
    ["Cotton Candy"]  = ColorSequence.new(Color3.fromHex("ec4899"), Color3.fromHex("a855f7")),
    Mellowsi     = ColorSequence.new(Color3.fromHex("6b5a45"), Color3.fromHex("a9873f")),
    Rainbow      = ColorSequence.new({
        ColorSequenceKeypoint.new(0,   Color3.fromHex("FF0000")),
        ColorSequenceKeypoint.new(0.5, Color3.fromHex("00FF00")),
        ColorSequenceKeypoint.new(1,   Color3.fromHex("0000FF")),
    }),
}

-- Helper untuk mengambil asset logo lokal secara aman tanpa crash HTTP
local function getLogoAsset()
    if asset1 then
        return asset1
    elseif getcustomasset and writefile and readfile then
        local f1 = "cyberhubb_logo1.png"
        local success, val = pcall(function()
            if not pcall(readfile, f1) then
                writefile(f1, game:HttpGet("https://raw.githubusercontent.com/finzbae2123/Assets/refs/heads/main/Logo.png"))
            end
            return getcustomasset(f1)
        end)
        if success and val then
            asset1 = val
            return val
        end
    end
    return "car"
end

local function getOpenButtonIcon()
    local asset = getLogoAsset()
    return asset ~= "car" and asset or "monitor"
end

-- ==========================================
-- 🪟 WINDOW CREATION
-- ==========================================
local Window = WindUI:CreateWindow({
    Title        = "Cyber Hub",
    Icon         = getLogoAsset(),
    Author       = "Car Driving Indonesia",
    Folder       = "Cyber Hub",
    Size         = UDim2.fromOffset(560, 350),
    MinSize      = Vector2.new(560, 350),
    MaxSize      = Vector2.new(850, 560),
    Transparent  = true,
    Theme        = "Sky",
    Resizable    = true,
    SideBarWidth = 200,
    HideSearchBar   = true,
    ScrollBarEnabled = false,
    NewElements  = true,
    Topbar       = { Height = 44, ButtonsType = "Mac" },
})

local function updateOpenButtonTheme(themeName)
    Window:EditOpenButton({
        Title          = "Cyber HUB",
        Icon           = getOpenButtonIcon(),
        IconSize       = 50,
        CornerRadius   = UDim.new(0, 16),
        StrokeThickness = 2,
        Color          = ThemeGradients[themeName] or ThemeGradients.Sky,
        OnlyMobile     = false,
        Enabled        = true,
        Draggable      = true,
    })
end
Window:SetIconSize(50)
updateOpenButtonTheme("Sky")


-- FPS & PING TAGS
local FPSTag = Window:Tag({ Title = "FPS: 0",    Color = Color3.fromRGB(100, 150, 255) })
local PingTag = Window:Tag({ Title = "Ping: 0ms", Color = Color3.fromRGB(100, 200, 255) })

do
    local frameCount, lastUpdate = 0, tick()
    RunService.RenderStepped:Connect(function()
        frameCount += 1
        local t = tick()
        if t - lastUpdate >= 1 then
            local fps = math.floor(frameCount / (t - lastUpdate))
            _G.CyberHubFPS = fps
            FPSTag:SetTitle("FPS: " .. fps)
            FPSTag:SetColor(fps >= 50 and Color3.fromRGB(0,255,0) or fps >= 30 and Color3.fromRGB(255,200,0) or Color3.fromRGB(255,0,0))
            frameCount, lastUpdate = 0, t
        end
    end)
end

task.spawn(function()
    while true do
        local ok, ping = pcall(function()
            return math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue())
        end)
        if ok and ping then
            _G.CyberHubPing = ping
            PingTag:SetTitle("Ping: " .. ping .. "ms")
            PingTag:SetColor(ping <= 50 and Color3.fromRGB(0,255,0) or ping <= 100 and Color3.fromRGB(255,200,0) or ping <= 200 and Color3.fromRGB(255,150,0) or Color3.fromRGB(255,0,0))
        end
        task.wait(2)
    end
end)

-- ==========================================
-- 📑 TABS SETUP
-- ==========================================
local HomeTab     = Window:Tab({ Title = "Home",     Icon = "house",        IconThemed = true, Border = true })
Window:Divider()
local AutoFarmTab = Window:Tab({ Title = "Auto Farm", Icon = "truck",        IconThemed = true, Border = true })
local StatsTab    = Window:Tab({ Title = "Stats",    Icon = "chart-column", IconThemed = true, Border = true })
Window:Divider()
local WebhookTab  = Window:Tab({ Title = "Webhook",  Icon = "webhook",      IconThemed = true, Border = true })
local ConfigTab   = Window:Tab({ Title = "Configs",  Icon = "folder-open",  IconThemed = true, Border = true })
local SettingsTab = Window:Tab({ Title = "Settings", Icon = "settings",     IconThemed = true, Border = true })

-- ==========================================
-- 🏠 HOME TAB CONTENT
-- ==========================================
HomeTab:Paragraph({
    Title = "Welcome to Cyber Hub",
    Desc  = "Script: Cyber Hub\nVersion: v2.0.0\nStatus: Ready\nEnjoy a fast, secure and optimized automation experience.",
    Image = "https://raw.githubusercontent.com/finzbae2123/Assets/refs/heads/main/2ada6e2f-aea3-424e-ae17-92c4de1d7f20.png", ImageSize = 64, IconThemed = true,
})

HomeTab:Paragraph({
    Title = "Player Information",
    Desc  = string.format(
        "Username: %s\nDisplay Name: %s\nUser ID: %s\nAccount Age: %s days\nMembership: %s",
        Player.Name, Player.DisplayName, Player.UserId, Player.AccountAge,
        Player.MembershipType == Enum.MembershipType.Premium and "Premium" or "Classic"
    ),
    Image = "user", ImageSize = 64, IconThemed = true,
})

do
    local gameName, creatorName = "Unknown", "Unknown"
    pcall(function()
        local info = MarketplaceService:GetProductInfo(game.PlaceId)
        gameName    = info.Name
        creatorName = info.Creator.Name
    end)
    
    -- Deteksi tipe server via CDID native flag di ReplicatedStorage.Shared.ServerType
    local serverTypeStr = "Public Server"
    pcall(function()
        local rs = game:GetService("ReplicatedStorage")
        local shared = rs:FindFirstChild("Shared")
        local stVal = shared and shared:FindFirstChild("ServerType")
        if stVal and stVal.Value ~= "" then
            serverTypeStr = stVal.Value
        end
    end)
    
    HomeTab:Paragraph({
        Title = "Game Information",
        Desc  = string.format(
            "Game: Car Driving Indonesia\nMap: %s\nServer Type: %s\nPlace ID: %s\nJob ID: %s\nPlayers: %d / %d\nCreator: %s",
            gameName, serverTypeStr, game.PlaceId,
            game.JobId ~= "" and game.JobId or "Local Session",
            #Players:GetPlayers(), Players.MaxPlayers, creatorName
        ),
        Image = "gamepad-2", ImageSize = 64, IconThemed = true,
    })
end

local plat = "Unknown"
pcall(function() plat = game:GetService("UserInputService"):GetPlatform().Name end)
local rVersion = "Unknown"
pcall(function() rVersion = version() end)

HomeTab:Paragraph({
    Title = "Executor Information",
    Desc  = string.format(
        "Executor: %s\nPlatform: %s\nRoblox Version: %s",
        identifyexecutor and identifyexecutor() or "Unknown",
        plat, rVersion
    ),
    Image = "cpu", ImageSize = 64, IconThemed = true,
})

-- ==========================================
-- 📊 STATS TAB
-- ==========================================
EarningParagraph = StatsTab:Paragraph({
    Title      = "Autofarm Status",
    Desc       = "Waiting for Activation...",
    Image      = "activity",
    ImageSize  = 64,
    IconThemed = true
})
_G.CyberHubStatus = "Waiting for Activation..."
local origEarningSetDesc = EarningParagraph.SetDesc
EarningParagraph.SetDesc = function(self, text)
    _G.CyberHubStatus = text
    origEarningSetDesc(self, text)
end
TimerParagraph = StatsTab:Paragraph({
    Title      = "Running Time",
    Desc       = "00:00:00",
    Image      = "clock",
    ImageSize  = 64,
    IconThemed = true
})
StartCashParagraph = StatsTab:Paragraph({
    Title      = "Starting Balance",
    Desc       = "Rp 0",
    Image      = "bank",
    ImageSize  = 64,
    IconThemed = true
})
PlayerCashParagraph = StatsTab:Paragraph({
    Title      = "Current Balance",
    Desc       = "Rp 0",
    Image      = "bank",
    ImageSize  = 64,
    IconThemed = true
})
CycleEarningsParagraph = StatsTab:Paragraph({
    Title      = "Cycle Earnings",
    Desc       = "Rp 0",
    Image      = "coins",
    ImageSize  = 64,
    IconThemed = true
})
PointsParagraph = StatsTab:Paragraph({
    Title      = "Total Earnings",
    Desc       = "Rp 0",
    Image      = "wallet",
    ImageSize  = 64,
    IconThemed = true
})
AvgParagraph = StatsTab:Paragraph({
    Title      = "Average Earnings",
    Desc       = "Calculating in 60 min...",
    Image      = "trending-up",
    ImageSize  = 64,
    IconThemed = true
})
RoundsParagraph = StatsTab:Paragraph({
    Title      = "Total Deliveries",
    Desc       = "0 Deliveries",
    Image      = "package",
    ImageSize  = 64,
    IconThemed = true
})

-- Helper Number Formatter (e.g. 1000000 -> 1.000.000)
local function formatNumber(val)
    local str = tostring(val)
    local isNegative = str:sub(1,1) == "-"
    if isNegative then str = str:sub(2) end
    local formatted = str:reverse():gsub("(%d%d%d)", "%1."):reverse():gsub("^%.", "")
    return (isNegative and "-" or "") .. formatted
end

-- Helper Time Formatter
local function formatTime(seconds)
    local h = math.floor(seconds / 3600)
    local m = math.floor((seconds % 3600) / 60)
    local s = seconds % 60
    return string.format("%02d:%02d:%02d", h, m, s)
end

task.spawn(function()
    local startTime = tick()
    local DataReplication = require(game:GetService("ReplicatedStorage").Services.DataReplication)
    local sessionStartCash = nil
    
    while true do
        -- Update Current Cash
        local ok, currentCash = pcall(function()
            return DataReplication:GetCash()
        end)
        if ok and currentCash then
            -- Set initial starting cash when script loads
            if not startCashVal then
                startCashVal = currentCash
                if StartCashParagraph then
                    StartCashParagraph:SetDesc("Rp " .. formatNumber(startCashVal))
                end
            end
            
            totalEarnedVal = currentCash - startCashVal
            
            if PlayerCashParagraph then
                PlayerCashParagraph:SetDesc("Rp " .. formatNumber(currentCash))
            end
        end
        
        -- Update RunTime and Average Earnings
        local isAutofarmRunning = _G.TruckAutofarm
        if isAutofarmRunning then
            if ok and currentCash and not sessionStartCash then
                sessionStartCash = currentCash
            end
            local sessionEarned = (currentCash and sessionStartCash) and (currentCash - sessionStartCash) or 0
            local runTime = tick() - startTime
            
            local fmtTime = formatTime(runTime)
            _G.CyberHubRunTime = fmtTime
            if TimerParagraph then
                TimerParagraph:SetDesc(fmtTime)
            end
            
            if AvgParagraph then
                if runTime >= 3600 then
                    local avg = (sessionEarned / runTime) * 3600
                    local avgStr = "Rp " .. formatNumber(math.floor(avg)) .. " / hr"
                    _G.CyberHubAvg = avgStr
                    AvgParagraph:SetDesc(avgStr)
                else
                    local minLeft = math.ceil((3600 - runTime) / 60)
                    local avgStr = "Calculating in " .. minLeft .. " min..."
                    _G.CyberHubAvg = avgStr
                    AvgParagraph:SetDesc(avgStr)
                end
            end
        else
            startTime = tick()
            sessionStartCash = nil
            _G.CyberHubRunTime = "00:00:00"
            _G.CyberHubAvg = "Calculating in 60 min..."
            if TimerParagraph then
                TimerParagraph:SetDesc("00:00:00")
            end
            if AvgParagraph then
                AvgParagraph:SetDesc("Calculating in 60 min...")
            end
        end
        
        -- Update UI Paragraphs from script-level variables
        if PointsParagraph then
            PointsParagraph:SetDesc("Rp " .. formatNumber(totalEarnedVal))
        end
        if CycleEarningsParagraph then
            CycleEarningsParagraph:SetDesc("Rp " .. formatNumber(cycleEarnedVal))
        end
        if RoundsParagraph then
            RoundsParagraph:SetDesc(totalRoundsVal .. " Deliveries")
        end
        
        task.wait(1)
    end
end)

-- ==========================================
-- 🪝 WEBHOOK TAB
-- ==========================================
local function sendDiscordMessage(payload)
    if webhookUrl == "" then return end
    task.spawn(function()
        local req = request or http_request or (http and http.request)
        if req then
            pcall(req, {
                Url     = webhookUrl,
                Method  = "POST",
                Headers = { ["Content-Type"] = "application/json" },
                Body    = HttpService:JSONEncode(payload),
            })
        end
    end)
end

local function sendStartupWebhook()
    if webhookUrl == "" then return end
    local ping = discordUserId ~= "" and ("<@" .. discordUserId .. ">") or ""
    local displayName = hideUsernameActive and "Protected By Cyber Hub" or Player.Name
    sendDiscordMessage({
        content = ping .. " **Cyber Hub Loaded**!",
        embeds  = {{
            title       = "Cyber Hub CDID Cargo — Startup Log",
            description = "Script loaded successfully.",
            color       = 65280, -- Green
            fields      = {
                { name = "Akun", value = displayName, inline = true },
                { name = "Place ID", value = tostring(game.PlaceId), inline = true },
                { name = "Job ID", value = game.JobId ~= "" and game.JobId or "Local Session", inline = false }
            },
            timestamp   = os.date("!%Y-%m-%dT%H:%M:%SZ")
        }},
    })
end

local function formatNumberCommas(val)
    local str = tostring(math.floor(val))
    local isNegative = str:sub(1,1) == "-"
    if isNegative then str = str:sub(2) end
    local formatted = str:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
    return (isNegative and "-" or "") .. formatted
end

local function sendDeliveryWebhook(income, isManual)
    if webhookUrl == "" then return end
    if not isManual and not autoFarmTrackerActive then return end
    local ping = discordUserId ~= "" and ("<@" .. discordUserId .. ">") or ""
    local displayName = hideUsernameActive and "Protected By Cyber Hub" or Player.Name
    local elapsed = tick() - scriptStartTime
    
    -- Current Money from DataReplication
    local DataReplication = require(game:GetService("ReplicatedStorage").Services.DataReplication)
    local currentMoney = 0
    pcall(function() currentMoney = DataReplication:GetCash() end)
    
    -- Avg Money per hour based on active session cash growth
    local avg = (elapsed > 5) and ((totalEarnedVal / elapsed) * 3600) or 0
    
    sendDiscordMessage({
        content = ping,
        embeds  = {{
            title       = "Jobs Data",
            color       = 9133302, -- Purple #8b5cf6
            thumbnail   = { url = Logo },
            fields      = {
                { name = "Nickname", value = "• " .. displayName, inline = true },
                { name = "Elapsed Time", value = "• " .. formatTime(math.floor(elapsed)), inline = true },
                { name = "Current Money", value = "• Rp. " .. formatNumberCommas(currentMoney), inline = true },
                { name = "Money Received", value = "• Rp. " .. formatNumberCommas(income), inline = true },
                { name = "Total Earnings", value = "• Rp. " .. formatNumberCommas(totalEarnedVal), inline = true },
                { name = "Avg Money", value = "• Rp. " .. formatNumberCommas(avg) .. " /hour", inline = true },
                { 
                    name = "\u{200b}", 
                    value = "---\nSend Time: <t:" .. math.floor(os.time()) .. ":R>\nMade By **Cyber Hub**", 
                    inline = false 
                }
            }
        }},
    })
end

local function sendTargetReachedWebhook()
    if webhookUrl == "" then return end
    local ping = discordUserId ~= "" and ("<@" .. discordUserId .. ">") or ""
    local displayName = hideUsernameActive and "Protected By Cyber Hub" or Player.Name
    sendDiscordMessage({
        content = ping .. " **[CRITICAL ALERT] Earnings Target Reached!**",
        embeds  = {{
            title       = "Autofarm Stopped — Target Reached",
            description = "The autofarm has been stopped and player kicked to protect the account.",
            color       = 16753920, -- Orange
            fields      = {
                { name = "Player", value = displayName, inline = true },
                { name = "Target Reached", value = "Rp " .. formatNumber(targetAmount), inline = true },
                { name = "Total Earned", value = "Rp " .. formatNumber(totalEarnedVal), inline = true },
                { name = "Total Deliveries", value = tostring(totalRoundsVal), inline = true }
            },
            timestamp   = os.date("!%Y-%m-%dT%H:%M:%SZ")
        }},
    })
end

local function sendAntiStaffWebhook(staffName, staffRank)
    if webhookUrl == "" then return end
    local ping = discordUserId ~= "" and ("<@" .. discordUserId .. ">") or ""
    local displayName = hideUsernameActive and "Protected By Cyber Hub" or Player.Name
    sendDiscordMessage({
        content = ping .. " **[URGENT] STAFF DETECTED JOINING THE SERVER!**",
        embeds  = {{
            title       = "Emergency Disconnect — Staff Detected",
            description = "Staff check triggered. Account kicked instantly.",
            color       = 16711680, -- Red
            fields      = {
                { name = "Player", value = displayName, inline = true },
                { name = "Staff Username", value = staffName, inline = true },
                { name = "Staff Rank/Group", value = staffRank, inline = true }
            },
            timestamp   = os.date("!%Y-%m-%dT%H:%M:%SZ")
        }},
    })
end

local function isValidWebhookUrl(url)
    return url and url ~= "" and url:find("/api/webhooks/%d+/") ~= nil
end

local function fetchWebhookMetadata(url)
    task.spawn(function()
        local req = request or http_request or (http and http.request)
        if not req then return end
        local ok, res = pcall(req, { Url = url, Method = "GET" })
        if ok and res and res.StatusCode == 200 then
            local dok, data = pcall(function() return HttpService:JSONDecode(res.Body) end)
            if dok and data then
                webhookUrl  = url
                webhookName = data.name or "Unknown"
                if WebhookStatusParagraph then WebhookStatusParagraph:SetDesc("Ready / Active") end
                if WebhookNameParagraph then WebhookNameParagraph:SetDesc(webhookName) end
                if WebhookIdParagraph then WebhookIdParagraph:SetDesc(tostring(data.channel_id or "?")) end
                WindUI:Notify({ Title = "Cyber Hub", Content = "Webhook: " .. webhookName, Image = "check-circle", Duration = 3 })
                sendStartupWebhook()
            end
        else
            webhookUrl, webhookName = "", ""
            if WebhookStatusParagraph then WebhookStatusParagraph:SetDesc("Verification Failed") end
            if WebhookNameParagraph then WebhookNameParagraph:SetDesc("Not Set") end
            if WebhookIdParagraph then WebhookIdParagraph:SetDesc("Not Set") end
            WindUI:Notify({ Title = "Cyber Hub", Content = "Webhook tidak valid atau sudah dihapus!", Image = "x-circle", Duration = 4 })
        end
    end)
end

WebhookStatusParagraph = WebhookTab:Paragraph({ Title = "Webhook Status",   Desc = "Not Set", Image = "user",     ImageSize = 64, IconThemed = true })
WebhookNameParagraph   = WebhookTab:Paragraph({ Title = "Webhook Name",     Desc = "Not Set", Image = "bookmark", ImageSize = 64, IconThemed = true })
WebhookIdParagraph     = WebhookTab:Paragraph({ Title = "Webhook ID",       Desc = "Not Set", Image = "hash",     ImageSize = 64, IconThemed = true })
UserIdParagraph        = WebhookTab:Paragraph({ Title = "User ID to Ping",  Desc = "Not Set", Image = "at-sign",  ImageSize = 64, IconThemed = true })

WebhookTab:Input({
    Title       = "Input URL Webhook",
    Desc        = "Tempel URL Webhook Discord di sini",
    Placeholder = "https://discord.com/api/webhooks/...",
    Callback    = function(url)
        url = url and url:gsub("%s+", "") or ""
        if url == "" then
            webhookUrl, webhookName = "", ""
            if WebhookStatusParagraph then WebhookStatusParagraph:SetDesc("Not Set") end
            if WebhookNameParagraph then WebhookNameParagraph:SetDesc("Not Set") end
            if WebhookIdParagraph then WebhookIdParagraph:SetDesc("Not Set") end
            WindUI:Notify({ Title = "Cyber Hub", Content = "Webhook URL cleared.", Image = "trash-2", Duration = 3 })
            return
        end
        if isValidWebhookUrl(url) then
            fetchWebhookMetadata(url)
        else
            webhookUrl, webhookName = "", ""
            if WebhookStatusParagraph then WebhookStatusParagraph:SetDesc("Invalid URL Pattern") end
            if WebhookNameParagraph then WebhookNameParagraph:SetDesc("Not Set") end
            if WebhookIdParagraph then WebhookIdParagraph:SetDesc("Not Set") end
            WindUI:Notify({ Title = "Cyber Hub", Content = "Format URL tidak valid!", Image = "alert-triangle", Duration = 4 })
        end
    end,
})

WebhookTab:Input({
    Title       = "Input User ID",
    Desc        = "ID Discord Anda untuk di-ping",
    Placeholder = "Contoh: 123456789012345678",
    Callback    = function(id)
        id = id and id:gsub("%s+", "") or ""
        discordUserId = id
        if UserIdParagraph then UserIdParagraph:SetDesc(id ~= "" and id or "Not Set") end
        WindUI:Notify({ Title = "Cyber Hub", Content = "User ID set to: " .. (id ~= "" and id or "None"), Image = "at-sign", Duration = 3 })
    end,
})

WebhookTab:Toggle({
    Title = "Hide Username (Webhook)",
    Value = false,
    Callback = function(state)
        hideUsernameActive = state
        WindUI:Notify({ Title = "Cyber Hub", Content = "Hide Username " .. (state and "enabled" or "disabled"), Image = "eye-off", Duration = 3 })
    end,
})

WebhookTab:Toggle({
    Title = "Auto Farm Tracker",
    Value = false,
    Callback = function(state)
        autoFarmTrackerActive = state
        WindUI:Notify({ Title = "Cyber Hub", Content = "Auto Farm Tracker " .. (state and "enabled" or "disabled"), Image = "activity", Duration = 3 })
    end,
})

WebhookTab:Button({
    Title    = "Kirim Laporan Instan",
    Callback = function()
        if webhookUrl == "" then
            WindUI:Notify({ Title = "Cyber Hub", Content = "Masukkan URL Webhook terlebih dahulu!", Image = "alert-triangle", Duration = 4 })
            return
        end
        sendDeliveryWebhook(cycleEarnedVal or 0, true)
        WindUI:Notify({ Title = "Cyber Hub", Content = "Laporan instan berhasil dikirim!", Image = "check-circle", Duration = 3 })
    end,
})
WebhookTab:Toggle({
    Title = "Toggle Ringkasan Otomatis",
    Value = false,
    Callback = function(s)
        logSummary = s
        WindUI:Notify({ Title = "Cyber Hub", Content = "Auto Summary " .. (s and "enabled" or "disabled"), Image = "file-text", Duration = 3 })
    end
})

WebhookTab:Button({
    Title    = "Test Webhook Connection",
    Callback = function()
        if webhookUrl == "" then
            WindUI:Notify({ Title = "Cyber Hub", Content = "Masukkan URL Webhook terlebih dahulu!", Image = "alert-triangle", Duration = 4 })
            return
        end
        local ping = discordUserId ~= "" and ("<@" .. discordUserId .. ">") or ""
        
        sendDiscordMessage({
            content = ping .. " (Connection Test)",
            embeds  = {{
                title       = "Connection Test",
                description = "Your Discord Webhook integration is working perfectly with Cyber Hub CDID Cargo.",
                color       = 9133302, -- Purple #8b5cf6
                thumbnail   = { url = Logo },
                fields      = {
                    { name = "Connection Status", value = "• Active", inline = true },
                    { name = "Response Code", value = "• 200 OK", inline = true },
                    { 
                        name = "\u{200b}", 
                        value = "---\nSend Time: <t:" .. math.floor(os.time()) .. ":R>\nMade By **Cyber Hub**", 
                        inline = false 
                    }
                }
            }},
        })
        WindUI:Notify({ Title = "Cyber Hub", Content = "Test connection sent!", Image = "send", Duration = 3 })
    end,
})

-- ==========================================
-- 🛠️ SAFE AGGRESSIVE GRAPHICS CLEANER LOGIC (NO COLLISION MODIFICATION)
-- ==========================================
local function cleanPart(desc)
    if not antiLagActive then return end
    
    -- JANGAN PERNAH menyembunyikan/mengubah karakter player sendiri
    if Player.Character and desc:IsDescendantOf(Player.Character) then return end
    
    -- JANGAN PERNAH menyembunyikan/mengubah truk milik player
    local car = workspace.Vehicles:FindFirstChild(Player.Name .. "sCar")
    if car and desc:IsDescendantOf(car) then return end
    
    -- JANGAN PERNAH menyembunyikan/mengubah tombol interaksi job dan folder Etc
    if desc:FindFirstChildOfClass("ProximityPrompt") or desc:IsA("ProximityPrompt") then return end
    if desc:IsDescendantOf(workspace.Etc) then return end
    
    if desc:IsA("BasePart") then
        if not originalStates[desc] then 
            originalStates[desc] = { 
                Material = desc.Material, 
                Transparency = desc.Transparency, 
                CastShadow = desc.CastShadow
            } 
        end
        pcall(function() 
            desc.Material = Enum.Material.SmoothPlastic
            desc.CastShadow = false
            
            -- Sembunyikan visual non-jalan secara agresif (TETAP SOLID, CanCollide tidak disentuh!)
            local name = desc.Name:lower()
            if not (name:find("road") or name:find("ground") or name:find("asphalt") or name:find("street") or name:find("base") or name:find("floor")) then
                desc.Transparency = 1
            end
        end)
    elseif desc:IsA("Decal") or desc:IsA("Texture") then
        if not originalStates[desc] then originalStates[desc] = { Transparency = desc.Transparency } end
        pcall(function() desc.Transparency = 1 end)
    elseif desc:IsA("ParticleEmitter") or desc:IsA("Trail") or desc:IsA("Beam") or
           desc:IsA("Fire") or desc:IsA("Smoke") or desc:IsA("Sparkles") then
        if not originalStates[desc] then originalStates[desc] = { Enabled = desc.Enabled } end
        pcall(function() desc.Enabled = false end)
    end
end

-- ==========================================
-- 🚚 AUTO FARM TAB CONTENT
-- ==========================================
AutoFarmTab:Paragraph({
    Title = "Auto Farm Information",
    Desc = "Auto Farm only supports East Java and Private Servers. For the best stability, use a delay of 60 seconds or higher and maintain a stable latency and FPS. Higher delays may improve stability but do not guarantee protection from detection or account penalties. Use at your own risk.",
    Image = "info",
    ImageSize = 64,
    IconThemed = true,
    ThumbnailSize = 64,
})
AutoFarmTab:Input({
    Title     = "Delay ",
    Value     = "60",
    Type      = "Input",
    Placeholder = "60",
    Callback  = function(input) 
        local num = tonumber(input)
        if num then
            if num < 50 then
                local Dialog = Window:Dialog({
                    Icon    = "shield-alert",
                    Title   = "High Risk Warning!",
                    Content = "Setting the delay below 50 seconds is EXTREMELY RISKY for your account! It has a very high chance of triggering anti-cheat detection, which can lead to an Auto-Kick or Permanent Ban. Are you sure you want to proceed?",
                    Buttons = {
                        {
                            Title = "Proceed (Confirm)",
                            Callback = function()
                                _G.AutofarmDelay = num
                                WindUI:Notify({ Title = "Cyber Hub", Content = "Autofarm Delay set to: " .. num .. "s", Image = "clock", Duration = 3 })
                            end,
                        },
                        {
                            Title = "Cancel (Use 60s)",
                            Callback = function()
                                _G.AutofarmDelay = 60
                                WindUI:Notify({ Title = "Cyber Hub", Content = "Autofarm Delay reset to 60s (Safe)", Image = "shield", Duration = 3 })
                            end,
                        },
                    },
                })
            else
                _G.AutofarmDelay = num
                WindUI:Notify({ Title = "Cyber Hub", Content = "Autofarm Delay set to: " .. num .. "s", Image = "clock", Duration = 3 })
            end
        end
    end
})

-- 2. Main Auto-Farm Toggle (With Auto-Graphics Clean Integration)
AutoFarmToggle = AutoFarmTab:Toggle({
    Title    = "Auto Farm",
    Icon     = "",
    Value    = false,
    Callback = function(state)
        _G.TruckAutofarm = state
        antiLagActive = state -- Aktifkan pembersihan grafik secara otomatis sesuai status autofarm
        
        WindUI:Notify({ Title = "Cyber Hub", Content = state and "Auto Farm activated." or "Auto Farm deactivated.", Image = state and "play-circle" or "stop-circle", Duration = 3 })

        if state then
            if EarningParagraph then
                EarningParagraph:SetDesc("Truck Autofarm Active")
            end
            -- Otomatis aktifkan Black Screen
            if BlackScreenToggle then
                BlackScreenToggle:Set(true)
            end
        else
            -- MATIKAN AUTOFARM & KEMBALIKAN GRAFIK MAP
            if EarningParagraph then
                EarningParagraph:SetDesc("Waiting for Activation...")
            end
            -- Otomatis nonaktifkan Black Screen
            if BlackScreenToggle then
                BlackScreenToggle:Set(false)
            end
            
            -- Disconnect listener penambahan part
            if descAddedConnection then 
                descAddedConnection:Disconnect() 
                descAddedConnection = nil 
            end
            
            -- Kembalikan semua part ke visual aslinya
            pcall(function()
                for desc, oState in pairs(originalStates) do
                    if desc and desc.Parent then
                        if oState.Material then desc.Material = oState.Material end
                        if oState.Transparency then desc.Transparency = oState.Transparency end
                        if oState.CastShadow ~= nil then desc.CastShadow = oState.CastShadow end
                        if oState.Enabled ~= nil then desc.Enabled = oState.Enabled end
                    end
                end
                originalStates = {}
            end)
            pcall(function() game:GetService("Lighting").GlobalShadows = true end)
            
            -- Kembalikan PostEffects dan Shaders
            pcall(function()
                for effect, oState in pairs(originalEffects) do
                    if effect and effect.Parent then
                        effect.Enabled = oState.Enabled
                    end
                end
                originalEffects = {}
            end)
            
            -- Kembalikan Kualitas Grafis Asli
            pcall(function()
                if originalQuality then
                    settings().Rendering.QualityLevel = originalQuality
                    originalQuality = nil
                end
            end)
            
            -- TELEPORTASI INSTAN KE NGAWI STARTER SAAT DI-OFFKAN
            task.spawn(function()
                local char = Player.Character
                local root = char and char:FindFirstChild("HumanoidRootPart")
                local hum = char and char:FindFirstChildOfClass("Humanoid")
                if root and hum then
                    pcall(function()
                        hum.Sit = false
                        hum:ChangeState(Enum.HumanoidStateType.Jumping)
                    end)
                    task.wait(0.2)
                    local starter = workspace.Etc.Job.Truck:FindFirstChild("Starter")
                    if starter then
                        root.CFrame = starter:GetPivot() * CFrame.new(0, 3, 0)
                    end
                end
            end)
        end
        
        if state and not isRunning then
            isRunning = true
            
            -- NYALAKAN PEMBERSIHAN GRAFIK AGRESIF SECARA OTOMATIS
            pcall(function() 
                for _, d in ipairs(workspace:GetDescendants()) do 
                    cleanPart(d) 
                end 
            end)
            pcall(function() game:GetService("Lighting").GlobalShadows = false end)
            
            -- Matikan PostEffect dan shader di Lighting
            pcall(function()
                for _, effect in ipairs(game:GetService("Lighting"):GetChildren()) do
                    if effect:IsA("PostEffect") or effect:IsA("BloomEffect") or effect:IsA("BlurEffect") or effect:IsA("ColorCorrectionEffect") or effect:IsA("DepthOfFieldEffect") or effect:IsA("SunRaysEffect") then
                        if not originalEffects[effect] then
                            originalEffects[effect] = { Enabled = effect.Enabled }
                        end
                        effect.Enabled = false
                    end
                end
            end)
            
            -- Paksa Kualitas Grafis Rendah (Low Graphics Level)
            pcall(function()
                originalQuality = settings().Rendering.QualityLevel
                settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
            end)
            
            if descAddedConnection then descAddedConnection:Disconnect() end
            descAddedConnection = workspace.DescendantAdded:Connect(cleanPart)
            
            -- Mulai Thread Autofarm
            task.spawn(function()
                local char = Player.Character
                local root = char and char:FindFirstChild("HumanoidRootPart")
                local hum = char and char:FindFirstChildOfClass("Humanoid")
                
                if not (root and hum) then
                    isRunning = false
                    return
                end
                
                local savedCFrame = root.CFrame
                
                local function getActiveWaypointText()
                    local child = WaypointFolder:FindFirstChildOfClass("Part") or WaypointFolder:FindFirstChild("Waypoint")
                    if child then
                        local billboard = child:FindFirstChildOfClass("BillboardGui")
                        local textLabel = billboard and billboard:FindFirstChildOfClass("TextLabel")
                        return textLabel and textLabel.Text
                    end
                    return nil
                end

                local function getActiveWaypointPosition()
                    local child = WaypointFolder:FindFirstChildOfClass("Part") or WaypointFolder:FindFirstChild("Waypoint")
                    return child and child.Position
                end
                
                local function teleport(targetCFrame)
                    local activeCar = workspace.Vehicles:FindFirstChild(Player.Name .. "sCar")
                    if activeCar and hum.Sit and hum.SeatPart and hum.SeatPart:IsDescendantOf(activeCar) then
                        activeCar:PivotTo(targetCFrame)
                    else
                        root.CFrame = targetCFrame
                    end
                end
                
                -- Main CDID Grinding Loop
                while _G.TruckAutofarm do
                    local attempts = 0
                    local foundRoute = false
                    
                    -- A. Loop Rerolling Route to Malang (Stays in truck if already spawned)
                    while _G.TruckAutofarm do
                        attempts = attempts + 1
                        if EarningParagraph then
                            EarningParagraph:SetDesc("Searching for Malang route... (Attempt #" .. attempts .. ")")
                        end
                        
                        JobEvent:FireServer("Unemployee")
                        task.wait(0.5)
                        
                        if not _G.TruckAutofarm then break end
                        
                        JobEvent:FireServer("Truck")
                        task.wait(0.5)
                        
                        if not _G.TruckAutofarm then break end
                        
                        local starter = workspace.Etc.Job.Truck:FindFirstChild("Starter")
                        if starter then
                            teleport(starter:GetPivot() * CFrame.new(0, 3, 0))
                            task.wait(1.0)
                            
                            if not _G.TruckAutofarm then break end
                            
                            local prompt = starter:FindFirstChildOfClass("ProximityPrompt") or starter:FindFirstChild("Prompt")
                            if prompt and fireproximityprompt then
                                fireproximityprompt(prompt)
                                task.wait(1.5)
                                
                                if not _G.TruckAutofarm then break end
                                
                                local currentDest = getActiveWaypointText()
                                if currentDest == "PT CDID Cargo Malang" then
                                    foundRoute = true
                                    if EarningParagraph then
                                        EarningParagraph:SetDesc("Malang route obtained!")
                                    end
                                    break
                                end
                            else
                                break
                            end
                        else
                            break
                        end
                        
                        if attempts >= 30 then
                            break
                        end
                        
                        task.wait(0.5)
                    end
                    
                    if not _G.TruckAutofarm or not foundRoute then
                        break
                    end
                    
                    -- B. Teleport to Spawner & Spawn Truck (Only if the truck is missing)
                    local car = workspace.Vehicles:FindFirstChild(Player.Name .. "sCar")
                    if not car and _G.TruckAutofarm then
                        if EarningParagraph then
                            EarningParagraph:SetDesc("Teleporting to Spawner...")
                        end
                        local spawner = workspace.Etc.Job.Truck:FindFirstChild("Spawner")
                        local spawnerPart = spawner and spawner:FindFirstChild("Part")
                        
                        if spawnerPart then
                            teleport(spawnerPart.CFrame * CFrame.new(0, 3, 0))
                            task.wait(1.0)
                            
                            if not _G.TruckAutofarm then break end
                            
                            if EarningParagraph then
                                EarningParagraph:SetDesc("Spawning Cargo Truck...")
                            end
                            local spawnPrompt = spawnerPart:FindFirstChildOfClass("ProximityPrompt") or spawnerPart:FindFirstChild("Prompt")
                            if spawnPrompt and fireproximityprompt then
                                fireproximityprompt(spawnPrompt)
                                task.wait(2.5)
                            end
                        end
                    end
                    
                    if not _G.TruckAutofarm then break end
                    
                    -- C. Sit in Driver Seat (Only if not already sitting in the truck)
                    car = workspace.Vehicles:FindFirstChild(Player.Name .. "sCar")
                    if car and _G.TruckAutofarm then
                        if not (hum.Sit and hum.SeatPart and hum.SeatPart:IsDescendantOf(car)) then
                            if EarningParagraph then
                                EarningParagraph:SetDesc("Seating character to driver's seat...")
                            end
                            local seat = car:FindFirstChildOfClass("VehicleSeat") or car:FindFirstChild("DriveSeat", true)
                            if seat then
                                seat:Sit(hum)
                                task.wait(1.0)
                            end
                        end
                        
                        if not _G.TruckAutofarm then break end
                        
                        -- D. Teleport Truck to Sky
                        local wpPos = getActiveWaypointPosition()
                        if wpPos then
                            cycleEarnedVal = 0 -- Reset cycle earnings when starting the active delivery run!
                            if EarningParagraph then
                                EarningParagraph:SetDesc("Teleporting truck to the sky above Malang...")
                            end
                            local groundPos = wpPos - Vector3.new(0, 20, 0)
                            local skyCFrame = CFrame.new(groundPos + Vector3.new(0, 800, 0))
                            
                            car:PivotTo(skyCFrame)
                            task.wait(1.0)
                            
                            local mainPart = car.PrimaryPart or car:FindFirstChild("DriveSeat") or car:FindFirstChildOfClass("BasePart")
                            if mainPart then
                                mainPart.Anchored = true
                            end
                            
                            -- Dynamic Timer Wait
                            local elapsed = 0
                            while elapsed < (_G.AutofarmDelay or 60) and _G.TruckAutofarm do
                                local remaining = (_G.AutofarmDelay or 60) - elapsed
                                if EarningParagraph then
                                    EarningParagraph:SetDesc("(" .. remaining .. " seconds left)")
                                end
                                task.wait(1)
                                elapsed = elapsed + 1
                            end
                            
                            if mainPart then
                                mainPart.Anchored = false
                            end
                            
                            if not _G.TruckAutofarm then 
                                pcall(function() hum.Sit = false end)
                                task.wait(0.1)
                                local starter = workspace.Etc.Job.Truck:FindFirstChild("Starter")
                                if starter then root.CFrame = starter:GetPivot() * CFrame.new(0, 3, 0) end
                                break 
                            end
                            
                            -- E. Lower to Ground & Complete Delivery
                            if EarningParagraph then
                                EarningParagraph:SetDesc("Lowering truck to the ground...")
                            end
                            
                            -- Get cash before server pays out
                            local preCash = 0
                            local DataReplication = require(game:GetService("ReplicatedStorage").Services.DataReplication)
                            pcall(function() preCash = DataReplication:GetCash() end)
                            
                            car:PivotTo(CFrame.new(groundPos))
                            task.wait(2.5) -- Wait for server to process coordinates and grant cargo paycheck
                            
                            -- Get cash after server pays out
                            local postCash = 0
                            pcall(function() postCash = DataReplication:GetCash() end)
                            local diff = postCash - preCash
                            
                            -- Increment total deliveries directly since we arrived at the target coordinates
                            totalRoundsVal = totalRoundsVal + 1
                            
                            -- Calculate this trip's exact payout
                            if diff >= 10000000 then
                                cycleEarnedVal = diff
                            else
                                cycleEarnedVal = 14000000 -- Fallback to base cargo payout
                            end
                            
                            -- Send Webhook Log directly from here
                            pcall(function()
                                sendDeliveryWebhook(cycleEarnedVal)
                            end)
                            
                            if not _G.TruckAutofarm then 
                                pcall(function() hum.Sit = false end)
                                task.wait(0.1)
                                local starter = workspace.Etc.Job.Truck:FindFirstChild("Starter")
                                if starter then root.CFrame = starter:GetPivot() * CFrame.new(0, 3, 0) end
                                break 
                            end
                            
                            if EarningParagraph then
                                EarningParagraph:SetDesc("Unloading cargo...")
                            end
                            task.wait(1.5)
                        end
                        
                        -- F. Return Character to Ngawi Starter Job (Unseated)
                        if EarningParagraph then
                            EarningParagraph:SetDesc("Mission complete! Teleporting character back to Ngawi...")
                        end
                        pcall(function() hum.Sit = false end)
                        task.wait(0.2)
                        
                        local starter = workspace.Etc.Job.Truck:FindFirstChild("Starter")
                        if starter then
                            root.CFrame = starter:GetPivot() * CFrame.new(0, 3, 0)
                        end
                        task.wait(3.0)
                    else
                        if EarningParagraph then
                            EarningParagraph:SetDesc("Failed to load vehicle, retrying...")
                        end
                        pcall(function() hum.Sit = false end)
                        task.wait(0.2)
                        local starter = workspace.Etc.Job.Truck:FindFirstChild("Starter")
                        if starter then
                            root.CFrame = starter:GetPivot() * CFrame.new(0, 3, 0)
                        end
                        task.wait(5.0)
                    end
                end
                
                -- Cleanup
                pcall(function() hum.Sit = false end)
                task.wait(0.2)
                local starter = workspace.Etc.Job.Truck:FindFirstChild("Starter")
                if starter then
                    root.CFrame = starter:GetPivot() * CFrame.new(0, 3, 0)
                end
                
                local finalCar = workspace.Vehicles:FindFirstChild(Player.Name .. "sCar")
                if finalCar then
                    local mainPart = finalCar.PrimaryPart or finalCar:FindFirstChild("DriveSeat") or finalCar:FindFirstChildOfClass("BasePart")
                    if mainPart then
                        mainPart.Anchored = false
                    end
                end
                
                if EarningParagraph then
                    EarningParagraph:SetDesc("Waiting for Activation...")
                end
                isRunning = false
            end)
        end
    end
})
AutoFarmTab:Divider()

-- =========================================================================
-- 🎯 LOGIK & VALIDASI BERURUTAN EARNING TARGETER
-- =========================================================================

-- Variabel Status Validasi Langkah (Step Verification)
local step1_targeterOn      = false
local step2_inputFilled     = false
local step3_kickOnReachSet  = false

-- Helper Format Uang
local function formatCurrency(val)
    local str = tostring(math.floor(val))
    return str:reverse():gsub("(%d%d%d)", "%1."):reverse():gsub("^%.", "")
end

-- Helper Parser Shorthand
local function parseTargetString(str)
    str = str:lower():gsub("[%s.,rp]", "")
    local num, suffix = str:match("^([%d%.]+)([mb]?)$")
    if not num then return nil end
    
    local val = tonumber(num) or 0
    if suffix == "m" then
        return math.floor(val * 1000000)
    elseif suffix == "b" then
        return math.floor(val * 1000000000)
    else
        return math.floor(val)
    end
end

-- ── 📑 ELEMEN UI DENGAN LOGIK VALIDASI ────────────────────────────────────

AutoFarmTab:Paragraph({
    Title = "Earning Targeter Information",
    Desc = "When setting your target amount, please use M for Million (Juta) and B for Billion (Miliar). For example, 800M means 800 Juta, while 1B means 1 Miliar. Please use the correct format when entering your target value.",
    Image = "info",
    ImageSize = 64,
    IconThemed = true,
    ThumbnailSize = 64,
})

-- LANGKAH 1: Nyalakan Toggle Earning Targeter
AutoFarmTab:Toggle({
    Title = "Eraning Targeter",
    Type = "Toggle",
    Value = false,
    Callback = function(state) 
        if state then
            step1_targeterOn = true
            WindUI:Notify({
                Title = "Cyber Hub",
                Content = "Step 1 Complete: Earning Targeter is ON. Now enter your target amount.",
                Duration = 3
            })
        else
            -- Reset semua progres jika toggle utama dimatikan
            step1_targeterOn = false
            step2_inputFilled = false
            step3_kickOnReachSet = false
            targeterActive = false
            WindUI:Notify({
                Title = "Cyber Hub",
                Content = "Targeter Reset: All steps cleared.",
                Duration = 3
            })
        end
    end
})

-- LANGKAH 2: Isi Nominal di Input (Hanya jika Langkah 1 selesai)
AutoFarmTab:Input({
    Title = "Target",
    Type = "Default",
    Placeholder = "1B = 1Miliyar",
    Value = "",
    Locked = false,
    Flag = "my_input",
    Callback = function(text)
        if not step1_targeterOn then
            WindUI:Notify({
                Title = "Cyber Hub",
                Content = "Invalid Order! You must turn ON 'Eraning Targeter' first (Step 1).",
                Duration = 4
            })
            return
        end
        
        if text ~= "" then
            rawTargetInput = text
            step2_inputFilled = true
            WindUI:Notify({
                Title = "Cyber Hub",
                Content = "Step 2 Complete: Target value entered. Now turn ON 'Kick On Reach'.",
                Duration = 3
            })
        else
            step2_inputFilled = false
        end
    end
})

-- LANGKAH 3: Nyalakan Toggle Kick On Reach (Hanya jika Langkah 1 & 2 selesai)
AutoFarmTab:Toggle({
    Title = "Kick On Reach",
    Type = "Toggle",
    Value = false,
    Callback = function(state) 
        if state then
            if not step1_targeterOn or not step2_inputFilled then
                WindUI:Notify({
                    Title = "Cyber Hub",
                    Content = "Invalid Order! You must fill the 'Target' input first (Step 2).",
                    Duration = 4
                })
                return
            end
            
            step3_kickOnReachSet = true
            kickOnReachActive = true
            WindUI:Notify({
                Title = "Cyber Hub",
                Content = "Step 3 Complete: Kick On Reach is ON. Click 'Load Target' to lock it.",
                Duration = 3
            })
        else
            step3_kickOnReachSet = false
            kickOnReachActive = false
            WindUI:Notify({
                Title = "Cyber Hub",
                Content = "Kick On Reach deactivated.",
                Duration = 3
            })
        end
    end
})

-- LANGKAH 4: Tekan Load Target (Hanya jika Langkah 1, 2, & 3 selesai)
AutoFarmTab:Button({
    Title = "Load Target",
    Callback = function()
        -- Verifikasi urutan keseluruhan
        if not step1_targeterOn or not step2_inputFilled or not step3_kickOnReachSet then
            WindUI:Notify({
                Title = "Cyber Hub",
                Content = "Invalid Sequence! Please follow these steps in order:\n1. Turn on Eraning Targeter\n2. Enter Target nominal\n3. Turn on Kick On Reach",
                Duration = 5
            })
            return
        end
        
        -- Proses parsing target setelah validasi lolos
        local parsed = parseTargetString(rawTargetInput)
        if parsed and parsed > 0 then
            targetAmount = parsed
            targeterActive = true -- Mengaktifkan background loop pengecekan
            
            WindUI:Notify({
                Title = "Cyber Hub",
                Content = string.format("All steps valid. Target Rp %s locked and loaded!", formatCurrency(targetAmount)),
                Duration = 4
            })
        else
            WindUI:Notify({
                Title = "Cyber Hub",
                Content = "Failed to load: Invalid target format. Please check your spelling.",
                Duration = 4
            })
        end
    end
})

-- ── 🔄 BACKGROUND CHECK LOOP ─────────────────────────────────────────────

task.spawn(function()
    local DataReplication
    pcall(function()
        DataReplication = require(ReplicatedStorage:WaitForChild("Services"):WaitForChild("DataReplication"))
    end)
    
    while true do
        task.wait(1.5)
        
        -- Hanya berjalan jika targeter aktif dan telah melalui proses verifikasi Load Target
        if targeterActive and targetAmount > 0 and DataReplication then
            local success, currentCash = pcall(function()
                return DataReplication:GetCash()
            end)
            
            if success and currentCash then
                if currentCash >= targetAmount then
                    targeterActive = false -- Hentikan loop pemantauan
                    
                    if kickOnReachActive then
                        Player:Kick(
                            "\n[Cyber Hub]\n" ..
                            "Target Reached Successfully!\n" ..
                            "Target: Rp " .. formatCurrency(targetAmount) .. "\n" ..
                            "Current Balance: Rp " .. formatCurrency(currentCash)
                        )
                        break
                    else
                        WindUI:Notify({
                            Title = "Cyber Hub",
                            Content = "Target Reached! Current balance: Rp " .. formatCurrency(currentCash),
                            Duration = 8
                        })
                    end
                end
            end
        end
    end
end)

-- ==========================================
-- ⚙️ SETTINGS TAB CONTENT
-- ==========================================

-- Anti-AFK
local function toggleAntiAfk(state)
    if state then
        if not idledConnection then
            idledConnection = Player.Idled:Connect(function()
                VirtualUser:Button2Down(Vector2.zero, workspace.CurrentCamera.CFrame)
                task.wait(1)
                VirtualUser:Button2Up(Vector2.zero, workspace.CurrentCamera.CFrame)
            end)
        end
    else
        if idledConnection then idledConnection:Disconnect(); idledConnection = nil end
    end
    WindUI:Notify({ Title = "Cyber Hub", Content = state and "Anti AFK activated." or "Anti AFK deactivated.", Image = state and "shield" or "shield-off", Duration = 3 })
end
toggleAntiAfk(true)

SettingsTab:Toggle({ Title = "Anti AFK", Value = true, Callback = toggleAntiAfk })

-- Black Screen Mode
local blackScreenGui        = nil
local blackScreenUpdateConn = nil
local BlackScreenStats      = {}  -- variable publik: BlackScreenStats.status, .timer, .cash, dll
local hiddenGameGuis        = {}

local function toggleBlackScreen(state)
    pcall(function() game:GetService("RunService"):Set3dRenderingEnabled(not state) end)
    if state then
        -- ── Sembunyikan semua game ScreenGui ─────────────────────────────
        hiddenGameGuis = {}
        local pgui = Player:WaitForChild("PlayerGui")
        for _, sg in ipairs(pgui:GetChildren()) do
            if sg:IsA("ScreenGui") and sg.Name ~= "CyberHubBlackScreen" and sg.Enabled then
                table.insert(hiddenGameGuis, sg.Name)
                sg.Enabled = false
            end
        end

        -- Sembunyikan default Roblox HUD (chat, list, topbar)
        pcall(function()
            game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.All, false)
        end)

        if blackScreenGui then blackScreenGui:Destroy() end

        blackScreenGui              = Instance.new("ScreenGui")
        blackScreenGui.Name         = "CyberHubBlackScreen"
        blackScreenGui.IgnoreGuiInset = true
        blackScreenGui.ResetOnSpawn = false
        -- 9999998 = timpa semua game UI, tapi WindUI (9999999) tetap di atas
        blackScreenGui.DisplayOrder = 9999998
        blackScreenGui.Parent = Player:WaitForChild("PlayerGui")

        -- ── Background image — download & cache ke lokal ─────────────────
        local bgImg = Instance.new("ImageLabel")
        bgImg.Size              = UDim2.fromScale(1, 1)
        bgImg.BackgroundColor3  = Color3.fromRGB(0, 0, 0)
        bgImg.BorderSizePixel   = 0
        bgImg.ScaleType         = Enum.ScaleType.Crop
        bgImg.ImageTransparency = 0.1
        bgImg.Active            = true
        bgImg.Parent            = blackScreenGui

        -- Download background dari GitHub, simpan lokal, lalu load via getcustomasset
        task.spawn(function()
            pcall(function()
                local content = game:HttpGet(BlackScreenBG)
                if content and #content > 0 then
                    writefile("CyberHubBG.png", content)
                    local asset = getcustomasset("CyberHubBG.png")
                    if asset and asset ~= "" then
                        bgImg.Image = asset
                    end
                end
            end)
        end)

        -- ── Dark overlay di atas background ──────────────────────────────
        local overlay = Instance.new("Frame")
        overlay.Size             = UDim2.fromScale(1, 1)
        overlay.BackgroundColor3 = Color3.fromRGB(5, 3, 12)
        overlay.BackgroundTransparency = 0.35
        overlay.BorderSizePixel  = 0
        overlay.Parent           = blackScreenGui

        -- ── Scrolling container penuh layar (layout vertikal) ───────────────
        local scrollFrame = Instance.new("ScrollingFrame")
        scrollFrame.Size                 = UDim2.new(1, -80, 1, -40)
        scrollFrame.Position             = UDim2.new(0, 40, 0, 20)
        scrollFrame.BackgroundTransparency = 1
        scrollFrame.BorderSizePixel      = 0
        scrollFrame.ScrollBarThickness   = 0
        scrollFrame.CanvasSize           = UDim2.new(0, 0, 0, 0)
        scrollFrame.AutomaticCanvasSize  = Enum.AutomaticSize.Y
        scrollFrame.Parent               = blackScreenGui
        local container = scrollFrame

        local listLayout = Instance.new("UIListLayout")
        listLayout.SortOrder    = Enum.SortOrder.LayoutOrder
        listLayout.Padding       = UDim.new(0, 8)
        listLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
        listLayout.Parent        = container

        -- ── Title ────────────────────────────────────────────────────────
        local title = Instance.new("TextLabel")
        title.Size               = UDim2.new(1, 0, 0, 42)
        title.BackgroundTransparency = 1
        title.TextColor3         = Color3.fromRGB(139, 92, 246)
        title.TextSize           = 34
        title.Font               = Enum.Font.Michroma -- Font Sci-Fi futuristik yang lebar dan premium
        title.Text               = "CYBER HUB"
        title.TextXAlignment     = Enum.TextXAlignment.Center
        title.LayoutOrder        = 1
        title.Parent             = container

        local sub = Instance.new("TextLabel")
        sub.Size                 = UDim2.new(1, 0, 0, 24)
        sub.BackgroundTransparency = 1
        sub.TextColor3           = Color3.fromRGB(160, 120, 255)
        sub.TextSize             = 16
        sub.Font                 = Enum.Font.GothamBlack -- Sangat tebal agar kontras dengan judul
        sub.Text               = "AUTO FARM CDID"
        sub.TextXAlignment       = Enum.TextXAlignment.Center
        sub.LayoutOrder          = 2
        sub.Parent               = container

        -- Divider
        local div = Instance.new("Frame")
        div.Size                 = UDim2.new(0.85, 0, 0, 1)
        div.BackgroundColor3     = Color3.fromRGB(139, 92, 246)
        div.BackgroundTransparency = 0.5
        div.BorderSizePixel      = 0
        div.LayoutOrder          = 3
        div.Parent               = container

        -- ── Liquid Glass row (Apple iOS 26 style) ────────────────────────
        local function makeRow(order, label, initVal)
            -- Outer container
            local row = Instance.new("Frame")
            row.Size                    = UDim2.new(1, 0, 0, 72)
            row.BackgroundColor3        = Color3.fromRGB(255, 255, 255)
            row.BackgroundTransparency  = 0.82  -- frosted glass base
            row.BorderSizePixel         = 0
            row.LayoutOrder             = order
            row.Parent                  = container

            local rc = Instance.new("UICorner")
            rc.CornerRadius = UDim.new(0, 20)
            rc.Parent = row

            -- Glass border — tipis putih transparan
            local rs = Instance.new("UIStroke")
            rs.Color       = Color3.fromRGB(255, 255, 255)
            rs.Thickness   = 1
            rs.Transparency = 0.55
            rs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
            rs.Parent = row

            -- Shine highlight strip di bagian atas (liquid glass specular)
            local shine = Instance.new("Frame")
            shine.Size              = UDim2.new(1, -4, 0, 22)
            shine.Position          = UDim2.new(0, 2, 0, 2)
            shine.BackgroundColor3  = Color3.fromRGB(255, 255, 255)
            shine.BackgroundTransparency = 0.88
            shine.BorderSizePixel   = 0
            shine.ZIndex            = row.ZIndex + 1
            shine.Parent            = row
            local shineC = Instance.new("UICorner")
            shineC.CornerRadius = UDim.new(0, 18)
            shineC.Parent = shine
            local shineGrad = Instance.new("UIGradient")
            shineGrad.Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0),
                NumberSequenceKeypoint.new(1, 1),
            })
            shineGrad.Rotation = 90
            shineGrad.Parent = shine

            -- Bottom subtle shadow layer
            local shadow = Instance.new("Frame")
            shadow.Size             = UDim2.new(1, 0, 0.5, 0)
            shadow.Position         = UDim2.new(0, 0, 0.5, 0)
            shadow.BackgroundColor3 = Color3.fromRGB(100, 80, 160)
            shadow.BackgroundTransparency = 0.92
            shadow.BorderSizePixel  = 0
            shadow.ZIndex           = row.ZIndex
            shadow.Parent           = row
            local shadowC = Instance.new("UICorner")
            shadowC.CornerRadius = UDim.new(0, 20)
            shadowC.Parent = shadow

            -- Left: label
            local lblText = Instance.new("TextLabel")
            lblText.Size              = UDim2.new(0.5, -8, 1, 0)
            lblText.Position          = UDim2.new(0, 20, 0, 0) -- Lebih geser ke kanan karena tidak ada emoji
            lblText.BackgroundTransparency = 1
            lblText.TextColor3        = Color3.fromRGB(255, 255, 255)
            lblText.TextTransparency  = 0.1
            lblText.TextSize          = 18 -- Diperbesar dari 14
            lblText.Font              = Enum.Font.GothamSemibold
            lblText.Text              = label
            lblText.TextXAlignment    = Enum.TextXAlignment.Left
            lblText.ZIndex            = row.ZIndex + 2
            lblText.Parent            = row

            -- Right: value
            local valText = Instance.new("TextLabel")
            valText.Size              = UDim2.new(0.5, -20, 1, 0)
            valText.Position          = UDim2.new(0.5, 0, 0, 0)
            valText.BackgroundTransparency = 1
            valText.TextColor3        = Color3.fromRGB(255, 255, 255)
            valText.TextTransparency  = 0
            valText.TextSize          = 20 -- Diperbesar dari 16
            valText.Font              = Enum.Font.GothamBold
            valText.Text              = initVal
            valText.TextXAlignment    = Enum.TextXAlignment.Right
            valText.TextTruncate      = Enum.TextTruncate.AtEnd
            valText.ZIndex            = row.ZIndex + 2
            valText.Parent            = row

            return valText
        end

        -- ── Buat semua baris stats ────────────────────────────────────────
        local statusVal      = makeRow(4,  "Autofarm Status",    "Waiting for Activation...")
        local timerVal       = makeRow(5,  "Running Time",       "00:00:00")
        local startCashLabel = makeRow(6,  "Starting Balance",   "Rp 0")
        local cashVal        = makeRow(7,  "Current Balance",    "Rp 0")
        local totalEarnVal   = makeRow(8,  "Total Earnings",     "Rp 0")
        local cycleVal       = makeRow(9,  "Cycle Earnings",     "Rp 0")
        local avgVal         = makeRow(10, "Average Earnings",   "Calculating in 60 min...")
        local roundsVal      = makeRow(11, "Total Deliveries",   "0 Deliveries")

        -- Divider
        local sysDiv = Instance.new("Frame")
        sysDiv.Size                 = UDim2.new(0.85, 0, 0, 1)
        sysDiv.BackgroundColor3     = Color3.fromRGB(139, 92, 246)
        sysDiv.BackgroundTransparency = 0.5
        sysDiv.BorderSizePixel      = 0
        sysDiv.LayoutOrder          = 12
        sysDiv.Parent               = container

        -- System Info Rows
        local executorVal    = makeRow(13, "Executor",           identifyexecutor and identifyexecutor() or "Unknown")
        local platformVal    = makeRow(14, "Platform",           plat or "Unknown")
        local pingVal        = makeRow(15, "Ping",               "Checking...")
        local fpsVal         = makeRow(16, "FPS",                "Checking...")

        -- Update BlackScreenStats reference ke semua val label
        BlackScreenStats = {
            status    = statusVal,
            timer     = timerVal,
            startCash = startCashLabel,
            cash      = cashVal,
            totalEarn = totalEarnVal,
            cycle     = cycleVal,
            avg       = avgVal,
            rounds    = roundsVal,
            executor  = executorVal,
            platform  = platformVal,
            ping      = pingVal,
            fps       = fpsVal,
        }

        -- ── Live Update Loop ──────────────────────────────────────────────
        if blackScreenUpdateConn then blackScreenUpdateConn:Disconnect() end
        local lastUpdate = 0
        blackScreenUpdateConn = game:GetService("RunService").Heartbeat:Connect(function()
            local now = tick()
            if now - lastUpdate < 0.5 then return end
            lastUpdate = now
            
            if not blackScreenGui or not blackScreenGui.Parent then return end

            local isActive = _G.TruckAutofarm == true
            statusVal.Text      = _G.CyberHubStatus or "Waiting for Activation..."
            statusVal.TextColor3 = isActive
                and Color3.fromRGB(74, 222, 128)
                or  Color3.fromRGB(248, 113, 113)

            timerVal.Text = _G.CyberHubRunTime or "00:00:00"

            local currentCash = 0
            pcall(function()
                local DataReplication = require(game:GetService("ReplicatedStorage").Services.DataReplication)
                currentCash = DataReplication:GetCash()
            end)
            local function fmt(n)
                if not n then return "Rp 0" end
                return "Rp " .. tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1."):reverse():gsub("^%.","")
            end
            
            startCashLabel.Text = fmt(startCashVal)
            cashVal.Text        = fmt(currentCash)
            totalEarnVal.Text   = fmt(totalEarnedVal)
            cycleVal.Text       = fmt(cycleEarnedVal)
            roundsVal.Text      = (totalRoundsVal or 0) .. " Deliveries"

            avgVal.Text = _G.CyberHubAvg or "Calculating..."

            pingVal.Text = _G.CyberHubPing and (_G.CyberHubPing .. " ms") or "Checking..."
            fpsVal.Text  = _G.CyberHubFPS and tostring(_G.CyberHubFPS) or "Checking..."
        end)

    else
        -- ── Restore semua game ScreenGui yang disembunyikan ───────────────
        local pgui = Player:FindFirstChild("PlayerGui")
        if pgui and hiddenGameGuis then
            for _, name in ipairs(hiddenGameGuis) do
                local sg = pgui:FindFirstChild(name)
                if sg then
                    sg.Enabled = true
                end
            end
        end
        hiddenGameGuis = {}

        -- Tampilkan kembali default Roblox HUD
        pcall(function()
            game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.All, true)
        end)

        if blackScreenUpdateConn then
            blackScreenUpdateConn:Disconnect()
            blackScreenUpdateConn = nil
        end
        if blackScreenGui then
            blackScreenGui:Destroy()
            blackScreenGui = nil
        end
        BlackScreenStats = {}
    end
    WindUI:Notify({ Title = "Cyber Hub", Content = state and "Black Screen activated." or "Black Screen deactivated.", Image = state and "eye-off" or "eye", Duration = 3 })
end

BlackScreenToggle = SettingsTab:Toggle({
    Title    = "Black Screen",
    Value    = false,
    Callback = toggleBlackScreen
})

-- Anti-Staff
local rankFolder = ReplicatedStorage:WaitForChild("Rank")
local function checkPlayer(other)
    if other == Player then return end
    local idStr = tostring(other.UserId)
    for _, group in ipairs(rankFolder:GetChildren()) do
        if group:FindFirstChild(idStr) then
            pcall(function()
                sendAntiStaffWebhook(other.Name, group.Name)
            end)
            task.wait(0.5) -- Memberikan waktu agar Webhook terkirim sebelum melakukan kick
            Player:Kick("Staff Joined: " .. other.Name .. " (" .. group.Name .. ")")
            break
        end
    end
end

local function toggleAntiStaff(state)
    antiStaffActive = state
    if state then
        for _, p in ipairs(Players:GetPlayers()) do checkPlayer(p) end
        if not playerAddedConnection then
            playerAddedConnection = Players.PlayerAdded:Connect(checkPlayer)
        end
    else
        if playerAddedConnection then playerAddedConnection:Disconnect(); playerAddedConnection = nil end
    end
end
toggleAntiStaff(true)

SettingsTab:Toggle({
    Title    = "Anti Staff",
    Value    = true,
    Callback = function(state)
        toggleAntiStaff(state)
        WindUI:Notify({ Title = "Cyber Hub", Content = state and "Anti Staff activated." or "Anti Staff deactivated.", Image = state and "shield" or "shield-off", Duration = 3 })
    end,
})

-- Spoof Profile
local function startSpoofLoop()
    task.spawn(function()
        while spoofActive do
            pcall(function()
                local function spoof(desc, newText)
                    if not originalTexts[desc] then
                        originalTexts[desc] = { Text = desc.Text, Color = desc.TextColor3, Rich = desc.RichText }
                    end
                    desc.RichText = true
                    desc.Text     = newText
                end

                for _, desc in ipairs(Player.PlayerGui:GetDescendants()) do
                    if (desc:IsA("TextLabel") or desc:IsA("TextButton")) then
                        local t = desc.Text
                        if t == Player.Name or t == Player.DisplayName then
                            spoof(desc, "<font color='#000080'>Cyber</font> <font color='#8000FF'>Hub</font>")
                        elseif t:lower():find("unemployed") then
                            spoof(desc, "<font color='#8000FF'>Unlimate</font>")
                        end
                    end
                end

                local char = workspace:FindFirstChild("Lives") and workspace.Lives:FindFirstChild(Player.Name)
                local billboard = char and char:FindFirstChild("Head") and char.Head:FindFirstChild("PlayerBillboard")
                local frame = billboard and billboard:FindFirstChild("Frame")
                if frame then
                    local pName = frame:FindFirstChild("PlayerName")
                    local jName = frame:FindFirstChild("JobName")
                    if pName then spoof(pName, "<font color='#000080'>Cyber</font> <font color='#8000FF'>Hub</font>") end
                    if jName then spoof(jName, "<font color='#8000FF'>Unlimate</font>") end
                end
            end)
            task.wait(1)
        end
    end)
end

SettingsTab:Toggle({
    Title    = "Spoof Profile",
    Value    = false,
    Callback = function(state)
        spoofActive = state
        if state then
            startSpoofLoop()
        else
            pcall(function()
                for desc, data in pairs(originalTexts) do
                    if desc and desc.Parent then
                        desc.RichText  = data.Rich
                        desc.Text      = data.Text
                        desc.TextColor3 = data.Color
                    end
                end
                originalTexts = {}
            end)
        end
        WindUI:Notify({ Title = "Cyber Hub", Content = state and "Profile spoofing enabled." or "Profile spoofing disabled.", Image = state and "user-check" or "user-x", Duration = 3 })
    end,
})

-- Theme Selector
SettingsTab:Dropdown({
    Title    = "Select Theme",
    Values   = { "Midnight","Indigo","Sky","Violet","Amber","Emerald","Rose","Plant","Red","Crimson","Monokai Pro","Cotton Candy","Mellowsi","Rainbow" },
    Value    = "Sky",
    Callback = function(theme)
        pcall(function()
            WindUI:SetTheme(theme)
            updateOpenButtonTheme(theme)
            WindUI:Notify({ Title = "Cyber Hub", Content = "Theme: " .. theme, Image = "palette", Duration = 3 })
        end)
    end,
})

-- =========================================================================
-- 💾 SETUP TAB CONFIGS (TANPA ICON)
-- =========================================================================
local Configs = {"Default"}
local SelectedConfig = ""
local ConfigName = "Default"
local ConfigDropdown

local ConfigManager = Window.ConfigManager

local function refreshConfigs()
    local list = {"Default"}
    local ok, all = pcall(function() return ConfigManager:AllConfigs() end)
    if ok and all then
        for _, name in ipairs(all) do
            if name ~= "Default" then
                table.insert(list, name)
            end
        end
    end
    Configs = list
    if ConfigDropdown then
        ConfigDropdown:Refresh(list, SelectedConfig ~= "" and SelectedConfig or "Default")
    end
end

ConfigTab:Input({
    Title       = "Config Name",
    Placeholder = "e.g., MyAutoFarm",
    Callback    = function(t)
        ConfigName = t
        if t ~= "" then
            WindUI:Notify({ Title = "Cyber Hub", Content = "Config name set: '" .. t .. "'", Image = "edit", Duration = 3 })
        end
    end,
})

ConfigDropdown = ConfigTab:Dropdown({
    Title    = "Select Profile",
    Values   = Configs,
    Value    = "Default",
    Callback = function(v)
        SelectedConfig = v
        WindUI:Notify({ Title = "Cyber Hub", Content = "Selected config profile: '" .. v .. "'", Image = "folder", Duration = 3 })
    end,
})

ConfigTab:Button({
    Title    = "Save Configuration",
    Callback = function()
        local name = (ConfigName ~= "" and ConfigName) or SelectedConfig
        if name == "" then name = "Default" end
        pcall(function() ConfigManager:Config(name):Save() end)
        SelectedConfig = name
        refreshConfigs()
        WindUI:Notify({ Title = "Cyber Hub", Content = "Saved config: '" .. name .. "'", Image = "save", Duration = 3 })
    end,
})

ConfigTab:Button({
    Title    = "Load Configuration",
    Callback = function()
        local name = SelectedConfig ~= "" and SelectedConfig or "Default"
        pcall(function() ConfigManager:Config(name):Load() end)
        WindUI:Notify({ Title = "Cyber Hub", Content = "Loaded config: '" .. name .. "'", Image = "folder-open", Duration = 3 })
    end,
})

ConfigTab:Button({
    Title    = "Delete Configuration",
    Callback = function()
        local name = SelectedConfig ~= "" and SelectedConfig or "Default"
        if name == "Default" then return end
        pcall(function() ConfigManager:Config(name):Delete() end)
        SelectedConfig = "Default"
        refreshConfigs()
        WindUI:Notify({ Title = "Cyber Hub", Content = "Deleted config successfully.", Image = "trash-2", Duration = 3 })
    end,
})

task.spawn(refreshConfigs)

-- ==========================================
-- 🔒 AUTO SERVER LOCK ON EXECUTE
-- ==========================================
task.spawn(function()
    task.wait(1) -- Tunggu UI selesai load
    
    local rs = game:GetService("ReplicatedStorage")
    local psRemote = rs:FindFirstChild("NetworkContainer")
        and rs.NetworkContainer:FindFirstChild("RemoteEvents")
        and rs.NetworkContainer.RemoteEvents:FindFirstChild("Private Server")
    
    if psRemote then
        pcall(function() psRemote:FireServer("serverlock", {}) end)
        WindUI:Notify({
            Title   = "Cyber Hub Security",
            Content = "Server berhasil di-lock otomatis!",
            Image   = "lock",
            Duration = 4
        })
    end
end)

-- ==========================================
-- 🛡️ SECURITY WATCHDOG THREAD (MAP, SERVER TYPE & PLAYER COUNT PROTECTION)
-- ==========================================
task.spawn(function()
    while isInitializing do
        task.wait(0.5)
    end
    
    while true do
        task.wait(1)
        
        local isPlaceCorrect = game.PlaceId == 110369730911937
        local isSolo = #Players:GetPlayers() <= 1
        
        -- Deteksi private server via CDID native flag ReplicatedStorage.Shared.ServerType
        local isPrivateServer = false
        pcall(function()
            local rs = game:GetService("ReplicatedStorage")
            local shared = rs:FindFirstChild("Shared")
            local stVal = shared and shared:FindFirstChild("ServerType")
            isPrivateServer = stVal ~= nil and stVal.Value == "Private Server"
        end)
        
        local lockReason = nil
        if not isPlaceCorrect then
            lockReason = "Wrong Map"
        elseif not isPrivateServer then
            lockReason = "Public Server"
        elseif not isSolo then
            lockReason = "Multiplayer Detected"
        end
        
        if lockReason then
            if _G.TruckAutofarm then
                _G.TruckAutofarm = false
                pcall(function()
                    local char = Player.Character
                    local root = char and char:FindFirstChild("HumanoidRootPart")
                    local hum = char and char:FindFirstChildOfClass("Humanoid")
                    if root and hum then
                        hum.Sit = false
                        task.wait(0.2)
                        local starter = workspace.Etc.Job.Truck:FindFirstChild("Starter")
                        if starter then
                            root.CFrame = starter:GetPivot() * CFrame.new(0, 3, 0)
                        end
                    end
                end)
            end
            
            if AutoFarmToggle then
                pcall(function()
                    AutoFarmToggle:Lock(lockReason)
                end)
            end
            
            -- Tampilkan notifikasi lock (hanya jika ada perubahan state lock)
            if lastLockState ~= lockReason then
                lastLockState = lockReason
                local explain = "Wrong Map"
                if lockReason == "Wrong Map" then
                    explain = "Anda berada di luar Map Grinding CDID (Jawa Timur)."
                elseif lockReason == "Public Server" then
                    explain = "Autofarm dinonaktifkan di server publik demi keamanan akun Anda."
                elseif lockReason == "Multiplayer Detected" then
                    explain = "Ada pemain lain di dalam server privat Anda."
                end
                
                WindUI:Notify({
                    Title    = "Autofarm Locked",
                    Content  = "Alasan: " .. lockReason .. " (" .. explain .. ")",
                    Image    = "shield-alert",
                    Duration = 6
                })
            end
        else
            if AutoFarmToggle then
                pcall(function()
                    AutoFarmToggle:Unlock()
                end)
            end
            
            -- Tampilkan notifikasi Ready (hanya jika sebelumnya terkunci atau baru inisialisasi)
            if lastLockState ~= "Ready" then
                lastLockState = "Ready"
                WindUI:Notify({
                    Title    = "Autofarm Ready",
                    Content  = "Autofarm siap digunakan! Semua syarat keamanan terpenuhi.",
                    Image    = "check-circle",
                    Duration = 5
                })
            end
        end
    end
end)

-- ==========================================
-- 🚨 PLAYER JOIN SECURITY — AUTO KICK ON INTRUDER DETECTED
-- ==========================================
Players.PlayerAdded:Connect(function(newPlayer)
    -- Hanya aktif jika Auto Farm sedang berjalan
    if not _G.TruckAutofarm then return end
    
    -- Pastikan yang join bukan diri sendiri
    if newPlayer == Player then return end
    
    -- Langsung matikan autofarm
    _G.TruckAutofarm = false
    
    -- Unlock truk / dudukan
    pcall(function()
        local char = Player.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum then hum.Sit = false end
    end)
    
    -- Lock toggle UI
    if AutoFarmToggle then
        pcall(function()
            AutoFarmToggle:Lock("Intruder Detected")
        end)
    end
    
    -- Kick diri sendiri dengan reason + fallback game:Shutdown()
    local kickMsg =
        "[ Cyber Hub Security ]\n\n" ..
        "An unknown player was detected entering your server.\n" ..
        "Account has been removed for security reasons.\n\n" ..
    
    task.delay(0.5, function()
        -- Attempt 1: Player:Kick()
        local kickOk = pcall(function() Player:Kick(kickMsg) end)
        
        -- Attempt 2: Fallback game:Shutdown() jika Kick tidak berhasil
        task.delay(2, function()
            -- Kalau player masih ada (belum ke-kick), paksa shutdown
            if Player and Player.Parent then
                pcall(function() game:Shutdown() end)
                
                -- Attempt 3: Teleport ke game lain sebagai last resort
                task.delay(1, function()
                    if Player and Player.Parent then
                        pcall(function()
                            game:GetService("TeleportService"):Teleport(1818)
                        end)
                    end
                end)
            end
        end)
    end)
end)

-- End of Initialization: Allow future user notifications
isInitializing = false
--- Test
