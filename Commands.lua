local _, ns = ...

-- The slash command and the key bindings' labels.
--
-- Nothing needs setting up, so there's no Options page. /encore report
-- and /encore idea open the windows in Report.lua.

-- The bindings themselves are in Bindings.xml. Each presses one of the
-- buttons; the disenchant one only acts while its window is open.
_G["BINDING_NAME_CLICK EncoreRepeatButton:LeftButton"] = "Enchant, skip confirm"
_G["BINDING_NAME_CLICK EncoreDisenchantButton:LeftButton"] = "Disenchant the next item"

-- What each word after /encore opens. Anything else opens the disenchant
-- list, as /encore on its own always has.
local COMMANDS = {
    report = function()
        ns.ShowReport()
    end,
    bug = function()
        ns.ShowReport()
    end,
    idea = function()
        ns.ShowIdeas()
    end,
    ideas = function()
        ns.ShowIdeas()
    end,
    feedback = function()
        ns.ShowIdeas()
    end,
}

SLASH_ENCORE1 = "/encore"
SlashCmdList.ENCORE = function(message)
    local word = strtrim(message or ""):lower():match("^(%S+)")
    local command = word and COMMANDS[word]
    if command then
        command()
    else
        ns.ToggleDisenchant()
    end
end
