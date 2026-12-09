local UI = BootySuite.UI.ComponentsAPI
BootySuite.Features.VersionNotificationScreen = {}
function BootySuite.Features.VersionNotificationScreen.Create(options)
    local screen, updateDialog = {}, nil
    local peerVersion = options.addonVersion or options.releaseVersion
    local DOWNLOAD_URL = "https://github.com/tadamczak/BootySuite/releases/latest"
    function screen.Show(remoteVersion)
        if not updateDialog then
            updateDialog = UI.CreateTextEditor("BootySuiteUpdateAvailable", "Booty Suite Update Available", 120)
            updateDialog.save:Hide()
            updateDialog.cancel:SetText("Close")
            updateDialog.edit:SetScript("OnTextChanged", nil)
            updateDialog.counter:ClearAllPoints()
            updateDialog.counter:SetPoint("TOPLEFT", updateDialog, "TOPLEFT", 16, -42)
            updateDialog.counter:SetWidth(398)
            updateDialog.counter:SetJustifyH("LEFT")
            updateDialog.counter:SetJustifyV("TOP")
            if UI.WindowStack then UI.WindowStack.SetOwner(updateDialog, options.owner) end
            UI.RegisterEscapeDialog(updateDialog)
        end
        local message = "A newer Booty Suite version is available: " .. remoteVersion .. "\nInstalled version: " .. peerVersion .. "\nDownload it from GitHub Releases."
        updateDialog.counter:SetText(message)
        local messageHeight = math.ceil(UI.MeasureTextHeight(updateDialog.counter, 398))
        updateDialog.counter:SetHeight(messageHeight)
        updateDialog.bootyEditorTopInset = 42 + messageHeight + 12
        updateDialog:SetHeight(math.max(250, updateDialog.bootyEditorTopInset + 52 + 50))
        updateDialog.scroll:ClearAllPoints()
        updateDialog.scroll:SetPoint("TOPLEFT", updateDialog, "TOPLEFT", 16, -updateDialog.bootyEditorTopInset)
        updateDialog.scroll:SetPoint("BOTTOMRIGHT", updateDialog, "BOTTOMRIGHT", -32, 52)
        updateDialog:Open(DOWNLOAD_URL)
        updateDialog:SetMessage(message, false)
        updateDialog.counter:SetTextColor(1, 1, 1)
        updateDialog.edit:HighlightText()
        updateDialog.edit:ClearFocus()
    end

    function screen.Hide() if updateDialog then updateDialog:Hide() end end
    return screen
end
