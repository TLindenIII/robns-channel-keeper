local _, Keeper = ...

local ROW_HEIGHT = 38
local WIDTH, HEIGHT = 694, 620
local BODY_WIDTH, BODY_HEIGHT = WIDTH - 14, HEIGHT - 80
local TITLE = "Robn's Channel Keeper"
local LOGO = "Interface\\AddOns\\ChannelKeeper\\Media\\Logo"
local FONT = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
local WHITE = "Interface\\Buttons\\WHITE8X8"
local unpack = unpack or table.unpack

-- The same Dark palette and framed controls as BiS Ledger and Vector Macros.
local colors = {
    base = { .105, .085, .070, 1 }, panel = { .145, .118, .096, 1 }, raised = { .205, .166, .127, 1 },
    edge = { .42, .33, .23, 1 }, gold = { .94, .79, .54, 1 }, muted = { .76, .69, .58, 1 },
    white = { .95, .90, .81, 1 }, green = { .52, .80, .61, 1 }, red = { .94, .58, .49, 1 },
    header = { .16, .095, .06, 1 }, headerText = { 1, .88, .68, 1 }, headerMuted = { .92, .82, .65, 1 },
    primaryFill = { .18, .36, .25, 1 }, primaryInk = { 1, .96, .84, 1 },
}
local flatBackdrop = { bgFile = WHITE, edgeFile = WHITE, edgeSize = 1, tileEdge = false }

local outlinedFrames = setmetatable({}, { __mode = "k" })

-- Physical pixels keep the four edges equally thick even at fractional UI scales.
local function sizeOutline(control)
    local factor = PixelUtil and PixelUtil.GetPixelToUIUnitFactor and PixelUtil.GetPixelToUIUnitFactor()
    local scale = control:GetEffectiveScale()
    local pixel = factor and factor > 0 and factor < math.huge and scale and scale > 0 and factor / scale or 1
    local thickness = control.outlinePixels * pixel
    if control.outlineWidth == thickness then return end
    control.outlineWidth = thickness
    control.outline.left:SetWidth(thickness)
    control.outline.right:SetWidth(thickness)
    control.outline.top:SetHeight(thickness)
    control.outline.bottom:SetHeight(thickness)
end

local function refreshOutlines()
    for control in pairs(outlinedFrames) do sizeOutline(control) end
end

local function color(region, value)
    region:SetTextColor(unpack(value))
end

local function tintBorder(control, value)
    control:SetBackdropBorderColor(0, 0, 0, 0)
    sizeOutline(control)
    for _, line in pairs(control.outline) do
        line:SetColorTexture(unpack(value))
        if line.SetTexelSnappingBias then line:SetTexelSnappingBias(0) end
        if line.SetSnapToPixelGrid then line:SetSnapToPixelGrid(true) end
    end
end

local function outline(control, pixels)
    if control.outline then return end
    control.outline = {}
    control.outlinePixels = pixels or 1
    outlinedFrames[control] = true
    for _, edge in ipairs({
        { "left", "TOPLEFT", "BOTTOMLEFT" }, { "right", "TOPRIGHT", "BOTTOMRIGHT" },
        { "top", "TOPLEFT", "TOPRIGHT" }, { "bottom", "BOTTOMLEFT", "BOTTOMRIGHT" },
    }) do
        local line = control:CreateTexture(nil, "OVERLAY", nil, 2)
        line:SetPoint(edge[2], control, edge[2])
        line:SetPoint(edge[3], control, edge[3])
        control.outline[edge[1]] = line
    end
end

local outlineEvents = CreateFrame("Frame")
outlineEvents:RegisterEvent("UI_SCALE_CHANGED")
outlineEvents:RegisterEvent("DISPLAY_SIZE_CHANGED")
outlineEvents:SetScript("OnEvent", refreshOutlines)

local function paintGradient(control, background, kind)
    if not CreateColor or (kind ~= "header" and kind ~= "paper") then return end
    local gradient = control:CreateTexture(nil, "BACKGROUND", nil, 1)
    if not gradient.SetGradient then return end
    gradient:SetPoint("TOPLEFT", control, "TOPLEFT", 1, -1)
    gradient:SetPoint("BOTTOMRIGHT", control, "BOTTOMRIGHT", -1, 1)
    gradient:SetColorTexture(1, 1, 1, 1)
    local function tone(r, g, b)
        local function clamp(v) return math.max(0, math.min(v, 1)) end
        return CreateColor(clamp(background[1] + r), clamp(background[2] + g), clamp(background[3] + b), 1)
    end
    if kind == "header" then
        gradient:SetGradient("VERTICAL", tone(-.015, -.015, -.015), tone(.10, .075, .04))
    else
        gradient:SetGradient("VERTICAL", tone(-.018, -.025, -.025), tone(.025, .020, .016))
    end
