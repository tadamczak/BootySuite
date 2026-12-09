local Suite, Lib = BootySuite, BootyLib
Suite.Features.HostController = {}
function Suite.Features.HostController.Create(options)
local presentation, preferences = options.presentation, options.preferences
local subscribed = false
local suspended
local Shell = {id = "suite", name = "BootySuite", version = Suite.version, apiVersion = 1, hosts = {}, entries = {}, views = {}, controllers = {}, order = {}, providers = {}}
-- Shell is the existing public host descriptor; this controller owns its registry.
local preferredOrder = {"roster", "raid", "statistics", "raidStatistics", "csr", "profiler", "plugins", "about"}
local preferredMenuProducts = {"guild", "raider", "profiler"}
function Shell.IsInMenu(productId)
    return preferences.IsInMenu(productId)
end
function Shell.IsInQuickMenu(productId)
    return preferences.IsInQuickMenu(productId)
end
function Shell.IsProductAvailable(product)
    if not product or product.stopped or product.failure then return false end
    if product.id == "suite" then return true end
    if not product.initialized then return false end
    local name = product.addonName or product.name
    local pending = options.GetPending(name)
    if pending == false then return false end
    if not Shell.inventory then Shell.inventory, Shell.inventoryKnown = Lib.Core.ProductCommands.Inventory() end
    return not Shell.inventoryKnown or Shell.inventory[name] ~= nil and Shell.inventory[name].enabled
end
function Shell.SetInQuickMenu(productId, enabled)
    if type(enabled) ~= "boolean" then return false, "Choose whether to add this addon to Quick Menu." end
    local ready, reason = Shell.CanSetInMenu(productId)
    if not ready then return false, reason end
    preferences.SetInQuickMenu(productId,enabled)
    presentation.CloseQuickMenu()
    return true
end
local function Available(id)
    local entry = Shell.entries[id]
    return entry and Shell.IsProductAvailable(entry.product) and (not entry.view.IsAvailable or entry.view.IsAvailable()) or false
end
local function InMenu(id)
    local entry = Shell.entries[id]
    return entry and Shell.IsInMenu(entry.product.id) and Available(id) or false
end
local function Mount(id)
    if not Shell.views[id] then Shell.views[id]=presentation.CreateMount() end
    return Shell.views[id]
end
local function Dock(id)
    if Shell.views[id] then presentation.Dock(Shell.views[id]) end
end
function Shell.GetView(id)
    local entry = Shell.entries[id]
    if not entry then return nil end
    local controller = Shell.controllers[id]
    if controller then return controller end
    local host = Shell.hosts[entry.product.id]
    local parent = Mount(id)
    Dock(id)
    if host.GetView then controller = host.GetView(id)
    else controller = entry.view.create(parent, host) end
    if controller then Shell.controllers[id] = controller end
    return controller
end
local function RestoreActive(failure)
    local controller=Shell.active and Shell.controllers[Shell.active]
    if controller and presentation.IsVisible() and controller.Show then
        local ok,result,reason=pcall(controller.Show,controller)
        if not ok or result==false then failure=failure.." Restore failed: "..tostring(reason or result) end
        suspended=nil
    end
    return false,failure
end
function Shell.HideActive()
    local controller=Shell.active and Shell.controllers[Shell.active]
    if not controller or suspended==controller then return true end
    if controller.Hide then
        local ok,result,reason=pcall(controller.Hide,controller)
        if not ok or result==false then return RestoreActive(reason or tostring(result)) end
    end
    suspended=controller
    return true
end
function Shell.CloseWindow()
    local ready,reason=Shell.HideActive()
    if not ready then return false,reason end
    presentation.HideWindow()
    return true
end
function Shell.WindowHidden()
    -- Native/external hides have already changed visibility. Restore the owner
    -- before restoring a view that refuses to release its transient work.
    local ready,reason=Shell.HideActive()
    if not ready then
        presentation.RestoreWindow()
        return RestoreActive(reason)
    end
    return true
end
function Shell.OpenView(id)
    if not Available(id) then Lib.Print("This section is unavailable. Guild sections require guild membership."); return false end
    local controller = Shell.GetView(id)
    if not controller then return false end
    local entry, host = Shell.entries[id], Shell.hosts[Shell.entries[id].product.id]
    if not Shell.IsInMenu(entry.product.id) then return host.OpenDetachedView(id) end
    if Shell.active and Shell.active ~= id then
        local previous = Shell.controllers[Shell.active]
        if previous and previous.Hide then
            local ok, ready, reason = pcall(previous.Hide,previous)
            if not ok or ready == false then return RestoreActive(reason or tostring(ready)) end
        end
        if Shell.views[Shell.active] then presentation.HideMount(Shell.views[Shell.active]) end
    end
    Shell.active = id; presentation.OpenWindow()
    host.window = presentation.GetOwnerWindow()
    presentation.ShowMount(Shell.views[id]); if controller.Show then controller:Show() end
    suspended=nil
    presentation.SetActive(id)
    Suite.RefreshLayout(); return controller
