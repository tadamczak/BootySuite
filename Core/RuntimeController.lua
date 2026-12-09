local Suite = BootySuite
Suite.Core.RuntimeController = {}
function Suite.Core.RuntimeController.Create(host, options)
    local runtime = {initialized=false}
    local function Initialize()
        local owner = options.presentation.CreateWindow(Suite.version)
        host.versionCheck = options.CreateVersionCheck(owner)
        options.presentation.Bind({
            GetDatabase=Suite.GetDatabase, ToggleSettings=host.ToggleSettings,
            RefreshLayout=function() return Suite.RefreshLayout() end,
            SetNavigationVisible=host.SetNavigationVisible,
            CloseWindow=host.CloseWindow, WindowHidden=host.WindowHidden,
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
            Release(options.presentation.Stop)
            return false,runtime.failure
        end
        return result
    end
    return runtime
end
