-- Tabelas de fontes e cores nativas do WoW 1.12
local FONT_OPTIONS = {
    { name = "Friz Quadrata (Padrão)", path = "Fonts\\FRIZQT__.TTF" },
    { name = "Arial Narrow",           path = "Fonts\\ARIALN.TTF" },
    { name = "Morpheus",               path = "Fonts\\MORPHEUS.TTF" },
    { name = "Skurri",                 path = "Fonts\\SKURRI.TTF" }
}

local COLOR_OPTIONS = {
    { name = "Dourado (Padrão)", hex = "|cffffd100" },
    { name = "Branco",           hex = "|cffffffff" },
    { name = "Ciano",            hex = "|cff00ccff" },
    { name = "Laranja",          hex = "|cffff8000" },
    { name = "Cinza Claro",      hex = "|cffcccccc" }
}

-- Valores padrão salvos na conta
local defaults = {
    xOfs = 0,
    yOfs = 320,
    fontSize = 14,
    fontIndex = 1,
    colorIndex = 1,
    showPing = true,
    showSplitPing = false,
    showFPS = true,
    showTooltip = true,
    showBg = false,
    locked = false,
    showMinimap = true,
    minimapAngle = 225
}

-- Variáveis de telemetria da sessão atual
local sessionMaxMS = 0
local sessionMinFPS = 999
local currentHomeMS = 0
local currentWorldMS = 0
local currentFPS = 0

-- Frame principal ancorado pelo centro exato (não desliza ao mudar tamanho ou fonte)
local frame = CreateFrame("Frame", "PingMonitorFrame", UIParent)
frame:SetWidth(180)
frame:SetHeight(24)
frame:SetPoint("CENTER", UIParent, "CENTER", 0, 320)
frame:SetMovable(true)
frame:EnableMouse(true)
frame:RegisterForDrag("LeftButton")

frame:SetScript("OnDragStart", function()
    if PingMonitorDB and not PingMonitorDB.locked then
        this:StartMoving()
    end
end)

frame:SetScript("OnDragStop", function()
    this:StopMovingOrSizing()
    if PingMonitorDB then
        local uiCenterX, uiCenterY = UIParent:GetCenter()
        local frameCenterX, frameCenterY = this:GetCenter()
        if uiCenterX and frameCenterX then
            PingMonitorDB.xOfs = math.floor((frameCenterX - uiCenterX) + 0.5)
            PingMonitorDB.yOfs = math.floor((frameCenterY - uiCenterY) + 0.5)
            this:ClearAllPoints()
            this:SetPoint("CENTER", UIParent, "CENTER", PingMonitorDB.xOfs, PingMonitorDB.yOfs)
        end
    end
end)

-- Textura de fundo (invisível por padrão; ativável no painel)
local bg = frame:CreateTexture(nil, "BACKGROUND")
bg:SetAllPoints(frame)
bg:SetTexture(0, 0, 0, 0.55)
bg:Hide()

-- Texto principal com contorno nítido para leitura sem fundo
local text = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
text:SetPoint("CENTER", frame, "CENTER", 0, 0)
text:SetJustifyH("CENTER")
text:SetShadowOffset(1, -1)
text:SetShadowColor(0, 0, 0, 1)

-- Identifica se está em Co-op e quem é o Host/Líder do grupo na API 1.12
local function GetCoopInfo()
    local numParty = GetNumPartyMembers() or 0
    local numRaid = GetNumRaidMembers() or 0
    if numParty == 0 and numRaid == 0 then
        return false, nil
    end

    if IsPartyLeader() then
        return true, (UnitName("player") or "Você") .. " (Você)"
    end

    if numRaid > 0 then
        for i = 1, numRaid do
            local name, rank = GetRaidRosterInfo(i)
            if rank == 2 and name then
                return true, name
            end
        end
    else
        local leaderIdx = GetPartyLeaderIndex()
        if leaderIdx and leaderIdx > 0 then
            local leaderName = UnitName("party" .. leaderIdx)
            if leaderName then
                return true, leaderName
            end
        end
    end

    return true, "Grupo Ativo"
