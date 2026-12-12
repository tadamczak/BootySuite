local Booty = BootySuite
local About = {}
Booty.Features.AboutScreen = About

function About.Create(page, version, options)
    options = options or {}
    return Booty.UI.ComponentsAPI.CreateProductAboutPanel(page, {
        name = "Booty Suite", version = version,
        author = "Created by Bootybaker", footer = "Booty Suite™ - All rights reserved.",
        showUpdateCheck = true, checkVersion = options.checkVersion,
        getVersionStatus = options.getVersionStatus, getLastSuccessfulCheck = options.getLastSuccessfulCheck,
    })
end