end

local function paint(control, background, border)
    control.themeBorder = border or colors.edge
    if not control.skinBackdrop then
        control:SetBackdrop(flatBackdrop)
        control.skinBackdrop = true
    end
    control:SetBackdropColor(unpack(background))
    outline(control, control.skinKind == "outer" and 2 or 1)
    tintBorder(control, control.hovered and colors.gold or control.themeBorder)
end

local function enterHover(control)
    control.hovered = true
    tintBorder(control, colors.gold)
end

local function leaveHover(control)
    control.hovered = nil
    tintBorder(control, control.themeBorder or colors.edge)
end

local function panel(parent, background, kind)
    local control = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    control.skinKind = kind
    paint(control, background)
    paintGradient(control, background, kind)
    return control
end

local function label(parent, text, x, y, size, tint, justify)
    local font = parent:CreateFontString(nil, "OVERLAY")
    font:SetFont(FONT, size or 12)
    font:SetPoint("TOPLEFT", x, y)
    font:SetText(text)
    font:SetJustifyH(justify or "LEFT")
    font:SetWordWrap(false)
    color(font, tint or colors.white)
    return font
end

local function button(parent, text, width, x, y, action, primary, height)
    local control = CreateFrame("Button", nil, parent, "BackdropTemplate")
    control:SetSize(width, height or 26)
    control:SetPoint("TOPLEFT", x, y)
    paint(control, primary and colors.primaryFill or colors.raised)
    control.label = control:CreateFontString(nil, "OVERLAY")
    control.label:SetFont(FONT, 12)
    control.label:SetJustifyH("CENTER")
    control.label:SetPoint("LEFT", 4, 0)
    control.label:SetPoint("RIGHT", -4, 0)
    control.label:SetText(text)
    color(control.label, primary and colors.primaryInk or colors.white)
    control:SetScript("OnClick", action)
    control:SetScript("OnEnter", enterHover)
    control:SetScript("OnLeave", leaveHover)
    control:SetScript("OnHide", leaveHover)
    return control
end

