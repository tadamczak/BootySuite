local Suite, Lib, UI = BootySuite, BootyLib, BootyLib.UI.ComponentsAPI
Suite.Core.Settings = {}
function Suite.Core.Settings.Configure(Shell)
function Shell.GetSettings()
    return {db = Suite.GetDatabase(), fields = {
        {key = "menuStyle", label = "Menu style", type = "choice", path = {"Addon UI", "General"}, choices = {{value = "buttons", text = "Sidebar"}, {value = "tabs", text = "Top tabs"}, {value = "bottomTabs", text = "Bottom tabs"}}, onChange = Suite.RefreshLayout},
        {key = "useIconTabs", label = "Use icons in tabs", type = "checkbox", path = {"Addon UI", "General"}, onChange = Suite.RefreshLayout},
        {key = "hideHeaderBar", label = "Hide header bar", type = "checkbox", path = {"Addon UI", "Layout"}, onChange = Suite.RefreshLayout},
        {key = "hideHeaderLogo", label = "Hide header logo", type = "checkbox", path = {"Addon UI", "Layout"}, onChange = Suite.RefreshLayout},
        {key = "hideHeaderName", label = "Hide header name", type = "checkbox", path = {"Addon UI", "Layout"}, onChange = Suite.RefreshLayout},
        {key = "hideStatusVersionBar", label = "Hide status/version bar", type = "checkbox", path = {"Addon UI", "Layout"}, onChange = Suite.RefreshLayout},
        {key = "hideMinimapIcon", label = "Hide minimap icon", type = "checkbox", path = {"Addon UI", "General"}, onChange = function(value) if value then Shell.minimap:Hide() else Shell.minimap:Show() end end},
    }}
end
table.insert(Shell.providers, Shell)
local function ApplyAppearance()
    local db = Lib.Data.Ensure("lib")
    UI.ApplySkinPreferences(db.uiSkin)
end
table.insert(Shell.providers, {id = "lib", name = "BootyLib", OnSettingsProfileApplied = function(keys)
    if keys.uiSkin then ApplyAppearance() end
end, GetSettings = function()
    return {db = Lib.Data.Ensure("lib"), fields = {
        {key = "uiSkin", label = "Interface skin", type = "choice", path = {"Addon UI", "General"}, default = "classic",
            choices = UI.GetSkinChoices(), onChange = ApplyAppearance},
        {key = "chatActionLogs", label = "Chat action logs", type = "checkbox", path = {"Addon UI", "General"}},
        {key = "suppressLoginMessage", label = "Suppress login message", type = "checkbox", path = {"Addon UI", "General"}},
    }}
end})

end