end

-- Ajusta fonte e tamanho sem mover a âncora central
local function UpdateFontAppearance()
    local size = (PingMonitorDB and PingMonitorDB.fontSize) or 14
    local fIdx = (PingMonitorDB and PingMonitorDB.fontIndex) or 1
    local fontEntry = FONT_OPTIONS[fIdx] or FONT_OPTIONS[1]

    local ok = text:SetFont(fontEntry.path, size, "OUTLINE")
    if not ok then
        text:SetFont("Fonts\\FRIZQT__.TTF", size, "OUTLINE")
    end

    local w = text:GetStringWidth()
    if w and w > 20 then
        frame:SetWidth(w + 16)
    end
    frame:SetHeight(size + 10)
end

-- Cores dinâmicas do Ping: Verde < 70, Amarelo 70-99, Vermelho 100+
local function GetPingColor(ms)
    if ms < 70 then
        return "|cff00ff00"
    elseif ms < 100 then
        return "|cffffff00"
    else
        return "|cffff3333"
    end
end

-- Cores dinâmicas do FPS
local function GetFPSColor(fps)
    if fps >= 45 then
        return "|cff00ff00"
    elseif fps >= 25 then
        return "|cffffff00"
    else
        return "|cffff3333"
    end
end

-- ==========================================
-- TOOLTIP PRÓPRIA (IMUNE AO SURVIVORSDRAGONUI)
-- ==========================================
local customTip = CreateFrame("Frame", "PingMonitorCustomTooltip", UIParent)
customTip:SetFrameStrata("TOOLTIP")
customTip:SetWidth(255)
customTip:SetHeight(110)
customTip:SetBackdrop({
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    tile = true, tileSize = 16, edgeSize = 16,
    insets = { left = 4, right = 4, top = 4, bottom = 4 }
})
customTip:SetBackdropColor(0.05, 0.05, 0.08, 0.92)
customTip:SetBackdropBorderColor(0.5, 0.5, 0.5, 1)
customTip:Hide()

local tipTitle = customTip:CreateFontString(nil, "OVERLAY", "GameFontNormal")
tipTitle:SetPoint("TOPLEFT", customTip, "TOPLEFT", 10, -10)
tipTitle:SetJustifyH("LEFT")

local tipLeft = customTip:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
tipLeft:SetPoint("TOPLEFT", tipTitle, "BOTTOMLEFT", 0, -6)
tipLeft:SetJustifyH("LEFT")

local tipRight = customTip:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
tipRight:SetPoint("TOPRIGHT", customTip, "TOPRIGHT", -10, -28)
tipRight:SetJustifyH("RIGHT")

local tipFooter = customTip:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
tipFooter:SetPoint("BOTTOMLEFT", customTip, "BOTTOMLEFT", 10, 9)
tipFooter:SetJustifyH("LEFT")

