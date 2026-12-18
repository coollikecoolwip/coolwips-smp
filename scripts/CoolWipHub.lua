-- CoolWip Standalone QA 1.5.0. Run only in an authorized client context.
-- Turn on to record startup and request timings. Unexpected errors remain visible.
local verboseLogging = false
local animationsEnabled = false
local sourceStarted = os.clock()
local function trace(phase,message)
    if not verboseLogging and not string.find(phase,"ERROR",1,true) and phase~="EARLY RETURN" then return end
    print("[CoolWip QA 1.5.0] "..phase.." | "..message)
end
trace("SOURCE","Lua source reached its first checkpoint.")
local phase="RUNTIME"
local pendingGui
local requestedEntry = ...
local function start()
local directLaunch = requestedEntry=="production-qa-testing"
local individualEntry = directLaunch and requestedEntry or nil
local base = "https://staff.coolwip.xyz/v1/hub-diagnostics/"
local fixed = {
    {slug="production-qa-testing",title="Testing",marker="testing-ok"},
    {slug="production-qa-welcome", title="Welcome", marker="welcome-ok"},
    {slug="production-qa-theme", title="Theme", marker="theme-ok"},
}
local surface = individualEntry and "direct" or "hub"
trace(phase,"Resolving Players and the local GUI container.")
local players = game:GetService("Players")
local player = players.LocalPlayer
if not player then trace("EARLY RETURN","Players.LocalPlayer is unavailable."); return end
local parent = player:FindFirstChildOfClass("PlayerGui")
if not parent or not parent:IsA("PlayerGui") then
    trace("EARLY RETURN","PlayerGui is unavailable. No network request was made.")
    return
end
trace(phase,"Local PlayerGui is available.")
phase="GUI"
trace(phase,"Creating the standalone window before networking.")
local existing=parent:FindFirstChild("CoolWipStandaloneQA150")
if existing and existing:GetAttribute("CoolWipQAPerformance")==true then
    trace("EARLY RETURN","The 1.5.0 window is already running.")
    return
end
local earlierFix=parent:FindFirstChild("CoolWipStandaloneQAStartupFix")
if earlierFix and earlierFix:GetAttribute("CoolWipQAStartupFix")==true then earlierFix:Destroy() end
local prior = parent:FindFirstChild("CoolWipStandaloneQA")
if prior and prior:IsA("ScreenGui") then
    local previousPanel = prior:FindFirstChildOfClass("ScrollingFrame")
    local previousTitle = previousPanel and previousPanel:FindFirstChildOfClass("TextLabel")
    if prior:GetAttribute("CoolWipQAStartupFix")==true
        or (previousTitle and previousTitle.Text=="CoolWip Hub  /  Standalone QA") then
        prior:Destroy()
        trace(phase,"Replaced a prior CoolWip window, including a partial startup.")
    else
        trace(phase,"A GUI with the legacy name already exists. Leaving it in place.")
    end
end

local purple, panelColor = Color3.fromRGB(109,60,180), Color3.fromRGB(30,20,46)
local light, muted = Color3.fromRGB(248,241,255), Color3.fromRGB(205,185,230)
local function make(class, parentObject, props)
    local item = Instance.new(class)
    for key, value in pairs(props) do item[key] = value end
    item.Parent = parentObject
    return item
end
local function round(item, radius)
    make("UICorner", item, {CornerRadius=UDim.new(0,radius)})
end
local gui = make("ScreenGui",nil,{Name="CoolWipStandaloneQA150",ResetOnSpawn=false,DisplayOrder=91})
pendingGui=gui
gui:SetAttribute("CoolWipQAPerformance",true)
local window=make("Frame",gui,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),
    Size=UDim2.fromScale(.95,.86),BackgroundColor3=Color3.fromRGB(16,10,24),BorderSizePixel=0})
