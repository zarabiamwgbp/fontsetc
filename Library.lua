--!nocheck
--[[
	syn ui · executor interface library · v1.0.0

	local Library = loadstring(game:HttpGet("<raw url>/Library.lua"))()
	local Window  = Library:CreateWindow({ Title = "syn", Subtitle = "with love <3" })

	Full documentation lives in docs/README.md.
]]

local cloneref = (typeof(cloneref) == "function" and cloneref) or function(object)
	return object
end

local function Service(name)
	return cloneref(game:GetService(name))
end

local Players = Service("Players")
local RunService = Service("RunService")
local UserInputService = Service("UserInputService")
local TweenService = Service("TweenService")
local HttpService = Service("HttpService")
local GuiService = Service("GuiService")
local CoreGui = Service("CoreGui")
local Stats = Service("Stats")

local LocalPlayer = Players.LocalPlayer

local FS = {
	isfile = typeof(isfile) == "function" and isfile or nil,
	isfolder = typeof(isfolder) == "function" and isfolder or nil,
	readfile = typeof(readfile) == "function" and readfile or nil,
	writefile = typeof(writefile) == "function" and writefile or nil,
	makefolder = typeof(makefolder) == "function" and makefolder or nil,
	listfiles = typeof(listfiles) == "function" and listfiles or nil,
	delfile = typeof(delfile) == "function" and delfile or nil,
}

--------------------------------------------------------------------------------
-- library state
--------------------------------------------------------------------------------

local Library = {
	Version = "1.0.0",
	Flags = {},
	Options = {},
	Toggles = {},
	Theme = {
		Primary = Color3.fromRGB(228, 174, 198),
		Secondary = Color3.fromRGB(63, 63, 70),
	},
	Colors = {},
	Fonts = {},
	FontFamily = "rbxasset://fonts/families/Montserrat.json",
	Registry = {},
	Glows = {},
	Keybinds = {},
	Popups = {},
	Animated = {},
	Connections = {},
	UnloadCallbacks = {},
	ThemeCallbacks = {},
	Folder = "syn",
	MenuKey = "RightAlt",
	Scale = 1,
	GlowEnabled = true,
	ShaderEnabled = true,
	WatermarkEnabled = true,
	KeybindListEnabled = true,
	Unloaded = false,
	_popupZ = 10,
	_dimCount = 0,
	_themeDirty = false,
	_notifyOrder = 0,
}

-- text colours never change with the theme
local Palette = {
	TextBright = Color3.fromRGB(250, 250, 250),
	Text = Color3.fromRGB(228, 228, 231),
	TextLabel = Color3.fromRGB(180, 180, 188),
	TextSub = Color3.fromRGB(161, 161, 170),
	TextDim = Color3.fromRGB(113, 113, 122),
	TextMuted = Color3.fromRGB(92, 92, 100),
	Placeholder = Color3.fromRGB(104, 104, 112),
	White = Color3.fromRGB(255, 255, 255),
	Black = Color3.fromRGB(0, 0, 0),
	OnAccent = Color3.fromRGB(24, 24, 27),
}

-- surface brightness (HSV value) at the default secondary colour #3F3F46
local Surfaces = {
	Base = 0.051, -- #0D0D0D  sidebar, header, watermark
	Group = 0.0667, -- #111111  groupboxes, cards, popups
	Panel = 0.0706, -- #121212  content background
	Selected = 0.0784, -- #141414  active sidebar tab
	Element = 0.0863, -- #161616  inputs, buttons, tracks
	Hover = 0.1137, -- #1D1D1D  hovered / active segments
	Border = 0.145, -- #252525
	BorderLight = 0.2, -- #333333
}
local SECONDARY_REFERENCE = 70 / 255

local KeyAliases = {
	LeftShift = "LShift",
	RightShift = "RShift",
	LeftControl = "LCtrl",
	RightControl = "RCtrl",
	LeftAlt = "LAlt",
	RightAlt = "RAlt",
	LeftSuper = "LWin",
	RightSuper = "RWin",
	MouseButton1 = "MB1",
	MouseButton2 = "MB2",
	MouseButton3 = "MB3",
	Return = "Enter",
	Backspace = "Back",
	CapsLock = "Caps",
	Escape = "Esc",
	PageUp = "PgUp",
	PageDown = "PgDn",
	Insert = "Ins",
	Delete = "Del",
	Zero = "0",
	One = "1",
	Two = "2",
	Three = "3",
	Four = "4",
	Five = "5",
	Six = "6",
	Seven = "7",
	Eight = "8",
	Nine = "9",
	Minus = "-",
	Equals = "=",
	LeftBracket = "[",
	RightBracket = "]",
	Semicolon = ";",
	Quote = "'",
	Comma = ",",
	Period = ".",
	Slash = "/",
	BackSlash = "\\",
	Backquote = "`",
}
local KeyAliasesReverse = {}
for name, alias in KeyAliases do
	KeyAliasesReverse[alias] = name
end

local LOGO_MAP = {
	"......WWWWWWWW....WWWWWWWWll..",
	"......WggggggW....WggggggW.ll.",
	"......WgddddgW....WgddddgW..l.",
	"......WgddddgW....WgddddgW....",
	"......WgddddgW....WgddddgW....",
	"......WgddddgW....WgddddgW....",
	"......WggggggW....WggggggW....",
	"......WWWWWWWWWWWWWWWWWWWW....",
	"......WWkkkkkkkkkkkkkkkkWW....",
	"......WWkkkkRkkkkkkkkkkkWW....",
	"......WWkkkkRRkkkkkkkkkkWW....",
	"......WWkkkkRRkkkkggkkkkWW....",
	"......WWkkgRRRgggWWWWgkkWW....",
	"......WWkgWWRRRggWWWWWWkWW....",
	"......WWkWWWRRRkkgWWWWWkWW....",
	"......WWkkgkkRRkkkkkkgkkWW....",
	"......WWkkkkkrRkkkkkkkkkWW....",
	"......WWkkkkkkrkkkkkkkkkWW....",
	"......WWkkkkkkkWWgkkkkkkWW....",
	"......WWkkkkkkkkkkkkkkkkWW....",
	"......gWWkkkkkkkkkkkkkkWWg....",
	".....WWgWWWWWWWWWWWWWWWWg.....",
	"....WWW.gWWWWWWWWWWWWWg.......",
	"...WWW...gWWW.................",
	"..WWW...gWWg..................",
	".gWW...gWWg...................",
	".WWg..gWWg....................",
	".gWWggWWg.....................",
	"..gWWWWg......................",
	"...gWWg.......................",
}
local LOGO_COLORS = {
	W = Color3.fromRGB(242, 242, 242),
	g = Color3.fromRGB(170, 170, 176),
	d = Color3.fromRGB(96, 96, 104),
	k = Color3.fromRGB(10, 10, 24),
	R = Color3.fromRGB(210, 34, 62),
	r = Color3.fromRGB(130, 20, 40),
	l = Color3.fromRGB(160, 156, 200),
}

--------------------------------------------------------------------------------
-- small helpers
--------------------------------------------------------------------------------

local function New(class, props)
	local inst = Instance.new(class)
	if inst:IsA("GuiObject") then
		inst.BorderSizePixel = 0
	end
	if inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox") then
		inst.BackgroundTransparency = 1
		inst.FontFace = Library.Fonts.Medium
		inst.TextSize = 13
		inst.TextColor3 = Palette.Text
		inst.Text = ""
		inst.AutoLocalize = false
	end
	if inst:IsA("GuiButton") then
		inst.AutoButtonColor = false
	end
	if inst:IsA("ImageLabel") or inst:IsA("ImageButton") then
		inst.BackgroundTransparency = 1
	end
	local parent = nil
	if props then
		for key, value in props do
			if type(key) == "number" then
				value.Parent = inst
			elseif key == "Parent" then
				parent = value
			else
				inst[key] = value
			end
		end
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

local function Corner(radius)
	return New("UICorner", { CornerRadius = typeof(radius) == "UDim" and radius or UDim.new(0, radius or 4) })
end

local function Padding(top, right, bottom, left)
	top = top or 0
	right = right or top
	bottom = bottom or top
	left = left or right
	return New("UIPadding", {
		PaddingTop = UDim.new(0, top),
		PaddingRight = UDim.new(0, right),
		PaddingBottom = UDim.new(0, bottom),
		PaddingLeft = UDim.new(0, left),
	})
end

local function List(props)
	props = props or {}
	props.SortOrder = props.SortOrder or Enum.SortOrder.LayoutOrder
	return New("UIListLayout", props)
end

local function Tween(inst, duration, goal, style, direction)
	local tween = TweenService:Create(
		inst,
		TweenInfo.new(duration, style or Enum.EasingStyle.Quart, direction or Enum.EasingDirection.Out),
		goal
	)
	tween:Play()
	return tween
end

local function SafeCall(fn, ...)
	if type(fn) ~= "function" then
		return
	end
	task.spawn(function(...)
		local ok, err = pcall(fn, ...)
		if not ok then
			warn("[syn ui] callback error: " .. tostring(err))
		end
	end, ...)
end

local function Round(value, decimals)
	local m = 10 ^ (decimals or 0)
	return math.floor(value * m + 0.5) / m
end

local function Escape(text)
	return (tostring(text):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

local function Class(base)
	local cls = setmetatable({}, { __index = base })
	cls.__index = cls
	return cls
end

local function Args(flag, options)
	if type(flag) == "table" and options == nil then
		return flag.Flag, flag
	end
	return flag, options or {}
end

local function IsInside(gui, point)
	if not gui or not gui.Parent then
		return false
	end
	local p, s = gui.AbsolutePosition, gui.AbsoluteSize
	return point.X >= p.X and point.X <= p.X + s.X and point.Y >= p.Y and point.Y <= p.Y + s.Y
end

local function IsVisible(gui)
	local current = gui
	while current and current:IsA("GuiObject") do
		if not current.Visible then
			return false
		end
		current = current.Parent
	end
	return current ~= nil
end

local function PointerPosition(input)
	if input and input.UserInputType == Enum.UserInputType.Touch then
		local inset = GuiService:GetGuiInset()
		return Vector2.new(input.Position.X, input.Position.Y) + inset
	end
	return UserInputService:GetMouseLocation()
end

local function IsClick(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end

local function IsMove(input)
	return input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch
end

local function NormalizeKey(key)
	if key == nil or key == "" then
		return "None"
	end
	if typeof(key) == "EnumItem" then
		return key.Name
	end
	if type(key) == "string" then
		return KeyAliasesReverse[key] or key
	end
	return "None"
end

local function DisplayKey(key)
	return KeyAliases[key] or key
end

local function InputToKey(input)
	local t = input.UserInputType
	if t == Enum.UserInputType.Keyboard then
		if input.KeyCode == Enum.KeyCode.Unknown then
			return nil
		end
		return input.KeyCode.Name
	elseif
		t == Enum.UserInputType.MouseButton1
		or t == Enum.UserInputType.MouseButton2
		or t == Enum.UserInputType.MouseButton3
	then
		return t.Name
	end
	return nil
end

local function ResolveGui(target)
	if typeof(target) == "Instance" then
		return target
	end
	if type(target) == "table" then
		return target.Instance or target.Box or target.Frame
	end
	return nil
end

local function SanitizeName(name)
	local cleaned = tostring(name or ""):gsub("[^%w%s%-_%.]", "")
	return (cleaned:match("^%s*(.-)%s*$")) or ""
end

local HueSequence = (function()
	local points = {}
	for i = 0, 6 do
		table.insert(points, ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i / 6, 1, 1)))
	end
	return ColorSequence.new(points)
end)()

--------------------------------------------------------------------------------
-- fonts & theme
--------------------------------------------------------------------------------

function Library:SetFont(family)
	self.FontFamily = family or self.FontFamily
	self.Fonts.Regular = Font.new(self.FontFamily, Enum.FontWeight.Regular)
	self.Fonts.Medium = Font.new(self.FontFamily, Enum.FontWeight.Medium)
	self.Fonts.SemiBold = Font.new(self.FontFamily, Enum.FontWeight.SemiBold)
	self.Fonts.Bold = Font.new(self.FontFamily, Enum.FontWeight.Bold)
	self.Fonts.ESP = Font.new("rbxasset://fonts/families/Arimo.json", Enum.FontWeight.Regular)
	self.Fonts.ESPBold = Font.new("rbxasset://fonts/families/Arimo.json", Enum.FontWeight.Bold)
end
Library:SetFont()

function Library:ComputeColors()
	local h, s, v = self.Theme.Secondary:ToHSV()
	local factor = (math.max(v, 0.002) / SECONDARY_REFERENCE) ^ 0.92
	for name, base in Surfaces do
		self.Colors[name] = Color3.fromHSV(h, s * 0.3, math.clamp(base * factor, 0, 1))
	end
	for name, color in Palette do
		self.Colors[name] = color
	end
	local accent = self.Theme.Primary
	self.Colors.Accent = accent
	local luminance = accent.R * 0.299 + accent.G * 0.587 + accent.B * 0.114
	self.Colors.AccentText = luminance > 0.55 and Palette.OnAccent or Palette.TextBright
end
Library:ComputeColors()

function Library:Resolve(key)
	if type(key) == "function" then
		return key(self.Colors)
	end
	return self.Colors[key]
end

-- registers an instance so its colour properties follow the theme
-- map = { Property = "ColorKey" | function(Colors) -> Color3 }
function Library:Paint(inst, map)
	local entry = self.Registry[inst]
	if entry then
		for prop, key in map do
			entry[prop] = key
		end
	else
		self.Registry[inst] = map
		inst.Destroying:Once(function()
			self.Registry[inst] = nil
		end)
	end
	for prop, key in map do
		inst[prop] = self:Resolve(key)
	end
	return inst
end

function Library:Repaint(inst, duration)
	local map = self.Registry[inst]
	if not map then
		return
	end
	local goal = {}
	for prop, key in map do
		goal[prop] = self:Resolve(key)
	end
	if duration and duration > 0 then
		Tween(inst, duration, goal)
	else
		for prop, value in goal do
			inst[prop] = value
		end
	end
end

function Library:Stroke(parent, key, thickness)
	local stroke = New("UIStroke", {
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Thickness = thickness or 1,
		Parent = parent,
	})
	self:Paint(stroke, { Color = key or "Border" })
	return stroke
end

function Library:_ApplyTheme()
	self:ComputeColors()
	for inst, map in self.Registry do
		for prop, key in map do
			pcall(function()
				inst[prop] = self:Resolve(key)
			end)
		end
	end
	for _, callback in self.ThemeCallbacks do
		SafeCall(callback, self.Colors)
	end
end

function Library:SetTheme(theme)
	for key, value in theme do
		self.Theme[key] = value
	end
	if self.ScreenGui then
		self._themeDirty = true -- applied on the next frame (cheap while dragging a picker)
	else
		self:_ApplyTheme()
	end
end

function Library:OnThemeChanged(callback)
	table.insert(self.ThemeCallbacks, callback)
end

function Library:Connect(signal, callback)
	local connection = signal:Connect(callback)
	table.insert(self.Connections, connection)
	return connection
end

function Library:OnUnload(callback)
	table.insert(self.UnloadCallbacks, callback)
end

function Library:_ToHolder(gui)
	local scale = self.Scale
	local origin = self.Holder.AbsolutePosition
	return (gui.AbsolutePosition - origin) / scale, gui.AbsoluteSize / scale
end

function Library:_FitLabel(label, addons, left)
	local function update()
		local width = addons.AbsoluteSize.X / self.Scale
		label.Size = UDim2.new(1, -(left + (width > 0 and width + 8 or 0)), label.Size.Y.Scale, label.Size.Y.Offset)
	end
	addons:GetPropertyChangedSignal("AbsoluteSize"):Connect(update)
	update()
end

--------------------------------------------------------------------------------
-- visual primitives: glow, accent line, logo, shader, arrow, check, dots
--------------------------------------------------------------------------------

local Glow = {}
Glow.__index = Glow

function Glow:SetColor(color)
	for _, stroke in self.Strokes do
		stroke.Color = color
	end
end

function Glow:Set(on, duration)
	self.On = on
	local target = (on and Library.GlowEnabled) and (1 - self.Alpha) or 1
	for _, stroke in self.Strokes do
		if duration then
			Tween(stroke, duration, { Transparency = target })
		else
			stroke.Transparency = target
		end
	end
end

-- soft glow built from stacked UIStrokes (no image assets required)
function Library:AddGlow(target, options)
	options = options or {}
	local radius = options.Corner
	if radius == nil then
		local corner = target:FindFirstChildOfClass("UICorner")
		radius = corner and corner.CornerRadius or UDim.new(0, 0)
	elseif type(radius) == "number" then
		radius = UDim.new(0, radius)
	end
	local glow = setmetatable({
		Strokes = {},
		Alpha = options.Alpha or 0.09,
		On = options.On ~= false,
	}, Glow)
	glow.Holder = New("Frame", {
		Name = "Glow",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Parent = target,
	})
	for i = 1, options.Layers or 5 do
		local layer = New("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Parent = glow.Holder,
			New("UICorner", { CornerRadius = radius }),
		})
		glow.Strokes[i] = New("UIStroke", {
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			LineJoinMode = Enum.LineJoinMode.Round,
			Thickness = i * (options.Spread or 2),
			Parent = layer,
		})
	end
	local color = options.Color or "Accent"
	if typeof(color) == "Color3" then
		glow:SetColor(color)
	else
		for _, stroke in glow.Strokes do
			self:Paint(stroke, { Color = color })
		end
	end
	glow:Set(glow.On)
	table.insert(self.Glows, glow)
	return glow
end

function Library:SetGlowEnabled(enabled)
	self.GlowEnabled = enabled == true
	for _, glow in self.Glows do
		if glow.Holder.Parent then
			glow:Set(glow.On, 0.2)
		end
	end
end

function Library:AccentLine(parent, options)
	options = options or {}
	local line = New("Frame", {
		Name = "AccentLine",
		Position = options.Position or UDim2.fromOffset(1, 0),
		Size = options.Size or UDim2.new(1, -2, 0, 2),
		ZIndex = options.ZIndex or 5,
		Parent = parent,
		Corner(1),
	})
	self:Paint(line, { BackgroundColor3 = "Accent" })
	if options.Glow then
		self:AddGlow(line, { Layers = 4, Spread = 1.5, Alpha = 0.14 })
	end
	return line
end

function Library:CreatePixelLogo(parent, pixel)
	pixel = pixel or 1
	local frame = New("Frame", {
		Name = "Logo",
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(#LOGO_MAP[1] * pixel, #LOGO_MAP * pixel),
		Parent = parent,
	})
	for y, row in LOGO_MAP do
		local x = 1
		while x <= #row do
			local char = row:sub(x, x)
			if char == "." then
				x += 1
			else
				local run = 1
				while row:sub(x + run, x + run) == char do
					run += 1
				end
				New("Frame", {
					BackgroundColor3 = LOGO_COLORS[char],
					Position = UDim2.fromOffset((x - 1) * pixel, (y - 1) * pixel),
					Size = UDim2.fromOffset(run * pixel, pixel),
					Parent = frame,
				})
				x += run
			end
		end
	end
	return frame
end

-- animated smoke behind the content panel, tinted with the primary colour
function Library:CreateShader(parent)
	local holder = New("Frame", {
		Name = "Shader",
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Size = UDim2.fromScale(1, 1),
		Parent = parent,
	})
	local rng = Random.new(1337)
	local blobs = {}
	for i = 1, 8 do
		local diameter = rng:NextNumber(240, 470)
		local blob = New("Frame", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(diameter, diameter),
			Parent = holder,
		})
		local gradients = {}
		for ring = 1, 12 do
			local scale = 1 - (ring - 1) * 0.075
			local circle = New("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromScale(scale, scale),
				BackgroundTransparency = 0.976,
				Parent = blob,
				Corner(UDim.new(1, 0)),
			})
			self:Paint(circle, { BackgroundColor3 = "Accent" })
			gradients[ring] = New("UIGradient", {
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0),
					NumberSequenceKeypoint.new(0.55, 0.3),
					NumberSequenceKeypoint.new(1, 1),
				}),
				Rotation = rng:NextNumber(0, 360),
				Parent = circle,
			})
		end
		blobs[i] = {
			Frame = blob,
			Seed = rng:NextNumber(0, 100),
			Speed = rng:NextNumber(0.025, 0.06),
			Spin = rng:NextNumber(-14, 14),
			Gradients = gradients,
		}
	end
	local start = os.clock()
	self:Connect(RunService.RenderStepped, function(dt)
		if not self.ShaderEnabled or not IsVisible(holder) then
			return
		end
		local t = os.clock() - start
		for _, blob in blobs do
			local x = 0.5 + math.noise(blob.Seed, t * blob.Speed, 0.5) * 1.1
			local y = 0.5 + math.noise(t * blob.Speed, blob.Seed, 1.5) * 1.1
			blob.Frame.Position = UDim2.fromScale(x, y)
			for _, gradient in blob.Gradients do
				gradient.Rotation += blob.Spin * dt
			end
		end
	end)
	self.ShaderHolder = holder
	return holder
