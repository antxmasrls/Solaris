--[[
    NovaUI – anpassbare Roblox UI Library (Luau / Executor Edition)
    ---------------------------------------------------------------
    Laden:
        local Library = loadstring(game:HttpGet("DEINE_URL"))()
        -- oder lokal im Executor: local Library = ...

    Fenster (optional, wird sonst automatisch mit Standardwerten erstellt):
        Library:createWindow({
            Title = "Mein Hub", Subtitle = "v1.0", Theme = "Dark",
            ToggleKey = Enum.KeyCode.RightShift, Size = UDim2.fromOffset(600, 400),
        })

    Tabs:
        local tab = Library:addTab({ Name = "Main", Icon = "rbxassetid://..." })
        -- Danach landen alle Library:addXyz(...) Aufrufe in diesem Tab,
        -- oder direkt: tab:addToggle({...})

    Elemente (alle Optionen sind gross/klein-schreibungsunabhaengig):
        local t  = Library:addToggle  { Name, Description, Tooltip, Default, Flag, Callback }
        local b  = Library:addButton  { Name, Description, Tooltip, Callback }
        local s  = Library:addSlider  { Name, Min, Max, Default, Increment, Suffix, Flag, Callback }
        local d  = Library:addDropdown{ Name, Options, Default, Multi, Placeholder, MaxVisible, Flag, Callback }
        local tb = Library:addTextbox { Name, Default, Placeholder, Numeric, Live, ClearOnFocus, MaxLength, Callback }
        local k  = Library:addKeybind { Name, Default, Mode = "Press"|"Toggle"|"Hold", Callback, OnChanged }
        local c  = Library:addColorPicker { Name, Default, Callback }
        local l  = Library:addLabel   { Name/Text, Description }
        Library:addDivider("Text")   Library:addSection("Titel")

    Jedes Element hat: :Set(v) :Get() :SetName() :SetDescription() :SetTooltip()
                       :SetVisible(bool) :SetCallback(fn) :Destroy()

    Sonstiges:
        Library:notify({ Title, Content, Duration, Type = "info"|"success"|"warning"|"error" })
        Library:setTheme("Midnight") / Library:setTheme({ Accent = Color3... })
        Library:setAccent(Color3)    Library:toggleUI()    Library:destroy()
        Library:exportConfig() -> JSON    Library:importConfig(json)
        Library:addSettingsTab()  -- fertiger Einstellungs-Tab
        Library.Flags.MeinFlag    -- aktueller Wert jedes Elements mit Flag
]]

local function getService(name)
    local svc = game:GetService(name)
    if type(cloneref) == "function" then
        local ok, cloned = pcall(cloneref, svc)
        if ok and cloned then return cloned end
    end
    return svc
end

local Players = getService("Players")
local TweenService = getService("TweenService")
local UserInputService = getService("UserInputService")
local HttpService = getService("HttpService")
local GuiService = getService("GuiService")
local CoreGui = getService("CoreGui")

local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then
    Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
    LocalPlayer = Players.LocalPlayer
end

local function getUiParent()
    if type(gethui) == "function" then
        local ok, hui = pcall(gethui)
        if ok and typeof(hui) == "Instance" then
            return hui
        end
    end
    if CoreGui then
        local ok = pcall(function() return CoreGui:GetChildren() end)
        if ok then
            return CoreGui
        end
    end
    return LocalPlayer:WaitForChild("PlayerGui")
end

local function protectGui(gui)
    if not gui then return end
    if type(syn) == "table" and type(syn.protect_gui) == "function" then
        pcall(syn.protect_gui, gui)
    elseif type(protect_gui) == "function" then
        pcall(protect_gui, gui)
    end
end

local AUTO_Y = Enum.AutomaticSize.Y
local AUTO_X = Enum.AutomaticSize.X
local LEFT = Enum.TextXAlignment.Left

local Library = {
    Version = "1.0.0",
    Flags = {},
    Elements = {},
    Tabs = {},
    ToggleKey = Enum.KeyCode.RightShift,
    ThemeName = "Dark",
    _conns = {},
    _themed = {},
    _all = {},
    _tipToken = 0,
}

------------------------------------------------------------------
-- Themes
------------------------------------------------------------------
Library.Themes = {
    Dark = {
        Background = Color3.fromRGB(18, 18, 22), Topbar = Color3.fromRGB(24, 24, 30),
        Sidebar = Color3.fromRGB(21, 21, 26), Element = Color3.fromRGB(30, 30, 37),
        ElementHover = Color3.fromRGB(39, 39, 48), Track = Color3.fromRGB(50, 50, 62),
        Accent = Color3.fromRGB(110, 120, 255), Text = Color3.fromRGB(240, 240, 245),
        SubText = Color3.fromRGB(150, 150, 165), Stroke = Color3.fromRGB(45, 45, 56),
    },
    Midnight = {
        Background = Color3.fromRGB(10, 12, 20), Topbar = Color3.fromRGB(14, 17, 28),
        Sidebar = Color3.fromRGB(12, 14, 24), Element = Color3.fromRGB(20, 24, 38),
        ElementHover = Color3.fromRGB(28, 33, 52), Track = Color3.fromRGB(38, 45, 70),
        Accent = Color3.fromRGB(80, 170, 255), Text = Color3.fromRGB(232, 238, 250),
        SubText = Color3.fromRGB(132, 145, 175), Stroke = Color3.fromRGB(34, 40, 62),
    },
    Rose = {
        Background = Color3.fromRGB(22, 16, 20), Topbar = Color3.fromRGB(30, 21, 27),
        Sidebar = Color3.fromRGB(26, 18, 23), Element = Color3.fromRGB(38, 26, 33),
        ElementHover = Color3.fromRGB(49, 34, 43), Track = Color3.fromRGB(66, 46, 58),
        Accent = Color3.fromRGB(255, 105, 150), Text = Color3.fromRGB(250, 238, 243),
        SubText = Color3.fromRGB(178, 148, 160), Stroke = Color3.fromRGB(58, 40, 50),
    },
    Emerald = {
        Background = Color3.fromRGB(14, 20, 18), Topbar = Color3.fromRGB(18, 27, 24),
        Sidebar = Color3.fromRGB(16, 23, 21), Element = Color3.fromRGB(23, 34, 30),
        ElementHover = Color3.fromRGB(30, 44, 39), Track = Color3.fromRGB(42, 62, 55),
        Accent = Color3.fromRGB(60, 220, 150), Text = Color3.fromRGB(235, 248, 242),
        SubText = Color3.fromRGB(135, 170, 155), Stroke = Color3.fromRGB(36, 54, 47),
    },
    Light = {
        Background = Color3.fromRGB(240, 241, 246), Topbar = Color3.fromRGB(255, 255, 255),
        Sidebar = Color3.fromRGB(248, 249, 252), Element = Color3.fromRGB(255, 255, 255),
        ElementHover = Color3.fromRGB(236, 238, 246), Track = Color3.fromRGB(214, 218, 232),
        Accent = Color3.fromRGB(85, 95, 240), Text = Color3.fromRGB(28, 30, 40),
        SubText = Color3.fromRGB(110, 115, 135), Stroke = Color3.fromRGB(222, 225, 236),
    },
}
Library.Theme = table.clone(Library.Themes.Dark)

