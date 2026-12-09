local Suite,Lib=BootySuite,BootyLib
Suite.Features = Suite.Features or {}
Suite.Features.PluginsController = {}
function Suite.Features.PluginsController.Create(host, loader)
local Plugins={pending={}}
local function Flag(value) return value~=nil and value~=false and value~=0 end
function Plugins.Inventory() return (Lib.Core.ProductCommands.Inventory()) end
function Plugins.GetProduct(name)
    for _,id in ipairs(Lib.GetProducts()) do
        local product=Lib.GetProduct(id)
        if product and (product.addonName or product.name)==name then return product,id end
    end
end
local function Feature(name)
    if name=="BootyLib" or name=="BootySuite" then return nil,"This addon does not provide a feature tab." end
    local product,id=Plugins.GetProduct(name)
    if not product or type(product.views)~="table" or table.getn(product.views)==0 then
        return nil,"This addon has no registered view. Enable it and reload first."
    end
    return product,id
end
function Plugins.CanOpen(name)
    local product,id=Feature(name)
    if not product then return false,id end
    local shell=host
    if not shell or type(shell.CanOpenProduct)~="function" then return false,"Opening addon views is unavailable." end
    return shell.CanOpenProduct(id)
end
function Plugins.Open(name)
    local ready,failure=Plugins.CanOpen(name)
    if not ready then return false,failure end
    local _,id=Feature(name)
    return host.OpenProduct(id)
end
function Plugins.IsInMenu(name)
    local product,id=Feature(name)
    local shell=host
    return product~=nil and shell~=nil and type(shell.IsInMenu)=="function" and shell.IsInMenu(id) or false
end
function Plugins.CanSetInMenu(name)
    local product,id=Feature(name)
    if not product then return false,id end
    local shell=host
    if not shell or type(shell.CanSetInMenu)~="function" then return false,"Changing addon menu tabs is unavailable." end
    return shell.CanSetInMenu(id)
end
function Plugins.SetInMenu(name,enabled)
    if type(enabled)~="boolean" then return false,"Choose whether to add this addon to the menu." end
    local ready,failure=Plugins.CanSetInMenu(name)
    if not ready then return false,failure end
    local _,id=Feature(name)
    return host.SetInMenu(id,enabled)
end
function Plugins.IsInQuickMenu(name)
    local product,id=Feature(name)
    return product~=nil and host.IsInQuickMenu(id) or false
end
function Plugins.SetInQuickMenu(name,enabled)
    local ready,failure=Plugins.CanSetInMenu(name)
    if not ready then return false,failure end
    local _,id=Feature(name)
    return host.SetInQuickMenu(id,enabled)
end
local descriptions={
    BootyLib="Shared interface, visual styles and utilities required by all Booty addons.",
    BootySuite="One dashboard, minimap menu, combined settings and plugin controls for installed Booty addons.",
    BootyProfiler="Live performance monitoring, addon profiling, login analysis and health checks.",
    BootyGuild="Guild roster, member details, guild information and guild statistics.",
    BootyRaider="Raid sessions, raid statistics, CSR, loot history, rolls and loot master tools.",
}
function Plugins.GetDescription(name,current)
    if descriptions[name] then return descriptions[name] end
    if current and type(current.notes)=="string" and string.find(current.notes,"%S") then return current.notes end
    local product=Plugins.GetProduct(name)
    if product and type(product.description)=="string" and string.find(product.description,"%S") then return product.description end
    return "Additional Booty addon."
end
local function IsBootyAddon(name)
    return type(name)=="string" and (string.find(name,"^Booty")~=nil or Plugins.GetProduct(name)~=nil)
end
function Plugins.GetNames(inventory)
    inventory=inventory or Plugins.Inventory()
    local names,seen,features={"BootyLib","BootySuite"},{BootyLib=true,BootySuite=true},{}
    local function Add(name)
        if type(name)=="string" and name~="" and not seen[name] then seen[name]=true;table.insert(features,name) end
    end
    for _,id in ipairs(Lib.GetProducts()) do
        local product=Lib.GetProduct(id)
        if product then Add(product.addonName or product.name) end
    end
    for name in pairs(inventory) do if IsBootyAddon(name) then Add(name) end end
    table.sort(features)
    for _,name in ipairs(features) do table.insert(names,name) end
    return names
end
local function EffectiveEnabled(name,inventory)
    if Plugins.pending[name]~=nil then return Plugins.pending[name] end
    return inventory[name] and inventory[name].enabled or false
end
local function Busy(product)
    if not product or not product.IsBusy then return false end
    local ok,value=pcall(product.IsBusy)
    if not ok then return true,"Cannot verify active work for "..tostring(product.name)..": "..tostring(value) end
    return Flag(value)
end
local function Dependencies(name)
    local dependencies={}
    local product=Plugins.GetProduct(name)
    for _,dependency in ipairs(product and (product.requiredAddons or product.dependencies) or {}) do
        if type(dependency)=="string" then dependencies[dependency]=true end
    end
    for dependency in pairs(loader.GetDependencies(name)) do dependencies[dependency]=true end
    if name~="BootyLib" and IsBootyAddon(name) then dependencies.BootyLib=true end
    return dependencies