end

function Library:SetShaderEnabled(enabled)
	self.ShaderEnabled = enabled == true
	if self.ShaderHolder then
		self.ShaderHolder.Visible = self.ShaderEnabled
	end
end

function Library:_Arrow(parent)
	local holder = New("Frame", {
		Name = "Arrow",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -9, 0.5, 0),
		Size = UDim2.fromOffset(10, 5),
		ClipsDescendants = true,
		Parent = parent,
	})
	local square = New("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(5, 0),
		Size = UDim2.fromOffset(7, 7),
		Rotation = 45,
		Parent = holder,
	})
	self:Paint(square, { BackgroundColor3 = "TextSub" })
	return {
		Holder = holder,
		SetOpen = function(_, open)
			square.Position = UDim2.fromOffset(5, open and 5 or 0)
		end,
	}
end

function Library:_Check(parent)
	local holder = New("Frame", {
		Name = "Check",
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(10, 8),
		Parent = parent,
	})
	local short = New("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(2, 5),
		Size = UDim2.fromOffset(4, 2),
		Rotation = 45,
		Parent = holder,
	})
	local long = New("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(6, 4),
		Size = UDim2.fromOffset(8, 2),
		Rotation = -45,
		Parent = holder,
	})
	self:Paint(short, { BackgroundColor3 = "Accent" })
	self:Paint(long, { BackgroundColor3 = "Accent" })
	return holder
end

function Library:_Dots(parent, order)
	local button = New("TextButton", {
		Name = "Settings",
		Size = UDim2.fromOffset(13, 14),
		LayoutOrder = order or 100,
		Parent = parent,
	})
	local hovered = false
	local dots = {}
	for i = 0, 2 do
		local dot = New("Frame", {
			Position = UDim2.fromOffset(i * 5, 5),
			Size = UDim2.fromOffset(3, 3),
			Parent = button,
			Corner(UDim.new(1, 0)),
		})
		self:Paint(dot, {
			BackgroundColor3 = function(C)
				return hovered and C.TextSub or C.TextDim
			end,
		})
		dots[#dots + 1] = dot
	end
	local function repaint()
		for _, dot in dots do
			self:Repaint(dot, 0.12)
		end
	end
	button.MouseEnter:Connect(function()
		hovered = true
		repaint()
	end)
	button.MouseLeave:Connect(function()
		hovered = false
		repaint()
	end)
	return button
end

function Library:_Tooltip(gui, text)
	local tip
	local hovering = false
	gui.MouseEnter:Connect(function()
		hovering = true
		task.delay(0.45, function()
			if not hovering or self.Unloaded or tip then
				return
			end
			local mouse = UserInputService:GetMouseLocation()
			local position = (mouse - self.Holder.AbsolutePosition) / self.Scale
			tip = New("Frame", {
				Name = "Tooltip",
				AutomaticSize = Enum.AutomaticSize.XY,
				Position = UDim2.fromOffset(position.X + 12, position.Y + 16),
				ZIndex = 3000,
				Parent = self.PopupLayer,
				Corner(5),
				New("TextLabel", {
					Text = text,
					TextSize = 12,
					TextColor3 = Palette.TextBright,
					AutomaticSize = Enum.AutomaticSize.XY,
					Padding(5, 9, 5, 9),
				}),
			})
			self:Paint(tip, { BackgroundColor3 = "Group" })
			self:Stroke(tip, "BorderLight")
		end)
	end)
	gui.MouseLeave:Connect(function()
		hovering = false
		if tip then
			tip:Destroy()
			tip = nil
		end
	end)
end

--------------------------------------------------------------------------------
-- popups (dropdown lists, colour pickers, element settings, keybind modes)
--------------------------------------------------------------------------------

local Popup = {}
Popup.__index = Popup

function Library:_CreatePopup(options)
	local popup = setmetatable({
		Library = self,
		Parent = options.Parent,
		Anchor = options.Anchor,
		Placement = options.Placement or "Below",
		Gap = options.Gap,
		Persistent = options.Persistent == true,
		MatchWidth = options.MatchWidth == true,
		Width = options.Width or 200,
		IsOpen = false,
		Dragged = false,
		Connections = {},
		OnClose = options.OnClose,
	}, Popup)

	local root = New("CanvasGroup", {
		Name = options.Name or "Popup",
		BackgroundTransparency = 1,
		GroupTransparency = 1,
		Size = UDim2.fromOffset(popup.Width + 2, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Visible = false,
		ZIndex = 10,
		Parent = self.PopupLayer,
		Padding(1),
	})
	local frame = New("Frame", {
		Name = "Frame",
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Parent = root,
		Corner(4),
	})
	self:Paint(frame, { BackgroundColor3 = options.Background or "Group" })
	self:Stroke(frame, "Border")

	if options.AccentLine then
		self:AccentLine(frame, { Glow = true })
	end

	local topPadding = options.PaddingTop or 8
	if options.Title then
		topPadding = 33
		New("TextLabel", {
			Name = "Title",
			Text = options.Title,
			FontFace = self.Fonts.Bold,
			TextSize = 13,
			TextColor3 = Palette.TextBright,
			Position = UDim2.fromOffset(10, 6),
			Size = UDim2.new(1, -20, 0, 20),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Parent = frame,
		})
		if options.Draggable then
			local handle = New("TextButton", {
				Name = "DragHandle",
				Size = UDim2.new(1, 0, 0, 28),
				ZIndex = 2,
				Parent = frame,
			})
			popup:_EnableDrag(handle)
		end
	end

	local body = New("Frame", {
		Name = "Body",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Parent = frame,
		Padding(topPadding, options.PaddingX or 10, options.PaddingBottom or 8, options.PaddingX or 10),
	})
	if not options.NoList then
		List({ Padding = UDim.new(0, options.Spacing or 6), Parent = body })
	end

	popup.Root, popup.Frame, popup.Body = root, frame, body
	return popup
end

function Popup:_EnableDrag(handle)
	local lib = self.Library
	local dragging, startPointer, startPosition = false, nil, nil
	handle.InputBegan:Connect(function(input)
		if IsClick(input) then
			dragging = true
			startPointer = PointerPosition(input)
			startPosition = self.Root.Position
		end
	end)
	lib:Connect(UserInputService.InputChanged, function(input)
		if dragging and IsMove(input) then
			local delta = (PointerPosition(input) - startPointer) / lib.Scale
			self.Dragged = true
			self.Root.Position = UDim2.fromOffset(startPosition.X.Offset + delta.X, startPosition.Y.Offset + delta.Y)
		end
	end)
	lib:Connect(UserInputService.InputEnded, function(input)
		if IsClick(input) then
			dragging = false
		end
	end)
end

function Popup:Reposition()
	local lib = self.Library
	local anchor = self.Anchor
	if self.Dragged or not anchor or not anchor.Parent then
		return
	end
	local position, size = lib:_ToHolder(anchor)
	if self.MatchWidth then
		self.Root.Size = UDim2.fromOffset(size.X + 2, 0)
	end
	local width = self.Root.Size.X.Offset
	local height = self.Root.AbsoluteSize.Y / lib.Scale
	local placement = self.Placement
	local x, y
	if placement == "BelowRight" then
		x, y = position.X + size.X - width + 1, position.Y + size.Y + (self.Gap or 6)
	elseif placement == "BelowLeft" then
		x, y = position.X - 1, position.Y + size.Y + (self.Gap or 4)
	elseif placement == "Right" then
		x, y = position.X + size.X + (self.Gap or 10), position.Y - 8
	else
		x, y = position.X - 1, position.Y + size.Y + (self.Gap or 2)
	end
	-- flip above the anchor when the popup would leave the screen
	local screen = lib.ScreenGui.AbsoluteSize
	local holderTop = lib.Holder.AbsolutePosition.Y
	if placement ~= "Right" and holderTop + (y + height) * lib.Scale > screen.Y - 4 then
		y = position.Y - height - (self.Gap or 4)
	end
	self.Root.Position = UDim2.fromOffset(math.floor(x), math.floor(y))
end

function Popup:Show()
	if self.IsOpen then
		return
	end
	local lib = self.Library
	lib:_PushPopup(self)
	self.IsOpen = true
	self.Dragged = false
	self.Root.Visible = true
	self:Reposition()
	if self._fade then
		self._fade:Cancel()
	end
	self.Root.GroupTransparency = 1
	self._fade = Tween(self.Root, 0.16, { GroupTransparency = 0 })
	task.defer(function()
		if self.IsOpen then
			self:Reposition() -- AutomaticSize is resolved one frame later
		end
	end)
end

function Popup:Hide()
	if not self.IsOpen then
		return
	end
	local lib = self.Library
	self.IsOpen = false
	lib:_RemovePopup(self)
	if self._fade then
		self._fade:Cancel()
	end
	local root = self.Root
	local tween = Tween(root, 0.14, { GroupTransparency = 1 })
	self._fade = tween
	tween.Completed:Once(function()
		if self.IsOpen then
			return
		end
		if self.Persistent then
			root.Visible = false
		else
			root:Destroy()
		end
	end)
	for _, connection in self.Connections do
		connection:Disconnect()
	end
	table.clear(self.Connections)
	SafeCall(self.OnClose)
end

function Popup:Toggle()
	if self.IsOpen then
		self:Hide()
	else
		self:Show()
	end
end

function Library:_IsPopupDescendant(popup, ancestor)
	local current = popup.Parent
	while current do
		if current == ancestor then
			return true
		end
		current = current.Parent
	end
	return false
end

function Library:_PushPopup(popup)
	for _, open in table.clone(self.Popups) do
		if open ~= popup and not self:_IsPopupDescendant(popup, open) then
			open:Hide()
		end
	end
	table.insert(self.Popups, popup)
	self._popupZ += 1
	popup.Root.ZIndex = self._popupZ
end

function Library:_RemovePopup(popup)
	for _, open in table.clone(self.Popups) do
		if self:_IsPopupDescendant(open, popup) then
			open:Hide()
		end
	end
	local index = table.find(self.Popups, popup)
	if index then
		table.remove(self.Popups, index)
	end
end

function Library:_CloseAllPopups()
	for _, popup in table.clone(self.Popups) do
		popup:Hide()
	end
end

function Library:_HandleOutsideClick(point)
	if #self.Popups == 0 then
		return
	end
	local hit = 0
	for i = #self.Popups, 1, -1 do
		local popup = self.Popups[i]
		if IsInside(popup.Frame, point) or (popup.Anchor and IsInside(popup.Anchor, point)) then
			hit = i
			break
		end
	end
	for i = #self.Popups, hit + 1, -1 do
		local popup = self.Popups[i]
		if popup then
			popup:Hide()
		end
	end
end

-- settings popups ("..." buttons) are element containers themselves
function Library:_CreateSettings(title, anchor, parentPopup)
	local popup = self:_CreatePopup({
		Name = "Settings",
		Width = 270,
		Title = title,
		AccentLine = true,
		Persistent = true,
		Draggable = true,
		Anchor = anchor,
		Placement = "Right",
		Parent = parentPopup,
	})
	local container = setmetatable({ Library = self, Container = popup.Body, Popup = popup }, self._Elements)
	function container:Open()
		popup:Show()
	end
	function container:Close()
		popup:Hide()
	end
	function container:Toggle()
		popup:Toggle()
	end
	return container
end

--------------------------------------------------------------------------------
-- base element
--------------------------------------------------------------------------------

local BaseElement = {}
BaseElement.__index = BaseElement

function BaseElement:SetVisible(visible)
	self.Visible = visible
	if self.Frame then
		self.Frame.Visible = visible
	end
end

function BaseElement:OnChanged(callback)
	table.insert(self.Listeners, callback)
	return self
end

function BaseElement:_FlagValue()
	return self.Value
end

function BaseElement:_Fire(...)
	if self.Flag then
		self.Library.Flags[self.Flag] = self:_FlagValue()
	end
	SafeCall(self.Callback, ...)
	for _, listener in self.Listeners do
		SafeCall(listener, ...)
	end
end

function BaseElement:_Silent()
	if self.Flag then
		self.Library.Flags[self.Flag] = self:_FlagValue()
	end
end

function BaseElement:Destroy()
	if self.Frame then
		self.Frame:Destroy()
	end
	if self.Flag and self.Library.Options[self.Flag] == self then
		self.Library.Options[self.Flag] = nil
		self.Library.Toggles[self.Flag] = nil
		self.Library.Flags[self.Flag] = nil
	end
end

function Library:_Register(element, flag, kind, options)
	element.Type = kind
	element.Library = self
	element.Listeners = element.Listeners or {}
	element.NoSave = options and options.NoSave == true or false
	if flag ~= nil then
		element.Flag = flag
		self.Options[flag] = element
		if kind == "Toggle" then
			self.Toggles[flag] = element
		end
		self.Flags[flag] = element:_FlagValue()
	end
	return element
end

local Elements = {}
Elements.__index = Elements
Library._Elements = Elements

function Elements:_Order()
	self._order = (self._order or 0) + 1
	return self._order
end

function Elements:_Row(height, name)
	return New("Frame", {
		Name = name or "Element",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, height),
		LayoutOrder = self:_Order(),
		Parent = self.Container,
	})
end

--------------------------------------------------------------------------------
-- label / paragraph / divider / space
--------------------------------------------------------------------------------

function Elements:AddLabel(text, options)
	if type(text) == "table" then
		options = text
		text = options.Text
	end
	options = options or {}
	local label = New("TextLabel", {
		Name = "Label",
		Text = text or "",
		TextSize = options.TextSize or 13,
		TextColor3 = options.Color or Palette.TextSub,
		TextWrapped = true,
		RichText = options.RichText == true,
		Size = UDim2.new(1, 0, 0, 22),
		AutomaticSize = Enum.AutomaticSize.Y,
		TextXAlignment = Enum.TextXAlignment[options.Alignment or "Left"],
		LayoutOrder = self:_Order(),
		Parent = self.Container,
	})
	local element = setmetatable({ Frame = label, Instance = label, Value = text }, BaseElement)
	element.Listeners = {}
	element.Library = self.Library
	function element:SetText(value)
		self.Value = value
		label.Text = value
	end
	return element
end

function Elements:AddParagraph(options)
	if type(options) == "string" then
		options = { Content = options }
	end
	options = options or {}
	local frame = New("Frame", {
		Name = "Paragraph",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = self:_Order(),
		Parent = self.Container,
		List({ Padding = UDim.new(0, 3) }),
		Padding(2, 0, 2, 0),
	})
	local title = New("TextLabel", {
		Name = "Title",
		Text = options.Title or "",
		FontFace = self.Library.Fonts.SemiBold,
		TextSize = 13,
		TextColor3 = Palette.Text,
		Size = UDim2.new(1, 0, 0, 16),
		TextXAlignment = Enum.TextXAlignment.Left,
		Visible = options.Title ~= nil and options.Title ~= "",
		LayoutOrder = 1,
		Parent = frame,
	})
	local content = New("TextLabel", {
		Name = "Content",
		Text = options.Content or "",
		TextSize = 12,
		TextColor3 = Palette.TextSub,
		TextWrapped = true,
		RichText = options.RichText == true,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = 2,
		Parent = frame,
	})
	local element = setmetatable({ Frame = frame, Listeners = {}, Library = self.Library }, BaseElement)
	function element:SetTitle(value)
		title.Text = value or ""
		title.Visible = value ~= nil and value ~= ""
	end
	function element:SetContent(value)
		content.Text = value or ""
	end
	return element
end

function Elements:AddDivider()
	local row = self:_Row(9, "Divider")
	local line = New("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.new(1, 0, 0, 1),
		Parent = row,
	})
	self.Library:Paint(line, { BackgroundColor3 = "Border" })
	return setmetatable({ Frame = row, Listeners = {}, Library = self.Library }, BaseElement)
end

function Elements:AddSpace(height)
	local row = self:_Row(height or 6, "Space")
	return setmetatable({ Frame = row, Listeners = {}, Library = self.Library }, BaseElement)
end

--------------------------------------------------------------------------------
-- keybind
--------------------------------------------------------------------------------

local Keybind = Class(BaseElement)

function Keybind:_FlagValue()
	return self.Key
end

function Keybind:StartPicking()
	local lib = self.Library
	if lib.PickingKeybind and lib.PickingKeybind ~= self then
		lib.PickingKeybind:StopPicking()
	end
	self.Picking = true
	lib.PickingKeybind = self
	self.Button.Text = "..."
	lib:Repaint(self.Stroke, 0.1)
end

function Keybind:StopPicking()
	local lib = self.Library
	self.Picking = false
	if lib.PickingKeybind == self then
		lib.PickingKeybind = nil
	end
	self.Button.Text = DisplayKey(self.Key)
	lib:Repaint(self.Stroke, 0.1)
end

function Keybind:_Capture(input)
	local key = InputToKey(input)
	if not key then
		return false
	end
	if key == "MouseButton1" or key == "Escape" then
		self._cancelAt = os.clock()
		self:StopPicking()
		return true
	end
	if key == "Backspace" or key == "Delete" then
		key = "None"
	end
	self:StopPicking()
	self:SetValue(key)
	return true
end

function Keybind:SetValue(key, mode)
	local lib = self.Library
	self.Key = NormalizeKey(key)
	self.Value = self.Key
	if mode then
		self:SetMode(mode)
	end
	self.Button.Text = self.Picking and "..." or DisplayKey(self.Key)
	self:_Silent()
	SafeCall(self.ChangedCallback, self.Key)
	for _, listener in self.Listeners do
		SafeCall(listener, self.Key)
	end
	lib:_RefreshKeybindList()
end

function Keybind:SetMode(mode)
	if mode ~= "Toggle" and mode ~= "Hold" and mode ~= "Always" then
		return
	end
	self.Mode = mode
	self:SetActive(mode == "Always")
end

function Keybind:SetActive(active)
	active = active == true
	if self.Active == active then
		return
	end
	self.Active = active
	if self.SyncToggle and self.Owner and self.Owner.Value ~= active then
		self.Owner:SetValue(active)
	end
	SafeCall(self.Callback, active)
	self.Library:_RefreshKeybindList()
end

function Keybind:GetState()
	return self.Active
end

function Keybind:_SyncFromToggle(value)
	if self.Active ~= value then
		self.Active = value
		SafeCall(self.Callback, value)
	end
end

function Keybind:_Press(key)
	if self.Key == "None" or key ~= self.Key then
		return
	end
	SafeCall(self.PressCallback)
	if self.Mode == "Toggle" then
		self:SetActive(not self.Active)
	elseif self.Mode == "Hold" then
		self:SetActive(true)
	end
end

function Keybind:_Release(key)
	if self.Mode == "Hold" and key == self.Key then
		self:SetActive(false)
	end
end

function Keybind:OpenModeMenu()
	local lib = self.Library
	if self.ModePopup and self.ModePopup.IsOpen then
		self.ModePopup:Hide()
		return
	end
	local popup = lib:_CreatePopup({
		Name = "KeybindMode",
		Width = 84,
		Anchor = self.Button,
		Placement = "BelowLeft",
		Parent = self.Container and self.Container.Popup,
		PaddingTop = 3,
		PaddingBottom = 3,
		PaddingX = 0,
		Spacing = 0,
	})
	for index, mode in { "Toggle", "Hold", "Always" } do
		local item = New("TextButton", {
			Text = mode,
			TextSize = 12,
			TextColor3 = mode == self.Mode and Palette.TextBright or Palette.TextDim,
			Size = UDim2.new(1, 0, 0, 20),
			TextXAlignment = Enum.TextXAlignment.Left,
			LayoutOrder = index,
			Parent = popup.Body,
			Padding(0, 0, 0, 9),
		})
		item.MouseEnter:Connect(function()
			if mode ~= self.Mode then
				item.TextColor3 = Palette.TextSub
			end
		end)
		item.MouseLeave:Connect(function()
			item.TextColor3 = mode == self.Mode and Palette.TextBright or Palette.TextDim
		end)
		item.MouseButton1Click:Connect(function()
			self:SetMode(mode)
			popup:Hide()
		end)
	end
	self.ModePopup = popup
	popup:Show()