------------------------------------------------------------------
-- Hilfsfunktionen
------------------------------------------------------------------
local function lower(t)
    local o = {}
    for k, v in pairs(t or {}) do
        o[type(k) == "string" and string.lower(k) or k] = v
    end
    return o
end

-- erlaubt addToggle({...}) und addToggle("Name", {...})
local function norm(a, b)
    local o
    if type(a) == "table" then
        o = lower(a)
    else
        o = lower(b)
        if type(a) == "string" then o.name = a end
    end
    o.name = tostring(o.name or o.title or o.text or "Element")
    o.description = o.description or o.desc
    o.tooltip = o.tooltip or o.tip
    o.callback = o.callback or o.cb
    if o.default == nil then o.default = o.value end
    return o
end

local function create(class, props, children)
    local inst = Instance.new(class)
    if inst:IsA("GuiObject") then inst.BorderSizePixel = 0 end
    if inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox") then
        inst.BackgroundTransparency = 1
        inst.Font = Enum.Font.Gotham
        inst.TextSize = 13
        inst.TextColor3 = Library.Theme.Text
        if inst:IsA("TextButton") then
            inst.AutoButtonColor = false
            inst.Text = ""
        end
        if inst:IsA("TextBox") then inst.ClearTextOnFocus = false end
    end
    if class == "ScrollingFrame" then inst.ScrollBarThickness = 3 end
    for k, v in pairs(props or {}) do
        if k ~= "Parent" then inst[k] = v end
    end
    for _, c in ipairs(children or {}) do c.Parent = inst end
    if props and props.Parent then inst.Parent = props.Parent end
    return inst
end

local function tween(inst, props, time, style, dir)
    local t = TweenService:Create(
        inst,
        TweenInfo.new(time or 0.15, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out),
        props
    )
    t:Play()
    return t
end

local function themed(inst, prop, key)
    table.insert(Library._themed, { inst, prop, key })
    inst[prop] = Library.Theme[key]
end

local function corner(parent, radius)
    return create("UICorner", { CornerRadius = UDim.new(0, radius), Parent = parent })
end

local function stroke(parent, key, thickness)
    local s = create("UIStroke", {
        Thickness = thickness or 1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        Parent = parent,
    })
    themed(s, "Color", key or "Stroke")
    return s
end

local function padding(parent, t, r, b, l)
    return create("UIPadding", {
        PaddingTop = UDim.new(0, t), PaddingRight = UDim.new(0, r),
        PaddingBottom = UDim.new(0, b), PaddingLeft = UDim.new(0, l),
        Parent = parent,
    })
end

local function connect(signal, fn)
    local c = signal:Connect(fn)
    table.insert(Library._conns, c)
    return c
end

local function isPress(input)
    return input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch
end

local function isMove(input)
    return input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch
end

-- Bildschirmposition passend zu ScreenGuis mit IgnoreGuiInset = true
local function inputPos(input)
    local inset = GuiService:GetGuiInset()
    return Vector2.new(input.Position.X + inset.X, input.Position.Y + inset.Y)
end

local function toKey(v)
    if typeof(v) == "EnumItem" then return v end
    if type(v) == "string" and v ~= "" and v ~= "None" then
        local ok, key = pcall(function() return Enum.KeyCode[v] end)
        if ok then return key end
    end
    return nil
end

