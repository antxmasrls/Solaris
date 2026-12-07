--[[
    VIOLET / CLASSIC UI
    A compact, vertically-oriented Roblox UI library.
    UI components only. Add your own game logic through callbacks.

    Usage:
        local Library = loadstring(game:HttpGet("YOUR_RAW_GITHUB_URL"))()
        local Window = Library:AddWindow({ Title = "My Window" })
        local Tab = Window:AddTab("Main")
        local Left = Tab:AddLeftGroupbox("General")
        local Right = Tab:AddRightGroupbox("Settings")

        Left:AddToggle("Enabled", {
            Default = false,
            Callback = function(value) print(value) end
        })
]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local TextService = game:GetService("TextService")

local Library = {}
Library.__index = Library

local Theme = {
    Background = Color3.fromRGB(17, 16, 22),
    Header = Color3.fromRGB(23, 21, 30),
    Panel = Color3.fromRGB(21, 20, 27),
    PanelInner = Color3.fromRGB(25, 23, 32),
    Border = Color3.fromRGB(62, 55, 76),
    BorderLight = Color3.fromRGB(91, 73, 117),
    Text = Color3.fromRGB(225, 221, 235),
    Muted = Color3.fromRGB(145, 137, 159),
    Accent = Color3.fromRGB(166, 112, 245),
    AccentDark = Color3.fromRGB(111, 69, 173),
    AccentSoft = Color3.fromRGB(57, 39, 78),
    Success = Color3.fromRGB(125, 205, 155),
    Danger = Color3.fromRGB(220, 105, 120)
}

local function create(class, props, parent)
    local object = Instance.new(class)
    for key, value in pairs(props or {}) do
        object[key] = value
    end
    object.Parent = parent
    return object
end

local function corner(parent, radius)
    return create("UICorner", { CornerRadius = UDim.new(0, radius or 3) }, parent)
end

local function stroke(parent, color, thickness)
    return create("UIStroke", {
        Color = color or Theme.Border,
        Thickness = thickness or 1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    }, parent)
end

local function tween(object, properties, duration)
    TweenService:Create(object, TweenInfo.new(duration or 0.13, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), properties):Play()
end

local function text(parent, value, size, color, font)
    return create("TextLabel", {
        BackgroundTransparency = 1,
        Text = tostring(value or ""),
        TextColor3 = color or Theme.Text,
        TextSize = size or 12,
        Font = font or Enum.Font.Code,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        BorderSizePixel = 0
    }, parent)
end

local function button(parent, value, size)
    local b = create("TextButton", {
        AutoButtonColor = false,
        BackgroundColor3 = Theme.PanelInner,
        BorderColor3 = Theme.Border,
        BorderSizePixel = 1,
        Text = value or "",
        TextColor3 = Theme.Text,
        TextSize = size or 12,
        Font = Enum.Font.Code
    }, parent)
    return b
end

local function addPadding(parent, left, right, top, bottom)
    return create("UIPadding", {
        PaddingLeft = UDim.new(0, left or 0),
        PaddingRight = UDim.new(0, right or 0),
        PaddingTop = UDim.new(0, top or 0),
        PaddingBottom = UDim.new(0, bottom or 0)
    }, parent)
end

local function makeRow(parent, height)
    return create("Frame", {
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, height or 27)
    }, parent)
end

local function label(parent, value, position, size, color)
    local l = text(parent, value, 12, color)
    l.Position = position
    l.Size = size
    return l
end

local function getGuiParent()
    local ok, result = pcall(function()
        if typeof(gethui) == "function" then
            return gethui()
        end
        return game:GetService("CoreGui")
    end)
    if ok and result then return result end
    return Players.LocalPlayer:WaitForChild("PlayerGui")
end

function Library:Notify(message, duration)
    if not self.Screen then return end
    local holder = self.NotificationHolder
    local card = create("Frame", {
        BackgroundColor3 = Theme.Header,
        BorderColor3 = Theme.BorderLight,
        BorderSizePixel = 1,
        Size = UDim2.new(1, 0, 0, 42),
        BackgroundTransparency = 0
    }, holder)
    local accent = create("Frame", {
        BackgroundColor3 = Theme.Accent,
        BorderSizePixel = 0,
        Size = UDim2.new(0, 3, 1, 0)
    }, card)
    local msg = text(card, message, 12, Theme.Text)
    msg.Position = UDim2.fromOffset(12, 0)
    msg.Size = UDim2.new(1, -20, 1, 0)
    card.BackgroundTransparency = 1
    msg.TextTransparency = 1
    tween(card, { BackgroundTransparency = 0 }, 0.16)
    tween(msg, { TextTransparency = 0 }, 0.16)
    task.delay(duration or 3, function()
        if card and card.Parent then
            tween(card, { BackgroundTransparency = 1 }, 0.18)
            tween(msg, { TextTransparency = 1 }, 0.18)
            task.wait(0.2)
            card:Destroy()
        end
    end)