make("UISizeConstraint",window,{MaxSize=Vector2.new(620,560)})
round(window,14)
local sidebar=make("Frame",window,{Position=UDim2.fromOffset(8,8),Size=UDim2.new(0,94,1,-16),
    BackgroundColor3=panelColor,BorderSizePixel=0})
round(sidebar,10)
make("UIPadding",sidebar,{PaddingTop=UDim.new(0,4)})
make("UIListLayout",sidebar,{HorizontalAlignment=Enum.HorizontalAlignment.Center,Padding=UDim.new(0,4),SortOrder=Enum.SortOrder.LayoutOrder})
local panel = make("ScrollingFrame",window,{Position=UDim2.fromOffset(109,7),Size=UDim2.new(1,-117,1,-14),
    BackgroundTransparency=1,BorderSizePixel=0,AutomaticCanvasSize=Enum.AutomaticSize.Y,
    CanvasSize=UDim2.fromOffset(0,0),ScrollBarThickness=4})
make("UIStroke",panel,{Color=purple})
make("UIPadding",panel,{PaddingTop=UDim.new(0,14),PaddingBottom=UDim.new(0,14),PaddingLeft=UDim.new(0,14),PaddingRight=UDim.new(0,14)})
make("UIListLayout",panel,{Padding=UDim.new(0,8),SortOrder=Enum.SortOrder.LayoutOrder})
local function label(caption,order,height)
    return make("TextLabel",panel,{LayoutOrder=order,Size=UDim2.new(1,-6,0,height),Text=caption,
        TextColor3=muted,TextSize=14,TextWrapped=true,Font=Enum.Font.Gotham,BackgroundTransparency=1})
end
local function button(caption,order,color)
    local item = make("TextButton",panel,{LayoutOrder=order,Size=UDim2.new(1,-6,0,36),Text=caption,
        TextSize=14,TextColor3=light,Font=Enum.Font.GothamBold,BackgroundColor3=color or panelColor,BorderSizePixel=0})
    round(item,8)
    return item
end
local title = label("CoolWip Hub  /  Standalone QA",1,32)
title.TextColor3, title.TextSize, title.Font = light,20,Enum.Font.GothamBold
local function optional(name,work)
    local success,err=pcall(work)
    if not success then trace("OPTIONAL ERROR",name..": "..tostring(err)) end
end
local scale
local function animateOpen()
    if not animationsEnabled then return end
    optional("open animation",function()
        scale=scale or make("UIScale",panel,{Scale=1})
        scale.Scale=1
        local tween=game:GetService("TweenService"):Create(scale,TweenInfo.new(.16),{Scale=1})
        scale.Scale=0.96
        local played,err=pcall(function() tween:Play() end)
        if not played then scale.Scale=1; error(err) end
    end)
end
phase="INTERFACE"
trace(phase,"Creating key controls and fixed QA catalog.")
local notice = label("Ready for verification. Use a temporary, scope-limited QA key.",2,46)
local lifetime = label("Signed out",3,28)
local search = make("TextBox",panel,{LayoutOrder=5,Size=UDim2.new(1,-6,0,34),Text="",
    PlaceholderText="Search authorized diagnostics",TextColor3=light,BackgroundColor3=panelColor,BorderSizePixel=0})
round(search,8)
local keyBox = make("TextBox",panel,{LayoutOrder=4,Size=UDim2.new(1,-6,0,38),Text="",PlaceholderText="Paste QA access key",
    TextColor3=light,BackgroundColor3=panelColor,BorderSizePixel=0,ClearTextOnFocus=false,TextSize=14,Font=Enum.Font.Code})
round(keyBox,8)
local mask = make("TextLabel",keyBox,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Text="",TextColor3=light,TextSize=14})
local reveal = button("Show key",5)
local verify = button("Verify Key",6,purple)
local access=button(individualEntry and "Access: Testing only" or "Access: Universal Hub",7)

