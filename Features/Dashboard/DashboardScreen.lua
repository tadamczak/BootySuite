local UI = BootyLib.UI.ComponentsAPI
local Dashboard = {}
BootySuite.Features.DashboardScreen = Dashboard
function Dashboard.CreateWindow(version)
    return UI.Dashboard.CreateWindow(version, {name="BootySuiteDashboard",title="Booty Suite"})
end
function Dashboard.Stop(view)
    view.frame:UnregisterEvent("PLAYER_LOGIN")
    view.frame:SetScript("OnEvent",nil)
end
function Dashboard.Bind(view, options)
    local db = options.GetDatabase()
    local committingHide=false
    local function Report(ready,reason)
        if ready==false then BootyLib.Print(reason) end
        return ready,reason
    end
    local function Close() return Report(options.CloseWindow()) end
    view.statusBar = UI.Dashboard.CreateStatusBar(view.frame)
    view.frame.bootyStatusBar = view.statusBar
    view.settingsButton:SetScript("OnClick", options.ToggleSettings)
    local function SaveGeometry()
        options.SaveGeometry(view.frame:GetWidth(),view.frame:GetHeight(),view.frame:GetLeft(),view.frame:GetBottom())
    end
    UI.Dashboard.BindWindow(view, {isLootMasterMode = function() return false end, isTabLayout = function() return db.menuStyle ~= "buttons" end,
        statusBar = view.statusBar,
        saveGeometry = SaveGeometry, saveLootGeometry = SaveGeometry, refreshLayout = function() options.RefreshLayout() end,
        applyLayout = function() options.RefreshLayout() end, applyOrRefreshLayout = function() options.RefreshLayout() end,
        setNavigationVisible = function(shown)
            -- Suspension is requested before shared chrome commits minimization.
            if shown then options.SetNavigationVisible(true) end
        end})
    local toggleMinimize=view.ToggleMinimize
    view.ToggleMinimize=function(restoreOnly)
        if not view.minimized then
            local ready,reason=options.SetNavigationVisible(false)
            if ready==false then return false,reason end
        end
        toggleMinimize(restoreOnly)
        return true
    end
    view.minimizeButton:SetScript("OnClick",function() return Report(view.ToggleMinimize()) end)
    view.closeButton:SetScript("OnClick",Close)
    view.HideWindow=function()
        committingHide=true
        local ok,reason=pcall(view.frame.Hide,view.frame)
        committingHide=false
        if not ok then error(reason) end
    end
    -- Bind the view first so the late login restore retains the Suite database.
    UI.Dashboard.RestoreGeometry(view.frame, db)
    view.frame:Hide()
    local hide = view.frame:GetScript("OnHide")
    view.frame:SetScript("OnHide", function()
        if hide then hide() end
        if not committingHide then Report(options.WindowHidden()) end
    end)
    local minimap = UI.Dashboard.CreateMinimapButton({name = "BootySuiteMinimapButton", title = "Booty Suite", ensureDatabase = options.GetDatabase,
        getAngle = function() return db.minimap.angle end, getPosition = function() return db.minimap.x, db.minimap.y end,
        setPosition = function(x, y) options.SaveMinimapPosition(x,y) end,
        onOpen = function()
            if view.frame:IsVisible() and not view.minimized then return Close()
            else return options.OpenDefaultView() end
        end,
        onContextMenu = function(button)
            options.OpenQuickMenu(button)
        end})
    view.minimap=minimap
    minimap.Position()
    if db.hideMinimapIcon then minimap:Hide() end
    return minimap
end