end

function Keybind:Serialize()
	return { T = "Keybind", K = self.Key, M = self.Mode }
end

function Keybind:Deserialize(data)
	if type(data) ~= "table" then
		return
	end
	self:SetValue(data.K or "None", data.M)
end

function Library:_CreateKeybind(flag, options, parent, order, owner, container)
	local keybind = setmetatable({
		Library = self,
		Key = NormalizeKey(options.Default),
		Mode = options.Mode or "Toggle",
		Active = false,
		Text = options.Text,
		Owner = owner,
		NoList = options.NoList == true or options.NoUI == true,
		SyncToggle = options.SyncToggle == true,
		Callback = options.Callback,
		ChangedCallback = options.ChangedCallback,
		PressCallback = options.OnPress or options.Pressed,
		Container = container,
		Picking = false,
	}, Keybind)
	keybind.Value = keybind.Key
	if keybind.Mode == "Always" then
		keybind.Active = true
	end

	local button = New("TextButton", {
		Name = "Keybind",
		BackgroundTransparency = 0,
		Text = DisplayKey(keybind.Key),
		FontFace = self.Fonts.SemiBold,
		TextSize = 12,
		TextColor3 = Palette.TextBright,
		Size = UDim2.fromOffset(0, 22),
		AutomaticSize = Enum.AutomaticSize.X,
		LayoutOrder = order or 50,
		Parent = parent,
		Corner(3),
		Padding(0, 6, 0, 6),
		New("UISizeConstraint", { MinSize = Vector2.new(22, 22) }),
	})
	self:Paint(button, { BackgroundColor3 = "Element" })
	keybind.Stroke = self:Stroke(button, function(C)
		return keybind.Picking and C.TextDim or C.Border
	end)
	keybind.Button = button

	button.MouseButton1Click:Connect(function()
		if os.clock() - (keybind._cancelAt or 0) < 0.6 then
			return
		end
		keybind:StartPicking()
	end)
	button.MouseButton2Click:Connect(function()
		keybind:OpenModeMenu()
	end)

	table.insert(self.Keybinds, keybind)
	self:_Register(keybind, flag, "Keybind", options)
	return keybind
end

function Elements:AddKeybind(flag, options)
	flag, options = Args(flag, options)
	local lib = self.Library
	local row = self:_Row(25, "Keybind")
	local label = New("TextLabel", {
		Text = options.Text or "Keybind",
		TextColor3 = Palette.TextLabel,
		Size = UDim2.new(1, 0, 1, 0),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = row,
	})
	local holder = New("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		Size = UDim2.fromOffset(0, 22),
		AutomaticSize = Enum.AutomaticSize.X,
		Parent = row,
		List({
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 6),
		}),
	})
	local keybind = lib:_CreateKeybind(flag, options, holder, 1, nil, self)
	keybind.Frame = row
	keybind.Label = label
	lib:_FitLabel(label, holder, 0)
	if options.Tooltip then
		lib:_Tooltip(row, options.Tooltip)
	end
	return keybind
end

--------------------------------------------------------------------------------
-- colour picker
--------------------------------------------------------------------------------

local ColorPicker = Class(BaseElement)

function ColorPicker:_Apply(color, silent)
	self.Value = color
	self.Swatch.BackgroundColor3 = color
	self.Mark.BackgroundColor3 = color:Lerp(Palette.White, 0.3)
	if self.Glow then
		self.Glow:SetColor(color)
	end
	self:_RenderPicker()
	if silent then
		self:_Silent()
	else
		self:_Fire(color)
	end
end

function ColorPicker:_SetHSV(h, s, v)
	self.H, self.S, self.V = h, s, v
	local color = Color3.fromHSV(h, s, v)
	if self.Mode == "Seq" then
		self.Stops[self.EditStop] = color
		self:_RenderPicker()
	elseif self.Mode == "RGB" then
		self:_RenderPicker()
	else
		self:_Apply(color)
	end
end

function ColorPicker:SetValue(color, silent)
	if typeof(color) == "string" then
		color = Color3.fromHex(color)
	end
	if typeof(color) ~= "Color3" then
		return
	end
	self.H, self.S, self.V = color:ToHSV()
	if self.Mode == "Seq" then
		self.Stops[1] = color
	end
	self:_Apply(color, silent)
end
ColorPicker.SetValueRGB = ColorPicker.SetValue

function ColorPicker:SetMode(mode)
	if mode ~= "Solid" and mode ~= "RGB" and mode ~= "Seq" then
		return
	end
	self.Mode = mode
	self.Library.Animated[self] = mode ~= "Solid" and true or nil
	if mode == "Seq" then
		self.EditStop = 1
		self.H, self.S, self.V = self.Stops[1]:ToHSV()
	elseif mode == "Solid" then
		self:_Apply(Color3.fromHSV(self.H, self.S, self.V))
		return
	end
	self:_RenderPicker()
end

function ColorPicker:SetSequence(first, second)
	self.Stops[1] = first or self.Stops[1]
	self.Stops[2] = second or self.Stops[2]
	self:_RenderPicker()
end

function ColorPicker:_Step(now)
	local color
	if self.Mode == "RGB" then
		self.H = (now * self.RainbowSpeed) % 1
		color = Color3.fromHSV(self.H, self.S, self.V)
	elseif self.Mode == "Seq" then
		local t = (math.sin(now * self.SequenceSpeed * math.pi * 2) + 1) / 2
		color = self.Stops[1]:Lerp(self.Stops[2], t)
	else
		return
	end
	self.Value = color
	self.Swatch.BackgroundColor3 = color
	self.Mark.BackgroundColor3 = color:Lerp(Palette.White, 0.3)
	if self.Glow then
		self.Glow:SetColor(color)
	end
	if self.UI and self.Mode == "RGB" then
		self:_RenderPicker()
	elseif self.UI then
		self.UI.Hex.Text = "#" .. color:ToHex():upper()
	end
	if now - (self._lastFire or 0) >= 1 / 30 then
		self._lastFire = now
		self:_Fire(color)
	end
end

function ColorPicker:_RenderPicker()
	local ui = self.UI
	if not ui then
		return
	end
	local lib = self.Library
	ui.SV.BackgroundColor3 = Color3.fromHSV(self.H, 1, 1)
	ui.SVCursor.Position = UDim2.fromScale(self.S, 1 - self.V)
	ui.HueCursor.Position = UDim2.fromScale(0.5, self.H)
	local index = self.Mode == "Solid" and 1 or (self.Mode == "RGB" and 2 or 3)
	ui.Indicator.Position = UDim2.new((index - 1) / 3, 2, 0, 2)
	for mode, button in ui.Tabs do
		local selected = mode == self.Mode
		button.TextColor3 = selected and Palette.TextBright or Palette.TextSub
		button.FontFace = selected and lib.Fonts.SemiBold or lib.Fonts.Medium
	end
	local isSeq = self.Mode == "Seq"
	ui.HexBox.Visible = not isSeq
	ui.SeqRow.Visible = isSeq
	if not ui.Hex:IsFocused() then
		ui.Hex.Text = "#" .. self.Value:ToHex():upper()
	end
	ui.StopA.BackgroundColor3 = self.Stops[1]
	ui.StopB.BackgroundColor3 = self.Stops[2]
	ui.StopAStroke.Color = self.EditStop == 1 and Palette.TextBright or lib.Colors.Border
	ui.StopBStroke.Color = self.EditStop == 2 and Palette.TextBright or lib.Colors.Border
	ui.SeqGradient.Color = ColorSequence.new(self.Stops[1], self.Stops[2])
end

function ColorPicker:TogglePicker()
	if self.Popup and self.Popup.IsOpen then
		self.Popup:Hide()
	else
		self:OpenPicker()
	end
end

function ColorPicker:OpenPicker()
	local lib = self.Library
	local popup = lib:_CreatePopup({
		Name = "ColorPicker",
		Width = 197,
		Anchor = self.Swatch,
		Placement = "BelowRight",
		Parent = self.Container and self.Container.Popup,
		PaddingTop = 8,
		PaddingX = 8,
		PaddingBottom = 11,
		NoList = true,
		OnClose = function()
			self.UI = nil
		end,
	})
	self.Popup = popup
	local body = popup.Body
	local ui = { Tabs = {} }

	-- mode tabs
	local tabs = New("Frame", { Size = UDim2.new(1, 0, 0, 26), Parent = body, Corner(3) })
	lib:Paint(tabs, { BackgroundColor3 = "Base" })
	lib:Stroke(tabs, "Border")
	ui.Indicator = New("Frame", { Size = UDim2.new(1 / 3, -4, 1, -4), Parent = tabs, Corner(3) })
	lib:Paint(ui.Indicator, { BackgroundColor3 = "Hover" })
	lib:Stroke(ui.Indicator, "BorderLight")
	for index, mode in { "Solid", "RGB", "Seq" } do
		local button = New("TextButton", {
			Text = mode,
			TextSize = 12,
			Position = UDim2.fromScale((index - 1) / 3, 0),
			Size = UDim2.fromScale(1 / 3, 1),
			ZIndex = 2,
			Parent = tabs,
		})
		button.MouseButton1Click:Connect(function()
			self:SetMode(mode)
		end)
		ui.Tabs[mode] = button
	end

	-- saturation / value square
	ui.SV = New("Frame", { Position = UDim2.fromOffset(0, 31), Size = UDim2.new(1, -17, 0, 124), Parent = body, Corner(2) })
	New("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Palette.White,
		Parent = ui.SV,
		Corner(2),
		New("UIGradient", { Transparency = NumberSequence.new(0, 1) }),
	})
	New("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Palette.Black,
		Parent = ui.SV,
		Corner(2),
		New("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(1, 0) }),
	})
	ui.SVCursor = New("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(8, 8),
		BackgroundColor3 = Palette.White,
		ZIndex = 3,
		Parent = ui.SV,
		Corner(UDim.new(1, 0)),
		New("UIStroke", { Color = Palette.Black, Transparency = 0.35 }),
	})
	local svHit = New("TextButton", { Size = UDim2.fromScale(1, 1), ZIndex = 4, Parent = ui.SV })

	-- hue bar
	local hue = New("Frame", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 31),
		Size = UDim2.fromOffset(11, 124),
		BackgroundColor3 = Palette.White,
		Parent = body,
		Corner(2),
		New("UIGradient", { Rotation = 90, Color = HueSequence }),
	})
	ui.HueCursor = New("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.new(1, 4, 0, 3),
		BackgroundColor3 = Palette.White,
		ZIndex = 3,
		Parent = hue,
		New("UIStroke", { Color = Palette.Black, Transparency = 0.35 }),
	})
	local hueHit = New("TextButton", { Size = UDim2.fromScale(1, 1), ZIndex = 4, Parent = hue })

	-- hex input (solid / rgb)
	ui.HexBox = New("Frame", { Position = UDim2.fromOffset(0, 162), Size = UDim2.new(1, 0, 0, 28), Parent = body, Corner(3) })
	lib:Paint(ui.HexBox, { BackgroundColor3 = "Base" })
	lib:Stroke(ui.HexBox, "Border")
	ui.Hex = New("TextBox", {
		Text = "",
		FontFace = lib.Fonts.SemiBold,
		TextSize = 12,
		TextColor3 = Palette.TextBright,
		ClearTextOnFocus = false,
		Size = UDim2.fromScale(1, 1),
		Parent = ui.HexBox,
	})
	ui.Hex.FocusLost:Connect(function()
		local text = ui.Hex.Text:gsub("#", ""):gsub("%s", "")
		local ok, color = pcall(Color3.fromHex, text)
		if ok and #text == 6 then
			if self.Mode == "Solid" then
				self:SetValue(color)
			else
				self.H, self.S, self.V = color:ToHSV()
				self:_RenderPicker()
			end
		else
			self:_RenderPicker()
		end
	end)

	-- sequence row (seq)
	ui.SeqRow = New("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 162),
		Size = UDim2.new(1, 0, 0, 28),
		Visible = false,
		Parent = body,
	})
	ui.StopA = New("TextButton", {
		BackgroundTransparency = 0,
		Size = UDim2.fromOffset(28, 28),
		Parent = ui.SeqRow,
		Corner(3),
	})
	ui.StopAStroke = New("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = ui.StopA })
	ui.StopB = New("TextButton", {
		BackgroundTransparency = 0,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.fromOffset(28, 28),
		Parent = ui.SeqRow,
		Corner(3),
	})
	ui.StopBStroke = New("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = ui.StopB })
	local bar = New("Frame", {
		Position = UDim2.fromOffset(36, 9),
		Size = UDim2.new(1, -72, 0, 10),
		BackgroundColor3 = Palette.White,
		Parent = ui.SeqRow,
		Corner(3),
	})
	ui.SeqGradient = New("UIGradient", { Parent = bar })
	local function selectStop(index)
		self.EditStop = index
		self.H, self.S, self.V = self.Stops[index]:ToHSV()
		self:_RenderPicker()
	end
	ui.StopA.MouseButton1Click:Connect(function()
		selectStop(1)
	end)
	ui.StopB.MouseButton1Click:Connect(function()
		selectStop(2)
	end)

	-- dragging
	local dragging = nil
	local function update(input)
		local point = PointerPosition(input)
		if dragging == "sv" then
			local p, s = ui.SV.AbsolutePosition, ui.SV.AbsoluteSize
			local saturation = math.clamp((point.X - p.X) / s.X, 0, 1)
			local value = 1 - math.clamp((point.Y - p.Y) / s.Y, 0, 1)
			self:_SetHSV(self.H, saturation, value)
		elseif dragging == "hue" then
			local p, s = hue.AbsolutePosition, hue.AbsoluteSize
			self:_SetHSV(math.clamp((point.Y - p.Y) / s.Y, 0, 0.9999), self.S, self.V)
		end
	end
	svHit.InputBegan:Connect(function(input)
		if IsClick(input) then
			dragging = "sv"
			update(input)
		end
	end)
	hueHit.InputBegan:Connect(function(input)
		if IsClick(input) then
			dragging = "hue"
			update(input)
		end
	end)
	table.insert(
		popup.Connections,
		UserInputService.InputChanged:Connect(function(input)
			if dragging and IsMove(input) then
				update(input)
			end
		end)
	)
	table.insert(
		popup.Connections,
		UserInputService.InputEnded:Connect(function(input)
			if IsClick(input) then
				dragging = nil
			end
		end)
	)

	self.UI = ui
	self:_RenderPicker()
	popup:Show()
end

function ColorPicker:Serialize()
	local solid = self.Mode == "Solid" and self.Value or Color3.fromHSV(self.H, self.S, self.V)
	return {
		T = "ColorPicker",
		V = solid:ToHex(),
		M = self.Mode,
		A = self.Stops[1]:ToHex(),
		B = self.Stops[2]:ToHex(),
	}
end

function ColorPicker:Deserialize(data)
	if type(data) ~= "table" then
		return
	end
	pcall(function()
		self.Stops[1] = Color3.fromHex(data.A or self.Stops[1]:ToHex())
		self.Stops[2] = Color3.fromHex(data.B or self.Stops[2]:ToHex())
	end)
	local ok, color = pcall(Color3.fromHex, data.V or "")
	if ok then
		self.Mode = "Solid"
		self.Library.Animated[self] = nil
		self:SetValue(color)
	end
	if data.M and data.M ~= "Solid" then
		self:SetMode(data.M)
	end
end

function Library:_CreateColorPicker(flag, options, parent, order, container)
	local default = options.Default or Color3.new(1, 1, 1)
	if typeof(default) == "string" then
		default = Color3.fromHex(default)
	end
	local picker = setmetatable({
		Library = self,
		Value = default,
		Mode = "Solid",
		Stops = { default, options.SequenceEnd or Color3.new(1, 1, 1) },
		EditStop = 1,
		RainbowSpeed = options.RainbowSpeed or 0.2,
		SequenceSpeed = options.SequenceSpeed or 0.35,
		Text = options.Text or options.Title,
		Callback = options.Callback,
		Container = container,
	}, ColorPicker)
	picker.H, picker.S, picker.V = default:ToHSV()

	local swatch = New("TextButton", {
		Name = "ColorPicker",
		Size = UDim2.fromOffset(23, 12),
		BackgroundColor3 = default,
		BackgroundTransparency = 0,
		LayoutOrder = order or 10,
		Parent = parent,
		Corner(3),
	})
	picker.Mark = New("Frame", {
		Name = "Mark",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(9, 1),
		BackgroundColor3 = default:Lerp(Palette.White, 0.3),
		Parent = swatch,
	})
	picker.Swatch = swatch
	picker.Instance = swatch
	if options.Glow ~= false then
		picker.Glow = self:AddGlow(swatch, { Color = default, Layers = 5, Spread = 1.6, Alpha = 0.08 })
	end
	swatch.MouseButton1Click:Connect(function()
		picker:TogglePicker()
	end)
	self:_Register(picker, flag, "ColorPicker", options)
	if options.Mode and options.Mode ~= "Solid" then
		picker:SetMode(options.Mode)
	end
	return picker
end

function Elements:AddColorPicker(flag, options)
	flag, options = Args(flag, options)
	local lib = self.Library
	local row = self:_Row(25, "ColorPicker")
	local label = New("TextLabel", {
		Text = options.Text or "Color",
		TextColor3 = Palette.TextLabel,
		Size = UDim2.new(1, 0, 1, 0),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = row,
	})
	local holder = New("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		Size = UDim2.fromOffset(0, 22),
		AutomaticSize = Enum.AutomaticSize.X,
		Parent = row,
		List({
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 6),
		}),
	})
	local picker = lib:_CreateColorPicker(flag, options, holder, 1, self)
	picker.Frame = row
	picker.Label = label
	lib:_FitLabel(label, holder, 0)
	if options.Tooltip then
		lib:_Tooltip(row, options.Tooltip)
	end
	return picker
end

--------------------------------------------------------------------------------
-- toggle
--------------------------------------------------------------------------------

local Toggle = Class(BaseElement)

function Toggle:SetValue(value, silent)
	value = value == true
	if value == self.Value then
		return
	end
	local lib = self.Library
	self.Value = value
	lib:Repaint(self.Box, 0.15)
	lib:Repaint(self.BoxStroke, 0.15)
	lib:Repaint(self.Label, 0.15)
	self.Glow:Set(value, 0.15)
	for _, keybind in self.Keybinds do
		if keybind.SyncToggle then
			keybind:_SyncFromToggle(value)
		end
	end
	lib:_RefreshKeybindList()
	if silent then
		self:_Silent()
	else
		self:_Fire(value)
	end
end

function Toggle:IsActive()
	if not self.Value then
		return false
	end
	for _, keybind in self.Keybinds do
		if keybind.Key ~= "None" and not keybind.Active then
			return false
		end
	end
	return true
end

function Toggle:SetText(text)
	self.Text = text
	self.Label.Text = text
	self.Library:_RefreshKeybindList()
end

