-- CoolWip Standalone QA 1.4.0. Run only in an authorized client context.
local function trace(phase,message)
    print("[CoolWip QA 1.4.0 startup fix] "..phase.." | "..message)
end
trace("SOURCE","Lua source reached its first checkpoint.")
local phase="RUNTIME"
local pendingGui
local function start()
-- Optional: set individualEntry to one of the two fixed slugs below.
local individualEntry = nil
local base = "https://staff.coolwip.xyz/v1/hub-diagnostics/"
local fixed = {
    {slug="production-qa-welcome", title="Welcome", marker="welcome-ok"},
    {slug="production-qa-theme", title="Theme", marker="theme-ok"},
}
local surface = individualEntry and "direct" or "hub"
trace(phase,"Resolving Players and the local GUI container.")
local players = game:GetService("Players")
local player = players.LocalPlayer
if not player then trace("EARLY RETURN","Players.LocalPlayer is unavailable."); return end
local parent = player:FindFirstChildOfClass("PlayerGui")
if not parent then
    trace(phase,"Waiting up to five seconds for PlayerGui.")
    parent = player:WaitForChild("PlayerGui",5)
end
if not parent or not parent:IsA("PlayerGui") then
    trace("EARLY RETURN","PlayerGui is unavailable. No network request was made.")
    return
end
trace(phase,"Local PlayerGui is available.")
phase="GUI"
trace(phase,"Creating the standalone window before networking.")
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
local gui = make("ScreenGui", nil, {Name="CoolWipStandaloneQAStartupFix",ResetOnSpawn=false,DisplayOrder=91})
pendingGui=gui
gui:SetAttribute("CoolWipQAStartupFix",true)
local previousFix=parent:FindFirstChild(gui.Name)
if previousFix and previousFix:GetAttribute("CoolWipQAStartupFix")==true then
    previousFix:Destroy()
    trace(phase,"Replaced the earlier diagnostic window.")
end
local panel = make("ScrollingFrame", gui, {
    Position=UDim2.fromScale(.5,.5),AnchorPoint=Vector2.new(.5,.5),Size=UDim2.fromScale(.92,.88),
    BackgroundColor3=Color3.fromRGB(16,10,24),BorderSizePixel=0,AutomaticCanvasSize=Enum.AutomaticSize.Y,
    CanvasSize=UDim2.fromOffset(0,0),ScrollBarThickness=5,
})
round(panel,16)
make("UISizeConstraint",panel,{MaxSize=Vector2.new(510,560)})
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
local logout = button("Logout / Forget Authorization",13)
local changeKey = button("Change Key",14)
local filter = button("View: All diagnostics",6)
local updates = button("Announcements and updates",12)
local minimize = button("Minimize",17)
local reopen = make("TextButton",gui,{Text="Open CoolWip",Size=UDim2.fromOffset(142,38),Position=UDim2.new(0,14,1,-52),
    Visible=false,BackgroundColor3=purple,TextColor3=light,Font=Enum.Font.GothamBold,TextSize=14})
round(reopen,8)
local remember = button("Remember while minimized: Off",6)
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
    remember.Text="Remember while minimized: "..(rememberOn and "On" or "Off")
end)
local free = button("Get Free Key",15)
local freeLink = make("TextBox",panel,{LayoutOrder=16,Size=UDim2.new(1,-6,0,36),Text="",TextEditable=false,
    ClearTextOnFocus=false,Visible=false,TextColor3=light,TextSize=13,BackgroundColor3=panelColor})
local close = button("Close",18)
local token, deadline, keyExpiry
local busy, closing, shown = false,false,false
local cards, favorites, recent, allowed, favoriteButtons = {}, {}, {}, {}, {}
local announcements = {}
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
        local text=info and string.lower(entry.title.." "..tostring(info.category or "").." "..tostring(info.version or "")) or ""
        local visible=token~=nil and info~=nil and string.find(text,query,1,true)~=nil
            and (selectedView~=3 or favorites[entry.slug]) and (selectedView~=4 or recent[entry.slug])
        cards[entry.slug].Visible=visible
        favoriteButtons[entry.slug].Visible=visible
        if info then
            local suffix=selectedView==2 and (" / "..tostring(info.category or "Diagnostics"))
                or selectedView==5 and (" / v"..tostring(info.version or "?")) or ""
            cards[entry.slug].Text="Run "..entry.title..suffix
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
updates.Activated:Connect(function()
    local latest=announcements[1]
    notice.Text=type(latest)=="table" and type(latest.title)=="string" and type(latest.body)=="string"
        and latest.title..": "..string.sub(latest.body,1,160) or "No current announcements."
end)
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
            ["Content-Type"]="application/json",Accept="application/json",["User-Agent"]="CoolWip-Standalone-QA/1.4.0",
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
local function clear()
    token,deadline,keyExpiry=nil,nil,nil
    allowed,announcements={},{}
    renderCatalog()
    search.Visible,filter.Visible,changeKey.Visible,updates.Visible=false,false,false,false
    remember.Visible=true
    disclose.Visible=true
    keyBox.Visible,reveal.Visible,verify.Visible=true,true,true
    logout.Visible=false
    lifetime.Text="Signed out"