local logout = button("Logout",13)
local changeKey = button("Change Key",14)
local forgetSaved = button("Forget Saved Authorization",15)
local refreshCatalog = button("Refresh Catalog",19)
local filter = button("View: All diagnostics",6)
local updates = button("Announcements and updates",12)
local minimize = button("Minimize",17)
local reopen = make("TextButton",gui,{Text="Open CoolWip",Size=UDim2.fromOffset(142,38),Position=UDim2.new(0,14,1,-52),
    Visible=false,BackgroundColor3=purple,TextColor3=light,Font=Enum.Font.GothamBold,TextSize=14})
round(reopen,8)
local remember = button("Remember Authorization: Off",6)
local disclose = button("Share reported Roblox profile: Off",5)
local shareProfile=false
disclose.Activated:Connect(function()
    shareProfile=not shareProfile
    disclose.Text="Share reported Roblox profile: "..(shareProfile and "On" or "Off")
    notice.Text=shareProfile and "Sends username, display name, user ID and account age after successful authentication. See staff.coolwip.xyz/hub-qa-privacy."
        or "Roblox profile reporting is off."
end)
local rememberOn=false
remember.Activated:Connect(function()
    rememberOn=not rememberOn
    remember.Text="Remember Authorization: "..(rememberOn and "On" or "Off")
end)
local free = button("Get Free Key",15)
local freeLink = make("TextBox",panel,{LayoutOrder=16,Size=UDim2.new(1,-6,0,36),Text="",TextEditable=false,
    ClearTextOnFocus=false,Visible=false,TextColor3=light,TextSize=13,BackgroundColor3=panelColor})
local close = button("Close",18)
local token, deadline, keyDeadline
local busy, closing, shown = false,false,false
access.Activated:Connect(function()
    if busy then return end
    if individualEntry then individualEntry=nil else individualEntry="production-qa-testing" end
    surface=individualEntry and "direct" or "hub"
    access.Text=individualEntry and "Access: Testing only" or "Access: Universal Hub"
end)
local cards, favorites, recent, allowed, favoriteButtons = {}, {}, {}, {}, {}
local screenName="Home"
local announcements
local showAnnouncements
local views = {"All diagnostics","Categories","Favorites","Recently used","Updates"}
local selectedView=1
for i, entry in ipairs(fixed) do
    cards[entry.slug] = button("Run "..entry.title.." diagnostic", 6+2*i-1, purple)
    favoriteButtons[entry.slug] = button("Add "..entry.title.." to favorites", 6+2*i)
    favoriteButtons[entry.slug].Visible=false
    cards[entry.slug].Visible = false
end
local function renderCatalog()
    local query=string.lower(search.Text)
    for _,entry in ipairs(fixed) do
        local info=allowed[entry.slug]
        local name=info and tostring(info.title or entry.title) or entry.title
        local description=info and tostring(info.description or "") or ""
        local text=info and string.lower(name.." "..description.." "..tostring(info.category or "").." "..tostring(info.version or "")) or ""
        local visible=(screenName=="Catalog" or screenName=="Favorites") and token~=nil and info~=nil and string.find(text,query,1,true)~=nil
            and ((selectedView~=3 and screenName~="Favorites") or favorites[entry.slug]) and (selectedView~=4 or recent[entry.slug])
        cards[entry.slug].Visible=visible
        favoriteButtons[entry.slug].Visible=visible
        if info then
            local suffix=selectedView==2 and (" / "..tostring(info.category or "Diagnostics"))
                or selectedView==5 and (" / v"..tostring(info.version or "?")) or ""
            local icon=type(info.icon)=="string" and info.icon~="" and ("["..info.icon.."] ") or ""
            cards[entry.slug].Text=icon.."Run "..name..suffix
            if description~="" then cards[entry.slug].Text..="\n"..string.sub(description,1,110) end
            cards[entry.slug].TextWrapped=true
            cards[entry.slug].Size=UDim2.new(1,-6,0,description~="" and 54 or 34)
        end
    end