function Toggle:AddColorPicker(flag, options)
	flag, options = Args(flag, options)
	options.Text = options.Text or self.Text
	local picker = self.Library:_CreateColorPicker(flag, options, self.AddonsFrame, 10 + #self.Addons, self.Container)
	table.insert(self.Addons, picker)
	return picker
end

function Toggle:AddKeybind(flag, options)
	flag, options = Args(flag, options)
	local keybind =
		self.Library:_CreateKeybind(flag, options, self.AddonsFrame, 50 + #self.Addons, self, self.Container)
	keybind.Text = keybind.Text or self.Text
	table.insert(self.Addons, keybind)
	table.insert(self.Keybinds, keybind)
	return keybind
end

function Toggle:AddSettings(title)
	local lib = self.Library
	local button = lib:_Dots(self.AddonsFrame, 100)
	local settings = lib:_CreateSettings(title or (self.Text .. " Settings"), button, self.Container.Popup)
	button.MouseButton1Click:Connect(function()
		settings:Toggle()
	end)
	self.Settings = settings
	return settings
end

function Toggle:Serialize()
	return { T = "Toggle", V = self.Value }
end

function Toggle:Deserialize(data)
	if type(data) == "table" then
		self:SetValue(data.V == true)
	end
end

function Elements:AddToggle(flag, options)
	flag, options = Args(flag, options)
	local lib = self.Library
	local toggle = setmetatable({
		Library = lib,
		Value = options.Default == true,
		Text = options.Text or "Toggle",
		Callback = options.Callback,
		Container = self,
		Addons = {},
		Keybinds = {},
	}, Toggle)

	local row = self:_Row(25, "Toggle")
	local hit = New("TextButton", { Name = "Hit", Size = UDim2.fromScale(1, 1), Parent = row })
	local box = New("Frame", {
		Name = "Box",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0),
		Size = UDim2.fromOffset(12, 12),
		ZIndex = 2,
		Parent = row,
		Corner(2),
	})
	lib:Paint(box, {
		BackgroundColor3 = function(C)
			return toggle.Value and C.Accent or C.Element
		end,
	})
	toggle.BoxStroke = lib:Stroke(box, function(C)
		return toggle.Value and C.Accent or C.BorderLight
	end)
	toggle.Glow = lib:AddGlow(box, { Layers = 5, Spread = 1.6, Alpha = 0.1, On = toggle.Value })

	local label = New("TextLabel", {
		Name = "Label",
		Text = toggle.Text,
		Position = UDim2.fromOffset(20, 0),
		Size = UDim2.new(1, -20, 1, 0),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 3,
		Parent = row,
	})
	lib:Paint(label, {
		TextColor3 = function(C)
			return toggle.Value and C.Text or C.TextLabel
		end,
	})

	local addons = New("Frame", {
		Name = "Addons",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		Size = UDim2.fromOffset(0, 22),
		AutomaticSize = Enum.AutomaticSize.X,
		ZIndex = 4,
		Parent = row,
		List({
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 6),
		}),
	})

	toggle.Frame, toggle.Box, toggle.Label, toggle.AddonsFrame, toggle.Instance = row, box, label, addons, row
	lib:_FitLabel(label, addons, 20)

	hit.MouseButton1Click:Connect(function()
		toggle:SetValue(not toggle.Value)
	end)
	hit.MouseEnter:Connect(function()
		if not toggle.Value then
			Tween(toggle.BoxStroke, 0.12, { Color = lib.Colors.TextDim })
		end
	end)
	hit.MouseLeave:Connect(function()
		lib:Repaint(toggle.BoxStroke, 0.12)
	end)

	lib:_Register(toggle, flag, "Toggle", options)
	if options.Tooltip then
		lib:_Tooltip(row, options.Tooltip)
	end
	return toggle
end

--------------------------------------------------------------------------------
-- slider
--------------------------------------------------------------------------------

local Slider = Class(BaseElement)

function Slider:_Clamp(value)
	value = math.clamp(tonumber(value) or self.Min, self.Min, self.Max)
	if self.Increment and self.Increment > 0 then
		value = self.Min + math.floor((value - self.Min) / self.Increment + 0.5) * self.Increment
	end
	return math.clamp(Round(value, self.Rounding), self.Min, self.Max)
end

function Slider:Display()
	if self.Format then
		local ok, text = pcall(self.Format, self.Value)
		if ok and text ~= nil then
			return tostring(text)
		end
	end
	return self.Prefix .. string.format("%." .. self.Rounding .. "f", self.Value) .. self.Suffix
end

function Slider:_Render(instant)
	self.ValueLabel.Text = self:Display()
	local percent = self.Max == self.Min and 0 or (self.Value - self.Min) / (self.Max - self.Min)
	local goal = UDim2.new(percent, 0, 1, 0)
	if instant then
		self.Fill.Size = goal
		return
	end
	local ok, style = pcall(function()
		return Enum.EasingStyle[self.Easing]
	end)
	TweenService:Create(
		self.Fill,
		TweenInfo.new(0.2, ok and style or Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
		{ Size = goal }
	):Play()
end

function Slider:SetValue(value, silent)
	value = self:_Clamp(value)
	local changed = value ~= self.Value
	self.Value = value
	self:_Render()
	if changed then
		if silent then
			self:_Silent()
		else
			self:_Fire(value)
		end
	end
end

function Slider:SetMin(value)
	self.Min = value
	self:SetValue(self.Value)
end

function Slider:SetMax(value)
	self.Max = value
	self:SetValue(self.Value)
end

function Slider:SetEasing(style)
	self.Easing = style
end

function Slider:SetText(text)
	self.Text = text
	self.Label.Text = text
end

function Slider:AddSettings(title)
	local lib = self.Library
	local button = lib:_Dots(self.RightFrame, 100)
	local settings = lib:_CreateSettings(title or (self.Text .. " Settings"), button, self.Container.Popup)
	button.MouseButton1Click:Connect(function()
		settings:Toggle()
	end)
	self.Settings = settings
	return settings
end

function Slider:Serialize()
	return { T = "Slider", V = self.Value }
end

function Slider:Deserialize(data)
	if type(data) == "table" then
		self:SetValue(data.V)
	end
end

function Elements:AddSlider(flag, options)
	flag, options = Args(flag, options)
	local lib = self.Library
	local min, max = options.Min or 0, options.Max or 100
	if min > max then
		min, max = max, min
	end
	local rounding = options.Rounding
	if rounding == nil and options.Increment then
		local decimals = tostring(options.Increment):match("%.(%d+)")
		rounding = decimals and #decimals or 0
	end
	local slider = setmetatable({
		Library = lib,
		Min = min,
		Max = max,
		Rounding = rounding or 0,
		Increment = options.Increment,
		Suffix = options.Suffix or "",
		Prefix = options.Prefix or "",
		Format = options.Format,
		Easing = options.Easing or "Quart",
		Text = options.Text or "Slider",
		Callback = options.Callback,
		Container = self,
	}, Slider)
	slider.Value = slider:_Clamp(options.Default or min)

	local frame = self:_Row(34, "Slider")
	local label = New("TextLabel", {
		Text = slider.Text,
		FontFace = lib.Fonts.SemiBold,
		TextSize = 12,
		TextColor3 = Palette.TextLabel,
		Size = UDim2.new(1, -80, 0, 15),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = frame,
	})
	local right = New("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.fromOffset(0, 15),
		AutomaticSize = Enum.AutomaticSize.X,
		Parent = frame,
		List({
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 8),
		}),
	})
	local valueLabel = New("TextLabel", {
		TextSize = 12,
		TextColor3 = Palette.TextMuted,
		Size = UDim2.fromOffset(0, 15),
		AutomaticSize = Enum.AutomaticSize.X,
		TextXAlignment = Enum.TextXAlignment.Right,
		LayoutOrder = 1,
		Parent = right,
	})
	local track = New("Frame", {
		Position = UDim2.fromOffset(0, 21),
		Size = UDim2.new(1, 0, 0, 5),
		Parent = frame,
		Corner(UDim.new(1, 0)),
	})
	lib:Paint(track, { BackgroundColor3 = "Element" })
	local hovering, dragging = false, false
	local trackStroke = lib:Stroke(track, function(C)
		return (hovering or dragging) and C.TextDim or C.Border
	end)
	local fill = New("Frame", { Size = UDim2.fromScale(0, 1), Parent = track, Corner(UDim.new(1, 0)) })
	lib:Paint(fill, { BackgroundColor3 = "Accent" })
	slider.Glow = lib:AddGlow(fill, { Layers = 5, Spread = 1.8, Alpha = 0.09 })
	local hit = New("TextButton", {
		Position = UDim2.fromOffset(0, 12),
		Size = UDim2.new(1, 0, 0, 22),
		ZIndex = 3,
		Parent = frame,
	})

	slider.Frame, slider.Label, slider.ValueLabel, slider.Fill, slider.Track, slider.RightFrame =
		frame, label, valueLabel, fill, track, right
	slider.Instance = frame

	local function fromX(x)
		local start, width = track.AbsolutePosition.X, track.AbsoluteSize.X
		if width <= 0 then
			return
		end
		slider:SetValue(slider.Min + (slider.Max - slider.Min) * math.clamp((x - start) / width, 0, 1))
	end
	hit.InputBegan:Connect(function(input)
		if IsClick(input) then
			dragging = true
			lib:Repaint(trackStroke, 0.1)
			fromX(input.Position.X)
		end
	end)
	hit.MouseEnter:Connect(function()
		hovering = true
		lib:Repaint(trackStroke, 0.1)
	end)
	hit.MouseLeave:Connect(function()
		hovering = false
		lib:Repaint(trackStroke, 0.1)
	end)
	lib:Connect(UserInputService.InputChanged, function(input)
		if dragging and IsMove(input) then
			fromX(input.Position.X)
		end
	end)
	lib:Connect(UserInputService.InputEnded, function(input)
		if dragging and IsClick(input) then
			dragging = false
			lib:Repaint(trackStroke, 0.15)
		end
	end)

	slider:_Render(true)
	lib:_Register(slider, flag, "Slider", options)
	if options.Tooltip then
		lib:_Tooltip(frame, options.Tooltip)
	end
	return slider
end

--------------------------------------------------------------------------------
-- input (textbox)
--------------------------------------------------------------------------------

local Input = Class(BaseElement)

function Input:SetValue(text, silent)
	text = tostring(text or "")
	local changed = text ~= self.Value
	self.Value = text
	self._last = text
	if self.TextBox.Text ~= text then
		self.TextBox.Text = text
	end
	if changed then
		if silent then
			self:_Silent()
		else
			self:_Fire(text)
		end
	end
end

function Input:SetText(text)
	self.Text = text
	self.Label.Text = text
end

function Input:Serialize()
	return { T = "Input", V = self.Value }
end

function Input:Deserialize(data)
	if type(data) == "table" then
		self:SetValue(data.V)
	end
end

function Elements:AddInput(flag, options)
	flag, options = Args(flag, options)
	local lib = self.Library
	local input = setmetatable({
		Library = lib,
		Value = tostring(options.Default or ""),
		Text = options.Text or "Input",
		Numeric = options.Numeric == true,
		Finished = options.Finished == true,
		MaxLength = options.MaxLength,
		Callback = options.Callback,
		Container = self,
	}, Input)
	input._last = input.Value

	local frame = self:_Row(options.Text == false and 20 or 39, "Input")
	local label = New("TextLabel", {
		Text = input.Text,
		FontFace = lib.Fonts.SemiBold,
		TextSize = 12,
		TextColor3 = Palette.TextLabel,
		Size = UDim2.new(1, 0, 0, 17),
		TextXAlignment = Enum.TextXAlignment.Left,
		Visible = options.Text ~= false,
		Parent = frame,
	})
	local box = New("Frame", {
		Position = UDim2.fromOffset(0, options.Text == false and 0 or 19),
		Size = UDim2.new(1, 0, 0, 20),
		Parent = frame,
		Corner(3),
	})
	lib:Paint(box, { BackgroundColor3 = "Element" })
	local focused = false
	local stroke = lib:Stroke(box, function(C)
		return focused and C.TextDim or C.Border
	end)
	local textbox = New("TextBox", {
		Text = input.Value,
		PlaceholderText = options.Placeholder or "Enter text...",
		PlaceholderColor3 = Palette.Placeholder,
		ClearTextOnFocus = false,
		FontFace = lib.Fonts.SemiBold,
		TextSize = 12,
		TextColor3 = Palette.TextBright,
		Position = UDim2.fromOffset(10, 0),
		Size = UDim2.new(1, -20, 1, 0),
		TextXAlignment = Enum.TextXAlignment.Left,
		ClipsDescendants = true,
		Parent = box,
	})
	input.Frame, input.Label, input.Box, input.TextBox, input.Instance = frame, label, box, textbox, box

	textbox.Focused:Connect(function()
		focused = true
		lib:Repaint(stroke, 0.12)
	end)
	textbox.FocusLost:Connect(function(enter)
		focused = false
		lib:Repaint(stroke, 0.12)
		if input.Finished then
			if enter then
				input:SetValue(textbox.Text)
			else
				textbox.Text = input.Value
			end
		end
	end)
	textbox:GetPropertyChangedSignal("Text"):Connect(function()
		local text = textbox.Text
		if input.Numeric and text ~= "" and text ~= "-" and text ~= "." and not tonumber(text) then
			textbox.Text = input._last
			return
		end
		if input.MaxLength and #text > input.MaxLength then
			textbox.Text = text:sub(1, input.MaxLength)
			return
		end
		input._last = text
		if not input.Finished then
			input:SetValue(text)
		end
	end)

	lib:_Register(input, flag, "Input", options)
	if options.Tooltip then
		lib:_Tooltip(frame, options.Tooltip)
	end
	return input
end
Elements.AddTextBox = Elements.AddInput
Elements.AddTextbox = Elements.AddInput

--------------------------------------------------------------------------------
-- button
--------------------------------------------------------------------------------

local Button = Class(BaseElement)

function Button:Press()
	SafeCall(self.Callback)
end

function Button:SetText(text)
	self.Text = text
	self.Instance.Text = text
end

function Button:AddButton(options, callback)
	return self.Group.Make(options, callback)
end

function Elements:AddButton(options, callback)
	local lib = self.Library
	local row = self:_Row(type(options) == "table" and options.Height or 24, "Button")
	New("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = row,
	})
	local group = { Buttons = {} }

	function group.Make(opts, cb)
		if type(opts) == "string" then
			opts = { Text = opts, Callback = cb }
		end
		opts = opts or {}
		local button = setmetatable({
			Text = opts.Text or "Button",
			Callback = opts.Callback or cb,
			Group = group,
			Frame = row,
			Listeners = {},
			Library = lib,
		}, Button)
		local hovered, pressed = false, false
		local inst = New("TextButton", {
			BackgroundTransparency = 0,
			Text = button.Text,
			TextSize = 13,
			LayoutOrder = #group.Buttons + 1,
			Parent = row,
			Corner(3),
		})
		lib:Paint(inst, {
			BackgroundColor3 = function(C)
				return pressed and C.BorderLight or (hovered and C.Hover or C.Element)
			end,
			TextColor3 = function(C)
				return hovered and C.TextBright or C.Text
			end,
		})
		local stroke = lib:Stroke(inst, function(C)
			return hovered and C.BorderLight or C.Border
		end)
		local function repaint()
			lib:Repaint(inst, 0.12)
			lib:Repaint(stroke, 0.12)
		end
		inst.MouseEnter:Connect(function()
			hovered = true
			repaint()
		end)
		inst.MouseLeave:Connect(function()
			hovered, pressed = false, false
			repaint()
		end)
		inst.MouseButton1Down:Connect(function()
			pressed = true
			repaint()
		end)
		inst.MouseButton1Up:Connect(function()
			pressed = false
			repaint()
		end)
		inst.MouseButton1Click:Connect(function()
			button:Press()
		end)
		button.Instance = inst
		table.insert(group.Buttons, button)
		local count = #group.Buttons
		for _, other in group.Buttons do
			other.Instance.Size = UDim2.new(1 / count, -6 * (count - 1) / count, 1, 0)
		end
		if opts.Tooltip then
			lib:_Tooltip(inst, opts.Tooltip)
		end
		return button
	end

	return group.Make(options, callback)
end

--------------------------------------------------------------------------------
-- dropdown & dropdown toggle
--------------------------------------------------------------------------------

local Dropdown = Class(BaseElement)

function Dropdown:_FlagValue()
	if self.WithToggle then
		return { Enabled = self.Enabled, Value = self.Value }
	end
	return self.Value
end

function Dropdown:GetSelected()
	if not self.Multi then
		return self.Value ~= nil and { self.Value } or {}
	end
	local list = {}
	for _, value in self.Values do
		if self.Value[value] then
			table.insert(list, value)
		end
	end
	return list
end

function Dropdown:GetDisplay()
	if self.WithToggle and not self.ShowValue then
		return self.ToggleText
	end
	if self.Multi then
		local list = self:GetSelected()
		return #list > 0 and table.concat(list, ", ") or "None"
	end
	return self.Value ~= nil and tostring(self.Value) or "None"
end

function Dropdown:_Render()
	self.ValueLabel.Text = self:GetDisplay()
	if self._rows then
		for _, row in self._rows do
			row()
		end
	end
end

function Dropdown:_Changed(silent)
	self:_Render()
	if silent then
		self:_Silent()
	elseif self.WithToggle then
		self:_Fire(self.Enabled, self.Value)
	else
		self:_Fire(self.Value)
	end
end

function Dropdown:SetValue(value, silent)
	if self.Multi then
		local map = {}
		if type(value) == "table" then
			for key, item in value do
				if type(key) == "number" then
					map[item] = true
				elseif item == true then
					map[key] = true
				end
			end
		elseif value ~= nil then
			map[value] = true
		end
		self.Value = map
	else
		if value == nil and not self.AllowNull then
			return
		end
		self.Value = value
	end
	self:_Changed(silent)
end

function Dropdown:SetEnabled(enabled, silent)
	enabled = enabled == true
	if not self.WithToggle or self.Enabled == enabled then
		return
	end
	local lib = self.Library
	self.Enabled = enabled
	lib:Repaint(self.Check, 0.15)
	lib:Repaint(self.CheckStroke, 0.15)
	self.CheckGlow:Set(enabled, 0.15)
	self:_Changed(silent)
end

function Dropdown:SetValues(values)
	self.Values = table.clone(values or {})
	if self.Multi then
		for key in self.Value do
			if not table.find(self.Values, key) then
				self.Value[key] = nil
			end
		end
	elseif self.Value ~= nil and not table.find(self.Values, self.Value) then
		self.Value = (not self.AllowNull) and self.Values[1] or nil
	end
	self:_Render()
	if self.ListPopup and self.ListPopup.IsOpen then
		self.ListPopup:Hide()
		self:OpenList()
	end
end
Dropdown.Refresh = Dropdown.SetValues

function Dropdown:AddValue(value)
	table.insert(self.Values, value)
	self:SetValues(self.Values)
end

function Dropdown:_Choose(value)
	if self.Multi then
		if self.Value[value] then
			self.Value[value] = nil
		else
			self.Value[value] = true
		end
	elseif self.Value == value then
		if not self.AllowNull then
			return
		end
		self.Value = nil
	else
		self.Value = value
	end
	self:_Changed()
end

function Dropdown:_SetOpen(open)
	self._open = open
	self.Arrow:SetOpen(open)
	self.Library:Repaint(self.Stroke, 0.12)
	if not open then
		self._rows = nil
	end
end

function Dropdown:OpenList()
	local lib = self.Library
	if self.ListPopup and self.ListPopup.IsOpen then
		self.ListPopup:Hide()
		return
	end
	local popup = lib:_CreatePopup({
		Name = "DropdownList",
		Anchor = self.Box,
		Placement = "Below",
		MatchWidth = true,
		Gap = 2,
		Parent = self.Container.Popup,
		Background = "Element",
		PaddingTop = 4,
		PaddingBottom = 4,
		PaddingX = 0,
		NoList = true,
		OnClose = function()
			self:_SetOpen(false)
		end,
	})
	self.ListPopup = popup
	local count = #self.Values
	local visible = math.max(math.min(count, self.MaxVisible), 1)
	local scroll = New("ScrollingFrame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, visible * 27),
		CanvasSize = UDim2.fromOffset(0, count * 27),
		ScrollBarThickness = count > visible and 2 or 0,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Parent = popup.Body,
		List({}),
	})
	lib:Paint(scroll, { ScrollBarImageColor3 = "BorderLight" })
	self._rows = {}
	if count == 0 then
		New("TextLabel", {
			Text = "No options",
			TextSize = 12,
			TextColor3 = Palette.TextDim,
			Size = UDim2.new(1, 0, 0, 27),
			Parent = scroll,
		})
	end
	for index, value in self.Values do
		self:_MakeOption(scroll, value, index)
	end
	self:_SetOpen(true)
	popup:Show()
end

