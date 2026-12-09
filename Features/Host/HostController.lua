local Suite, Lib, UI = BootySuite, BootyLib, BootyLib.UI.ComponentsAPI
Suite.Features.HostController = {}
function Suite.Features.HostController.Create(options)
local Shell = {id = "suite", name = "BootySuite", version = Suite.version, apiVersion = 1, hosts = {}, entries = {}, views = {}, controllers = {}, order = {}, providers = {}}
-- Shell is the existing public host descriptor; this controller owns its registry.
local preferredOrder = {"roster", "raid", "statistics", "raidStatistics", "csr", "profiler", "plugins", "about"}
local preferredMenuProducts = {"guild", "raider", "profiler"}
function Shell.IsInMenu(productId)
    local choices = Suite.GetDatabase().menuProducts
    return not choices or choices[productId] ~= false
end
function Shell.IsInQuickMenu(productId)
    local choices = Suite.GetDatabase().quickMenuProducts
    return not choices or choices[productId] ~= false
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
    local db = Suite.GetDatabase()
    db.quickMenuProducts = db.quickMenuProducts or {}
    db.quickMenuProducts[productId] = enabled
    if Shell.menu then Shell.menu:Close() end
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
    if Shell.views[id] then return Shell.views[id] end
    local parent = UI.CreateContainer(nil, Shell.dashboard.pageHost)
    Shell.views[id] = parent
    parent.bootyContentPanel = Shell.dashboard.contentPanel
    parent:SetPoint("TOPLEFT", Shell.dashboard.pageHost, "TOPLEFT", 1.5, -3)
    parent:SetPoint("BOTTOMRIGHT", Shell.dashboard.pageHost, "BOTTOMRIGHT", -1.5, 1.5)
    parent:Hide()
    return parent
end
local function Dock(id)
    local parent = Shell.views[id]
    if not parent then return end
    parent:SetParent(Shell.dashboard.pageHost); parent:ClearAllPoints()
    parent.bootyWidthOwner, parent.bootyWidthInset, parent.bootyHeightOwner, parent.bootyHeightInset = nil, nil, nil, nil
    parent.bootyContentPanel = Shell.dashboard.contentPanel
    parent:SetPoint("TOPLEFT", Shell.dashboard.pageHost, "TOPLEFT", 1.5, -3)
    parent:SetPoint("BOTTOMRIGHT", Shell.dashboard.pageHost, "BOTTOMRIGHT", -1.5, 1.5)
    if UI.WindowStack then UI.WindowStack.Sync(parent) end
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
    if controller and Shell.dashboard.frame:IsVisible() and controller.Show then
        local ok,result,reason=pcall(controller.Show,controller)
        if not ok or result==false then failure=failure.." Restore failed: "..tostring(reason or result) end
    end
    return false,failure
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
        if Shell.views[Shell.active] then Shell.views[Shell.active]:Hide() end
    end
    Shell.active = id; UI.Dashboard.OpenWindow(Shell.dashboard)
    host.window = Shell.dashboard.frame
    Shell.views[id]:Show(); if controller.Show then controller:Show() end
    if Shell.navigation then Shell.navigation.SetActive(id) end
    Suite.RefreshLayout(); return controller
end
function Shell.ToggleView(id)
    if not Available(id) then Lib.Print("This section is unavailable. Guild sections require guild membership."); return false end
    local entry = Shell.entries[id]
    if not Shell.IsInMenu(entry.product.id) then return Shell.hosts[entry.product.id].ToggleDetachedView(id) end
    if Shell.active == id and Shell.dashboard.frame:IsVisible() and not Shell.dashboard.minimized then
        UI.Dashboard.ToggleWindow(Shell.dashboard)
        return Shell.controllers[id] or true
    end
    return Shell.OpenView(id)
end
function Shell.OpenSettings(owner)
    -- UI handlers pass no explicit owner; detached product cogs do.
    if not owner or not owner.GetFrameLevel then owner = Shell.dashboard and Shell.dashboard.frame end
    return Lib.Core.SettingsHost.Open(Shell, {integrated = true, window = owner}, Shell.providers)
end
function Shell.ToggleSettings(owner)
    if not owner or not owner.GetFrameLevel then owner=Shell.dashboard and Shell.dashboard.frame end
    return Lib.Core.SettingsHost.Toggle(Shell,{integrated=true,window=owner},Shell.providers)
end
function Shell.Attach(product)
    if Shell.hosts[product.id] then return Shell.hosts[product.id] end
    for _, view in ipairs(product.views) do
        if view.id == "plugins" or view.id == "about" then error("This view identifier is reserved by Booty Suite: " .. view.id) end
    end
    local host = Lib.Core.ProductHost.Create(product, {integrated = true, window = Shell.dashboard.frame,
        GetParent = Mount, OpenView = Shell.OpenView, ToggleView = Shell.ToggleView,
        OpenSettings = Shell.OpenSettings, ToggleSettings = Shell.ToggleSettings, Print = Lib.Print,
        GetPresentationSetting = Suite.GetSetting})
    host.IsIntegrated = function() return true end
    local close = host.Close
    host.Hide = function()
        local ready, reason = close()
        if ready == false then return false, reason end
        for _, item in ipairs(product.views) do if Shell.active == item.id then Shell.dashboard.frame:Hide() end end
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
        if Shell.views[view.id] then Shell.views[view.id]:Hide(); Dock(view.id) end
    end
    local db = Suite.GetDatabase()
    if type(db.menuProducts) ~= "table" then db.menuProducts = {} end
    db.menuProducts[productId] = enabled
    if wasActive and not enabled then Shell.active = nil end
    Shell.Ready()
    if wasActive and not enabled and Shell.active ~= "plugins" then Shell.OpenView("plugins") end
    if Shell.menu then Shell.menu:Close() end
    return true
