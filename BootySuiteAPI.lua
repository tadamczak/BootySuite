local Suite, Lib = BootySuite, BootyLib
local Features = Suite.Features
local Plugins, Shell, pluginActions
local presentation=Features.DashboardScreen.Create(function(key,value) Shell[key]=value end, {
    ensure=Suite.GetDatabase, get=Suite.GetSetting, set=Suite.SetSetting})
Shell = Features.HostController.Create({
    presentation=presentation, preferences=Suite.Core.DatabaseService,
    GetPending=function(name) return Plugins.GetPending(name) end,
    CreatePlugins=function(parent,host) return Features.PluginsScreen.Create(parent,host,pluginActions) end,
    CreateAbout=function(parent)
        local controller=Features.AboutScreen.Create(parent,Suite.version,{
            checkVersion=Shell.versionCheck.CheckNow, getVersionStatus=Shell.versionCheck.GetStatus,
            getLastSuccessfulCheck=Shell.versionCheck.GetLastSuccessfulCheck})
        controller.frame=parent
        return controller
    end,
})
Suite.Shell = Shell
Suite.RefreshLayout = Shell.RefreshLayout
Suite.RefreshProductAvailability = Shell.RefreshProductAvailability
Plugins = Features.PluginsController.Create({
    CanOpenProduct=function(id) return Shell.CanOpenProduct(id) end, OpenProduct=function(id) return Shell.OpenProduct(id) end,
    CanSetInMenu=function(id) return Shell.CanSetInMenu(id) end, IsInMenu=function(id) return Shell.IsInMenu(id) end, SetInMenu=function(id,value) return Shell.SetInMenu(id,value) end,
    IsInQuickMenu=function(id) return Shell.IsInQuickMenu(id) end, SetInQuickMenu=function(id,value) return Shell.SetInQuickMenu(id,value) end,
    RefreshProductAvailability=function() return Shell.RefreshProductAvailability() end,
},Features.AddonLoaderAdapter)
pluginActions={}
for _,key in ipairs({"Inventory","GetNames","GetRow","ToggleEnabled","ToggleStopped","Open","IsInMenu","SetInMenu","IsInQuickMenu","SetInQuickMenu","Reload"}) do
    pluginActions[key]=Plugins[key]
end
-- Existing public module and diagnostic entry points remain compatible.
Plugins.Create=function(parent,host) return Features.PluginsScreen.Create(parent,host,pluginActions) end
Suite.Modules.Plugins=Plugins
Suite.Modules.About=Features.AboutScreen
Suite.Modules.VersionCheck={Create=function(options)
    return Features.VersionCheckController.Create(options,Suite.Core.DatabaseService,Features.VersionNotificationScreen.Create(options))
end}
Suite.Core.Settings.Configure(Shell,presentation)
Suite.Core.Runtime=Suite.Core.RuntimeController.Create(Shell,{
    presentation=presentation,
    CreateVersionCheck=function(owner)
        return Suite.Modules.VersionCheck.Create({addonVersion=Suite.version,releaseVersion=Suite.version,
            printMessage=Lib.Print,owner=owner,onStatusChanged=function(value,stamp)
                local about=Shell.controllers.about
                if about and about.SetUpdateStatus then about:SetUpdateStatus(value,stamp) end
            end})
    end,
})
Shell.Initialize=Suite.Core.Runtime.Initialize
function Suite.GetProfilingTargets() return Suite.Core.DiagnosticsAPI.GetProfilingTargets(Shell) end
Lib.RegisterSuite(Shell)
SlashCmdList = SlashCmdList or {}
SLASH_BOOTYSUITE1 = "/bs"; SLASH_BOOTYSUITE2 = "/booty"
SlashCmdList.BOOTYSUITE = function(message)
    local _, _, command = string.find(tostring(message or ""), "^%s*(%S*)")
    command = string.lower(command or "")
    if command == "settings" then Shell.OpenSettings()
    elseif command == "roll" then local raider = Lib.GetProduct("raider"); if raider and raider.Command then raider.Command(message) else Lib.Print("BootyRaider is not loaded.") end
    elseif command == "plugins" then Shell.OpenView("plugins")
    elseif command == "about" then Shell.OpenView("about")
    elseif command == "versions" then Lib.Core.ProductCommands.PrintVersions()
    elseif command == "open" then Shell.OpenView(Shell.active or Shell.order[1])
    else Lib.Core.ProductCommands.Help("BootySuite", "/bs") end
end