function Dropdown:_MakeOption(parent, value, index)
	local lib = self.Library
	local hovered = false
	local row = New("TextButton", {
		Name = tostring(value),
		Size = UDim2.new(1, 0, 0, 27),
		LayoutOrder = index,
		Parent = parent,
	})
	local text = New("TextLabel", {
		Text = tostring(value),
		TextSize = 12,
		Position = UDim2.fromOffset(10, 0),
		Size = UDim2.new(1, -56, 1, 0),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = row,
	})
	local check = lib:_Check(row)
	check.AnchorPoint = Vector2.new(1, 0.5)
	check.Position = UDim2.new(1, -10, 0.5, 0)
	local settings = self.OptionSettings[value]
	if settings then
		check.Position = UDim2.new(1, -30, 0.5, 0)
		local dots = lib:_Dots(row)
		dots.AnchorPoint = Vector2.new(1, 0.5)
		dots.Position = UDim2.new(1, -9, 0.5, 0)
		dots.ZIndex = 2
		dots.MouseButton1Click:Connect(function()
			settings.Popup.Anchor = dots
			settings.Popup.Parent = self.ListPopup
			settings:Toggle()
		end)
	end
	local function paint()
		local selected
		if self.Multi then
			selected = self.Value[value] == true
		else
			selected = self.Value == value
		end
		text.TextColor3 = selected and Palette.Text or (hovered and Palette.TextSub or Palette.TextDim)
		check.Visible = selected
	end
	row.MouseEnter:Connect(function()
		hovered = true
		paint()
	end)
	row.MouseLeave:Connect(function()
		hovered = false
		paint()
	end)
	row.MouseButton1Click:Connect(function()
		self:_Choose(value)
		if not self.Multi and self.ListPopup then
			self.ListPopup:Hide()
		end
	end)
	table.insert(self._rows, paint)
	paint()
end

function Dropdown:AddSettings(title)
	local lib = self.Library
	self.Box.Size = UDim2.new(1, -22, 0, 28)
	local button = lib:_Dots(self.Frame)
	button.AnchorPoint = Vector2.new(1, 0.5)
	button.Position = UDim2.new(1, 0, 0, 36)
	local settings = lib:_CreateSettings(title or (self.Text .. " Settings"), button, self.Container.Popup)
	button.MouseButton1Click:Connect(function()
		settings:Toggle()
	end)
	self.Settings = settings
	return settings
end

function Dropdown:AddOptionSettings(value, title)
	local settings = self.Library:_CreateSettings(title or (tostring(value) .. " Settings"), nil, nil)
	self.OptionSettings[value] = settings
	return settings
end

function Dropdown:Serialize()
	local value = self.Multi and self:GetSelected() or self.Value
	if self.WithToggle then
		return { T = "DropdownToggle", E = self.Enabled, V = value }
	end
	return { T = "Dropdown", V = value }
end

function Dropdown:Deserialize(data)
	if type(data) ~= "table" then
		return
	end
	if self.WithToggle and data.E ~= nil then
		self:SetEnabled(data.E == true)
	end
	if data.V ~= nil or self.AllowNull then
		self:SetValue(data.V)
	end
end

function Library:_BuildDropdown(container, flag, options, withToggle)
	local lib = self
	local dropdown = setmetatable({
		Library = lib,
		Values = table.clone(options.Values or {}),
		Multi = options.Multi == true,
		AllowNull = options.AllowNull == true,
		Text = options.Text or "Dropdown",
		Callback = options.Callback,
		Container = container,
		OptionSettings = {},
		WithToggle = withToggle,
		Enabled = if withToggle then options.Enabled == true else nil,
		ToggleText = options.ToggleText or "Enabled",
		ShowValue = options.ShowValue == true,
		MaxVisible = options.MaxVisible or 8,
	}, Dropdown)

	if dropdown.Multi then
		dropdown.Value = {}
		local default = options.Default
		if type(default) == "string" then
			default = { default }
		end
		if type(default) == "table" then
			for key, value in default do
				if type(key) == "number" then
					dropdown.Value[value] = true
				elseif value == true then
					dropdown.Value[key] = true
				end
			end
		end
	else
		local default = options.Default
		if type(default) == "number" then
			default = dropdown.Values[default]
		end
		if default == nil and not dropdown.AllowNull then
			default = dropdown.Values[1]
		end
		dropdown.Value = default
	end

	local frame = container:_Row(50, withToggle and "DropdownToggle" or "Dropdown")
	local label = New("TextLabel", {
		Text = dropdown.Text,
		TextSize = 13,
		TextColor3 = Palette.TextSub,
		Size = UDim2.new(1, 0, 0, 18),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = frame,
	})
	local box = New("TextButton", {
		BackgroundTransparency = 0,
		Position = UDim2.fromOffset(0, 22),
		Size = UDim2.new(1, 0, 0, 28),
		Parent = frame,
		Corner(3),
	})
	lib:Paint(box, { BackgroundColor3 = "Element" })
	local hovered = false
	dropdown.Stroke = lib:Stroke(box, function(C)
		return dropdown._open and C.TextDim or (hovered and C.BorderLight or C.Border)
	end)
	box.MouseEnter:Connect(function()
		hovered = true
		lib:Repaint(dropdown.Stroke, 0.12)
	end)
	box.MouseLeave:Connect(function()
		hovered = false
		lib:Repaint(dropdown.Stroke, 0.12)
	end)

	local textX = 10
	if withToggle then
		local check = New("TextButton", {
			BackgroundTransparency = 0,
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 8, 0.5, 0),
			Size = UDim2.fromOffset(14, 14),
			ZIndex = 2,
			Parent = box,
			Corner(3),
		})
		lib:Paint(check, {
			BackgroundColor3 = function(C)
				return dropdown.Enabled and C.Accent or C.Hover
			end,
		})
		dropdown.CheckStroke = lib:Stroke(check, function(C)
			return dropdown.Enabled and C.Accent or C.BorderLight
		end)
		dropdown.CheckGlow = lib:AddGlow(check, { Layers = 5, Spread = 1.6, Alpha = 0.1, On = dropdown.Enabled })
		check.MouseButton1Click:Connect(function()
			dropdown:SetEnabled(not dropdown.Enabled)
		end)
		dropdown.Check = check
		textX = 31
	end

	dropdown.ValueLabel = New("TextLabel", {
		Position = UDim2.fromOffset(textX, 0),
		Size = UDim2.new(1, -(textX + 28), 1, 0),
		FontFace = lib.Fonts.SemiBold,
		TextSize = 12,
		TextColor3 = Palette.TextBright,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = box,
	})
	dropdown.Arrow = lib:_Arrow(box)
	dropdown.Frame, dropdown.Label, dropdown.Box, dropdown.Instance = frame, label, box, box

	box.MouseButton1Click:Connect(function()
		dropdown:OpenList()
	end)

	dropdown:_Render()
	lib:_Register(dropdown, flag, withToggle and "DropdownToggle" or "Dropdown", options)
	if options.Tooltip then
		lib:_Tooltip(frame, options.Tooltip)
	end
	return dropdown
end

function Elements:AddDropdown(flag, options)
	flag, options = Args(flag, options)
	return self.Library:_BuildDropdown(self, flag, options, false)
end

function Elements:AddDropdownToggle(flag, options)
	flag, options = Args(flag, options)
	return self.Library:_BuildDropdown(self, flag, options, true)
end

--------------------------------------------------------------------------------
-- selector (segmented control, "droplet selector")
--------------------------------------------------------------------------------

local Selector = Class(BaseElement)

function Selector:_Render(instant)
	local lib = self.Library
	local index = table.find(self.Values, self.Value) or 1
	local goal = UDim2.new((index - 1) / #self.Values, 2, 0, 2)
	if instant then
		self.Indicator.Position = goal
	else
		Tween(self.Indicator, 0.18, { Position = goal })
	end
	for value, button in self.Buttons do
		local selected = value == self.Value
		button.FontFace = selected and lib.Fonts.SemiBold or lib.Fonts.Medium
		button.TextColor3 = selected and Palette.TextBright or Palette.TextSub
	end
end

function Selector:SetValue(value, silent)
	if type(value) == "number" then
		value = self.Values[value]
	end
	if value == nil or not table.find(self.Values, value) then
		return
	end
	local changed = value ~= self.Value
	self.Value = value
	self:_Render()
	if changed then
		if silent then
			self:_Silent()
		else
			self:_Fire(value)
		end
	end
end

function Selector:Serialize()
	return { T = "Selector", V = self.Value }
end

function Selector:Deserialize(data)
	if type(data) == "table" then
		self:SetValue(data.V)
	end
end

function Elements:AddSelector(flag, options)
	flag, options = Args(flag, options)
	local lib = self.Library
	local selector = setmetatable({
		Library = lib,
		Values = table.clone(options.Values or { "Low", "Medium", "High" }),
		Text = options.Text or "Selector",
		Callback = options.Callback,
		Container = self,
		Inline = options.Inline == true,
		Buttons = {},
	}, Selector)
	local default = options.Default
	if type(default) == "number" then
		default = selector.Values[default]
	end
	selector.Value = default or selector.Values[1]

	local count = #selector.Values
	local frame, segment
	if selector.Inline then
		frame = self:_Row(25, "Selector")
		New("TextLabel", {
			Text = selector.Text,
			TextSize = 12,
			TextColor3 = Palette.TextSub,
			Size = UDim2.fromScale(1, 1),
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = frame,
		})
		segment = New("Frame", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.fromScale(1, 0.5),
			Size = UDim2.fromOffset((options.ItemWidth or 48) * count + 4, 24),
			Parent = frame,
			Corner(3),
		})
	else
		frame = self:_Row(44, "Selector")
		New("TextLabel", {
			Text = selector.Text,
			TextSize = 13,
			TextColor3 = Palette.TextSub,
			Size = UDim2.new(1, 0, 0, 16),
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = frame,
		})
		segment = New("Frame", {
			Position = UDim2.fromOffset(0, 19),
			Size = UDim2.new(1, 0, 0, 25),
			Parent = frame,
			Corner(3),
		})
	end
	lib:Paint(segment, { BackgroundColor3 = "Group" })
	lib:Stroke(segment, "Border")
	selector.Indicator = New("Frame", { Size = UDim2.new(1 / count, -4, 1, -4), Parent = segment, Corner(3) })
	lib:Paint(selector.Indicator, { BackgroundColor3 = "Hover" })
	lib:Stroke(selector.Indicator, "BorderLight")
	for index, value in selector.Values do
		local button = New("TextButton", {
			Text = tostring(value),
			TextSize = 12,
			Position = UDim2.fromScale((index - 1) / count, 0),
			Size = UDim2.fromScale(1 / count, 1),
			ZIndex = 2,
			Parent = segment,
		})
		button.MouseEnter:Connect(function()
			if value ~= selector.Value then
				button.TextColor3 = Palette.Text
			end
		end)
		button.MouseLeave:Connect(function()
			button.TextColor3 = value == selector.Value and Palette.TextBright or Palette.TextSub
		end)
		button.MouseButton1Click:Connect(function()
			selector:SetValue(value)
		end)
		selector.Buttons[value] = button
	end
	selector.Frame, selector.Instance = frame, segment
	selector:_Render(true)
	lib:_Register(selector, flag, "Selector", options)
	if options.Tooltip then
		lib:_Tooltip(frame, options.Tooltip)
	end
	return selector
end
Elements.AddDroplet = Elements.AddSelector
Elements.AddSegmented = Elements.AddSelector

--------------------------------------------------------------------------------
-- list box
--------------------------------------------------------------------------------

local ListBox = Class(BaseElement)

function ListBox:_FlagValue()
	return self.Value
end

function ListBox:_Rebuild()
	local lib = self.Library
	for _, child in self.Scroll:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	self.Empty.Visible = #self.Values == 0
	for index, value in self.Values do
		local selected = self.Multi and self.Value[value] == true or (not self.Multi and self.Value == value)
		local item = New("TextButton", {
			Text = tostring(value),
			TextSize = 12,
			TextColor3 = selected and Palette.TextBright or Palette.TextSub,
			TextXAlignment = Enum.TextXAlignment.Left,
			BackgroundTransparency = selected and 0 or 1,
			Size = UDim2.new(1, 0, 0, 22),
			LayoutOrder = index,
			Parent = self.Scroll,
			Corner(3),
			Padding(0, 8, 0, 8),
		})
		lib:Paint(item, { BackgroundColor3 = "Hover" })
		item.MouseEnter:Connect(function()
			if item.BackgroundTransparency == 1 then
				item.TextColor3 = Palette.Text
			end
		end)
		item.MouseLeave:Connect(function()
			if item.BackgroundTransparency == 1 then
				item.TextColor3 = Palette.TextSub
			end
		end)
		item.MouseButton1Click:Connect(function()
			if self.Multi then
				self.Value[value] = not self.Value[value] or nil
			else
				self.Value = if self.Value == value then nil else value
			end
			self:_Rebuild()
			self:_Fire(self.Value)
		end)
	end
end

function ListBox:SetValues(values)
	self.Values = table.clone(values or {})
	self:_Rebuild()
end

function ListBox:AddValue(value)
	table.insert(self.Values, value)
	self:_Rebuild()
end

function ListBox:RemoveValue(value)
	local index = table.find(self.Values, value)
	if index then
		table.remove(self.Values, index)
	end
	self:_Rebuild()
end

function ListBox:Clear()
	self.Values = {}
	self.Value = self.Multi and {} or nil
	self:_Rebuild()
end

function ListBox:SetValue(value, silent)
	if self.Multi then
		local map = {}
		for _, item in (type(value) == "table" and value or {}) do
			map[item] = true
		end
		self.Value = map
	else
		self.Value = value
	end
	self:_Rebuild()
	if silent then
		self:_Silent()
	else
		self:_Fire(self.Value)
	end
end

function ListBox:Serialize()
	if self.Multi then
		local list = {}
		for key in self.Value do
			table.insert(list, key)
		end
		return { T = "ListBox", V = list }
	end
	return { T = "ListBox", V = self.Value }
end

function ListBox:Deserialize(data)
	if type(data) == "table" then
		self:SetValue(data.V)
	end
end

function Elements:AddListBox(flag, options)
	flag, options = Args(flag, options)
	local lib = self.Library
	local listbox = setmetatable({
		Library = lib,
		Values = table.clone(options.Values or {}),
		Multi = options.Multi == true,
		Callback = options.Callback,
		Container = self,
	}, ListBox)
	listbox.Value = listbox.Multi and {} or options.Default

	local frame = self:_Row(options.Height or 196, "ListBox")
	local background = New("Frame", { Size = UDim2.fromScale(1, 1), Parent = frame, Corner(3) })
	lib:Paint(background, { BackgroundColor3 = "Group" })
	lib:Stroke(background, "Border")
	local scroll = New("ScrollingFrame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(4, 4),
		Size = UDim2.new(1, -8, 1, -8),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 2,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Parent = background,
		List({ Padding = UDim.new(0, 2) }),
	})
	lib:Paint(scroll, { ScrollBarImageColor3 = "BorderLight" })
	listbox.Empty = New("TextLabel", {
		Text = options.Placeholder or "",
		TextSize = 12,
		TextColor3 = Palette.TextDim,
		Size = UDim2.fromScale(1, 1),
		Parent = background,
	})
	listbox.Frame, listbox.Scroll, listbox.Instance = frame, scroll, background
	listbox:_Rebuild()
	lib:_Register(listbox, flag, "ListBox", options)
	return listbox
end

--------------------------------------------------------------------------------
-- hitparts (body diagram)
--------------------------------------------------------------------------------

local Hitparts = Class(BaseElement)

local HITPART_LAYOUT = {
	{ "Head", 75, 10, 60, 58 },
	{ "UpperTorso", 54, 70, 102, 52 },
	{ "LowerTorso", 54, 123, 102, 54 },
	{ "LeftArm", 1, 71, 51, 104 },
	{ "RightArm", 158, 71, 51, 104 },
	{ "LeftLeg", 55, 180, 48, 106 },
	{ "RightLeg", 107, 180, 48, 106 },
}

function Hitparts:_FlagValue()
	return self.Value
end

function Hitparts:GetSelected()
	local list = {}
	for _, layout in HITPART_LAYOUT do
		if self.Value[layout[1]] then
			table.insert(list, layout[1])
		end
	end
	return list
end

function Hitparts:_Render()
	for _, part in self.Parts do
		self.Library:Repaint(part.Button, 0.15)
		self.Library:Repaint(part.Stroke, 0.15)
		part.Stroke.Thickness = self.Priority[part.Name] and 2 or 1
		part.Dot.Visible = self.Priority[part.Name] == true
	end
end

function Hitparts:SetValue(list, silent)
	local map = {}
	for key, value in (list or {}) do
		if type(key) == "number" then
			map[value] = true
		elseif value == true then
			map[key] = true
		end
	end
	self.Value = map
	self:_Render()
	if silent then
		self:_Silent()
	else
		self:_Fire(self.Value)
	end
end

function Hitparts:SetPriority(list)
	local map = {}
	for key, value in (list or {}) do
		if type(key) == "number" then
			map[value] = true
		elseif value == true then
			map[key] = true
		end
	end
	self.Priority = map
	self:_Render()
	SafeCall(self.PriorityCallback, self.Priority)
end

function Hitparts:Serialize()
	local priority = {}
	for name in self.Priority do
		table.insert(priority, name)
	end
	return { T = "Hitparts", S = self:GetSelected(), P = priority }
end

function Hitparts:Deserialize(data)
	if type(data) ~= "table" then
		return
	end
	self.Priority = {}
	for _, name in (data.P or {}) do
		self.Priority[name] = true
	end
	self:SetValue(data.S or {})
end

function Elements:AddHitparts(flag, options)
	flag, options = Args(flag, options)
	local lib = self.Library
	local hitparts = setmetatable({
		Library = lib,
		Value = {},
		Priority = {},
		Parts = {},
		Callback = options.Callback,
		PriorityCallback = options.PriorityCallback,
		Container = self,
	}, Hitparts)
	for _, name in (options.Default or { "Head", "UpperTorso", "LowerTorso" }) do
		hitparts.Value[name] = true
	end
	for _, name in (options.Priority or {}) do
		hitparts.Priority[name] = true
	end

	local frame = self:_Row(options.Height or 320, "Hitparts")
	for side, text in { L = "L", R = "R" } do
		New("TextLabel", {
			Text = text,
			FontFace = lib.Fonts.Bold,
			TextSize = 13,
			TextColor3 = Palette.TextSub,
			AnchorPoint = Vector2.new(side == "L" and 0 or 1, 0),
			Position = side == "L" and UDim2.fromOffset(6, 15) or UDim2.new(1, -7, 0, 15),
			Size = UDim2.fromOffset(12, 16),
			Parent = frame,
		})
	end
	local figure = New("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.new(0, 210, 1, 0),
		Parent = frame,
	})
	for _, layout in HITPART_LAYOUT do
		local name = layout[1]
		local hovered = false
		local button = New("TextButton", {
			Name = name,
			Position = UDim2.fromOffset(layout[2], layout[3]),
			Size = UDim2.fromOffset(layout[4], layout[5]),
			BackgroundTransparency = 0,
			Parent = figure,
			Corner(5),
		})
		lib:Paint(button, {
			BackgroundColor3 = function(C)
				return hitparts.Value[name] and C.Accent or C.Element
			end,
		})
		local stroke = New("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = button })
		lib:Paint(stroke, {
			Color = function(C)
				if hitparts.Priority[name] then
					return Palette.TextBright
				end
				if hitparts.Value[name] then
					return C.Accent
				end
				return hovered and C.BorderLight or C.Border
			end,
		})
		local dot = New("Frame", {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -4, 0, 4),
			Size = UDim2.fromOffset(5, 5),
			BackgroundColor3 = Palette.TextBright,
			Visible = false,
			Parent = button,
			Corner(UDim.new(1, 0)),
		})
		button.MouseEnter:Connect(function()
			hovered = true
			lib:Repaint(stroke, 0.1)
		end)
		button.MouseLeave:Connect(function()
			hovered = false
			lib:Repaint(stroke, 0.1)
		end)
		button.MouseButton1Click:Connect(function()
			hitparts.Value[name] = not hitparts.Value[name] or nil
			hitparts:_Render()
			hitparts:_Fire(hitparts.Value)
		end)
		button.MouseButton2Click:Connect(function()
			hitparts.Priority[name] = not hitparts.Priority[name] or nil
			hitparts:_Render()
			SafeCall(hitparts.PriorityCallback, hitparts.Priority)
		end)
		table.insert(hitparts.Parts, { Name = name, Button = button, Stroke = stroke, Dot = dot })
	end
	hitparts.Frame, hitparts.Instance = frame, figure
	hitparts:_Render()
	lib:_Register(hitparts, flag, "Hitparts", options)
	return hitparts
end

