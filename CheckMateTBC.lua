-- ============================================
-- CheckMateTBC.lua - TBC 2.4.3 Compatible Version
-- ============================================

local addonName = "CheckMateTBC"
local frame = CreateFrame("Frame", "CheckMateTBCFrame", UIParent)

-- Initialize saved variables
CheckMateTBCDB = CheckMateTBCDB or {}

local function InitializeDB()
    if not CheckMateTBCDB[GetRealmName()] then
        CheckMateTBCDB[GetRealmName()] = {}
    end
    
    local playerName = UnitName("player")
    if not CheckMateTBCDB[GetRealmName()][playerName] then
        CheckMateTBCDB[GetRealmName()][playerName] = {
            dailyTasks = {},
            weeklyTasks = {},
            permanentTasks = {},
            lastDailyReset = date("%Y-%m-%d"),
            lastWeeklyReset = date("%U-%Y")
        }
    end
    
    return CheckMateTBCDB[GetRealmName()][playerName]
end

-- Check if daily reset is needed
local function CheckDailyReset(db)
    local currentDate = date("%Y-%m-%d")
    
    if db.lastDailyReset ~= currentDate then
        db.dailyTasks = {}
        db.lastDailyReset = currentDate
        DEFAULT_CHAT_FRAME:AddMessage("|cff00ff00[CheckMateTBC]|r Daily tasks have been reset!")
    end
end

-- Check if weekly reset is needed (Tuesday in TBC)
local function CheckWeeklyReset(db)
    local currentWeek = date("%U-%Y")
    
    if db.lastWeeklyReset ~= currentWeek then
        local lastResetWeek = tonumber(string.match(db.lastWeeklyReset, "^(%d+)"))
        local currentWeekNum = tonumber(string.match(currentWeek, "^(%d+)"))
        
        if currentWeekNum > lastResetWeek or (currentWeekNum == 1 and lastResetWeek > 50) then
            db.weeklyTasks = {}
            db.lastWeeklyReset = currentWeek
            DEFAULT_CHAT_FRAME:AddMessage("|cff00ff00[CheckMateTBC]|r Weekly tasks have been reset!")
        end
    end
end

-- Auto-tracking for TBC content
local AUTO_TRACK_KEYWORDS = {
    {pattern = "heroic", check = function() return true end},
    {pattern = "raid", check = function() return true end},
    {pattern = "karazhan", check = function() return true end},
    {pattern = "kara", check = function() return true end},
    {pattern = "gruul", check = function() return true end},
    {pattern = "magtheridon", check = function() return true end},
    {pattern = "mag", check = function() return true end},
    {pattern = "ssc", check = function() return true end},
    {pattern = "serpentshrine", check = function() return true end},
    {pattern = "tk", check = function() return true end},
    {pattern = "tempest keep", check = function() return true end},
    {pattern = "hyjal", check = function() return true end},
    {pattern = "bt", check = function() return true end},
    {pattern = "black temple", check = function() return true end},
    {pattern = "sunwell", check = function() return true end},
    {pattern = "swp", check = function() return true end},
    {pattern = "arena", check = function() return true end},
    {pattern = "daily quest", check = function() return true end},
    {pattern = "daily", check = function() return true end},
}

local function ShouldAutoTrack(text)
    local lowerText = string.lower(text)
    for _, tracker in ipairs(AUTO_TRACK_KEYWORDS) do
        if string.find(lowerText, tracker.pattern) then
            return true
        end
    end
    return false
end

-- ============================================
-- UI Setup (TBC Compatible)
-- ============================================

frame:SetWidth(450)
frame:SetHeight(700)
frame:SetPoint("CENTER")
frame:SetMovable(true)
frame:EnableMouse(true)
frame:SetClampedToScreen(true)
frame:Hide()

-- Background
frame:SetBackdrop({
    bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
    edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
    tile = true, tileSize = 32, edgeSize = 32,
    insets = { left = 11, right = 12, top = 12, bottom = 11 }
})

-- Title bar
local titleBg = frame:CreateTexture(nil, "BACKGROUND")
titleBg:SetTexture("Interface\\DialogFrame\\UI-DialogBox-Header")
titleBg:SetWidth(400)
titleBg:SetHeight(64)
titleBg:SetPoint("TOP", 0, 12)

