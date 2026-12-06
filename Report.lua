local addonName, ns = ...

-- "Report a problem" and "Share an idea".
--
-- The game can't open a web page or send anything anywhere, so the best an
-- addon can do is make a report easy to carry: gather the facts that would
-- otherwise take a few messages back and forth, put them in a box to copy,
-- and say where to paste them. What's gathered is about Encore and its
-- surroundings, not the player: no character names, no realm, no gold.
--
-- Ideas and questions go to the board all the Flight Path Labs addons
-- share, so that window is just the address.
--
-- This file also notes errors raised from Encore's own code, so a report
-- can include them. Every error is still passed on to the game exactly as
-- it came.

-- Where reports go.
local ISSUES_URL = "https://github.com/flightpathlabs/Encore/issues/new/choose"

-- Where ideas and questions go. Written without the https:// so it's short
-- enough to type, if copying doesn't work out.
local IDEAS_URL = "github.com/flightpathlabs/feedback"

-- Enchanting's skill line, the same in every language.
local ENCHANTING = 333

-- Other addons whose presence changes what Encore does or shows.
local COMPANIONS = {
    "Goldwise",
    "ItemTree",
    "SkillUpForever",
    "ForeverProfessions",
    "TradeSkillMaster",
    "Auctionator",
}

-- How many different errors to keep. The newest are the useful ones.
local ERROR_LIMIT = 10

local MUTED = { 0.62, 0.62, 0.62 }

-- Noting errors ----------------------------------------------------------------

local errorMentioned = false
local lastNoted, lastNotedAt = nil, 0

local function NoteError(message, stack)
    if not ns.settings then
        return
    end
    ns.settings.errors = ns.settings.errors or {}
    local errors = ns.settings.errors

    -- The same failure can reach the handler twice in a row. Count it once.
    local now = GetTime()
    if message == lastNoted and now - lastNotedAt < 1 then
        return
    end
    lastNoted, lastNotedAt = message, now

    for _, known in ipairs(errors) do
        if known.message == message then
            known.count = known.count + 1
            known.at = date("%m-%d %H:%M:%S")
            return
        end
    end

    table.insert(errors, {
        message = message,
        stack = stack,
        count = 1,
        at = date("%m-%d %H:%M:%S"),
        version = C_AddOns.GetAddOnMetadata(addonName, "Version"),
    })
    while #errors > ERROR_LIMIT do
        table.remove(errors, 1)
    end

    -- Once a session is enough. The game shows the error itself to anyone
    -- who has asked to see them; this is for everyone else.
    if not errorMentioned then
        errorMentioned = true
        print(
            "|cffc6b5ffEncore|r: Something went wrong inside Encore. "
                .. "Type /encore report to send in the details."
        )
    end
end

-- Errors from Encore's files name them in the message, by their path.
local function IsOurs(message)
    return message:find("AddOns/" .. addonName .. "/", 1, true)
        or message:find("AddOns\\" .. addonName .. "\\", 1, true)
end

-- Done at login, once other addons that take an interest in errors have
-- put their own handlers in place, so theirs still see everything.
ns.OnEvent("PLAYER_LOGIN", function()
    local passOn = geterrorhandler()
    seterrorhandler(function(message, ...)
        -- This now runs for every error in the game, so it must never be
        -- the thing that fails. Looking at the message is done under
        -- protection: in restricted content it can be a value an addon
        -- isn't allowed to read.
        pcall(function()
            local readable = type(message) == "string"
                and not (issecretvalue and issecretvalue(message))
            if readable and IsOurs(message) then
                NoteError(message, debugstack(3, 12, 0))
            end
        end)
        return passOn(message, ...)
    end)
end)

-- Gathering the facts ----------------------------------------------------------

local function FindEnchanting(...)
    -- GetProfessions gives nil for an empty slot, so walk every slot.
    for slot = 1, select("#", ...) do
        local index = select(slot, ...)
        if index then
            local _, _, skill, cap, _, _, skillLine = GetProfessionInfo(index)
            if skillLine == ENCHANTING then
                return ("%d of %d"):format(skill or 0, cap or 0)
            end
        end
    end
    return "not learned"
end

local function EnchantingSkill()
    return FindEnchanting(GetProfessions())