local function ShowCustomTipAtCursor(mode)
    local cx, cy = GetCursorPosition()
    local scale = UIParent:GetEffectiveScale()
    cx = cx / scale
    cy = cy / scale

    local maxColor = GetPingColor(sessionMaxMS)
    local minFpsVal = (sessionMinFPS == 999) and currentFPS or sessionMinFPS
    local minColor = GetFPSColor(minFpsVal)
    local memMB = (gcinfo() or 0) / 1024
    local inCoop, hostName = GetCoopInfo()
    local showSplit = PingMonitorDB and PingMonitorDB.showSplitPing

    if mode == "minimap" then
        tipTitle:SetText("|cff00ccffPingMonitor|r")
        if not PingMonitorDB or PingMonitorDB.showTooltip ~= false then
            customTip:SetWidth(230)
            customTip:SetHeight(inCoop and 100 or 86)
            if inCoop then
                tipLeft:SetText("Host Co-op:\nMax Ping:\nMin FPS:")
                tipRight:SetText(string.format("|cff00ccff%s|r\n%s%d ms|r\n%s%d FPS|r", hostName, maxColor, sessionMaxMS, minColor, minFpsVal))
            else
                tipLeft:SetText("Max Ping:\nMin FPS:")
                tipRight:SetText(string.format("%s%d ms|r\n%s%d FPS|r", maxColor, sessionMaxMS, minColor, minFpsVal))
            end
            tipFooter:SetText("|cffbbbbbbClique: Ajustes | Arraste: Mover|r")
        else
            customTip:SetWidth(220)
            customTip:SetHeight(52)
            tipLeft:SetText("")
            tipRight:SetText("")
            tipFooter:SetText("|cffbbbbbbClique: Ajustes | Arraste: Mover|r")
        end
    else
        tipTitle:SetText("|cff00ccffPingMonitor - Telemetria da Sessão|r")
        if inCoop or showSplit then
            customTip:SetWidth(270)
            customTip:SetHeight(inCoop and 124 or 112)
            local worldVal = (currentWorldMS > 0) and currentWorldMS or currentHomeMS
            if inCoop then
                tipLeft:SetText("Host da Sala (Co-op):\nPing Local / World:\nPico Máximo de Ping:\nFPS Mínimo:\nMemória Lua (AddOns):")
                tipRight:SetText(string.format(
                    "|cff00ccff%s|r\n%s%d ms|r / %s%d ms|r\n%s%d ms|r\n%s%d FPS|r\n|cffffff00%.2f MB|r",
                    hostName,
                    GetPingColor(currentHomeMS), currentHomeMS,
                    GetPingColor(worldVal), worldVal,
                    maxColor, sessionMaxMS,
                    minColor, minFpsVal,
                    memMB
                ))
            else
                tipLeft:SetText("Ping Local / World:\nPico Máximo de Ping:\nFPS Mínimo:\nMemória Lua (AddOns):")
                tipRight:SetText(string.format(
                    "%s%d ms|r / %s%d ms|r\n%s%d ms|r\n%s%d FPS|r\n|cffffff00%.2f MB|r",
                    GetPingColor(currentHomeMS), currentHomeMS,
                    GetPingColor(worldVal), worldVal,
                    maxColor, sessionMaxMS,
                    minColor, minFpsVal,
                    memMB
                ))
            end
        else
            customTip:SetWidth(255)
            customTip:SetHeight(98)
            tipLeft:SetText("Pico Máximo de Ping:\nFPS Mínimo:\nMemória Lua (AddOns):")
            tipRight:SetText(string.format(
                "%s%d ms|r\n%s%d FPS|r\n|cffffff00%.2f MB|r",
                maxColor, sessionMaxMS, minColor, minFpsVal, memMB
            ))
        end
        tipFooter:SetText("|cffaaaaaaArraste para mover  |  /ping para configurar|r")
    end

    customTip:ClearAllPoints()
    if cx > (GetScreenWidth() * 0.72) then
        customTip:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", cx - 10, cy - 10)
    else
        customTip:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", cx + 14, cy - 14)
    end
    customTip:Show()
end

