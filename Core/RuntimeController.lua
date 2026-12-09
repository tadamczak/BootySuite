local Suite = BootySuite
Suite.Core.RuntimeController = {}
function Suite.Core.RuntimeController.Create(host, options)
    local runtime = {initialized=false}
    local function Initialize()
        host.dashboard = options.dashboard.CreateWindow(Suite.version)
        host.versionCheck = options.CreateVersionCheck(host.dashboard.frame)
        host.minimap = options.dashboard.Bind(host.dashboard, {
            GetDatabase=Suite.GetDatabase, ToggleSettings=host.ToggleSettings,
            RefreshLayout=function() return Suite.RefreshLayout() end,
            SetNavigationVisible=host.SetNavigationVisible, HideActive=host.HideActive,
            SaveGeometry=Suite.Core.DatabaseService.SaveGeometry,
            SaveMinimapPosition=Suite.Core.DatabaseService.SaveMinimapPosition,
            OpenDefaultView=function() return host.OpenView(host.active or host.order[1]) end,
            OpenQuickMenu=function(button) return host.OpenQuickMenu(button) end,
        })
        runtime.initialized=true
        return true
    end
    function runtime.Initialize()
        if runtime.initialized then return true end
        -- Keep a failed partial owner visible to diagnostics instead of allocating it again.
        if runtime.failure then return false,runtime.failure end
        local ok,result=pcall(Initialize)
        if not ok then
            runtime.failure=tostring(result)
            local function Release(callback,owner)
                local released,value,reason=pcall(callback,owner)
                if not released or value==false then
                    runtime.failure=runtime.failure.." Cleanup failed: "..tostring(reason or value)
                end
            end
            if host.versionCheck then Release(host.versionCheck.Stop) end
            local view=host.dashboard
            if view then
                Release(options.dashboard.Stop,view)
                if view.minimap then Release(view.minimap.Hide,view.minimap) end
                Release(view.frame.Hide,view.frame)
            end
            return false,runtime.failure
        end
        return result
    end
    return runtime
end