end

function Library:SetTheme(values)
    for key, value in pairs(values or {}) do
        if Theme[key] ~= nil then Theme[key] = value end
    end
    self:Notify("Theme updated. Reopen the window to apply all colors.", 3)
end

function Library:AddWindow(options)
    options = options or {}
    if self.Screen then self.Screen:Destroy() end

    local screen = create("ScreenGui", {
        Name = "VioletClassicUI",
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        ResetOnSpawn = false
    }, getGuiParent())
    self.Screen = screen

    local window = create("Frame", {
        Name = "Window",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = options.Size or UDim2.fromOffset(590, 650),
        BackgroundColor3 = Theme.Background,
        BorderColor3 = Theme.BorderLight,
        BorderSizePixel = 1,
        ClipsDescendants = true
    }, screen)
    self.WindowFrame = window
    stroke(window, Theme.Border, 1)

    -- Recessed inner frame: gives the window the layered, beveled edge
    -- used by compact classic desktop-style interfaces.
    local innerEdge = create("Frame", {
        Name = "InnerEdge",
        BackgroundTransparency = 1,
        BorderColor3 = Theme.Border,
        BorderSizePixel = 1,
        Position = UDim2.fromOffset(4, 4),
        Size = UDim2.new(1, -8, 1, -8),
        ZIndex = 2
    }, window)

    local top = create("Frame", {
        Name = "Topbar",
        BackgroundColor3 = Theme.Header,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 34)
    }, window)
    local topLine = create("Frame", {
        BackgroundColor3 = Theme.Accent,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 0, 1, -2),
        Size = UDim2.new(1, 0, 0, 2)
    }, top)
    local title = text(top, options.Title or "Violet UI", 13, Theme.Text, Enum.Font.Code)
    title.Position = UDim2.fromOffset(12, 0)
    title.Size = UDim2.new(1, -90, 1, 0)
    local subtitle = text(top, options.Subtitle or "classic interface", 10, Theme.Muted)
    subtitle.TextXAlignment = Enum.TextXAlignment.Right
    subtitle.Position = UDim2.new(1, -150, 0, 0)
    subtitle.Size = UDim2.fromOffset(112, 32)

    local close = button(top, "×", 18)
    close.Position = UDim2.new(1, -31, 0, 6)
    close.Size = UDim2.fromOffset(22, 21)
    close.BackgroundColor3 = Theme.Header
    close.BorderSizePixel = 0
    close.MouseButton1Click:Connect(function() screen:Destroy() self.Screen = nil end)
    close.MouseEnter:Connect(function() close.TextColor3 = Theme.Danger end)
    close.MouseLeave:Connect(function() close.TextColor3 = Theme.Text end)

    local tabBar = create("Frame", {
        Name = "Tabs",
        BackgroundColor3 = Theme.Panel,
        BorderSizePixel = 0,
        Position = UDim2.fromOffset(0, 36),
        Size = UDim2.new(1, 0, 0, 31)
    }, window)
    local tabLayout = create("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 2)
    }, tabBar)
    addPadding(tabBar, 8, 8, 3, 0)

    local content = create("Frame", {
        Name = "Content",
        BackgroundColor3 = Theme.Background,
        BorderColor3 = Theme.Border,
        BorderSizePixel = 1,
        Position = UDim2.fromOffset(9, 75),
        Size = UDim2.new(1, -18, 1, -84),
        ClipsDescendants = true
    }, window)

    local contentInset = create("Frame", {
        BackgroundTransparency = 1,
        BorderColor3 = Color3.fromRGB(10, 9, 14),
        BorderSizePixel = 1,
        Position = UDim2.fromOffset(3, 3),
        Size = UDim2.new(1, -6, 1, -6)
    }, content)

    local notificationHolder = create("Frame", {
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -12, 0, 12),
        Size = UDim2.fromOffset(245, 180)
    }, screen)
    create("UIListLayout", {
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 6),
        VerticalAlignment = Enum.VerticalAlignment.Top
    }, notificationHolder)
    self.NotificationHolder = notificationHolder

    -- Dragging is restricted to the title bar.
    local dragging, dragInput, dragStart, startPos
    top.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = window.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)
    top.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input == dragInput or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            window.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end)

    local windowObject = { Tabs = {}, ActiveTab = nil, Frame = window }
    setmetatable(windowObject, { __index = self })

    function windowObject:AddTab(tabName)
        local tabButton = button(tabBar, tabName, 12)
        tabButton.Size = UDim2.fromOffset(math.max(66, #tabName * 8 + 22), 25)
        tabButton.BackgroundColor3 = Theme.Panel
        tabButton.BorderColor3 = Theme.Border
        local page = create("ScrollingFrame", {
            Name = tabName .. "Page",
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Position = UDim2.fromOffset(0, 0),
            Size = UDim2.new(1, 0, 1, 0),
            CanvasSize = UDim2.fromOffset(0, 0),
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            ScrollBarThickness = 4,
            ScrollBarImageColor3 = Theme.AccentDark,
            Visible = false
        }, content)
        addPadding(page, 10, 10, 10, 10)
        local columns = create("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y
        }, page)
        local leftColumn = create("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(0.5, -5, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y
        }, columns)
        leftColumn.Position = UDim2.fromOffset(0, 0)
        local rightColumn = create("Frame", {
            BackgroundTransparency = 1,
            Position = UDim2.new(0.5, 5, 0, 0),
            Size = UDim2.new(0.5, -5, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y
        }, columns)
        for _, column in ipairs({ leftColumn, rightColumn }) do
            create("UIListLayout", {
                FillDirection = Enum.FillDirection.Vertical,
                SortOrder = Enum.SortOrder.LayoutOrder,
                Padding = UDim.new(0, 10)
            }, column)
        end
        local tab = { Page = page, Columns = columns, Groups = {}, Button = tabButton }
        setmetatable(tab, { __index = windowObject })

        local function activate()
            for _, item in ipairs(windowObject.Tabs) do
                item.Page.Visible = false
                item.Button.BackgroundColor3 = Theme.Panel
                item.Button.TextColor3 = Theme.Muted
            end
            page.Visible = true
            tabButton.BackgroundColor3 = Theme.AccentSoft
            tabButton.TextColor3 = Theme.Text
            windowObject.ActiveTab = tab
        end
        tabButton.MouseButton1Click:Connect(activate)
        table.insert(windowObject.Tabs, tab)

        local function addGroup(side, groupName)
            local targetColumn = side == "Right" and rightColumn or leftColumn
            local group = create("Frame", {
                Name = groupName,
                BackgroundColor3 = Theme.Panel,
                BorderColor3 = Theme.Border,
                BorderSizePixel = 1,
                Size = UDim2.new(1, 0, 0, 35),
                AutomaticSize = Enum.AutomaticSize.Y
            }, targetColumn)
            local heading = create("Frame", {
                BackgroundColor3 = Theme.PanelInner,
                BorderSizePixel = 0,
                Size = UDim2.new(1, 0, 0, 25)
            }, group)
            local headingText = text(heading, groupName, 11, Theme.Accent)
            headingText.Position = UDim2.fromOffset(9, 0)
            headingText.Size = UDim2.new(1, -18, 1, 0)
            local underline = create("Frame", {
                BackgroundColor3 = Theme.Border,
                BorderSizePixel = 0,
                Position = UDim2.new(0, 0, 1, -1),
                Size = UDim2.new(1, 0, 0, 1)
            }, heading)
            local body = create("Frame", {
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(0, 26),
                Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y
            }, group)
            addPadding(body, 9, 9, 5, 7)
            local list = create("UIListLayout", {
                SortOrder = Enum.SortOrder.LayoutOrder,
                Padding = UDim.new(0, 3)
            }, body)
            local groupObject = { Frame = group, Body = body, Name = groupName }
            setmetatable(groupObject, { __index = self })

            local function addControl(height)
                local row = makeRow(body, height)
                return row
            end

            function groupObject:AddLabel(value)
                local row = addControl(22)
                local t = text(row, value, 11, Theme.Muted)
                t.Size = UDim2.new(1, 0, 1, 0)
                return row
            end

            function groupObject:AddDivider()
                local row = addControl(9)
                local line = create("Frame", {
                    BackgroundColor3 = Theme.Border,
                    BorderSizePixel = 0,
                    Position = UDim2.new(0, 0, 0.5, 0),
                    Size = UDim2.new(1, 0, 0, 1)
                }, row)
                return row
            end

            function groupObject:AddButton(name, callback)
                local row = addControl(28)
                local b = button(row, name, 11)
                b.Position = UDim2.fromOffset(0, 2)
                b.Size = UDim2.new(1, 0, 1, -4)
                b.MouseEnter:Connect(function() tween(b, { BackgroundColor3 = Theme.AccentSoft }) end)
                b.MouseLeave:Connect(function() tween(b, { BackgroundColor3 = Theme.PanelInner }) end)
                b.MouseButton1Click:Connect(function()
                    if callback then task.spawn(callback) end
                end)
                return b
            end

            function groupObject:AddToggle(name, config)
                config = config or {}
                local value = config.Default == true
                local row = addControl(25)
                local caption = text(row, name, 11, Theme.Text)
                caption.Size = UDim2.new(1, -48, 1, 0)
                local box = button(row, "", 10)
                box.AnchorPoint = Vector2.new(1, 0.5)
                box.Position = UDim2.new(1, 0, 0.5, 0)
                box.Size = UDim2.fromOffset(31, 15)
                box.BackgroundColor3 = value and Theme.AccentDark or Theme.PanelInner
                local mark = create("Frame", {
                    BackgroundColor3 = value and Theme.Accent or Theme.Muted,
                    BorderSizePixel = 0,
                    Position = value and UDim2.new(1, -12, 0, 3) or UDim2.fromOffset(3, 3),
                    Size = UDim2.fromOffset(9, 9)
                }, box)
                local object = { Value = value }
                function object:Set(nextValue)
                    value = not not nextValue
                    object.Value = value
                    tween(box, { BackgroundColor3 = value and Theme.AccentDark or Theme.PanelInner })
                    tween(mark, {
                        Position = value and UDim2.new(1, -12, 0, 3) or UDim2.fromOffset(3, 3),
                        BackgroundColor3 = value and Theme.Accent or Theme.Muted
                    })
                    if config.Callback then task.spawn(config.Callback, value) end
                end
                box.MouseButton1Click:Connect(function() object:Set(not value) end)
                if config.Default and config.Callback then task.spawn(config.Callback, value) end
                return object
            end

            function groupObject:AddSlider(name, config)
                config = config or {}
                local minimum, maximum = config.Min or 0, config.Max or 100
                local value = math.clamp(config.Default or minimum, minimum, maximum)
                local row = addControl(44)
                local caption = text(row, name, 11, Theme.Text)
                caption.Position = UDim2.fromOffset(0, 0)
                caption.Size = UDim2.new(1, -55, 0, 19)
                local valueText = text(row, tostring(value), 10, Theme.Accent)
                valueText.TextXAlignment = Enum.TextXAlignment.Right
                valueText.Position = UDim2.new(1, -48, 0, 0)
                valueText.Size = UDim2.fromOffset(48, 19)
                local track = create("Frame", {
                    BackgroundColor3 = Theme.Border,
                    BorderSizePixel = 0,
                    Position = UDim2.fromOffset(0, 27),
                    Size = UDim2.new(1, 0, 0, 5)
                }, row)
                local fill = create("Frame", {
                    BackgroundColor3 = Theme.Accent,
                    BorderSizePixel = 0,
                    Size = UDim2.new((value - minimum) / math.max(1, maximum - minimum), 0, 1, 0)
                }, track)
                local hit = create("TextButton", {
                    BackgroundTransparency = 1,
                    Text = "",
                    Size = UDim2.new(1, 0, 0, 18),
                    Position = UDim2.new(0, 0, 0.5, -9)
                }, track)
                local object = { Value = value }
                local function setFromX(x)
                    local alpha = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
                    local raw = minimum + (maximum - minimum) * alpha
                    local step = config.Step or 1
                    value = math.clamp(math.floor(raw / step + 0.5) * step, minimum, maximum)
                    object.Value = value
                    valueText.Text = tostring(value)
                    fill.Size = UDim2.new((value - minimum) / math.max(1, maximum - minimum), 0, 1, 0)
                    if config.Callback then task.spawn(config.Callback, value) end
                end
                local sliding = false
                hit.InputBegan:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                        sliding = true
                        setFromX(input.Position.X)
                    end
                end)
                UserInputService.InputChanged:Connect(function(input)
                    if sliding and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                        setFromX(input.Position.X)
                    end
                end)
                UserInputService.InputEnded:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then sliding = false end
                end)
                function object:Set(nextValue)
                    value = math.clamp(nextValue, minimum, maximum)
                    object.Value = value
                    valueText.Text = tostring(value)
                    fill.Size = UDim2.new((value - minimum) / math.max(1, maximum - minimum), 0, 1, 0)
                    if config.Callback then task.spawn(config.Callback, value) end
                end
                return object
            end

            function groupObject:AddDropdown(name, config)
                config = config or {}
                local options = config.Options or {}
                local selected = config.Default
                local row = addControl(48)
                local caption = text(row, name, 11, Theme.Text)
                caption.Size = UDim2.new(1, 0, 0, 18)
                local selectButton = button(row, tostring(selected or "Select...") .. "  v", 11)
                selectButton.Position = UDim2.fromOffset(0, 21)
                selectButton.Size = UDim2.new(1, 0, 0, 24)
                local menu = create("Frame", {
                    BackgroundColor3 = Theme.Header,
                    BorderColor3 = Theme.BorderLight,
                    BorderSizePixel = 1,
                    Position = UDim2.new(0, 0, 1, 2),
                    Size = UDim2.new(1, 0, 0, 0),
                    Visible = false,
                    ZIndex = 8,
                    ClipsDescendants = true
                }, row)
                local menuLayout = create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, menu)
                local object = { Value = selected }
                local function choose(option)
                    selected = option
                    object.Value = option
                    selectButton.Text = tostring(option) .. "  v"
                    menu.Visible = false
                    menu.Size = UDim2.new(1, 0, 0, 0)
                    row.Size = UDim2.new(1, 0, 0, 48)
                    if config.Callback then task.spawn(config.Callback, option) end
                end
                for _, option in ipairs(options) do
                    local opt = button(menu, tostring(option), 11)
                    opt.Size = UDim2.new(1, 0, 0, 23)
                    opt.BackgroundColor3 = Theme.Header
                    opt.BorderSizePixel = 0
                    opt.ZIndex = 9
                    opt.MouseButton1Click:Connect(function() choose(option) end)
                    opt.MouseEnter:Connect(function() opt.BackgroundColor3 = Theme.AccentSoft end)
                    opt.MouseLeave:Connect(function() opt.BackgroundColor3 = Theme.Header end)
                end
                selectButton.MouseButton1Click:Connect(function()
                    local open = not menu.Visible
                    menu.Visible = open
                    local height = math.min(#options, 6) * 23
                    menu.Size = UDim2.new(1, 0, 0, open and height or 0)
                    row.Size = UDim2.new(1, 0, 0, open and (48 + height + 4) or 48)
                end)
                function object:Set(option) choose(option) end
                return object
            end

            function groupObject:AddTextbox(name, config)
                config = config or {}
                local row = addControl(48)
                local caption = text(row, name, 11, Theme.Text)
                caption.Size = UDim2.new(1, 0, 0, 18)
                local input = create("TextBox", {
                    BackgroundColor3 = Theme.PanelInner,
                    BorderColor3 = Theme.Border,
                    BorderSizePixel = 1,
                    Position = UDim2.fromOffset(0, 21),
                    Size = UDim2.new(1, 0, 0, 24),
                    Text = config.Default or "",
                    PlaceholderText = config.Placeholder or "Enter text...",
                    PlaceholderColor3 = Theme.Muted,
                    TextColor3 = Theme.Text,
                    TextSize = 11,
                    Font = Enum.Font.Code,
                    ClearTextOnFocus = false
                }, row)
                input.FocusLost:Connect(function(enterPressed)
                    if config.Callback then task.spawn(config.Callback, input.Text, enterPressed) end
                end)
                return input
            end

            function groupObject:AddKeybind(name, config)
                config = config or {}
                local current = config.Default or Enum.KeyCode.Unknown
                local row = addControl(26)
                local caption = text(row, name, 11, Theme.Text)
                caption.Size = UDim2.new(1, -90, 1, 0)
                local bindButton = button(row, current == Enum.KeyCode.Unknown and "None" or current.Name, 10)
                bindButton.AnchorPoint = Vector2.new(1, 0.5)
                bindButton.Position = UDim2.new(1, 0, 0.5, 0)
                bindButton.Size = UDim2.fromOffset(82, 21)
                local listening = false
                local object = { Value = current }
                bindButton.MouseButton1Click:Connect(function()
                    listening = true
                    bindButton.Text = "Press key..."
                end)
                local connection
                connection = UserInputService.InputBegan:Connect(function(input, processed)
                    if listening and input.UserInputType == Enum.UserInputType.Keyboard then
                        listening = false
                        current = input.KeyCode
                        object.Value = current
                        bindButton.Text = current.Name
                        if config.Changed then task.spawn(config.Changed, current) end
                    elseif not processed and not listening and input.KeyCode == current and config.Callback then
                        task.spawn(config.Callback)
                    end
                end)
                function object:Set(key)
                    current = key
                    object.Value = key
                    bindButton.Text = key.Name
                end
                return object
            end

            function groupObject:AddColorPicker(name, config)
                config = config or {}
                local color = config.Default or Theme.Accent
                local row = addControl(26)
                local caption = text(row, name, 11, Theme.Text)
                caption.Size = UDim2.new(1, -48, 1, 0)
                local swatch = button(row, "", 10)
                swatch.AnchorPoint = Vector2.new(1, 0.5)
                swatch.Position = UDim2.new(1, 0, 0.5, 0)
                swatch.Size = UDim2.fromOffset(34, 17)
                swatch.BackgroundColor3 = color
                local hue = 0.75
                local pickerOpen = false
                local picker = create("Frame", {
                    BackgroundColor3 = Theme.Header,
                    BorderColor3 = Theme.BorderLight,
                    BorderSizePixel = 1,
                    Position = UDim2.new(0, 0, 1, 2),
                    Size = UDim2.new(1, 0, 0, 0),
                    Visible = false,
                    ClipsDescendants = true,
                    ZIndex = 8
                }, row)
                local bar = create("Frame", {
                    BackgroundColor3 = Color3.fromRGB(255, 255, 255),
                    BorderSizePixel = 0,
                    Position = UDim2.fromOffset(7, 9),
                    Size = UDim2.new(1, -14, 0, 15),
                    ZIndex = 9
                }, picker)
                for i = 0, 20 do
                    local segment = create("Frame", {
                        BackgroundColor3 = Color3.fromHSV(i / 20, 0.85, 1),
                        BorderSizePixel = 0,
                        Position = UDim2.new(i / 21, 0, 0, 0),
                        Size = UDim2.new(1 / 21 + 0.005, 0, 1, 0),
                        ZIndex = 10
                    }, bar)
                end
                local hit = create("TextButton", {
                    BackgroundTransparency = 1,
                    Text = "",
                    Size = UDim2.fromScale(1, 1),
                    ZIndex = 11
                }, bar)
                local object = { Value = color }
                local function setColor(x)
                    local alpha = math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
                    color = Color3.fromHSV(alpha, 0.85, 1)
                    object.Value = color
                    swatch.BackgroundColor3 = color
                    if config.Callback then task.spawn(config.Callback, color) end
                end
                local picking = false
                hit.InputBegan:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                        picking = true
                        setColor(input.Position.X)
                    end
                end)
                UserInputService.InputChanged:Connect(function(input)
                    if picking and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                        setColor(input.Position.X)
                    end
                end)
                UserInputService.InputEnded:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then picking = false end
                end)
                swatch.MouseButton1Click:Connect(function()
                    pickerOpen = not pickerOpen
                    picker.Visible = pickerOpen
                    picker.Size = UDim2.new(1, 0, 0, pickerOpen and 34 or 0)
                    row.Size = UDim2.new(1, 0, 0, pickerOpen and 62 or 26)
                end)
                function object:Set(nextColor)
                    color = nextColor
                    object.Value = color
                    swatch.BackgroundColor3 = color
                    if config.Callback then task.spawn(config.Callback, color) end
                end
                return object
            end

            return groupObject
        end

        function tab:AddLeftGroupbox(name)
            local group = addGroup("Left", name)
            group.Frame.LayoutOrder = 1
            return group
        end
        function tab:AddRightGroupbox(name)
            local group = addGroup("Right", name)
            group.Frame.LayoutOrder = 2
            return group
        end
        function tab:AddGroupbox(name, side)
            return side == "Right" and tab:AddRightGroupbox(name) or tab:AddLeftGroupbox(name)
        end

        if #windowObject.Tabs == 1 then activate() end
        return tab
    end

    function windowObject:Toggle()
        window.Visible = not window.Visible
    end

    function windowObject:Destroy()
        if screen then screen:Destroy() end
        self.Screen = nil
    end

    self.Window = windowObject
    return windowObject
end

function Library:Destroy()
    if self.Screen then self.Screen:Destroy() end
    self.Screen = nil
end

return setmetatable({}, Library)