-- Monta o texto visível na tela conforme as opções marcadas
local function UpdateDisplayText()
    local showPing = (not PingMonitorDB) or (PingMonitorDB.showPing ~= false)
    local showFPS = (not PingMonitorDB) or (PingMonitorDB.showFPS ~= false)
    local showSplit = PingMonitorDB and PingMonitorDB.showSplitPing

    if not showPing and not showFPS then
        frame:Hide()
        return
    end

    if not frame:IsShown() then
        frame:Show()
    end

    local cIdx = (PingMonitorDB and PingMonitorDB.colorIndex) or 1
    local labelColor = (COLOR_OPTIONS[cIdx] and COLOR_OPTIONS[cIdx].hex) or "|cffffd100"

    local activeMS = (currentWorldMS > 0) and currentWorldMS or currentHomeMS
    local worldDisplayMS = (currentWorldMS > 0) and currentWorldMS or currentHomeMS
    local pingColor = GetPingColor(activeMS)
    local fpsColor = GetFPSColor(currentFPS)
    local inCoop = GetCoopInfo()

    local prefix = ""
    if inCoop then
        if activeMS >= 100 then
            prefix = "|cffff3333[!]|r |cff00ccff[CO-OP]|r "
        else
            prefix = "|cff00ccff[CO-OP]|r "
        end
    end

    local pingStr = ""
    if showSplit then
        pingStr = string.format(
            "%sLocal:|r %s%d ms|r  |  %sWorld:|r %s%d ms|r",
            labelColor, GetPingColor(currentHomeMS), currentHomeMS,
            labelColor, GetPingColor(worldDisplayMS), worldDisplayMS
        )
    else
        pingStr = string.format("%sPing:|r %s%d ms|r", labelColor, pingColor, activeMS)
    end

    local fpsStr = string.format("%sFPS:|r %s%d|r", labelColor, fpsColor, currentFPS)

    if showPing and showFPS then
        text:SetText(prefix .. pingStr .. "  |  " .. fpsStr)
    elseif showPing then
        text:SetText(prefix .. pingStr)
    else
        text:SetText(prefix .. fpsStr)
    end

    local w = text:GetStringWidth()
    if w and w > 20 then
        frame:SetWidth(w + 16)
    end
end

-- Eventos de mouse no texto principal
frame:SetScript("OnEnter", function()
    if PingMonitorDB and PingMonitorDB.showTooltip == false then
        return
    end
    ShowCustomTipAtCursor("main")
end)

frame:SetScript("OnLeave", function()
    customTip:Hide()
end)

-- ==========================================
-- BOTÃO NO MINIMAPA (ARRASTÁVEL AO REDOR)
-- ==========================================
local minimapBtn = CreateFrame("Button", "PingMonitorMinimapButton", Minimap)
minimapBtn:SetWidth(31)
minimapBtn:SetHeight(31)
minimapBtn:SetFrameStrata("MEDIUM")
minimapBtn:SetFrameLevel(8)
minimapBtn:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

local icon = minimapBtn:CreateTexture(nil, "BACKGROUND")
icon:SetWidth(20)
icon:SetHeight(20)
icon:SetPoint("CENTER", minimapBtn, "CENTER", 0, 1)
icon:SetTexture("Interface\\Icons\\Spell_Nature_TimeStop")

local overlay = minimapBtn:CreateTexture(nil, "OVERLAY")
overlay:SetWidth(53)
overlay:SetHeight(53)
overlay:SetPoint("TOPLEFT", minimapBtn, "TOPLEFT", 0, 0)
overlay:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

local function UpdateMinimapButtonPosition()
    local angle = (PingMonitorDB and PingMonitorDB.minimapAngle) or 225
    local rad = math.rad(angle)
    local x = math.cos(rad) * 80
    local y = math.sin(rad) * 80
    minimapBtn:ClearAllPoints()
    minimapBtn:SetPoint("CENTER", Minimap, "CENTER", x, y)
end

minimapBtn:RegisterForDrag("LeftButton")
minimapBtn:SetScript("OnDragStart", function()
    customTip:Hide()
    this:SetScript("OnUpdate", function()
        local xpos, ypos = GetCursorPosition()
        local scale = Minimap:GetEffectiveScale()
        local cx, cy = Minimap:GetCenter()
        local dx = (xpos / scale) - cx
        local dy = (ypos / scale) - cy
        local angle = math.deg(math.atan2(dy, dx))
        if angle < 0 then
            angle = angle + 360
        end
        if PingMonitorDB then
            PingMonitorDB.minimapAngle = angle
        end
        UpdateMinimapButtonPosition()
    end)
end)

minimapBtn:SetScript("OnDragStop", function()
    this:SetScript("OnUpdate", nil)
end)

minimapBtn:SetScript("OnEnter", function()
    ShowCustomTipAtCursor("minimap")
end)

minimapBtn:SetScript("OnLeave", function()
    customTip:Hide()
end)

