-- ============================================================
-- WIZZY HUB INTEGRADO — NOVO MENU (sem duplicatas, sem categorias fantasmas)
-- ============================================================

-- ============================ SERVIÇOS ============================
local Players    = game:GetService("Players")
local UIS        = game:GetService("UserInputService")
local CoreGui    = game:GetService("CoreGui")
local RunService = game:GetService("RunService")
local Teams      = game:GetService("Teams")
local TweenService = game:GetService("TweenService")
local Chat       = game:GetService("Chat")
local GuiService = game:GetService("GuiService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

local Camera = workspace.CurrentCamera
local jogador = Players.LocalPlayer

-- ============================ CONFIGURAÇÕES GLOBAIS ============================
_G.HitboxConfig = { 
    Size = 11, 
    Transparency = 0.5, 
    Disabled = true,
    Mode = "Geral",
    Part = "Torso"
}
_G.ESPConfig = {
    Enabled = false, 
    Mode = "Geral", 
    Styles = { Box = true, Vida = true, Linhas = false, Nome = false, Chams = false },
    SelectedTeams = {}
}
_G.SpoofMode = _G.SpoofMode or "Original"
_G.AimbotConfig = {
    Enabled = false,
    Mode = "Geral",
    PlayersUnicos = {},
    TimesSelecionados = {},
    Velocidade = 5,
    DistanciaMaxima = 100,
    WallCheck = true
}
_G.XrayEnabled = false
_G.InfiniteZoom = false
_G.ViewTarget = nil
_G.FakeEscudoEnabled = false
_G.FakeCharEnabled = false
_G.FakeCharTarget = ""
_G.FakeCharID = ""
_G.AntiAFKEnabled = false
_G.ChatExpanderEnabled = false
_G.AutoEscudoEnabled = false

_G.UserIDs = {
    AdminIDs = {9177925426, 9282585716, 3353792064, 5461456521, 8455963707},
    BoosterIDs = {8212809004, 7438440733, 9177925426, 3525968404, 4288709134, 7805483633, 3353792064, 5461456521, 10957395264, 11075917323, 8455963707},
    EarlyAccessIDs = {7438440733, 8212809004, 9177925426, 3525968404, 4288709134, 7805483633, 3353792064, 5461456521, 10957395264, 11075917323, 8455963707}
}
_G.EarlyAccessEnabled = true

_G.TabIcons = {
    ["Hitbox"] = "rbxassetid://18834492738",
    ["Aimbot"] = "rbxassetid://18834492738",
    ["Visuals"] = "rbxassetid://18834492738",
    ["Fake reports"] = "rbxassetid://18834492738",
    ["Vantagens"] = "rbxassetid://18834492738",
    ["Player"] = "rbxassetid://18834492738",
    ["Configurações"] = "rbxassetid://18834492738",
}

function IsAdmin(userId)
    for _, id in ipairs(_G.UserIDs.AdminIDs) do if id == userId then return true end end
    return false
end
function IsBooster(userId)
    for _, id in ipairs(_G.UserIDs.BoosterIDs) do if id == userId then return true end end
    return false
end
function IsEarlyAccess(userId)
    for _, id in ipairs(_G.UserIDs.EarlyAccessIDs) do if id == userId then return true end end
    return false
end

-- ============================ ESTADO DO MENU ============================
local originalStates = {}
local specificPlayersTextboxes = {}
local aimbotPlayersTextboxes = {}
local selectedHitboxTeams = {} 
local connections = {} 
local espCache = {}
local chamHighlights = {}
local fakeEscudoClones = {}
local xrayParts = {}
local toggleColor = Color3.fromHex("#CFB08E")

local escudosBloqueio = {
    "Escudo [BPE]", "Escudo [BAC]", "Escudo [FER]", "Escudo [SSR]",
    "Escudo [RT]", "Escudo [EB]", "Escudo [BFE]", "Escudo [CIE]",
    "Escudo [BIP]", "Escudo [CIGS]"
}
local playersComEscudo = {}
local hideKeywords = {"..."}
local bolhaFrame = nil
local bolhaOpacity = 1.0
local draggingBolha = false
local bubbleDragging = false
_G.MasterSwitchCallback = nil

local MENU_WIDTH = 670
local MENU_HEIGHT = 400

-- ============================ SISTEMA DE SPOOFING (HOOK) ============================
local function isCallerGunScript()
    local success, trace = pcall(debug.traceback, nil, 3)
    if success and trace then
        if trace:find("GunSystemLocal") or trace:find("MobileType") or trace:find("v_u_4") or trace:find("v_u_22") then
            return true
        end
    end
    return false
end

if hookmetamethod and not _G.SpoofHooked then
    _G.SpoofHooked = true
    local oldIndex
    oldIndex = hookmetamethod(game, "__index", function(self, property)
        if not checkcaller() then
            if self == UIS then
                if _G.SpoofMode == "PC" then
                    if property == "TouchEnabled" then
                        if isCallerGunScript() then return oldIndex(self, property) end
                        return false
                    end
                    if property == "KeyboardEnabled" or property == "MouseEnabled" then return true end
                elseif _G.SpoofMode == "Mobile" then
                    if property == "TouchEnabled" then
                        if isCallerGunScript() then return oldIndex(self, property) end
                        return true
                    end
                    if property == "KeyboardEnabled" or property == "MouseEnabled" then return false end
                end
            end
            if self == GuiService and property == "IsTenFootInterface" then return false end
        end
        return oldIndex(self, property)
    end)
    local oldNamecall
    oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
        local method = getnamecallmethod()
        if not checkcaller() then
            if self == UIS then
                if method == "GetLastInputType" then
                    if _G.SpoofMode == "PC" then
                        if isCallerGunScript() then return oldNamecall(self, ...) end
                        return Enum.UserInputType.MouseButton1
                    elseif _G.SpoofMode == "Mobile" then
                        if isCallerGunScript() then return oldNamecall(self, ...) end
                        return Enum.UserInputType.Touch
                    end
                end
            end
        end
        return oldNamecall(self, ...)
    end)
end

-- ============================ SPOOF HUB (NOME, RANK, COR) ============================
local spoofHub = {
    originalName = jogador.Name,
    originalDisplay = jogador.DisplayName,
    fakeName = "",
    isNameActive = false,
    targetNameColor = nil,
}
local spoofOutrosData = {}

local function spoofHubTextContainsKeyword(text, keyword)
    if not text or not keyword or keyword == "" then return false end
    return string.find(string.lower(text), string.lower(keyword), 1, true) ~= nil
end

