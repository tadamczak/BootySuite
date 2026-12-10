local Suite, Lib = BootySuite, BootyLib
Suite.Core.DiagnosticsAPI = {}
function Suite.Core.DiagnosticsAPI.GetProfilingTargets(Shell)
    local diagnostics = Lib.Diagnostics
    local descriptor = diagnostics.CreateProfilingDescriptor(Suite.version,
        "Suite navigation, product presentation, settings opening (including the dashboard cog) and dashboard layout. Feature-controller work is attributed separately when selected.")
    diagnostics.AddProfilingFunction(descriptor, Shell, "OpenView", "Open view")
    diagnostics.AddProfilingFunction(descriptor, Shell, "OpenProduct", "Open product")
    diagnostics.AddProfilingFunction(descriptor, Shell, "OpenSettings", "Open settings")
    diagnostics.AddProfilingFunction(descriptor, Suite, "RefreshLayout", "Dashboard layout", false, 0, 0)
    diagnostics.AddProfilingScript(descriptor, Shell.dashboard and Shell.dashboard.settingsButton, "OnClick", "Dashboard settings cog", true)
    return descriptor
end