end
function Shell.ToggleView(id)
    if not Available(id) then Lib.Print("This section is unavailable. Guild sections require guild membership."); return false end
    local entry = Shell.entries[id]
    if not Shell.IsInMenu(entry.product.id) then return Shell.hosts[entry.product.id].ToggleDetachedView(id) end
    if Shell.active == id and presentation.IsExpandedVisible() then
        local ready,reason=Shell.CloseWindow()
        if not ready then return false,reason end
        return Shell.controllers[id] or true
    end
    return Shell.OpenView(id)
end
function Shell.OpenSettings(owner)
    -- UI handlers pass no explicit owner; detached product cogs do.
    owner=presentation.ResolveOwner(owner)
    return Lib.Core.SettingsHost.Open(Shell, {integrated = true, window = owner}, Shell.providers)
end
function Shell.ToggleSettings(owner)
    owner=presentation.ResolveOwner(owner)
    return Lib.Core.SettingsHost.Toggle(Shell,{integrated=true,window=owner},Shell.providers)
end
function Shell.Attach(product)
    if Shell.hosts[product.id] then return Shell.hosts[product.id] end
    for _, view in ipairs(product.views) do
        if view.id == "plugins" or view.id == "about" then error("This view identifier is reserved by Booty Suite: " .. view.id) end
    end
    local host = Lib.Core.ProductHost.Create(product, {integrated = true, window = presentation.GetOwnerWindow(),
        GetParent = Mount, OpenView = Shell.OpenView, ToggleView = Shell.ToggleView,
        OpenSettings = Shell.OpenSettings, ToggleSettings = Shell.ToggleSettings, Print = Lib.Print,
        GetPresentationSetting = Suite.GetSetting})
    host.IsIntegrated = function() return true end
    local close = host.Close
    host.Close = function()
        local ok,ready,reason=pcall(close)
        if not ok or ready==false then
            local failure=reason or tostring(ready)
            local active=Shell.active and Shell.entries[Shell.active]
            if active and active.product==product then return RestoreActive(failure) end
            return false,failure
        end
        return ready
    end
    host.Hide = function()
        local ready, reason = host.Close()
        if ready == false then return false, reason end
        for _, item in ipairs(product.views) do
            if Shell.active == item.id then suspended=Shell.controllers[item.id];presentation.HideWindow() end
        end
        return true
    end
    Shell.hosts[product.id] = host; table.insert(Shell.providers, product)
    for _, item in ipairs(product.views) do Shell.entries[item.id] = {product = product, view = item} end
    return host
end
function Shell.CanSetInMenu(productId)
    local product = Lib.GetProduct(productId)
    if not product or not Shell.hosts[productId] then return false, "Addon is not loaded." end
    if product.failure then return false, product.failure end
    if not product.initialized then return false, "Addon has not finished loading." end
    if product.stopped then return false, "Resume this addon before opening it." end
    if not Shell.IsProductAvailable(product) then return false, "Enable this addon and reload before opening it." end
    local first = product.views and product.views[1]
    if not first then return false, "This addon has no feature window." end
    return true
end
function Shell.CanOpenProduct(productId)
    local ready, reason = Shell.CanSetInMenu(productId)
    if not ready then return false, reason end
    local first = Lib.GetProduct(productId).views[1]
    if not Available(first.id) then return false, "This section is unavailable. Guild sections require guild membership." end
    return true
end
function Shell.OpenProduct(productId)
    local ready, reason = Shell.CanOpenProduct(productId)
    if not ready then return false, reason end
    return Shell.OpenView(Lib.GetProduct(productId).views[1].id)
end
function Shell.SetInMenu(productId, enabled)
    if type(enabled) ~= "boolean" then return false, "Choose whether to add this addon to the menu." end
    local ready, failure = Shell.CanSetInMenu(productId)
    if not ready then return false, failure end
    local product, host = Lib.GetProduct(productId), Shell.hosts[productId]
    if Shell.IsInMenu(productId) == enabled then return true end
    -- A view may refuse Hide while its editor still owns transient resources.
    -- Do not change the durable preference until presentation cleanup succeeds.
    local wasActive = false
    for _, view in ipairs(product.views) do
        local controller = Shell.controllers[view.id]
        if Shell.active == view.id then
            wasActive = true
        end
        if Shell.active == view.id and controller and controller.Hide then
            local ok, result, reason = pcall(controller.Hide, controller)
            if not ok or result == false then
                return RestoreActive(reason or tostring(result))
            end
        end
    end
    local ok, result, reason = pcall(host.CloseDetachedViews)
    if not ok or result == false then
        local failure=reason or tostring(result)
        if wasActive then return RestoreActive(failure) end
        return false,failure
    end
    for _, view in ipairs(product.views) do
        if Shell.views[view.id] then presentation.HideMount(Shell.views[view.id]); Dock(view.id) end
    end
    preferences.SetInMenu(productId,enabled)
    if wasActive and not enabled then Shell.active = nil end
    Shell.Ready()
    if wasActive and not enabled and Shell.active ~= "plugins" then Shell.OpenView("plugins") end
    presentation.CloseQuickMenu()
    return true