------------------------------------------------------------------
-- Fenster
------------------------------------------------------------------
function Library:createWindow(opts)
    if self.Gui then return self end
    local o = lower(opts)
    local title = tostring(o.title or o.name or "NovaUI")
    local subtitle = tostring(o.subtitle or o.description or ("v" .. self.Version))
    local size = o.size or UDim2.fromOffset(620, 420)
    if o.togglekey then self.ToggleKey = o.togglekey end
    if o.theme and self.Themes[o.theme] then
        self.Theme = table.clone(self.Themes[o.theme])
        self.ThemeName = o.theme
    end
    if typeof(o.accent) == "Color3" then self.Theme.Accent = o.accent end

    local gui = create("ScreenGui", {
        Name = "NovaUI_" .. HttpService:GenerateGUID(false):sub(1, 6),
        ResetOnSpawn = false,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        DisplayOrder = 1000,
        IgnoreGuiInset = true,
    })
    protectGui(gui)
    gui.Parent = getUiParent()
    self.Gui = gui

    -- Fenstergroesse an kleine Bildschirme anpassen
    if size.X.Scale == 0 and size.Y.Scale == 0 then
        local vp = gui.AbsoluteSize
        if vp.X > 0 and vp.Y > 0 then
            size = UDim2.fromOffset(math.min(size.X.Offset, vp.X - 24), math.min(size.Y.Offset, vp.Y - 24))
        end
    end

    local main = create("Frame", {
        Name = "Main", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
        Size = size, ClipsDescendants = true, Parent = gui,
    })
    themed(main, "BackgroundColor3", "Background")
    corner(main, 10)
    stroke(main)
    self.Main = main

    -- Topbar
    local top = create("Frame", { Name = "Topbar", Size = UDim2.new(1, 0, 0, 42), Parent = main })
    themed(top, "BackgroundColor3", "Topbar")
    local topLine = create("Frame", { Position = UDim2.new(0, 0, 1, -1), Size = UDim2.new(1, 0, 0, 1), Parent = top })
    themed(topLine, "BackgroundColor3", "Stroke")

    local titleRow = create("Frame", {
        Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -110, 1, 0),
        BackgroundTransparency = 1, Parent = top,
    })
    create("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = titleRow,
    })
    local titleLbl = create("TextLabel", {
        Size = UDim2.fromOffset(0, 18), AutomaticSize = AUTO_X, Text = title,
        Font = Enum.Font.GothamBold, TextSize = 15, TextXAlignment = LEFT, LayoutOrder = 1, Parent = titleRow,
    })
    themed(titleLbl, "TextColor3", "Text")
    local subLbl = create("TextLabel", {
        Size = UDim2.fromOffset(0, 18), AutomaticSize = AUTO_X, Text = subtitle,
        TextSize = 12, TextXAlignment = LEFT, LayoutOrder = 2, Parent = titleRow,
    })
    themed(subLbl, "TextColor3", "SubText")

    local btnHolder = create("Frame", {
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0),
        Size = UDim2.fromOffset(64, 28), BackgroundTransparency = 1, Parent = top,
    })
    create("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right,
        VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 4),
        SortOrder = Enum.SortOrder.LayoutOrder, Parent = btnHolder,
    })
    local function winBtn(text, order)
        local b = create("TextButton", {
            Size = UDim2.fromOffset(28, 28), Text = text, TextSize = 18, Font = Enum.Font.GothamBold,
            LayoutOrder = order, Parent = btnHolder,
        })
        corner(b, 6)
        themed(b, "TextColor3", "SubText")
        connect(b.MouseEnter, function()
            tween(b, { BackgroundTransparency = 0, BackgroundColor3 = Library.Theme.Element }, 0.12)
        end)
        connect(b.MouseLeave, function() tween(b, { BackgroundTransparency = 1 }, 0.12) end)
        return b
    end
    local minBtn = winBtn("–", 1)
    local closeBtn = winBtn("×", 2)

    -- Sidebar + Inhalt
    local SIDEBAR = 150
    local sidebar = create("Frame", {
        Name = "Sidebar", Position = UDim2.fromOffset(0, 42), Size = UDim2.new(0, SIDEBAR, 1, -42), Parent = main,
    })
    themed(sidebar, "BackgroundColor3", "Sidebar")
    local sideLine = create("Frame", { Position = UDim2.new(1, -1, 0, 0), Size = UDim2.new(0, 1, 1, 0), Parent = sidebar })
    themed(sideLine, "BackgroundColor3", "Stroke")
    local tabList = create("ScrollingFrame", {
        Size = UDim2.new(1, -1, 1, 0), BackgroundTransparency = 1, CanvasSize = UDim2.new(),
        AutomaticCanvasSize = AUTO_Y, ScrollBarThickness = 0, Parent = sidebar,
    })
    padding(tabList, 8, 8, 8, 8)
    create("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = tabList })
    self.TabList = tabList

    local content = create("Frame", {
        Name = "Content", Position = UDim2.fromOffset(SIDEBAR, 42), Size = UDim2.new(1, -SIDEBAR, 1, -42),
        BackgroundTransparency = 1, Parent = main,
    })
    self.Pages = content
    self.Sidebar = sidebar

    -- Tooltip
    local tip = create("Frame", {
        Name = "Tooltip", Visible = false, AutomaticSize = Enum.AutomaticSize.XY,
        Size = UDim2.fromOffset(0, 0), ZIndex = 100, Parent = gui,
    })
    themed(tip, "BackgroundColor3", "Topbar")
    corner(tip, 6)
    stroke(tip)
    padding(tip, 6, 9, 6, 9)
    local tipLbl = create("TextLabel", {
        AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.fromOffset(0, 0), TextWrapped = true,
        TextSize = 12, TextXAlignment = LEFT, ZIndex = 101, Parent = tip,
    })
    themed(tipLbl, "TextColor3", "Text")
    create("UISizeConstraint", { MaxSize = Vector2.new(240, math.huge), Parent = tipLbl })
    self.Tooltip, self.TipLabel = tip, tipLbl

    -- Notifications
    local notif = create("Frame", {
        Name = "Notifications", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -16),
        Size = UDim2.new(0, 290, 1, -32), BackgroundTransparency = 1, Parent = gui,
    })
    create("UIListLayout", {
        FillDirection = Enum.FillDirection.Vertical, VerticalAlignment = Enum.VerticalAlignment.Bottom,
        Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = notif,
    })
    self.NotifHolder = notif

    -- Fenster verschieben
    local dragging, dragStart, startPos = false, nil, nil
    connect(top.InputBegan, function(input)
        if isPress(input) then
            dragging, dragStart, startPos = true, input.Position, main.Position
        end
    end)
    connect(UserInputService.InputChanged, function(input)
        if dragging and isMove(input) then
            local d = input.Position - dragStart
            main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
        if tip.Visible and input.UserInputType == Enum.UserInputType.MouseMovement then
            self:_moveTip(UserInputService:GetMouseLocation())
        end
    end)
    connect(UserInputService.InputEnded, function(input)
        if isPress(input) then dragging = false end
    end)

    -- Minimieren / Schliessen
    local minimized, fullSize = false, main.Size
    connect(minBtn.MouseButton1Click, function()
        minimized = not minimized
        if minimized then
            fullSize = main.Size
            sidebar.Visible, content.Visible = false, false
            tween(main, { Size = UDim2.new(fullSize.X.Scale, fullSize.X.Offset, 0, 42) }, 0.2)
        else
            sidebar.Visible, content.Visible = true, true
            tween(main, { Size = fullSize }, 0.2)
        end
    end)
    connect(closeBtn.MouseButton1Click, function() self:destroy() end)

    -- Ein-/Ausblenden per Taste
    connect(UserInputService.InputBegan, function(input, processed)
        if processed then return end
        if input.KeyCode == self.ToggleKey then self:toggleUI() end
    end)

    -- Button fuer Touch-Geraete
    if o.mobilebutton ~= false and UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
        local mb = create("TextButton", {
            Name = "MobileToggle", Size = UDim2.fromOffset(44, 44), Position = UDim2.new(0, 12, 0.5, -22),
            BackgroundTransparency = 0, Text = "≡", TextSize = 24, Font = Enum.Font.GothamBold,
            TextColor3 = Color3.new(1, 1, 1), ZIndex = 50, Parent = gui,
        })
        corner(mb, 22)
        themed(mb, "BackgroundColor3", "Accent")
        connect(mb.MouseButton1Click, function() self:toggleUI() end)
    end

    return self
end
Library.init = Library.createWindow

function Library:toggleUI(state)
    if not self.Main then return end
    if state == nil then state = not self.Main.Visible end
    self.Main.Visible = state
    if not state and self.Tooltip then self.Tooltip.Visible = false end
end

function Library:destroy()
    for _, c in ipairs(self._conns) do
        pcall(function() c:Disconnect() end)
    end
    table.clear(self._conns)
    if self.Gui then self.Gui:Destroy() end
    self.Gui, self.Main, self.Sidebar, self.TabList, self.Pages = nil, nil, nil, nil, nil
    self.Tooltip, self.TipLabel, self.NotifHolder = nil, nil, nil
    self._buildTab = nil
    table.clear(self.Flags)
    table.clear(self.Elements)
    table.clear(self.Tabs)
    table.clear(self._themed)
    table.clear(self._all)
end

------------------------------------------------------------------
-- Theme
------------------------------------------------------------------
function Library:_applyTheme()
    for i = #self._themed, 1, -1 do
        local e = self._themed[i]
        local inst = e[1]
        if inst and inst.Parent then
            pcall(function() inst[e[2]] = self.Theme[e[3]] end)
        else
            table.remove(self._themed, i)
        end
    end
    for el in pairs(self._all) do
        if el._paint then pcall(el._paint, el, true) end
    end
    for _, tab in ipairs(self.Tabs) do tab:_paint() end
end

function Library:setTheme(nameOrTable)
    local t = nameOrTable
    if type(nameOrTable) == "string" then
        t = self.Themes[nameOrTable]
        if t then self.ThemeName = nameOrTable end
    end
    if type(t) ~= "table" then return false end
    for k, v in pairs(t) do self.Theme[k] = v end
    self:_applyTheme()
    return true
end

function Library:setAccent(color)
    self.Theme.Accent = color
    self:_applyTheme()
end

------------------------------------------------------------------
-- Tooltips
------------------------------------------------------------------
function Library:_moveTip(pos)
    if not self.Gui then return end
    local vp, sz = self.Gui.AbsoluteSize, self.Tooltip.AbsoluteSize
    local x = math.min(pos.X + 14, vp.X - sz.X - 6)
    local y = math.min(pos.Y + 18, vp.Y - sz.Y - 6)
    self.Tooltip.Position = UDim2.fromOffset(math.max(x, 4), math.max(y, 4))