-- Aplica as configurações salvas
local function ApplySettings()
    if not PingMonitorDB then return end
    frame:ClearAllPoints()
    frame:SetPoint(
        "CENTER",
        UIParent,
        "CENTER",
        PingMonitorDB.xOfs or 0,
        PingMonitorDB.yOfs or 320
    )
    UpdateFontAppearance()

    if PingMonitorDB.showBg then
        bg:Show()
    else
        bg:Hide()
    end

    if PingMonitorDB.showMinimap then
        minimapBtn:Show()
        UpdateMinimapButtonPosition()
    else
        minimapBtn:Hide()
    end

    UpdateDisplayText()
end

-- ==========================================
-- JANELA DE CONFIGURAÇÃO (/ping)
-- ==========================================
local configFrame = CreateFrame("Frame", "PingMonitorConfigFrame", UIParent)
configFrame:SetWidth(295)
configFrame:SetHeight(500)
configFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
configFrame:SetBackdrop({
    bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
    edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
    tile = true, tileSize = 32, edgeSize = 32,
    insets = { left = 11, right = 12, top = 12, bottom = 11 }
})
configFrame:SetMovable(true)
configFrame:EnableMouse(true)
configFrame:RegisterForDrag("LeftButton")
configFrame:SetScript("OnDragStart", function() this:StartMoving() end)
configFrame:SetScript("OnDragStop", function() this:StopMovingOrSizing() end)
configFrame:Hide()

local title = configFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
title:SetPoint("TOP", configFrame, "TOP", 0, -16)
title:SetText("PingMonitor - Ajustes")

-- Botão Fechar (X)
local closeBtn = CreateFrame("Button", nil, configFrame, "UIPanelCloseButton")
closeBtn:SetPoint("TOPRIGHT", configFrame, "TOPRIGHT", -5, -5)

-- Slider de Tamanho da Fonte (de 10px até 28px)
local sizeSlider = CreateFrame("Slider", "PingMonitorSizeSlider", configFrame, "OptionsSliderTemplate")
sizeSlider:SetWidth(235)
sizeSlider:SetHeight(16)
sizeSlider:SetPoint("TOP", title, "BOTTOM", 0, -28)
sizeSlider:SetMinMaxValues(10, 28)
sizeSlider:SetValueStep(1)

getglobal(sizeSlider:GetName() .. "Low"):SetText("10")
getglobal(sizeSlider:GetName() .. "High"):SetText("28")

sizeSlider:SetScript("OnValueChanged", function()
    local val = math.floor(this:GetValue() + 0.5)
    getglobal(this:GetName() .. "Text"):SetText(string.format("Tamanho da Fonte: %d", val))
    if PingMonitorDB then
        PingMonitorDB.fontSize = val
        UpdateFontAppearance()
    end
end)

-- Botão Seletor de Fonte
local fontBtn = CreateFrame("Button", nil, configFrame, "UIPanelButtonTemplate")
fontBtn:SetWidth(240)
fontBtn:SetHeight(22)
fontBtn:SetPoint("TOP", sizeSlider, "BOTTOM", 0, -14)
fontBtn:SetText("Fonte: Friz Quadrata (Padrão)")
fontBtn:SetScript("OnClick", function()
    if PingMonitorDB then
        local nextIdx = (PingMonitorDB.fontIndex or 1) + 1
        if nextIdx > table.getn(FONT_OPTIONS) then
            nextIdx = 1
        end
        PingMonitorDB.fontIndex = nextIdx
        this:SetText("Fonte: " .. FONT_OPTIONS[nextIdx].name)
        UpdateFontAppearance()
        UpdateDisplayText()
    end
end)

-- Botão Seletor de Cor dos Rótulos
local colorBtn = CreateFrame("Button", nil, configFrame, "UIPanelButtonTemplate")
colorBtn:SetWidth(240)
colorBtn:SetHeight(22)
colorBtn:SetPoint("TOP", fontBtn, "BOTTOM", 0, -6)
colorBtn:SetText("Cor dos Rótulos: Dourado (Padrão)")
colorBtn:SetScript("OnClick", function()
    if PingMonitorDB then
        local nextIdx = (PingMonitorDB.colorIndex or 1) + 1
        if nextIdx > table.getn(COLOR_OPTIONS) then
            nextIdx = 1
        end
        PingMonitorDB.colorIndex = nextIdx
        this:SetText("Cor dos Rótulos: " .. COLOR_OPTIONS[nextIdx].name)
        UpdateDisplayText()
    end
end)

