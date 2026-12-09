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
            options.SetNavigationVisible(shown)
        end})
    -- Bind the view first so the late login restore retains the Suite database.
    UI.Dashboard.RestoreGeometry(view.frame, db)
    view.frame:Hide()
    local hide = view.frame:GetScript("OnHide")
    view.frame:SetScript("OnHide", function()
        if hide then hide() end
        options.HideActive()
    end)
    local minimap = UI.Dashboard.CreateMinimapButton({name = "BootySuiteMinimapButton", title = "Booty Suite", ensureDatabase = options.GetDatabase,
        getAngle = function() return db.minimap.angle end, getPosition = function() return db.minimap.x, db.minimap.y end,
        setPosition = function(x, y) options.SaveMinimapPosition(x,y) end,
        onOpen = function()
            if view.frame:IsVisible() and not view.minimized then view.frame:Hide()
            else options.OpenDefaultView() end
        end,
        onContextMenu = function(button)
            options.OpenQuickMenu(button)
        end})
    view.minimap=minimap
    minimap.Position()
    if db.hideMinimapIcon then minimap:Hide() end
    return minimap
end
