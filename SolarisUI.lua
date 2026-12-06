--[[
	N O V A   U I   -   Roblox UI Library   v1.0 (Executor Edition)

	Schnellstart:
		local Library = loadstring(game:HttpGet("DEIN_RAW_LINK"))()
		local Window  = Library:CreateWindow({ Title = "Nova", Subtitle = "v1.0", ToggleKey = Enum.KeyCode.RightShift })
		local Tab     = Window:AddTab("Main", "rbxassetid://...")   -- Icon optional (Asset-ID oder Zeichen)
		Tab:AddSection("Combat", "Left")                            -- setzt das Ziel fuer Library:addX
		local God = Library:addToggle("God Mode", "Beschreibung", "Tooltip", false, function(v) end)

	Elemente (jeweils add<Name> oder Add<Name>, auf Library / Tab / Section):
		Toggle, Slider, Dropdown, Button, Textbox, Keybind, ColorPicker, Label, Paragraph, Divider, Spacer
	Alle akzeptieren entweder eine Options-Tabelle  { Name=, Description=, Tooltip=, Default=, Callback=, Flag= ... }
	oder positionelle Argumente (Name, Description, Tooltip, <elementspezifisch>, Callback).
]]

--// Services ---------------------------------------------------------------
local cloneref = cloneref or function(o) return o end
local function Svc(n) return cloneref(game:GetService(n)) end

local TweenService = Svc("TweenService")
local UIS = Svc("UserInputService")
local RunService = Svc("RunService")
local Players = Svc("Players")
local HttpService = Svc("HttpService")
local Lighting = Svc("Lighting")
local Stats = Svc("Stats")
local CoreGui = Svc("CoreGui")

local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then
	Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
	LocalPlayer = Players.LocalPlayer
end

if getgenv and getgenv().NovaUI and getgenv().NovaUI.Unload then
	pcall(function() getgenv().NovaUI:Unload() end)
end

--// Library table ----------------------------------------------------------
local Library = {
	Version = "1.0.0",
	Flags = {}, Options = {}, Keybinds = {}, Connections = {}, ThemeHooks = {}, UnloadCallbacks = {},
	Toggled = true, Unloaded = false, Scale = 1,
	Rainbow = false, RainbowSpeed = 0.25,
	NotificationsEnabled = true, BlurEnabled = false,
	ToggleKey = "RightShift",
	Folder = "NovaUI",
	WatermarkText = "NOVA UI",
	WatermarkVisible = true,
	WatermarkInfo = { User = true, Fps = true, Ping = true, Time = true },
	KeybindListVisible = false,
	KeybindListOnlyActive = true,
	_mem = {},
}

local function C(r, g, b) return Color3.fromRGB(r, g, b) end

Library.PresetOrder = { "Midnight", "Neon", "Ocean", "Crimson", "Sunset", "Sakura", "Mono" }
Library.Presets = {
	Midnight = { Background = C(12, 12, 17), Surface = C(18, 18, 25), Element = C(25, 25, 34), Outline = C(42, 42, 58), Text = C(236, 236, 246), SubText = C(140, 140, 165), Accent = C(122, 92, 255) },
	Neon     = { Background = C(8, 10, 13), Surface = C(13, 17, 21), Element = C(19, 25, 30), Outline = C(34, 48, 54), Text = C(230, 255, 247), SubText = C(120, 160, 150), Accent = C(0, 255, 170) },
	Ocean    = { Background = C(9, 13, 21), Surface = C(14, 20, 31), Element = C(20, 28, 42), Outline = C(36, 50, 74), Text = C(232, 241, 255), SubText = C(130, 150, 180), Accent = C(52, 160, 255) },
	Crimson  = { Background = C(15, 10, 12), Surface = C(22, 14, 17), Element = C(31, 20, 24), Outline = C(58, 36, 42), Text = C(250, 236, 238), SubText = C(165, 130, 138), Accent = C(255, 62, 92) },
	Sunset   = { Background = C(16, 11, 10), Surface = C(24, 17, 14), Element = C(33, 24, 20), Outline = C(62, 46, 38), Text = C(252, 242, 234), SubText = C(170, 146, 130), Accent = C(255, 140, 60) },
	Sakura   = { Background = C(17, 12, 16), Surface = C(25, 18, 24), Element = C(35, 26, 34), Outline = C(64, 46, 60), Text = C(252, 238, 247), SubText = C(172, 140, 165), Accent = C(255, 120, 190) },
	Mono     = { Background = C(10, 10, 10), Surface = C(17, 17, 17), Element = C(25, 25, 25), Outline = C(46, 46, 46), Text = C(240, 240, 240), SubText = C(135, 135, 135), Accent = C(235, 235, 235) },
}
Library.Theme = {}
for k, v in pairs(Library.Presets.Midnight) do Library.Theme[k] = v end

--// Helpers ----------------------------------------------------------------
local EN = Enum
local AUTO_Y, AUTO_X, AUTO_XY = EN.AutomaticSize.Y, EN.AutomaticSize.X, EN.AutomaticSize.XY
local FONT, FONT_B = EN.Font.GothamMedium, EN.Font.GothamBold
local WHITE = Color3.new(1, 1, 1)

local function Clamp(n, a, b) return math.max(a, math.min(b, n)) end

local function Connect(sig, fn)
	local c = sig:Connect(fn)
	table.insert(Library.Connections, c)
	return c
end

local function Safe(fn, ...)
	if type(fn) ~= "function" then return end
	local ok, err = pcall(fn, ...)
	if not ok then warn("[NovaUI] Callback-Fehler: " .. tostring(err)) end
end

local function Fire(list, ...)
	for _, f in ipairs(list) do Safe(f, ...) end
end

local TEXTY = { TextLabel = true, TextButton = true, TextBox = true }
local function New(class, props, children)
	local o = Instance.new(class)
	if o:IsA("GuiObject") then o.BorderSizePixel = 0 end
	if TEXTY[class] then
		o.Font = FONT
		o.TextSize = 13
		o.BackgroundTransparency = 1
		o.TextColor3 = Library.Theme.Text
		if class == "TextLabel" then o.TextXAlignment = EN.TextXAlignment.Left end
		if class == "TextButton" then o.AutoButtonColor = false o.Text = "" end
	elseif class == "ImageLabel" or class == "ImageButton" or class == "ScrollingFrame" then
		o.BackgroundTransparency = 1
	end
	local parent
	for k, v in pairs(props or {}) do
		if k == "Parent" then parent = v else o[k] = v end
	end
	for _, c in ipairs(children or {}) do c.Parent = o end
	if parent then o.Parent = parent end
	return o
end

local function Tween(o, props, t, style, dir)
	if not t or t <= 0 then
		for k, v in pairs(props) do o[k] = v end
		return
	end
	local tw = TweenService:Create(o, TweenInfo.new(t, style or EN.EasingStyle.Quint, dir or EN.EasingDirection.Out), props)
	tw:Play()
	return tw
end

local function Hook(fn)
	table.insert(Library.ThemeHooks, fn)
	fn()
end

local function Bind(inst, map)
	Hook(function()
		for prop, key in pairs(map) do inst[prop] = Library.Theme[key] end
	end)
	return inst
end

local function Corner(p, r)
	return New("UICorner", { CornerRadius = UDim.new(0, r), Parent = p })
end

local function Stroke(p, key, th, tr)
	local s = New("UIStroke", { Thickness = th or 1, Transparency = tr or 0, ApplyStrokeMode = EN.ApplyStrokeMode.Border, Parent = p })
	Hook(function() s.Color = Library.Theme[key or "Outline"] end)
	return s
end

local function Pad(p, l, t, r, b)
	return New("UIPadding", { PaddingLeft = UDim.new(0, l or 0), PaddingTop = UDim.new(0, t or 0), PaddingRight = UDim.new(0, r or 0), PaddingBottom = UDim.new(0, b or 0), Parent = p })
end

local function List(p, pad, fill, ha, va)
	return New("UIListLayout", {
		Padding = UDim.new(0, pad or 0), SortOrder = EN.SortOrder.LayoutOrder,
		FillDirection = fill or EN.FillDirection.Vertical,
		HorizontalAlignment = ha or EN.HorizontalAlignment.Left,
		VerticalAlignment = va or EN.VerticalAlignment.Top, Parent = p,
	})
end

local function Lbl(props, key)
	local l = New("TextLabel", props)
	return Bind(l, { TextColor3 = key or "Text" })
end

local function AccentGradient(inst, rot)
	local g = New("UIGradient", { Rotation = rot or 0, Parent = inst })
	Hook(function() g.Color = ColorSequence.new(Library.Theme.Accent, Library.Theme.AccentDark) end)
	return g
end

function Library:UpdateTheme()
	local T = self.Theme
	T.AccentDark = T.Accent:Lerp(Color3.new(0, 0, 0), 0.45)
	T.ElementHover = T.Element:Lerp(WHITE, 0.06)
	for _, h in ipairs(self.ThemeHooks) do pcall(h) end
end
Library:UpdateTheme()

function Library:SetPreset(name)
	local p = self.Presets[name]
	if not p then return end
	for k, v in pairs(p) do
		self.Theme[k] = v
		local opt = self.Options["Theme_" .. k]
		if opt and opt.Set then opt:Set(v, true) end
	end
	self:UpdateTheme()
end

function Library:SetThemeColor(key, color)
	self.Theme[key] = color
	self:UpdateTheme()
end

--// Key helpers ------------------------------------------------------------
local KeyShort = {
	LeftShift = "LShift", RightShift = "RShift", LeftControl = "LCtrl", RightControl = "RCtrl", LeftAlt = "LAlt", RightAlt = "RAlt",
	MouseButton1 = "MB1", MouseButton2 = "MB2", MouseButton3 = "MB3", Return = "Enter", Backspace = "Bksp", Escape = "Esc",
	Insert = "Ins", Delete = "Del", PageUp = "PgUp", PageDown = "PgDn", CapsLock = "Caps", None = "None",
	One = "1", Two = "2", Three = "3", Four = "4", Five = "5", Six = "6", Seven = "7", Eight = "8", Nine = "9", Zero = "0",
}
local function KeyDisplay(k) return KeyShort[k] or tostring(k) end
local function ToKeyName(v)
	if typeof(v) == "EnumItem" then return v.Name end
	if type(v) == "string" and v ~= "" then return v end
	return "None"
end
local function MatchInput(input, key)
	if not key or key == "None" then return false end
	if input.UserInputType == EN.UserInputType.Keyboard then return input.KeyCode.Name == key end
	return input.UserInputType.Name == key
end

--// Drag system ------------------------------------------------------------
local ActiveDrag
local function StartDrag(update, release)
	ActiveDrag = { Update = update, Release = release }
	update()
end
Connect(UIS.InputChanged, function(i)
	if ActiveDrag and (i.UserInputType == EN.UserInputType.MouseMovement or i.UserInputType == EN.UserInputType.Touch) then
		ActiveDrag.Update()
	end
end)
Connect(UIS.InputEnded, function(i)
	if ActiveDrag and (i.UserInputType == EN.UserInputType.MouseButton1 or i.UserInputType == EN.UserInputType.Touch) then
		local d = ActiveDrag
		ActiveDrag = nil
		if d.Release then d.Release() end
	end
end)

local function MakeDraggable(handle, target, scaled)
	Connect(handle.InputBegan, function(i)
		if i.UserInputType == EN.UserInputType.MouseButton1 or i.UserInputType == EN.UserInputType.Touch then
			local start, pos = UIS:GetMouseLocation(), target.Position
			StartDrag(function()
				local sc = scaled and Library.Scale or 1
				local d = (UIS:GetMouseLocation() - start) / sc
				target.Position = UDim2.new(pos.X.Scale, pos.X.Offset + d.X, pos.Y.Scale, pos.Y.Offset + d.Y)
			end)
		end
	end)
