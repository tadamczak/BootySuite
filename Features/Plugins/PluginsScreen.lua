local Lib, UI = BootyLib, BootyLib.UI.ComponentsAPI
BootySuite.Features.PluginsScreen = {}
function BootySuite.Features.PluginsScreen.Create(parent,host,Plugins)
    local frame=UI.CreateContainer(nil,parent);frame:SetAllPoints(parent)
    local page=UI.CreateResponsiveCanvas(frame,"BootySuitePluginsScroll")
    local controller={frame=frame,page=page,rows={}}
    local title=UI.CreateHeading(page,"Plugins",1,"gold","groups")
    local hint=UI.CreateComponentLabel(page,nil,"white")
    hint:SetJustifyH("LEFT")
    controller.hint=hint
    hint:SetText("Choose where addons appear. Loading changes require /reload.")
    local function Font(label,size)
        local font,_,flags=label:GetFont()
        label:SetFont(font,size,flags);label:SetHeight(size+4)
        if label.SetWordWrap then label:SetWordWrap(false) end
        if label.SetNonSpaceWrap then label:SetNonSpaceWrap(false) end
    end
    local function Cell(label,text,parent,x,y,width)
        Font(label,11);label:ClearAllPoints();label:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y)
        label:SetWidth(0);label:SetText(text)
        label:SetWidth(math.max(1,label:GetStringWidth()+2))
    end
    local headers,headerTitles={},{"Addon","Version","Status","Menu","Quick"}
    for _,text in ipairs(headerTitles) do
        local label=UI.CreateComponentLabel(page,nil,"gold");label:SetJustifyH("LEFT")
        table.insert(headers,label)
    end
    controller.headers=headers
    local function HideOwnedTooltip()
        if GameTooltip and type(GameTooltip.GetOwner)=="function" and GameTooltip:GetOwner()==this then GameTooltip:Hide() end
    end
    local function LabelTooltip(parent,label,title,description)
        local hit=UI.AttachLabelTooltip(parent,label,title,description)
        hit:SetScript("OnHide",HideOwnedTooltip)
        return hit
    end
    headers[4].tooltip=LabelTooltip(page,headers[4],"Add to menu","Show addons in the Suite window menu.")
    headers[5].tooltip=LabelTooltip(page,headers[5],"Add to Quick Menu","Show addons in the separate Quick Menu.")
    local function UpdateMessage(ok,failure)
        if not ok then Lib.Print(failure) end
        controller:Refresh()
    end
    local function EnsureRow(name)
        if controller.rows[name] then return controller.rows[name] end
        local row=UI.CreateContainer(nil,page)
        row.label=UI.CreateComponentLabel(row,nil,"white");row.label:SetText(name);row.label:SetJustifyH("LEFT")
        row.status=UI.CreateComponentLabel(row,nil,"gray")
        row.status:SetJustifyH("LEFT")
        row.version=UI.CreateComponentLabel(row,nil,"gold");row.version:SetJustifyH("LEFT")
        row.labelTooltip=LabelTooltip(row,row.label,name,function() return row.description end)
        row.versionTooltip=LabelTooltip(row,row.version,name.." version",function() return row.versionText end)
        row.statusTooltip=LabelTooltip(row,row.status,name.." status",function() return row.statusText end)
        row.toggle=UI.CreateButton(row,nil,"Enabled",95,26)
        row.toggle:SetScript("OnClick",function()
            UpdateMessage(Plugins.ToggleEnabled(name))
        end)
        row.stop=UI.CreateButton(row,nil,"Stop",76,26)
        row.stop:SetScript("OnClick",function()
            UpdateMessage(Plugins.ToggleStopped(name))
        end)
        row.open=UI.CreateButton(row,nil,"Open",72,26)
        row.open:SetScript("OnClick",function() UpdateMessage(Plugins.Open(name)) end)
        row.menuSlot=UI.CreateContainer(nil,row);row.menuSlot:SetHeight(26)
        row.addToMenu=UI.Settings.CreateCheckbox(row.menuSlot,0,0,"Add to menu",name,nil,{
            ensure=function() end,
            get=function() return Plugins.IsInMenu(name) end,
            set=function(_,value) UpdateMessage(Plugins.SetInMenu(name,value)) end,
        })
        row.addToMenu:ClearAllPoints();row.addToMenu:SetPoint("LEFT",row.menuSlot,"LEFT",0,0)
        row.quickSlot=UI.CreateContainer(nil,row);row.quickSlot:SetHeight(26)
        row.addToQuickMenu=UI.Settings.CreateCheckbox(row.quickSlot,0,0,"Add to Quick Menu",name,nil,{
            ensure=function() end,
            get=function() return Plugins.IsInQuickMenu(name) end,
            set=function(_,value) UpdateMessage(Plugins.SetInQuickMenu(name,value)) end,
        })
        row.addToQuickMenu:ClearAllPoints();row.addToQuickMenu:SetPoint("LEFT",row.quickSlot,"LEFT",0,0)
        UI.AttachTooltip(row.addToMenu,"Add to menu","Show this addon in the Suite window menu.")
        UI.AttachTooltip(row.addToQuickMenu,"Add to Quick Menu","Show this addon in the separate Quick Menu.")
        row.actions={row.menuSlot,row.quickSlot,row.open,row.toggle,row.stop}
        controller.rows[name]=row
        return row
    end
    local reload=UI.CreateButton(page,nil,"Reload UI",120,28)
    controller.reload=reload
    reload:SetScript("OnClick",function() UpdateMessage(Plugins.Reload()) end)
    local widths,columns={},{}
    local function TextWidth(label,text)
        Font(label,11);label:SetWidth(0);label:SetText(text);return math.ceil(label:GetStringWidth())+2
    end
    local function MeasureColumns()
        for index,label in ipairs(headers) do widths[index]=TextWidth(label,headerTitles[index]) end
        widths[6],widths[7],widths[8]=44,54,50
        for _,name in ipairs(controller.names) do
            local row=controller.rows[name]
            widths[1]=math.max(widths[1],TextWidth(row.label,name))
            widths[2]=math.max(widths[2],TextWidth(row.version,row.versionText))
            widths[3]=math.max(widths[3],TextWidth(row.status,row.statusText))
            for index,button in ipairs({row.open,row.toggle,row.stop}) do
                widths[index+5]=math.max(widths[index+5],TextWidth(button.label,button:GetText())+12)
            end
        end
        local x=0
        for index=1,8 do columns[index]=x;x=x+widths[index]+6 end
        controller.tableWidth=x-6
    end
    local function Measure(width)
        Font(title,16);title:ClearAllPoints();title:SetPoint("TOPLEFT",page,"TOPLEFT",8,-8)
        Font(hint,11);hint:ClearAllPoints();hint:SetPoint("TOPLEFT",page,"TOPLEFT",8,-32)
        hint:SetWidth(0);hint:SetWidth(hint:GetStringWidth()+2)
        controller.contentWidth=math.max(controller.tableWidth+16,hint:GetWidth()+16)
        for index,label in ipairs(headers) do
            Cell(label,headerTitles[index],page,8+columns[index],54,widths[index]);label:Show()
            if label.tooltip then label.tooltip:Show() end
        end
        local y=74
        for _,name in ipairs(controller.names) do
            local row=controller.rows[name]
            row:ClearAllPoints();row:SetPoint("TOPLEFT",page,"TOPLEFT",8,-y);row:SetWidth(controller.tableWidth);row:SetHeight(24)
            Cell(row.label,name,row,columns[1],3,widths[1])
            Cell(row.version,row.versionText,row,columns[2],3,widths[2])
            Cell(row.status,row.statusText,row,columns[3],3,widths[3])
            for index,action in ipairs(row.actions) do
                local column=index+3
                action:ClearAllPoints();action:SetPoint("TOPLEFT",row,"TOPLEFT",columns[column],0)
                action:SetWidth(widths[column]);action:SetHeight(20)
            end
            for _,button in ipairs({row.open,row.toggle,row.stop}) do
                button.bootyFitFontSize=11;Font(button.label,11);button.label:SetWidth(button:GetWidth()-8)
            end
            for _,check in ipairs({row.addToMenu,row.addToQuickMenu}) do
                check:SetWidth(16);check:SetHeight(16);check:ClearAllPoints();check:SetPoint("CENTER",check:GetParent(),"CENTER",0,0)
                check.label:Hide();check.labelHit:Hide()
            end
            y=y+24
        end
        reload:SetHeight(22);reload:SetWidth(84);reload.bootyFitFontSize=11;Font(reload.label,11);reload.label:SetWidth(76)
        reload:ClearAllPoints();reload:SetPoint("TOPLEFT",page,"TOPLEFT",8,-y-8)
        return y+38
    end
    function controller:Refresh()
        local inventory=Plugins.Inventory()
        self.names=Plugins.GetNames(inventory)
        local active={}
        for _,name in ipairs(self.names) do
            active[name]=true
            local row=EnsureRow(name)
            local state=Plugins.GetRow(name,inventory,row.state)
            row.state=state
            row.description=state.description
            row.versionText=state.version
            row.statusText=state.status
            row.toggle:SetText(state.enabled and "Disable" or "Enable")
            UI.SetButtonEnabled(row.toggle,state.canEnable)
            row.stop:SetText(state.stopped and "Resume" or "Stop")
            UI.SetButtonEnabled(row.stop,state.canStop)
            UI.SetButtonEnabled(row.open,state.canOpen)
            row.addToMenu:SetChecked(state.inMenu and 1 or nil)
            UI.Settings.SetCheckboxEnabled(row.addToMenu,state.canSetInMenu)
            row.addToQuickMenu:SetChecked(state.inQuickMenu and 1 or nil)
            UI.Settings.SetCheckboxEnabled(row.addToQuickMenu,state.canSetInMenu)
            row:Show()
        end
        for name,row in pairs(self.rows) do if not active[name] then row:Hide() end end
        local width,height=UI.GetFrameSpan(parent)
        frame:SetWidth(math.max(1,width));frame:SetHeight(math.max(1,height))
        MeasureColumns()
        Font(hint,11);hint:SetWidth(0)
        local required=math.max(controller.tableWidth+16,hint:GetStringWidth()+18)
        local contentHeight=74+table.getn(self.names)*24+38
        if contentHeight>height+0.5 then required=required+20 end
        self.minimumContentWidth=required
        if host and host.FitContentWidth then
            self.sizing=true
            local ok,resolved=pcall(host.FitContentWidth,required)
            self.sizing=nil
            if not ok then error(resolved) end
            width=resolved
        end
        frame:SetWidth(math.max(1,width))
        UI.LayoutResponsiveCanvas(page,Measure,nil,math.max(1,width),math.max(1,height))
        if page.layoutViewport.UpdateScrollChildRect then page.layoutViewport:UpdateScrollChildRect() end
    end
    function controller:Show() frame:Show();self:Refresh() end
    function controller:Hide() frame:Hide();if host and host.FitContentWidth then host.FitContentWidth(nil) end end
    function controller:OnResize() if frame:IsVisible() and not self.sizing then self:Refresh() end end
    frame:Hide();return controller
end
