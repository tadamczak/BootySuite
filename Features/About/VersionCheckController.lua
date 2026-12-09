local Booty = BootySuite

local VersionCheck = {}
Booty.Features.VersionCheckController = VersionCheck

local TOPIC = "VERSION"
local QUERY = "QUERY"
local RESPONSE = "RESPONSE"
local QUERY_COOLDOWN = 60

function VersionCheck.Create(options, database, notification)
    local UI = Booty.UI.ComponentsAPI
    local releaseVersion = options.releaseVersion
    local peerVersion = options.addonVersion or releaseVersion
    local frame = UI.CreateContainer(nil, UIParent)
    local channels = {}
    local lastQueryAt = -QUERY_COOLDOWN
    local shownVersions = {}
    local welcomeShown = false
    local checkDeadline = nil
    local status = "Failed to check for update. Check GitHub for latest version."

    local function SetStatus(value, successful)
        status = value
        if successful then
            database.Ensure()
            database.SetLastSuccessfulCheck(time())
        end
        if options.onStatusChanged then options.onStatusChanged(value, database.GetLastSuccessfulCheck()) end
    end

    local function Notify(remoteVersion)
        database.Ensure()
        database.SetLatestKnownVersion(Booty.Services.Version.SelectLatest(database.GetLatestKnownVersion(), remoteVersion))
        SetStatus("New version available!", true)
        if shownVersions[remoteVersion] then return end
        shownVersions[remoteVersion] = true
        DEFAULT_CHAT_FRAME:AddMessage("|cffffcc00Booty Suite:|r New version " .. remoteVersion .. " is available. Installed version: " .. peerVersion .. ".")
        notification.Show(remoteVersion)
    end

    local function SendQuery(force)
        local now = GetTime()
        if not force and now - lastQueryAt < QUERY_COOLDOWN then return 0 end
        lastQueryAt = now
        Booty.Services.AddonMessage.GetAvailableChannels(channels)
        local index
        for index = 1, table.getn(channels) do
            Booty.Services.AddonMessage.Send(TOPIC, QUERY, peerVersion, channels[index])
        end
        if table.getn(channels) > 0 then
            SetStatus("Checking...", false)
            checkDeadline = now + 5
            frame:SetScript("OnUpdate", function()
                if checkDeadline and GetTime() >= checkDeadline then
                    checkDeadline = nil
                    this:SetScript("OnUpdate", nil)
                    if Booty.Services.Version.IsNewer(database.GetLatestKnownVersion(), peerVersion) then
                        SetStatus("New version available!", false)
                    elseif status ~= "New version available!" then
                        SetStatus("Up to date!", false)
                    end
                end
            end)
        else
            checkDeadline = nil; frame:SetScript("OnUpdate", nil)
            if Booty.Services.Version.IsNewer(database.GetLatestKnownVersion(), peerVersion) then
                SetStatus("New version available!", false)
            else SetStatus("Failed to check for update. Check GitHub for latest version.", false) end
        end
        return table.getn(channels)
    end

    local function HandleMessage(prefix, message, channel)
        local topic, action, remoteVersion = Booty.Services.AddonMessage.Decode(prefix, message)
        if topic ~= TOPIC or not Booty.Services.Version.Parse(remoteVersion) then return end
        if action == QUERY and Booty.Services.Version.IsNewer(peerVersion, remoteVersion) then
            Booty.Services.AddonMessage.Send(TOPIC, RESPONSE, peerVersion, channel)
        elseif action == RESPONSE and Booty.Services.Version.IsNewer(remoteVersion, peerVersion) then
            Notify(remoteVersion)
        end
    end

    frame:RegisterEvent("CHAT_MSG_ADDON")
    frame:RegisterEvent("PLAYER_ENTERING_WORLD")
    frame:SetScript("OnEvent", function()
        if event == "CHAT_MSG_ADDON" then
            HandleMessage(arg1, arg2, arg3)
        elseif event == "PLAYER_ENTERING_WORLD" then
            if not welcomeShown then
                welcomeShown = true
                database.Ensure()
                if not Booty.GetSetting("suppressLoginMessage") then
                    DEFAULT_CHAT_FRAME:AddMessage("|cffffcc00Booty Suite " .. options.addonVersion .. " loaded.|r Type |cffffffff/bs|r to open the addon.")
                end
            end
            SendQuery(false)
        end
    end)

    return {
        Stop = function()
            checkDeadline=nil
            frame:SetScript("OnUpdate",nil)
            frame:SetScript("OnEvent",nil)
            frame:UnregisterEvent("CHAT_MSG_ADDON")
            frame:UnregisterEvent("PLAYER_ENTERING_WORLD")
            notification.Hide()
        end,
        CheckNow = function()
            local sent = SendQuery(true)
            if sent > 0 then
                options.printMessage("Checking for newer Booty Suite releases among online guild and group members.")
            else
                options.printMessage("Version check needs an online guild, party, or raid channel.")
            end
            return sent
        end,
        GetLatestKnownVersion = function() return database.GetLatestKnownVersion() end,
        GetStatus = function() return status end,
        GetLastSuccessfulCheck = function() return database.GetLastSuccessfulCheck() end,
        HandleMessage = HandleMessage,
        frame = frame,
    }
end