end

--// Tooltip ----------------------------------------------------------------
local Tip, TipLabel
local function BuildTooltip()
	Tip = New("Frame", { Name = "Tooltip", AutomaticSize = AUTO_XY, Size = UDim2.fromOffset(0, 0), Visible = false, ZIndex = 100, Parent = Library.Gui })
	Bind(Tip, { BackgroundColor3 = "Surface" })
	Corner(Tip, 6) Stroke(Tip, "Outline", 1, 0)
	Pad(Tip, 9, 6, 9, 6)
	TipLabel = Lbl({ AutomaticSize = AUTO_XY, Size = UDim2.fromOffset(0, 0), TextWrapped = true, TextSize = 12, ZIndex = 101, Parent = Tip })
	New("UISizeConstraint", { MaxSize = Vector2.new(250, math.huge), Parent = TipLabel })
end

local function UpdateTip()
	local m, vp = UIS:GetMouseLocation(), Library.Gui.AbsoluteSize
	local sz = Tip.AbsoluteSize
	local x = math.min(m.X + 16, vp.X - sz.X - 6)
	local y = m.Y + 22
	if y + sz.Y > vp.Y - 6 then y = m.Y - sz.Y - 10 end
	Tip.Position = UDim2.fromOffset(math.max(x, 4), math.max(y, 4))
end

function Library:AttachTooltip(obj, text)
	if type(text) ~= "string" or text == "" then return end
	local token = 0
	Connect(obj.MouseEnter, function()
		token = token + 1
		local my = token
		task.delay(0.4, function()
			if my == token and Library.Toggled and not Library.Unloaded and Tip then
				TipLabel.Text = text
				Tip.Visible = true
				UpdateTip()
			end
		end)
	end)
	Connect(obj.MouseLeave, function()
		token = token + 1
		if Tip then Tip.Visible = false end
	end)
end

--// Notifications ----------------------------------------------------------
local NotifHolder
local function BuildNotifications()
	NotifHolder = New("Frame", { Name = "Notifications", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -16), Size = UDim2.new(0, 300, 1, -32), BackgroundTransparency = 1, ZIndex = 90, Parent = Library.Gui })
	List(NotifHolder, 8, nil, EN.HorizontalAlignment.Right, EN.VerticalAlignment.Bottom)
end

function Library:Notify(o)
	if type(o) == "string" then o = { Content = o } end
	o = o or {}
	if not NotifHolder or (not self.NotificationsEnabled and not o.Force) then return end
	local T = self.Theme
	local dur = o.Duration or 4
	local kind = o.Type or "Info"
	local col = (kind == "Success" and C(80, 220, 140)) or (kind == "Warning" and C(255, 190, 70)) or (kind == "Error" and C(255, 85, 95)) or T.Accent

	local Holder = New("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AUTO_Y, BackgroundTransparency = 1, Parent = NotifHolder })
	local Card = New("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AUTO_Y, Position = UDim2.new(1.15, 0, 0, 0), BackgroundColor3 = T.Surface, ZIndex = 91, Parent = Holder })
	Corner(Card, 10)
	New("UIStroke", { Color = T.Outline, Thickness = 1, ApplyStrokeMode = EN.ApplyStrokeMode.Border, Parent = Card })
	local Inner = New("Frame", { Size = UDim2.new(1, -24, 0, 0), Position = UDim2.fromOffset(18, 0), AutomaticSize = AUTO_Y, BackgroundTransparency = 1, ZIndex = 92, Parent = Card })
	Pad(Inner, 0, 11, 0, 10)
	List(Inner, 3)
	New("TextLabel", { Size = UDim2.new(1, 0, 0, 16), Text = o.Title or "Nova UI", Font = FONT_B, TextSize = 13, TextColor3 = T.Text, LayoutOrder = 1, ZIndex = 92, Parent = Inner })
	if o.Content and o.Content ~= "" then
		New("TextLabel", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AUTO_Y, Text = o.Content, TextWrapped = true, TextSize = 12, TextColor3 = T.SubText, LayoutOrder = 2, ZIndex = 92, Parent = Inner })
	end
	local Track = New("Frame", { Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = T.Outline, LayoutOrder = 3, ZIndex = 92, Parent = Inner })
	Corner(Track, 1)
	local Fill = New("Frame", { Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = col, ZIndex = 93, Parent = Track })
	Corner(Fill, 1)
	local Bar = New("Frame", { Size = UDim2.new(0, 3, 1, -20), Position = UDim2.fromOffset(9, 10), BackgroundColor3 = col, ZIndex = 92, Parent = Card })
	Corner(Bar, 2)

	local closed = false
	local function close()
		if closed then return end
		closed = true
		Tween(Card, { Position = UDim2.new(1.15, 0, 0, 0) }, 0.3)
		task.delay(0.32, function() Holder:Destroy() end)
	end
	local Btn = New("TextButton", { Size = UDim2.fromScale(1, 1), ZIndex = 95, Parent = Card })
	Btn.MouseButton1Click:Connect(close)
	Tween(Card, { Position = UDim2.new(0, 0, 0, 0) }, 0.4, EN.EasingStyle.Back)
	Tween(Fill, { Size = UDim2.new(0, 0, 1, 0) }, dur, EN.EasingStyle.Linear)
	task.delay(dur, close)
end

--// Watermark --------------------------------------------------------------
local WM, WMLabel, fpsValue = nil, nil, 60
local function UpdateWatermark()
	if not WM or not WM.Visible then return end
	local T, I = Library.Theme, Library.WatermarkInfo
	local sep = '<font color="#' .. T.SubText:ToHex() .. '">  |  </font>'
	local parts = { '<font color="#' .. T.Accent:ToHex() .. '"><b>' .. Library.WatermarkText .. "</b></font>" }
	if I.User then table.insert(parts, LocalPlayer.DisplayName) end
	if I.Fps then table.insert(parts, tostring(fpsValue) .. " fps") end
	if I.Ping then
		local ok, ping = pcall(function() return math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue() + 0.5) end)
		table.insert(parts, (ok and ping or 0) .. " ms")
	end
	if I.Time then table.insert(parts, os.date("%H:%M:%S")) end
	WMLabel.Text = table.concat(parts, sep)
end

local function BuildWatermark()
	WM = New("Frame", { Name = "Watermark", Position = UDim2.fromOffset(16, 16), Size = UDim2.fromOffset(0, 28), AutomaticSize = AUTO_X, ZIndex = 50, Visible = Library.WatermarkVisible, Parent = Library.Gui })
	Bind(WM, { BackgroundColor3 = "Background" })
	WM.BackgroundTransparency = 0.05
	Corner(WM, 8) Stroke(WM, "Outline", 1, 0.2)
	local Line = New("Frame", { Size = UDim2.new(1, -16, 0, 2), Position = UDim2.fromOffset(8, 0), BackgroundColor3 = WHITE, ZIndex = 52, Parent = WM })
	Corner(Line, 1) AccentGradient(Line)
	WMLabel = Lbl({ Size = UDim2.fromOffset(0, 28), AutomaticSize = AUTO_X, RichText = true, TextSize = 12, ZIndex = 51, Parent = WM })
	Pad(WMLabel, 11, 0, 11, 0)
	MakeDraggable(WM, WM, false)
	UpdateWatermark()
end

function Library:SetWatermark(text) self.WatermarkText = text UpdateWatermark() end
function Library:SetWatermarkVisible(v)
	self.WatermarkVisible = v and true or false
	if WM then WM.Visible = self.WatermarkVisible UpdateWatermark() end
end