local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
title:SetPoint("TOP", titleBg, "TOP", 0, -14)
title:SetText("CheckMateTBC - " .. UnitName("player"))

-- Close button
local closeBtn = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
closeBtn:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -5, -5)

-- Make draggable
frame:RegisterForDrag("LeftButton")
frame:SetScript("OnDragStart", function() this:StartMoving() end)
frame:SetScript("OnDragStop", function() this:StopMovingOrSizing() end)

-- Section labels
local dailyLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
dailyLabel:SetPoint("TOPLEFT", frame, "TOPLEFT", 20, -30)
dailyLabel:SetText("|cffff6666Daily Tasks|r (Reset: Daily)")

local weeklyLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
weeklyLabel:SetPoint("TOPLEFT", frame, "TOPLEFT", 20, -230)
weeklyLabel:SetText("|cff4488ffWeekly Tasks|r (Reset: Tuesday)")

local permanentLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
permanentLabel:SetPoint("TOPLEFT", frame, "TOPLEFT", 20, -430)
permanentLabel:SetText("|cffffaa00Permanent Tasks|r")

-- ============================================
-- Scroll Frames (TBC Style)
-- ============================================

local function CreateScrollFrame(parent, name, yOffset)
    local scrollFrame = CreateFrame("ScrollFrame", name, parent)
    scrollFrame:SetPoint("TOPLEFT", parent, "TOPLEFT", 15, yOffset)
    scrollFrame:SetWidth(400)
    scrollFrame:SetHeight(150)
    
    -- Scroll bar
    local scrollBar = CreateFrame("Slider", name.."ScrollBar", scrollFrame)
    scrollBar:SetPoint("TOPRIGHT", scrollFrame, "TOPRIGHT", -5, -16)
    scrollBar:SetPoint("BOTTOMRIGHT", scrollFrame, "BOTTOMRIGHT", -5, 16)
    scrollBar:SetWidth(16)
    scrollBar:SetOrientation("VERTICAL")
    scrollBar:SetMinMaxValues(0, 100)
    scrollBar:SetValueStep(1)
    scrollBar:SetValue(0)
    
    -- Scroll bar textures
    scrollBar:SetBackdrop({
        bgFile = "Interface\\Buttons\\UI-SliderBar-Background",
        edgeFile = "Interface\\Buttons\\UI-SliderBar-Border",
        tile = true, tileSize = 8, edgeSize = 8,
        insets = { left = 3, right = 3, top = 6, bottom = 6 }
    })
    
    local thumb = scrollBar:CreateTexture(nil, "OVERLAY")
    thumb:SetTexture("Interface\\Buttons\\UI-SliderBar-Button-Vertical")
    thumb:SetWidth(16)
    thumb:SetHeight(16)
    scrollBar:SetThumbTexture(thumb)
    
    -- Scroll child
    local scrollChild = CreateFrame("Frame", nil, scrollFrame)
    scrollChild:SetWidth(380)
    scrollChild:SetHeight(1)
    scrollFrame:SetScrollChild(scrollChild)
    scrollChild.items = {}
    
    scrollBar:SetScript("OnValueChanged", function()
        local val = this:GetValue()
        scrollFrame:SetVerticalScroll(val)
    end)
    
    scrollFrame.scrollBar = scrollBar
    
    return scrollFrame, scrollChild
end

local dailyScroll, dailyContent = CreateScrollFrame(frame, "CheckMateTBCDailyScroll", -55)
local weeklyScroll, weeklyContent = CreateScrollFrame(frame, "CheckMateTBCWeeklyScroll", -255)
local permanentScroll, permanentContent = CreateScrollFrame(frame, "CheckMateTBCPermanentScroll", -455)

-- ============================================
-- Input Boxes
-- ============================================