end
for _,entry in ipairs(fixed) do
    favoriteButtons[entry.slug].Activated:Connect(function()
        favorites[entry.slug]=not favorites[entry.slug]
        favoriteButtons[entry.slug].Text=(favorites[entry.slug] and "Remove favorite: " or "Add favorite: ")..entry.title
        renderCatalog()
    end)
end
filter.Activated:Connect(function()
    selectedView=selectedView%#views+1
    filter.Text="View: "..views[selectedView]
    renderCatalog()
end)
search:GetPropertyChangedSignal("Text"):Connect(renderCatalog)
updates.Activated:Connect(function() showAnnouncements() end)
local function showMask()
    keyBox.TextTransparency = shown and 0 or 1
    mask.Text = shown and "" or string.rep("*",math.min(#keyBox.Text,100))
    reveal.Text = shown and "Hide key" or "Show key"
end
showMask()
keyBox:GetPropertyChangedSignal("Text"):Connect(showMask)
reveal.Activated:Connect(function() shown=not shown; showMask() end)
local errors = {
    invalid="Invalid key.", expired="Key expired.", suspended="Key suspended.", revoked="Key revoked.",
    restricted="This key lacks permission.", in_use="Session limit reached.", blocked="Installation blocked.",
    maintenance="Diagnostics are in maintenance.", session_ended="Authorization ended. Verify again.",
    unavailable="This diagnostic is unavailable.", offline="HTTPS request failed.", malformed="Unexpected server response.",
    unsupported="This runtime has no supported request function or JSON service.",
    throttled="Too many requests. Wait and try again.",
}
local function payload(extra)
    extra.surface = surface
    if individualEntry then extra.slug = individualEntry end
    return extra
end
local function send(action,data)
    if type(request)~="function" then
        trace("AUTHENTICATION","Early return: callable request transport is unavailable.")
        return nil,"unsupported"
    end
    local success,response = pcall(function()
        local http=game:GetService("HttpService")
        return request({Url=action=="claim-link" and "https://staff.coolwip.xyz/v1/free-key/claim-link" or base..action,Method="POST",Headers={
            ["Content-Type"]="application/json",Accept="application/json",["User-Agent"]="CoolWip-Standalone-QA/1.5.0",
        },Body=action=="claim-link" and "{}" or http:JSONEncode(data)})
    end)
    if not success then
        trace("AUTHENTICATION ERROR",action.." transport or JSON encoding failed; details suppressed to protect credentials.")
        return nil,"offline"
    end
    if type(response)~="table" or type(response.StatusCode)~="number" then return nil,"malformed" end
    if response.StatusCode==429 then return nil,"throttled" end
    if type(response.Body)~="string" or #response.Body>32768 then return nil,"malformed" end
    local decoded,body=pcall(function() return game:GetService("HttpService"):JSONDecode(response.Body) end)
    if not decoded or type(body)~="table" then return nil,"malformed" end
    if response.StatusCode~=200 then return nil,body.code or "unavailable" end
    return body
end
local drawScreen
local function clear()
    token,deadline,keyDeadline=nil,nil,nil
    allowed,announcements={},nil
    renderCatalog()
    screenName="Home"
    if drawScreen then drawScreen() end
    lifetime.Text="Signed out"
end
local function action(work, immediateStatus)
    if busy or closing then
        trace("INTERFACE","Action skipped: another request is active or the window is closing.")
        return
    end
    busy=true
    if immediateStatus then notice.Text=immediateStatus end
    task.spawn(function()
        local completed=pcall(work)
        busy=false
        if not completed then
            trace("UNEXPECTED ERROR","A client action failed; credential-bearing exception details were suppressed.")
            if not closing then clear(); notice.Text="Unexpected client error. Verify again." end
        end
    end)
end
local function requestFree()
    action(function()
        freeLink.Visible=false
        freeLink.Text=""
        local data=send("claim-link",{})
        local url=data and data.claimUrl
        if closing then return end
        if type(url)=="string" and #url<130 and url:match("^https://staff%.coolwip%.xyz/free%-key#claim=[%w_%-]+$") then
            freeLink.Text=url
            freeLink.Visible=true
            notice.Text="Copy the temporary link and open it in your browser."
        else
            notice.Text="Free-key claiming is currently unavailable."
        end
    end)
end
free.Activated:Connect(requestFree)
showAnnouncements=function()
    action(function()
        if not token or time()>=deadline then
            clear(); notice.Text=errors.session_ended; return
        end
        if not announcements then
            local result,err=send("menu-announcements",payload({session=token}))
            if closing then return end
            if not result or type(result.announcements)~="table" then
                if err=="session_ended" or err=="restricted" then clear() end
                notice.Text=errors[err] or errors.malformed
                return
            end
            announcements=result.announcements
        end
        local latest=announcements[1]
        notice.Text=type(latest)=="table" and type(latest.title)=="string" and type(latest.body)=="string"
            and latest.title..": "..string.sub(latest.body,1,160) or "No current announcements."
    end)
end
local function applyGrant(body,requestStarted)
    if type(body.session)~="string" or #body.session~=43 or not body.session:match("^[%w_%-]+$")
        or type(body.expires)~="number" or type(body.serverTime)~="number" or type(body.entries)~="table" then return false end
    local renderStarted=os.clock()
    local remaining=body.expires-body.serverTime
    if remaining~=remaining or remaining<=0 or remaining>300 then return false end
    local nextEntries, count={},0
    for _, entry in ipairs(body.entries) do
        if type(entry)=="table" and type(entry.slug)=="string" and cards[entry.slug]
            and (not individualEntry or individualEntry==entry.slug) and not nextEntries[entry.slug] then
            nextEntries[entry.slug]=entry
            count+=1
        end
    end
    if count==0 then return false end
    local elapsed=math.max(0,time()-requestStarted)
    if remaining<=elapsed then return false end
    allowed=nextEntries
    token,deadline=body.session,time()+remaining-elapsed
    keyDeadline=type(body.keyExpires)=="number" and time()+body.keyExpires-body.serverTime-elapsed or nil
    if type(body.announcements)=="table" then announcements=body.announcements end
    if screenName=="Home" then screenName="Catalog" end
    drawScreen()
    lifetime.Text="Authorized"
    trace("TIMING",string.format("Catalog %.2f ms",(os.clock()-renderStarted)*1000))
    return true
end
verify.Activated:Connect(function()
    action(function()
        local key=keyBox.Text:match("^%s*(.-)%s*$")
        keyBox.Text=""; shown=false; showMask()
        if #key<35 or #key>99 or not key:match("^CW%-[%w_%-]+$") then trace("AUTHENTICATION","Early return: key format rejected locally."); notice.Text=errors.invalid; return end
        local data={key=key,clientVersion="1.5.0",deferAnnouncements=true}
        if shareProfile then
            data.reportedProfile={userId=tostring(player.UserId),username=player.Name,
                displayName=player.DisplayName,accountDays=player.AccountAge}
        end
        trace("AUTHENTICATION","Submitting verification to the existing Key Manager.")
        local started, benchmark=time(),os.clock()
        local body,err=send("menu-activate",payload(data))
        trace("TIMING",string.format("Key verification %.2f ms",(os.clock()-benchmark)*1000))
        trace("AUTHENTICATION",body and "Response received; checking grant shape." or "No usable verification response.")
        if closing then
            if body and type(body.session)=="string" then send("menu-logout",payload({session=body.session})) end
        elseif body and applyGrant(body,started) then
            notice.Text="Key verified. Choose an authorized diagnostic."
        else
            clear()
            notice.Text=errors[err] or errors.malformed
        end
    end,"Verifying with Key Manager...")
end)
for _, entry in ipairs(fixed) do
    cards[entry.slug].Activated:Connect(function()
        action(function()
            if not token or time()>=deadline then clear(); notice.Text=errors.session_ended; return end
            notice.Text="Checking authorization..."
            local body,err=send("menu-run",payload({session=token,slug=entry.slug,
                requestId=game:GetService("HttpService"):GenerateGUID(false)}))
            if closing then return end
            if body and body.slug==entry.slug and body.result==entry.marker then
                recent[entry.slug]=true
                notice.Text=entry.slug=="production-qa-testing" and "PASS: authorization, approved catalog scope, and fixed QA response." or entry.title.." diagnostic passed."
            else
                if err=="session_ended" or err=="restricted" or err=="unavailable" or err=="maintenance" then
                    local old=token
                    clear()
                    send("menu-logout",payload({session=old}))
                end
                notice.Text=errors[err] or errors.malformed
            end
        end)
    end)
end
local function forget()
    action(function()
        local old=token
        clear()
        local body=old and send("menu-logout",payload({session=old}))
        notice.Text=body and body.ok==true and "Signed out." or "Authorization cleared locally. Server logout could not be confirmed."
    end)
end
logout.Activated:Connect(forget)
changeKey.Activated:Connect(forget)
forgetSaved.Activated:Connect(function()
    rememberOn=false
    remember.Text="Remember Authorization: Off"
    forget()
end)
minimize.Activated:Connect(function()
    if busy then return end
    keyBox.Text=""
    if not rememberOn and token then forget() end
    window.Visible,reopen.Visible=false,true
end)
local function refreshAuthorized()
    if not token then return end
    action(function()
        local old=token
        local started=time()
        local current,err=send("menu-view",payload({session=old,deferAnnouncements=true}))
        if closing then return end
        if not current then
            if err=="restricted" or err=="session_ended" or err=="maintenance" then
                clear()
                send("menu-logout",payload({session=old}))
            end
            notice.Text=errors[err] or errors.malformed
            return
        end
        current.session=old
        if not applyGrant(current,started) then clear(); notice.Text=errors.malformed end
    end)
end
refreshCatalog.Activated:Connect(refreshAuthorized)
reopen.Activated:Connect(function()
    window.Visible,reopen.Visible=true,false
    animateOpen()
    refreshAuthorized()
end)
close.Activated:Connect(function()
    closing=true
    local old=token
    keyBox.Text=""
    clear()
    gui:Destroy()
    if old then task.spawn(function() send("menu-logout",payload({session=old})) end) end
end)
local sections = {"Home","Catalog","Favorites","Settings","My Key","Get Free Key"}
local navigation={}
drawScreen=function()
    local signed=token~=nil
    local verifyMode=not signed and screenName=="Home"
    keyBox.Visible,reveal.Visible,verify.Visible,access.Visible=verifyMode,verifyMode,verifyMode,verifyMode and not directLaunch
    search.Visible=signed and (screenName=="Catalog" or screenName=="Favorites")
    filter.Visible=signed and screenName=="Catalog"
    local settings=screenName=="Settings"
    remember.Visible,disclose.Visible=settings,settings and not signed
    logout.Visible,changeKey.Visible=signed and (screenName=="My Key" or settings),signed and (screenName=="My Key" or settings)
    forgetSaved.Visible=settings
    refreshCatalog.Visible=signed and screenName=="Catalog"
    updates.Visible=signed and screenName=="Home"
    free.Visible=screenName=="Get Free Key"
    freeLink.Visible=screenName=="Get Free Key" and freeLink.Text~=""
    for name,item in pairs(navigation) do item.BackgroundColor3=name==screenName and purple or panelColor end
    renderCatalog()
end
for i,name in ipairs(sections) do
    local item=button(name,i)
    item.Parent=sidebar
    item.Size=UDim2.new(1,-8,0,30)
    item.TextSize=12
    navigation[name]=item
    item.Activated:Connect(function()
        if busy then return end
        screenName=name
        if name=="Settings" then notice.Text="Authorization stays in memory. Closing forgets it."
        elseif (name=="Catalog" or name=="Favorites" or name=="My Key") and not token then
            screenName="Home";notice.Text="Verify a key to open authorized content."
        end
        drawScreen()
    end)
end
for i,item in ipairs({minimize,close}) do
    item.Parent=sidebar
    item.LayoutOrder=#sections+i
    item.Size=UDim2.new(1,-8,0,28)
    item.TextSize=12
end
clear()
phase="GUI"
gui.Parent=parent
assert(gui.Parent==parent,"GUI could not be attached to PlayerGui")
trace(phase,"Window mounted.")
trace("TIMING",string.format("Interface mounted in %.2f ms",(os.clock()-sourceStarted)*1000))
phase="INTERFACE"
trace(phase,"Key menu and catalog controls initialized.")
phase="AUTHENTICATION"
local jsonReady=pcall(function()
    local service=game:GetService("HttpService")
    assert(type(service.JSONEncode)=="function" and type(service.JSONDecode)=="function","JSON unavailable")
end)
if type(request)~="function" or not jsonReady then
    notice.Text="The window is ready. This runtime is missing a supported request or JSON API."
    trace(phase,"Transport or JSON unavailable. Authorization stays locked.")
else
    trace(phase,"Request and JSON available. Waiting for Verify Key; no network request made.")
end
task.defer(function()
if closing then return end
optional("window dragging",function()
title.Active=true
local input=game:GetService("UserInputService")
local drag, pointerStart, panelStart
title.InputBegan:Connect(function(event)
    if event.UserInputType==Enum.UserInputType.MouseButton1 or event.UserInputType==Enum.UserInputType.Touch then
        drag,pointerStart,panelStart=event,event.Position,window.Position
    end
end)
input.InputChanged:Connect(function(event)
    if not drag or (event~=drag and event.UserInputType~=Enum.UserInputType.MouseMovement) then return end
    local delta=event.Position-pointerStart
    local viewport=workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize
    if not viewport then return end
    local origin=Vector2.new(panelStart.X.Scale*viewport.X+panelStart.X.Offset,panelStart.Y.Scale*viewport.Y+panelStart.Y.Offset)
    local half=window.AbsoluteSize/2
    window.Position=UDim2.fromOffset(math.clamp(origin.X+delta.X,half.X,math.max(half.X,viewport.X-half.X)),
        math.clamp(origin.Y+delta.Y,half.Y,math.max(half.Y,viewport.Y-half.Y)))
end)
input.InputEnded:Connect(function(event) if event==drag then drag=nil end end)
end)
animateOpen()
end)
phase="SESSION CLOCK"
task.spawn(function()
    while gui.Parent do
        task.wait(1)
        if token then
            local left=math.ceil(deadline-time())
            if left<=0 then clear(); notice.Text=errors.session_ended
            else
                local keyLeft=keyDeadline and math.max(0,math.ceil(keyDeadline-time()))
                local keyLabel=keyLeft and string.format("%dd %02dh %02dm %02ds",
                    math.floor(keyLeft/86400),math.floor(keyLeft%86400/3600),math.floor(keyLeft%3600/60),keyLeft%60)
                    or "No key expiry"
                lifetime.Text="Session: "..left.."s  |  Key: "..keyLabel
            end
        end
    end
end)

end
local ok,err=pcall(start)
if not ok then
    trace("UNEXPECTED ERROR",phase..": "..tostring(err))
    if pendingGui then
        local removed=pcall(function() pendingGui:Destroy() end)
        if not removed then trace("GUI ERROR","Could not remove the partial window.") end
    end
end