end
clear()
local function action(work)
    if busy or closing then
        trace("INTERFACE","Action skipped: another request is active or the window is closing.")
        return
    end
    busy=true
    task.spawn(function()
        local completed=pcall(work)
        busy=false
        if not completed then
            trace("UNEXPECTED ERROR","A client action failed; credential-bearing exception details were suppressed.")
            if not closing then clear(); notice.Text="Unexpected client error. Verify again." end
        end
    end)
end
free.Activated:Connect(function()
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
end)
local function applyGrant(body)
    if type(body.session)~="string" or #body.session~=43 or not body.session:match("^[%w_%-]+$")
        or type(body.expires)~="number" or type(body.serverTime)~="number" or type(body.entries)~="table" then return false end
    local remaining=body.expires-body.serverTime
    if remaining~=remaining or remaining<=0 or remaining>300 then return false end
    local count=0
    for _, entry in ipairs(body.entries) do
        if type(entry)=="table" and type(entry.slug)=="string" and cards[entry.slug]
            and (not individualEntry or individualEntry==entry.slug) and not allowed[entry.slug] then
            allowed[entry.slug]=entry
            count+=1
        end
    end
    if count==0 then return false end
    token,deadline,keyExpiry=body.session,time()+remaining,type(body.keyExpires)=="number" and body.keyExpires or nil
    keyBox.Visible,reveal.Visible,verify.Visible=false,false,false
    announcements=type(body.announcements)=="table" and body.announcements or {}
    logout.Visible=true
    search.Visible,filter.Visible,changeKey.Visible,updates.Visible=true,true,true,true
    remember.Visible=false
    disclose.Visible=false
    renderCatalog()
    lifetime.Text="Authorized"
    return true
end
verify.Activated:Connect(function()
    action(function()
        local key=keyBox.Text:match("^%s*(.-)%s*$")
        keyBox.Text=""; shown=false; showMask()
        if #key<35 or #key>99 or not key:match("^CW%-[%w_%-]+$") then trace("AUTHENTICATION","Early return: key format rejected locally."); notice.Text=errors.invalid; return end
        notice.Text="Verifying with Key Manager..."
        local data={key=key,clientVersion="1.4.0"}
        if shareProfile then
            data.reportedProfile={userId=tostring(player.UserId),username=player.Name,
                displayName=player.DisplayName,accountDays=player.AccountAge}
        end
        trace("AUTHENTICATION","Submitting verification to the existing Key Manager.")
        local body,err=send("menu-activate",payload(data))
        trace("AUTHENTICATION",body and "Response received; checking grant shape." or "No usable verification response.")
        if closing then
            if body and type(body.session)=="string" then send("menu-logout",payload({session=body.session})) end
        elseif body and applyGrant(body) then
            notice.Text="Key verified. Choose an authorized diagnostic."
        else
            clear()
            notice.Text=errors[err] or errors.malformed
        end
    end)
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
                notice.Text=entry.title.." diagnostic passed."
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
minimize.Activated:Connect(function()
    if busy then return end
    keyBox.Text=""
    if not rememberOn and token then forget() end
    panel.Visible,reopen.Visible=false,true
end)
reopen.Activated:Connect(function()
    panel.Visible,reopen.Visible=true,false
    animateOpen()
    if token then
        action(function()
            local current,err=send("menu-view",payload({session=token}))
            if closing then return end
            if not current then clear(); notice.Text=errors[err] or errors.malformed; return end
            current.session=token
            allowed={}
            if not applyGrant(current) then clear(); notice.Text=errors.malformed end
        end)
    end
end)
close.Activated:Connect(function()
    closing=true
    local old=token
    keyBox.Text=""
    clear()
    gui:Destroy()
    if old then task.spawn(function() send("menu-logout",payload({session=old})) end) end
end)
phase="GUI"
gui.Parent=parent
assert(gui.Parent==parent,"GUI could not be attached to PlayerGui")
trace(phase,"Window mounted.")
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
optional("window dragging",function()
title.Active=true
local input=game:GetService("UserInputService")
local drag, pointerStart, panelStart
title.InputBegan:Connect(function(event)
    if event.UserInputType==Enum.UserInputType.MouseButton1 or event.UserInputType==Enum.UserInputType.Touch then
        drag,pointerStart,panelStart=event,event.Position,panel.Position
    end
end)
input.InputChanged:Connect(function(event)
    if not drag or (event~=drag and event.UserInputType~=Enum.UserInputType.MouseMovement) then return end
    local delta=event.Position-pointerStart
    local viewport=workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize
    if not viewport then return end
    local origin=Vector2.new(panelStart.X.Scale*viewport.X+panelStart.X.Offset,panelStart.Y.Scale*viewport.Y+panelStart.Y.Offset)
    local half=panel.AbsoluteSize/2
    panel.Position=UDim2.fromOffset(math.clamp(origin.X+delta.X,half.X,math.max(half.X,viewport.X-half.X)),
        math.clamp(origin.Y+delta.Y,half.Y,math.max(half.Y,viewport.Y-half.Y)))
end)
input.InputEnded:Connect(function(event) if event==drag then drag=nil end end)
end)
animateOpen()
phase="SESSION CLOCK"
task.spawn(function()
    while gui.Parent do
        task.wait(1)
        if token then
            local left=math.ceil(deadline-time())
            if left<=0 then clear(); notice.Text=errors.session_ended
            else
                lifetime.Text="Session: "..left.."s  |  "..(keyExpiry and ("Key expires "..os.date("!%Y-%m-%d %H:%M UTC",keyExpiry)) or "No key expiry")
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