--------------------------------------------------------------------------------
-- esp preview (viewport with a live 2D overlay)
--------------------------------------------------------------------------------

local ESPPreview = Class(BaseElement)

local R6_BONES = {
	{ "Head", "Neck" },
	{ "Neck", "Pelvis" },
	{ "Neck", "LeftShoulder" },
	{ "LeftShoulder", "LeftHand" },
	{ "Neck", "RightShoulder" },
	{ "RightShoulder", "RightHand" },
	{ "Pelvis", "LeftHip" },
	{ "LeftHip", "LeftFoot" },
	{ "Pelvis", "RightHip" },
	{ "RightHip", "RightFoot" },
}
local R15_BONES = {
	{ "Head", "UpperTorso" },
	{ "UpperTorso", "LowerTorso" },
	{ "UpperTorso", "LeftUpperArm" },
	{ "LeftUpperArm", "LeftLowerArm" },
	{ "LeftLowerArm", "LeftHand" },
	{ "UpperTorso", "RightUpperArm" },
	{ "RightUpperArm", "RightLowerArm" },
	{ "RightLowerArm", "RightHand" },
	{ "LowerTorso", "LeftUpperLeg" },
	{ "LeftUpperLeg", "LeftLowerLeg" },
	{ "LeftLowerLeg", "LeftFoot" },
	{ "LowerTorso", "RightUpperLeg" },
	{ "RightUpperLeg", "RightLowerLeg" },
	{ "RightLowerLeg", "RightFoot" },
}

local function BuildDummy()
	local model = Instance.new("Model")
	model.Name = "Dummy"
	local skin = Color3.fromRGB(234, 234, 234)
	local function part(name, size, offset, color)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.CFrame = CFrame.new(offset)
		p.Color = color
		p.Anchored = true
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Material = Enum.Material.SmoothPlastic
		p.Parent = model
		return p
	end
	local root = part("HumanoidRootPart", Vector3.new(2, 2, 1), Vector3.new(0, 0, 0), skin)
	root.Transparency = 1
	part("Torso", Vector3.new(2, 2, 1), Vector3.new(0, 0, 0), Color3.fromRGB(52, 142, 209))
	local head = part("Head", Vector3.new(2, 1, 1), Vector3.new(0, 1.5, 0), skin)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Head
	mesh.Scale = Vector3.new(1.25, 1.25, 1.25)
	mesh.Parent = head
	local face = Instance.new("Decal")
	face.Texture = "rbxasset://textures/face.png"
	face.Face = Enum.NormalId.Front
	face.Parent = head
	part("Left Arm", Vector3.new(1, 2, 1), Vector3.new(-1.5, 0, 0), skin)
	part("Right Arm", Vector3.new(1, 2, 1), Vector3.new(1.5, 0, 0), skin)
	part("Left Leg", Vector3.new(1, 2, 1), Vector3.new(-0.5, -2, 0), Color3.fromRGB(163, 162, 165))
	part("Right Leg", Vector3.new(1, 2, 1), Vector3.new(0.5, -2, 0), Color3.fromRGB(163, 162, 165))
	model.PrimaryPart = root
	return model
end

local function CloneCharacter()
	local character = LocalPlayer and LocalPlayer.Character
	local clone
	if character then
		pcall(function()
			local archivable = character.Archivable
			character.Archivable = true
			clone = character:Clone()
			character.Archivable = archivable
		end)
	end
	if not clone or not clone:FindFirstChild("HumanoidRootPart") then
		if clone then
			clone:Destroy()
		end
		return BuildDummy()
	end
	for _, descendant in clone:GetDescendants() do
		if
			descendant:IsA("LuaSourceContainer")
			or descendant:IsA("Sound")
			or descendant:IsA("ForceField")
			or descendant:IsA("BillboardGui")
		then
			descendant:Destroy()
		elseif descendant:IsA("BasePart") then
			descendant.Anchored = true
		end
	end
	local humanoid = clone:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
	clone.PrimaryPart = clone:FindFirstChild("HumanoidRootPart")
	return clone
end

function ESPPreview:_Project(world)
	local camera = self.Camera
	local relative = camera.CFrame:PointToObjectSpace(world)
	local depth = math.max(-relative.Z, 0.01)
	local size = self.Overlay.AbsoluteSize / self.Library.Scale
	if size.X <= 0 or size.Y <= 0 then
		return Vector2.zero
	end
	local tanY = math.tan(math.rad(camera.FieldOfView) / 2)
	local aspect = size.X / size.Y
	local ndcX = (relative.X / depth) / (tanY * aspect)
	local ndcY = (relative.Y / depth) / tanY
	return Vector2.new((ndcX + 1) / 2 * size.X, (1 - ndcY) / 2 * size.Y)
end

function ESPPreview:_Joints()
	local model = self.Model
	local points = {}
	if model:FindFirstChild("UpperTorso") then
		for _, part in model:GetChildren() do
			if part:IsA("BasePart") then
				points[part.Name] = part.Position
			end
		end
		return points, R15_BONES
	end
	local torso = model:FindFirstChild("Torso")
	local head = model:FindFirstChild("Head")
	if not torso or not head then
		return points, {}
	end
	local function limb(name, top)
		local p = model:FindFirstChild(name)
		if not p then
			return torso.Position
		end
		return (p.CFrame * CFrame.new(0, top and 0.8 or -0.9, 0)).Position
	end
	points.Head = head.Position
	points.Neck = (torso.CFrame * CFrame.new(0, 1, 0)).Position
	points.Pelvis = (torso.CFrame * CFrame.new(0, -1, 0)).Position
	points.LeftShoulder = limb("Left Arm", true)
	points.LeftHand = limb("Left Arm", false)
	points.RightShoulder = limb("Right Arm", true)
	points.RightHand = limb("Right Arm", false)
	points.LeftHip = limb("Left Leg", true)
	points.LeftFoot = limb("Left Leg", false)
	points.RightHip = limb("Right Leg", true)
	points.RightFoot = limb("Right Leg", false)
	return points, R6_BONES
end

function ESPPreview:Layout()
	if not self.Model or not self.Model.Parent then
		return
	end
	local o = self.Options
	local center, height = self.Center, self.Height
	local top = self:_Project(center + Vector3.new(0, height / 2, 0))
	local bottom = self:_Project(center - Vector3.new(0, height / 2, 0))
	local boxHeight = bottom.Y - top.Y
	local boxWidth = boxHeight * 0.65
	local left = top.X - boxWidth / 2
	local right = left + boxWidth

	self.Box.Visible = o.Box
	self.Box.Position = UDim2.fromOffset(math.floor(left), math.floor(top.Y))
	self.Box.Size = UDim2.fromOffset(math.floor(boxWidth), math.floor(boxHeight))
	self.BoxStroke.Color = self.Colors.Box

	self.HealthBar.Visible = o.HealthBar
	self.HealthBar.Position = UDim2.fromOffset(math.floor(left) - 6, math.floor(top.Y))
	self.HealthBar.Size = UDim2.fromOffset(2, math.floor(boxHeight))
	self.HealthFill.Size = UDim2.fromScale(1, math.clamp(self.Health, 0, 1))
	self.HealthFill.BackgroundColor3 = self.Colors.HealthBar
		or Color3.fromRGB(255, 70, 70):Lerp(Color3.fromRGB(90, 230, 110), self.Health)

	self.NameLabel.Visible = o.Name
	self.NameLabel.Text = self.NameText
	self.NameLabel.TextColor3 = self.Colors.Name
	self.NameLabel.Position = UDim2.fromOffset(math.floor(top.X), math.floor(top.Y) - 2)

	self.FlagsFrame.Visible = o.Flags
	self.FlagsFrame.Position = UDim2.fromOffset(math.floor(right) + 5, math.floor(top.Y) - 2)

	self.DistanceLabel.Visible = o.Distance
	self.DistanceLabel.Text = self.DistanceText
	self.DistanceLabel.Position = UDim2.fromOffset(math.floor(top.X), math.floor(bottom.Y) + 2)
	self.WeaponLabel.Visible = o.Weapon
	self.WeaponLabel.Text = self.WeaponText
	self.WeaponLabel.Position =
		UDim2.fromOffset(math.floor(top.X), math.floor(bottom.Y) + (o.Distance and 18 or 2))

	for _, line in self.Lines do
		line:Destroy()
	end
	table.clear(self.Lines)
	if o.Skeleton then
		local points, bones = self:_Joints()
		for _, bone in bones do
			local a, b = points[bone[1]], points[bone[2]]
			if a and b then
				local p1, p2 = self:_Project(a), self:_Project(b)
				local delta = p2 - p1
				table.insert(
					self.Lines,
					New("Frame", {
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.fromOffset((p1.X + p2.X) / 2, (p1.Y + p2.Y) / 2),
						Size = UDim2.fromOffset(delta.Magnitude, 1),
						Rotation = math.deg(math.atan2(delta.Y, delta.X)),
						BackgroundColor3 = self.Colors.Skeleton,
						Parent = self.Overlay,
					})
				)
			end
		end
	end
end

function ESPPreview:Redraw()
	if self.Model then
		self.Model:Destroy()
	end
	local model = CloneCharacter()
	model:PivotTo(CFrame.new(0, 0, 0))
	model.Parent = self.Viewport
	self.Model = model
	local cf, size = model:GetBoundingBox()
	self.Center = cf.Position
	self.Height = math.min(size.Y, 7.5)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.MaxHealth > 0 then
		self.Health = math.clamp(humanoid.Health / humanoid.MaxHealth, 0, 1)
	end
	local distance = self.Height / (2 * 0.42 * math.tan(math.rad(self.Camera.FieldOfView) / 2))
	self.Camera.CFrame = CFrame.lookAt(self.Center + Vector3.new(0, 0, -distance), self.Center)
	self:Layout()
end

function ESPPreview:SetOption(name, enabled)
	self.Options[name] = enabled == true
	self:Layout()
end

function ESPPreview:SetColor(name, color)
	self.Colors[name] = color
	self:Layout()
end

function ESPPreview:SetFlags(list)
	self.FlagsList = list or {}
	for _, child in self.FlagsFrame:GetChildren() do
		if child:IsA("TextLabel") then
			child:Destroy()
		end
	end
	for index, text in self.FlagsList do
		New("TextLabel", {
			Text = tostring(text),
			FontFace = self.Library.Fonts.ESPBold,
			TextSize = 11,
			TextColor3 = Palette.White,
			TextStrokeTransparency = 0.6,
			Size = UDim2.fromOffset(0, 13),
			AutomaticSize = Enum.AutomaticSize.X,
			TextXAlignment = Enum.TextXAlignment.Left,
			LayoutOrder = index,
			Parent = self.FlagsFrame,
		})
	end
end

function ESPPreview:SetName(text)
	self.NameText = tostring(text)
	self:Layout()
end

function ESPPreview:SetDistance(text)
	self.DistanceText = tostring(text)
	self:Layout()
end

function ESPPreview:SetWeapon(text)
	self.WeaponText = tostring(text)
	self:Layout()
end

function ESPPreview:SetHealth(fraction)
	self.Health = math.clamp(tonumber(fraction) or 1, 0, 1)
	self:Layout()
end

function Elements:AddESPPreview(options)
	options = options or {}
	local lib = self.Library
	local preview = setmetatable({
		Library = lib,
		Options = {
			Box = true,
			HealthBar = false,
			Name = true,
			Skeleton = false,
			Flags = true,
			Distance = true,
			Weapon = true,
		},
		Colors = {
			Box = Palette.White,
			Skeleton = Palette.White,
			Name = Palette.White,
		},
		NameText = options.Name or (LocalPlayer and LocalPlayer.Name or "Player"),
		DistanceText = options.Distance or "[3m]",
		WeaponText = options.Weapon or "SSG 08",
		Health = 1,
		Lines = {},
		Listeners = {},
		Container = self,
	}, ESPPreview)
	for key, value in (options.Options or {}) do
		preview.Options[key] = value
	end
	for key, value in (options.Colors or {}) do
		preview.Colors[key] = value
	end

	local frame = self:_Row(options.Height or 328, "ESPPreview")
	local background = New("Frame", { Size = UDim2.fromScale(1, 1), Parent = frame, Corner(3) })
	lib:Paint(background, { BackgroundColor3 = "Group" })
	lib:Stroke(background, "Border")
	local viewport = New("ViewportFrame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Ambient = Color3.fromRGB(190, 190, 190),
		LightColor = Color3.fromRGB(150, 150, 150),
		LightDirection = Vector3.new(-0.3, -0.4, 1),
		Parent = background,
	})
	local camera = New("Camera", { FieldOfView = 30, Parent = viewport })
	viewport.CurrentCamera = camera
	local overlay = New("Frame", {
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 2,
		Parent = background,
	})

	preview.Box = New("Frame", { BackgroundTransparency = 1, Parent = overlay })
	preview.BoxStroke = New("UIStroke", { Color = Palette.White, Parent = preview.Box })
	preview.HealthBar = New("Frame", { BackgroundColor3 = Palette.Black, Parent = overlay })
	New("UIStroke", { Color = Palette.Black, Parent = preview.HealthBar })
	preview.HealthFill = New("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Parent = preview.HealthBar,
	})
	local function text(size, bold)
		return New("TextLabel", {
			FontFace = bold and lib.Fonts.ESPBold or lib.Fonts.ESP,
			TextSize = size,
			TextColor3 = Palette.White,
			TextStrokeTransparency = 0.7,
			AnchorPoint = Vector2.new(0.5, 0),
			Size = UDim2.fromOffset(0, size + 2),
			AutomaticSize = Enum.AutomaticSize.X,
			Parent = overlay,
		})
	end
	preview.NameLabel = text(15)
	preview.NameLabel.AnchorPoint = Vector2.new(0.5, 1)
	preview.DistanceLabel = text(13)
	preview.WeaponLabel = text(13)
	preview.FlagsFrame = New("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(0, 0),
		AutomaticSize = Enum.AutomaticSize.XY,
		Parent = overlay,
		List({ Padding = UDim.new(0, 1) }),
	})

	preview.Frame, preview.Viewport, preview.Camera, preview.Overlay, preview.Instance =
		frame, viewport, camera, overlay, background
	preview.Library = lib
	preview:SetFlags(options.Flags or { "Label", "Label", "Label", "Label", "Label" })
	overlay:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		preview:Layout()
	end)
	task.spawn(function()
		preview:Redraw()
	end)
	return preview
end

--------------------------------------------------------------------------------
-- watermark & keybind list
--------------------------------------------------------------------------------

function Library:_CreateWatermark(parent, title)
	local watermark = New("Frame", {
		Name = "Watermark",
		Position = UDim2.fromOffset(0, -33),
		Size = UDim2.fromOffset(0, 30),
		AutomaticSize = Enum.AutomaticSize.X,
		Parent = parent,
		Corner(3),
	})
	self:Paint(watermark, { BackgroundColor3 = "Base" })
	self:Stroke(watermark, "Border")
	self:AccentLine(watermark)

	local row = New("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(0, 1),
		AutomaticSize = Enum.AutomaticSize.X,
		Parent = watermark,
		Padding(0, 9, 0, 10),
		List({
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
		}),
	})
	local dot = New("Frame", { Size = UDim2.fromOffset(5, 5), LayoutOrder = 1, Parent = row, Corner(1) })
	self:Paint(dot, { BackgroundColor3 = "Accent" })
	self:AddGlow(dot, { Layers = 5, Spread = 1.6, Alpha = 0.12 })

	local order = 1
	local function label(text, font, size, color, left)
		order += 1
		return New("TextLabel", {
			Text = text,
			FontFace = font,
			TextSize = size,
			TextColor3 = color,
			RichText = true,
			Size = UDim2.fromOffset(0, 30),
			AutomaticSize = Enum.AutomaticSize.X,
			LayoutOrder = order,
			Parent = row,
			Padding(0, 0, 0, left or 0),
		})
	end
	local function separator()
		order += 1
		local holder = New("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(19, 14),
			LayoutOrder = order,
			Parent = row,
		})
		New("Frame", {
			Position = UDim2.fromOffset(9, 0),
			Size = UDim2.fromOffset(2, 13),
			BackgroundColor3 = Palette.TextBright,
			BackgroundTransparency = 0.08,
			Parent = holder,
		})
	end
	local muted = Palette.TextMuted:ToHex()
	local titleLabel = label(Escape(title), self.Fonts.Bold, 12, Palette.TextBright, 8)
	label(Escape(LocalPlayer and LocalPlayer.Name or "player"), self.Fonts.SemiBold, 12, Palette.TextBright, 10)
	separator()
	local ping = label("", self.Fonts.Bold, 12, Palette.TextBright)
	separator()
	local fps = label("", self.Fonts.Bold, 12, Palette.TextBright)
	separator()
	local clock = label("", self.Fonts.Medium, 12, Palette.TextSub)

	local function metric(value, unit)
		return string.format('%d<font size="11" color="#%s" weight="medium"> %s</font>', value, muted, unit)
	end
	local frames, last = 0, os.clock()
	local function getPing()
		local ok, value = pcall(function()
			return Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
		end)
		if ok and value then
			return value
		end
		local okPing, seconds = pcall(function()
			return LocalPlayer:GetNetworkPing()
		end)
		return okPing and seconds * 1000 or 0
	end
	ping.Text = metric(math.floor(getPing()), "ms")
	fps.Text = metric(60, "fps")
	clock.Text = os.date("%H:%M")
	self:Connect(RunService.RenderStepped, function()
		frames += 1
		local now = os.clock()
		if now - last >= 0.5 then
			fps.Text = metric(math.floor(frames / (now - last) + 0.5), "fps")
			ping.Text = metric(math.floor(getPing()), "ms")
			clock.Text = os.date("%H:%M")
			frames, last = 0, now
		end
	end)

	self.Watermark = watermark
	self.WatermarkTitle = titleLabel
	return watermark
end

function Library:SetWatermarkVisible(visible)
	self.WatermarkEnabled = visible == true
	if self.Watermark then
		self.Watermark.Visible = self.WatermarkEnabled
	end
end

function Library:SetWatermarkTitle(text)
	if self.WatermarkTitle then
		self.WatermarkTitle.Text = Escape(text)
	end
end

function Library:_CreateKeybindList(parent)
	local frame = New("Frame", {
		Name = "Keybinds",
		Position = UDim2.new(1, 5, 0, 0),
		Size = UDim2.fromOffset(0, 0),
		AutomaticSize = Enum.AutomaticSize.XY,
		Parent = parent,
		Corner(3),
		New("UISizeConstraint", { MinSize = Vector2.new(89, 30) }),
	})
	self:Paint(frame, { BackgroundColor3 = "Base" })
	self:Stroke(frame, "Border")
	self:AccentLine(frame)
	local column = New("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(0, 0),
		AutomaticSize = Enum.AutomaticSize.XY,
		Parent = frame,
		List({}),
	})
	local header = New("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(0, 30),
		AutomaticSize = Enum.AutomaticSize.X,
		LayoutOrder = 1,
		Parent = column,
		Padding(0, 8, 0, 10),
		List({
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 8),
		}),
	})
	local dot = New("Frame", { Size = UDim2.fromOffset(5, 5), LayoutOrder = 1, Parent = header, Corner(1) })
	self:Paint(dot, { BackgroundColor3 = "Accent" })
	self:AddGlow(dot, { Layers = 5, Spread = 1.6, Alpha = 0.12 })
	New("TextLabel", {
		Text = "keybinds",
		FontFace = self.Fonts.Bold,
		TextSize = 12,
		TextColor3 = Palette.TextBright,
		Size = UDim2.fromOffset(0, 30),
		AutomaticSize = Enum.AutomaticSize.X,
		LayoutOrder = 2,
		Parent = header,
	})
	self.KeybindEntries = New("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(0, 0),
		AutomaticSize = Enum.AutomaticSize.XY,
		LayoutOrder = 2,
		Visible = false,
		Parent = column,
		Padding(0, 10, 8, 10),
		List({ Padding = UDim.new(0, 2) }),
	})
	self.KeybindList = frame
	return frame
end