local function CreateAddTaskSection(parent, yOffset, callback)
    local editBox = CreateFrame("EditBox", nil, parent)
    editBox:SetWidth(280)
    editBox:SetHeight(30)
    editBox:SetPoint("TOPLEFT", parent, "TOPLEFT", 20, yOffset)
    editBox:SetAutoFocus(false)
    editBox:SetMaxLetters(100)
    editBox:SetFontObject(ChatFontNormal)
    
    -- EditBox backdrop
    editBox:SetBackdrop({
        bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
        edgeFile = "Interface\\ChatFrame\\ChatFrameBackground",
        tile = true, edgeSize = 1, tileSize = 5,
    })
    editBox:SetBackdropColor(0, 0, 0, 0.5)
    editBox:SetBackdropBorderColor(0.3, 0.3, 0.3, 0.8)
    
    editBox:SetScript("OnEscapePressed", function() this:ClearFocus() end)
    
    local addButton = CreateFrame("Button", nil, parent)
    addButton:SetWidth(80)
    addButton:SetHeight(25)
    addButton:SetPoint("LEFT", editBox, "RIGHT", 10, 0)
    addButton:SetNormalFontObject(GameFontNormal)
    addButton:SetText("Add")
    
    addButton:SetNormalTexture("Interface\\Buttons\\UI-Panel-Button-Up")
    addButton:SetPushedTexture("Interface\\Buttons\\UI-Panel-Button-Down")
    addButton:SetHighlightTexture("Interface\\Buttons\\UI-Panel-Button-Highlight")
    
    addButton:SetScript("OnClick", function()
        local text = editBox:GetText()
        if text and text ~= "" then
            callback(text)
            editBox:SetText("")
            editBox:ClearFocus()
        end
    end)
    
    editBox:SetScript("OnEnterPressed", function()
        addButton:Click()
    end)
    
    return editBox
end

local dailyInput = CreateAddTaskSection(frame, -210, function(text)
    local db = InitializeDB()
    table.insert(db.dailyTasks, {
        text = text,
        completed = false,
        autoTrack = ShouldAutoTrack(text)
    })
    CheckMateTBC_RefreshTasks()
end)

local weeklyInput = CreateAddTaskSection(frame, -410, function(text)
    local db = InitializeDB()
    table.insert(db.weeklyTasks, {
        text = text,
        completed = false,
        autoTrack = ShouldAutoTrack(text)
    })
    CheckMateTBC_RefreshTasks()
end)

local permanentInput = CreateAddTaskSection(frame, -610, function(text)
    local db = InitializeDB()
    table.insert(db.permanentTasks, {
        text = text,
        completed = false,
        autoTrack = ShouldAutoTrack(text)
    })
    CheckMateTBC_RefreshTasks()
end)

-- ============================================
-- Task Rendering
-- ============================================

local function CreateTaskItem(parent, task, index, taskType)
    local item = CreateFrame("Frame", nil, parent)
    item:SetWidth(370)
    item:SetHeight(30)
    
    -- Auto-track indicator
    local xOffset = 0
    if task.autoTrack then
        local autoIcon = item:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        autoIcon:SetPoint("LEFT", item, "LEFT", 0, 0)
        autoIcon:SetText("|cff00ff00*|r")
        xOffset = 15
    end
    
    -- Checkbox
    local checkbox = CreateFrame("CheckButton", nil, item)
    checkbox:SetWidth(24)
    checkbox:SetHeight(24)
    checkbox:SetPoint("LEFT", item, "LEFT", xOffset, 0)
    
    checkbox:SetNormalTexture("Interface\\Buttons\\UI-CheckBox-Up")
    checkbox:SetPushedTexture("Interface\\Buttons\\UI-CheckBox-Down")
    checkbox:SetHighlightTexture("Interface\\Buttons\\UI-CheckBox-Highlight")
    checkbox:SetCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check")
    
    checkbox:SetScript("OnClick", function()
        task.completed = this:GetChecked()
        CheckMateTBC_RefreshTasks()
    end)
    
    if task.completed then
        checkbox:SetChecked(true)
    end
    
    -- Task text
    local text = item:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    text:SetPoint("LEFT", checkbox, "RIGHT", 5, 0)
    text:SetPoint("RIGHT", item, "RIGHT", -30, 0)
    text:SetJustifyH("LEFT")
    text:SetText(task.text)
    
    if task.completed then
        text:SetTextColor(0.5, 0.5, 0.5)
    end
    
    -- Delete button
    local deleteBtn = CreateFrame("Button", nil, item)
    deleteBtn:SetWidth(20)
    deleteBtn:SetHeight(20)
    deleteBtn:SetPoint("RIGHT", item, "RIGHT", 0, 0)
    deleteBtn:SetNormalFontObject(GameFontNormalSmall)
    deleteBtn:SetText("X")
    
    deleteBtn:SetNormalTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Up")
    deleteBtn:SetPushedTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Down")
    deleteBtn:SetHighlightTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Highlight")
    
    deleteBtn:SetScript("OnClick", function()
        local db = InitializeDB()
        local tasks
        if taskType == "daily" then
            tasks = db.dailyTasks
        elseif taskType == "weekly" then
            tasks = db.weeklyTasks
        else
            tasks = db.permanentTasks
        end
        table.remove(tasks, index)
        CheckMateTBC_RefreshTasks()
    end)
    
    return item
