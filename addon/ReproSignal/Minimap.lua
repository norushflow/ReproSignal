local _, RS = ...
local angle = math.rad(215)
local button, event = nil, CreateFrame("Frame")

local function place()
    local x = math.cos(angle) * (Minimap:GetWidth() / 2 + 3)
    local y = math.sin(angle) * (Minimap:GetHeight() / 2 + 3)
    button:ClearAllPoints()
    button:SetPoint("CENTER", Minimap, "CENTER", x, y)
end

local function drag()
    local scale = Minimap:GetEffectiveScale()
    local mx, my = Minimap:GetCenter()
    if not mx or not my or not scale or scale <= 0 then return end
    local x, y = GetCursorPosition()
    x, y = x / scale - mx, y / scale - my
    if x == 0 and y == 0 then return end
    angle = math.atan2 and math.atan2(y, x) or math.atan(y, x)
    place()
end

event:RegisterEvent("PLAYER_LOGIN")
event:SetScript("OnEvent", function()
    if button or not Minimap then return end
    local saved = type(ReproSignalDB) == "table" and ReproSignalDB.minimapAngle
    if type(saved) == "number" and math.abs(saved) <= 2 * math.pi then angle = saved end
    button = CreateFrame("Button", "ReproSignalMinimapButton", Minimap, "BackdropTemplate")
    button:SetSize(26, 26)
    button:SetFrameLevel(Minimap:GetFrameLevel() + 8)
    button:SetClampedToScreen(true)
    button:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8", edgeFile="Interface\\Buttons\\WHITE8X8", edgeSize=1})
    button:SetBackdropColor(0.035, 0.075, 0.095, 0.96)
    button:SetBackdropBorderColor(0.32, 0.94, 0.75, 0.9)
    button:SetNormalFontObject("GameFontHighlightSmall")
    button:SetText("RS")
    button:GetFontString():SetTextColor(0.48, 1, 0.83)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:RegisterForDrag("LeftButton")
    local dragging = false
    button:SetScript("OnClick", function(_, mouseButton)
        if dragging then return end
        if mouseButton == "RightButton" then
            if GameTooltip then GameTooltip:Hide() end
            if not RS.reloadUI() and DEFAULT_CHAT_FRAME then
                DEFAULT_CHAT_FRAME:AddMessage(GetLocale() == "deDE" and "ReproSignal: Neu laden ist im Kampf nicht möglich." or "ReproSignal: Cannot reload the UI during combat.")
            end
        elseif mouseButton == "LeftButton" then
            RS.toggleWindow()
        end
    end)
    button:SetScript("OnDragStart", function(self)
        dragging = true
        self:SetScript("OnUpdate", drag)
    end)
    local function endDrag(self)
        if not dragging then return end
        self:SetScript("OnUpdate", nil)
        dragging = false
        if type(ReproSignalDB) == "table" and ReproSignalDB.schema == 1 then
            ReproSignalDB.minimapAngle = angle
        end
    end
    button:SetScript("OnDragStop", endDrag)
    button:SetScript("OnHide", endDrag)
    button:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText("ReproSignal")
        GameTooltip:AddLine(GetLocale() == "deDE" and "Linksklick: Liste · Rechtsklick: Neu laden · Ziehen: Verschieben" or "Left click: Checklist · Right click: Reload UI · Drag: Move", 1, 1, 1)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    place()
    Minimap:HookScript("OnSizeChanged", place)
end)
