local Suite, Lib = BootySuite, BootyLib
local defaults = {menuStyle = "buttons", useIconTabs = false, sidebarCollapsed = false, hideHeaderBar = false,
    hideHeaderLogo = false, hideHeaderName = false, hideStatusVersionBar = false, hideMinimapIcon = false}
Lib.Data.RegisterOwner("suite", "BootySuiteDB", function(key)
    return string.sub(key, 1, 6) == "window" or defaults[key] ~= nil or key == "minimap" or key == "menuProducts" or key == "quickMenuProducts"
end, function(db)
    for key, value in pairs(defaults) do if db[key] == nil then db[key] = value end end
    if type(db.minimap) ~= "table" then db.minimap = {angle = 220} end
    if type(db.menuProducts) ~= "table" then db.menuProducts = {} end
    if type(db.quickMenuProducts) ~= "table" then
        db.quickMenuProducts = {}
        for id, value in pairs(db.menuProducts) do db.quickMenuProducts[id] = value end
    end
end)
function Suite.GetDatabase() return Lib.Data.Ensure("suite") end
Suite.Database.Ensure = Suite.GetDatabase
function Suite.GetSetting(key)
    local owner = Lib.Data.GetOwner("lib")
    if owner and owner.OwnsField(key) then return Lib.Data.Ensure("lib")[key] end
    return Suite.GetDatabase()[key]
end
function Suite.SetSetting(key, value)
    local owner = Lib.Data.GetOwner("lib")
    if owner and owner.OwnsField(key) then Lib.Data.Ensure("lib")[key] = value else Suite.GetDatabase()[key] = value end
    if Suite.RefreshLayout then Suite.RefreshLayout() end
end

Suite.Core.DatabaseService = {}
function Suite.Core.DatabaseService.SaveGeometry(width,height,left,bottom)
    local db=Suite.GetDatabase()
    db.windowWidth,db.windowHeight,db.windowLeft,db.windowBottom=width,height,left,bottom
end
function Suite.Core.DatabaseService.SaveMinimapPosition(x,y)
    local db=Suite.GetDatabase()
    db.minimap.x,db.minimap.y=x,y
end

function Suite.Core.DatabaseService.GetLatestKnownVersion() return BootySuiteDB and BootySuiteDB.latestKnownVersion end
function Suite.Core.DatabaseService.GetLastSuccessfulCheck() return BootySuiteDB and BootySuiteDB.lastSuccessfulVersionCheck end
function Suite.Core.DatabaseService.SetLatestKnownVersion(value) Suite.GetDatabase().latestKnownVersion=value end
function Suite.Core.DatabaseService.SetLastSuccessfulCheck(value) Suite.GetDatabase().lastSuccessfulVersionCheck=value end
Suite.Core.DatabaseService.Ensure=Suite.GetDatabase

function Suite.Core.DatabaseService.IsInMenu(id)
    local choices=Suite.GetDatabase().menuProducts
    return not choices or choices[id]~=false
end
function Suite.Core.DatabaseService.IsInQuickMenu(id)
    local choices=Suite.GetDatabase().quickMenuProducts
    return not choices or choices[id]~=false
end
function Suite.Core.DatabaseService.SetInMenu(id,value)
    local db=Suite.GetDatabase()
    if type(db.menuProducts)~="table" then db.menuProducts={} end
    db.menuProducts[id]=value
end
function Suite.Core.DatabaseService.SetInQuickMenu(id,value)
    local db=Suite.GetDatabase()
    db.quickMenuProducts=db.quickMenuProducts or {}
    db.quickMenuProducts[id]=value
end