end

function Library:_attachTooltip(obj, element)
    connect(obj.MouseEnter, function()
        local text = element._tip
        if not text or text == "" then return end
        self._tipToken += 1
        local token = self._tipToken
        task.delay(0.35, function()
            if token ~= self._tipToken or not self.Gui then return end
            self.TipLabel.Text = text
            self.Tooltip.Visible = true
            self:_moveTip(UserInputService:GetMouseLocation())
        end)
    end)
    connect(obj.MouseLeave, function()
        self._tipToken += 1
        if self.Tooltip then self.Tooltip.Visible = false end
    end)
end

------------------------------------------------------------------
-- Benachrichtigungen
------------------------------------------------------------------
function Library:notify(a, b, c)
    self:createWindow()
    local o
    if type(a) == "table" then
        o = lower(a)
    else
        o = { title = a, content = b, duration = c }
    end
    local title = tostring(o.title or o.name or "Info")
    local content = tostring(o.content or o.text or o.description or "")
    local duration = o.duration or 4
    local th = self.Theme
    local colors = {
        info = th.Accent, success = Color3.fromRGB(80, 200, 120),
        warning = Color3.fromRGB(240, 180, 60), error = Color3.fromRGB(235, 85, 85),
    }
    local color = colors[string.lower(tostring(o.type or "info"))] or th.Accent

    local holder = create("Frame", {
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AUTO_Y, BackgroundTransparency = 1, Parent = self.NotifHolder,
    })
    local card = create("Frame", {
        Position = UDim2.new(0, 320, 0, 0), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AUTO_Y,
        ClipsDescendants = true, Parent = holder,
    })
    themed(card, "BackgroundColor3", "Topbar")
    corner(card, 8)
    stroke(card)
    local body = create("Frame", {
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AUTO_Y, BackgroundTransparency = 1, Parent = card,
    })
    padding(body, 10, 12, 14, 16)
    create("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder, Parent = body })
    create("Frame", { Size = UDim2.new(0, 3, 1, 0), BackgroundColor3 = color, Parent = card })
    local t1 = create("TextLabel", {
        Size = UDim2.new(1, 0, 0, 16), Text = title, Font = Enum.Font.GothamBold, TextSize = 13,
        TextXAlignment = LEFT, LayoutOrder = 1, Parent = body,
    })
    themed(t1, "TextColor3", "Text")
    if content ~= "" then
        local t2 = create("TextLabel", {
            Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AUTO_Y, Text = content, TextSize = 12,
            TextWrapped = true, TextXAlignment = LEFT, TextYAlignment = Enum.TextYAlignment.Top,
            LayoutOrder = 2, Parent = body,
        })
        themed(t2, "TextColor3", "SubText")
    end
    local timer = create("Frame", {
        AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 2),
        BackgroundColor3 = color, Parent = card,
    })

    tween(card, { Position = UDim2.new(0, 0, 0, 0) }, 0.25)
    tween(timer, { Size = UDim2.new(0, 0, 0, 2) }, duration, Enum.EasingStyle.Linear)
    task.delay(duration, function()
        if not holder.Parent then return end
        tween(card, { Position = UDim2.new(0, 320, 0, 0) }, 0.25)
        task.delay(0.3, function()
            if holder.Parent then holder:Destroy() end
        end)
    end)
end

------------------------------------------------------------------
-- Tabs
------------------------------------------------------------------
local Tab = {}
Tab.__index = Tab

function Tab:_slot()
    self._order += 1
    return self.Page, self._order
end

function Tab:_paint()
    local th = Library.Theme
    tween(self.Button, { BackgroundTransparency = self._selected and 0 or 1, BackgroundColor3 = th.Element }, 0.15)
    tween(self.Label, { TextColor3 = self._selected and th.Text or th.SubText }, 0.15)
    tween(self.Bar, { BackgroundTransparency = self._selected and 0 or 1 }, 0.15)
end

function Tab:Select()
    for _, t in ipairs(Library.Tabs) do
        t._selected = (t == self)
        t.Page.Visible = (t == self)
        t:_paint()
    end
end