end

local function LoadedCompanions()
    local loaded = {}
    for _, name in ipairs(COMPANIONS) do
        if C_AddOns.IsAddOnLoaded(name) then
            local version = C_AddOns.GetAddOnMetadata(name, "Version")
            table.insert(loaded, version and ("%s %s"):format(name, version) or name)
        end
    end
    return #loaded > 0 and table.concat(loaded, ", ") or "none of the ones Encore works with"
end

local function KeptCount()
    local count = 0
    for _ in pairs(ns.settings and ns.settings.kept or {}) do
        count = count + 1
    end
    return count
end

local function ReportText()
    local version, build, _, interface = GetBuildInfo()
    local lines = {
        "Encore " .. (C_AddOns.GetAddOnMetadata(addonName, "Version") or "?"),
        ("Game: %s (build %s, interface %s), %s"):format(
            version,
            build,
            tostring(interface),
            GetLocale()
        ),
        "Enchanting: " .. EnchantingSkill(),
        "Other addons: " .. LoadedCompanions(),
        ("Items kept unticked in the disenchant list: %d"):format(KeptCount()),
        "",
    }

    local errors = ns.settings and ns.settings.errors or {}
    if #errors == 0 then
        table.insert(lines, "Errors: none recorded")
    else
        table.insert(lines, "Errors, newest last:")
        for _, known in ipairs(errors) do
            table.insert(
                lines,
                ("  [%s, x%d, v%s] %s"):format(
                    known.at,
                    known.count,
                    tostring(known.version),
                    known.message
                )
            )
            for stackLine in (known.stack or ""):gmatch("[^\n]+") do
                table.insert(lines, "      " .. stackLine)
            end
        end
    end

    return table.concat(lines, "\n")
end

-- The windows ------------------------------------------------------------------

local REPORT_WIDTH, REPORT_HEIGHT = 560, 400

-- How far down the header runs: two lines of instruction and the address.
local HEADER_HEIGHT = 92

local reportWindow, ideasWindow

-- A movable window in the game's own style, closed by Escape.
local function NewWindow(name, title, width, height)
    local frame = CreateFrame("Frame", name, UIParent, "ButtonFrameTemplate")
    frame:SetSize(width, height)
    frame:SetPoint("CENTER")
    frame:SetTitle(title)
    ButtonFrameTemplate_HidePortrait(frame)
    frame:SetFrameStrata("DIALOG")
    frame:SetToplevel(true)
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    frame:Hide()
    table.insert(UISpecialFrames, name)
    return frame
end

-- An address in a box of its own, so it can be copied. It's there to be
-- copied, not edited: whatever is typed is put back.
local function NewAddressBox(parent, url, width)
    local address = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
    address:SetSize(width, 20)
    address:SetAutoFocus(false)
    address:SetText(url)
    address:SetCursorPosition(0)
    address:HookScript("OnTextChanged", function(self, byPlayer)
        if byPlayer then
            self:SetText(url)
            self:HighlightText()
        end
    end)
    address:HookScript("OnEscapePressed", function()
        parent:Hide()
    end)
    return address
end