end
function Plugins.CanReload()
    for _,id in ipairs(Lib.GetProducts()) do
        local busy,failure=Busy(Lib.GetProduct(id))
        if busy then return false,failure or "Finish the active raid or recording before reloading." end
    end
    return true
end
function Plugins.SetEnabled(name,enabled)
    if type(enabled)~="boolean" then return false,"Choose enabled or disabled." end
    if not IsBootyAddon(name) then return false,"This addon is outside Booty Suite." end
    local inventory=Plugins.Inventory()
    if not inventory[name] then return false,"Addon is not installed." end
    if name=="BootyLib" and not enabled then return false,"BootyLib is required by all Booty products." end
    if enabled then
        for dependency in pairs(Dependencies(name)) do
            if not EffectiveEnabled(dependency,inventory) then return false,"Enable "..dependency.." before enabling "..name.."." end
        end
    else
        local busy,failure=Busy(Plugins.GetProduct(name))
        if busy then return false,failure or "Finish active work before changing this addon's loading." end
        if name=="BootySuite" then
            local ready,message=Plugins.CanReload()
            if not ready then return false,message end
        end
        for other in pairs(inventory) do
            if other~=name and EffectiveEnabled(other,inventory) and Dependencies(other)[name] then
                return false,"Disable "..other.." before disabling "..name.."."
            end
        end
    end
    local ok,failure=loader.SetEnabled(name,enabled)
    if not ok then return false,failure end
    Plugins.pending[name]=enabled
    if host.RefreshProductAvailability then host.RefreshProductAvailability() end
    return true
end
function Plugins.Reload()
    local ready,failure=Plugins.CanReload()
    if not ready then return false,failure end
    return loader.Reload()
end
local function Notify()
    if host.RefreshProductAvailability then host.RefreshProductAvailability() end
end
function Plugins.Stop(name)
    local product,id=Plugins.GetProduct(name)
    if not product then return false,"Product is not loaded." end
    local busy,failure=Busy(product)
    if busy then return false,failure or "Finish active work before stopping this addon." end
    local runtime=Lib.Core.Runtime
    if not runtime or not runtime.StopProduct then return false,"Stopping products is unavailable." end
    local ok,result,message=pcall(runtime.StopProduct,id)
    if not ok or result==false then return false,message or tostring(result) end
    Notify();return true
end
function Plugins.Resume(name)
    local product,id=Plugins.GetProduct(name)
    if not product or not product.stopped then return false,"Product is not stopped." end
    if product.failure then return false,product.failure end
    local start=product.Start
    if type(start)~="function" then return false,"This product cannot resume without /reload." end
    local runtime=Lib.Core.Runtime
    if product.stopCleanupPending then
        if not runtime or type(runtime.StopProduct)~="function" then return false,"Stop cleanup is unavailable." end
        local cleaned,result,message=pcall(runtime.StopProduct,id)
        if not cleaned or result==false then return false,message or tostring(result) end
    end
    local host=runtime and runtime.hosts and runtime.hosts[id]
    local ok,result,message=pcall(start,host)
    if not ok or result==false then return false,message or tostring(result) end
    product.stopped=nil
    if runtime and runtime.RefreshDirectory then runtime.RefreshDirectory(false) end
    if host and host.ApplySettings then host.ApplySettings() end
    Notify();return true
end

function Plugins.GetPending(name) return Plugins.pending[name] end
function Plugins.GetRow(name, inventory, state)
    state=state or {}
    local current, product = inventory[name], Plugins.GetProduct(name)
    local pending = Plugins.pending[name]
    local loaded = name=="BootyLib" or name=="BootySuite" or product and product.initialized
    state.description=Plugins.GetDescription(name,current)
    state.version=Lib.Core.ProductCommands.Version(name)
    state.status=pending~=nil and "Pending /reload" or not current and "Not installed" or product and product.failure and "Unavailable" or loaded and (product and product.stopped and "Stopped" or "Loaded") or "Not loaded"
    state.enabled=EffectiveEnabled(name,inventory)
    state.canEnable=current~=nil and (name~="BootyLib" or not EffectiveEnabled(name,inventory))
    state.stopped=product and product.stopped
    state.canStop=product~=nil and not product.failure and (not product.stopped or type(product.Start)=="function")
    state.canOpen=Plugins.CanOpen(name)
    state.inMenu=Plugins.IsInMenu(name)
    state.inQuickMenu=Plugins.IsInQuickMenu(name)
    state.canSetInMenu=Plugins.CanSetInMenu(name)
    return state
end
function Plugins.ToggleEnabled(name)
    local inventory=Plugins.Inventory()
    if inventory[name] then return Plugins.SetEnabled(name,not EffectiveEnabled(name,inventory)) end
end
function Plugins.ToggleStopped(name)
    local product=Plugins.GetProduct(name)
    if product and product.stopped then return Plugins.Resume(name) end
    return Plugins.Stop(name)
end
return Plugins
end