-- Own native presentation resources; composition publishes the legacy handles
-- for external diagnostics, while internal callers use these operations only.
function Dashboard.Create(publish, settings)
    local view, navigation, menu
    local productIconInput={views={{}}}
    local presentation={}
    function presentation.CreateWindow(version)
        view=Dashboard.CreateWindow(version)
        publish("dashboard",view)
        return view.frame
    end
    function presentation.Bind(options)
        local minimap=Dashboard.Bind(view,options)
        publish("minimap",minimap)
    end
    function presentation.IsReady() return view~=nil end
    function presentation.GetOwnerWindow() return view and view.frame end
    function presentation.ResolveOwner(owner)
        if not owner or not owner.GetFrameLevel then return presentation.GetOwnerWindow() end
        return owner
    end
    function presentation.IsVisible() return view and view.frame:IsVisible() end
    function presentation.IsExpandedVisible() return presentation.IsVisible() and not view.minimized end
    function presentation.OpenWindow() return UI.Dashboard.OpenWindow(view) end
    function presentation.HideWindow() return view.HideWindow() end
    function presentation.RestoreWindow() return view.frame:Show() end
    function presentation.SetMinimapVisible(shown)
        if shown then view.minimap:Show() else view.minimap:Hide() end
    end
    function presentation.CreateMount()
        local parent=UI.CreateContainer(nil,view.pageHost)
        parent.bootyContentPanel=view.contentPanel
        parent:SetPoint("TOPLEFT",view.pageHost,"TOPLEFT",1.5,-3)
        parent:SetPoint("BOTTOMRIGHT",view.pageHost,"BOTTOMRIGHT",-1.5,1.5)
        parent:Hide()
        return parent
    end
    function presentation.Dock(parent)
        parent:SetParent(view.pageHost);parent:ClearAllPoints()
        parent.bootyWidthOwner,parent.bootyWidthInset,parent.bootyHeightOwner,parent.bootyHeightInset=nil,nil,nil,nil
        parent.bootyContentPanel=view.contentPanel
        parent:SetPoint("TOPLEFT",view.pageHost,"TOPLEFT",1.5,-3)
        parent:SetPoint("BOTTOMRIGHT",view.pageHost,"BOTTOMRIGHT",-1.5,1.5)
        if UI.WindowStack then UI.WindowStack.Sync(parent) end
    end
    function presentation.ShowMount(parent) parent:Show() end
    function presentation.HideMount(parent) parent:Hide() end
    function presentation.SetActive(id) if navigation then navigation.SetActive(id) end end
    function presentation.SetNavigationVisible(shown)
        if navigation then
            for _,button in pairs(navigation.buttons) do
                if shown and button.navigationIncluded~=false then button:Show() else button:Hide() end
            end
        end
    end
    function presentation.ApplyLayout()
        if navigation then navigation.Apply() else UI.Dashboard.ApplyChrome(view,settings.get) end
    end
    function presentation.FitContentWidth(required)
        -- Navigation owns the permanent chrome inset; do not read stale child bounds.
        local inset=350-(view.contentPanel.bootyMinimumWidth or 339)
        local minimum=math.max(350,(required or 0)+inset)
        if not view.minimized then
            view.frame:SetMinResize(minimum,380)
            view.frame:SetMaxResize(math.max(1100,minimum),760)
            if required and view.frame:GetWidth()<minimum then view.frame:SetWidth(minimum) end
        end
        return view.frame:GetWidth()-inset
    end
    function presentation.RefreshAvailability() if navigation then navigation.RefreshAvailability() end end
    function presentation.SetNavigation(definitions,order,actions)
        -- Display values are handed over by the host; reuse that temporary list.
        local items,usedIcons=definitions,{}
        local fallbackIcons={"info","analyze","health","memory","rules","loot_tools","raid_tools","link","dice"}
        for _,definition in ipairs(definitions) do
            productIconInput.id=definition.productId
            productIconInput.views[1].icon=definition.icon
            local icon=definition.primary and UI.GetProductIcon(productIconInput) or definition.icon or "groups"
            if usedIcons[icon] then
                for _,candidate in ipairs(fallbackIcons) do if not usedIcons[candidate] then icon=candidate;break end end
            end
            usedIcons[icon]=true
            definition.icon=UI.ClassicAsset("Icons\\"..icon..".tga")
            definition.primary,definition.productId=nil,nil
        end
        if navigation then
            navigation.SetItems(items,order)
            navigation.RefreshAvailability()
            return
        end
        navigation=UI.Navigation.Create({dashboard=view.frame,sidebar=view.sidebar,
            contentPanel=view.contentPanel,toggleButton=view.sidebarToggle,
            toggleButtonClassicIcon=view.sidebarToggleClassicIcon,order=order,items=items,
            ensure=settings.ensure,get=settings.get,set=settings.set,showPage=actions.showPage,
            isAvailable=actions.isAvailable,fallbackPage="plugins",
            applyChrome=function() UI.Dashboard.ApplyChrome(view,settings.get) end})
        publish("navigation",navigation)
        view.sidebarToggle:SetScript("OnClick",function() navigation.Toggle() end)
    end
    function presentation.OpenQuickMenu(button,getItems)
        if not menu then
            menu=UI.CreateCascadingMenu(function(action) if type(action)=="function" then action() end end)
            publish("menu",menu)
        end
        menu:Open(button,getItems())
    end
    function presentation.CloseQuickMenu() if menu then menu:Close() end end
    function presentation.Stop()
        if not view then return true end
        local failures={}
        local function Release(callback,owner)
            local ok,result,reason=pcall(callback,owner)
            if not ok or result==false then table.insert(failures,tostring(reason or result)) end
        end
        Release(Dashboard.Stop,view)
        if view.minimap then Release(view.minimap.Hide,view.minimap) end
        if view.HideWindow then Release(view.HideWindow) else Release(view.frame.Hide,view.frame) end
        if table.getn(failures)>0 then return false,table.concat(failures," ") end
        return true
    end
    return presentation
end