local function CreateReport()
    local frame = NewWindow("EncoreReport", "Encore: report a problem", REPORT_WIDTH, REPORT_HEIGHT)

    frame.Inset:ClearAllPoints()
    frame.Inset:SetPoint("TOPLEFT", 8, -HEADER_HEIGHT)
    frame.Inset:SetPoint("BOTTOMRIGHT", -8, 32)

    local first = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    first:SetPoint("TOPLEFT", 16, -30)
    first:SetText("1. Press Select all below, then Ctrl+C to copy the report.")

    local second = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    second:SetPoint("TOPLEFT", first, "BOTTOMLEFT", 0, -8)
    second:SetText("2. Paste it into a new report at this address:")

    local address = NewAddressBox(frame, ISSUES_URL, REPORT_WIDTH - 48)
    address:SetPoint("TOPLEFT", second, "BOTTOMLEFT", 6, -6)

    -- Blizzard's own scrolling text box. It keeps the cursor in view and
    -- takes the keyboard when clicked, which a bare edit box doesn't.
    local scroll = CreateFrame("ScrollFrame", nil, frame.Inset, "InputScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 10, -10)
    scroll:SetPoint("BOTTOMRIGHT", -28, 10)
    -- It's built for typing a short note, and counts the letters left.
    scroll.CharCount:Hide()

    local report = scroll.EditBox
    report:SetMaxLetters(0)
    report:SetFontObject("GameFontHighlightSmall")
    report:SetWidth(REPORT_WIDTH - 16 - 10 - 28 - 18)
    report:SetAutoFocus(false)
    -- The report isn't for editing either.
    report:HookScript("OnTextChanged", function(self, byPlayer)
        if byPlayer and frame.text then
            self:SetText(frame.text)
        end
    end)
    report:HookScript("OnEscapePressed", function()
        frame:Hide()
    end)
    frame.Report = report

    local note = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    note:SetPoint("BOTTOMLEFT", 14, 11)
    note:SetTextColor(unpack(MUTED))
    note:SetText("No character names, realm or gold are included. Read it before you send it.")

    local selectAll = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    selectAll:SetSize(110, 22)
    selectAll:SetPoint("BOTTOMRIGHT", -8, 5)
    selectAll:SetText("Select all")
    selectAll:SetScript("OnClick", function()
        report:SetFocus()
        report:HighlightText()
    end)

    -- The report box keeps the keyboard while it's selected, so let go of
    -- it along with the window.
    frame:SetScript("OnHide", function()
        report:ClearFocus()
        address:ClearFocus()
    end)

    return frame
end

--- Opens the report window with a fresh report.
function ns.ShowReport()
    reportWindow = reportWindow or CreateReport()
    reportWindow.text = ReportText()
    reportWindow.Report:SetText(reportWindow.text)
    reportWindow.Report:SetCursorPosition(0)
    reportWindow.Report:ClearFocus()
    reportWindow:Show()
end

local IDEAS_WIDTH, IDEAS_HEIGHT = 460, 214

local function CreateIdeas()
    local frame = NewWindow("EncoreIdeas", "Encore: ideas and questions", IDEAS_WIDTH, IDEAS_HEIGHT)

    frame.Inset:ClearAllPoints()
    frame.Inset:SetPoint("TOPLEFT", 8, -26)
    frame.Inset:SetPoint("BOTTOMRIGHT", -8, 32)

    local textWidth = IDEAS_WIDTH - 40

    local welcome = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    welcome:SetPoint("TOPLEFT", 20, -40)
    welcome:SetWidth(textWidth)
    welcome:SetJustifyH("LEFT")
    welcome:SetSpacing(3)
    welcome:SetText(
        "Ideas, questions, or something you'd change: all are welcome, for Encore "
            .. "and for the other Flight Path Labs addons."
    )

    local how = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    how:SetPoint("TOPLEFT", welcome, "BOTTOMLEFT", 0, -12)
    how:SetWidth(textWidth)
    how:SetJustifyH("LEFT")
    how:SetText("Press Ctrl+C to copy this address, then paste it into your web browser:")

    local address = NewAddressBox(frame, IDEAS_URL, textWidth - 6)
    address:SetPoint("TOPLEFT", how, "BOTTOMLEFT", 6, -8)
    frame.Address = address

    local others = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    others:SetPoint("TOPLEFT", address, "BOTTOMLEFT", -6, -12)
    others:SetWidth(textWidth)
    others:SetJustifyH("LEFT")
    others:SetTextColor(unpack(MUTED))
    others:SetText(
        "Other players' ideas are there too. If yours is already there, adding to it helps."
    )

    local report = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    report:SetSize(150, 22)
    report:SetPoint("BOTTOMRIGHT", -8, 5)
    report:SetText("Report a problem")
    report:SetScript("OnClick", function()
        frame:Hide()
        ns.ShowReport()
    end)

    -- The address keeps the keyboard while it's selected, so let go of it
    -- along with the window.
    frame:SetScript("OnHide", function()
        address:ClearFocus()
    end)

    return frame
end

--- Opens a small window with the address for ideas and questions, chosen
--- and ready to copy.
function ns.ShowIdeas()
    ideasWindow = ideasWindow or CreateIdeas()
    ideasWindow:Show()
    ideasWindow.Address:SetFocus()
    ideasWindow.Address:HighlightText()
end