-- Checkbox: Mostrar Ping (MS)
local pingCheck = CreateFrame("CheckButton", "PingMonitorPingCheck", configFrame, "UICheckButtonTemplate")
pingCheck:SetPoint("TOPLEFT", colorBtn, "BOTTOMLEFT", -2, -10)
getglobal(pingCheck:GetName() .. "Text"):SetText("Mostrar Ping (MS)")
pingCheck:SetScript("OnClick", function()
    if PingMonitorDB then
        PingMonitorDB.showPing = (this:GetChecked() == 1)
        UpdateDisplayText()
    end
end)

-- Checkbox: Mostrar Local e World separados
local splitPingCheck = CreateFrame("CheckButton", "PingMonitorSplitPingCheck", configFrame, "UICheckButtonTemplate")
splitPingCheck:SetPoint("TOPLEFT", pingCheck, "BOTTOMLEFT", 0, -2)
getglobal(splitPingCheck:GetName() .. "Text"):SetText("Mostrar Local e World separados")
splitPingCheck:SetScript("OnClick", function()
    if PingMonitorDB then
        PingMonitorDB.showSplitPing = (this:GetChecked() == 1)
        UpdateDisplayText()
    end
end)

-- Checkbox: Mostrar FPS
local fpsCheck = CreateFrame("CheckButton", "PingMonitorFPSCheck", configFrame, "UICheckButtonTemplate")
fpsCheck:SetPoint("TOPLEFT", splitPingCheck, "BOTTOMLEFT", 0, -2)
getglobal(fpsCheck:GetName() .. "Text"):SetText("Mostrar FPS")
fpsCheck:SetScript("OnClick", function()
    if PingMonitorDB then
        PingMonitorDB.showFPS = (this:GetChecked() == 1)
        UpdateDisplayText()
    end
end)

-- Checkbox: Mostrar Telemetria ao passar o mouse
local tooltipCheck = CreateFrame("CheckButton", "PingMonitorTooltipCheck", configFrame, "UICheckButtonTemplate")
tooltipCheck:SetPoint("TOPLEFT", fpsCheck, "BOTTOMLEFT", 0, -2)
getglobal(tooltipCheck:GetName() .. "Text"):SetText("Mostrar telemetria ao passar o mouse")
tooltipCheck:SetScript("OnClick", function()
    if PingMonitorDB then
        PingMonitorDB.showTooltip = (this:GetChecked() == 1)
    end
end)

-- Checkbox: Mostrar Fundo Preto
local bgCheck = CreateFrame("CheckButton", "PingMonitorBgCheck", configFrame, "UICheckButtonTemplate")
bgCheck:SetPoint("TOPLEFT", tooltipCheck, "BOTTOMLEFT", 0, -2)
getglobal(bgCheck:GetName() .. "Text"):SetText("Mostrar fundo escuro")
bgCheck:SetScript("OnClick", function()
    if PingMonitorDB then
        PingMonitorDB.showBg = (this:GetChecked() == 1)
        ApplySettings()
    end
end)

-- Checkbox: Travar Posição
local lockCheck = CreateFrame("CheckButton", "PingMonitorLockCheck", configFrame, "UICheckButtonTemplate")
lockCheck:SetPoint("TOPLEFT", bgCheck, "BOTTOMLEFT", 0, -2)
getglobal(lockCheck:GetName() .. "Text"):SetText("Travar posição na tela")
lockCheck:SetScript("OnClick", function()
    if PingMonitorDB then
        PingMonitorDB.locked = (this:GetChecked() == 1)
    end
end)