function Library:addTab(a, b)
    self:createWindow()
    local o = norm(a, b)
    local tab = setmetatable({ Name = o.name, _order = 0, _selected = false }, Tab)
    local index = #self.Tabs + 1

    local btn = create("TextButton", {
        Name = o.name, Size = UDim2.new(1, 0, 0, 34), LayoutOrder = index, Parent = self.TabList,
    })
    corner(btn, 6)
    local bar = create("Frame", {
        AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.fromOffset(3, 16),
        BackgroundTransparency = 1, Parent = btn,
    })
    corner(bar, 2)
    themed(bar, "BackgroundColor3", "Accent")
    local textX = 12
    if o.icon then
        create("ImageLabel", {
            AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0), Size = UDim2.fromOffset(16, 16),
            BackgroundTransparency = 1, Image = tostring(o.icon), Parent = btn,
        })
        textX = 36
    end
    local lbl = create("TextLabel", {
        Position = UDim2.fromOffset(textX, 0), Size = UDim2.new(1, -textX - 4, 1, 0), Text = o.name,
        Font = Enum.Font.GothamMedium, TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd, Parent = btn,
    })
    lbl.TextColor3 = self.Theme.SubText

    local page = create("ScrollingFrame", {
        Name = o.name, Size = UDim2.fromScale(1, 1), CanvasSize = UDim2.new(), AutomaticCanvasSize = AUTO_Y,
        ScrollingDirection = Enum.ScrollingDirection.Y, BackgroundTransparency = 1, Visible = false,
        Parent = self.Pages,
    })
    themed(page, "ScrollBarImageColor3", "Accent")
    padding(page, 10, 14, 10, 10)
    create("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = page })

    tab.Button, tab.Label, tab.Bar, tab.Page = btn, lbl, bar, page
    table.insert(self.Tabs, tab)
    self._buildTab = tab

    connect(btn.MouseButton1Click, function() tab:Select() end)
    connect(btn.MouseEnter, function()
        if not tab._selected then tween(btn, { BackgroundTransparency = 0.6, BackgroundColor3 = Library.Theme.Element }, 0.12) end
    end)
    connect(btn.MouseLeave, function()
        if not tab._selected then tween(btn, { BackgroundTransparency = 1 }, 0.12) end
    end)

    if index == 1 then tab:Select() else tab:_paint() end
    return tab
end

local function findTab(nameOrTab)
    if type(nameOrTab) == "table" then return nameOrTab end
    for _, t in ipairs(Library.Tabs) do
        if t.Name == nameOrTab then return t end
    end
end

function Library:getTab(name) return findTab(name) end
function Library:selectTab(nameOrTab)
    local t = findTab(nameOrTab)
    if t then t:Select() end
end
-- legt fest, in welchen Tab Library:addXyz() als naechstes schreibt
function Library:useTab(nameOrTab)
    local t = findTab(nameOrTab)
    if t then self._buildTab = t end
    return t
end

function Library:_slot()
    if not self.Gui then self:createWindow() end
    local tab = self._buildTab or self:addTab("Main")
    return tab:_slot()
end

------------------------------------------------------------------
-- Element-Basis
------------------------------------------------------------------
local function ensureDesc(base, text)
    if text == nil or text == "" then
        if base.Desc then base.Desc.Visible = false end
        return
    end
    if not base.Desc then
        base.Desc = create("TextLabel", {
            Name = "Desc", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AUTO_Y, TextSize = 12, TextWrapped = true,
            TextXAlignment = LEFT, TextYAlignment = Enum.TextYAlignment.Top, LayoutOrder = 2, Parent = base.Text,
        })
        themed(base.Desc, "TextColor3", "SubText")
    end
    base.Desc.Text = tostring(text)
    base.Desc.Visible = true
end

local function buildBase(container, o, rightWidth)
    local page, order = container:_slot()
    local frame = create("Frame", {
        Name = o.name, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AUTO_Y, LayoutOrder = order, Parent = page,
    })
    themed(frame, "BackgroundColor3", "Element")
    corner(frame, 6)
    stroke(frame)
    padding(frame, 9, 11, 9, 11)
    create("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = frame })

    local row = create("Frame", {
        Name = "Row", Size = UDim2.new(1, 0, 0, 22), AutomaticSize = AUTO_Y, BackgroundTransparency = 1,
        LayoutOrder = 1, Parent = frame,
    })
    local gap = rightWidth > 0 and 10 or 0
    local textHolder = create("Frame", {
        Name = "Text", Size = UDim2.new(1, -(rightWidth + gap), 0, 0), AutomaticSize = AUTO_Y,
        BackgroundTransparency = 1, Parent = row,
    })
    create("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder, Parent = textHolder })
    local title = create("TextLabel", {
        Name = "Title", Size = UDim2.new(1, 0, 0, 22), Text = o.name, Font = Enum.Font.GothamMedium, TextSize = 14,
        TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd, LayoutOrder = 1, Parent = textHolder,
    })
    themed(title, "TextColor3", "Text")

    local base = { Frame = frame, Row = row, Text = textHolder, Title = title }
    ensureDesc(base, o.description)

    connect(frame.MouseEnter, function()
        tween(frame, { BackgroundColor3 = Library.Theme.ElementHover }, 0.12)
    end)
    connect(frame.MouseLeave, function()
        tween(frame, { BackgroundColor3 = Library.Theme.Element }, 0.12)
    end)
    return base
end

local function rightHolder(base, width, height)
    return create("Frame", {
        Name = "Control", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0),
        Size = UDim2.fromOffset(width, height), BackgroundTransparency = 1, Parent = base.Row,
    })
end

local function overlayButton(parent)
    return create("TextButton", { Size = UDim2.fromScale(1, 1), ZIndex = 3, Parent = parent })
end

local Element = {}
Element.__index = Element

function Element:_call(...)
    local cb = self._callback
    if type(cb) ~= "function" then return end
    local args = table.pack(...)
    task.spawn(function()
        local ok, err = pcall(cb, table.unpack(args, 1, args.n))
        if not ok then
            warn(("[NovaUI] Fehler im Callback von '%s': %s"):format(tostring(self.Name), tostring(err)))
        end
    end)
end

function Element:_changed(silent)
    if self.Flag then Library.Flags[self.Flag] = self.Value end
    if not silent then self:_call(self.Value) end
end

function Element:Get() return self.Value end
function Element:SetCallback(fn) self._callback = fn end
function Element:SetTooltip(text) self._tip = text end
function Element:SetVisible(state) if self.Frame then self.Frame.Visible = state end end
function Element:SetName(text)
    self.Name = text
    if self._base then self._base.Title.Text = tostring(text) end
end
function Element:SetDescription(text)
    if self._base then ensureDesc(self._base, text) end
end
function Element:_export() return self.Value end
function Element:_import(v) self:Set(v) end
function Element:Destroy()
    if self.Flag then
        Library.Flags[self.Flag] = nil
        Library.Elements[self.Flag] = nil
    end
    Library._all[self] = nil
    if self.Frame then self.Frame:Destroy() end
end

local function newElement(kind, container, o, rightWidth)
    local base = buildBase(container, o, rightWidth)
    local el = setmetatable({
        Type = kind, Name = o.name, Flag = o.flag, Frame = base.Frame, _base = base,
        _callback = o.callback, _tip = o.tooltip,
    }, Element)
    Library._all[el] = true
    if o.flag then Library.Elements[o.flag] = el end
    Library:_attachTooltip(base.Frame, el)
    return el, base
end

local function finish(el, o)
    el:_changed(true)
    if o.firedefault or o.firecallback then el:_changed(false) end
    return el
end

------------------------------------------------------------------
-- Elemente (verfuegbar auf Library und auf jedem Tab)
------------------------------------------------------------------
local Container = {}

-- Toggle -----------------------------------------------------------
function Container:addToggle(a, b)
    local o = norm(a, b)
    local el, base = newElement("Toggle", self, o, 40)
    local holder = rightHolder(base, 40, 22)
    local track = create("Frame", { Size = UDim2.fromScale(1, 1), Parent = holder })
    corner(track, 11)
    local knob = create("Frame", {
        AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 3, 0.5, 0), Size = UDim2.fromOffset(16, 16),
        BackgroundColor3 = Color3.new(1, 1, 1), Parent = track,
    })
    corner(knob, 8)
    local hit = overlayButton(base.Row)

    function el:_paint(instant)
        local th, t = Library.Theme, instant and 0 or 0.15
        tween(track, { BackgroundColor3 = self.Value and th.Accent or th.Track }, t)
        tween(knob, { Position = self.Value and UDim2.new(1, -19, 0.5, 0) or UDim2.new(0, 3, 0.5, 0) }, t)
    end
    function el:Set(v, silent)
        self.Value = v and true or false
        self:_paint()
        self:_changed(silent)
    end
    function el:Toggle() self:Set(not self.Value) end

    el.Value = o.default and true or false
    el:_paint(true)
    connect(hit.MouseButton1Click, function() el:Set(not el.Value) end)
    return finish(el, o)
end

-- Button -----------------------------------------------------------
function Container:addButton(a, b)
    local o = norm(a, b)
    local el, base = newElement("Button", self, o, 14)
    local arrow = create("TextLabel", {
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(14, 22),
        Text = "›", Font = Enum.Font.GothamBold, TextSize = 22, Parent = base.Row,
    })
    themed(arrow, "TextColor3", "Accent")
    local hit = overlayButton(base.Row)

    function el:Fire()
        local th = Library.Theme
        tween(base.Frame, { BackgroundColor3 = th.Element:Lerp(th.Accent, 0.35) }, 0.08)
        task.delay(0.1, function()
            if base.Frame.Parent then tween(base.Frame, { BackgroundColor3 = Library.Theme.Element }, 0.25) end
        end)
        self:_call()
    end
    function el:Set() self:Fire() end
    connect(hit.MouseButton1Click, function() el:Fire() end)
    return el
end

-- Slider -----------------------------------------------------------
function Container:addSlider(a, b)
    local o = norm(a, b)
    local min, max = tonumber(o.min) or 0, tonumber(o.max) or 100
    local inc = tonumber(o.increment or o.step) or 1
    local dec = #(tostring(inc):match("%.(%d+)") or "")
    local suffix = o.suffix and tostring(o.suffix) or ""

    local el, base = newElement("Slider", self, o, 90)
    local valLbl = create("TextLabel", {
        Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Right, Font = Enum.Font.GothamMedium,
        Parent = rightHolder(base, 90, 22),
    })
    themed(valLbl, "TextColor3", "SubText")
    local barHit = create("TextButton", { Size = UDim2.new(1, 0, 0, 16), LayoutOrder = 2, Parent = base.Frame })
    local track = create("Frame", {
        AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.new(1, 0, 0, 6),
        Parent = barHit,
    })
    themed(track, "BackgroundColor3", "Track")
    corner(track, 3)
    local fill = create("Frame", { Size = UDim2.new(0, 0, 1, 0), Parent = track })
    themed(fill, "BackgroundColor3", "Accent")
    corner(fill, 3)
    local knob = create("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(12, 12),
        BackgroundColor3 = Color3.new(1, 1, 1), Parent = fill,
    })
    corner(knob, 6)

    local function snap(v)
        v = math.clamp(v, min, max)
        v = min + math.floor((v - min) / inc + 0.5) * inc
        v = math.clamp(v, min, max)
        return tonumber(string.format("%." .. dec .. "f", v)) or v
    end
    local function render()
        local alpha = (max == min) and 0 or (el.Value - min) / (max - min)
        fill.Size = UDim2.new(alpha, 0, 1, 0)
        valLbl.Text = string.format("%." .. dec .. "f", el.Value) .. suffix
    end

    function el:Set(v, silent)
        v = snap(tonumber(v) or min)
        local changed = v ~= self.Value
        self.Value = v
        render()
        if changed then self:_changed(silent) end
    end

    el.Value = snap(tonumber(o.default) or min)
    render()

    local dragging = false
    local function fromInput(input)
        local x = inputPos(input).X
        local alpha = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
        el:Set(min + (max - min) * alpha)
    end
    connect(barHit.InputBegan, function(input)
        if isPress(input) then
            dragging = true
            fromInput(input)
        end
    end)
    connect(UserInputService.InputChanged, function(input)
        if dragging and isMove(input) then fromInput(input) end
    end)
    connect(UserInputService.InputEnded, function(input)
        if isPress(input) then dragging = false end
    end)
    return finish(el, o)