end

function CheckMateTBC_RefreshTasks()
    local db = InitializeDB()
    CheckDailyReset(db)
    CheckWeeklyReset(db)
    
    -- Clear existing items
    for _, item in ipairs(dailyContent.items) do
        item:Hide()
    end
    for _, item in ipairs(weeklyContent.items) do
        item:Hide()
    end
    for _, item in ipairs(permanentContent.items) do
        item:Hide()
    end
    
    dailyContent.items = {}
    weeklyContent.items = {}
    permanentContent.items = {}
    
    -- Render daily tasks
    local yOffset = 0
    for i, task in ipairs(db.dailyTasks) do
        local item = CreateTaskItem(dailyContent, task, i, "daily")
        item:SetPoint("TOPLEFT", dailyContent, "TOPLEFT", 0, yOffset)
        item:Show()
        table.insert(dailyContent.items, item)
        yOffset = yOffset - 35
    end
    dailyContent:SetHeight(math.max(1, math.abs(yOffset)))
    dailyScroll.scrollBar:SetMinMaxValues(0, math.max(0, math.abs(yOffset) - 150))
    
    -- Render weekly tasks
    yOffset = 0
    for i, task in ipairs(db.weeklyTasks) do
        local item = CreateTaskItem(weeklyContent, task, i, "weekly")
        item:SetPoint("TOPLEFT", weeklyContent, "TOPLEFT", 0, yOffset)
        item:Show()
        table.insert(weeklyContent.items, item)
        yOffset = yOffset - 35
    end
    weeklyContent:SetHeight(math.max(1, math.abs(yOffset)))
    weeklyScroll.scrollBar:SetMinMaxValues(0, math.max(0, math.abs(yOffset) - 150))
    
    -- Render permanent tasks
    yOffset = 0
    for i, task in ipairs(db.permanentTasks) do
        local item = CreateTaskItem(permanentContent, task, i, "permanent")
        item:SetPoint("TOPLEFT", permanentContent, "TOPLEFT", 0, yOffset)
        item:Show()
        table.insert(permanentContent.items, item)
        yOffset = yOffset - 35
    end
    permanentContent:SetHeight(math.max(1, math.abs(yOffset)))
    permanentScroll.scrollBar:SetMinMaxValues(0, math.max(0, math.abs(yOffset) - 150))
end

-- ============================================
-- Slash Commands
-- ============================================

SLASH_CHECKMATETBC1 = "/checkmate"
SLASH_CHECKMATETBC2 = "/cm"
SLASH_CHECKMATETBC3 = "/check"

SlashCmdList["CHECKMATETBC"] = function(msg)
    if frame:IsShown() then
        frame:Hide()
    else
        frame:Show()
        CheckMateTBC_RefreshTasks()
    end
end

-- ============================================
-- Event Handling
-- ============================================

frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_ENTERING_WORLD")
frame:RegisterEvent("CHAT_MSG_SYSTEM")

frame:SetScript("OnEvent", function()
    if event == "ADDON_LOADED" and arg1 == addonName then
        InitializeDB()
        CheckDailyReset(InitializeDB())
        CheckWeeklyReset(InitializeDB())
        DEFAULT_CHAT_FRAME:AddMessage("|cff00ff00CheckMateTBC|r loaded! Type |cffff8800/checkmate|r, |cffff8800/cm|r or |cffff8800/check|r to open.")
        DEFAULT_CHAT_FRAME:AddMessage("|cff00ff00[CheckMateTBC]|r Auto-tracking enabled for TBC raids and content!")
    elseif event == "PLAYER_ENTERING_WORLD" then
        CheckDailyReset(InitializeDB())
        CheckWeeklyReset(InitializeDB())
    end
end)