-- Checkbox: Mostrar Botão no Minimapa
local minimapCheck = CreateFrame("CheckButton", "PingMonitorMinimapCheck", configFrame, "UICheckButtonTemplate")
minimapCheck:SetPoint("TOPLEFT", lockCheck, "BOTTOMLEFT", 0, -2)
getglobal(minimapCheck:GetName() .. "Text"):SetText("Mostrar botão no minimapa")
minimapCheck:SetScript("OnClick", function()
    if PingMonitorDB then
        PingMonitorDB.showMinimap = (this:GetChecked() == 1)
        ApplySettings()
    end
end)

-- Texto de Telemetria da Sessão dentro do Painel
local statsText = configFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
statsText:SetPoint("TOP", minimapCheck, "BOTTOM", 84, -8)
statsText:SetWidth(250)
statsText:SetJustifyH("CENTER")
statsText:SetText("Max Ping: 0 ms  |  Min FPS: 0\nMemória AddOns: 0.00 MB")

local function RefreshPanelStats()
    if not configFrame:IsShown() then return end
    local maxColor = GetPingColor(sessionMaxMS)
    local minFpsVal = (sessionMinFPS == 999) and currentFPS or sessionMinFPS
    local minColor = GetFPSColor(minFpsVal)
    local memMB = (gcinfo() or 0) / 1024
    statsText:SetText(string.format(
        "Max Ping: %s%d ms|r   |   Min FPS: %s%d|r\nMemória Lua (AddOns): |cffffff00%.2f MB|r",
        maxColor, sessionMaxMS, minColor, minFpsVal, memMB
    ))
end

-- Botão: Limpar Memória (Sintaxe nativa Lua 5.0 sem argumentos)
local gcBtn = CreateFrame("Button", nil, configFrame, "UIPanelButtonTemplate")
gcBtn:SetWidth(120)
gcBtn:SetHeight(22)
gcBtn:SetPoint("BOTTOMLEFT", configFrame, "BOTTOMLEFT", 22, 44)
gcBtn:SetText("Limpar Memória")
gcBtn:SetScript("OnClick", function()
    local beforeKB = gcinfo() or 0
    collectgarbage()
    local afterKB = gcinfo() or 0
    local freedKB = math.max(0, beforeKB - afterKB)
    RefreshPanelStats()
    DEFAULT_CHAT_FRAME:AddMessage(string.format(
        "|cff00ff00PingMonitor:|r Memória limpa (%.1f KB liberados | Atual: %.2f MB).",
        freedKB, afterKB / 1024
    ))
end)

-- Botão: Zerar Picos (Max MS / Min FPS)
local resetStatsBtn = CreateFrame("Button", nil, configFrame, "UIPanelButtonTemplate")
resetStatsBtn:SetWidth(120)
resetStatsBtn:SetHeight(22)
resetStatsBtn:SetPoint("BOTTOMRIGHT", configFrame, "BOTTOMRIGHT", -22, 44)
resetStatsBtn:SetText("Zerar Picos")
resetStatsBtn:SetScript("OnClick", function()
    local activeMS = (currentWorldMS > 0) and currentWorldMS or currentHomeMS
    sessionMaxMS = activeMS
    sessionMinFPS = (currentFPS > 0) and currentFPS or 999
    RefreshPanelStats()
    DEFAULT_CHAT_FRAME:AddMessage("|cff00ff00PingMonitor:|r Picos de Max MS e Min FPS zerados.")
end)

-- Botão: Resetar Posição
local resetBtn = CreateFrame("Button", nil, configFrame, "UIPanelButtonTemplate")
resetBtn:SetWidth(250)
resetBtn:SetHeight(22)
resetBtn:SetPoint("BOTTOM", configFrame, "BOTTOM", 0, 16)
resetBtn:SetText("Resetar Posição na Tela")
resetBtn:SetScript("OnClick", function()
    if PingMonitorDB then
        PingMonitorDB.xOfs = defaults.xOfs
        PingMonitorDB.yOfs = defaults.yOfs
        ApplySettings()
        DEFAULT_CHAT_FRAME:AddMessage("|cff00ff00PingMonitor:|r Posição resetada.")
    end
end)

