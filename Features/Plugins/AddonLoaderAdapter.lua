local Loader = {}
BootySuite.Features.AddonLoaderAdapter = Loader
function Loader.GetDependencies(name)
    local dependencies={}
    if type(GetAddOnDependencies)=="function" then
        local values={pcall(GetAddOnDependencies,name)}
        if values[1] then
            for index=2,table.getn(values) do
                if type(values[index])=="string" then dependencies[values[index]]=true end
            end
        end
    end
    return dependencies
end
function Loader.SetEnabled(name,enabled)
    local action
    if enabled then action=EnableAddOn else action=DisableAddOn end
    if type(action)~="function" then return false,"The client cannot change addon loading." end
    local ok,failure=pcall(action,name)
    if not ok or failure==false or failure==0 then return false,tostring(failure) end
    return true
end
function Loader.Reload()
    if type(ReloadUI)~="function" then return false,"Reload is unavailable." end
    local ok,result=pcall(ReloadUI)
    if not ok or result==false or result==0 then return false,tostring(result) end
    return true
end