function Library:_RefreshKeybindList()
	local entries = self.KeybindEntries
	if not entries then
		return
	end
	for _, child in entries:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local count = 0
	for _, keybind in self.Keybinds do
		local owner = keybind.Owner
		if
			keybind.Key ~= "None"
			and not keybind.NoList
			and keybind.Active
			and (not owner or owner.Value)
		then
			count += 1
			local row = New("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(0, 18),
				AutomaticSize = Enum.AutomaticSize.X,
				LayoutOrder = count,
				Parent = entries,
				List({
					FillDirection = Enum.FillDirection.Horizontal,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					Padding = UDim.new(0, 14),
				}),
			})
			New("TextLabel", {
				Text = keybind.Text or (owner and owner.Text) or "keybind",
				TextSize = 12,
				TextColor3 = Palette.Text,
				Size = UDim2.fromOffset(0, 18),
				AutomaticSize = Enum.AutomaticSize.X,
				LayoutOrder = 1,
				Parent = row,
			})
			New("TextLabel", {
				Text = "[" .. DisplayKey(keybind.Key) .. "]" .. (keybind.Mode ~= "Toggle" and (" " .. keybind.Mode:lower()) or ""),
				TextSize = 12,
				TextColor3 = Palette.TextSub,
				Size = UDim2.fromOffset(0, 18),
				AutomaticSize = Enum.AutomaticSize.X,
				LayoutOrder = 2,
				Parent = row,
			})
		end
	end
	entries.Visible = count > 0
end

function Library:SetKeybindListVisible(visible)
	self.KeybindListEnabled = visible == true
	if self.KeybindList then
		self.KeybindList.Visible = self.KeybindListEnabled
	end
end

--------------------------------------------------------------------------------
-- overlays: dim, notifications, prompt, highlight
--------------------------------------------------------------------------------

function Library:_ShowDim(show, onClick)
	local dim = self.Dim
	if not dim then
		return
	end
	if show then
		self._dimCount += 1
		self._dimClick = onClick
		dim.Visible = true
		Tween(dim, 0.2, { BackgroundTransparency = 0.5 })
	else
		self._dimCount = math.max(self._dimCount - 1, 0)
		if self._dimCount == 0 then
			self._dimClick = nil
			local tween = Tween(dim, 0.2, { BackgroundTransparency = 1 })
			tween.Completed:Once(function()
				if self._dimCount == 0 then
					dim.Visible = false
				end
			end)
		end
	end
end

function Library:Notify(options, duration)
	if type(options) == "string" then
		options = { Content = options, Duration = duration }
	end
	options = options or {}
	local holder = self.NotifyHolder
	if not holder then
		return
	end
	duration = options.Duration or 4
	self._notifyOrder += 1
	local root = New("CanvasGroup", {
		Name = "Notification",
		BackgroundTransparency = 1,
		GroupTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = self._notifyOrder,
		Parent = holder,
		Padding(1),
	})
	local frame = New("Frame", {
		Position = UDim2.fromOffset(28, 0),
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Parent = root,
		Corner(4),
	})
	self:Paint(frame, { BackgroundColor3 = "Base" })
	self:Stroke(frame, "Border")
	self:AccentLine(frame, { Glow = true })
	local content = New("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Parent = frame,
		Padding(12, 12, 14, 12),
		List({ Padding = UDim.new(0, 3) }),
	})
	New("TextLabel", {
		Text = options.Title or self.WindowTitle or "syn",
		FontFace = self.Fonts.Bold,
		TextSize = 13,
		TextColor3 = Palette.TextBright,
		TextWrapped = true,
		Size = UDim2.new(1, 0, 0, 18),
		AutomaticSize = Enum.AutomaticSize.Y,
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = 1,
		Parent = content,
	})
	New("TextLabel", {
		Text = options.Content or options.Text or "",
		TextSize = 12,
		TextColor3 = Palette.TextSub,
		TextWrapped = true,
		RichText = options.RichText == true,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = 2,
		Parent = content,
	})
	local progress = New("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 2),
		BackgroundTransparency = 0.35,
		Parent = frame,
	})
	self:Paint(progress, { BackgroundColor3 = "Accent" })
	local dismiss = New("TextButton", { Size = UDim2.fromScale(1, 1), ZIndex = 5, Parent = frame })

	Tween(root, 0.25, { GroupTransparency = 0 })
	Tween(frame, 0.35, { Position = UDim2.fromOffset(0, 0) })
	Tween(progress, duration, { Size = UDim2.new(0, 0, 0, 2) }, Enum.EasingStyle.Linear)

	local closed = false
	local function close()
		if closed then
			return
		end
		closed = true
		Tween(frame, 0.25, { Position = UDim2.fromOffset(28, 0) })
		local tween = Tween(root, 0.25, { GroupTransparency = 1 })
		tween.Completed:Once(function()
			root:Destroy()
		end)
	end
	dismiss.MouseButton1Click:Connect(close)
	task.delay(duration, close)
	return { Close = close }
end

function Library:Prompt(options)
	options = options or {}
	if not self.PopupLayer then
		return
	end
	self:_CloseAllPopups()
	self:_ShowDim(true)
	local root = New("CanvasGroup", {
		Name = "Prompt",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 8),
		Size = UDim2.fromOffset(options.Width or 410, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		GroupTransparency = 1,
		ZIndex = 5000,
		Parent = self.PopupLayer,
		Padding(1),
	})
	local frame = New("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Parent = root,
		Corner(4),
		Padding(15, 16, 16, 16),
		List({}),
	})
	self:Paint(frame, { BackgroundColor3 = "Group" })
	self:Stroke(frame, "Border")

	local order = 0
	local function push(inst)
		order += 1
		inst.LayoutOrder = order
		inst.Parent = frame
		return inst
	end
	local function space(height)
		push(New("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, height) }))
	end
	local accent = push(New("Frame", { Size = UDim2.new(1, 0, 0, 2), Corner(1) }))
	self:Paint(accent, { BackgroundColor3 = "Accent" })
	self:AddGlow(accent, { Layers = 5, Spread = 1.6, Alpha = 0.14 })
	space(17)
	push(New("TextLabel", {
		Text = options.Title or "Confirm",
		FontFace = self.Fonts.Bold,
		TextSize = 13,
		TextColor3 = Palette.TextBright,
		Size = UDim2.new(1, 0, 0, 18),
		TextXAlignment = Enum.TextXAlignment.Left,
	}))
	space(27)
	push(New("TextLabel", {
		Text = options.Content or options.Text or "",
		TextSize = 12,
		TextColor3 = Palette.Text,
		TextWrapped = true,
		Size = UDim2.new(1, 0, 0, 18),
		AutomaticSize = Enum.AutomaticSize.Y,
		TextXAlignment = Enum.TextXAlignment.Left,
	}))
	space(8)
	local row = push(New("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 35),
		List({ FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8) }),
	}))

	local closed = false
	local function close(choice, callback)
		if closed then
			return
		end
		closed = true
		self:_ShowDim(false)
		Tween(root, 0.18, { Position = UDim2.new(0.5, 0, 0.5, 8) })
		local tween = Tween(root, 0.18, { GroupTransparency = 1 })
		tween.Completed:Once(function()
			root:Destroy()
		end)
		SafeCall(callback)
		SafeCall(options.Callback, choice)
	end

	local buttons = options.Buttons or { "Yes", "No" }
	local count = #buttons
	for index, entry in buttons do
		if type(entry) == "string" then
			entry = { Text = entry }
		end
		local primary = entry.Primary
		if primary == nil then
			primary = index == 1
		end
		local button = New("TextButton", {
			BackgroundTransparency = 0,
			Text = entry.Text,
			FontFace = primary and self.Fonts.SemiBold or self.Fonts.Medium,
			TextSize = 13,
			Size = UDim2.new(1 / count, -8 * (count - 1) / count, 1, 0),
			LayoutOrder = index,
			Parent = row,
			Corner(3),
		})
		if primary then
			self:Paint(button, { BackgroundColor3 = "Accent", TextColor3 = "AccentText" })
			self:AddGlow(button, { Layers = 5, Spread = 1.8, Alpha = 0.08 })
		else
			self:Paint(button, { BackgroundColor3 = "Element", TextColor3 = "Text" })
			self:Stroke(button, "Border")
		end
		button.MouseButton1Click:Connect(function()
			close(entry.Text, entry.Callback)
		end)
	end

	Tween(root, 0.22, { GroupTransparency = 0, Position = UDim2.fromScale(0.5, 0.5) })
	return { Close = function()
		close(nil)
	end }
end

function Library:Highlight(target, text, duration)
	local gui = ResolveGui(target)
	if not gui or not self.PopupLayer then
		return
	end
	self:_CloseAllPopups()
	local position, size = self:_ToHolder(gui)
	local ring = New("Frame", {
		Name = "Highlight",
		Position = UDim2.fromOffset(position.X - 4, position.Y - 4),
		Size = UDim2.fromOffset(size.X + 8, size.Y + 8),
		BackgroundColor3 = Palette.White,
		BackgroundTransparency = 1,
		ZIndex = 4000,
		Parent = self.PopupLayer,
		Corner(7),
	})
	local ringStroke = New("UIStroke", {
		Color = Color3.fromRGB(205, 205, 210),
		Thickness = 3,
		Transparency = 1,
		Parent = ring,
	})
	local tip = New("Frame", {
		Name = "HighlightTip",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromOffset(position.X + size.X / 2, position.Y - 6),
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,
		ZIndex = 4001,
		Parent = self.PopupLayer,
		Corner(6),
	})
	self:Paint(tip, { BackgroundColor3 = "Group" })
	local tipStroke = New("UIStroke", { Color = Color3.fromRGB(220, 220, 225), Transparency = 1, Parent = tip })
	local tipLabel = New("TextLabel", {
		Text = text or "Highlight",
		FontFace = self.Fonts.Bold,
		TextSize = 12,
		TextColor3 = Palette.TextBright,
		TextTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.XY,
		Parent = tip,
		Padding(6, 11, 6, 11),
	})

	local closed = false
	local function close()
		if closed then
			return
		end
		closed = true
		self:_ShowDim(false)
		Tween(ring, 0.2, { BackgroundTransparency = 1 })
		Tween(ringStroke, 0.2, { Transparency = 1 })
		Tween(tip, 0.2, { BackgroundTransparency = 1 })
		Tween(tipStroke, 0.2, { Transparency = 1 })
		local tween = Tween(tipLabel, 0.2, { TextTransparency = 1 })
		tween.Completed:Once(function()
			ring:Destroy()
			tip:Destroy()
		end)
	end
	self:_ShowDim(true, close)
	Tween(ring, 0.2, { BackgroundTransparency = 0.88 })
	Tween(ringStroke, 0.2, { Transparency = 0.25 })
	Tween(tip, 0.2, { BackgroundTransparency = 0 })
	Tween(tipStroke, 0.2, { Transparency = 0.2 })
	Tween(tipLabel, 0.2, { TextTransparency = 0 })
	task.delay(duration or 2.5, close)
	return { Close = close }
end

--------------------------------------------------------------------------------
-- configs
--------------------------------------------------------------------------------

function Library:_ConfigFolder()
	return self.Folder .. "/configs"
end

function Library:_EnsureFolders()
	if not (FS.isfolder and FS.makefolder) then
		return false
	end
	local ok = pcall(function()
		if not FS.isfolder(self.Folder) then
			FS.makefolder(self.Folder)
		end
		if not FS.isfolder(self:_ConfigFolder()) then
			FS.makefolder(self:_ConfigFolder())
		end
	end)
	return ok
end

function Library:SaveConfig(name)
	name = SanitizeName(name)
	if name == "" then
		return false, "invalid config name"
	end
	if not FS.writefile or not self:_EnsureFolders() then
		return false, "this executor has no file system access"
	end
	local data = {}
	for flag, option in self.Options do
		if option.Serialize and not option.NoSave then
			local ok, value = pcall(option.Serialize, option)
			if ok and value ~= nil then
				data[flag] = value
			end
		end
	end
	local ok, encoded = pcall(HttpService.JSONEncode, HttpService, data)
	if not ok then
		return false, "failed to encode config"
	end
	local written = pcall(FS.writefile, self:_ConfigFolder() .. "/" .. name .. ".json", encoded)
	return written, if written then nil else "failed to write config"
end

function Library:LoadConfig(name)
	name = SanitizeName(name)
	if not (FS.readfile and FS.isfile) then
		return false, "this executor has no file system access"
	end
	local path = self:_ConfigFolder() .. "/" .. name .. ".json"
	if name == "" or not FS.isfile(path) then
		return false, "config does not exist"
	end
	local ok, data = pcall(function()
		return HttpService:JSONDecode(FS.readfile(path))
	end)
	if not ok or type(data) ~= "table" then
		return false, "config is corrupted"
	end
	for flag, value in data do
		local option = self.Options[flag]
		if option and option.Deserialize and not option.NoSave then
			local success, err = pcall(option.Deserialize, option, value)
			if not success then
				warn("[syn ui] failed to load flag " .. tostring(flag) .. ": " .. tostring(err))
			end
		end
	end
	return true
end

function Library:DeleteConfig(name)
	name = SanitizeName(name)
	local path = self:_ConfigFolder() .. "/" .. name .. ".json"
	if not (FS.delfile and FS.isfile) or not FS.isfile(path) then
		return false, "config does not exist"
	end
	return pcall(FS.delfile, path)
end

function Library:ListConfigs()
	if not FS.listfiles or not self:_EnsureFolders() then
		return {}
	end
	local ok, files = pcall(FS.listfiles, self:_ConfigFolder())
	if not ok or type(files) ~= "table" then
		return {}
	end
	local names = {}
	for _, path in files do
		local name = tostring(path):match("([^/\\]+)%.json$")
		if name then
			table.insert(names, name)
		end
	end
	table.sort(names)
	return names
end

function Library:SetAutoloadConfig(name)
	if not FS.writefile or not self:_EnsureFolders() then
		return false
	end
	return pcall(FS.writefile, self.Folder .. "/autoload.txt", SanitizeName(name))
end

function Library:LoadAutoloadConfig()
	local path = self.Folder .. "/autoload.txt"
	if not (FS.isfile and FS.readfile) or not FS.isfile(path) then
		return false
	end
	local ok, name = pcall(FS.readfile, path)
	if ok and name and name ~= "" then
		return self:LoadConfig(name)
	end
	return false
end

--------------------------------------------------------------------------------
-- window
--------------------------------------------------------------------------------

local Window = {}
Window.__index = Window
local Section = {}
Section.__index = Section
local Tab = {}
Tab.__index = Tab

local function GetGuiParent(gui)
	if typeof(syn) == "table" and typeof(syn.protect_gui) == "function" then
		pcall(syn.protect_gui, gui)
	elseif typeof(protectgui) == "function" then
		pcall(protectgui, gui)
	end
	local candidates = {}
	if typeof(gethui) == "function" then
		local ok, hui = pcall(gethui)
		if ok and hui then
			table.insert(candidates, hui)
		end
	end
	table.insert(candidates, CoreGui)
	if LocalPlayer then
		table.insert(candidates, LocalPlayer:FindFirstChildOfClass("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui"))
	end
	for _, parent in candidates do
		local ok = pcall(function()
			gui.Parent = parent
		end)
		if ok and gui.Parent == parent then
			return parent
		end
	end
	return nil
end

function Library:MakeDraggable(handle, target)
	local dragging, startPointer, startPosition = false, nil, nil
	handle.InputBegan:Connect(function(input)
		if IsClick(input) then
			dragging = true
			startPointer = PointerPosition(input)
			startPosition = target.Position
		end
	end)
	self:Connect(UserInputService.InputChanged, function(input)
		if dragging and IsMove(input) then
			local delta = PointerPosition(input) - startPointer
			target.Position = UDim2.new(
				startPosition.X.Scale,
				startPosition.X.Offset + delta.X,
				startPosition.Y.Scale,
				startPosition.Y.Offset + delta.Y
			)
		end
	end)
	self:Connect(UserInputService.InputEnded, function(input)
		if IsClick(input) then
			dragging = false
		end
	end)
end

function Library:SetScale(scale)
	self.Scale = math.clamp(tonumber(scale) or 1, 0.3, 3)
	if self.UIScale then
		self.UIScale.Scale = self.Scale
	end
	if self.NotifyScale then
		self.NotifyScale.Scale = self.Scale
	end
end