local function spoofHubSafeReplaceText(parent, original, replacement, maxDepth)
    if not original or original == "" then return end
    local stack = { {parent, 0} }
    while #stack > 0 do
        local item, depth = stack[#stack][1], stack[#stack][2]
        stack[#stack] = nil
        if depth > maxDepth then continue end
        if item:IsA("TextLabel") or item:IsA("TextButton") or item:IsA("TextBox") then
            local text = item.Text
            if text and text:find(original, 1, true) then
                item.Text = text:gsub(original, replacement)
            end
        end
        for _, child in ipairs(item:GetChildren()) do
            stack[#stack + 1] = {child, depth + 1}
        end
    end
end

local function spoofHubSafeApplyColor(parent, targetName, color, maxDepth)
    if not color or targetName == "" or targetName == nil then return end
    local stack = { {parent, 0} }
    while #stack > 0 do
        local item, depth = stack[#stack][1], stack[#stack][2]
        stack[#stack] = nil
        if depth > maxDepth then continue end
        if item:IsA("TextLabel") or item:IsA("TextButton") or item:IsA("TextBox") then
            if item.Text and item.Text:find(targetName, 1, true) then
                item.TextColor3 = color
            end
        end
        for _, child in ipairs(item:GetChildren()) do
            stack[#stack + 1] = {child, depth + 1}
        end
    end
end

function spoofHubUpdateNameAndColor()
    local currentName = spoofHub.isNameActive and spoofHub.fakeName or spoofHub.originalName
    local playerGui = jogador:FindFirstChild("PlayerGui")
    if playerGui then
        if spoofHub.isNameActive then
            spoofHubSafeReplaceText(playerGui, spoofHub.originalName, spoofHub.fakeName, 30)
            spoofHubSafeReplaceText(playerGui, spoofHub.originalDisplay, spoofHub.fakeName, 30)
        elseif spoofHub.fakeName ~= "" then
            spoofHubSafeReplaceText(playerGui, spoofHub.fakeName, spoofHub.originalName, 30)
            spoofHubSafeReplaceText(playerGui, spoofHub.fakeName, spoofHub.originalDisplay, 30)
        end
        if spoofHub.targetNameColor then
            spoofHubSafeApplyColor(playerGui, currentName, spoofHub.targetNameColor, 30)
        end
    end
    pcall(function()
        local playerList = CoreGui:FindFirstChild("PlayerList")
        if playerList then
            if spoofHub.isNameActive then
                spoofHubSafeReplaceText(playerList, spoofHub.originalName, spoofHub.fakeName, 20)
                spoofHubSafeReplaceText(playerList, spoofHub.originalDisplay, spoofHub.fakeName, 20)
            elseif spoofHub.fakeName ~= "" then
                spoofHubSafeReplaceText(playerList, spoofHub.fakeName, spoofHub.originalName, 20)
                spoofHubSafeReplaceText(playerList, spoofHub.fakeName, spoofHub.originalDisplay, 20)
            end
            if spoofHub.targetNameColor then
                spoofHubSafeApplyColor(playerList, currentName, spoofHub.targetNameColor, 20)
            end
        end
    end)
    local character = jogador.Character
    if character then
        local head = character:FindFirstChild("Head")
        if head then
            for _, child in ipairs(head:GetChildren()) do
                if child:IsA("BillboardGui") then
                    if spoofHub.isNameActive then
                        spoofHubSafeReplaceText(child, spoofHub.originalName, spoofHub.fakeName, 10)
                        spoofHubSafeReplaceText(child, spoofHub.originalDisplay, spoofHub.fakeName, 10)
                    elseif spoofHub.fakeName ~= "" then
                        spoofHubSafeReplaceText(child, spoofHub.fakeName, spoofHub.originalName, 10)
                        spoofHubSafeReplaceText(child, spoofHub.fakeName, spoofHub.originalDisplay, 10)
                    end
                    if spoofHub.targetNameColor then
                        spoofHubSafeApplyColor(child, currentName, spoofHub.targetNameColor, 10)
                    end
                end
            end
        end
    end
end

-- ============================ SPOOF OUTROS ============================
local function spoofOutrosGetData(targetPlayer)
    local data = spoofOutrosData[targetPlayer]
    if not data then
        data = {
            originalName = targetPlayer.Name,
            originalDisplay = targetPlayer.DisplayName,
            fakeName = "",
            isNameActive = false,
            targetNameColor = nil,
            originalRank = "",
            fakeRank = "",
            isRankActive = false,
            originalDivision = "",
            fakeDivision = "",
            isDivisionActive = false,
            rankModifiedLabels = {},
            divisionModifiedLabels = {},
        }
        spoofOutrosData[targetPlayer] = data
    end
    return data
end

local function spoofOutrosSafeReplaceText(parent, original, replacement, maxDepth)
    if not original or original == "" then return end
    local stack = { {parent, 0} }
    while #stack > 0 do
        local item, depth = stack[#stack][1], stack[#stack][2]
        stack[#stack] = nil
        if depth > maxDepth then continue end
        if item:IsA("TextLabel") or item:IsA("TextButton") or item:IsA("TextBox") then
            local text = item.Text
            if text and text:find(original, 1, true) then
                item.Text = text:gsub(original, replacement)
            end
        end
        for _, child in ipairs(item:GetChildren()) do
            stack[#stack + 1] = {child, depth + 1}
        end
    end
end

local function spoofOutrosSafeApplyColor(parent, targetName, color, maxDepth)
    if not color or targetName == "" or targetName == nil then return end
    local stack = { {parent, 0} }
    while #stack > 0 do
        local item, depth = stack[#stack][1], stack[#stack][2]
        stack[#stack] = nil
        if depth > maxDepth then continue end
        if item:IsA("TextLabel") or item:IsA("TextButton") or item:IsA("TextBox") then
            if item.Text and item.Text:find(targetName, 1, true) then
                item.TextColor3 = color
            end
        end
        for _, child in ipairs(item:GetChildren()) do
            stack[#stack + 1] = {child, depth + 1}
        end
    end
end

local function spoofOutrosTextContainsKeyword(text, keyword)
    if not text or not keyword or keyword == "" then return false end
    return string.find(string.lower(text), string.lower(keyword), 1, true) ~= nil
end

function spoofOutrosUpdateTarget(targetPlayer)
    local data = spoofOutrosGetData(targetPlayer)
    local playerGui = targetPlayer:FindFirstChild("PlayerGui")
    local char = targetPlayer.Character

    local currentName = data.isNameActive and data.fakeName or data.originalName
    if playerGui then
        if data.isNameActive then
            spoofOutrosSafeReplaceText(playerGui, data.originalName, data.fakeName, 30)
            spoofOutrosSafeReplaceText(playerGui, data.originalDisplay, data.fakeName, 30)
        elseif data.fakeName ~= "" then
            spoofOutrosSafeReplaceText(playerGui, data.fakeName, data.originalName, 30)
            spoofOutrosSafeReplaceText(playerGui, data.fakeName, data.originalDisplay, 30)
        end
        if data.targetNameColor then
            spoofOutrosSafeApplyColor(playerGui, currentName, data.targetNameColor, 30)
        end
    end
    pcall(function()
        local playerList = CoreGui:FindFirstChild("PlayerList")
        if playerList then
            if data.isNameActive then
                spoofOutrosSafeReplaceText(playerList, data.originalName, data.fakeName, 20)
                spoofOutrosSafeReplaceText(playerList, data.originalDisplay, data.fakeName, 20)
            elseif data.fakeName ~= "" then
                spoofOutrosSafeReplaceText(playerList, data.fakeName, data.originalName, 20)
                spoofOutrosSafeReplaceText(playerList, data.fakeName, data.originalDisplay, 20)
            end
            if data.targetNameColor then
                spoofOutrosSafeApplyColor(playerList, currentName, data.targetNameColor, 20)
            end
        end
    end)
    if char and char:FindFirstChild("Head") then
        for _, child in ipairs(char.Head:GetChildren()) do
            if child:IsA("BillboardGui") then
                if data.isNameActive then
                    spoofOutrosSafeReplaceText(child, data.originalName, data.fakeName, 10)
                    spoofOutrosSafeReplaceText(child, data.originalDisplay, data.fakeName, 10)
                elseif data.fakeName ~= "" then
                    spoofOutrosSafeReplaceText(child, data.fakeName, data.originalName, 10)
                    spoofOutrosSafeReplaceText(child, data.fakeName, data.originalDisplay, 10)
                end
                if data.targetNameColor then
                    spoofOutrosSafeApplyColor(child, currentName, data.targetNameColor, 10)
                end
            end
        end
    end

    for _, entry in ipairs(data.rankModifiedLabels) do
        if entry.label and entry.label.Parent then entry.label.Text = entry.originalText end
    end
    data.rankModifiedLabels = {}
    if data.isRankActive and data.originalRank ~= "" and data.fakeRank ~= "" then
        local targets = {}
        if playerGui then table.insert(targets, {playerGui, 30}) end
        pcall(function() local playerList = CoreGui:FindFirstChild("PlayerList") if playerList then table.insert(targets, {playerList, 20}) end end)
        if char and char:FindFirstChild("Head") then
            for _, child in ipairs(char.Head:GetChildren()) do
                if child:IsA("BillboardGui") then table.insert(targets, {child, 10}) end
            end
        end
        for _, target in ipairs(targets) do
            local stack = { {target[1], 0} }
            while #stack > 0 do
                local item, depth = stack[#stack][1], stack[#stack][2]
                stack[#stack] = nil
                if depth > target[2] then continue end
                if item:IsA("TextLabel") or item:IsA("TextButton") or item:IsA("TextBox") then
                    local text = item.Text
                    if text and spoofOutrosTextContainsKeyword(text, data.originalRank) then
                        table.insert(data.rankModifiedLabels, {label = item, originalText = text})
                        item.Text = data.fakeRank
                    end
                end
                for _, child in ipairs(item:GetChildren()) do stack[#stack + 1] = {child, depth + 1} end
            end
        end
    end

    for _, entry in ipairs(data.divisionModifiedLabels) do
        if entry.label and entry.label.Parent then entry.label.Text = entry.originalText end
    end
    data.divisionModifiedLabels = {}
    if data.isDivisionActive and data.originalDivision ~= "" and data.fakeDivision ~= "" then
        local targets = {}
        if playerGui then table.insert(targets, {playerGui, 30}) end
        pcall(function() local playerList = CoreGui:FindFirstChild("PlayerList") if playerList then table.insert(targets, {playerList, 20}) end end)
        if char and char:FindFirstChild("Head") then
            for _, child in ipairs(char.Head:GetChildren()) do
                if child:IsA("BillboardGui") then table.insert(targets, {child, 10}) end
            end
        end
        for _, target in ipairs(targets) do
            local stack = { {target[1], 0} }
            while #stack > 0 do
                local item, depth = stack[#stack][1], stack[#stack][2]
                stack[#stack] = nil
                if depth > target[2] then continue end
                if item:IsA("TextLabel") or item:IsA("TextButton") or item:IsA("TextBox") then
                    local text = item.Text
                    if text and spoofOutrosTextContainsKeyword(text, data.originalDivision) then
                        table.insert(data.divisionModifiedLabels, {label = item, originalText = text})
                        item.Text = data.fakeDivision
                    end
                end
                for _, child in ipairs(item:GetChildren()) do stack[#stack + 1] = {child, depth + 1} end
            end
        end
    end
end

function spoofOutrosUpdateAll()
    for target, data in pairs(spoofOutrosData) do
        if data.isNameActive or data.isRankActive or data.isDivisionActive or data.targetNameColor then
            spoofOutrosUpdateTarget(target)
        end
    end
end

-- ============================ ANTI AFK ============================
local afkConnection = nil
local function toggleAntiAFK(state)
    _G.AntiAFKEnabled = state
    if state then
        local AFKRemote = ReplicatedStorage:FindFirstChild("Assets")
        if AFKRemote then AFKRemote = AFKRemote:FindFirstChild("Remotes") if AFKRemote then AFKRemote = AFKRemote:FindFirstChild("AFK") end end
        local lastFire = 0
        afkConnection = RunService.Heartbeat:Connect(function()
            local now = tick()
            if now - lastFire > 10 + math.random(0, 5) then
                if AFKRemote then AFKRemote:FireServer(false) end
                lastFire = now
            end
        end)
        UIS.WindowFocusReleased:Connect(function() if AFKRemote then AFKRemote:FireServer(false) end end)
        UIS.WindowFocused:Connect(function() if AFKRemote then AFKRemote:FireServer(false) end end)
    else
        if afkConnection then afkConnection:Disconnect(); afkConnection = nil end
    end
end

-- ============================ FARDAMENTOS VISUAIS ============================
local FARDAMENTOS_VISUAIS = {
    ["EB"] = {
        { Rank = 1,  Shirt = 5038649819,  Pants = 113101496205148 },
        { Rank = 2,  Shirt = 5038194001,  Pants = 113101496205148 },
        { Rank = 3,  Shirt = 5038197879,  Pants = 113101496205148 },
        { Rank = 4,  Shirt = 5038213389,  Pants = 113101496205148 },
        { Rank = 5,  Shirt = 5038223030,  Pants = 113101496205148 },
        { Rank = 6,  Shirt = 5038244372,  Pants = 113101496205148 },
        { Rank = 7,  Shirt = 5038562192,  Pants = 113101496205148 },
        { Rank = 8,  Shirt = 5038256424,  Pants = 113101496205148 },
        { Rank = 9,  Shirt = 5038256424,  Pants = 113101496205148 },
        { Rank = 10, Shirt = 5038264649,  Pants = 113101496205148 },
        { Rank = 11, Shirt = 5038269924,  Pants = 113101496205148 },
        { Rank = 12, Shirt = 5038279794,  Pants = 113101496205148 },
        { Rank = 13, Shirt = 5038285121,  Pants = 113101496205148 },
        { Rank = 14, Shirt = 5038288994,  Pants = 113101496205148 },
        { Rank = 15, Shirt = 5038295966,  Pants = 113101496205148 },
        { Rank = 16, Shirt = 5038299507,  Pants = 113101496205148 },
        { Rank = 17, Shirt = 5038299507,  Pants = 113101496205148 },
        { Rank = 18, Shirt = 5038565082,  Pants = 113101496205148 },
        { Rank = 19, Shirt = 5038563411,  Pants = 113101496205148 },
    },
    ["EB Divisões"] = {
        BAC  = { Shirt = 16615779632, Pants = 16615537265 },
        BFE  = { Shirt = 13142148650, Pants = 13432986760 },
        BPE  = { Shirt = 5051702886,  Pants = 5051700771 },
        CIE  = { Shirt = 134738967132314, Pants = 124744825677763 },
        BIP  = { Shirt = 15923783247, Pants = 15923194017 },
        CIGS = { Shirt = 16053720696, Pants = 16053726029 },
    },
    ["RT"] = {
        { Rank = 1,  Shirt = 11205190219, Pants = 10516869957 },
        { Rank = 2,  Shirt = 11205433746, Pants = 10516869957 },
        { Rank = 3,  Shirt = 11205375462, Pants = 10516869957 },
        { Rank = 4,  Shirt = 11205331990, Pants = 10516869957 },
        { Rank = 5,  Shirt = 11205433746, Pants = 10516869957 },
        { Rank = 6,  Shirt = 11205482353, Pants = 10516869957 },
        { Rank = 7,  Shirt = 11205032320, Pants = 10516869957 },
        { Rank = 17, Shirt = 11205032320, Pants = 10516869957 },
        { Rank = 18, Shirt = 11204913706, Pants = 10516869957 },
    },
    ["RT Divisões"] = {
        FER = { Shirt = 14183537660, Pants = 14183546942 },
        SSR = { Shirt = 15129901243, Pants = 15129626161 },
    },
    ["AL"] = {
        { Rank = 1,   Shirt = 14125588170 },
        { Rank = 2,   Shirt = 14125588170 },
        { Rank = 3,   Shirt = 14125588170 },
        { Rank = 4,   Shirt = 14125588170 },
        { Rank = 5,   Shirt = 14125588170 },
        { Rank = 6,   Shirt = 14125314532 },
        { Rank = 7,   Shirt = 14125314532 },
        { Rank = 8,   Shirt = 14125314532 },
        { Rank = 9,   Shirt = 14125314532 },
        { Rank = 10,  Shirt = 14125314532 },
        { Rank = 20,  Shirt = 14125314532 },
        { Rank = 22,  Shirt = 14125314532 },
        { Rank = 80,  Shirt = 14143107624 },
        { Rank = 100, Shirt = 14143107624 },
    },
    ["AL Divisões"] = {
        PCA = { Shirt = 15490598660, Pants = 13034416270 },
        SCA = { Shirt = 17486469507, Pants = 17486474024 },
    },
}

local function equiparFardaVisual(character, shirtID, pantsID)
    if not character then return end
    for _, item in ipairs(character:GetChildren()) do
        if item:IsA("Shirt") or item:IsA("Pants") then item:Destroy() end
    end
    if shirtID then
        local shirt = Instance.new("Shirt")
        shirt.ShirtTemplate = "rbxassetid://" .. shirtID
        shirt.Parent = character
    end
    if pantsID then
        local pants = Instance.new("Pants")
        pants.PantsTemplate = "rbxassetid://" .. pantsID
        pants.Parent = character
    end
end

-- ============================ NOVO MENU (BIBLIOTECA) ============================
local cor = Color3.fromHex
local CARTAO, ESCURO, ATIVO, DESTAQUE =
    cor("#360A0C"), cor("#2B090B"), cor("#4A1A20"), cor("#E5353F")
local BRANCO, CINZA = cor("#EEEEEE"), cor("#B9A9AB")

local function criar(classe, props, pai)
    local o = Instance.new(classe)
    for k, v in pairs(props) do o[k] = v end
    o.Parent = pai
    return o
end

local function canto(o)
    criar("UICorner", { CornerRadius = UDim.new(0, 8) }, o)
    return o
end

local function caixa(classe, x, y, w, h, fundo, pai)
    local p = {
        Position = UDim2.fromOffset(x, y),
        Size = UDim2.fromOffset(w, h),
        BorderSizePixel = 0,
        BackgroundColor3 = fundo or CARTAO,
        BackgroundTransparency = (fundo == false) and 1 or 0,
    }
    if fundo == false then p.BackgroundColor3 = CARTAO end
    if classe ~= "Frame" and classe ~= "ScrollingFrame" and classe ~= "ImageLabel" then
        p.Text       = ""
        p.TextColor3 = BRANCO
        p.TextSize   = 14
        p.Font       = Enum.Font.BuilderSansMedium
        p.TextTruncate = Enum.TextTruncate.AtEnd
    end
    return canto(criar(classe, p, pai))
end

local function texto(t, x, y, w, h, pai, tam, c)
    local l = caixa("TextLabel", x, y, w, h, false, pai)
    l.Text = t
    l.TextSize = tam or 14
    l.TextColor3 = c or BRANCO
    l.TextXAlignment = Enum.TextXAlignment.Left
    return l
end

local function lista(x, y, w, h, pai)
    local s = caixa("ScrollingFrame", x, y, w, h, false, pai)
    s.CanvasSize = UDim2.new()
    s.AutomaticCanvasSize = Enum.AutomaticSize.Y
    s.ScrollBarThickness = 3
    criar("UIListLayout", {
        Padding = UDim.new(0, 6),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, s)
    return s
end

local function pressionou(i)
    return i.UserInputType == Enum.UserInputType.MouseButton1
        or i.UserInputType == Enum.UserInputType.Touch
end

local function moveu(i)
    return i.UserInputType == Enum.UserInputType.MouseMovement
        or i.UserInputType == Enum.UserInputType.Touch
end

local function registrar(colecao, item)
    table.insert(colecao, item)
    item.obj.LayoutOrder = #colecao

    local function renumerar()
        for i, v in ipairs(colecao) do v.obj.LayoutOrder = i end
    end

    function item:Remover()
        local i = table.find(colecao, self)
        if i then
            table.remove(colecao, i)
            self.obj:Destroy()
            renumerar()
        end
    end

    function item:Mover(posicao)
        local i = table.find(colecao, self)
        if i then
            table.remove(colecao, i)
            table.insert(colecao, math.clamp(posicao, 1, #colecao + 1), self)
            renumerar()
        end
    end

    return item
end

local Biblioteca = {}

function Biblioteca:CreateWindow(titulo)
    local conexoes, categorias, atual = {}, {}, nil
    local function ligar(sinal, fn)
        table.insert(conexoes, sinal:Connect(fn))
    end

    local function obterParent()
        if type(gethui) == "function" then
            local ok, hui = pcall(gethui)
            if ok and hui then return hui end
        end
        if type(get_hidden_gui) == "function" then
            local ok, hui = pcall(get_hidden_gui)
            if ok and hui then return hui end
        end
        local ok = pcall(function() return CoreGui:GetChildren() end)
        if ok then return CoreGui end
        return jogador:WaitForChild("PlayerGui")
    end

    local gui = criar("ScreenGui", {
        Name = "MeuMenu",
        ResetOnSpawn = false,
        DisplayOrder = 999,
        IgnoreGuiInset = true,
    }, obterParent())

    if type(syn) == "table" and type(syn.protect_gui) == "function" then
        pcall(syn.protect_gui, gui)
    elseif type(protectgui) == "function" then
        pcall(protectgui, gui)
    elseif type(protect_gui) == "function" then
        pcall(protect_gui, gui)
    end

    local janela = caixa("Frame", 0, 0, 720, 450, cor("#2A0A10"), gui)
    janela.AnchorPoint = Vector2.new(0.5, 0.5)
    janela.Position    = UDim2.fromScale(0.5, 0.5)
    janela.BackgroundTransparency = 0.9
    janela.Active = true
    criar("UIStroke", { Color = cor("#8A1620"), Thickness = 1.5 }, janela)
    criar("UIScale", {}, janela).Name = "Escala"
    local escala = janela:FindFirstChild("Escala")

    local tela = workspace.CurrentCamera
    local function ajustar()
        escala.Scale = math.min(1,
            tela.ViewportSize.X * 0.95 / 720,
            tela.ViewportSize.Y * 0.85 / 450)
    end
    ajustar()
    ligar(tela:GetPropertyChangedSignal("ViewportSize"), ajustar)

    local topo = caixa("Frame", 0, 0, 720, 48, false, janela)
    topo.Active = true
    texto(titulo, 290, 0, 200, 48, topo, 19)
    caixa("Frame", 6, 48, 708, 1, cor("#8A1620"), janela)

    local function botaoTopo(t, x)
        local b = caixa("TextButton", x, 8, 32, 32, false, topo)
        b.Text, b.TextSize = t, 20
        return b
    end
    botaoTopo("⚙", 592)
    local minimizar, fechar = botaoTopo("—", 634), botaoTopo("X", 676)

    local abrir = caixa("TextButton", 12, 120, 70, 34, CARTAO, gui)
    abrir.Text = "Menu"
    abrir.Visible = false

    minimizar.Activated:Connect(function()
        janela.Visible, abrir.Visible = false, true
    end)
    abrir.Activated:Connect(function()
        janela.Visible, abrir.Visible = true, false
    end)
    fechar.Activated:Connect(function()
        for _, c in ipairs(conexoes) do c:Disconnect() end
        gui:Destroy()
    end)

    local arrasto, inicio, origem
    ligar(topo.InputBegan, function(i)
        if pressionou(i) then
            arrasto, inicio, origem = true, i.Position, janela.Position
        end
    end)
    ligar(UIS.InputChanged, function(i)
        if arrasto and moveu(i) then
            local d = i.Position - inicio
            janela.Position = origem + UDim2.fromOffset(d.X, d.Y)
        end
    end)
    ligar(UIS.InputEnded, function(i)
        if pressionou(i) then arrasto = false end
    end)

    local lado = caixa("Frame", 10, 58, 172, 382, cor("#3A2A32"), janela)
    lado.BackgroundTransparency = 0.08

    local busca = caixa("TextBox", 8, 8, 156, 30, ESCURO, lado)
    busca.PlaceholderText = "Pesquisar tudo..."
    busca.ClearTextOnFocus = false

    local menu = lista(8, 44, 156, 220, lado)

    local perfil = caixa("Frame", 8, 270, 156, 104, CARTAO, lado)
    local foto = caixa("ImageLabel", 8, 8, 40, 40, ATIVO, perfil)
    task.spawn(function()
        local ok, img = pcall(Players.GetUserThumbnailAsync, Players,
            jogador.UserId, Enum.ThumbnailType.HeadShot,
            Enum.ThumbnailSize.Size100x100)
        if ok and img then foto.Image = img end
    end)
    texto(jogador.DisplayName, 56, 8, 94, 20, perfil)
    texto("@" .. jogador.Name, 56, 28, 94, 20, perfil, 12, CINZA)
    texto("ID: " .. jogador.UserId, 8, 56, 140, 18, perfil, 12, CINZA)
    texto("● Online", 8, 78, 140, 18, perfil, 13, cor("#4ADE80"))

    local area = caixa("Frame", 194, 58, 516, 382, cor("#2E171A"), janela)
    area.BackgroundTransparency = 0.18
    local cabecalho = texto("", 14, 6, 480, 30, area, 20)
    local filtro = caixa("TextBox", 10, 40, 496, 32, ESCURO, area)
    filtro.PlaceholderText = "Pesquisar nesta categoria..."
    filtro.ClearTextOnFocus = false

    local function filtrar()
        if not atual then return end
        for _, item in ipairs(atual.itens) do
            item.obj.Visible = item.nome:lower():find(filtro.Text:lower(), 1, true) ~= nil
        end
    end

    local function selecionar(cat)
        atual = cat
        for _, c in ipairs(categorias) do
            c.pagina.Visible = (c == cat)
            c.obj.BackgroundTransparency = (c == cat) and 0 or 1
        end
        cabecalho.Text = cat and cat.nome or ""
        filtrar()
    end

    ligar(filtro:GetPropertyChangedSignal("Text"), filtrar)
    ligar(busca:GetPropertyChangedSignal("Text"), function()
        for _, c in ipairs(categorias) do
            c.obj.Visible = c.nome:lower():find(busca.Text:lower(), 1, true) ~= nil
        end
    end)

    local Janela = {}

    function Janela:CreateTab(nome)
        local botao = caixa("TextButton", 0, 0, 150, 34, ATIVO, menu)
        botao.Text = nome
        botao.BackgroundTransparency = 1

        local Tab = registrar(categorias, { obj = botao, nome = nome, itens = {} })
        Tab.pagina = lista(10, 80, 496, 292, area)
        Tab.pagina.Visible = false

        botao.Activated:Connect(function() selecionar(Tab) end)

        local removerBotao = Tab.Remover
        function Tab:Remover()
            removerBotao(self)
            self.pagina:Destroy()
            if atual == self then selecionar(categorias[1]) end
        end

        local function item(nomeItem, altura)
            local f = caixa("Frame", 0, 0, 488, altura, CARTAO, Tab.pagina)
            f.ClipsDescendants = true
            return registrar(Tab.itens, { obj = f, nome = nomeItem }), f
        end

        function Tab:AddLabel(t)
            local it, f = item(t, 36)
            texto(t, 12, 0, 464, 36, f, 14, CINZA)
            return it
        end

        function Tab:AddButton(t, fn)
            local it, f = item(t, 42)
            local b = caixa("TextButton", 0, 0, 488, 42, DESTAQUE, f)
            b.Text = t
            b.Activated:Connect(function() if fn then fn() end end)
            return it
        end

        function Tab:AddToggle(t, estado, fn)
            local it, f = item(t, 48)
            texto(t, 12, 0, 390, 48, f)
            local b = caixa("TextButton", 420, 11, 54, 26, ESCURO, f)
            local function pintar()
                b.Text = estado and "ON" or "OFF"
                b.BackgroundColor3 = estado and DESTAQUE or ESCURO
            end
            b.Activated:Connect(function()
                estado = not estado
                pintar()
                if fn then fn(estado) end
            end)
            pintar()
            return it
        end

        function Tab:AddSlider(t, min, max, valor, fn)
            local it, f = item(t, 56)
            local rotulo = texto(t .. ": " .. valor, 12, 4, 464, 24, f)
            local trilho = caixa("Frame", 12, 32, 464, 14, ESCURO, f)
            local barra  = caixa("Frame", 0, 0, 0, 14, DESTAQUE, trilho)
            barra.Size = UDim2.fromScale((valor - min) / (max - min), 1)

            local puxando = false
            local function atualizar(i)
                local p = math.clamp((i.Position.X - trilho.AbsolutePosition.X) / trilho.AbsoluteSize.X, 0, 1)
                local v = math.floor(min + (max - min) * p + 0.5)
                barra.Size   = UDim2.fromScale(p, 1)
                rotulo.Text  = t .. ": " .. v
                if fn then fn(v) end
            end

            ligar(trilho.InputBegan, function(i)
                if pressionou(i) then
                    puxando = true
                    Tab.pagina.ScrollingEnabled = false
                    atualizar(i)
                end
            end)
            ligar(UIS.InputChanged, function(i)
                if puxando and moveu(i) then atualizar(i) end
            end)
            ligar(UIS.InputEnded, function(i)
                if puxando and pressionou(i) then
                    puxando = false
                    Tab.pagina.ScrollingEnabled = true
                end
            end)
            return it
        end

        function Tab:AddTextBox(t, fn)
            local it, f = item(t, 48)
            local c = caixa("TextBox", 8, 8, 472, 32, ESCURO, f)
            c.PlaceholderText = t
            c.ClearTextOnFocus = false
            c.FocusLost:Connect(function() if fn then fn(c.Text) end end)
            return it
        end

        function Tab:AddDropdown(t, opcoes, fn)
            local it, f = item(t, 42)
            local topoLista = caixa("TextButton", 0, 0, 488, 42, CARTAO, f)
            topoLista.Text = t .. "  ▼"
            local aberto = false
            local function alternar()
                aberto = not aberto
                f.Size = UDim2.fromOffset(488, aberto and 42 + #opcoes * 32 or 42)
            end
            topoLista.Activated:Connect(alternar)
            for i, op in ipairs(opcoes) do
                local b = caixa("TextButton", 8, 10 + i * 32, 472, 30, ESCURO, f)
                b.Text = op
                b.Activated:Connect(function()
                    topoLista.Text = t .. ": " .. op .. "  ▼"
                    alternar()
                    if fn then fn(op) end
                end)
            end
            return it
        end

        function Tab:AddCards(cartoes)
            local it, f = item("cartões", 90)
            f.BackgroundTransparency = 1
            for i, c in ipairs(cartoes) do
                local q = caixa("Frame", (i - 1) * 165, 0, 158, 90, CARTAO, f)
                caixa("Frame", 12, 12, 40, 4, cor(c.cor or "#E5353F"), q)
                texto(c.titulo, 12, 22, 134, 20, q, 13)
                texto(c.valor, 12, 46, 134, 30, q, 24)
            end
            return it
        end

        if not atual then selecionar(Tab) end
        return Tab
    end

    return Janela
end

-- ============================ KEY SYSTEM ============================
if IsAdmin(jogador.UserId) or IsBooster(jogador.UserId) then
    -- carregado abaixo, depois da definição de LoadWizzyHub
else
    local playerGui = jogador:WaitForChild("PlayerGui")
    local screenGui = Instance.new("ScreenGui"); screenGui.Name = "KeySystemUI"; screenGui.ResetOnSpawn = false; screenGui.Parent = playerGui
    local mainFrame = Instance.new("Frame"); mainFrame.Size = UDim2.new(0, 420, 0, 440); mainFrame.AnchorPoint = Vector2.new(0.5, 0.5); mainFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
    mainFrame.BackgroundColor3 = Color3.fromHex("#F1EDE5"); mainFrame.BorderSizePixel = 0; mainFrame.Parent = screenGui
    Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 8)
    local stroke = Instance.new("UIStroke"); stroke.Thickness = 1; stroke.Color = Color3.fromHex("#CFB08E"); stroke.Parent = mainFrame
    local topBar = Instance.new("Frame"); topBar.Size = UDim2.new(1, 0, 0, 50); topBar.BackgroundTransparency = 1; topBar.Parent = mainFrame
    local avatarImage = Instance.new("ImageLabel"); avatarImage.Size = UDim2.new(0, 34, 0, 34); avatarImage.Position = UDim2.new(0, 10, 0, 8); avatarImage.BackgroundColor3 = Color3.fromHex("#CFB08E"); avatarImage.Parent = topBar; Instance.new("UICorner", avatarImage).CornerRadius = UDim.new(1, 0)
    task.spawn(function() local c, r = Players:GetUserThumbnailAsync(jogador.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48); if r then avatarImage.Image = c end end)
    local displayName = Instance.new("TextLabel"); displayName.Size = UDim2.new(0, 150, 0, 20); displayName.Position = UDim2.new(0, 52, 0, 15); displayName.BackgroundTransparency = 1; displayName.Font = Enum.Font.SourceSansBold; displayName.Text = jogador.DisplayName; displayName.TextColor3 = Color3.fromHex("#000000"); displayName.TextSize = 14; displayName.TextXAlignment = Enum.TextXAlignment.Left; displayName.Parent = topBar
    local closeBtn = Instance.new("TextButton"); closeBtn.Size = UDim2.new(0, 26, 0, 26); closeBtn.Position = UDim2.new(1, -36, 0, 12); closeBtn.BackgroundColor3 = Color3.fromHex("#CFB08E"); closeBtn.Font = Enum.Font.SourceSansBold; closeBtn.Text = "×"; closeBtn.TextColor3 = Color3.fromHex("#000000"); closeBtn.TextSize = 16; closeBtn.Parent = topBar; Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 6)
    closeBtn.MouseButton1Click:Connect(function() screenGui:Destroy() end)
    local minimizeBtn = Instance.new("TextButton"); minimizeBtn.Size = UDim2.new(0, 26, 0, 26); minimizeBtn.Position = UDim2.new(1, -68, 0, 12); minimizeBtn.BackgroundColor3 = Color3.fromHex("#CFB08E"); minimizeBtn.Font = Enum.Font.SourceSansBold; minimizeBtn.Text = "−"; minimizeBtn.TextColor3 = Color3.fromHex("#000000"); minimizeBtn.TextSize = 16; minimizeBtn.Parent = topBar; Instance.new("UICorner", minimizeBtn).CornerRadius = UDim.new(0, 6)
    local isMinimized = false; local contentArea = nil
    minimizeBtn.MouseButton1Click:Connect(function() isMinimized = not isMinimized; if isMinimized then mainFrame.Size = UDim2.new(0, 420, 0, 50); minimizeBtn.Text = "+"; if contentArea then contentArea.Visible = false end else mainFrame.Size = UDim2.new(0, 420, 0, 440); minimizeBtn.Text = "−"; if contentArea then contentArea.Visible = true end end end)
    local dragStart, frameStart, dragging
    topBar.InputBegan:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = true; dragStart = input.Position; frameStart = mainFrame.Position; input.Changed:Connect(function() if input.UserInputState == Enum.UserInputState.End then dragging = false end end) end end)
    UIS.InputChanged:Connect(function(input) if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then local delta = input.Position - dragStart; mainFrame.Position = UDim2.new(frameStart.X.Scale, frameStart.X.Offset + delta.X, frameStart.Y.Scale, frameStart.Y.Offset + delta.Y) end end)
    local separator = Instance.new("Frame"); separator.Size = UDim2.new(1, 0, 0, 1); separator.Position = UDim2.new(0, 0, 0, 50); separator.BackgroundColor3 = Color3.fromHex("#CFB08E"); separator.Parent = mainFrame
    local tabContainer = Instance.new("Frame"); tabContainer.Size = UDim2.new(1, 0, 0, 30); tabContainer.Position = UDim2.new(0, 0, 0, 55); tabContainer.BackgroundTransparency = 1; tabContainer.Parent = mainFrame
    local function createTab(name, positionX) local tab = Instance.new("TextButton"); tab.Size = UDim2.new(0, 80, 0, 28); tab.Position = UDim2.new(0, positionX, 0, 0); tab.BackgroundTransparency = 1; tab.Font = Enum.Font.SourceSansBold; tab.Text = name; tab.TextColor3 = Color3.fromHex("#000000"); tab.TextSize = 16; tab.TextXAlignment = Enum.TextXAlignment.Center; tab.Parent = tabContainer; local underline = Instance.new("Frame"); underline.Size = UDim2.new(1, 0, 0, 2); underline.Position = UDim2.new(0, 0, 1, 0); underline.BackgroundColor3 = Color3.fromHex("#CFB08E"); underline.Visible = false; underline.Parent = tab; return tab, underline end
    local totalTabsWidth = 80 + 30 + 80; local startX = (420 - totalTabsWidth) / 2
    local chaveTab, chaveUnderline = createTab("Chave", startX); local infoTab, infoUnderline = createTab("Informações", startX + 80 + 30)
    chaveTab.TextColor3 = Color3.fromHex("#000000"); chaveUnderline.Visible = true; infoTab.TextColor3 = Color3.fromHex("#666666"); infoUnderline.Visible = false
    contentArea = Instance.new("Frame"); contentArea.Size = UDim2.new(1, 0, 1, -90); contentArea.Position = UDim2.new(0, 0, 0, 90); contentArea.BackgroundTransparency = 1; contentArea.Parent = mainFrame
    local chaveContent = Instance.new("Frame"); chaveContent.Size = UDim2.new(1, 0, 1, 0); chaveContent.BackgroundTransparency = 1; chaveContent.Visible = true; chaveContent.Parent = contentArea
    local keyInput = Instance.new("TextBox"); keyInput.Size = UDim2.new(0.8, 0, 0, 40); keyInput.Position = UDim2.new(0.1, 0, 0, 15); keyInput.BackgroundColor3 = Color3.fromHex("#FFFFFF"); keyInput.BorderColor3 = Color3.fromHex("#CFB08E"); keyInput.BorderSizePixel = 2; keyInput.PlaceholderText = "Cole sua chave aqui..."; keyInput.PlaceholderColor3 = Color3.fromHex("#AAAAAA"); keyInput.Text = ""; keyInput.TextColor3 = Color3.fromHex("#000000"); keyInput.Font = Enum.Font.SourceSans; keyInput.TextSize = 16; keyInput.TextXAlignment = Enum.TextXAlignment.Left; keyInput.ClearTextOnFocus = false; keyInput.Parent = chaveContent; Instance.new("UICorner", keyInput).CornerRadius = UDim.new(0, 4)
    local statusLabel = Instance.new("TextLabel"); statusLabel.Size = UDim2.new(1, 0, 0, 20); statusLabel.Position = UDim2.new(0, 0, 0, 62); statusLabel.BackgroundTransparency = 1; statusLabel.Font = Enum.Font.SourceSans; statusLabel.Text = ""; statusLabel.TextColor3 = Color3.fromHex("#000000"); statusLabel.TextSize = 14; statusLabel.TextXAlignment = Enum.TextXAlignment.Center; statusLabel.Parent = chaveContent
    local buttonsContainer = Instance.new("Frame"); buttonsContainer.Size = UDim2.new(0.8, 0, 0, 40); buttonsContainer.Position = UDim2.new(0.1, 0, 0, 95); buttonsContainer.BackgroundTransparency = 1; buttonsContainer.Parent = chaveContent
    local function createButton(name, text, bgColor, parent, widthScale, posScale) local btn = Instance.new("TextButton"); btn.Size = UDim2.new(widthScale, 0, 1, 0); btn.Position = UDim2.new(posScale, 0, 0, 0); btn.BackgroundColor3 = bgColor; btn.Font = Enum.Font.SourceSansBold; btn.Text = text; btn.TextColor3 = Color3.fromHex("#000000"); btn.TextSize = 14; btn.Parent = parent; Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6); btn.MouseEnter:Connect(function() TweenService:Create(btn, TweenInfo.new(0.15), {BackgroundColor3 = bgColor:Lerp(Color3.fromHex("#000000"), 0.1)}):Play() end); btn.MouseLeave:Connect(function() TweenService:Create(btn, TweenInfo.new(0.15), {BackgroundColor3 = bgColor}):Play() end); btn.MouseButton1Down:Connect(function() TweenService:Create(btn, TweenInfo.new(0.1), {Size = UDim2.new(widthScale * 0.95, 0, 1, 0)}):Play() end); btn.MouseButton1Up:Connect(function() TweenService:Create(btn, TweenInfo.new(0.1), {Size = UDim2.new(widthScale, 0, 1, 0)}):Play() end); return btn end
    local getKeyBtn = createButton("GetKeyBtn", "Pegar chave", Color3.fromHex("#CFB08E"), buttonsContainer, 0.45, 0); local redeemBtn = createButton("RedeemBtn", "Resgatar", Color3.fromHex("#CFB08E"), buttonsContainer, 0.45, 0.55)
    getKeyBtn.MouseButton1Click:Connect(function() if setclipboard then setclipboard("https://discord.gg/KRKJVjG9uY") end end)
    redeemBtn.MouseButton1Click:Connect(function() local inputText = keyInput.Text; if inputText == "Se inscreve no canal uWazaaa" then screenGui:Destroy(); LoadWizzyHub() else statusLabel.Text = "❌ Chave inválida"; statusLabel.TextColor3 = Color3.fromHex("#FF3333") end end)
    local divider = Instance.new("Frame"); divider.Size = UDim2.new(0.9, 0, 0, 1); divider.Position = UDim2.new(0.05, 0, 0, 155); divider.BackgroundColor3 = Color3.fromHex("#CFB08E"); divider.Parent = chaveContent
    local ytArea = Instance.new("Frame"); ytArea.Size = UDim2.new(1, 0, 0, 80); ytArea.Position = UDim2.new(0, 0, 0, 170); ytArea.BackgroundTransparency = 1; ytArea.Parent = chaveContent
    local ytTitle = Instance.new("TextLabel"); ytTitle.Size = UDim2.new(1, 0, 0, 24); ytTitle.Position = UDim2.new(0, 0, 0, 0); ytTitle.BackgroundTransparency = 1; ytTitle.Font = Enum.Font.SourceSansBold; ytTitle.Text = "Inscreva-se no canal!"; ytTitle.TextColor3 = Color3.fromHex("#000000"); ytTitle.TextSize = 16; ytTitle.TextXAlignment = Enum.TextXAlignment.Center; ytTitle.Parent = ytArea
    local ytBtn = createButton("YoutubeBtn", "Youtube", Color3.fromHex("#FF0000"), ytArea, 0.5, 0.25); ytBtn.Size = UDim2.new(0.5, 0, 0, 36); ytBtn.Position = UDim2.new(0.25, 0, 0, 35); ytBtn.TextColor3 = Color3.fromHex("#FFFFFF")
    ytBtn.MouseButton1Click:Connect(function() if setclipboard then setclipboard("https://youtube.com/@uwazaaa") end end)
    local infoContent = Instance.new("Frame"); infoContent.Size = UDim2.new(1, 0, 1, 0); infoContent.BackgroundTransparency = 1; infoContent.Visible = false; infoContent.Parent = contentArea
    local infoTitle = Instance.new("TextLabel"); infoTitle.Size = UDim2.new(1, 0, 0, 30); infoTitle.Position = UDim2.new(0, 0, 0, 40); infoTitle.BackgroundTransparency = 1; infoTitle.Font = Enum.Font.SourceSansBold; infoTitle.Text = "Sobre o Sistema"; infoTitle.TextColor3 = Color3.fromHex("#000000"); infoTitle.TextSize = 18; infoTitle.Parent = infoContent
    local infoText = Instance.new("TextLabel"); infoText.Size = UDim2.new(1, 0, 0, 60); infoText.Position = UDim2.new(0, 0, 0, 80); infoText.BackgroundTransparency = 1; infoText.Font = Enum.Font.SourceSans; infoText.Text = "Versão 2.5.1\nSuporte: suporte@michigun.xyz"; infoText.TextColor3 = Color3.fromHex("#000000"); infoText.TextSize = 14; infoText.TextXAlignment = Enum.TextXAlignment.Center; infoText.TextWrapped = true; infoText.Parent = infoContent
    local function switchTab(activeTab, activeUnderline, inactiveTab, inactiveUnderline, showContent, hideContent) activeTab.TextColor3 = Color3.fromHex("#000000"); activeUnderline.Visible = true; inactiveTab.TextColor3 = Color3.fromHex("#666666"); inactiveUnderline.Visible = false; showContent.Visible = true; hideContent.Visible = false end
    chaveTab.MouseButton1Click:Connect(function() switchTab(chaveTab, chaveUnderline, infoTab, infoUnderline, chaveContent, infoContent) end)
    infoTab.MouseButton1Click:Connect(function() switchTab(infoTab, infoUnderline, chaveTab, chaveUnderline, infoContent, chaveContent) end)
end

-- ============================ LOAD WIZZY HUB ============================
local function LoadWizzyHub()
    if _G.CheatMenuLoaded then return end
    _G.CheatMenuLoaded = true

    -- ==========================================
    -- 1. ABA HITBOX
    -- ==========================================
    local teamNames = {}
    for _, team in ipairs(Teams:GetTeams()) do table.insert(teamNames, team.Name) end

    -- ==========================================
    -- 2. LÓGICA DOS CHEATS (RenderStepped)
    -- ==========================================
    local function CreateESPObj()
        local e = { Box = Drawing.new("Square"), HealthBg = Drawing.new("Line"), Health = Drawing.new("Line"), Tracer = Drawing.new("Line"), Name = Drawing.new("Text") }
        e.Box.Thickness = 1.5; e.Box.Filled = false; e.HealthBg.Thickness = 3; e.HealthBg.Color = Color3.fromRGB(0,0,0); e.Health.Thickness = 1.5; e.Health.Color = Color3.fromRGB(0,255,0); e.Tracer.Thickness = 1.5; e.Name.Size = 18; e.Name.Center = true; e.Name.Outline = true; e.Name.Color = Color3.fromRGB(255,255,255); return e
    end

    local function isTargetVisible(targetPosition)
        if not _G.AimbotConfig.WallCheck then return true end
        local cameraPos = Camera.CFrame.Position; local direction = (targetPosition - cameraPos).Unit; local distance = (targetPosition - cameraPos).Magnitude
        local raycastParams = RaycastParams.new(); raycastParams.FilterType = Enum.RaycastFilterType.Blacklist; raycastParams.FilterDescendantsInstances = {jogador.Character}
        local raycastResult = workspace:Raycast(cameraPos, direction * distance, raycastParams)
        if not raycastResult then return true end
        local hitPart = raycastResult.Instance; local hitCharacter = hitPart.Parent
        if hitCharacter and hitCharacter:FindFirstChild("Humanoid") then return true end
        if hitPart.Transparency > 0.5 then return true end
        return false
    end

    local function getAimbotTarget()
        local bestTarget = nil; local bestScore = math.huge
        for _, player in ipairs(Players:GetPlayers()) do
            if player == jogador then continue end
            if not player.Character then continue end
            local head = player.Character:FindFirstChild("Head"); local humanoid = player.Character:FindFirstChild("Humanoid")
            if not head or not humanoid or humanoid.Health <= 0 then continue end
            if _G.AimbotConfig.Mode == "Jogadores Únicos" then
                local found = false; for _, box in ipairs(aimbotPlayersTextboxes) do if box.Text ~= "" and string.lower(player.Name) == string.lower(box.Text) then found = true break end end
                if not found then continue end
            elseif _G.AimbotConfig.Mode == "Times" then if not player.Team or not _G.AimbotConfig.TimesSelecionados[player.Team.Name] then continue end end
            local distance3D = (head.Position - Camera.CFrame.Position).Magnitude; if distance3D > _G.AimbotConfig.DistanciaMaxima then continue end
            local screenPos, onScreen = Camera:WorldToViewportPoint(head.Position)
            local screenDistance
            if onScreen then screenDistance = (Vector2.new(screenPos.X, screenPos.Y) - Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)).Magnitude
            else local dotProduct = Camera.CFrame.LookVector:Dot((head.Position - Camera.CFrame.Position).Unit); if dotProduct < -0.3 then continue end; screenDistance = (1 - dotProduct) * 1000 end
            local score = screenDistance + (distance3D * 0.5); if not isTargetVisible(head.Position) then score = score + 10000 end
            if score < bestScore then bestScore = score; bestTarget = head end
        end
        return bestTarget
    end

    local aimbotLastTarget = nil; local aimbotSmoothTransition = 0
    local function aimbotLoop(deltaTime)
        if not _G.AimbotConfig.Enabled then aimbotLastTarget = nil; aimbotSmoothTransition = 0; return end
        local target = getAimbotTarget()
        if target then
            local targetPos = target.Position
            if target ~= aimbotLastTarget then aimbotSmoothTransition = 0; aimbotLastTarget = target end
            aimbotSmoothTransition = math.min(aimbotSmoothTransition + deltaTime * 2, 1)
            local currentCFrame = Camera.CFrame; local lookAtTarget = CFrame.new(currentCFrame.Position, targetPos)
            local smoothFactor = 11 - _G.AimbotConfig.Velocidade; local dynamicSmooth = smoothFactor * (1 + (1 - aimbotSmoothTransition) * 2)
            Camera.CFrame = currentCFrame:Lerp(lookAtTarget, math.min(1, 1 / dynamicSmooth))
        else aimbotLastTarget = nil; aimbotSmoothTransition = 0 end
    end

    local function temEscudo(player)
        if not player.Character then return false end
        for _, tool in ipairs(player.Character:GetChildren()) do if tool:IsA("Tool") and table.find(escudosBloqueio, tool.Name) then return true end end
        return false
    end

    jogador.CharacterAdded:Connect(function(char) char.ChildAdded:Connect(function(child) if _G.FakeEscudoEnabled and child:IsA("Tool") and table.find(escudosBloqueio, child.Name) then task.wait(0.05); local clone = child:Clone(); clone.Parent = char; table.insert(fakeEscudoClones, clone); task.wait(0.1); pcall(function() child:Destroy() end) end end) end)

    local lastAimbotTime = tick()
    table.insert(connections, RunService.RenderStepped:Connect(function()
        for _, player in ipairs(Players:GetPlayers()) do if player == jogador then continue end; playersComEscudo[player.Name] = temEscudo(player) end

        if not _G.HitboxConfig.Disabled then
            for _, player in ipairs(Players:GetPlayers()) do
                if player == jogador then continue end
                local shouldApply = false
                if _G.HitboxConfig.Mode == "Geral" then if player.Team ~= jogador.Team then shouldApply = true end
                elseif _G.HitboxConfig.Mode == "Times Selecionados" then if player.Team and selectedHitboxTeams[player.Team.Name] then shouldApply = true end
                elseif _G.HitboxConfig.Mode == "Jogadores Específicos" then for _, box in ipairs(specificPlayersTextboxes) do if box.Text ~= "" and player.Name:lower() == box.Text:lower() then shouldApply = true break end end end
                if _G.AutoEscudoEnabled and playersComEscudo[player.Name] then shouldApply = false end

                if player.Character then
                    if _G.HitboxConfig.Part == "Cabeça" then
                        local head = player.Character:FindFirstChild("Head")
                        if head then
                            if not shouldApply then
                                if originalStates[player.Name] and originalStates[player.Name].Head then
                                    head.Size = originalStates[player.Name].Head.Size; head.Transparency = originalStates[player.Name].Head.Transparency
                                    local mesh = head:FindFirstChildWhichIsA("SpecialMesh"); if mesh and originalStates[player.Name].Head.MeshScale then mesh.Scale = originalStates[player.Name].Head.MeshScale end
                                    if originalStates[player.Name].Head.FaceDecals then for _, decal in ipairs(originalStates[player.Name].Head.FaceDecals) do if decal.Object and decal.Object.Parent then decal.Object.Transparency = decal.OriginalTransparency end end end
                                end
                                continue
                            end
                            if not originalStates[player.Name] then originalStates[player.Name] = {} end
                            if not originalStates[player.Name].Head then
                                local origScale = Vector3.new(1.25,1.25,1.25); local m = head:FindFirstChildWhichIsA("SpecialMesh"); if m then origScale = m.Scale end
                                originalStates[player.Name].Head = { Size = head.Size, Transparency = head.Transparency, MeshScale = origScale, FaceDecals = {} }
                                for _, child in ipairs(head:GetChildren()) do if child:IsA("Decal") or child:IsA("Texture") then table.insert(originalStates[player.Name].Head.FaceDecals, { Object = child, OriginalTransparency = child.Transparency }) end end
                            end
                            head.Size = Vector3.new(_G.HitboxConfig.Size, _G.HitboxConfig.Size, _G.HitboxConfig.Size); head.Transparency = _G.HitboxConfig.Transparency; head.CanCollide = false; head.Massless = true
                            local mesh = head:FindFirstChildWhichIsA("SpecialMesh")
                            if mesh then local origSize = originalStates[player.Name].Head.Size; local multiplier = _G.HitboxConfig.Size / origSize.Y; mesh.Scale = originalStates[player.Name].Head.MeshScale * multiplier end
                            for _, child in ipairs(head:GetChildren()) do if child:IsA("Decal") or child:IsA("Texture") then child.Transparency = 1 end end
                        end
                    elseif _G.HitboxConfig.Part == "Torso" then
                        local torso = player.Character:FindFirstChild("UpperTorso") or player.Character:FindFirstChild("Torso")
                        if torso then
                            if not shouldApply then if originalStates[player.Name] and originalStates[player.Name].Torso then torso.Size = originalStates[player.Name].Torso.Size; torso.Transparency = originalStates[player.Name].Torso.Transparency end; continue end
                            if not originalStates[player.Name] then originalStates[player.Name] = {} end
                            if not originalStates[player.Name].Torso then originalStates[player.Name].Torso = { Size = torso.Size, Transparency = torso.Transparency } end
                            torso.Size = Vector3.new(_G.HitboxConfig.Size, _G.HitboxConfig.Size, _G.HitboxConfig.Size); torso.Transparency = _G.HitboxConfig.Transparency; torso.CanCollide = false; torso.Massless = true
                        end
                    end
                end
            end
        end

        -- ESP
        for _, player in ipairs(Players:GetPlayers()) do
            if player == jogador then continue end
            if not espCache[player] then espCache[player] = CreateESPObj() end
            local esp = espCache[player]; local character = player.Character; local hum = character and character:FindFirstChild("Humanoid"); local root = character and character:FindFirstChild("HumanoidRootPart")
            local show = _G.ESPConfig.Enabled and character and root and hum and hum.Health > 0
            if show then
                if _G.ESPConfig.Mode == "Times" then local inTeam = false; for tName, selected in pairs(_G.ESPConfig.SelectedTeams) do if selected and player.Team and player.Team.Name == tName then inTeam = true break end end; show = inTeam
                else if player.Team == jogador.Team then show = false end end
            end
            if _G.ESPConfig.Styles.Chams and show then
                if not chamHighlights[player] then local hl = Instance.new("Highlight"); hl.Name = "ChamHighlight"; hl.FillColor = player.Team and player.Team.TeamColor.Color or Color3.fromRGB(255, 255, 255); hl.FillTransparency = 0.5; hl.OutlineColor = Color3.fromRGB(255, 255, 255); hl.OutlineTransparency = 0; hl.Adornee = character; hl.Parent = CoreGui; chamHighlights[player] = hl end
            else if chamHighlights[player] then chamHighlights[player]:Destroy(); chamHighlights[player] = nil end end
            if show and not _G.ESPConfig.Styles.Chams then
                local pos, onScreen = Camera:WorldToViewportPoint(root.Position); local headPos = Camera:WorldToViewportPoint(character.Head.Position + Vector3.new(0, 0.5, 0)); local legPos = Camera:WorldToViewportPoint(root.Position - Vector3.new(0, 3, 0))
                if onScreen then
                    local height = math.abs(headPos.Y - legPos.Y); local width = height / 2; local teamColor = player.Team and player.Team.TeamColor.Color or Color3.fromRGB(255, 255, 255)
                    esp.Box.Color = teamColor; esp.Box.Size = Vector2.new(width, height); esp.Box.Position = Vector2.new(pos.X - width / 2, headPos.Y); esp.Box.Visible = _G.ESPConfig.Styles.Box
                    local healthRatio = hum.Health / hum.MaxHealth; esp.HealthBg.From = Vector2.new(pos.X - width / 2 - 5, headPos.Y); esp.HealthBg.To = Vector2.new(pos.X - width / 2 - 5, legPos.Y); esp.Health.From = Vector2.new(pos.X - width / 2 - 5, legPos.Y); esp.Health.To = Vector2.new(pos.X - width / 2 - 5, legPos.Y - (height * healthRatio)); esp.HealthBg.Visible = _G.ESPConfig.Styles.Vida; esp.Health.Visible = _G.ESPConfig.Styles.Vida
                    esp.Tracer.From = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y); esp.Tracer.To = Vector2.new(pos.X, legPos.Y); esp.Tracer.Color = teamColor; esp.Tracer.Visible = _G.ESPConfig.Styles.Linhas
                    esp.Name.Position = Vector2.new(pos.X, headPos.Y - 20); esp.Name.Text = player.Name; esp.Name.Color = teamColor; esp.Name.Visible = _G.ESPConfig.Styles.Nome
                else esp.Box.Visible = false; esp.HealthBg.Visible = false; esp.Health.Visible = false; esp.Tracer.Visible = false; esp.Name.Visible = false end
            elseif not _G.ESPConfig.Styles.Chams then esp.Box.Visible = false; esp.HealthBg.Visible = false; esp.Health.Visible = false; esp.Tracer.Visible = false; esp.Name.Visible = false end
        end

        if _G.AimbotConfig.Enabled then local currentTime = tick(); local dt = math.min(currentTime - lastAimbotTime, 0.1); lastAimbotTime = currentTime; pcall(function() aimbotLoop(dt) end) end
    end))

    table.insert(connections, Players.PlayerRemoving:Connect(function(player) if espCache[player] then for _, d in pairs(espCache[player]) do if d.Remove then d:Remove() end end; espCache[player] = nil end; if chamHighlights[player] then chamHighlights[player]:Destroy(); chamHighlights[player] = nil end; originalStates[player.Name] = nil; playersComEscudo[player.Name] = nil end))
    spawn(function() while task.wait(3) do spoofOutrosUpdateAll() end end)
    Players.PlayerAdded:Connect(function(p) p.CharacterAdded:Connect(function() if spoofOutrosData[p] then task.wait(0.5); spoofOutrosUpdateTarget(p) end end) end)

    -- ==========================================
    -- CONSTRUIÇÃO DO MENU (CATEGORIA 1 APENAS)
    -- ==========================================
    local Janela = Biblioteca:CreateWindow("Wizzy Hub")

    local c1 = Janela:CreateTab("Categoria 1")

    -- Hitbox
    c1:AddToggle("Hitbox", not _G.HitboxConfig.Disabled, function(state) _G.HitboxConfig.Disabled = not state end)
    c1:AddSlider("Tamanho Hitbox", 1, 30, _G.HitboxConfig.Size, function(val) _G.HitboxConfig.Size = val end)
    c1:AddSlider("Opacidade Hitbox", 0, 100, math.floor(_G.HitboxConfig.Transparency * 100), function(val) _G.HitboxConfig.Transparency = val / 100 end)
    c1:AddDropdown("Parte do Corpo", {"Cabeça", "Torso"}, function(opt) _G.HitboxConfig.Part = opt end)
    c1:AddDropdown("Modo Hitbox", {"Geral", "Times Selecionados", "Jogadores Específicos"}, function(opt) _G.HitboxConfig.Mode = opt end)
    c1:AddToggle("Auto Escudo", _G.AutoEscudoEnabled, function(state) _G.AutoEscudoEnabled = state end)

    -- Aimbot
    c1:AddToggle("Aimbot", _G.AimbotConfig.Enabled, function(state) _G.AimbotConfig.Enabled = state end)
    c1:AddSlider("Velocidade Aimbot", 1, 10, _G.AimbotConfig.Velocidade, function(val) _G.AimbotConfig.Velocidade = val end)
    c1:AddSlider("Distância Máxima", 50, 1000, _G.AimbotConfig.DistanciaMaxima, function(val) _G.AimbotConfig.DistanciaMaxima = val end)
    c1:AddToggle("WallCheck", _G.AimbotConfig.WallCheck, function(state) _G.AimbotConfig.WallCheck = state end)
    c1:AddDropdown("Modo Aimbot", {"Geral", "Jogadores Únicos", "Times"}, function(opt) _G.AimbotConfig.Mode = opt end)

    -- Visuals / ESP
    c1:AddToggle("ESP", _G.ESPConfig.Enabled, function(state) _G.ESPConfig.Enabled = state end)
    c1:AddToggle("Box ESP", _G.ESPConfig.Styles.Box, function(state) _G.ESPConfig.Styles.Box = state end)
    c1:AddToggle("Vida ESP", _G.ESPConfig.Styles.Vida, function(state) _G.ESPConfig.Styles.Vida = state end)
    c1:AddToggle("Linhas ESP", _G.ESPConfig.Styles.Linhas, function(state) _G.ESPConfig.Styles.Linhas = state end)
    c1:AddToggle("Nome ESP", _G.ESPConfig.Styles.Nome, function(state) _G.ESPConfig.Styles.Nome = state end)
    c1:AddToggle("Chams ESP", _G.ESPConfig.Styles.Chams, function(state) _G.ESPConfig.Styles.Chams = state end)
    c1:AddToggle("Xray", _G.XrayEnabled, function(state) _G.XrayEnabled = state end)
    c1:AddToggle("Anti AFK", _G.AntiAFKEnabled, function(state) toggleAntiAFK(state) end)

    -- Spoofer Hub
    c1:AddToggle("Spoof Nome", spoofHub.isNameActive, function(state) spoofHub.isNameActive = state; spoofHubUpdateNameAndColor() end)
    c1:AddTextBox("Nome Fake", function(text) spoofHub.fakeName = text; spoofHubUpdateNameAndColor() end)

    -- Vantagens
    c1:AddToggle("Fake Escudo", _G.FakeEscudoEnabled, function(state) _G.FakeEscudoEnabled = state end)

    -- Configurações / Informações
    c1:AddCards({
        { titulo = "Versão", valor = "2.0" },
        { titulo = "Criador", valor = "uWazaaa" },
        { titulo = "Status", valor = "Ativo" },
    })
    c1:AddLabel("Sistema de Key: Se inscreve no canal uWazaaa")

    -- ==========================================
    -- KEYBINDS GLOBAIS
    -- ==========================================
    _G.Keybinds = {
        Hitbox = nil,
        Aimbot = nil,
        ESP = nil,
        HideMenu = nil
    }

    -- ==========================================
    -- MINIMIZE BUBBLE
    -- ==========================================
    local function CreateMinimizeBubble()
        if bolhaFrame then bolhaFrame:Destroy() end
        bolhaFrame = Instance.new("ImageButton")
        bolhaFrame.Size = UDim2.new(0, 48, 0, 48)
        bolhaFrame.Position = UDim2.new(0.5, -24, 0.5, -24)
        bolhaFrame.BackgroundTransparency = 1
        bolhaFrame.Image = _G.MinimizeBubbleImage or "rbxassetid://18834492738"
        bolhaFrame.Parent = gui
        bolhaFrame.Visible = false

        local dragStartPos, startObjPos
        bolhaFrame.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                bubbleDragging = true; startObjPos = bolhaFrame.Position; dragStartPos = input.Position
            end
        end)
        bolhaFrame.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then bubbleDragging = false end
        end)
        UIS.InputChanged:Connect(function(input)
            if bubbleDragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                local delta = input.Position - dragStartPos
                bolhaFrame.Position = UDim2.new(startObjPos.X.Scale, startObjPos.X.Offset + delta.X, startObjPos.Y.Scale, startObjPos.Y.Offset + delta.Y)
            end
        end)
        bolhaFrame.MouseButton1Click:Connect(function()
            if _G.MinimizeMode == "Bolha" then
                bolhaFrame.Visible = false; janela.Visible = true
            end
        end)
    end
    _G.MinimizeMode = "Bolha"
    _G.MinimizeBubbleImage = "rbxassetid://18834492738"

    -- Atalhos de teclado (keybinds simples)
    UIS.InputBegan:Connect(function(input, gameProcessed)
        if gameProcessed then return end
        if input.KeyCode == Enum.KeyCode.RightShift then
            janela.Visible = not janela.Visible
        end
    end)
end

if IsAdmin(jogador.UserId) or IsBooster(jogador.UserId) then
    LoadWizzyHub()
end

-- ============================================================
-- FIM DO SCRIPT
-- ============================================================