end
function Shell.SetNavigationVisible(shown)
    if Shell.navigation then
        for _,button in pairs(Shell.navigation.buttons) do
            if shown and button.navigationIncluded ~= false then button:Show() else button:Hide() end
        end
    end
    local controller=Shell.active and Shell.controllers[Shell.active]
    if controller then
        if shown and controller.Show then controller:Show()
        elseif not shown and controller.Hide then controller:Hide() end
    end
end
function Shell.HideActive()
    local controller=Shell.active and Shell.controllers[Shell.active]
    if controller and controller.Hide then return controller:Hide() end
end
function Shell.OpenQuickMenu(button)
    if not Shell.menu then Shell.menu=UI.CreateCascadingMenu(function(action) if type(action)=="function" then action() end end) end
    Shell.menu:Open(button,Shell.GetQuickMenu())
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
    local view = Shell.dashboard
    if not view then return end
    if Shell.navigation then Shell.navigation.Apply() else UI.Dashboard.ApplyChrome(view, Suite.GetSetting) end
    if Shell.active and Shell.controllers[Shell.active] and view.frame:IsVisible() and not view.minimized then
        local controller = Shell.controllers[Shell.active]
        if controller.OnResize then controller:OnResize() elseif controller.RefreshLayout then controller:RefreshLayout() end
    end
end
function Shell.FitContentWidth(required)
    local view=Shell.dashboard
    -- Navigation publishes this from its permanent chrome and mounting insets.
    -- Anchored child GetWidth can still report the previous resize in 1.12.
    local inset=350-(view.contentPanel.bootyMinimumWidth or 339)
    local minimum=math.max(350,(required or 0)+inset)
    if not view.minimized then
        view.frame:SetMinResize(minimum,380)
        view.frame:SetMaxResize(math.max(1100,minimum),760)
        if required and view.frame:GetWidth()<minimum then view.frame:SetWidth(minimum) end
    end
    return view.frame:GetWidth()-inset
end
function Shell.RefreshProductAvailability()
    if Shell.dashboard then Shell.Ready() end
    if Shell.menu then Shell.menu:Close() end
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
    Shell.hosts.suite = Shell.hosts.suite or {standalone = false, integrated = true, window = Shell.dashboard.frame, OpenSettings = Shell.OpenSettings, Print = Lib.Print, FitContentWidth = Shell.FitContentWidth}
    local order, items, seen, usedIcons = {}, {}, {}, {}
    local fallbackIcons = {"info", "analyze", "health", "memory", "rules", "loot_tools", "raid_tools", "link", "dice"}
    local function AddView(id)
        local entry = Shell.entries[id]
        if entry and Shell.IsInMenu(entry.product.id) and Shell.IsProductAvailable(entry.product) and not seen[id] then
            seen[id] = true
            table.insert(order, id)
            local icon = entry.product.views and entry.product.views[1] == entry.view and UI.GetProductIcon(entry.product) or entry.view.icon or "groups"
            if usedIcons[icon] then
                for _, candidate in ipairs(fallbackIcons) do if not usedIcons[candidate] then icon=candidate;break end end
            end
            usedIcons[icon] = true
            table.insert(items, {key = id, text = entry.view.label,
                icon = UI.ClassicAsset("Icons\\" .. icon .. ".tga")})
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
    if Shell.navigation then
        Shell.navigation.SetItems(items, order)
        Shell.navigation.RefreshAvailability()
        Suite.RefreshLayout()
        return
    end
    Shell.navigation = UI.Navigation.Create({dashboard = Shell.dashboard.frame, sidebar = Shell.dashboard.sidebar,
        contentPanel = Shell.dashboard.contentPanel, toggleButton = Shell.dashboard.sidebarToggle,
        toggleButtonClassicIcon = Shell.dashboard.sidebarToggleClassicIcon, order = order, items = items,
        ensure = Suite.GetDatabase, get = Suite.GetSetting, set = Suite.SetSetting, showPage = Shell.OpenView,
        isAvailable = InMenu, fallbackPage = "plugins", applyChrome = function() UI.Dashboard.ApplyChrome(Shell.dashboard, Suite.GetSetting) end})
    Shell.dashboard.sidebarToggle:SetScript("OnClick", function() Shell.navigation.Toggle() end)
    Lib.Subscribe("PLAYER_GUILD_UPDATE", Shell, function() Shell.navigation.RefreshAvailability() end)
    Lib.Subscribe("GUILD_ROSTER_UPDATE", Shell, function() Shell.navigation.RefreshAvailability() end)
    Suite.RefreshLayout()
end

    return Shell
end