local function tooltip(control, heading, description)
    control:SetScript("OnEnter", function(self)
        enterHover(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(heading, unpack(colors.gold))
        GameTooltip:AddLine(description, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    control:SetScript("OnLeave", function(self)
        leaveHover(self)
        if GameTooltip then GameTooltip:Hide() end
    end)
end

local function enable(control, enabled)
    control:SetEnabled(enabled)
    control:SetAlpha(enabled and 1 or .38)
    if not enabled then leaveHover(control) end
end

local function safeText(name)
    return (name:gsub("|", "||"))
end

local function input(parent, name, width, x, y, title, isPassword)
    label(parent, title, x, y + 17, 11, colors.gold)
    local holder = panel(parent, colors.base)
    holder:SetSize(width, 28)
    holder:SetPoint("TOPLEFT", x, y)
    local field = CreateFrame("EditBox", name, holder)
    field:SetPoint("TOPLEFT", 7, -3)
    field:SetPoint("BOTTOMRIGHT", -7, 3)
    field:SetFontObject(GameFontHighlight)
    color(field, colors.white)
    field:SetAutoFocus(false)
    field:SetMaxLetters(80)
    field:SetPassword(isPassword == true)
    field:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    field:SetScript("OnEditFocusGained", function() enterHover(holder) end)
    field:SetScript("OnEditFocusLost", function() leaveHover(holder) end)
    holder:EnableMouse(true)
    holder:SetScript("OnMouseDown", function() field:SetFocus() end)
    return field
end

local function buildRow(frame, index)
    local row = panel(frame.content, colors.panel)
    row:SetSize(WIDTH - 54, ROW_HEIGHT - 2)
    row.target = label(row, "", 12, -9, 16, colors.gold)
    row.current = label(row, "", 71, -11, 13)
    row.name = label(row, "", 137, -4, 13)
    row.name:SetWidth(254)
    row.name:SetWordWrap(false)
    row.status = label(row, "", 137, -20, 11, colors.muted)
    row.status:SetWidth(254)
    row.status:SetWordWrap(false)

    row.up = button(row, "Up", 43, 399, -6, function() Keeper:Move(row.index, -1) end)
    row.down = button(row, "Down", 55, 445, -6, function() Keeper:Move(row.index, 1) end)
    row.pin = button(row, "Pin", 101, 399, -6, function() Keeper:Pin(row.channel) end)
    row.membership = button(row, "Leave", 64, 503, -6, function()
        if row.channel then
            Keeper:Leave(row.entry or row.channel)
        else
            Keeper:Join(row.entry, frame.password:GetText())
            frame.password:SetText("")
            frame.password:ClearFocus()
        end
    end)
    row.forget = button(row, "Forget", 66, 570, -6, function() Keeper:Forget(row.index) end)
    color(row.forget.label, colors.red)

    tooltip(row.up, "Move up", "Give this channel the preceding preferred number.")
    tooltip(row.down, "Move down", "Give this channel the next preferred number.")
    tooltip(row.pin, "Pin channel", "Add this joined channel to your saved order.")
    tooltip(row.forget, "Forget preference", "Remove this saved slot and shift the following preferences up. Channel membership stays the same.")

    frame.rows[index] = row
    return row
end

local function heading(parent, text)
    local font = parent:CreateFontString(nil, "OVERLAY")
    font:SetFont(FONT, 13)
    color(font, colors.gold)
    font:SetText(text)
    font:SetJustifyH("LEFT")
    return font
end

function Keeper:BuildWindow()
    if self.window then return self.window end
    local frame = CreateFrame("Frame", "ChannelKeeperWindow", UIParent, "BackdropTemplate")
    frame:Hide()
    frame:SetSize(WIDTH, HEIGHT)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("DIALOG")
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame.skinKind = "outer"
    paint(frame, colors.base, colors.gold)
    table.insert(UISpecialFrames, frame:GetName())

    local header = panel(frame, colors.header, "header")
    header:SetSize(WIDTH - 14, 61)
    header:SetPoint("TOPLEFT", 7, -6)
    header:EnableMouse(true)
    header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart", function() frame:StartMoving() end)
    header:SetScript("OnDragStop", function() frame:StopMovingOrSizing() end)
    local logo = header:CreateTexture(nil, "ARTWORK")
    logo:SetSize(57, 57)
    logo:SetPoint("LEFT", 8, 0)
    logo:SetTexCoord(0, 1, 0, 1)
    logo:SetTexture(LOGO)
    label(header, TITLE, 73, -16, 25, colors.headerText)
    local close = button(header, "X", 30, WIDTH - 55, -15, function() frame:Hide() end, false, 30)
    paint(close, colors.header)
    color(close.label, colors.headerText)

    local body = panel(frame, colors.panel, "paper")
    body:SetSize(BODY_WIDTH, BODY_HEIGHT)
    body:SetPoint("TOPLEFT", 7, -72)

    frame.auto = CreateFrame("CheckButton", nil, body, "BackdropTemplate")
    frame.auto:SetPoint("TOPLEFT", 13, -12)
    frame.auto:SetSize(22, 22)
    paint(frame.auto, colors.base)
    frame.auto:SetCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check")
    frame.auto:GetCheckedTexture():SetVertexColor(unpack(colors.green))
    label(body, "Automatically restore saved channel numbers", 43, -16, 13)
    frame.auto:SetScript("OnClick", function(self) Keeper:SetAuto(self:GetChecked()) end)
    tooltip(frame.auto, "Automatic restore", "Restore your saved channel numbers on login, zoning and channel changes.")
    button(body, "Apply Now", 104, BODY_WIDTH - 117, -10, function()
        Keeper.message = nil
        Keeper:Apply(true)
    end, true)

    frame.summary = label(body, "", 14, -46, 11, colors.headerMuted)
    frame.summary:SetWidth(BODY_WIDTH - 28)
    frame.summary:SetWordWrap(false)

    label(body, "TARGET", 24, -72, 11, colors.gold)
    label(body, "NOW", 83, -72, 11, colors.gold)
    label(body, "CHANNEL", 149, -72, 11, colors.gold)
    label(body, "ACTIONS", 411, -72, 11, colors.gold)

    frame.scroll = CreateFrame("ScrollFrame", "ChannelKeeperScrollFrame", body, "UIPanelScrollFrameTemplate")
    frame.scroll:SetPoint("TOPLEFT", body, "TOPLEFT", 12, -89)
    frame.scroll:SetPoint("BOTTOMRIGHT", body, "BOTTOMRIGHT", -28, 117)
    frame.content = CreateFrame("Frame", nil, frame.scroll)
    frame.content:SetSize(WIDTH - 54, 1)
    frame.scroll:SetScrollChild(frame.content)

    frame.rows = {}
    frame.savedHeading = heading(frame.content, "Saved order")
    frame.otherHeading = heading(frame.content, "Other joined channels")
    frame.emptySaved = label(frame.content, "No saved channels. Pin a channel below or add one by name.", 12, -24, 11, colors.muted)
    frame.emptyOther = label(frame.content, "No other joined channels.", 12, -24, 11, colors.muted)

    local footerLine = body:CreateTexture(nil, "ARTWORK")
    footerLine:SetColorTexture(unpack(colors.edge))
    footerLine:SetPoint("BOTTOMLEFT", 12, 110)
    footerLine:SetPoint("BOTTOMRIGHT", -12, 110)
    footerLine:SetHeight(1)

    local inputY = -BODY_HEIGHT + 76
    frame.channelName = input(body, "ChannelKeeperChannelName", 245, 13, inputY, "Channel name", false)
    frame.password = input(body, "ChannelKeeperChannelPassword", 185, 270, inputY, "Password (optional)", true)
    local function addChannel()
        if Keeper:Add(frame.channelName:GetText(), frame.password:GetText()) then
            frame.channelName:SetText("")
        end
        frame.password:SetText("")
        frame.channelName:ClearFocus()
        frame.password:ClearFocus()
    end
    button(body, "Add & Join", 121, BODY_WIDTH - 134, inputY, addChannel, true, 28)
    frame.channelName:SetScript("OnEnterPressed", addChannel)
    frame.password:SetScript("OnEnterPressed", addChannel)

    frame.message = label(body, "", 13, -BODY_HEIGHT + 32, 11, colors.muted)
    frame.message:SetWidth(BODY_WIDTH - 26)
    frame.message:SetWordWrap(true)
    frame:SetScript("OnShow", function(self)
        local scale = math.min(1, (UIParent:GetWidth() - 18) / WIDTH, (UIParent:GetHeight() - 18) / HEIGHT)
        self:SetScale(math.max(.5, scale))
        refreshOutlines()
        Keeper:RefreshWindow()
    end)
    frame:SetScript("OnHide", function()
        frame.channelName:ClearFocus()
        frame.password:ClearFocus()
    end)
    self.window = frame
    return frame
end

function Keeper:RefreshWindow()
    local frame = self.window
    if not frame or not frame:IsShown() or not self.db then return end
    local channels = self:ReadChannels()
    frame.auto:SetChecked(self.db.auto)
    local height, rowIndex = 0, 0
    local pinned, active, unavailable, mismatched = {}, 0, 0, 0

    local function showHeading(font)
        font:ClearAllPoints()
        font:SetPoint("TOPLEFT", frame.content, "TOPLEFT", 12, -height - 3)
        height = height + 24
    end

    local function showRow(entry, channel, index)
        rowIndex = rowIndex + 1
        local row = frame.rows[rowIndex] or buildRow(frame, rowIndex)
        row.entry, row.channel, row.index = entry, channel, index
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", frame.content, "TOPLEFT", 0, -height)
        height = height + ROW_HEIGHT
        paint(row, rowIndex % 2 == 0 and colors.panel or colors.raised)
        row.target:SetText(index and ("/" .. index) or "-")
        row.current:SetText(channel and ("/" .. channel.id) or "-")
        row.name:SetText(safeText(entry and entry.name or channel.label))
        color(row.current, colors.white)
        if not channel then
            row.status:SetText("Not joined / unavailable")
            color(row.status, colors.muted)
            unavailable = unavailable + 1
        elseif channel.disabled then
            row.status:SetText("Unavailable in this area")
            color(row.status, colors.gold)
            if index then unavailable = unavailable + 1 end
        elseif index and channel.id == index then
            row.status:SetText("In position")
            color(row.status, colors.green)
            active = active + 1
        elseif index then
            row.status:SetText("Number differs from preference")
            color(row.status, colors.red)
            color(row.current, colors.red)
        else
            row.status:SetText("Joined")
            color(row.status, colors.muted)
        end
        if index and channel and channel.id ~= index then mismatched = mismatched + 1 end

        row.membership.label:SetText(channel and "Leave" or "Join")
        paint(row.membership, channel and colors.raised or colors.primaryFill)
        color(row.membership.label, channel and colors.red or colors.primaryInk)
        if index then
            row.up:Show(); row.down:Show(); row.forget:Show(); row.pin:Hide()
            enable(row.up, index > 1)
            enable(row.down, index < #self.db.order)
        else
            row.up:Hide(); row.down:Hide(); row.forget:Hide(); row.pin:Show()
            enable(row.pin, #self.db.order < self.MAX_SLOTS)
        end
        row:Show()
    end

    showHeading(frame.savedHeading)
    frame.emptySaved:SetShown(#self.db.order == 0)
    if #self.db.order == 0 then height = height + 28 end

    for index, entry in ipairs(self.db.order) do
        local channel = self.FindChannel(channels, entry)
        if channel then pinned[channel.id] = true end
        showRow(entry, channel, index)
    end

    height = height + 12
    showHeading(frame.otherHeading)
    local otherCount = 0
    for _, channel in ipairs(channels) do
        if not pinned[channel.id] then
            if channel.id <= #self.db.order then mismatched = mismatched + 1 end
            showRow(nil, channel, nil)
            otherCount = otherCount + 1
        end
    end
    frame.emptyOther:ClearAllPoints()
    frame.emptyOther:SetPoint("TOPLEFT", frame.content, "TOPLEFT", 12, -height)
    frame.emptyOther:SetShown(otherCount == 0)
    if otherCount == 0 then height = height + 24 end
    for i = rowIndex + 1, #frame.rows do frame.rows[i]:Hide() end
    frame.content:SetHeight(math.max(height, 1))
    frame.scroll:UpdateScrollChildRect()
    frame.scroll:SetVerticalScroll(math.min(frame.scroll:GetVerticalScroll(), frame.scroll:GetVerticalScrollRange()))

    local summary = string.format("%d in position   |   %d unavailable   |   %d other joined", active, unavailable, otherCount)
    if not self.db.auto then
        summary = "Automatic restore paused   |   " .. summary
        color(frame.summary, colors.gold)
    elseif mismatched > 0 then
        summary = "Restoration needed   |   " .. summary
        color(frame.summary, colors.red)
    else
        color(frame.summary, colors.green)
    end
    frame.summary:SetText(summary)
    frame.message:SetText(safeText(self.applyError or self.message or "Saved slots are reserved while channels are unavailable. Pin joined channels to reorder them."))
    color(frame.message, self.applyError and colors.red or colors.muted)
end

function Keeper:ToggleWindow()
    local frame = self:BuildWindow()
    if frame:IsShown() then frame:Hide() else frame:Show() end
end

function Keeper:RegisterSettings()
    if self.settingsCategory or not Settings or not Settings.RegisterCanvasLayoutCategory
        or not Settings.RegisterAddOnCategory then return end

    local panel = CreateFrame("Frame")
    panel:Hide()
    local logo = panel:CreateTexture(nil, "ARTWORK")
    logo:SetSize(57, 57)
    logo:SetPoint("TOPLEFT", 16, -12)
    logo:SetTexture(LOGO)
    label(panel, TITLE, 81, -21, 23, colors.headerText)
    label(panel, "Manage your saved chat channel numbers, order and membership.", 16, -81, 13)
    button(panel, "Open Channel Keeper", 190, 16, -110, function()
        if SettingsPanel and SettingsPanel:IsShown() and HideUIPanel then
            HideUIPanel(SettingsPanel)
        end
        self:BuildWindow():Show()
    end, true, 28)

    local category = Settings.RegisterCanvasLayoutCategory(panel, TITLE)
    Settings.RegisterAddOnCategory(category)
    self.settingsCategory = category
end

function ChannelKeeper_Toggle()
    Keeper:ToggleWindow()
end

SLASH_CHANNELKEEPER1 = "/channelkeeper"
SLASH_CHANNELKEEPER2 = "/chkeep"
SlashCmdList.CHANNELKEEPER = function(message)
    if message:match("^%s*apply%s*$") then
        Keeper:Apply(true)
        print("|cffefc98a" .. TITLE .. "|r: " .. (Keeper.applyError or "Preferred order checked."))
    else
        Keeper:ToggleWindow()
    end
end
