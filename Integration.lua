local _,ns=...
local function host()
    return ClassTalentFrame or (PlayerSpellsFrame and PlayerSpellsFrame.TalentsFrame)
        or PlayerTalentFrame or ClassTalentsFrame or TalentFrame
end

local tab
local function attach()
    local frame=host()
    if tab or not frame or not frame.GetFrameLevel or InCombatLockdown() then return end
    -- Keep Blizzard's spec selection and tab IDs intact.
    tab=CreateFrame("Button","ShiftkitProfilesTab",frame)
    tab:SetFrameStrata("FULLSCREEN_DIALOG")
    tab:EnableMouse(true)
    tab:RegisterForClicks("LeftButtonUp")
    tab:SetSize(150,32)
    tab:SetFrameLevel(frame:GetFrameLevel()+30)
    -- Match the 150 x 32 spec tabs in the row above the active banner.
    tab:SetPoint("TOP",frame,"TOP",-162,-18)
    local bg=tab:CreateTexture(nil,"BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0,0,0,.32)
    local edge=tab:CreateTexture(nil,"ARTWORK")
    edge:SetPoint("BOTTOMLEFT")
    edge:SetPoint("BOTTOMRIGHT")
    edge:SetHeight(1)
    edge:Hide()
    ns.AccentLine(edge)
    local icon=tab:CreateTexture(nil,"ARTWORK")
    icon:SetPoint("LEFT",31,0)
    icon:SetSize(19,19)
    icon:SetTexture(ns.icon)
    local text=tab:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    ns.StyleTab(text)
    text:SetPoint("CENTER",9,0)
    text:SetTextColor(.8,.8,.8)
    text:SetText("Profiles")
    -- Cover only the body. The original specialization controls stay live.
    local pane=CreateFrame("Frame","ShiftkitTalentExplorer",frame)
    pane:Hide()
    pane:SetFrameStrata("FULLSCREEN_DIALOG")
    pane:SetFrameLevel(tab:GetFrameLevel()+1)
    pane:SetPoint("TOPLEFT",frame,"TOPLEFT",3,-51)
    pane:SetPoint("BOTTOMRIGHT",frame,"BOTTOMRIGHT",-3,3)
    pane:EnableMouse(true)
    pane:EnableMouseWheel(true)
    local backdrop=pane:CreateTexture(nil,"BACKGROUND")
    backdrop:SetAllPoints()
    backdrop:SetColorTexture(.058,.058,.058,1)
    local function highlight(selected)
        edge:SetShown(selected)
        local value=selected and 1 or .8
        text:SetTextColor(value,value,value)
    end
    function ns.CloseInline()
        if not pane:IsShown() then return end
        pane:UnregisterEvent("GLOBAL_MOUSE_DOWN")
        pane:SetScript("OnSizeChanged",nil)
        pane:Hide()
        ns.UndockProfiles()
        highlight(false)
    end
    -- Let Primary, Secondary and the native search receive the original
    -- click. No Blizzard scripts or talent selection logic are replaced.
    pane:SetScript("OnEvent",function()
        if frame:IsMouseOver() and not pane:IsMouseOver() and not tab:IsMouseOver() then
            ns.CloseInline()
        end
    end)
    frame:HookScript("OnHide",ns.CloseInline)
    tab:SetScript("OnEnter",function() highlight(true) end)
    tab:SetScript("OnLeave",function() highlight(pane:IsShown()) end)
    tab:SetScript("OnClick",function()
        if pane:IsShown() then return ns.CloseInline() end
        pane:Show()
        ns.DockProfiles(pane)
        pane:RegisterEvent("GLOBAL_MOUSE_DOWN")
        highlight(true)
    end)
end
local watcher=CreateFrame("Frame")
for _,event in ipairs({"PLAYER_LOGIN","ADDON_LOADED","PLAYER_REGEN_ENABLED"}) do watcher:RegisterEvent(event) end
watcher:SetScript("OnEvent",function(self)
    attach()
    if tab then self:UnregisterAllEvents() end
end)

function ns.ReviewTalents()
    if ns.CloseInline then ns.CloseInline() end
    if ShiftkitWindow then ShiftkitWindow:Hide() end
    local f=host()
    if f and f:IsVisible() then return end
    local open=PlayerSpellsUtil and PlayerSpellsUtil.ToggleClassTalentFrame or ToggleTalentFrame
    if open then pcall(open) end
end