end

-- Dropdown ---------------------------------------------------------
function Container:addDropdown(a, b)
    local o = norm(a, b)
    local multi = o.multi == true or o.multiple == true
    local options = {}
    for _, v in ipairs(o.options or o.list or o.values or {}) do table.insert(options, tostring(v)) end
    local placeholder = o.placeholder or "Auswählen…"
    local maxVisible = o.maxvisible or 6

    local el, base = newElement("Dropdown", self, o, 150)
    local holder = rightHolder(base, 150, 26)
    local selBtn = create("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0, Parent = holder })
    themed(selBtn, "BackgroundColor3", "Track")
    corner(selBtn, 5)
    local selLbl = create("TextLabel", {
        Position = UDim2.fromOffset(9, 0), Size = UDim2.new(1, -30, 1, 0), TextSize = 12, TextXAlignment = LEFT,
        TextTruncate = Enum.TextTruncate.AtEnd, Parent = selBtn,
    })
    themed(selLbl, "TextColor3", "Text")
    local arrow = create("TextLabel", {
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(16, 16),
        Text = "▾", TextSize = 16, Parent = selBtn,
    })
    themed(arrow, "TextColor3", "SubText")

    local listHolder = create("Frame", {
        Size = UDim2.new(1, 0, 0, 0), ClipsDescendants = true, Visible = false, BackgroundTransparency = 1,
        LayoutOrder = 2, Parent = base.Frame,
    })
    local scroll = create("ScrollingFrame", {
        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, CanvasSize = UDim2.new(),
        AutomaticCanvasSize = AUTO_Y, Parent = listHolder,
    })
    themed(scroll, "ScrollBarImageColor3", "Accent")
    padding(scroll, 0, 6, 0, 0)
    create("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder, Parent = scroll })

    local selected, optionButtons, isOpen = {}, {}, false
    local setOpen

    local function currentValue()
        if multi then
            local out = {}
            for _, opt in ipairs(options) do
                if selected[opt] then table.insert(out, opt) end
            end
            return out
        end
        for _, opt in ipairs(options) do
            if selected[opt] then return opt end
        end
        return nil
    end
    local function listHeight()
        return math.max(math.min(#options, maxVisible), 1) * 26
    end
    local function paint()
        local th = Library.Theme
        for opt, btn in pairs(optionButtons) do
            local on = selected[opt]
            btn.TextColor3 = on and th.Accent or th.SubText
            btn.Font = on and Enum.Font.GothamBold or Enum.Font.Gotham
            btn.BackgroundColor3 = th.ElementHover
        end
        local v = el.Value
        if multi then
            selLbl.Text = (#v > 0) and table.concat(v, ", ") or placeholder
        else
            selLbl.Text = v or placeholder
        end
    end
    local function setSelection(v)
        local new = {}
        if multi then
            if type(v) == "table" then
                for _, x in ipairs(v) do
                    x = tostring(x)
                    if table.find(options, x) then new[x] = true end
                end
            end
        elseif v ~= nil then
            local x = tostring(v)
            if table.find(options, x) then new[x] = true end
        end
        selected = new
    end
    local function build()
        for _, ch in ipairs(scroll:GetChildren()) do
            if ch:IsA("TextButton") then ch:Destroy() end
        end
        table.clear(optionButtons)
        for i, opt in ipairs(options) do
            local btn = create("TextButton", {
                Name = opt, Size = UDim2.new(1, 0, 0, 24), Text = opt, TextSize = 12, TextXAlignment = LEFT,
                LayoutOrder = i, Parent = scroll,
            })
            corner(btn, 5)
            padding(btn, 0, 0, 0, 9)
            optionButtons[opt] = btn
            connect(btn.MouseEnter, function() btn.BackgroundTransparency = 0 end)
            connect(btn.MouseLeave, function() btn.BackgroundTransparency = 1 end)
            connect(btn.MouseButton1Click, function()
                if multi then
                    selected[opt] = not selected[opt] or nil
                else
                    selected = { [opt] = true }
                end
                el.Value = currentValue()
                paint()
                el:_changed()
                if not multi then setOpen(false) end
            end)
        end
    end

    setOpen = function(state)
        if state == isOpen then return end
        isOpen = state
        if state then
            listHolder.Visible = true
            tween(listHolder, { Size = UDim2.new(1, 0, 0, listHeight()) }, 0.18)
        else
            tween(listHolder, { Size = UDim2.new(1, 0, 0, 0) }, 0.18)
            task.delay(0.19, function()
                if not isOpen then listHolder.Visible = false end
            end)
        end
        tween(arrow, { Rotation = state and 180 or 0 }, 0.18)
    end

    function el:_paint() paint() end
    function el:Set(v, silent)
        setSelection(v)
        self.Value = currentValue()
        paint()
        self:_changed(silent)
    end
    function el:Refresh(newOptions, keepSelection)
        options = {}
        for _, v in ipairs(newOptions or {}) do table.insert(options, tostring(v)) end
        if keepSelection then
            local kept = {}
            for k in pairs(selected) do
                if table.find(options, k) then kept[k] = true end
            end
            selected = kept
        else
            selected = {}
        end
        build()
        self.Value = currentValue()
        paint()
        if isOpen then listHolder.Size = UDim2.new(1, 0, 0, listHeight()) end
        self:_changed(true)
    end
    function el:Open() setOpen(true) end
    function el:Close() setOpen(false) end

    setSelection(o.default)
    el.Value = currentValue()
    build()
    paint()
    connect(selBtn.MouseButton1Click, function() setOpen(not isOpen) end)
    return finish(el, o)
end

-- Textbox ----------------------------------------------------------
function Container:addTextbox(a, b)
    local o = norm(a, b)
    local el, base = newElement("Textbox", self, o, 160)
    local holder = rightHolder(base, 160, 26)
    local box = create("TextBox", {
        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0, TextSize = 12, TextXAlignment = LEFT,
        PlaceholderText = o.placeholder or "Eingabe…", ClearTextOnFocus = o.clearonfocus == true,
        ClipsDescendants = true, Text = "", Parent = holder,
    })
    themed(box, "BackgroundColor3", "Track")
    themed(box, "TextColor3", "Text")
    themed(box, "PlaceholderColor3", "SubText")
    corner(box, 5)
    padding(box, 0, 8, 0, 9)

    function el:Set(v, silent)
        local text = tostring(v == nil and "" or v)
        if o.maxlength then text = text:sub(1, o.maxlength) end
        if o.numeric then
            local n = tonumber(text)
            if n == nil then
                box.Text = tostring(self.Value or "")
                return
            end
            self.Value = n
        else
            self.Value = text
        end
        box.Text = tostring(self.Value)
        self:_changed(silent)
    end

    if o.default ~= nil then
        el.Value = o.numeric and tonumber(o.default) or tostring(o.default)
        box.Text = tostring(el.Value)
    else
        el.Value = o.numeric and nil or ""
    end

    if o.live then
        connect(box:GetPropertyChangedSignal("Text"), function()
            if box.Text ~= tostring(el.Value) then el:Set(box.Text) end
        end)
    end
    connect(box.FocusLost, function() el:Set(box.Text) end)
    return finish(el, o)
end

-- Keybind ----------------------------------------------------------
function Container:addKeybind(a, b)
    local o = norm(a, b)
    local mode = string.lower(tostring(o.mode or "press"))
    local el, base = newElement("Keybind", self, o, 100)
    local btn = create("TextButton", {
        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0, Font = Enum.Font.GothamMedium, TextSize = 12,
        Parent = rightHolder(base, 100, 26),
    })
    themed(btn, "BackgroundColor3", "Track")
    themed(btn, "TextColor3", "Text")
    corner(btn, 5)

    el.Value = toKey(o.default)
    el.State = false
    local listening = false
    local function render()
        btn.Text = listening and "..." or (el.Value and el.Value.Name or "None")
    end

    -- bei Keybinds ist Callback = "Taste gedrueckt", OnChanged = "Belegung geaendert"
    function el:_changed(silent)
        if self.Flag then Library.Flags[self.Flag] = self.Value end
        local cb = o.onchanged or o.changed
        if not silent and type(cb) == "function" then task.spawn(cb, self.Value) end
    end
    function el:Set(v, silent)
        self.Value = toKey(v)
        listening = false
        render()
        self:_changed(silent)
    end
    function el:_export() return self.Value and self.Value.Name or "None" end
    function el:_paint() render() end

    render()
    connect(btn.MouseButton1Click, function()
        listening = true
        render()
    end)
    connect(UserInputService.InputBegan, function(input, processed)
        if listening then
            if input.UserInputType == Enum.UserInputType.Keyboard then
                if input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.Backspace then
                    el:Set(nil)
                else
                    el:Set(input.KeyCode)
                end
            end
            return
        end
        if processed or not el.Value then return end
        if input.KeyCode == el.Value then
            if mode == "hold" then
                el.State = true
                el:_call(true)
            elseif mode == "toggle" then
                el.State = not el.State
                el:_call(el.State)
            else
                el:_call()
            end
        end
    end)
    connect(UserInputService.InputEnded, function(input)
        if mode == "hold" and el.State and el.Value and input.KeyCode == el.Value then
            el.State = false
            el:_call(false)
        end
    end)
    el:_changed(true)
    return el
end

-- ColorPicker ------------------------------------------------------
function Container:addColorPicker(a, b)
    local o = norm(a, b)
    local el, base = newElement("ColorPicker", self, o, 40)
    local swatch = create("TextButton", {
        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0, Parent = rightHolder(base, 40, 22),
    })
    corner(swatch, 5)
    stroke(swatch)

    local PICKER_H = 112
    local panel = create("Frame", {
        Size = UDim2.new(1, 0, 0, 0), ClipsDescendants = true, Visible = false, BackgroundTransparency = 1,
        LayoutOrder = 2, Parent = base.Frame,
    })
    local inner = create("Frame", { Size = UDim2.new(1, 0, 0, PICKER_H), BackgroundTransparency = 1, Parent = panel })

    local sv = create("Frame", { Size = UDim2.new(1, -28, 1, 0), Parent = inner })
    corner(sv, 5)
    local white = create("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), Parent = sv })
    corner(white, 5)
    create("UIGradient", { Transparency = NumberSequence.new(0, 1), Parent = white })
    local black = create("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), Parent = sv })
    corner(black, 5)
    create("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(1, 0), Parent = black })
    local svCursor = create("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(10, 10), BackgroundColor3 = Color3.new(1, 1, 1),
        Parent = sv,
    })
    corner(svCursor, 5)
    create("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 1.5, Parent = svCursor })

    local hueBar = create("Frame", {
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.new(0, 18, 1, 0),
        BackgroundColor3 = Color3.new(1, 1, 1), Parent = inner,
    })
    corner(hueBar, 5)
    local keys = {}
    for i = 0, 6 do
        table.insert(keys, ColorSequenceKeypoint.new(i / 6, Color3.fromHSV((i / 6) % 1, 1, 1)))
    end
    create("UIGradient", { Rotation = 90, Color = ColorSequence.new(keys), Parent = hueBar })
    local hueCursor = create("Frame", {
        AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = Color3.new(1, 1, 1),
        Parent = hueBar,
    })
    create("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 1, Parent = hueCursor })

    local h, s, v = 0, 0, 1
    local function apply(silent)
        local c = Color3.fromHSV(h, s, v)
        el.Value = c
        swatch.BackgroundColor3 = c
        sv.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
        svCursor.Position = UDim2.new(s, 0, 1 - v, 0)
        hueCursor.Position = UDim2.new(0, 0, h, 0)
        el:_changed(silent)
    end
    function el:Set(c, silent)
        if type(c) == "table" then c = Color3.fromRGB(c[1] or 255, c[2] or 255, c[3] or 255) end
        if typeof(c) ~= "Color3" then return end
        h, s, v = c:ToHSV()
        apply(silent)
    end
    function el:_export()
        local c = self.Value
        return { math.round(c.R * 255), math.round(c.G * 255), math.round(c.B * 255) }
    end

    local dragSV, dragHue = false, false
    local function updSV(input)
        local p = inputPos(input)
        s = math.clamp((p.X - sv.AbsolutePosition.X) / math.max(sv.AbsoluteSize.X, 1), 0, 1)
        v = 1 - math.clamp((p.Y - sv.AbsolutePosition.Y) / math.max(sv.AbsoluteSize.Y, 1), 0, 1)
        apply()
    end
    local function updHue(input)
        local p = inputPos(input)
        h = math.clamp((p.Y - hueBar.AbsolutePosition.Y) / math.max(hueBar.AbsoluteSize.Y, 1), 0, 0.999)
        apply()
    end
    connect(sv.InputBegan, function(input)
        if isPress(input) then dragSV = true; updSV(input) end
    end)
    connect(hueBar.InputBegan, function(input)
        if isPress(input) then dragHue = true; updHue(input) end
    end)
    connect(UserInputService.InputChanged, function(input)
        if not isMove(input) then return end
        if dragSV then updSV(input) elseif dragHue then updHue(input) end
    end)
    connect(UserInputService.InputEnded, function(input)
        if isPress(input) then dragSV, dragHue = false, false end
    end)

    local open = false
    connect(swatch.MouseButton1Click, function()
        open = not open
        if open then
            panel.Visible = true
            tween(panel, { Size = UDim2.new(1, 0, 0, PICKER_H) }, 0.18)
        else
            tween(panel, { Size = UDim2.new(1, 0, 0, 0) }, 0.18)
            task.delay(0.19, function()
                if not open then panel.Visible = false end
            end)
        end
    end)

    local default = o.default
    if typeof(default) ~= "Color3" then default = Color3.fromRGB(255, 255, 255) end
    h, s, v = default:ToHSV()
    apply(true)
    return finish(el, o)
end

-- Label ------------------------------------------------------------
function Container:addLabel(a, b)
    local o = norm(a, b)
    local el, base = newElement("Label", self, o, 0)
    base.Title.Font = Enum.Font.Gotham
    base.Title.TextWrapped = true
    base.Title.TextTruncate = Enum.TextTruncate.None
    base.Title.AutomaticSize = AUTO_Y
    el.Value = o.name
    function el:SetText(t)
        self.Value = tostring(t)
        base.Title.Text = self.Value
    end
    function el:Set(t) self:SetText(t) end
    return el
end

-- Divider ----------------------------------------------------------
function Container:addDivider(a, b)
    local o = lower(type(a) == "table" and a or b)
    local text = (type(a) == "string" and a) or o.text or o.name
    local page, order = self:_slot()
    local frame = create("Frame", {
        Name = "Divider", Size = UDim2.new(1, 0, 0, text and 18 or 10), BackgroundTransparency = 1,
        LayoutOrder = order, Parent = page,
    })
    local line = create("Frame", {
        AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.new(1, 0, 0, 1),
        Parent = frame,
    })
    themed(line, "BackgroundColor3", "Stroke")
    local el = setmetatable({ Type = "Divider", Frame = frame }, Element)
    if text then
        local lbl = create("TextLabel", {
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.fromOffset(0, 16),
            AutomaticSize = AUTO_X, BackgroundTransparency = 0, Text = tostring(text), TextSize = 12, Parent = frame,
        })
        padding(lbl, 0, 8, 0, 8)
        themed(lbl, "BackgroundColor3", "Background")
        themed(lbl, "TextColor3", "SubText")
        function el:SetText(t) lbl.Text = tostring(t) end
    end
    return el
end

-- Section ----------------------------------------------------------
function Container:addSection(a, b)
    local o = norm(a, b)
    local page, order = self:_slot()
    local frame = create("Frame", {
        Name = "Section", Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1, LayoutOrder = order, Parent = page,
    })
    local lbl = create("TextLabel", {
        Size = UDim2.fromScale(1, 1), Text = o.name, Font = Enum.Font.GothamBold, TextSize = 12, TextXAlignment = LEFT,
        TextYAlignment = Enum.TextYAlignment.Bottom, Parent = frame,
    })
    padding(lbl, 0, 0, 3, 3)
    themed(lbl, "TextColor3", "Accent")
    local el = setmetatable({ Type = "Section", Frame = frame, Name = o.name }, Element)
    function el:SetName(t) lbl.Text = tostring(t) end
    return el
end

for name, fn in pairs(Container) do
    Tab[name] = fn
    Library[name] = fn
end

------------------------------------------------------------------
-- Konfiguration (JSON)
------------------------------------------------------------------
function Library:exportConfig()
    local data = {}
    for flag, el in pairs(self.Elements) do
        data[flag] = el:_export()
    end
    return HttpService:JSONEncode(data)
end

function Library:importConfig(json)
    local ok, data = pcall(function() return HttpService:JSONDecode(json) end)
    if not ok or type(data) ~= "table" then return false, "Ungültiges JSON" end
    for flag, value in pairs(data) do
        local el = self.Elements[flag]
        if el then pcall(el._import, el, value) end
    end
    return true
end

------------------------------------------------------------------
-- Fertiger Einstellungs-Tab
------------------------------------------------------------------
function Library:addSettingsTab(name)
    local tab = self:addTab(name or "Einstellungen")
    tab:addSection("Oberfläche")

    local themeNames = {}
    for n in pairs(self.Themes) do table.insert(themeNames, n) end
    table.sort(themeNames)
    tab:addDropdown({
        Name = "Theme", Description = "Farbschema wechseln", Options = themeNames, Default = self.ThemeName,
        Callback = function(v) self:setTheme(v) end,
    })
    tab:addColorPicker({
        Name = "Akzentfarbe", Default = self.Theme.Accent, Callback = function(c) self:setAccent(c) end,
    })
    tab:addKeybind({
        Name = "UI ein-/ausblenden", Tooltip = "Esc oder Backspace löscht die Belegung", Default = self.ToggleKey,
        OnChanged = function(key) if key then self.ToggleKey = key end end,
    })

    tab:addSection("Konfiguration")
    local box = tab:addTextbox({ Name = "Konfiguration (JSON)", Placeholder = "JSON hier einfügen…" })
    tab:addButton({
        Name = "Exportieren", Description = "Schreibt alle Werte (Elemente mit Flag) als JSON in das Feld",
        Callback = function() box:Set(self:exportConfig()) end,
    })
    tab:addButton({
        Name = "Importieren", Description = "Lädt die Werte aus dem JSON im Feld",
        Callback = function()
            local ok, err = self:importConfig(box.Value or "")
            self:notify({
                Title = ok and "Importiert" or "Fehler", Content = ok and "Konfiguration geladen." or tostring(err),
                Type = ok and "success" or "error",
            })
        end,
    })
    tab:addDivider()
    tab:addButton({ Name = "UI entladen", Callback = function() self:destroy() end })
    return tab
end

return Library