-- Atualização a cada 0.5 segundo
local elapsedTotal = 0
frame:SetScript("OnUpdate", function()
    elapsedTotal = elapsedTotal + (arg1 or 0)
    if elapsedTotal < 0.5 then return end
    elapsedTotal = 0

    local _, _, homeMS, worldMS = GetNetStats()
    currentHomeMS = homeMS or 0
    currentWorldMS = worldMS or 0
    local activeMS = (currentWorldMS > 0) and currentWorldMS or currentHomeMS
    local fps = math.floor((GetFramerate() or 0) + 0.5)

    currentFPS = fps

    -- Atualiza registros de pico da sessão
    if activeMS > sessionMaxMS then
        sessionMaxMS = activeMS
    end
    if fps > 0 and fps < sessionMinFPS then
        sessionMinFPS = fps
    end

    UpdateDisplayText()
    RefreshPanelStats()
    if customTip:IsShown() then
        if MouseIsOver(frame) then
            ShowCustomTipAtCursor("main")
        elseif MouseIsOver(minimapBtn) then
            ShowCustomTipAtCursor("minimap")
        end
    end
end)

minimapBtn:SetScript("OnClick", function()
    if configFrame:IsShown() then
        configFrame:Hide()
    else
        configFrame:Show()
        RefreshPanelStats()
    end
end)

-- Carregamento do SavedVariables
frame:RegisterEvent("ADDON_LOADED")
frame:SetScript("OnEvent", function()
    if event == "ADDON_LOADED" and arg1 == "PingMonitor" then
        if not PingMonitorDB then
            PingMonitorDB = {}
        end
        for k, v in pairs(defaults) do
            if PingMonitorDB[k] == nil then
                PingMonitorDB[k] = v
            end
        end
        ApplySettings()

        -- Sincroniza controles da janela
        sizeSlider:SetValue(PingMonitorDB.fontSize)
        getglobal(sizeSlider:GetName() .. "Text"):SetText(string.format("Tamanho da Fonte: %d", PingMonitorDB.fontSize))
        local fEntry = FONT_OPTIONS[PingMonitorDB.fontIndex] or FONT_OPTIONS[1]
        local cEntry = COLOR_OPTIONS[PingMonitorDB.colorIndex] or COLOR_OPTIONS[1]
        fontBtn:SetText("Fonte: " .. fEntry.name)
        colorBtn:SetText("Cor dos Rótulos: " .. cEntry.name)
        pingCheck:SetChecked(PingMonitorDB.showPing and 1 or 0)
        splitPingCheck:SetChecked(PingMonitorDB.showSplitPing and 1 or 0)
        fpsCheck:SetChecked(PingMonitorDB.showFPS and 1 or 0)
        tooltipCheck:SetChecked(PingMonitorDB.showTooltip and 1 or 0)
        bgCheck:SetChecked(PingMonitorDB.showBg and 1 or 0)
        lockCheck:SetChecked(PingMonitorDB.locked and 1 or 0)
        minimapCheck:SetChecked(PingMonitorDB.showMinimap and 1 or 0)
    end
end)

-- Comandos de Chat: /ping (ou /pingui) abre o painel; /ping toggle esconde/mostra o texto
SLASH_PINGMONITOR1 = "/ping"
SLASH_PINGMONITOR2 = "/pingui"
SlashCmdList["PINGMONITOR"] = function(msg)
    if msg == "toggle" then
        if PingMonitorDB then
            local anyVisible = (PingMonitorDB.showPing ~= false) or (PingMonitorDB.showFPS ~= false)
            PingMonitorDB.showPing = not anyVisible
            PingMonitorDB.showFPS = not anyVisible
            pingCheck:SetChecked(PingMonitorDB.showPing and 1 or 0)
            fpsCheck:SetChecked(PingMonitorDB.showFPS and 1 or 0)
            UpdateDisplayText()
        end
    else
        if configFrame:IsShown() then
            configFrame:Hide()
        else
            configFrame:Show()
            RefreshPanelStats()
        end
    end
end