function Library:CreateWindow(options)
	options = options or {}
	assert(not self.Window, "[syn ui] a window was already created for this library instance")

	if options.Font then
		self:SetFont(options.Font)
	end
	if options.Folder or options.ConfigFolder then
		self.Folder = options.Folder or options.ConfigFolder
	end
	if options.MenuKey then
		self.MenuKey = NormalizeKey(options.MenuKey)
	end
	if options.Theme then
		for key, value in options.Theme do
			self.Theme[key] = value
		end
	end
	self:ComputeColors()

	local width = options.Size and options.Size.X.Offset or 786
	local height = options.Size and options.Size.Y.Offset or 564
	local sidebarWidth = options.SidebarWidth or 180
	local gap = 6
	local title = options.Title or "syn"
	self.WindowTitle = title

	local gui = New("ScreenGui", {
		Name = HttpService:GenerateGUID(false),
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		DisplayOrder = 9999,
	})
	GetGuiParent(gui)
	self.ScreenGui = gui

	local holder = New("Frame", {
		Name = "Holder",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = options.Position or UDim2.new(0.5, 0, 0.5, 16),
		Size = UDim2.fromOffset(width, height),
		Parent = gui,
	})
	self.Holder = holder
	self.UIScale = New("UIScale", { Scale = self.Scale, Parent = holder })

	local window = setmetatable({
		Library = self,
		Holder = holder,
		Sections = {},
		Tabs = {},
		Visible = true,
	}, Window)
	self.Window = window

	-- sidebar ------------------------------------------------------------------
	local sidebar = New("Frame", {
		Name = "Sidebar",
		Size = UDim2.fromOffset(sidebarWidth, height),
		Parent = holder,
		Corner(3),
	})
	self:Paint(sidebar, { BackgroundColor3 = "Base" })
	self:Stroke(sidebar, "Border")
	self:AccentLine(sidebar)

	local brand = New("Frame", {
		Name = "Brand",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 58),
		Parent = sidebar,
	})
	if options.Logo then
		New("ImageLabel", {
			Name = "Logo",
			Image = options.Logo,
			ScaleType = Enum.ScaleType.Fit,
			Position = UDim2.fromOffset(10, 16),
			Size = UDim2.fromOffset(30, 30),
			Parent = brand,
		})
	else
		self:CreatePixelLogo(brand).Position = UDim2.fromOffset(10, 17)
	end
	window.TitleLabel = New("TextLabel", {
		Text = title,
		FontFace = self.Fonts.Bold,
		TextSize = 13,
		TextColor3 = Palette.TextBright,
		Position = UDim2.fromOffset(46, 15),
		Size = UDim2.new(1, -52, 0, 18),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = brand,
	})
	window.SubtitleLabel = New("TextLabel", {
		Text = options.Subtitle or "with love <3",
		TextSize = 11,
		TextColor3 = Palette.TextMuted,
		Position = UDim2.fromOffset(46, 32),
		Size = UDim2.new(1, -52, 0, 16),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = brand,
	})
	local separator = New("Frame", {
		Position = UDim2.fromOffset(10, 58),
		Size = UDim2.new(1, -20, 0, 1),
		Parent = sidebar,
	})
	self:Paint(separator, { BackgroundColor3 = "Border" })

	window.TabList = New("ScrollingFrame", {
		Name = "Tabs",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(7, 62),
		Size = UDim2.new(1, -14, 1, -62 - 60),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 0,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Parent = sidebar,
		Padding(7, 0, 4, 0),
		List({ Padding = UDim.new(0, 6) }),
	})

	-- profile card
	local profile = New("Frame", {
		Name = "Profile",
		Position = UDim2.new(0, 7, 1, -53),
		Size = UDim2.new(1, -14, 0, 45),
		Parent = sidebar,
		Corner(4),
	})
	self:Paint(profile, { BackgroundColor3 = "Group" })
	self:Stroke(profile, "Border")
	local userId = LocalPlayer and LocalPlayer.UserId or 1
	window.Avatar = New("ImageLabel", {
		Image = options.ProfileImage
			or string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150", math.max(userId, 1)),
		BackgroundTransparency = 0,
		Position = UDim2.fromOffset(6, 7),
		Size = UDim2.fromOffset(31, 31),
		Parent = profile,
		Corner(4),
	})
	self:Paint(window.Avatar, { BackgroundColor3 = "Element" })
	window.ProfileName = New("TextLabel", {
		Text = options.ProfileName or (LocalPlayer and LocalPlayer.Name or "player"),
		FontFace = self.Fonts.Bold,
		TextSize = 12,
		TextColor3 = Palette.TextBright,
		Position = UDim2.fromOffset(44, 8),
		Size = UDim2.new(1, -50, 0, 17),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = profile,
	})
	window.ProfileSubtitle = New("TextLabel", {
		Text = options.ProfileSubtitle or ("uid " .. tostring(userId)),
		TextSize = 10,
		TextColor3 = Palette.TextMuted,
		Position = UDim2.fromOffset(44, 25),
		Size = UDim2.new(1, -50, 0, 14),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = profile,
	})

	-- content ------------------------------------------------------------------
	local content = New("Frame", {
		Name = "Content",
		Position = UDim2.fromOffset(sidebarWidth + gap, 0),
		Size = UDim2.fromOffset(width - sidebarWidth - gap, height),
		ClipsDescendants = true,
		Parent = holder,
		Corner(3),
	})
	self:Paint(content, { BackgroundColor3 = "Panel" })
	self:Stroke(content, "Border")

	local header = New("Frame", {
		Name = "Header",
		Size = UDim2.new(1, 0, 0, 34),
		ZIndex = 3,
		Parent = content,
		Corner(3),
	})
	self:Paint(header, { BackgroundColor3 = "Base" })
	local headerFill = New("Frame", {
		Position = UDim2.fromOffset(0, 17),
		Size = UDim2.new(1, 0, 0, 17),
		Parent = header,
	})
	self:Paint(headerFill, { BackgroundColor3 = "Base" })
	local headerLine = New("Frame", {
		Position = UDim2.fromOffset(0, 34),
		Size = UDim2.new(1, 0, 0, 1),
		ZIndex = 3,
		Parent = content,
	})
	self:Paint(headerLine, { BackgroundColor3 = "Border" })
	window.Breadcrumb = New("TextLabel", {
		Name = "Breadcrumb",
		RichText = true,
		TextSize = 12,
		TextColor3 = Palette.TextBright,
		Position = UDim2.fromOffset(14, 4),
		Size = UDim2.new(1, -28, 0, 32),
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 2,
		Parent = header,
	})
	self:AccentLine(content, { ZIndex = 6 })

	local shaderHolder = New("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 35),
		Size = UDim2.new(1, 0, 1, -35),
		Parent = content,
	})
	self:CreateShader(shaderHolder)
	window.Pages = New("Frame", {
		Name = "Pages",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 35),
		Size = UDim2.new(1, 0, 1, -35),
		ZIndex = 2,
		Parent = content,
	})

	window.Sidebar, window.Content, window.Header = sidebar, content, header

	-- drag handles
	self:MakeDraggable(brand, holder)
	self:MakeDraggable(header, holder)

	-- overlays
	self:_CreateWatermark(holder, options.WatermarkTitle or title)
	self:_CreateKeybindList(holder)
	self.Dim = New("TextButton", {
		Name = "Dim",
		BackgroundColor3 = Palette.Black,
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Visible = false,
		ZIndex = 50,
		Parent = holder,
		Corner(3),
	})
	self.Dim.MouseButton1Click:Connect(function()
		if self._dimClick then
			self._dimClick()
		end
	end)
	self.PopupLayer = New("Frame", {
		Name = "Popups",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 100,
		Parent = holder,
	})
	self.NotifyHolder = New("Frame", {
		Name = "Notifications",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -14, 1, -14),
		Size = UDim2.new(0, 270, 1, -28),
		Parent = gui,
		List({ Padding = UDim.new(0, 8), VerticalAlignment = Enum.VerticalAlignment.Bottom }),
	})
	self.NotifyScale = New("UIScale", { Scale = self.Scale, Parent = self.NotifyHolder })

	-- mobile toggle button
	if options.MobileButton ~= false and UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
		local mobile = New("TextButton", {
			Name = "MobileToggle",
			BackgroundTransparency = 0,
			Position = UDim2.new(0, 16, 0.5, -22),
			Size = UDim2.fromOffset(44, 44),
			Parent = gui,
			Corner(6),
		})
		self:Paint(mobile, { BackgroundColor3 = "Base" })
		self:Stroke(mobile, "Border")
		local logo = self:CreatePixelLogo(mobile)
		logo.AnchorPoint = Vector2.new(0.5, 0.5)
		logo.Position = UDim2.fromScale(0.5, 0.5)
		local downPos
		mobile.InputBegan:Connect(function(input)
			if IsClick(input) then
				downPos = PointerPosition(input)
			end
		end)
		mobile.InputEnded:Connect(function(input)
			if IsClick(input) and downPos and (PointerPosition(input) - downPos).Magnitude < 8 then
				window:Toggle()
			end
		end)
		self:MakeDraggable(mobile, mobile)
	end

	-- global input ---------------------------------------------------------------
	self:Connect(UserInputService.InputBegan, function(input)
		if self.Unloaded then
			return
		end
		local t = input.UserInputType
		if
			t == Enum.UserInputType.MouseButton1
			or t == Enum.UserInputType.MouseButton2
			or t == Enum.UserInputType.Touch
		then
			self:_HandleOutsideClick(PointerPosition(input))
		end
		if self.PickingKeybind and self.PickingKeybind:_Capture(input) then
			return
		end
		if UserInputService:GetFocusedTextBox() then
			return
		end
		local key = InputToKey(input)
		if not key then
			return
		end
		if key == self.MenuKey then
			window:Toggle()
		end
		for _, keybind in self.Keybinds do
			keybind:_Press(key)
		end
	end)
	self:Connect(UserInputService.InputEnded, function(input)
		local key = InputToKey(input)
		if key then
			for _, keybind in self.Keybinds do
				keybind:_Release(key)
			end
		end
	end)

	-- per-frame housekeeping
	self:Connect(RunService.RenderStepped, function()
		if self._themeDirty then
			self._themeDirty = false
			self:_ApplyTheme()
		end
		local now = os.clock()
		for picker in self.Animated do
			picker:_Step(now)
		end
		for _, popup in table.clone(self.Popups) do
			if popup.IsOpen and popup.Anchor then
				if not IsVisible(popup.Anchor) then
					popup:Hide()
				else
					popup:Reposition()
				end
			end
		end
	end)

	if typeof(getgenv) == "function" then
		pcall(function()
			getgenv().SynUI = self
		end)
	end
	return window
end

function Window:SetTitle(text)
	self.TitleLabel.Text = text
	self.Library.WindowTitle = text
end

function Window:SetSubtitle(text)
	self.SubtitleLabel.Text = text
end

function Window:SetProfile(options)
	options = options or {}
	if options.Name then
		self.ProfileName.Text = options.Name
	end
	if options.Subtitle then
		self.ProfileSubtitle.Text = options.Subtitle
	end
	if options.Image then
		self.Avatar.Image = options.Image
	end
end

function Window:SetVisible(visible)
	local lib = self.Library
	self.Visible = visible == true
	self.Sidebar.Visible = self.Visible
	self.Content.Visible = self.Visible
	lib.PopupLayer.Visible = self.Visible
	if not self.Visible then
		lib:_CloseAllPopups()
		lib.Dim.Visible = false
	elseif lib._dimCount > 0 then
		lib.Dim.Visible = true
	end
end

function Window:Toggle()
	self:SetVisible(not self.Visible)
end

function Library:Toggle()
	if self.Window then
		self.Window:Toggle()
	end
end

function Window:AddSection(name)
	local lib = self.Library
	local section = setmetatable({ Window = self, Name = name or "", Tabs = {} }, Section)
	local frame = New("Frame", {
		Name = name or "Section",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = #self.Sections + 1,
		Parent = self.TabList,
		List({ Padding = UDim.new(0, 4) }),
	})
	if name and name ~= "" then
		local label = New("TextLabel", {
			Text = name,
			TextSize = 11,
			TextColor3 = Palette.TextMuted,
			Size = UDim2.new(1, 0, 0, 16),
			TextXAlignment = Enum.TextXAlignment.Left,
			LayoutOrder = 0,
			Parent = frame,
			Padding(0, 0, 0, 7),
		})
		local underline = New("Frame", {
			Position = UDim2.new(0, 0, 1, -1),
			Size = UDim2.new(1, -9, 0, 1),
			Parent = label,
		})
		lib:Paint(underline, { BackgroundColor3 = "Border" })
	end
	section.Frame = frame
	table.insert(self.Sections, section)
	return section
end

function Section:AddTab(options)
	if type(options) == "string" then
		options = { Name = options }
	end
	options = options or {}
	options.Section = self
	return self.Window:AddTab(options)
end

function Window:AddTab(options)
	if type(options) == "string" then
		options = { Name = options }
	end
	options = options or {}
	local lib = self.Library
	local section = options.Section
	if type(section) == "string" then
		local found
		for _, existing in self.Sections do
			if existing.Name == section then
				found = existing
			end
		end
		section = found or self:AddSection(section)
	end
	section = section or self.Sections[#self.Sections] or self:AddSection("")

	local name = options.Name or "tab"
	local tab = setmetatable({ Window = self, Section = section, Name = name, Selected = false }, Tab)

	local button = New("TextButton", {
		Name = name,
		Size = UDim2.new(1, 0, 0, 28),
		BackgroundTransparency = 1,
		LayoutOrder = #section.Tabs + 1,
		Parent = section.Frame,
		Corner(4),
	})
	lib:Paint(button, { BackgroundColor3 = "Selected" })
	local hovered = false
	local dot = New("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 10, 0.5, 0),
		Size = UDim2.fromOffset(4, 4),
		Parent = button,
		Corner(1),
	})
	lib:Paint(dot, {
		BackgroundColor3 = function(C)
			return tab.Selected and C.Accent or C.TextDim
		end,
	})
	tab.Glow = lib:AddGlow(dot, { Layers = 5, Spread = 1.7, Alpha = 0.12, On = false })
	local label = New("TextLabel", {
		Text = name,
		TextSize = 13,
		Position = UDim2.fromOffset(24, 0),
		Size = UDim2.new(1, -28, 1, 0),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = button,
	})
	lib:Paint(label, {
		TextColor3 = function(C)
			return tab.Selected and C.TextBright or (hovered and C.Text or C.TextSub)
		end,
	})
	button.MouseEnter:Connect(function()
		hovered = true
		lib:Repaint(label, 0.12)
	end)
	button.MouseLeave:Connect(function()
		hovered = false
		lib:Repaint(label, 0.12)
	end)
	button.MouseButton1Click:Connect(function()
		self:SelectTab(tab)
	end)

	local page = New("ScrollingFrame", {
		Name = name,
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 2,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		VerticalScrollBarInset = Enum.ScrollBarInset.None,
		Visible = false,
		Parent = self.Pages,
		Padding(0, 0, 12, 0),
	})
	lib:Paint(page, { ScrollBarImageColor3 = "BorderLight" })
	local function column(x)
		return New("Frame", {
			BackgroundTransparency = 1,
			Position = x,
			Size = UDim2.new(0.5, -24, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Parent = page,
			List({ Padding = UDim.new(0, 16) }),
		})
	end
	tab.Left = column(UDim2.fromOffset(16, 8))
	tab.Right = column(UDim2.new(0.5, 8, 0, 8))
	tab.Button, tab.Label, tab.Dot, tab.Page = button, label, dot, page

	table.insert(section.Tabs, tab)
	table.insert(self.Tabs, tab)
	if not self.ActiveTab then
		self:SelectTab(tab)
	end
	return tab
end

function Window:SelectTab(tab)
	local lib = self.Library
	if self.ActiveTab == tab then
		return
	end
	lib:_CloseAllPopups()
	self.ActiveTab = tab
	for _, other in self.Tabs do
		local selected = other == tab
		other.Selected = selected
		other.Page.Visible = selected
		other.Button.BackgroundTransparency = selected and 0 or 1
		lib:Repaint(other.Dot, 0.15)
		lib:Repaint(other.Label, 0.15)
		other.Glow:Set(selected, 0.15)
	end
	local sectionName = tab.Section and tab.Section.Name or ""
	if sectionName ~= "" then
		self.Breadcrumb.Text = string.format(
			'<font color="#%s">%s / </font><b>%s</b>',
			Palette.TextMuted:ToHex(),
			Escape(sectionName),
			Escape(tab.Name)
		)
	else
		self.Breadcrumb.Text = "<b>" .. Escape(tab.Name) .. "</b>"
	end
	tab.Page.Position = UDim2.fromOffset(0, 8)
	Tween(tab.Page, 0.25, { Position = UDim2.fromOffset(0, 0) })
end

function Tab:Select()
	self.Window:SelectTab(self)
end

function Tab:AddGroupbox(options)
	if type(options) == "string" then
		options = { Name = options }
	end
	options = options or {}
	local lib = self.Window.Library
	local side = options.Side
	local column = (side == "Right" or side == 2) and self.Right or self.Left

	local outer = New("Frame", {
		Name = options.Name or "Groupbox",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = #column:GetChildren(),
		Parent = column,
	})
	local box = New("Frame", {
		Name = "Box",
		Position = UDim2.fromOffset(0, 11),
		Size = UDim2.new(1, 0, 0, options.Height or 0),
		AutomaticSize = options.Height and Enum.AutomaticSize.None or Enum.AutomaticSize.Y,
		Parent = outer,
		Corner(4),
		Padding(15, 10, 7, 10),
		List({ Padding = UDim.new(0, 6) }),
	})
	lib:Paint(box, { BackgroundColor3 = "Group" })
	lib:Stroke(box, "Border")

	local function headerTab(text, rightSide)
		local tabFrame = New(rightSide and "TextButton" or "Frame", {
			Name = rightSide and "HeaderButton" or "Title",
			BackgroundTransparency = 0,
			AnchorPoint = Vector2.new(rightSide and 1 or 0, 0),
			Position = rightSide and UDim2.new(1, -8, 0, 0) or UDim2.fromOffset(0, 0),
			Size = UDim2.fromOffset(0, 24),
			AutomaticSize = Enum.AutomaticSize.X,
			ZIndex = 2,
			Parent = outer,
			Corner(4),
		})
		lib:Paint(tabFrame, { BackgroundColor3 = "Group" })
		lib:Stroke(tabFrame, "Border")
		local cover = New("Frame", {
			Name = "Cover",
			Position = rightSide and UDim2.fromOffset(-1, 12) or UDim2.fromOffset(0, 12),
			Size = rightSide and UDim2.new(1, 2, 0, 14) or UDim2.new(1, 1, 0, 14),
			ZIndex = 2,
			Parent = tabFrame,
		})
		lib:Paint(cover, { BackgroundColor3 = "Group" })
		local label = New("TextLabel", {
			Text = text,
			TextSize = 13,
			TextColor3 = Palette.TextSub,
			Size = UDim2.new(0, 0, 1, 0),
			AutomaticSize = Enum.AutomaticSize.X,
			ZIndex = 3,
			Parent = tabFrame,
			Padding(0, 9, 0, 9),
		})
		return tabFrame, label
	end

	local groupbox = setmetatable({
		Library = lib,
		Tab = self,
		Frame = outer,
		Container = box,
		Box = box,
	}, Elements)
	groupbox.TitleFrame, groupbox.TitleLabel = headerTab(options.Name or "groupbox", false)

	if options.Button then
		local buttonFrame, buttonText = headerTab(options.Button.Text or "button", true)
		buttonFrame.MouseEnter:Connect(function()
			buttonText.TextColor3 = Palette.TextBright
		end)
		buttonFrame.MouseLeave:Connect(function()
			buttonText.TextColor3 = Palette.TextSub
		end)
		buttonFrame.MouseButton1Click:Connect(function()
			SafeCall(options.Button.Callback)
		end)
		groupbox.HeaderButton = buttonFrame
	end

	function groupbox:SetTitle(text)
		self.TitleLabel.Text = text
	end
	return groupbox
end

function Tab:AddLeftGroupbox(name)
	return self:AddGroupbox({ Name = name, Side = "Left" })
end

function Tab:AddRightGroupbox(name)
	return self:AddGroupbox({ Name = name, Side = "Right" })
end

-- the exact "settings" tab from the reference video, wired to the library
function Window:AddSettingsTab(options)
	options = options or {}
	local lib = self.Library
	local tab = self:AddTab({ Name = options.Name or "settings", Section = options.Section or "other" })

	local ui = tab:AddGroupbox({ Name = "ui", Side = "Left" })
	ui:AddToggle("UI_Watermark", {
		Text = "Watermark",
		Default = lib.WatermarkEnabled,
		Callback = function(value)
			lib:SetWatermarkVisible(value)
		end,
	})
	ui:AddToggle("UI_KeybindList", {
		Text = "Keybind List",
		Default = lib.KeybindListEnabled,
		Callback = function(value)
			lib:SetKeybindListVisible(value)
		end,
	})
	ui:AddToggle("UI_Glow", {
		Text = "Glow",
		Default = lib.GlowEnabled,
		Callback = function(value)
			lib:SetGlowEnabled(value)
		end,
	})
	ui:AddToggle("UI_Shader", {
		Text = "Shader",
		Default = lib.ShaderEnabled,
		Callback = function(value)
			lib:SetShaderEnabled(value)
		end,
	})
	ui:AddKeybind("UI_MenuBind", {
		Text = "Menu Bind",
		Default = lib.MenuKey,
		NoList = true,
		ChangedCallback = function(key)
			lib.MenuKey = key
		end,
	})
	ui:AddSlider("UI_Scale", {
		Text = "UI Scale",
		Min = 0.75,
		Max = 1.35,
		Increment = 0.05,
		Default = lib.Scale,
		Rounding = 2,
		Suffix = "x",
		Callback = function(value)
			lib:SetScale(value)
		end,
	})
	ui:AddButton({
		Text = "Unload UI",
		Callback = function()
			lib:Unload()
		end,
	})

	local themes = tab:AddGroupbox({ Name = "theme & configs", Side = "Right" })
	themes:AddColorPicker("UI_PrimaryColor", {
		Text = "Primary Color",
		Default = lib.Theme.Primary,
		Callback = function(color)
			lib:SetTheme({ Primary = color })
		end,
	})
	themes:AddColorPicker("UI_SecondaryColor", {
		Text = "Secondary Color",
		Default = lib.Theme.Secondary,
		Callback = function(color)
			lib:SetTheme({ Secondary = color })
		end,
	})
	local configName = themes:AddInput("UI_ConfigName", {
		Text = "Config Name",
		Default = "default",
		Placeholder = "config name",
		NoSave = true,
	})
	local saved = themes:AddDropdown("UI_SavedConfigs", {
		Text = "Saved Configs",
		Values = lib:ListConfigs(),
		Default = "default",
		AllowNull = true,
		NoSave = true,
	})
	if saved.Value == nil then
		saved.Value = "default"
		saved:_Render()
	end
	local saveButton = themes:AddButton({
		Text = "Save Config",
		Callback = function()
			local name = configName.Value
			local ok, err = lib:SaveConfig(name)
			if ok then
				saved:SetValues(lib:ListConfigs())
				saved:SetValue(SanitizeName(name))
				lib:Notify({ Title = "configs", Content = "Saved config '" .. SanitizeName(name) .. "'." })
			else
				lib:Notify({ Title = "configs", Content = "Could not save: " .. tostring(err) })
			end
		end,
	})
	saveButton:AddButton({
		Text = "Load Config",
		Callback = function()
			local name = saved.Value or configName.Value
			local ok, err = lib:LoadConfig(name)
			lib:Notify({
				Title = "configs",
				Content = ok and ("Loaded config '" .. tostring(name) .. "'.") or ("Could not load: " .. tostring(err)),
			})
		end,
	})
	tab.ConfigName, tab.SavedConfigs = configName, saved
	return tab
end

--------------------------------------------------------------------------------
-- unload
--------------------------------------------------------------------------------

function Library:Unload()
	if self.Unloaded then
		return
	end
	self.Unloaded = true
	for _, callback in self.UnloadCallbacks do
		pcall(callback)
	end
	for _, connection in self.Connections do
		pcall(function()
			connection:Disconnect()
		end)
	end
	table.clear(self.Connections)
	table.clear(self.Animated)
	table.clear(self.Popups)
	if self.ScreenGui then
		self.ScreenGui:Destroy()
	end
	table.clear(self.Registry)
	table.clear(self.Glows)
	if typeof(getgenv) == "function" then
		pcall(function()
			if getgenv().SynUI == self then
				getgenv().SynUI = nil
			end
		end)
	end
end

return Library