end
function Shell.SetNavigationVisible(shown)
    if not shown then
        local ready,reason=Shell.HideActive()
        if not ready then return false,reason end
    end
    presentation.SetNavigationVisible(shown)
    local controller=Shell.active and Shell.controllers[Shell.active]
    if controller then
        if shown and controller.Show then controller:Show();suspended=nil end
    end
    return true
end
function Shell.OpenQuickMenu(button)
    presentation.OpenQuickMenu(button,Shell.GetQuickMenu)
end
function Shell.GetQuickMenu()
    Shell.inventory, Shell.inventoryKnown = Lib.Core.ProductCommands.Inventory()
    local items, seen = {}, {}
    local function AddProduct(id)
        if seen[id] then return end
        seen[id] = true
        local product = Lib.GetProduct(id)
        local host = Shell.hosts[id]
        if product and host and Shell.IsInQuickMenu(id) and Shell.IsProductAvailable(product) and product.GetQuickMenu then
            local contributions = product.GetQuickMenu(host)
            if id == "profiler" then table.insert(items, {text = "Profiler", icon = "performance", action = function() Shell.OpenView("profiler") end, children = contributions})
            else for _, entry in ipairs(contributions) do table.insert(items, entry) end end
        end
    end
    for _, id in ipairs(preferredMenuProducts) do AddProduct(id) end
    for _, id in ipairs(Lib.GetProducts()) do AddProduct(id) end
    table.insert(items, {text = "Settings", icon = "settings", action = Shell.OpenSettings})
    table.insert(items, {text = "About", icon = "about", action = function() Shell.OpenView("about") end})
    return items
end
function Shell.RefreshLayout()
    if not presentation.IsReady() then return end
    presentation.ApplyLayout()
    if Shell.active and Shell.controllers[Shell.active] and presentation.IsExpandedVisible() then
        local controller=Shell.controllers[Shell.active]
        if controller.OnResize then controller:OnResize() elseif controller.RefreshLayout then controller:RefreshLayout() end
    end
end
function Shell.FitContentWidth(required) return presentation.FitContentWidth(required) end
function Shell.RefreshProductAvailability()
    if presentation.IsReady() then Shell.Ready() end
    presentation.CloseQuickMenu()
    if Shell.active and not Available(Shell.active) then Shell.OpenView("plugins") end
    Suite.RefreshLayout()
end
function Shell.Ready()
    Shell.inventory, Shell.inventoryKnown = Lib.Core.ProductCommands.Inventory()
    local builtins = Shell.builtins
    if not builtins then
    builtins = {id = "suite", name = "BootySuite", views = {
        {id = "plugins", label = "Plugins", icon = "groups", create = options.CreatePlugins},
        {id = "about", label = "About", icon = "about", create = options.CreateAbout}}}
    Shell.builtins = builtins
    end
    for _, item in ipairs(builtins.views) do Shell.entries[item.id] = {product = builtins, view = item} end
    Shell.hosts.suite = Shell.hosts.suite or {standalone = false, integrated = true, window = presentation.GetOwnerWindow(), OpenSettings = Shell.OpenSettings, Print = Lib.Print, FitContentWidth = Shell.FitContentWidth}
    local order, items, seen = {}, {}, {}
    local function AddView(id)
        local entry = Shell.entries[id]
        if entry and Shell.IsInMenu(entry.product.id) and Shell.IsProductAvailable(entry.product) and not seen[id] then
            seen[id] = true
            table.insert(order, id)
            table.insert(items, {key=id, text=entry.view.label, icon=entry.view.icon,
                primary=entry.product.views and entry.product.views[1]==entry.view,
                productId=entry.product.id})
        end
    end
    for _, id in ipairs(preferredOrder) do
        if id ~= "plugins" and id ~= "about" then AddView(id) end
    end
    for _, productId in ipairs(Lib.GetProducts()) do
        local product = Lib.GetProduct(productId)
        for _, view in ipairs(product.views) do AddView(view.id) end
    end
    AddView("plugins"); AddView("about")
    Shell.order = order
    presentation.SetNavigation(items,order,{showPage=Shell.OpenView,isAvailable=InMenu})
    if not subscribed then
        Lib.Subscribe("PLAYER_GUILD_UPDATE", Shell, presentation.RefreshAvailability)
        Lib.Subscribe("GUILD_ROSTER_UPDATE", Shell, presentation.RefreshAvailability)
        subscribed=true
    end
    Suite.RefreshLayout()
end

    return Shell
end