--// Keybind list -----------------------------------------------------------
local KBL, KBLBody
local function BuildKeybindList()
	KBL = New("Frame", { Name = "KeybindList", Position = UDim2.new(0, 16, 0.4, 0), Size = UDim2.fromOffset(190, 0), AutomaticSize = AUTO_Y, ZIndex = 50, Visible = Library.KeybindListVisible, Parent = Library.Gui })
	Bind(KBL, { BackgroundColor3 = "Background" })
	KBL.BackgroundTransparency = 0.05
	Corner(KBL, 8) Stroke(KBL, "Outline", 1, 0.2)
	List(KBL, 0)
	local Head = New("Frame", { Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1, LayoutOrder = 1, ZIndex = 51, Parent = KBL })
	Lbl({ Size = UDim2.new(1, -20, 1, 0), Position = UDim2.fromOffset(11, 0), Text = "Keybinds", Font = FONT_B, TextSize = 12, ZIndex = 52, Parent = Head })
	local Line = New("Frame", { Size = UDim2.new(1, -16, 0, 2), Position = UDim2.fromOffset(8, 0), BackgroundColor3 = WHITE, ZIndex = 52, Parent = Head })
	Corner(Line, 1) AccentGradient(Line)
	KBLBody = New("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AUTO_Y, BackgroundTransparency = 1, LayoutOrder = 2, ZIndex = 51, Parent = KBL })
	List(KBLBody, 0) Pad(KBLBody, 11, 0, 11, 7)
	MakeDraggable(Head, KBL, false)
end

local function KeybindActive(K)
	if K.Parent then return K.Parent.Value end
	if K.Mode == "Always" then return true end
	return K.State
end

function Library:UpdateKeybindList()
	if not KBLBody or not KBL.Visible then return end
	for _, c in ipairs(KBLBody:GetChildren()) do
		if c:IsA("Frame") then c:Destroy() end
	end
	local T, n = self.Theme, 0
	for _, K in ipairs(self.Keybinds) do
		if K.ShowInList and K.Key ~= "None" and K.Mode ~= "Press" then
			local active = KeybindActive(K)
			if active or not self.KeybindListOnlyActive then
				n = n + 1
				local Row = New("Frame", { Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, LayoutOrder = n, ZIndex = 52, Parent = KBLBody })
				New("TextLabel", { Size = UDim2.new(0.55, 0, 1, 0), Text = K.Name, TextSize = 12, TextColor3 = active and T.Accent or T.SubText, ZIndex = 52, Parent = Row })
				New("TextLabel", { Size = UDim2.new(0.45, 0, 1, 0), Position = UDim2.fromScale(0.55, 0), Text = "[" .. KeyDisplay(K.Key) .. "] " .. K.Mode, TextSize = 11, TextXAlignment = EN.TextXAlignment.Right, TextColor3 = T.SubText, ZIndex = 52, Parent = Row })
			end
		end
	end
end

function Library:SetKeybindListVisible(v)
	self.KeybindListVisible = v and true or false
	if KBL then KBL.Visible = self.KeybindListVisible self:UpdateKeybindList() end
end

--// Argument parsing -------------------------------------------------------
local ArgOrder = {
	Toggle = { "Name", "Description", "Tooltip", "Default", "Callback" },
	Slider = { "Name", "Description", "Tooltip", "Min", "Max", "Default", "Callback" },
	Dropdown = { "Name", "Description", "Tooltip", "Options", "Default", "Callback" },
	Button = { "Name", "Description", "Tooltip", "Callback" },
	Textbox = { "Name", "Description", "Tooltip", "Default", "Callback" },
	Keybind = { "Name", "Description", "Tooltip", "Default", "Callback" },
	ColorPicker = { "Name", "Description", "Tooltip", "Default", "Callback" },
	Label = { "Text" }, Paragraph = { "Name", "Description" }, Divider = { "Text" }, Spacer = { "Height" },
}
local ElementNames = { "Toggle", "Slider", "Dropdown", "Button", "Textbox", "Keybind", "ColorPicker", "Label", "Paragraph", "Divider", "Spacer" }

local function ParseArgs(kind, ...)
	local first = ...
	if type(first) == "table" then return first end
	local args, o, order = table.pack(...), {}, ArgOrder[kind]
	for i = 1, args.n do
		local v = args[i]
		if type(v) == "function" then o.Callback = v
		elseif order[i] then o[order[i]] = v end
	end
	return o
end

--// Elements ---------------------------------------------------------------
local Elements = {}

local function ApplyVis(it) it.Card.Visible = it.UserVisible and it.SearchVisible end

local function AddItem(S, card, name)
	local it = { Card = card, Name = (name or ""):lower(), UserVisible = true, SearchVisible = true }
	table.insert(S.Items, it)
	return it
end

local function Register(T, o)
	local flag = o.Flag or o.Name or (T.Type .. tostring(os.clock()))
	if Library.Options[flag] then
		local n = 2
		while Library.Options[flag .. n] do n = n + 1 end
		flag = flag .. n
	end
	T.Flag = flag
	T.IgnoreConfig = o.IgnoreConfig == true
	Library.Options[flag] = T
	return flag
end

local function Common(T, S, R, item)
	function T:SetVisible(v) item.UserVisible = v and true or false ApplyVis(item) end
	function T:SetName(t) R.Title.Text = t item.Name = tostring(t):lower() end
	function T:OnChanged(fn) table.insert(self.Callbacks, fn) return self end
	function T:Destroy()
		Library.Options[self.Flag] = nil
		Library.Flags[self.Flag] = nil
		if self.Type == "Keybind" then
			for i, k in ipairs(Library.Keybinds) do if k == self then table.remove(Library.Keybinds, i) break end end
		end
		for i, it in ipairs(S.Items) do if it == item then table.remove(S.Items, i) break end end
		R.Card:Destroy()
		Library:UpdateKeybindList()
	end
end

local function BuildRow(S, o)
	local R = { CardKey = "Element" }
	S.Order = S.Order + 1
	local Card = New("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AUTO_Y, LayoutOrder = S.Order, Parent = S.Content })
	Hook(function() Card.BackgroundColor3 = Library.Theme[R.CardKey] end)
	Corner(Card, 8) Stroke(Card, "Outline", 1, 0.55)
	List(Card, 0)
	local Head = New("Frame", { Size = UDim2.new(1, 0, 0, 36), AutomaticSize = AUTO_Y, BackgroundTransparency = 1, LayoutOrder = 1, Parent = Card })
	Pad(Head, 10, 9, 10, 9)
	local Left = New("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AUTO_Y, BackgroundTransparency = 1, Parent = Head })
	List(Left, 2)
	local Title = Lbl({ Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AUTO_Y, Text = o.Name or "", TextWrapped = true, LayoutOrder = 1, Parent = Left })
	if o.Description and o.Description ~= "" then
		Lbl({ Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AUTO_Y, Text = o.Description, TextWrapped = true, TextSize = 11, LayoutOrder = 2, Parent = Left }, "SubText")
	end
	local Right = New("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(0, 22), AutomaticSize = AUTO_X, BackgroundTransparency = 1, ZIndex = 2, Parent = Head })
	List(Right, 6, EN.FillDirection.Horizontal, EN.HorizontalAlignment.Right, EN.VerticalAlignment.Center)
	local Extra = New("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AUTO_Y, BackgroundTransparency = 1, LayoutOrder = 2, Parent = Card })
	List(Extra, 0)

	local function Fit()
		local w = Right.AbsoluteSize.X / Library.Scale
		Left.Size = UDim2.new(1, -(w + (w > 0 and 10 or 0)), 0, 0)
	end
	Connect(Right:GetPropertyChangedSignal("AbsoluteSize"), Fit)

	function R.Hover(on)
		local base = Library.Theme[R.CardKey]
		local hov = (R.CardKey == "Element") and Library.Theme.ElementHover or base:Lerp(WHITE, 0.12)
		Tween(Card, { BackgroundColor3 = on and hov or base }, 0.15)
	end
	Connect(Card.MouseEnter, function() R.Hover(true) end)
	Connect(Card.MouseLeave, function() R.Hover(false) end)

	function R.Click()
		if R._click then return R._click end
		R._click = New("TextButton", { Size = UDim2.new(1, 20, 1, 18), Position = UDim2.fromOffset(-10, -9), ZIndex = 1, Parent = Head })
		return R._click
	end

	R.Card, R.Head, R.Left, R.Title, R.Right, R.Extra = Card, Head, Left, Title, Right, Extra
	Library:AttachTooltip(Card, o.Tooltip)
	R.Item = AddItem(S, Card, o.Name)
	return R
end

local function InitialFire(T, value)
	task.defer(function() Fire(T.Callbacks, value) end)
end

--// Keybind (standalone + addon) ------------------------------------------
local ModeCycle = { Toggle = "Hold", Hold = "Always", Always = "Toggle" }

local function ApplyKeybindState(K, state)
	if K.Parent then
		K.Parent:Set(state)
	else
		K.State = state
		Fire(K.Callbacks, state)
		Library:UpdateKeybindList()
	end
end

local function FireKeybind(K, pressed)
	local m = K.Mode
	if m == "Press" then
		if pressed then Fire(K.Callbacks, true) end
	elseif m == "Toggle" then
		if pressed then ApplyKeybindState(K, not KeybindActive(K)) end
	elseif m == "Hold" then
		ApplyKeybindState(K, pressed)
	end
end

local function MakeKeybind(o, Right, R, parent)
	local K = {
		Type = "Keybind", Key = ToKeyName(o.Default), Mode = o.Mode or "Toggle", State = false, Parent = parent,
		Name = o.Name or "Keybind", ShowInList = o.ShowInList ~= false, Callbacks = {}, KeyCallbacks = {}, Row = R,
	}
	if o.Callback then table.insert(K.Callbacks, o.Callback) end
	Register(K, o)

	local Btn = New("TextButton", { AutomaticSize = AUTO_X, Size = UDim2.fromOffset(0, 22), LayoutOrder = o.Order or 1, TextSize = 11, Font = FONT_B, BackgroundTransparency = 0, Parent = Right })
	Bind(Btn, { BackgroundColor3 = "Background", TextColor3 = "SubText" })
	Corner(Btn, 6) Stroke(Btn, "Outline", 1, 0.3) Pad(Btn, 9, 0, 9, 0)
	New("UISizeConstraint", { MinSize = Vector2.new(36, 22), Parent = Btn })

	local function refresh()
		Btn.Text = (Library.ListeningKeybind == K) and "..." or KeyDisplay(K.Key)
		Library.Flags[K.Flag] = { Key = K.Key, Mode = K.Mode }
	end

	function K:SetKey(key, silent)
		self.Key = ToKeyName(key)
		refresh()
		if not silent then Fire(self.KeyCallbacks, self.Key) end
		Library:UpdateKeybindList()
	end
	function K:SetMode(m)
		if m == "Toggle" or m == "Hold" or m == "Always" or m == "Press" then self.Mode = m refresh() Library:UpdateKeybindList() end
	end
	function K:GetState() return KeybindActive(self) end
	function K:OnChanged(fn) table.insert(self.Callbacks, fn) return self end
	function K:OnKeyChanged(fn) table.insert(self.KeyCallbacks, fn) return self end
	function K:Serialize() return { Key = self.Key, Mode = self.Mode } end
	function K:Deserialize(v)
		if type(v) == "table" then self:SetMode(v.Mode) self:SetKey(v.Key) end
	end
	function K:Destroy()
		for i, k in ipairs(Library.Keybinds) do if k == self then table.remove(Library.Keybinds, i) break end end
		Library.Options[self.Flag] = nil
		Btn:Destroy()
	end

	Connect(Btn.MouseButton1Click, function()
		Library.ListeningKeybind = K
		refresh()
	end)
	Connect(Btn.MouseButton2Click, function()
		if K.Mode == "Press" then return end
		K:SetMode(ModeCycle[K.Mode] or "Toggle")
		Library:Notify({ Title = "Keybind", Content = K.Name .. " - Modus: " .. K.Mode, Duration = 1.6 })
	end)
	Library:AttachTooltip(Btn, "Klick: Taste setzen   |   Rechtsklick: Modus wechseln")
	table.insert(Library.Keybinds, K)
	refresh()
	return K
end

Connect(UIS.InputBegan, function(input, gpe)
	if Library.Unloaded then return end
	local L = Library.ListeningKeybind
	if L then
		local t = input.UserInputType
		if t == EN.UserInputType.Keyboard then
			Library.ListeningKeybind = nil
			if input.KeyCode == EN.KeyCode.Escape or input.KeyCode == EN.KeyCode.Backspace then L:SetKey("None") else L:SetKey(input.KeyCode.Name) end
		elseif t == EN.UserInputType.MouseButton1 or t == EN.UserInputType.MouseButton2 or t == EN.UserInputType.MouseButton3 then
			Library.ListeningKeybind = nil
			L:SetKey(t.Name)
		end
		return
	end
	if gpe then return end
	if MatchInput(input, Library.ToggleKey) then Library:Toggle() end
	for _, K in ipairs(Library.Keybinds) do
		if MatchInput(input, K.Key) then FireKeybind(K, true) end
	end
end)
Connect(UIS.InputEnded, function(input)
	if Library.Unloaded then return end
	for _, K in ipairs(Library.Keybinds) do
		if K.Mode == "Hold" and MatchInput(input, K.Key) then FireKeybind(K, false) end
	end
end)

--// Color picker (standalone + addon) -------------------------------------
local HueSeq = ColorSequence.new({
	ColorSequenceKeypoint.new(0, C(255, 0, 0)), ColorSequenceKeypoint.new(0.167, C(255, 255, 0)), ColorSequenceKeypoint.new(0.333, C(0, 255, 0)),
	ColorSequenceKeypoint.new(0.5, C(0, 255, 255)), ColorSequenceKeypoint.new(0.667, C(0, 0, 255)), ColorSequenceKeypoint.new(0.833, C(255, 0, 255)),
	ColorSequenceKeypoint.new(1, C(255, 0, 0)),
})

local function MakeColorPicker(o, Right, R)
	local col = o.Default or WHITE
	if type(col) == "string" then
		local ok, c = pcall(Color3.fromHex, col)
		col = ok and c or WHITE
	end
	local C_ = { Type = "ColorPicker", Callbacks = {}, Value = col, Row = R, Open = false }
	if o.Callback then table.insert(C_.Callbacks, o.Callback) end
	Register(C_, o)
	local h, s, v = col:ToHSV()

	local Swatch = New("TextButton", { Size = UDim2.fromOffset(30, 22), LayoutOrder = o.Order or 2, BackgroundTransparency = 0, BackgroundColor3 = col, Parent = Right })
	Corner(Swatch, 6) Stroke(Swatch, "Outline", 1, 0.2)

	local Panel = New("Frame", { Size = UDim2.new(1, 0, 0, 0), ClipsDescendants = true, BackgroundTransparency = 1, Parent = R.Extra })
	local Sep = New("Frame", { Size = UDim2.new(1, -20, 0, 1), Position = UDim2.fromOffset(10, 0), Parent = Panel })
	Bind(Sep, { BackgroundColor3 = "Outline" })

	local SV = New("Frame", { Position = UDim2.fromOffset(10, 9), Size = UDim2.new(1, -44, 0, 110), BackgroundColor3 = Color3.fromHSV(h, 1, 1), Parent = Panel })
	Corner(SV, 6)
	local White = New("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, Parent = SV })
	Corner(White, 6)
	New("UIGradient", { Transparency = NumberSequence.new(0, 1), Parent = White })
	local Black = New("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), Parent = SV })
	Corner(Black, 6)
	New("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(1, 0), Parent = Black })
	local Cursor = New("Frame", { Size = UDim2.fromOffset(10, 10), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = WHITE, ZIndex = 3, Parent = SV })
	Corner(Cursor, 5) New("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 1.5, Parent = Cursor })

	local Hue = New("Frame", { Position = UDim2.new(1, -28, 0, 9), Size = UDim2.fromOffset(18, 110), BackgroundColor3 = WHITE, Parent = Panel })
	Corner(Hue, 6)
	New("UIGradient", { Rotation = 90, Color = HueSeq, Parent = Hue })
	local HueMark = New("Frame", { Size = UDim2.new(1, 4, 0, 4), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, h), BackgroundColor3 = WHITE, ZIndex = 3, Parent = Hue })
	Corner(HueMark, 2) New("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 1.2, Parent = HueMark })

	local Hex = New("TextBox", { Position = UDim2.fromOffset(10, 127), Size = UDim2.new(1, -20, 0, 24), Text = "", PlaceholderText = "#RRGGBB", TextSize = 12, ClearTextOnFocus = false, BackgroundTransparency = 0, Parent = Panel })
	Bind(Hex, { BackgroundColor3 = "Background", TextColor3 = "Text" })
	Corner(Hex, 6) Stroke(Hex, "Outline", 1, 0.3) Pad(Hex, 8, 0, 8, 0)

	local function apply(silent)
		local c = Color3.fromHSV(h, s, v)
		C_.Value = c
		Swatch.BackgroundColor3 = c
		SV.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
		Cursor.Position = UDim2.fromScale(s, 1 - v)
		HueMark.Position = UDim2.fromScale(0.5, h)
		Hex.Text = "#" .. c:ToHex()
		Library.Flags[C_.Flag] = c
		if not silent then Fire(C_.Callbacks, c) end
	end
	apply(true)

	local function overSV()
		local m = UIS:GetMouseLocation()
		s = Clamp((m.X - SV.AbsolutePosition.X) / SV.AbsoluteSize.X, 0, 1)
		v = 1 - Clamp((m.Y - SV.AbsolutePosition.Y) / SV.AbsoluteSize.Y, 0, 1)
		apply()
	end
	local function overHue()
		h = Clamp((UIS:GetMouseLocation().Y - Hue.AbsolutePosition.Y) / Hue.AbsoluteSize.Y, 0, 0.999)
		apply()
	end
	local function press(frame, fn)
		Connect(frame.InputBegan, function(i)
			if i.UserInputType == EN.UserInputType.MouseButton1 or i.UserInputType == EN.UserInputType.Touch then StartDrag(fn) end
		end)
	end
	press(SV, overSV) press(Hue, overHue)

	Connect(Hex.FocusLost, function()
		local ok, c = pcall(Color3.fromHex, Hex.Text)
		if ok and c then h, s, v = c:ToHSV() end
		apply()
	end)

	function C_:Set(c, silent)
		if typeof(c) ~= "Color3" then return end
		h, s, v = c:ToHSV()
		apply(silent)
	end
	function C_:Toggle(b)
		if b == nil then b = not self.Open end
		self.Open = b
		Tween(Panel, { Size = UDim2.new(1, 0, 0, b and 158 or 0) }, 0.22)
	end
	function C_:OnChanged(fn) table.insert(self.Callbacks, fn) return self end
	function C_:Serialize() return self.Value:ToHex() end
	function C_:Deserialize(x)
		local ok, c = pcall(Color3.fromHex, x)
		if ok then self:Set(c) end
	end
	Connect(Swatch.MouseButton1Click, function() C_:Toggle() end)
	return C_
end

--// Toggle -----------------------------------------------------------------
Elements.Toggle = function(S, o)
	local R = BuildRow(S, o)
	local T = { Type = "Toggle", Value = o.Default == true, Callbacks = {}, Row = R }
	if o.Callback then table.insert(T.Callbacks, o.Callback) end
	Register(T, o)
	local Switch = New("Frame", { Size = UDim2.fromOffset(38, 20), LayoutOrder = 100, Parent = R.Right })
	Corner(Switch, 10)
	local Knob = New("Frame", { Size = UDim2.fromOffset(14, 14), Position = UDim2.fromOffset(3, 3), BackgroundColor3 = WHITE, Parent = Switch })
	Corner(Knob, 7)

	local function render(anim)
		local on, th = T.Value, Library.Theme
		local t = anim and 0.18 or 0
		Tween(Switch, { BackgroundColor3 = on and th.Accent or th.Outline }, t)
		Tween(Knob, { Position = on and UDim2.fromOffset(21, 3) or UDim2.fromOffset(3, 3), BackgroundColor3 = on and WHITE or th.SubText }, t)
	end
	Hook(function() render(false) end)
	Library.Flags[T.Flag] = T.Value

	function T:Set(val, silent)
		val = val and true or false
		if self.Value == val then return end
		self.Value = val
		Library.Flags[self.Flag] = val
		render(true)
		Library:UpdateKeybindList()
		if not silent then Fire(self.Callbacks, val) end
	end
	function T:Get() return self.Value end
	function T:Serialize() return self.Value end
	function T:Deserialize(x) self:Set(x == true) end
	function T:AddKeybind(ko)
		ko = ko or {}
		ko.Flag = ko.Flag or (self.Flag .. "_Keybind")
		ko.Name = ko.Name or o.Name
		ko.Order = ko.Order or 1
		self.Keybind = MakeKeybind(ko, R.Right, R, self)
		return self.Keybind
	end
	function T:AddColorPicker(co)
		co = co or {}
		co.Flag = co.Flag or (self.Flag .. "_Color")
		co.Order = co.Order or 2
		self.ColorPicker = MakeColorPicker(co, R.Right, R)
		return self.ColorPicker
	end
	Common(T, S, R, R.Item)
	Connect(R.Click().MouseButton1Click, function() T:Set(not T.Value) end)
	if T.Value and not o.NoInitCallback then InitialFire(T, T.Value) end
	return T
end

--// Slider -----------------------------------------------------------------
Elements.Slider = function(S, o)
	local R = BuildRow(S, o)
	local min, max, inc = o.Min or 0, o.Max or 100, o.Increment or o.Step or 1
	local dec = #((tostring(inc):match("%.(%d+)")) or "")
	local T = { Type = "Slider", Callbacks = {}, Min = min, Max = max, Row = R }
	if o.Callback then table.insert(T.Callbacks, o.Callback) end
	Register(T, o)

	local function fmt(x) return (o.Prefix or "") .. string.format("%." .. dec .. "f", x) .. (o.Suffix or "") end
	local Box = New("TextBox", { Size = UDim2.fromOffset(64, 22), TextSize = 12, Font = FONT_B, ClearTextOnFocus = false, TextXAlignment = EN.TextXAlignment.Center, BackgroundTransparency = 0, LayoutOrder = 1, Parent = R.Right })
	Bind(Box, { BackgroundColor3 = "Background", TextColor3 = "Text" })
	Corner(Box, 6) Stroke(Box, "Outline", 1, 0.3)

	local Holder = New("Frame", { Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, Parent = R.Extra })
	local Track = New("Frame", { Position = UDim2.fromOffset(10, 2), Size = UDim2.new(1, -20, 0, 6), Parent = Holder })
	Bind(Track, { BackgroundColor3 = "Outline" })
	Corner(Track, 3)
	local Fill = New("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = WHITE, Parent = Track })
	Corner(Fill, 3) AccentGradient(Fill)
	local Knob = New("Frame", { Size = UDim2.fromOffset(12, 12), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(1, 0.5), BackgroundColor3 = WHITE, ZIndex = 2, Parent = Fill })
	Corner(Knob, 6)
	local ks = New("UIStroke", { Thickness = 2, Parent = Knob })
	Hook(function() ks.Color = Library.Theme.Accent end)
	local Hit = New("TextButton", { Position = UDim2.fromOffset(0, -6), Size = UDim2.new(1, 0, 1, 12), ZIndex = 3, Parent = Holder })

	local function setValue(x, silent, anim)
		x = Clamp(x, min, max)
		x = math.floor((x - min) / inc + 0.5) * inc + min
		x = Clamp(tonumber(string.format("%." .. math.max(dec, 0) .. "f", x)), min, max)
		T.Value = x
		Library.Flags[T.Flag] = x
		local a = (max > min) and (x - min) / (max - min) or 0
		Tween(Fill, { Size = UDim2.new(a, 0, 1, 0) }, anim and 0.08 or 0)
		Box.Text = fmt(x)
		if not silent then Fire(T.Callbacks, x) end
	end
	function T:Set(x, silent) if tonumber(x) then setValue(tonumber(x), silent, true) end end
	function T:Get() return self.Value end
	function T:Serialize() return self.Value end
	function T:Deserialize(x) self:Set(x) end
	setValue(o.Default or min, true, false)

	Connect(Hit.InputBegan, function(i)
		if i.UserInputType == EN.UserInputType.MouseButton1 or i.UserInputType == EN.UserInputType.Touch then
			Tween(Knob, { Size = UDim2.fromOffset(15, 15) }, 0.12)
			StartDrag(function()
				local a = Clamp((UIS:GetMouseLocation().X - Track.AbsolutePosition.X) / Track.AbsoluteSize.X, 0, 1)
				setValue(min + (max - min) * a, false, true)
			end, function() Tween(Knob, { Size = UDim2.fromOffset(12, 12) }, 0.12) end)
		end
	end)
	Connect(Box.FocusLost, function()
		local n = tonumber(Box.Text:match("-?%d+%.?%d*"))
		if n then setValue(n, false, true) else Box.Text = fmt(T.Value) end
	end)
	Common(T, S, R, R.Item)
	if not o.NoInitCallback then InitialFire(T, T.Value) end
	return T
end

--// Dropdown ---------------------------------------------------------------
Elements.Dropdown = function(S, o)
	local R = BuildRow(S, o)
	local multi = o.Multi == true
	local T = { Type = "Dropdown", Options = o.Options or o.Values or {}, Multi = multi, Callbacks = {}, Open = false, Row = R }
	T.Value = multi and {} or nil
	if o.Callback then table.insert(T.Callbacks, o.Callback) end
	Register(T, o)
	local searchable = o.Search == true or #T.Options > 8
	local maxVis = o.MaxVisible or 6

	local ValLbl = Lbl({ Size = UDim2.fromOffset(110, 22), TextXAlignment = EN.TextXAlignment.Right, TextTruncate = EN.TextTruncate.AtEnd, TextSize = 12, LayoutOrder = 1, Parent = R.Right }, "SubText")
	local Arrow = Lbl({ Size = UDim2.fromOffset(14, 22), Text = "▾", TextSize = 14, TextXAlignment = EN.TextXAlignment.Center, LayoutOrder = 2, Parent = R.Right }, "SubText")
	Arrow.AnchorPoint = Vector2.new(0.5, 0.5)

	local Holder = New("Frame", { Size = UDim2.new(1, 0, 0, 0), ClipsDescendants = true, BackgroundTransparency = 1, Parent = R.Extra })
	local Sep = New("Frame", { Size = UDim2.new(1, -20, 0, 1), Position = UDim2.fromOffset(10, 0), Parent = Holder })
	Bind(Sep, { BackgroundColor3 = "Outline" })
	local Search
	if searchable then
		Search = New("TextBox", { Position = UDim2.fromOffset(10, 8), Size = UDim2.new(1, -20, 0, 24), PlaceholderText = "Suchen...", Text = "", TextSize = 12, ClearTextOnFocus = false, BackgroundTransparency = 0, Parent = Holder })
		Bind(Search, { BackgroundColor3 = "Background", TextColor3 = "Text" })
		Corner(Search, 6) Stroke(Search, "Outline", 1, 0.3) Pad(Search, 8, 0, 8, 0)
	end
	local top = searchable and 38 or 6
	local Scroll = New("ScrollingFrame", { Position = UDim2.fromOffset(6, top), Size = UDim2.new(1, -12, 1, -(top + 6)), ScrollBarThickness = 2, CanvasSize = UDim2.new(), AutomaticCanvasSize = AUTO_Y, BorderSizePixel = 0, Parent = Holder })
	Hook(function() Scroll.ScrollBarImageColor3 = Library.Theme.Accent end)
	List(Scroll, 2)

	local function selected(name)
		if multi then return T.Value[name] == true end
		return T.Value == name
	end
	local function display()
		if multi then
			local t = {}
			for _, n in ipairs(T.Options) do if T.Value[n] then table.insert(t, tostring(n)) end end
			return #t > 0 and table.concat(t, ", ") or "Keine"
		end
		return T.Value ~= nil and tostring(T.Value) or "—"
	end
	local function height(rows) return top + 6 + (rows > 0 and rows * 28 or 28) end
	local lastRows = 0

	local function render()
		for _, c in ipairs(Scroll:GetChildren()) do if c:IsA("TextButton") or c:IsA("TextLabel") then c:Destroy() end end
		local q = Search and Search.Text:lower() or ""
		local n = 0
		local th = Library.Theme
		for i, name in ipairs(T.Options) do
			if q == "" or tostring(name):lower():find(q, 1, true) then
				n = n + 1
				local sel = selected(name)
				local B = New("TextButton", { Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1, BackgroundColor3 = th.ElementHover, LayoutOrder = i, Parent = Scroll })
				Corner(B, 6)
				New("TextLabel", { Size = UDim2.new(1, -34, 1, 0), Position = UDim2.fromOffset(10, 0), Text = tostring(name), TextSize = 12, Font = sel and FONT_B or FONT, TextColor3 = sel and th.Accent or th.Text, TextTruncate = EN.TextTruncate.AtEnd, Parent = B })
				if sel then
					local d = New("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(multi and 8 or 6, multi and 8 or 6), BackgroundColor3 = th.Accent, Parent = B })
					Corner(d, multi and 2 or 3)
				end
				B.MouseEnter:Connect(function() Tween(B, { BackgroundTransparency = 0 }, 0.1) end)
				B.MouseLeave:Connect(function() Tween(B, { BackgroundTransparency = 1 }, 0.1) end)
				B.MouseButton1Click:Connect(function()
					if multi then
						local nv = {}
						for k, v in pairs(T.Value) do nv[k] = v end
						nv[name] = (not nv[name]) or nil
						T:Set(nv)
					else
						T:Set(name)
						T:Toggle(false)
					end
				end)
			end
		end
		if n == 0 then
			New("TextLabel", { Size = UDim2.new(1, 0, 0, 26), Text = "Keine Treffer", TextSize = 12, TextColor3 = th.SubText, TextXAlignment = EN.TextXAlignment.Center, Parent = Scroll })
		end
		lastRows = math.min(n, maxVis)
		if T.Open then Tween(Holder, { Size = UDim2.new(1, 0, 0, height(lastRows)) }, 0.15) end
	end

	function T:Toggle(b)
		if b == nil then b = not self.Open end
		self.Open = b
		if b then render() end
		Tween(Holder, { Size = UDim2.new(1, 0, 0, b and height(lastRows) or 0) }, 0.22)
		Tween(Arrow, { Rotation = b and 180 or 0 }, 0.22)
	end
	function T:Set(val, silent)
		if multi then
			local nv = {}
			if type(val) == "table" then
				for k, v in pairs(val) do
					if type(k) == "number" then nv[v] = true elseif v then nv[k] = true end
				end
			end
			for k in pairs(nv) do if not table.find(self.Options, k) then nv[k] = nil end end
			self.Value = nv
		else
			if type(val) == "number" and self.Options[val] ~= nil and not table.find(self.Options, val) then val = self.Options[val] end
			if val ~= nil and not table.find(self.Options, val) then val = nil end
			self.Value = val
		end
		Library.Flags[self.Flag] = self.Value
		ValLbl.Text = display()
		render()
		if not silent then Fire(self.Callbacks, self.Value) end
	end
	function T:Get() return self.Value end
	function T:Refresh(opts, keep)
		self.Options = opts or {}
		if keep then self:Set(self.Value, true) else self:Set(multi and {} or nil, true) end
	end
	function T:AddOption(name) table.insert(self.Options, name) render() end
	function T:Serialize()
		if multi then
			local t = {}
			for _, n in ipairs(self.Options) do if self.Value[n] then table.insert(t, n) end end
			return t
		end
		return self.Value
	end
	function T:Deserialize(x) self:Set(x) end

	Common(T, S, R, R.Item)
	if Search then Connect(Search:GetPropertyChangedSignal("Text"), render) end
	Connect(R.Click().MouseButton1Click, function() T:Toggle() end)
	Hook(render)
	if o.Default ~= nil then T:Set(o.Default, true) else ValLbl.Text = display() end
	if (multi and next(T.Value) ~= nil) or (not multi and T.Value ~= nil) then
		if not o.NoInitCallback then InitialFire(T, T.Value) end
	end
	return T
end

--// Button -----------------------------------------------------------------
Elements.Button = function(S, o)
	local R = BuildRow(S, o)
	local T = { Type = "Button", Callbacks = {}, Row = R }
	if o.Callback then table.insert(T.Callbacks, o.Callback) end
	local Icon = Lbl({ Size = UDim2.fromOffset(16, 22), Text = "›", TextSize = 22, Font = FONT_B, TextXAlignment = EN.TextXAlignment.Center, LayoutOrder = 1, Parent = R.Right }, "Accent")
	if o.Style == "Filled" then
		R.CardKey = "Accent"
		Hook(function() R.Card.BackgroundColor3 = Library.Theme.Accent end)
		R.Title.TextXAlignment = EN.TextXAlignment.Center
		R.Title.Font = FONT_B
		R.Title.TextColor3 = WHITE
		Hook(function() R.Title.TextColor3 = WHITE end)
		R.Right.Visible = false
	end
	local armed = false
	local function fireClick()
		if R.CardKey == "Element" then
			Tween(R.Card, { BackgroundColor3 = Library.Theme.Accent }, 0.08)
			task.delay(0.1, function() R.Hover(true) end)
		end
		Fire(T.Callbacks)
	end
	Connect(R.Click().MouseButton1Click, function()
		if o.Confirm then
			if not armed then
				armed = true
				Icon.Text = "?"
				task.delay(2, function() armed = false Icon.Text = "›" end)
				return
			end
			armed = false
			Icon.Text = "›"
		end
		fireClick()
	end)
	function T:SetText(t) R.Title.Text = t end
	function T:OnClick(fn) table.insert(self.Callbacks, fn) return self end
	T.OnChanged = T.OnClick
	function T:Fire() fireClick() end
	function T:SetVisible(v) R.Item.UserVisible = v and true or false ApplyVis(R.Item) end
	function T:Destroy() R.Card:Destroy() end
	return T
end

--// Textbox ----------------------------------------------------------------
Elements.Textbox = function(S, o)
	local R = BuildRow(S, o)
	local T = { Type = "Textbox", Value = o.Default or "", Callbacks = {}, Row = R }
	if o.Callback then table.insert(T.Callbacks, o.Callback) end
	Register(T, o)
	local Holder = New("Frame", { Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1, Parent = R.Extra })
	local Box = New("TextBox", { Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -20, 0, 26), Text = T.Value, PlaceholderText = o.Placeholder or "Text eingeben...", TextSize = 12, ClearTextOnFocus = o.ClearOnFocus == true, TextXAlignment = EN.TextXAlignment.Left, BackgroundTransparency = 0, Parent = Holder })
	Bind(Box, { BackgroundColor3 = "Background", TextColor3 = "Text", PlaceholderColor3 = "SubText" })
	Corner(Box, 6)
	local st = Stroke(Box, "Outline", 1, 0.2)
	Pad(Box, 9, 0, 9, 0)
	Library.Flags[T.Flag] = T.Value

	local function clean(t)
		if o.Numeric then t = t:gsub("[^%d%.%-]", "") end
		if o.MaxLength then t = t:sub(1, o.MaxLength) end
		return t
	end
	function T:Set(t, silent)
		t = clean(tostring(t or ""))
		self.Value = t
		Box.Text = t
		Library.Flags[self.Flag] = t
		if not silent then Fire(self.Callbacks, t) end
	end
	function T:Get() return self.Value end
	function T:Serialize() return self.Value end
	function T:Deserialize(x) self:Set(x) end
	Connect(Box.Focused, function() Tween(st, { Color = Library.Theme.Accent }, 0.15) end)
	Connect(Box.FocusLost, function()
		Tween(st, { Color = Library.Theme.Outline }, 0.15)
		T:Set(Box.Text)
	end)
	if o.Live then
		Connect(Box:GetPropertyChangedSignal("Text"), function()
			local t = clean(Box.Text)
			if t ~= Box.Text then Box.Text = t return end
			T.Value = t
			Library.Flags[T.Flag] = t
			Fire(T.Callbacks, t)
		end)
	end
	Common(T, S, R, R.Item)
	return T
end

--// Keybind / ColorPicker standalone --------------------------------------
Elements.Keybind = function(S, o)
	local R = BuildRow(S, o)
	local K = MakeKeybind(o, R.Right, R, nil)
	Common(K, S, R, R.Item)
	return K
end

Elements.ColorPicker = function(S, o)
	local R = BuildRow(S, o)
	local C_ = MakeColorPicker(o, R.Right, R)
	Common(C_, S, R, R.Item)
	if not o.NoInitCallback then InitialFire(C_, C_.Value) end
	return C_
end

--// Label / Paragraph / Divider / Spacer ----------------------------------
Elements.Label = function(S, o)
	S.Order = S.Order + 1
	local L = Lbl({ Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AUTO_Y, Text = o.Text or "", TextWrapped = true, TextSize = 12, LayoutOrder = S.Order, Parent = S.Content }, "SubText")
	Pad(L, 3, 1, 3, 1)
	local it = AddItem(S, L, o.Text)
	local T = { Type = "Label" }
	function T:SetText(t) L.Text = t end
	function T:SetVisible(v) it.UserVisible = v and true or false ApplyVis(it) end
	function T:Destroy() L:Destroy() end
	return T
end

Elements.Paragraph = function(S, o)
	local R = BuildRow(S, { Name = o.Name or o.Title, Description = o.Description or o.Text, Tooltip = o.Tooltip })
	local T = { Type = "Paragraph" }
	function T:SetText(t) R.Title.Text = t end
	function T:SetVisible(v) R.Item.UserVisible = v and true or false ApplyVis(R.Item) end
	function T:Destroy() R.Card:Destroy() end
	return T
end

Elements.Divider = function(S, o)
	S.Order = S.Order + 1
	local D = New("Frame", { Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, LayoutOrder = S.Order, Parent = S.Content })
	local Line = New("Frame", { Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 0.5, 0), Parent = D })
	Bind(Line, { BackgroundColor3 = "Outline" })
	if o.Text and o.Text ~= "" then
		local L = Lbl({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(0, 16), AutomaticSize = AUTO_X, Text = o.Text, TextSize = 11, Font = FONT_B, BackgroundTransparency = 0, Parent = D }, "SubText")
		Bind(L, { BackgroundColor3 = "Surface" })
		Pad(L, 8, 0, 8, 0)
	end
	local it = AddItem(S, D, "")
	local T = { Type = "Divider" }
	function T:SetVisible(v) it.UserVisible = v and true or false ApplyVis(it) end
	function T:Destroy() D:Destroy() end
	return T
end

Elements.Spacer = function(S, o)
	S.Order = S.Order + 1
	local D = New("Frame", { Size = UDim2.new(1, 0, 0, o.Height or 6), BackgroundTransparency = 1, LayoutOrder = S.Order, Parent = S.Content })
	return { Type = "Spacer", Destroy = function() D:Destroy() end }
end

--// Section / Tab metatables ----------------------------------------------
local SectionMT, TabMT = {}, {}
SectionMT.__index = SectionMT
TabMT.__index = TabMT

for _, n in ipairs(ElementNames) do
	local fn = function(self, ...)
		return Elements[n](self, ParseArgs(n, ...))
	end
	SectionMT["Add" .. n] = fn
	SectionMT["add" .. n] = fn
	local tfn = function(self, ...)
		if not self.DefaultSection then self.DefaultSection = self:AddSection("General") end
		return self.DefaultSection["Add" .. n](self.DefaultSection, ...)
	end
	TabMT["Add" .. n] = tfn
	TabMT["add" .. n] = tfn
	local lfn = function(self, ...)
		local t = self.Target
		if not t then error("[NovaUI] Erst ein Fenster und einen Tab erstellen (Window:AddTab), bevor du Library:add" .. n .. " benutzt.", 2) end
		return t["Add" .. n](t, ...)
	end
	Library["Add" .. n] = lfn
	Library["add" .. n] = lfn
end

function Library:SetTarget(t) self.Target = t end

function SectionMT:SetTitle(t) self.TitleLabel.Text = t end
function SectionMT:Collapse(b)
	self.Collapsed = b
	self.Content.Visible = not b
	Tween(self.Arrow, { Rotation = b and -90 or 0 }, 0.2)
end

function TabMT:AddSection(name, side)
	if type(name) == "table" then side, name = name.Side, name.Name end
	if not side then side = (#self.Sections % 2 == 0) and "Left" or "Right" end
	local col = (tostring(side):lower() == "right") and self.Right or self.Left
	local S = setmetatable({ Name = name or "Section", Tab = self, Items = {}, Order = 0 }, SectionMT)

	local F = New("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AUTO_Y, LayoutOrder = #self.Sections + 1, Parent = col })
	Bind(F, { BackgroundColor3 = "Surface" })
	Corner(F, 10) Stroke(F, "Outline", 1, 0.35)
	List(F, 0)
	local Head = New("TextButton", { Size = UDim2.new(1, 0, 0, 34), LayoutOrder = 1, Parent = F })
	local Mark = New("Frame", { Position = UDim2.fromOffset(12, 11), Size = UDim2.fromOffset(3, 12), BackgroundColor3 = WHITE, Parent = Head })
	Corner(Mark, 2) AccentGradient(Mark, 90)
	S.TitleLabel = Lbl({ Position = UDim2.fromOffset(23, 0), Size = UDim2.new(1, -50, 1, 0), Text = S.Name, Font = FONT_B, TextSize = 13, Parent = Head })
	S.Arrow = Lbl({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -18, 0.5, 0), Size = UDim2.fromOffset(16, 16), Text = "▾", TextSize = 14, TextXAlignment = EN.TextXAlignment.Center, Parent = Head }, "SubText")
	local Content = New("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AUTO_Y, BackgroundTransparency = 1, LayoutOrder = 2, Parent = F })
	List(Content, 6) Pad(Content, 8, 0, 8, 10)
	S.Frame, S.Content = F, Content
	Connect(Head.MouseButton1Click, function() S:Collapse(not S.Collapsed) end)

	table.insert(self.Sections, S)
	Library.Target = S
	return S
end

--// Window -----------------------------------------------------------------
local function GetParent()
	if type(gethui) == "function" then
		local ok, r = pcall(gethui)
		if ok and typeof(r) == "Instance" then return r end
	end
	local ok = pcall(function() return CoreGui:GetChildren() end)
	if ok then return CoreGui end
	return LocalPlayer:WaitForChild("PlayerGui")
end

local function ProtectGui(gui)
	if not gui then return end
	if type(syn) == "table" and type(syn.protect_gui) == "function" then
		pcall(syn.protect_gui, gui)
	elseif type(protect_gui) == "function" then
		pcall(protect_gui, gui)
	end
end

function Library:Toggle(v)
	if v == nil then v = not self.Toggled end
	self.Toggled = v
	local H, Sc = self.Holder, self.ScaleObj
	if not H then return end
	if v then
		H.Visible = true
		Sc.Scale = self.Scale * 0.93
		Tween(Sc, { Scale = self.Scale }, 0.3, EN.EasingStyle.Back)
	else
		if Tip then Tip.Visible = false end
		Tween(Sc, { Scale = self.Scale * 0.93 }, 0.18)
		task.delay(0.18, function() if not self.Toggled and H then H.Visible = false end end)
	end
	if self.Blur then Tween(self.Blur, { Size = (v and self.BlurEnabled) and 14 or 0 }, 0.3) end
end

function Library:SetScale(n)
	self.Scale = Clamp(n, 0.6, 1.5)
	if self.ScaleObj and self.Toggled then self.ScaleObj.Scale = self.Scale end
end

function Library:SetBlur(v)
	self.BlurEnabled = v and true or false
	if not self.Blur then
		self.Blur = Instance.new("BlurEffect")
		self.Blur.Size = 0
		self.Blur.Parent = Lighting
	end
	Tween(self.Blur, { Size = (self.BlurEnabled and self.Toggled) and 14 or 0 }, 0.3)
end

function Library:OnUnload(fn) table.insert(self.UnloadCallbacks, fn) end

function Library:Unload()
	if self.Unloaded then return end
	self.Unloaded = true
	for _, f in ipairs(self.UnloadCallbacks) do Safe(f) end
	for _, c in ipairs(self.Connections) do pcall(function() c:Disconnect() end) end
	if self.Blur then pcall(function() self.Blur:Destroy() end) end
	if self.Gui then pcall(function() self.Gui:Destroy() end) end
	if getgenv and getgenv().NovaUI == self then getgenv().NovaUI = nil end
end

function Library:CreateWindow(cfg)
	cfg = cfg or {}
	local Window = { Tabs = {}, Count = 0 }
	self.Window = Window
	self.ToggleKey = ToKeyName(cfg.ToggleKey or EN.KeyCode.RightShift)
	if cfg.Folder then self.Folder = cfg.Folder end
	if cfg.Watermark then self.WatermarkText = cfg.Watermark end

	local Gui = New("ScreenGui", { Name = HttpService:GenerateGUID(false):sub(1, 8), ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = EN.ZIndexBehavior.Sibling, DisplayOrder = 999 })
	ProtectGui(Gui)
	Gui.Parent = GetParent()
	self.Gui = Gui
	if getgenv then getgenv().NovaUI = self end

	BuildTooltip() BuildNotifications() BuildWatermark() BuildKeybindList()

	local Holder = New("Frame", { Name = "Holder", Size = cfg.Size or UDim2.fromOffset(700, 480), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Parent = Gui })
	self.Holder = Holder
	self.ScaleObj = New("UIScale", { Scale = self.Scale, Parent = Holder })
	New("ImageLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 64, 1, 64),
		Image = "rbxassetid://6014261993", ImageColor3 = Color3.new(0, 0, 0), ImageTransparency = 0.45,
		ScaleType = EN.ScaleType.Slice, SliceCenter = Rect.new(49, 49, 450, 450), Parent = Holder,
	})

	local Main = New("Frame", { Name = "Main", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, Parent = Holder })
	Corner(Main, 12) Stroke(Main, "Outline", 1.2, 0)
	local MainGrad = New("UIGradient", { Rotation = 125, Parent = Main })
	Hook(function() MainGrad.Color = ColorSequence.new(Library.Theme.Background:Lerp(WHITE, 0.05), Library.Theme.Background) end)

	--// Sidebar
	local Side = New("Frame", { Size = UDim2.new(0, 170, 1, 0), Parent = Main })
	Bind(Side, { BackgroundColor3 = "Surface" })
	Corner(Side, 12)
	local SideFill = New("Frame", { Size = UDim2.new(0, 14, 1, 0), Position = UDim2.new(1, -14, 0, 0), Parent = Side })
	Bind(SideFill, { BackgroundColor3 = "Surface" })
	local Div = New("Frame", { Size = UDim2.new(0, 1, 1, 0), Position = UDim2.fromOffset(170, 0), Parent = Main })
	Bind(Div, { BackgroundColor3 = "Outline" })

	local Logo = New("Frame", { Position = UDim2.fromOffset(14, 14), Size = UDim2.fromOffset(32, 32), BackgroundColor3 = WHITE, Parent = Side })
	Corner(Logo, 9) AccentGradient(Logo, 45)
	New("TextLabel", { Size = UDim2.fromScale(1, 1), Text = string.upper((cfg.Title or "Nova"):sub(1, 1)), Font = FONT_B, TextSize = 17, TextColor3 = WHITE, TextXAlignment = EN.TextXAlignment.Center, Parent = Logo })
	local TitleLbl = Lbl({ Position = UDim2.fromOffset(55, 13), Size = UDim2.new(1, -62, 0, 18), Text = cfg.Title or "Nova UI", Font = FONT_B, TextSize = 15, Parent = Side })
	Lbl({ Position = UDim2.fromOffset(55, 31), Size = UDim2.new(1, -62, 0, 14), Text = cfg.Subtitle or ("v" .. self.Version), TextSize = 11, Parent = Side }, "SubText")
	function Window:SetTitle(t) TitleLbl.Text = t end

	local TabList = New("ScrollingFrame", { Position = UDim2.fromOffset(0, 62), Size = UDim2.new(1, 0, 1, -124), ScrollBarThickness = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = AUTO_Y, Parent = Side })
	List(TabList, 4) Pad(TabList, 10, 2, 10, 2)

	local Profile = New("Frame", { Position = UDim2.new(0, 10, 1, -52), Size = UDim2.new(1, -20, 0, 42), Parent = Side })
	Bind(Profile, { BackgroundColor3 = "Element" })
	Corner(Profile, 10) Stroke(Profile, "Outline", 1, 0.55)
	local Avatar = New("ImageLabel", { Position = UDim2.fromOffset(7, 7), Size = UDim2.fromOffset(28, 28), Parent = Profile })
	Bind(Avatar, { BackgroundColor3 = "Outline" })
	Avatar.BackgroundTransparency = 0
	Corner(Avatar, 14)
	Lbl({ Position = UDim2.fromOffset(43, 6), Size = UDim2.new(1, -48, 0, 16), Text = LocalPlayer.DisplayName, Font = FONT_B, TextSize = 12, TextTruncate = EN.TextTruncate.AtEnd, Parent = Profile })
	Lbl({ Position = UDim2.fromOffset(43, 22), Size = UDim2.new(1, -48, 0, 14), Text = "@" .. LocalPlayer.Name, TextSize = 10, TextTruncate = EN.TextTruncate.AtEnd, Parent = Profile }, "SubText")
	task.spawn(function()
		local ok, img = pcall(function() return Players:GetUserThumbnailAsync(LocalPlayer.UserId, EN.ThumbnailType.HeadShot, EN.ThumbnailSize.Size48x48) end)
		if ok and Avatar.Parent then Avatar.Image = img end
	end)

	--// Content
	local Content = New("Frame", { Position = UDim2.fromOffset(171, 0), Size = UDim2.new(1, -171, 1, 0), BackgroundTransparency = 1, Parent = Main })
	local Topbar = New("Frame", { Size = UDim2.new(1, 0, 0, 52), BackgroundTransparency = 1, Parent = Content })
	local TabTitle = Lbl({ Position = UDim2.fromOffset(18, 0), Size = UDim2.new(0.5, -18, 1, 0), Text = "", Font = FONT_B, TextSize = 17, Parent = Topbar })
	local SearchBox = New("TextBox", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -54, 0.5, 0), Size = UDim2.fromOffset(170, 28), PlaceholderText = "Suchen...", Text = "", TextSize = 12, ClearTextOnFocus = false, BackgroundTransparency = 0, Parent = Topbar })
	Bind(SearchBox, { BackgroundColor3 = "Element", TextColor3 = "Text", PlaceholderColor3 = "SubText" })
	Corner(SearchBox, 8) Stroke(SearchBox, "Outline", 1, 0.4) Pad(SearchBox, 10, 0, 10, 0)
	local Close = New("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(28, 28), Text = "×", TextSize = 20, Font = FONT_B, BackgroundTransparency = 0, Parent = Topbar })
	Bind(Close, { BackgroundColor3 = "Element", TextColor3 = "SubText" })
	Corner(Close, 8) Stroke(Close, "Outline", 1, 0.4)
	Connect(Close.MouseEnter, function() Tween(Close, { TextColor3 = C(255, 90, 100) }, 0.12) end)
	Connect(Close.MouseLeave, function() Tween(Close, { TextColor3 = Library.Theme.SubText }, 0.12) end)
	Connect(Close.MouseButton1Click, function() Library:Toggle(false) end)
	local TopLine = New("Frame", { Position = UDim2.fromOffset(0, 51), Size = UDim2.new(1, 0, 0, 1), Parent = Content })
	Bind(TopLine, { BackgroundColor3 = "Outline" })
	local Pages = New("Frame", { Position = UDim2.fromOffset(0, 52), Size = UDim2.new(1, 0, 1, -52), BackgroundTransparency = 1, Parent = Content })

	MakeDraggable(Topbar, Holder, true)
	MakeDraggable(Side, Holder, true)

	--// Window API
	function Window:Filter(q)
		q = (q or ""):lower()
		local tab = Window.Current
		if not tab then return end
		for _, sec in ipairs(tab.Sections) do
			local any = false
			for _, it in ipairs(sec.Items) do
				local match = q == "" or (it.Name ~= "" and it.Name:find(q, 1, true) ~= nil)
				it.SearchVisible = match
				ApplyVis(it)
				if match and it.UserVisible then any = true end
			end
			sec.Frame.Visible = (q == "") or any
		end
	end
	Connect(SearchBox:GetPropertyChangedSignal("Text"), function() Window:Filter(SearchBox.Text) end)

	function Window:SelectTab(tab)
		if type(tab) == "string" then
			for _, t in ipairs(self.Tabs) do if t.Name == tab then tab = t break end end
		end
		if type(tab) ~= "table" then return end
		SearchBox.Text = ""
		for _, t in ipairs(self.Tabs) do
			local sel = (t == tab)
			t.Page.Visible = sel
			Tween(t.Button, { BackgroundTransparency = sel and 0 or 1 }, 0.18)
			Tween(t.Indicator, { Size = UDim2.fromOffset(3, sel and 18 or 0) }, 0.2)
			t.Label.TextColor3 = sel and Library.Theme.Text or Library.Theme.SubText
			if t.Icon:IsA("TextLabel") then t.Icon.TextColor3 = sel and Library.Theme.Accent or Library.Theme.SubText else t.Icon.ImageColor3 = sel and Library.Theme.Accent or Library.Theme.SubText end
		end
		self.Current = tab
		TabTitle.Text = tab.Name
		tab.Page.Position = UDim2.fromOffset(0, 10)
		Tween(tab.Page, { Position = UDim2.fromOffset(0, 0) }, 0.3)
	end
	Hook(function()
		for _, t in ipairs(Window.Tabs) do
			local sel = (t == Window.Current)
			t.Label.TextColor3 = sel and Library.Theme.Text or Library.Theme.SubText
			local col = sel and Library.Theme.Accent or Library.Theme.SubText
			if t.Icon:IsA("TextLabel") then t.Icon.TextColor3 = col else t.Icon.ImageColor3 = col end
		end
	end)

	function Window:AddTabDivider(text)
		self.Count = self.Count + 1
		Lbl({ Size = UDim2.new(1, 0, 0, 22), Text = string.upper(text or ""), Font = FONT_B, TextSize = 10, LayoutOrder = self.Count, Parent = TabList }, "SubText")
	end

	function Window:AddTab(name, icon)
		self.Count = self.Count + 1
		local Tab = setmetatable({ Name = name, Sections = {}, Window = self }, TabMT)
		local Btn = New("TextButton", { Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1, LayoutOrder = self.Count, Parent = TabList })
		Bind(Btn, { BackgroundColor3 = "Element" })
		Corner(Btn, 9)
		local Ind = New("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.fromOffset(3, 0), BackgroundColor3 = WHITE, Parent = Btn })
		Corner(Ind, 2) AccentGradient(Ind, 90)
		local IconObj
		if type(icon) == "string" and icon:find("rbxassetid") then
			IconObj = New("ImageLabel", { Position = UDim2.fromOffset(12, 10), Size = UDim2.fromOffset(16, 16), Image = icon, Parent = Btn })
		else
			IconObj = New("TextLabel", { Position = UDim2.fromOffset(10, 0), Size = UDim2.fromOffset(20, 36), Text = icon or "◈", TextSize = 15, TextXAlignment = EN.TextXAlignment.Center, Parent = Btn })
		end
		local Label = New("TextLabel", { Position = UDim2.fromOffset(38, 0), Size = UDim2.new(1, -44, 1, 0), Text = name, Font = FONT_B, TextSize = 13, Parent = Btn })
		Tab.Button, Tab.Indicator, Tab.Icon, Tab.Label = Btn, Ind, IconObj, Label

		local Page = New("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, Parent = Pages })
		local function column(pos, size)
			local s = New("ScrollingFrame", { Position = pos, Size = size, ScrollBarThickness = 2, CanvasSize = UDim2.new(), AutomaticCanvasSize = AUTO_Y, BorderSizePixel = 0, ScrollingDirection = EN.ScrollingDirection.Y, Parent = Page })
			Hook(function() s.ScrollBarImageColor3 = Library.Theme.Accent end)
			List(s, 10) Pad(s, 0, 0, 5, 2)
			return s
		end
		Tab.Left = column(UDim2.new(0, 12, 0, 10), UDim2.new(0.5, -17, 1, -20))
		Tab.Right = column(UDim2.new(0.5, 5, 0, 10), UDim2.new(0.5, -17, 1, -20))
		Tab.Page = Page

		Connect(Btn.MouseEnter, function() if Window.Current ~= Tab then Tween(Btn, { BackgroundTransparency = 0.6 }, 0.12) end end)
		Connect(Btn.MouseLeave, function() if Window.Current ~= Tab then Tween(Btn, { BackgroundTransparency = 1 }, 0.12) end end)
		Connect(Btn.MouseButton1Click, function() Window:SelectTab(Tab) end)

		table.insert(self.Tabs, Tab)
		if not self.Current then self:SelectTab(Tab) end
		Library.Target = Tab
		return Tab
	end

	function Window:Toggle(v) Library:Toggle(v) end
	function Window:BuildSettings() return Library:BuildSettings(self) end
	function Window:Destroy() Library:Unload() end

	--// Mobile Button
	if UIS.TouchEnabled and not UIS.KeyboardEnabled then
		local MB = New("TextButton", { Position = UDim2.fromOffset(18, 180), Size = UDim2.fromOffset(46, 46), BackgroundTransparency = 0, BackgroundColor3 = WHITE, Text = "N", Font = FONT_B, TextSize = 20, TextColor3 = WHITE, ZIndex = 60, Parent = Gui })
		Corner(MB, 23) AccentGradient(MB, 45)
		MakeDraggable(MB, MB, false)
		Connect(MB.MouseButton1Click, function() Library:Toggle() end)
	end

	Library:SetBlur(cfg.Blur == true)
	Library:Toggle(true)
	return Window
end

--// Config manager ---------------------------------------------------------
local hasFS = (type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function" and type(isfolder) == "function" and type(makefolder) == "function" and type(listfiles) == "function") and true or false

local function EnsureFolders()
	if not hasFS then return end
	for _, p in ipairs({ Library.Folder, Library.Folder .. "/configs" }) do
		if not isfolder(p) then pcall(makefolder, p) end
	end
end

function Library:_write(path, data)
	if hasFS then
		EnsureFolders()
		return (pcall(writefile, path, data))
	end
	self._mem[path] = data
	return true
end

function Library:_read(path)
	if hasFS then
		if isfile(path) then
			local ok, r = pcall(readfile, path)
			if ok then return r end
		end
		return nil
	end
	return self._mem[path]
end

function Library:_path(name) return self.Folder .. "/configs/" .. name .. ".json" end

local function SafeName(n) return (tostring(n or ""):gsub("[^%w_%- ]", "")) end

function Library:ListConfigs()
	local out = {}
	if hasFS then
		EnsureFolders()
		local ok, files = pcall(listfiles, self.Folder .. "/configs")
		if ok then
			for _, f in ipairs(files) do
				local n = tostring(f):match("([^/\\]+)%.json$")
				if n then table.insert(out, n) end
			end
		end
	else
		local prefix = self.Folder .. "/configs/"
		for p in pairs(self._mem) do
			if p:sub(1, #prefix) == prefix then
				local n = p:match("([^/]+)%.json$")
				if n then table.insert(out, n) end
			end
		end
	end
	table.sort(out)
	return out
end

function Library:SerializeConfig()
	local out = { Version = self.Version, Flags = {} }
	for flag, opt in pairs(self.Options) do
		if not opt.IgnoreConfig and opt.Serialize then
			out.Flags[flag] = { Type = opt.Type, Value = opt:Serialize() }
		end
	end
	return HttpService:JSONEncode(out)
end

function Library:SaveConfig(name)
	name = SafeName(name)
	if name == "" then self:Notify({ Title = "Config", Content = "Ungültiger Name.", Type = "Error" }) return false end
	local ok = self:_write(self:_path(name), self:SerializeConfig())
	self:Notify({ Title = "Config", Content = ok and ("'" .. name .. "' gespeichert.") or "Speichern fehlgeschlagen.", Type = ok and "Success" or "Error" })
	if not hasFS and ok then self:Notify({ Title = "Hinweis", Content = "Kein Dateizugriff - Config nur im Speicher.", Type = "Warning" }) end
	return ok
end

function Library:LoadConfig(name, silent)
	name = SafeName(name)
	local raw = self:_read(self:_path(name))
	if not raw then
		if not silent then self:Notify({ Title = "Config", Content = "'" .. name .. "' nicht gefunden.", Type = "Error" }) end
		return false
	end
	local ok, data = pcall(function() return HttpService:JSONDecode(raw) end)
	if not ok or type(data) ~= "table" or type(data.Flags) ~= "table" then
		self:Notify({ Title = "Config", Content = "Datei beschädigt.", Type = "Error" })
		return false
	end
	for flag, entry in pairs(data.Flags) do
		local opt = self.Options[flag]
		if opt and opt.Deserialize and opt.Type == entry.Type then
			local ok2, err = pcall(opt.Deserialize, opt, entry.Value)
			if not ok2 then warn("[NovaUI] Config '" .. flag .. "': " .. tostring(err)) end
		end
	end
	self:UpdateTheme()
	if not silent then self:Notify({ Title = "Config", Content = "'" .. name .. "' geladen.", Type = "Success" }) end
	return true
end

function Library:DeleteConfig(name)
	name = SafeName(name)
	local path = self:_path(name)
	if hasFS then
		if delfile and isfile(path) then pcall(delfile, path) end
	else
		self._mem[path] = nil
	end
	self:Notify({ Title = "Config", Content = "'" .. name .. "' gelöscht.", Type = "Warning" })
end

function Library:SetAutoload(name)
	self:_write(self.Folder .. "/autoload.txt", SafeName(name))
	self:Notify({ Title = "Config", Content = "Autoload: " .. SafeName(name), Type = "Success" })
end

function Library:GetAutoload()
	local r = self:_read(self.Folder .. "/autoload.txt")
	return (r and r ~= "") and r or nil
end

function Library:LoadAutoload()
	local n = self:GetAutoload()
	if n then return self:LoadConfig(n, true) end
	return false
end

--// Settings tab -----------------------------------------------------------
function Library:BuildSettings(Window)
	Window = Window or self.Window
	local prev = self.Target
	local Tab = Window:AddTab("Settings", "⚙")
	local Menu = Tab:AddSection("Menu", "Left")

	local mk = Menu:AddKeybind({ Name = "Menu Key", Description = "Taste zum Öffnen/Schließen", Default = self.ToggleKey, Mode = "Press", Flag = "Menu_Key", ShowInList = false })
	mk:OnKeyChanged(function(k) Library.ToggleKey = k end)
	Menu:AddToggle({ Name = "Watermark", Description = "Zeigt FPS, Ping und Uhrzeit", Default = self.WatermarkVisible, Flag = "UI_Watermark", Callback = function(v) Library:SetWatermarkVisible(v) end })
	Menu:AddToggle({ Name = "Keybind List", Description = "Liste aktiver Keybinds", Default = self.KeybindListVisible, Flag = "UI_KeybindList", Callback = function(v) Library:SetKeybindListVisible(v) end })
	Menu:AddToggle({ Name = "Nur aktive Keybinds", Default = self.KeybindListOnlyActive, Flag = "UI_KeybindOnlyActive", Callback = function(v) Library.KeybindListOnlyActive = v Library:UpdateKeybindList() end })
	Menu:AddToggle({ Name = "Notifications", Default = self.NotificationsEnabled, Flag = "UI_Notifications", Callback = function(v) Library.NotificationsEnabled = v end })
	Menu:AddToggle({ Name = "Hintergrund-Blur", Default = self.BlurEnabled, Flag = "UI_Blur", Callback = function(v) Library:SetBlur(v) end })
	Menu:AddSlider({ Name = "UI Scale", Min = 60, Max = 140, Default = self.Scale * 100, Increment = 5, Suffix = "%", Flag = "UI_Scale", Callback = function(v) Library:SetScale(v / 100) end })
	Menu:AddDivider()
	Menu:AddButton({ Name = "UI entladen", Description = "Entfernt das Menü komplett", Confirm = true, Callback = function() Library:Unload() end })

	local Themes = Tab:AddSection("Theme", "Right")
	Themes:AddDropdown({ Name = "Preset", Options = self.PresetOrder, Default = "Midnight", IgnoreConfig = true, Flag = "Theme_Preset", NoInitCallback = true, Callback = function(v) Library:SetPreset(v) end })
	for _, key in ipairs({ "Accent", "Background", "Surface", "Element", "Outline", "Text", "SubText" }) do
		Themes:AddColorPicker({ Name = key, Default = self.Theme[key], Flag = "Theme_" .. key, NoInitCallback = true, Callback = function(c) Library.Theme[key] = c Library:UpdateTheme() end })
	end
	Themes:AddToggle({ Name = "Rainbow Accent", Default = false, Flag = "Theme_Rainbow", Callback = function(v) Library.Rainbow = v end })
	Themes:AddSlider({ Name = "Rainbow Speed", Min = 1, Max = 100, Default = self.RainbowSpeed * 100, Suffix = "%", Flag = "Theme_RainbowSpeed", Callback = function(v) Library.RainbowSpeed = v / 100 end })

	local Cfg = Tab:AddSection("Configuration", "Left")
	Cfg:AddTextbox({ Name = "Config Name", Placeholder = "z.B. legit", Flag = "Config_Name", IgnoreConfig = true })
	local List_ = Cfg:AddDropdown({ Name = "Config Liste", Options = self:ListConfigs(), Flag = "Config_List", IgnoreConfig = true, Search = true, NoInitCallback = true })
	local AutoLbl = Cfg:AddLabel({ Text = "Autoload: " .. (self:GetAutoload() or "keine") })
	local function selected() return List_.Value end
	Cfg:AddButton({ Name = "Erstellen / Speichern", Description = "Speichert unter dem Namen oben", Callback = function()
		local n = Library.Options.Config_Name.Value
		if Library:SaveConfig(n) then List_:Refresh(Library:ListConfigs(), true) List_:Set(SafeName(n), true) end
	end })
	Cfg:AddButton({ Name = "Laden", Callback = function()
		if selected() then Library:LoadConfig(selected()) else Library:Notify({ Title = "Config", Content = "Erst eine Config auswählen.", Type = "Warning" }) end
	end })
	Cfg:AddButton({ Name = "Überschreiben", Confirm = true, Callback = function()
		if selected() then Library:SaveConfig(selected()) end
	end })
	Cfg:AddButton({ Name = "Löschen", Confirm = true, Callback = function()
		if selected() then Library:DeleteConfig(selected()) List_:Refresh(Library:ListConfigs(), false) end
	end })
	Cfg:AddButton({ Name = "Als Autoload setzen", Callback = function()
		if selected() then Library:SetAutoload(selected()) AutoLbl:SetText("Autoload: " .. selected()) end
	end })
	Cfg:AddButton({ Name = "Liste aktualisieren", Callback = function() List_:Refresh(Library:ListConfigs(), true) end })

	self.Target = prev
	return Tab
end

--// Global loop (fps, tooltip, rainbow) -----------------------------------
do
	local frames, acc, rbAcc, hue = 0, 0, 0, 0
	Connect(RunService.RenderStepped, function(dt)
		if Library.Unloaded then return end
		frames = frames + 1
		acc = acc + dt
		if acc >= 0.5 then
			fpsValue = math.floor(frames / acc + 0.5)
			frames, acc = 0, 0
			UpdateWatermark()
		end
		if Tip and Tip.Visible then UpdateTip() end
		if Library.Rainbow then
			hue = (hue + dt * Library.RainbowSpeed) % 1
			rbAcc = rbAcc + dt
			if rbAcc > 0.05 then
				rbAcc = 0
				Library.Theme.Accent = Color3.fromHSV(hue, 0.7, 1)
				Library:UpdateTheme()
			end
		end
	end)
end

if getgenv then getgenv().NovaUI = Library end
return Library
```[cite: 4]

### 2. Komplettes Example-Script für deinen Executor

```lua
local Library = loadstring(game:HttpGet("DEIN_RAW_GITHUB_LINK"))()

local Window = Library:CreateWindow({
	Title = "Nova",
	Subtitle = "Premium Build",
	ToggleKey = Enum.KeyCode.RightShift,
	Watermark = "NOVA UI",
	Folder = "NovaUI",
	Blur = false,
})

----------------------------------------------------------------------
-- TAB 1: Combat
----------------------------------------------------------------------
local Combat = Window:AddTab("Combat", "⚔")

Combat:AddSection("Aimbot", "Left")

local AimToggle = Library:addToggle("Aimbot", "Zielt automatisch auf Gegner", "Rechtsklick auf den Key ändert den Modus", false, function(v)
	print("Aimbot:", v)
end)
AimToggle:AddKeybind({ Default = Enum.KeyCode.E, Mode = "Toggle" })
AimToggle:AddColorPicker({ Default = Color3.fromRGB(255, 80, 120) })

local FOV = Library:addSlider("FOV", "Radius des Zielkreises", "In Pixeln", 10, 500, 120, function(v)
	print("FOV:", v)
end)

local Smooth = Library:addSlider({
	Name = "Smoothing", Min = 0, Max = 1, Default = 0.35, Increment = 0.05,
	Description = "Höher = weicher", Flag = "AimSmooth",
	Callback = function(v) end,
})

Library:addDivider("Ziele")

local Part = Library:addDropdown({
	Name = "Zielteil", Options = { "Head", "Torso", "HumanoidRootPart" }, Default = "Head",
	Tooltip = "Auf welchen Körperteil gezielt wird",
	Callback = function(v) print("Part:", v) end,
})

local Targets = Library:addDropdown({
	Name = "Ziele", Multi = true, Options = { "Spieler", "NPCs", "Tiere", "Bosse" }, Default = { "Spieler" },
	Callback = function(set) for name, on in pairs(set) do print(name, on) end end,
})

Combat:AddSection("Visuals", "Right")
Library:addToggle({ Name = "ESP", Description = "Boxen um Spieler", Default = true, Flag = "ESP" }):AddColorPicker({ Default = Color3.fromRGB(80, 200, 255) })
Library:addToggle({ Name = "Names", Default = true })
Library:addToggle({ Name = "Tracers", Default = false })
Library:addColorPicker("Chams Farbe", "Farbe der Chams", "Klick zum Öffnen", Color3.fromRGB(150, 90, 255), function(c) print(c) end)
Library:addKeybind("Panic Key", "Deaktiviert alles", nil, Enum.KeyCode.Delete, function() print("PANIC") end)
Library:addTextbox({ Name = "Whitelist", Placeholder = "Spielername...", Callback = function(t) print("Whitelist:", t) end })
Library:addButton({ Name = "Alles zurücksetzen", Description = "Doppelt klicken zum Bestätigen", Confirm = true, Callback = function()
	Library:Notify({ Title = "Reset", Content = "Alle Werte wurden zurückgesetzt.", Type = "Warning" })
end })
Library:addButton({ Name = "Benachrichtigung testen", Style = "Filled", Callback = function()
	Library:Notify({ Title = "Hallo!", Content = "Das ist eine Notification.", Type = "Success", Duration = 4 })
end })

----------------------------------------------------------------------
-- TAB 2: Misc
----------------------------------------------------------------------
local Misc = Window:AddTab("Misc", "✦")
local Player = Misc:AddSection("Player", "Left")

local Speed = Player:AddSlider({ Name = "WalkSpeed", Min = 16, Max = 200, Default = 16, Suffix = " st/s", Callback = function(v)
	local hum = game:GetService("Players").LocalPlayer.Character and game:GetService("Players").LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
	if hum then hum.WalkSpeed = v end
end })
Player:AddLabel("Tipp: Mit Rechtsklick auf Keybinds wechselst du zwischen Toggle / Hold / Always.")
Player:AddParagraph({ Name = "Info", Description = "Alle Werte lassen sich per Config speichern. Elemente mit IgnoreConfig = true werden übersprungen." })

----------------------------------------------------------------------
-- Settings-Tab
----------------------------------------------------------------------
Window:BuildSettings()

Library:SetWatermark("NOVA UI")
Library:LoadAutoload()

Library:Notify({ Title = "Nova UI", Content = "Geladen. Drücke RightShift zum Ein-/Ausblenden.", Type = "Success", Duration = 5 })
```[cite: 3, 4]
