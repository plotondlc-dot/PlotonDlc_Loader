local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local Stats = game:GetService("Stats")
local Lighting = game:GetService("Lighting")
local ContextActionService = game:GetService("ContextActionService")

local LP = Players.LocalPlayer
local PlayerGui = LP:WaitForChild("PlayerGui")

local SharedEnvironment = _G
pcall(function()
	if type(getgenv) == "function" then
		SharedEnvironment = getgenv()
	end
	local previousMenu = SharedEnvironment.__PlotonDLC_MENU_INSTANCE
	if previousMenu and type(previousMenu.Destroy) == "function" then
		previousMenu:Destroy()
	end
	local previousCleanup = SharedEnvironment.__PlotonDLC_RUNTIME_CLEANUP
	if type(previousCleanup) == "function" then
		previousCleanup()
	end
end)

-- Movement/testing features are enabled only in Studio or in a user-owned place.
-- This single-file Delta build intentionally has no server companion dependency.
local ALLOWED_PLACE_IDS = {
	-- [1234567890] = true, -- Add your own group-owned test place here.
}

local function isOwnDevelopmentPlace()
	if RunService:IsStudio() then
		return true
	end
	if game.CreatorType == Enum.CreatorType.User and game.CreatorId == LP.UserId then
		return true
	end
	return ALLOWED_PLACE_IDS[game.PlaceId] == true
end

local function hex(s)
	return Color3.fromRGB(tonumber(s:sub(1, 2), 16), tonumber(s:sub(3, 4), 16), tonumber(s:sub(5, 6), 16))
end

local function toHex(c)
	return string.format(
		"#%02X%02X%02X",
		math.floor(c.R * 255 + 0.5),
		math.floor(c.G * 255 + 0.5),
		math.floor(c.B * 255 + 0.5)
	)
end

local function fromHex(s)
	s = tostring(s):gsub("#", "")
	if #s ~= 6 then
		return nil
	end
	local r, g, b = tonumber(s:sub(1, 2), 16), tonumber(s:sub(3, 4), 16), tonumber(s:sub(5, 6), 16)
	if not (r and g and b) then
		return nil
	end
	return Color3.fromRGB(r, g, b)
end

local function acc(p, op, pc, opc, sc, osc)
	return {
		primary = hex(p),
		onPrimary = hex(op),
		primaryContainer = hex(pc),
		onPrimaryContainer = hex(opc),
		secondaryContainer = hex(sc),
		onSecondaryContainer = hex(osc),
	}
end

local ACCENT_ORDER = { "Purple", "Blue", "Green", "Orange", "Pink", "Teal" }

local ACCENTS = {
	Purple = {
		Dark = acc("D0BCFF", "381E72", "4F378B", "EADDFF", "4A4458", "E8DEF8"),
		Light = acc("6750A4", "FFFFFF", "EADDFF", "21005D", "E8DEF8", "1D192B"),
	},
	Blue = {
		Dark = acc("AAC7FF", "0A305F", "284777", "D6E3FF", "3E4759", "DAE2F9"),
		Light = acc("415F91", "FFFFFF", "D6E3FF", "001B3E", "DAE2F9", "131C2B"),
	},
	Green = {
		Dark = acc("9BD99A", "00390F", "1F5124", "B7F2B5", "3B4B3A", "D5E8D0"),
		Light = acc("3B6939", "FFFFFF", "BCF0B4", "002204", "D7E8CD", "112010"),
	},
	Orange = {
		Dark = acc("FFB784", "4F2500", "703700", "FFDCC2", "56423A", "FBDBCB"),
		Light = acc("8B5000", "FFFFFF", "FFDCBE", "2C1600", "F3DFD0", "251A10"),
	},
	Pink = {
		Dark = acc("FFB0C8", "5E1133", "7B2949", "FFD9E3", "5B3F48", "FBD7E1"),
		Light = acc("984061", "FFFFFF", "FFD9E3", "3E001D", "F7DCE3", "2B151C"),
	},
	Teal = {
		Dark = acc("4FDBC8", "003731", "005048", "71F7E4", "324B47", "CCE8E3"),
		Light = acc("006A60", "FFFFFF", "9EF2E4", "00201C", "CCE8E3", "05201C"),
	},
}

local NEUTRAL = {
	Dark = {
		surface = hex("141218"),
		container = hex("211F26"),
		containerHigh = hex("2B2930"),
		containerHighest = hex("36343B"),
		onSurface = hex("E6E0E9"),
		onSurfaceVariant = hex("CAC4D0"),
		outline = hex("938F99"),
		outlineVariant = hex("49454F"),
		inverseSurface = hex("E6E0E9"),
		inverseOnSurface = hex("322F35"),
		good = hex("A5D6A7"),
		warn = hex("FFE082"),
		bad = hex("F2B8B5"),
		toastGood = hex("2E7D32"),
		toastWarn = hex("B26A00"),
		toastBad = hex("B3261E"),
	},
	Light = {
		surface = hex("FEF7FF"),
		container = hex("F3EDF7"),
		containerHigh = hex("ECE6F0"),
		containerHighest = hex("E6E0E9"),
		onSurface = hex("1D1B20"),
		onSurfaceVariant = hex("49454F"),
		outline = hex("79747E"),
		outlineVariant = hex("CAC4D0"),
		inverseSurface = hex("322F35"),
		inverseOnSurface = hex("F5EFF7"),
		good = hex("2E7D32"),
		warn = hex("B26A00"),
		bad = hex("B3261E"),
		toastGood = hex("A5D6A7"),
		toastWarn = hex("FFE082"),
		toastBad = hex("F2B8B5"),
	},
}

local Theme = { Accent = "Purple", Mode = "Dark" }
local C = {}

local function applyScheme()
	for k, v in pairs(NEUTRAL[Theme.Mode]) do
		C[k] = v
	end
	for k, v in pairs(ACCENTS[Theme.Accent][Theme.Mode]) do
		C[k] = v
	end
	C.inversePrimary = ACCENTS[Theme.Accent][Theme.Mode == "Dark" and "Light" or "Dark"].primary
end

applyScheme()

local FONT = {
	Regular = Enum.Font.Gotham,
	Medium = Enum.Font.GothamMedium,
	Bold = Enum.Font.GothamBold,
}

local function fpsColor(v)
	return v >= 50 and C.good or (v >= 30 and C.warn or C.bad)
end

local function pingColor(v)
	return v <= 80 and C.good or (v <= 160 and C.warn or C.bad)
end

local function create(class, props, children)
	local inst = Instance.new(class)
	local parent = props.Parent
	props.Parent = nil
	for k, v in pairs(props) do
		inst[k] = v
	end
	for _, child in ipairs(children or {}) do
		child.Parent = inst
	end
	inst.Parent = parent
	return inst
end

local function corner(r)
	return create("UICorner", { CornerRadius = UDim.new(0, r) })
end

local function stroke(color, thickness)
	return create("UIStroke", {
		Color = color,
		Thickness = thickness,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

local function padding(l, r, t, b)
	return create("UIPadding", {
		PaddingLeft = UDim.new(0, l or 0),
		PaddingRight = UDim.new(0, r or 0),
		PaddingTop = UDim.new(0, t or 0),
		PaddingBottom = UDim.new(0, b or 0),
	})
end

local function hlist(pad, va, ha)
	return create("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, pad or 0),
		VerticalAlignment = va or Enum.VerticalAlignment.Center,
		HorizontalAlignment = ha or Enum.HorizontalAlignment.Left,
		SortOrder = Enum.SortOrder.LayoutOrder,
	})
end

local function vlist(pad)
	return create("UIListLayout", {
		Padding = UDim.new(0, pad or 0),
		SortOrder = Enum.SortOrder.LayoutOrder,
	})
end

local function tween(obj, props, t)
	if t == nil then
		t = 0.2
	end
	if t <= 0 then
		for k, v in pairs(props) do
			obj[k] = v
		end
		return
	end
	TweenService:Create(obj, TweenInfo.new(t, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), props):Play()
end

local function text(props, children)
	props.BackgroundTransparency = 1
	props.BorderSizePixel = 0
	props.Font = props.Font or FONT.Regular
	props.TextColor3 = props.TextColor3 or C.onSurface
	props.TextSize = props.TextSize or 14
	props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
	return create("TextLabel", props, children)
end

local function isPress(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch
end

local function isMove(input)
	return input.UserInputType == Enum.UserInputType.MouseMovement
		or input.UserInputType == Enum.UserInputType.Touch
end

local Icons = {}
local DEFS = {}

local function newIcon(parent, size, color)
	local u = size / 24
	local root = create("Frame", {
		Parent = parent,
		Size = UDim2.fromOffset(size, size),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	})
	local obj = { Root = root, Parts = {}, Color = color or C.onSurface }

	local function cornerFor(r)
		if r and r >= 99 then
			return create("UICorner", { CornerRadius = UDim.new(0.5, 0) })
		end
		return create("UICorner", { CornerRadius = UDim.new(0, math.floor((r or 0) * u + 0.5)) })
	end

	function obj.rect(x, y, w, h, r, rot)
		local f = create("Frame", {
			Parent = root,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale((x + w / 2) / 24, (y + h / 2) / 24),
			Size = UDim2.fromScale(w / 24, h / 24),
			BackgroundColor3 = obj.Color,
			BorderSizePixel = 0,
			Rotation = rot or 0,
		}, { cornerFor(r) })
		table.insert(obj.Parts, { inst = f, kind = "fill" })
		return f
	end

	function obj.disc(x, y, w, h)
		return obj.rect(x, y, w, h, 99, 0)
	end

	function obj.line(x1, y1, x2, y2, t)
		t = t or 2
		local dx, dy = x2 - x1, y2 - y1
		local len = math.sqrt(dx * dx + dy * dy) + t
		local f = create("Frame", {
			Parent = root,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale((x1 + x2) / 2 / 24, (y1 + y2) / 2 / 24),
			Size = UDim2.fromScale(len / 24, t / 24),
			BackgroundColor3 = obj.Color,
			BorderSizePixel = 0,
			Rotation = math.deg(math.atan2(dy, dx)),
		}, { create("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
		table.insert(obj.Parts, { inst = f, kind = "fill" })
		return f
	end

	function obj.ring(x, y, w, h, t, r)
		t = t or 2
		local f = create("Frame", {
			Parent = root,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale((x + w / 2) / 24, (y + h / 2) / 24),
			Size = UDim2.fromScale((w - 2 * t) / 24, (h - 2 * t) / 24),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
		})
		if r and r < 99 then
			create("UICorner", { CornerRadius = UDim.new(0, math.floor(math.max(0, r - t) * u + 0.5)) }).Parent = f
		else
			create("UICorner", { CornerRadius = UDim.new(0.5, 0) }).Parent = f
		end
		local s = create("UIStroke", {
			Parent = f,
			Color = obj.Color,
			Thickness = math.max(1, t * u),
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		})
		table.insert(obj.Parts, { inst = f, stroke = s, kind = "stroke" })
		return f
	end

	function obj.setColor(c)
		obj.Color = c
		for _, p in ipairs(obj.Parts) do
			if p.kind == "fill" then
				p.inst.BackgroundColor3 = c
			else
				p.stroke.Color = c
			end
		end
	end

	function obj.tweenColor(c, t)
		obj.Color = c
		for _, p in ipairs(obj.Parts) do
			if p.kind == "fill" then
				tween(p.inst, { BackgroundColor3 = c }, t)
			else
				tween(p.stroke, { Color = c }, t)
			end
		end
	end

	function obj.setAlpha(a, t)
		for _, p in ipairs(obj.Parts) do
			if p.kind == "fill" then
				tween(p.inst, { BackgroundTransparency = a }, t)
			else
				tween(p.stroke, { Transparency = a }, t)
			end
		end
	end

	function obj.center()
		root.AnchorPoint = Vector2.new(0.5, 0.5)
		root.Position = UDim2.fromScale(0.5, 0.5)
		return obj
	end

	return obj
end

function Icons.make(name, parent, size, color)
	local b = newIcon(parent, size, color)
	local def = DEFS[name]
	if def then
		def(b)
	end
	return b
end

DEFS.dashboard = function(b)
	b.rect(3, 3, 8, 10, 2)
	b.rect(13, 3, 8, 6, 2)
	b.rect(13, 11, 8, 10, 2)
	b.rect(3, 15, 8, 6, 2)
end

DEFS.eye = function(b)
	b.ring(2, 6, 20, 12, 2)
	b.disc(9, 9, 6, 6)
end

DEFS.tune = function(b)
	b.line(4, 7, 20, 7, 2)
	b.line(4, 12, 20, 12, 2)
	b.line(4, 17, 20, 17, 2)
	b.disc(5, 4, 6, 6)
	b.disc(13, 9, 6, 6)
	b.disc(7, 14, 6, 6)
end

DEFS.chevrons = function(b)
	b.line(5, 6, 11, 12, 2.2)
	b.line(11, 12, 5, 18, 2.2)
	b.line(12, 6, 18, 12, 2.2)
	b.line(18, 12, 12, 18, 2.2)
end

DEFS.bolt = function(b)
	b.line(13, 3, 5, 13, 2)
	b.line(5, 13, 11, 13, 2)
	b.line(11, 13, 10, 21, 2)
	b.line(10, 21, 19, 10, 2)
	b.line(19, 10, 13, 10, 2)
	b.line(13, 10, 13, 3, 2)
end

DEFS.gear = function(b)
	b.ring(5, 5, 14, 14, 2)
	for i = 0, 7 do
		local a = math.rad(i * 45)
		local cx, cy = 12 + math.sin(a) * 8.5, 12 - math.cos(a) * 8.5
		b.rect(cx - 1.5, cy - 2, 3, 4, 1, i * 45)
	end
	b.ring(9, 9, 6, 6, 2)
end

DEFS.person = function(b)
	b.disc(8, 3, 8, 8)
	b.rect(4, 13, 16, 8, 4)
end

DEFS.plus = function(b)
	b.rect(10, 4, 4, 16, 1.5)
	b.rect(4, 10, 16, 4, 1.5)
end

DEFS.minus = function(b)
	b.line(5, 12, 19, 12, 2.2)
end

DEFS.tag = function(b)
	b.ring(3, 6, 18, 12, 2)
	b.line(8, 12, 16, 12, 2)
end

DEFS.distance = function(b)
	b.line(4, 12, 20, 12, 2)
	b.line(4, 12, 8, 8, 2)
	b.line(4, 12, 8, 16, 2)
	b.line(20, 12, 16, 8, 2)
	b.line(20, 12, 16, 16, 2)
end

DEFS.sun = function(b)
	b.ring(7, 7, 10, 10, 2)
	for i = 0, 7 do
		local a = math.rad(i * 45)
		b.line(12 + math.sin(a) * 7.5, 12 - math.cos(a) * 7.5, 12 + math.sin(a) * 10, 12 - math.cos(a) * 10, 2)
	end
end

DEFS.cloud = function(b)
	b.rect(4, 13, 16, 6, 3)
	b.disc(4, 10, 7, 7)
	b.disc(8, 6, 10, 10)
	b.disc(14, 10, 7, 7)
end

DEFS.crosshair = function(b)
	b.ring(6, 6, 12, 12, 2)
	b.line(12, 2, 12, 7, 2)
	b.line(12, 17, 12, 22, 2)
	b.line(2, 12, 7, 12, 2)
	b.line(17, 12, 22, 12, 2)
end

DEFS.mouse = function(b)
	b.ring(6, 2, 12, 20, 2)
	b.line(12, 7, 12, 11, 2)
end

DEFS.download = function(b)
	b.line(12, 4, 12, 15, 2)
	b.line(7, 11, 12, 16, 2)
	b.line(17, 11, 12, 16, 2)
	b.line(5, 20, 19, 20, 2)
end

DEFS.arrowup = function(b)
	b.line(12, 20, 12, 5, 2)
	b.line(6, 11, 12, 5, 2)
	b.line(18, 11, 12, 5, 2)
end

DEFS.arrowleft = function(b)
	b.line(20, 12, 4, 12, 2)
	b.line(10, 6, 4, 12, 2)
	b.line(10, 18, 4, 12, 2)
end

DEFS.camera = function(b)
	b.ring(3, 7, 18, 13, 2, 3)
	b.ring(8, 10, 8, 8, 2)
	b.rect(9, 4, 6, 3, 1)
end

DEFS.keyboard = function(b)
	b.ring(2, 6, 20, 12, 2, 3)
	b.disc(6, 9, 2, 2)
	b.disc(11, 9, 2, 2)
	b.disc(16, 9, 2, 2)
	b.line(7, 14, 17, 14, 2)
end

DEFS.memory = function(b)
	b.ring(6, 6, 12, 12, 2, 2)
	for _, p in ipairs({ 9, 15 }) do
		b.line(p, 3, p, 6, 2)
		b.line(p, 18, p, 21, 2)
		b.line(3, p, 6, p, 2)
		b.line(18, p, 21, p, 2)
	end
end

DEFS.signal = function(b)
	b.rect(4, 14, 4, 6, 1)
	b.rect(10, 9, 4, 11, 1)
	b.rect(16, 4, 4, 16, 1)
end

DEFS.clock = function(b)
	b.ring(3, 3, 18, 18, 2)
	b.line(12, 7, 12, 12, 2)
	b.line(12, 12, 16, 14, 2)
end

DEFS.check = function(b)
	b.line(5, 13, 10, 18, 2.4)
	b.line(10, 18, 19, 7, 2.4)
end

DEFS.close = function(b)
	b.line(6, 6, 18, 18, 2.2)
	b.line(18, 6, 6, 18, 2.2)
end

DEFS.chevron = function(b)
	b.line(6, 9, 12, 15, 2.2)
	b.line(12, 15, 18, 9, 2.2)
end

DEFS.menu = function(b)
	b.rect(4, 6, 16, 2, 1)
	b.rect(4, 11, 16, 2, 1)
	b.rect(4, 16, 16, 2, 1)
end

DEFS.search = function(b)
	b.ring(3, 3, 14, 14, 2)
	b.line(15, 15, 21, 21, 2.2)
end

DEFS.palette = function(b)
	b.ring(2, 2, 20, 20, 2)
	b.disc(6, 10, 3, 3)
	b.disc(10, 6, 3, 3)
	b.disc(15, 7, 3, 3)
	b.disc(16, 12, 3, 3)
end

DEFS.info = function(b)
	b.ring(2, 2, 20, 20, 2)
	b.disc(11, 6, 2, 2)
	b.line(12, 10, 12, 17, 2)
end

DEFS.warning = function(b)
	b.line(12, 3, 22, 20, 2)
	b.line(22, 20, 2, 20, 2)
	b.line(2, 20, 12, 3, 2)
	b.line(12, 9, 12, 14, 2)
	b.disc(11, 16, 2, 2)
end

DEFS.success = function(b)
	b.ring(2, 2, 20, 20, 2)
	b.line(7, 12.5, 10.5, 16, 2)
	b.line(10.5, 16, 17, 9, 2)
end

DEFS.copy = function(b)
	b.ring(8, 8, 13, 13, 2, 3)
	b.ring(3, 3, 13, 13, 2, 3)
end

DEFS.grip = function(b)
	b.line(20, 9, 9, 20, 2)
	b.line(20, 15, 15, 20, 2)
end

DEFS.save = function(b)
	b.ring(4, 4, 16, 16, 2, 3)
	b.rect(8, 4, 8, 5, 1)
	b.rect(8, 13, 8, 7, 1)
end

DEFS.list = function(b)
	b.disc(4, 6, 3, 3)
	b.disc(4, 11, 3, 3)
	b.disc(4, 16, 3, 3)
	b.line(10, 7.5, 20, 7.5, 2)
	b.line(10, 12.5, 20, 12.5, 2)
	b.line(10, 17.5, 20, 17.5, 2)
end

function Icons.makeMenu(parent, size, color)
	local b = Icons.make("menu", parent, size, color)
	function b.setOpen(o, t)
		local top, mid, bot = b.Parts[1].inst, b.Parts[2].inst, b.Parts[3].inst
		tween(top, { Position = UDim2.fromScale(0.5, o and 0.5 or 7 / 24), Rotation = o and 45 or 0 }, t)
		tween(mid, { BackgroundTransparency = o and 1 or 0 }, t)
		tween(bot, { Position = UDim2.fromScale(0.5, o and 0.5 or 17 / 24), Rotation = o and -45 or 0 }, t)
	end
	return b
end

local function ripple(host, pos, color)
	local win = host:FindFirstAncestor("Window")
	local sc = win and win:FindFirstChild("Scale")
	local f = sc and sc.Scale or 1
	local rel = (pos - host.AbsolutePosition) / f
	local size = math.max(host.AbsoluteSize.X, host.AbsoluteSize.Y) / f * 2.2
	local r = create("Frame", {
		Parent = host,
		BackgroundColor3 = color or C.onSurface,
		BackgroundTransparency = 0.82,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(rel.X, rel.Y),
		Size = UDim2.fromOffset(0, 0),
		ZIndex = 0,
	}, { corner(9999) })
	tween(r, { Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1 }, 0.55)
	task.delay(0.6, function()
		r:Destroy()
	end)
end

local function interact(host, radius, color, noRipple)
	local layer = create("Frame", {
		Parent = host,
		Name = "StateLayer",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = color or C.onSurface,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 0,
	}, { corner(radius) })

	host.MouseEnter:Connect(function()
		tween(layer, { BackgroundTransparency = 0.92 }, 0.12)
	end)
	host.MouseLeave:Connect(function()
		tween(layer, { BackgroundTransparency = 1 }, 0.15)
	end)
	host.InputBegan:Connect(function(input)
		if isPress(input) then
			tween(layer, { BackgroundTransparency = 0.86 }, 0.08)
			if not noRipple then
				local pos
				if input.UserInputType == Enum.UserInputType.Touch then
					pos = Vector2.new(input.Position.X, input.Position.Y)
				else
					pos = UserInputService:GetMouseLocation()
				end
				ripple(host, pos, color)
			end
		end
	end)
	host.InputEnded:Connect(function(input)
		if isPress(input) then
			local touch = input.UserInputType == Enum.UserInputType.Touch
			tween(layer, { BackgroundTransparency = touch and 1 or 0.92 }, 0.15)
		end
	end)
	return layer
end

local Menu = {}
Menu.__index = Menu

local Tab = {}
Tab.__index = Tab

local SAVE_FILE = "MD3Menu_config.json"
local CAN_FILE = type(readfile) == "function" and type(writefile) == "function" and type(isfile) == "function"

local function readSaved()
	if not CAN_FILE then
		return nil
	end
	local ok, data = pcall(function()
		if isfile(SAVE_FILE) then
			return HttpService:JSONDecode(readfile(SAVE_FILE))
		end
		return nil
	end)
	if ok and type(data) == "table" then
		return data
	end
	return nil
end

function Menu:_saveFile()
	if not CAN_FILE or self._restoring then
		return
	end
	local ok, json = pcall(function()
		return HttpService:JSONEncode({
			Config = self:ExportConfig(),
			Slots = self.Slots,
			Mode = Theme.Mode,
			Accent = Theme.Accent,
		})
	end)
	if ok and json ~= self._lastSave then
		self._lastSave = json
		pcall(writefile, SAVE_FILE, json)
	end
end

function Menu:_clampPos(pos, dx, dy)
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	local win = self.Window
	local hw = win.Size.X.Offset * self.BaseScale / 2
	local hh = win.Size.Y.Offset * self.BaseScale / 2
	local cx = pos.X.Scale * vp.X + pos.X.Offset + (dx or 0)
	local cy = pos.Y.Scale * vp.Y + pos.Y.Offset + (dy or 0)
	cx = math.clamp(cx, 80 - hw, vp.X - 80 + hw)
	cy = math.clamp(cy, hh, math.max(hh, vp.Y - 56 + hh))
	return UDim2.new(pos.X.Scale, cx - pos.X.Scale * vp.X, pos.Y.Scale, cy - pos.Y.Scale * vp.Y)
end

function Menu:_fit()
	local cam = workspace.CurrentCamera
	if not cam or not self.Window.Parent then
		return
	end
	local vp = cam.ViewportSize
	local s = self.BaseScale
	self.MaxSize = Vector2.new(math.max(420, (vp.X - 24) / s), math.max(320, (vp.Y - 24) / s))
	self.MinSize = Vector2.new(math.min(560, self.MaxSize.X), math.min(380, self.MaxSize.Y))
	local win = self.Window
	local w = math.clamp(win.Size.X.Offset, self.MinSize.X, self.MaxSize.X)
	if self.Collapsed then
		self._fullH = math.clamp(self._fullH or 520, self.MinSize.Y, self.MaxSize.Y)
		win.Size = UDim2.fromOffset(w, win.Size.Y.Offset)
	else
		win.Size = UDim2.fromOffset(w, math.clamp(win.Size.Y.Offset, self.MinSize.Y, self.MaxSize.Y))
	end
	win.Position = self:_clampPos(win.Position)
	self:_layout()
end

function Tab:_o()
	self._n += 1
	return self._n
end

function Menu:_connect(signal, fn)
	local c = signal:Connect(fn)
	table.insert(self._conns, c)
	return c
end

function Menu:_changed()
	for _, f in ipairs(self._listeners) do
		f()
	end
end

local function register(tab, inst, name)
	table.insert(tab.Menu.Rows, {
		inst = inst,
		name = name or "",
		tab = tab.Root or tab,
		group = tab.IsGroup and tab or nil,
	})
end

local function bind(menu, o, ctl)
	if o.Persist ~= false then
		menu.Controls[o.Name] = ctl
	end
end

local function row(tab, height, clickable, name)
	local props = {
		Parent = tab.Page,
		LayoutOrder = tab:_o(),
		Size = UDim2.new(1, 0, 0, height),
		BackgroundColor3 = C.container,
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}
	local class = "Frame"
	if clickable then
		class = "TextButton"
		props.Text = ""
		props.AutoButtonColor = false
	end
	local r = create(class, props, { corner(16) })
	if clickable then
		interact(r, 16, C.onSurface)
	end
	register(tab, r, name)
	return r
end

local function headline(r, o, h, rightPad, iconY)
	local x = 16
	if o.Icon then
		local ic = Icons.make(o.Icon, r, 24, C.onSurfaceVariant)
		ic.Root.Position = UDim2.fromOffset(16, iconY or (math.floor(h / 2) - 12))
		x = 56
	end
	local hasDesc = o.Description ~= nil
	text({
		Parent = r,
		Position = UDim2.fromOffset(x, hasDesc and 10 or 0),
		Size = UDim2.new(1, -(x + rightPad), 0, hasDesc and 22 or h),
		Text = o.Name,
		TextSize = 15,
		Font = FONT.Medium,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	if hasDesc then
		text({
			Parent = r,
			Position = UDim2.fromOffset(x, 32),
			Size = UDim2.new(1, -(x + rightPad), 0, 18),
			Text = o.Description,
			TextSize = 12,
			TextColor3 = C.onSurfaceVariant,
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
	end
	return x
end

local function dragRegion(menu, host, scroll, onMove, onState)
	local dragging = false
	host.InputBegan:Connect(function(input)
		if isPress(input) then
			dragging = true
			if scroll then
				scroll.ScrollingEnabled = false
			end
			if onState then
				onState(true)
			end
			onMove(input)
		end
	end)
	menu:_connect(UserInputService.InputChanged, function(input)
		if dragging and isMove(input) then
			onMove(input)
		end
	end)
	menu:_connect(UserInputService.InputEnded, function(input)
		if dragging and isPress(input) then
			dragging = false
			if scroll then
				scroll.ScrollingEnabled = true
			end
			if onState then
				onState(false)
			end
		end
	end)
	return function()
		return dragging
	end
end

function Menu.new(cfg, restore)
	restore = restore or {}
	local self = setmetatable({
		Cfg = cfg,
		Config = {},
		Controls = {},
		Switches = {},
		Tabs = {},
		Rows = {},
		Sections = {},
		Groups = {},
		Visible = restore.Visible ~= false,
		Collapsed = false,
		BaseScale = restore.BaseScale or 1,
		ToggleKey = restore.ToggleKey or cfg.ToggleKey or Enum.KeyCode.RightShift,
		Title = cfg.Title or "MD3 Menu",
		Slots = restore.Slots or {},
		ToastsEnabled = true,
		ToastTime = 3,
		Born = restore.Born or os.clock(),
		Stats = { FPS = 60, Ping = 0, Memory = 0, Players = #Players:GetPlayers(), Session = 0 },
		_conns = {},
		_listeners = {},
		_ticks = {},
		_toasts = {},
		_toastN = 0,
		_vis = 0,
		_ignoreUntil = 0,
		_restoring = restore.Config ~= nil,
		_query = "",
	}, Menu)

	local old = PlayerGui:FindFirstChild("MD3Menu")
	if old then
		old:Destroy()
	end

	local gui = create("ScreenGui", {
		Name = "MD3Menu",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 100,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = PlayerGui,
	})
	self.Gui = gui

	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	self.MaxSize = Vector2.new(
		math.max(420, (vp.X - 24) / self.BaseScale),
		math.max(320, (vp.Y - 24) / self.BaseScale)
	)
	self.MinSize = Vector2.new(math.min(560, self.MaxSize.X), math.min(380, self.MaxSize.Y))
	local w = restore.WinSize and restore.WinSize.X or math.min(780, self.MaxSize.X)
	local h = restore.WinSize and restore.WinSize.Y or math.min(540, self.MaxSize.Y)

	local win = create("CanvasGroup", {
		Parent = gui,
		Name = "Window",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = restore.WinPos or UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(w, h),
		BackgroundColor3 = C.surface,
		BorderSizePixel = 0,
	}, {
		corner(28),
		stroke(C.outlineVariant, 1),
		create("UIScale", { Name = "Scale", Scale = self.BaseScale }),
	})
	self.Window = win
	self.Scale = win.Scale

	self.HeaderBg = create("Frame", {
		Parent = win,
		Size = UDim2.new(1, 0, 0, 64),
		BackgroundColor3 = C.surface,
		BorderSizePixel = 0,
	}, { corner(28) })
	self.HeaderFill = create("Frame", {
		Parent = win,
		Position = UDim2.fromOffset(0, 32),
		Size = UDim2.new(1, 0, 0, 32),
		BackgroundColor3 = C.surface,
		BorderSizePixel = 0,
	})
	local header = create("Frame", {
		Parent = win,
		Name = "Header",
		Size = UDim2.new(1, 0, 0, 64),
		BackgroundTransparency = 1,
	})
	local logo = create("Frame", {
		Parent = header,
		Position = UDim2.fromOffset(20, 14),
		Size = UDim2.fromOffset(36, 36),
		BackgroundColor3 = C.primaryContainer,
		BorderSizePixel = 0,
	}, { corner(18) })
	Icons.make("bolt", logo, 20, C.onPrimaryContainer).center()
	text({
		Parent = header,
		Position = UDim2.fromOffset(68, 10),
		Size = UDim2.fromOffset(180, 26),
		Text = self.Title,
		Font = FONT.Bold,
		TextSize = 20,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	self.Subtitle = text({
		Parent = header,
		Position = UDim2.fromOffset(68, 35),
		Size = UDim2.fromOffset(180, 16),
		Text = "",
		TextSize = 12,
		TextColor3 = C.onSurfaceVariant,
	})

	local closeBtn = create("TextButton", {
		Parent = header,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -16, 0.5, 0),
		Size = UDim2.fromOffset(40, 40),
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Text = "",
		ClipsDescendants = true,
		BorderSizePixel = 0,
	}, { corner(20) })
	interact(closeBtn, 20, C.onSurface)
	Icons.make("close", closeBtn, 20, C.onSurfaceVariant).center()
	closeBtn.MouseButton1Click:Connect(function()
		self:SetVisible(false)
	end)

	local minBtn = create("TextButton", {
		Parent = header,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -60, 0.5, 0),
		Size = UDim2.fromOffset(40, 40),
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Text = "",
		ClipsDescendants = true,
		BorderSizePixel = 0,
	}, { corner(20) })
	interact(minBtn, 20, C.onSurface)
	self.MinIcon = Icons.make("minus", minBtn, 20, C.onSurfaceVariant).center()
	self.MaxIcon = Icons.make("chevron", minBtn, 20, C.onSurfaceVariant).center()
	self.MaxIcon.Root.Visible = false
	minBtn.MouseButton1Click:Connect(function()
		self:SetCollapsed(not self.Collapsed)
	end)

	local searchWrap = create("Frame", {
		Parent = header,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -108, 0.5, 0),
		Size = UDim2.fromOffset(200, 40),
		BackgroundColor3 = C.containerHighest,
		BorderSizePixel = 0,
	}, { corner(20) })
	local sIcon = Icons.make("search", searchWrap, 20, C.onSurfaceVariant)
	sIcon.Root.Position = UDim2.fromOffset(12, 10)
	local searchBox = create("TextBox", {
		Parent = searchWrap,
		Position = UDim2.fromOffset(40, 0),
		Size = UDim2.new(1, -72, 1, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Text = "",
		PlaceholderText = "Search",
		PlaceholderColor3 = C.onSurfaceVariant,
		TextColor3 = C.onSurface,
		Font = FONT.Medium,
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
	})
	local clearBtn = create("TextButton", {
		Parent = searchWrap,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.fromOffset(24, 24),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		Visible = false,
	})
	Icons.make("close", clearBtn, 16, C.onSurfaceVariant).center()
	searchBox:GetPropertyChangedSignal("Text"):Connect(function()
		clearBtn.Visible = searchBox.Text ~= ""
		self:Search(searchBox.Text)
	end)
	clearBtn.MouseButton1Click:Connect(function()
		searchBox.Text = ""
	end)
	self.SearchWrap = searchWrap
	self.SearchBox = searchBox
	searchBox.FocusLost:Connect(function(_, input)
		if input and input.KeyCode == Enum.KeyCode.Escape then
			searchBox.Text = ""
		end
	end)

	local dragging, dragStart, startPos = false, nil, nil
	header.InputBegan:Connect(function(input)
		if isPress(input) then
			dragging = true
			dragStart = input.Position
			startPos = win.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
				end
			end)
		end
	end)
	self:_connect(UserInputService.InputChanged, function(input)
		if dragging and isMove(input) then
			local d = input.Position - dragStart
			win.Position = self:_clampPos(startPos, d.X, d.Y)
		end
	end)

	self.Rail = create("ScrollingFrame", {
		Parent = win,
		Name = "Rail",
		Position = UDim2.fromOffset(0, 64),
		Size = UDim2.new(0, 88, 1, -64),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 0,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
	}, {
		create("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }),
		padding(0, 0, 8, 8),
	})

	self.Content = create("Frame", {
		Parent = win,
		Name = "Content",
		Position = UDim2.fromOffset(96, 64),
		Size = UDim2.new(1, -112, 1, -84),
		BackgroundTransparency = 1,
	})

	self.Empty = text({
		Parent = self.Content,
		Name = "Empty",
		Size = UDim2.fromScale(1, 1),
		Text = "",
		TextSize = 15,
		Font = FONT.Medium,
		TextColor3 = C.onSurfaceVariant,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextWrapped = true,
		Visible = false,
		ZIndex = 2,
	})

	self.Grip = create("TextButton", {
		Parent = win,
		Name = "Grip",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -4, 1, -4),
		Size = UDim2.fromOffset(28, 28),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 20,
	})
	Icons.make("grip", self.Grip, 16, C.outline).center()
	local resizing, rStart, rSize, rPos = false, nil, nil, nil
	self.Grip.InputBegan:Connect(function(input)
		if isPress(input) then
			resizing = true
			rStart = input.Position
			rSize = Vector2.new(win.Size.X.Offset, win.Size.Y.Offset)
			rPos = win.Position
		end
	end)
	self:_connect(UserInputService.InputChanged, function(input)
		if resizing and isMove(input) then
			local d = (input.Position - rStart) / self.BaseScale
			local nw = math.clamp(rSize.X + d.X, self.MinSize.X, self.MaxSize.X)
			local nh = math.clamp(rSize.Y + d.Y, self.MinSize.Y, self.MaxSize.Y)
			win.Size = UDim2.fromOffset(nw, nh)
			win.Position = UDim2.new(
				rPos.X.Scale, rPos.X.Offset + (nw - rSize.X) * self.BaseScale / 2,
				rPos.Y.Scale, rPos.Y.Offset + (nh - rSize.Y) * self.BaseScale / 2
			)
			self:_layout()
		end
	end)
	self:_connect(UserInputService.InputEnded, function(input)
		if resizing and isPress(input) then
			resizing = false
		end
	end)

	self.ToastHost = create("Frame", {
		Parent = gui,
		Name = "Toasts",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -20, 0, 20),
		Size = UDim2.new(0, math.min(330, vp.X - 40), 1, -40),
		BackgroundTransparency = 1,
		ZIndex = 10,
	}, {
		create("UIListLayout", {
			Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
			VerticalAlignment = Enum.VerticalAlignment.Bottom,
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
		}),
	})

	self:_buildWatermark(restore)

	local camNow = workspace.CurrentCamera
	if camNow then
		self:_connect(camNow:GetPropertyChangedSignal("ViewportSize"), function()
			self:_fit()
		end)
	end

	local frames, elapsed = 0, 0
	self:_connect(RunService.Heartbeat, function(dt)
		frames += 1
		elapsed += dt
		if elapsed >= 0.5 then
			local st = self.Stats
			st.FPS = math.floor(frames / elapsed + 0.5)
			pcall(function()
				st.Ping = math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue())
			end)
			pcall(function()
				st.Memory = math.floor(Stats:GetTotalMemoryUsageMb())
			end)
			st.Players = #Players:GetPlayers()
			st.Session = os.clock() - self.Born
			frames, elapsed = 0, 0
			for _, f in ipairs(self._ticks) do
				f(st)
			end
			self._saveN = (self._saveN or 0) + 1
			if self._saveN % 6 == 0 then
				self:_saveFile()
			end
		end
	end)

	self:_connect(UserInputService.InputBegan, function(input, gp)
		if gp or os.clock() < self._ignoreUntil then
			return
		end
		if input.KeyCode == self.ToggleKey then
			self:SetVisible(not self.Visible)
			return
		end
		if
			input.KeyCode == Enum.KeyCode.F
			and self.Visible
			and not self.Collapsed
			and self.SearchWrap.Visible
			and (UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.RightControl))
		then
			local prev = self.SearchBox.Text
			self.SearchBox:CaptureFocus()
			task.defer(function()
				self.SearchBox.Text = prev
			end)
		end
	end)

	if cfg.Build then
		cfg.Build(self)
	end

	if restore.Config then
		self:ImportConfig(restore.Config)
	else
		local saved = readSaved()
		if saved then
			self._restoring = true
			if type(saved.Slots) == "table" then
				self.Slots = saved.Slots
			end
			if type(saved.Config) == "table" then
				self:ImportConfig(saved.Config)
			end
			self._restoring = false
		end
	end

	if restore.Groups then
		for _, g in ipairs(self.Groups) do
			local v = restore.Groups[g.key]
			if v ~= nil then
				g.setOpen(v)
			end
		end
	end

	local target = self.Tabs[1]
	if restore.Tab then
		for _, t in ipairs(self.Tabs) do
			if t.Name == restore.Tab then
				target = t
			end
		end
	end
	if target then
		self:SelectTab(target, true)
	end

	for _, f in ipairs(self._ticks) do
		f(self.Stats)
	end

	self:_layout()
	self._restoring = false

	if restore.Collapsed then
		self:SetCollapsed(true, true)
	end

	if restore.Config then
		win.Visible = self.Visible
		self.WM.SetOpen(self.Visible, 0)
	else
		self.Visible = true
		self:SetVisible(true)
		self:Notify("Menu ready. Press " .. self.ToggleKey.Name .. " or tap the chip to toggle.", "success")
	end

	if self._onVisibilityChanged then
		pcall(self._onVisibilityChanged, self.Visible)
	end
	return self
end

function Menu:_layout()
	local w = self.Window.Size.X.Offset
	local sw = math.clamp(w - 420, 0, 240)
	self.SearchWrap.Visible = sw >= 120
	self.SearchWrap.Size = UDim2.fromOffset(sw, 40)
end

function Menu:_buildWatermark(restore)
	local gui = self.Gui

	local wm = create("TextButton", {
		Parent = gui,
		Name = "Watermark",
		AnchorPoint = restore.WMAnchor or Vector2.new(0.5, 0),
		Position = restore.WMPos or UDim2.new(0.5, 0, 0, 14),
		Size = UDim2.fromOffset(0, 44),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = C.containerHigh,
		AutoButtonColor = false,
		Text = "",
		BorderSizePixel = 0,
		ZIndex = 5,
	}, { corner(22) })
	local wmStroke = stroke(C.outlineVariant, 1)
	wmStroke.Parent = wm
	interact(wm, 22, C.onSurface, true)

	local body = create("Frame", {
		Parent = wm,
		Size = UDim2.new(0, 0, 1, 0),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
	}, { hlist(10), padding(8, 8, 0, 0) })

	local brand = create("Frame", {
		Parent = body,
		LayoutOrder = 1,
		Size = UDim2.fromOffset(0, 44),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
	}, { hlist(8) })
	local dot = create("Frame", {
		Parent = brand,
		LayoutOrder = 1,
		Size = UDim2.fromOffset(28, 28),
		BackgroundColor3 = C.primaryContainer,
		BorderSizePixel = 0,
	}, { corner(14) })
	Icons.make("bolt", dot, 16, C.onPrimaryContainer).center()
	local titleL = text({
		Parent = brand,
		LayoutOrder = 2,
		Size = UDim2.fromOffset(0, 44),
		AutomaticSize = Enum.AutomaticSize.X,
		Text = self.Title,
		Font = FONT.Bold,
		TextSize = 14,
	})

	local function seg(order)
		local f = create("Frame", {
			Parent = body,
			LayoutOrder = order,
			Size = UDim2.fromOffset(0, 44),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
		}, { hlist(7) })
		create("Frame", {
			Parent = f,
			LayoutOrder = 0,
			Size = UDim2.fromOffset(1, 20),
			BackgroundColor3 = C.outlineVariant,
			BorderSizePixel = 0,
		})
		return f
	end

	local segFps = seg(2)
	text({
		Parent = segFps,
		LayoutOrder = 1,
		Size = UDim2.fromOffset(22, 44),
		Text = "FPS",
		TextSize = 11,
		Font = FONT.Medium,
		TextColor3 = C.onSurfaceVariant,
	})
	local fpsL = text({
		Parent = segFps,
		LayoutOrder = 2,
		Size = UDim2.fromOffset(30, 44),
		Text = "60",
		TextSize = 14,
		Font = FONT.Bold,
	})
	local graph = create("Frame", {
		Parent = segFps,
		LayoutOrder = 3,
		Size = UDim2.fromOffset(48, 20),
		BackgroundTransparency = 1,
	}, {
		create("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Bottom,
			Padding = UDim.new(0, 1),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	local bars, hist = {}, {}
	for i = 1, 12 do
		hist[i] = 60
		bars[i] = create("Frame", {
			Parent = graph,
			LayoutOrder = i,
			Size = UDim2.new(0, 3, 0.5, 0),
			BackgroundColor3 = C.primary,
			BorderSizePixel = 0,
		}, { corner(1) })
	end

	local segPing = seg(3)
	local sig = Icons.make("signal", segPing, 18, C.good)
	sig.Root.LayoutOrder = 1
	local pingL = text({
		Parent = segPing,
		LayoutOrder = 2,
		Size = UDim2.fromOffset(52, 44),
		Text = "0 ms",
		TextSize = 14,
		Font = FONT.Bold,
	})

	local segMem = seg(4)
	local mem = Icons.make("memory", segMem, 18, C.onSurfaceVariant)
	mem.Root.LayoutOrder = 1
	local memL = text({
		Parent = segMem,
		LayoutOrder = 2,
		Size = UDim2.fromOffset(58, 44),
		Text = "0 MB",
		TextSize = 14,
		Font = FONT.Bold,
	})

	local segTime = seg(5)
	local clk = Icons.make("clock", segTime, 18, C.onSurfaceVariant)
	clk.Root.LayoutOrder = 1
	local timeL = text({
		Parent = segTime,
		LayoutOrder = 2,
		Size = UDim2.fromOffset(42, 44),
		Text = os.date("%H:%M"),
		TextSize = 14,
		Font = FONT.Bold,
	})

	local mbtn = create("Frame", {
		Parent = body,
		LayoutOrder = 9,
		Size = UDim2.fromOffset(32, 32),
		BackgroundColor3 = C.containerHighest,
		BorderSizePixel = 0,
	}, { corner(16) })
	local mic = Icons.makeMenu(mbtn, 20, C.onSurfaceVariant)
	mic.center()

	local WM = {
		Root = wm,
		Parts = { fps = segFps, ping = segPing, mem = segMem, time = segTime, graph = graph, title = titleL },
	}

	function WM.SetOpen(o, t)
		mic.setOpen(o, t)
		tween(mbtn, { BackgroundColor3 = o and C.primaryContainer or C.containerHighest }, t)
		tween(wmStroke, { Color = o and C.primary or C.outlineVariant }, t)
		mic.tweenColor(o and C.onPrimaryContainer or C.onSurfaceVariant, t)
	end

	function WM.SetSegment(name, v)
		if WM.Parts[name] then
			WM.Parts[name].Visible = v
		end
	end

	function WM.SetPosition(name)
		if name == "Top Left" then
			wm.AnchorPoint = Vector2.new(0, 0)
			wm.Position = UDim2.new(0, 14, 0, 14)
		elseif name == "Top Right" then
			wm.AnchorPoint = Vector2.new(1, 0)
			wm.Position = UDim2.new(1, -14, 0, 14)
		elseif name == "Bottom Center" then
			wm.AnchorPoint = Vector2.new(0.5, 1)
			wm.Position = UDim2.new(0.5, 0, 1, -14)
		elseif name == "Bottom Left" then
			wm.AnchorPoint = Vector2.new(0, 1)
			wm.Position = UDim2.new(0, 14, 1, -14)
		else
			wm.AnchorPoint = Vector2.new(0.5, 0)
			wm.Position = UDim2.new(0.5, 0, 0, 14)
		end
	end

	self.WM = WM
	self.Watermark = wm
	WM.SetSegment("graph", false)
	WM.SetSegment("mem", false)
	WM.SetSegment("time", false)
	WM.SetOpen(true, 0)

	table.insert(self._ticks, function(st)
		fpsL.Text = tostring(st.FPS)
		fpsL.TextColor3 = fpsColor(st.FPS)
		table.remove(hist, 1)
		table.insert(hist, st.FPS)
		for i = 1, 12 do
			tween(bars[i], { Size = UDim2.new(0, 3, math.clamp(hist[i] / 120, 0.08, 1), 0) }, 0.3)
			bars[i].BackgroundColor3 = (i == 12) and fpsColor(st.FPS) or C.primary
			bars[i].BackgroundTransparency = (i == 12) and 0 or 0.35
		end
		pingL.Text = st.Ping .. " ms"
		pingL.TextColor3 = pingColor(st.Ping)
		local level = st.Ping <= 80 and 3 or (st.Ping <= 160 and 2 or 1)
		sig.tweenColor(pingColor(st.Ping), 0.2)
		for i, p in ipairs(sig.Parts) do
			p.inst.BackgroundTransparency = (i <= level) and 0 or 0.7
		end
		memL.Text = st.Memory .. " MB"
		timeL.Text = os.date("%H:%M")
	end)

	local dragging, moved, dragStart, startAbs = false, false, nil, nil
	wm.InputBegan:Connect(function(input)
		if isPress(input) then
			dragging, moved = true, false
			dragStart = input.Position
		end
	end)
	self:_connect(UserInputService.InputChanged, function(input)
		if dragging and isMove(input) then
			local d = input.Position - dragStart
			if not moved and d.Magnitude > 6 then
				moved = true
				local abs, size = wm.AbsolutePosition, wm.AbsoluteSize
				wm.AnchorPoint = Vector2.new(0.5, 0)
				wm.Position = UDim2.fromOffset(abs.X + size.X / 2, abs.Y)
				startAbs = Vector2.new(abs.X, abs.Y)
			end
			if moved then
				local cam = workspace.CurrentCamera
				local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
				local size = wm.AbsoluteSize
				local x = math.clamp(startAbs.X + d.X + size.X / 2, size.X / 2 + 8, vp.X - size.X / 2 - 8)
				local y = math.clamp(startAbs.Y + d.Y, 8, vp.Y - size.Y - 8)
				wm.Position = UDim2.fromOffset(x, y)
			end
		end
	end)
	self:_connect(UserInputService.InputEnded, function(input)
		if dragging and isPress(input) then
			dragging = false
			if not moved then
				self:SetVisible(not self.Visible)
			end
		end
	end)
end

function Menu:SetVisible(v)
	self.Visible = v
	if self._onVisibilityChanged then
		pcall(self._onVisibilityChanged, v)
	end
	self.WM.SetOpen(v, 0.25)
	local win, scale = self.Window, self.Scale
	self._vis += 1
	local id = self._vis
	if v then
		for _, f in ipairs(self._ticks) do
			f(self.Stats)
		end
		win.Visible = true
		win.GroupTransparency = 1
		scale.Scale = self.BaseScale * 0.94
		tween(scale, { Scale = self.BaseScale }, 0.25)
		tween(win, { GroupTransparency = 0 }, 0.2)
	else
		tween(scale, { Scale = self.BaseScale * 0.94 }, 0.18)
		tween(win, { GroupTransparency = 1 }, 0.18)
		task.delay(0.2, function()
			if self._vis == id then
				win.Visible = false
			end
		end)
	end
end

function Menu:SetCollapsed(c, instant)
	self.Collapsed = c
	self._col = (self._col or 0) + 1
	local id = self._col
	local win = self.Window
	local t = instant and 0 or 0.25
	self.MinIcon.Root.Visible = not c
	self.MaxIcon.Root.Visible = c
	if c then
		self._fullH = win.Size.Y.Offset
		tween(win, { Size = UDim2.fromOffset(win.Size.X.Offset, 64) }, t)
		local function hide()
			if self._col == id then
				self.Rail.Visible = false
				self.Content.Visible = false
				self.Grip.Visible = false
			end
		end
		if instant then
			hide()
		else
			task.delay(t, hide)
		end
	else
		self.Rail.Visible = true
		self.Content.Visible = true
		self.Grip.Visible = true
		tween(win, { Size = UDim2.fromOffset(win.Size.X.Offset, self._fullH or 520) }, t)
	end
end

function Menu:SetScale(s)
	self.BaseScale = s
	self.Scale.Scale = s
	self:_fit()
end

function Menu:Notify(msg, kind)
	if self._restoring or not self.ToastsEnabled then
		return
	end
	kind = kind or "info"
	local iconName = "info"
	local col = C.inversePrimary
	if kind == "success" then
		iconName, col = "success", C.toastGood
	elseif kind == "warning" then
		iconName, col = "warning", C.toastWarn
	elseif kind == "error" then
		iconName, col = "warning", C.toastBad
	end

	if #self._toasts >= 4 then
		local oldest = table.remove(self._toasts, 1)
		if oldest.Parent then
			oldest:Destroy()
		end
	end

	self._toastN += 1
	local toast = create("CanvasGroup", {
		Parent = self.ToastHost,
		LayoutOrder = self._toastN,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = C.inverseSurface,
		BorderSizePixel = 0,
		GroupTransparency = 1,
	}, { corner(14), padding(50, 16, 14, 14) })
	local ic = Icons.make(iconName, toast, 22, col)
	ic.Root.Position = UDim2.fromOffset(-34, -1)
	text({
		Parent = toast,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Text = msg,
		TextSize = 14,
		Font = FONT.Medium,
		TextColor3 = C.inverseOnSurface,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
	})
	table.insert(self._toasts, toast)
	tween(toast, { GroupTransparency = 0 }, 0.2)

	local gone = false
	local function dismiss()
		if gone or not toast.Parent then
			return
		end
		gone = true
		tween(toast, { GroupTransparency = 1 }, 0.25)
		task.delay(0.27, function()
			local idx = table.find(self._toasts, toast)
			if idx then
				table.remove(self._toasts, idx)
			end
			if toast.Parent then
				toast:Destroy()
			end
		end)
	end
	toast.Active = true
	toast.InputBegan:Connect(function(input)
		if isPress(input) then
			dismiss()
		end
	end)
	task.delay(self.ToastTime, dismiss)
end

function Menu:Confirm(o)
	local scrim = create("TextButton", {
		Parent = self.Window,
		Name = "Scrim",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		BorderSizePixel = 0,
		ZIndex = 100,
	})
	local card = create("CanvasGroup", {
		Parent = scrim,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(math.min(340, self.Window.Size.X.Offset - 40), 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = C.containerHigh,
		BorderSizePixel = 0,
		GroupTransparency = 1,
		Active = true,
		ZIndex = 101,
	}, { corner(28), padding(24, 24, 24, 16), vlist(12) })
	text({
		Parent = card,
		LayoutOrder = 1,
		Size = UDim2.new(1, 0, 0, 28),
		Text = o.Title,
		Font = FONT.Bold,
		TextSize = 20,
	})
	text({
		Parent = card,
		LayoutOrder = 2,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Text = o.Text or "",
		TextSize = 14,
		TextColor3 = C.onSurfaceVariant,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
	})
	local actions = create("Frame", {
		Parent = card,
		LayoutOrder = 3,
		Size = UDim2.new(1, 0, 0, 40),
		BackgroundTransparency = 1,
	}, { hlist(8, Enum.VerticalAlignment.Center, Enum.HorizontalAlignment.Right) })

	local keyConn
	local closed = false
	local function close(accept)
		if closed then
			return
		end
		closed = true
		if keyConn then
			keyConn:Disconnect()
		end
		tween(scrim, { BackgroundTransparency = 1 }, 0.15)
		tween(card, { GroupTransparency = 1 }, 0.15)
		task.delay(0.17, function()
			scrim:Destroy()
		end)
		if accept and o.Callback then
			task.spawn(o.Callback)
		end
	end

	local function textButton(label, order, accept)
		local b = create("TextButton", {
			Parent = actions,
			LayoutOrder = order,
			Size = UDim2.fromOffset(0, 40),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			AutoButtonColor = false,
			Text = label,
			Font = FONT.Medium,
			TextSize = 14,
			TextColor3 = C.primary,
			ClipsDescendants = true,
			BorderSizePixel = 0,
		}, { corner(20), padding(14, 14, 0, 0) })
		interact(b, 20, C.primary)
		b.MouseButton1Click:Connect(function()
			close(accept)
		end)
	end
	textButton(o.Cancel or "Cancel", 1, false)
	textButton(o.Confirm or "Confirm", 2, true)
	scrim.MouseButton1Click:Connect(function()
		close(false)
	end)
	keyConn = UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.Escape then
			close(false)
		elseif input.KeyCode == Enum.KeyCode.Return or input.KeyCode == Enum.KeyCode.KeypadEnter then
			close(true)
		end
	end)
	table.insert(self._conns, keyConn)

	tween(scrim, { BackgroundTransparency = 0.5 }, 0.15)
	tween(card, { GroupTransparency = 0 }, 0.18)
end

function Menu:Search(q)
	q = string.lower(q or "")
	self._query = q
	local counts, gcounts = {}, {}
	for _, r in ipairs(self.Rows) do
		local m = q == "" or string.find(string.lower(r.name), q, 1, true) ~= nil
		r.inst.Visible = m
		if m then
			counts[r.tab] = (counts[r.tab] or 0) + 1
			if r.group then
				gcounts[r.group] = (gcounts[r.group] or 0) + 1
			end
		end
	end
	local any = next(counts) ~= nil
	self.Empty.Visible = q ~= "" and not any
	if q ~= "" and not any then
		self.Empty.Text = 'No results for "' .. q .. '"'
	end
	for _, s in ipairs(self.Sections) do
		s.Visible = q == ""
	end
	for _, g in ipairs(self.Groups) do
		local has = gcounts[g.group] ~= nil
		g.wrap.Visible = q == "" or has
		g.body.Visible = (q ~= "" and has) or (q == "" and g.open)
	end
	for _, t in ipairs(self.Tabs) do
		local dim = q ~= "" and counts[t] == nil
		tween(t.Label, { TextTransparency = dim and 0.6 or 0 }, 0.15)
		t.IconObj.setAlpha(dim and 0.6 or 0, 0.15)
	end
	if q ~= "" and self.Active and counts[self.Active] == nil then
		for _, t in ipairs(self.Tabs) do
			if counts[t] then
				self:SelectTab(t)
				break
			end
		end
	end
end

function Menu:ExportConfig()
	local out = {}
	for name, ctl in pairs(self.Controls) do
		out[name] = ctl.Export()
	end
	return out
end

function Menu:ImportConfig(data)
	for name, v in pairs(data) do
		local ctl = self.Controls[name]
		if ctl then
			pcall(ctl.Import, v)
		end
	end
end

function Menu:ResetAll()
	for _, ctl in pairs(self.Controls) do
		ctl.Reset()
	end
end

function Menu:Rebuild()
	local win = self.Window
	local groups = {}
	for _, g in ipairs(self.Groups) do
		groups[g.key] = g.open
	end
	local restore = {
		Groups = groups,
		Config = self:ExportConfig(),
		WinPos = win.Position,
		WinSize = Vector2.new(win.Size.X.Offset, self.Collapsed and (self._fullH or 520) or win.Size.Y.Offset),
		WMPos = self.Watermark.Position,
		WMAnchor = self.Watermark.AnchorPoint,
		Tab = self.Active and self.Active.Name or nil,
		Visible = self.Visible,
		Collapsed = self.Collapsed,
		BaseScale = self.BaseScale,
		ToggleKey = self.ToggleKey,
		Slots = self.Slots,
		Born = self.Born,
	}
	self:Destroy()
	applyScheme()
	local new = Menu.new(self.Cfg, restore)
	Menu.Current = new
	SharedEnvironment.__PlotonDLC_MENU_INSTANCE = new
	return new
end

function Menu:Destroy()
	self:_saveFile()
	for _, c in ipairs(self._conns) do
		c:Disconnect()
	end
	if Menu.Current == self then
		Menu.Current = nil
	end
	self.Gui:Destroy()
end

function Menu:AddTab(name, icon)
	local tab = setmetatable({ Menu = self, Name = name, _n = 0 }, Tab)

	local item = create("TextButton", {
		Parent = self.Rail,
		LayoutOrder = #self.Tabs + 1,
		Size = UDim2.new(1, 0, 0, 68),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
	})
	local hover = create("Frame", {
		Parent = item,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 4),
		Size = UDim2.fromOffset(56, 32),
		BackgroundColor3 = C.onSurface,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	}, { corner(16) })
	local pill = create("Frame", {
		Parent = item,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 4),
		Size = UDim2.fromOffset(0, 32),
		BackgroundColor3 = C.secondaryContainer,
		BorderSizePixel = 0,
	}, { corner(16) })
	local ic = Icons.make(icon or "dashboard", item, 24, C.onSurfaceVariant)
	ic.Root.AnchorPoint = Vector2.new(0.5, 0.5)
	ic.Root.Position = UDim2.new(0.5, 0, 0, 20)
	ic.Root.ZIndex = 2
	local lbl = text({
		Parent = item,
		Position = UDim2.fromOffset(0, 40),
		Size = UDim2.new(1, 0, 0, 18),
		Text = name,
		TextSize = 12,
		Font = FONT.Medium,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextColor3 = C.onSurfaceVariant,
	})

	item.MouseEnter:Connect(function()
		tween(hover, { BackgroundTransparency = 0.92 }, 0.12)
	end)
	item.MouseLeave:Connect(function()
		tween(hover, { BackgroundTransparency = 1 }, 0.15)
	end)

	tab.Page = create("ScrollingFrame", {
		Parent = self.Content,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = C.outline,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Visible = false,
	}, {
		vlist(8),
		padding(0, 8, 0, 8),
	})
	tab.Scroll = tab.Page
	tab.Pill, tab.IconObj, tab.Label = pill, ic, lbl

	tab.Page:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		if self.Active == tab then
			local on = tab.Page.CanvasPosition.Y > 2
			local col = on and C.containerHigh or C.surface
			tween(self.HeaderBg, { BackgroundColor3 = col }, 0.2)
			tween(self.HeaderFill, { BackgroundColor3 = col }, 0.2)
		end
	end)

	table.insert(self.Tabs, tab)
	item.MouseButton1Click:Connect(function()
		self:SelectTab(tab)
	end)
	if #self.Tabs == 1 then
		self:SelectTab(tab, true)
	end
	return tab
end

function Menu:SelectTab(tab, instant)
	local t = instant and 0 or 0.25
	for _, x in ipairs(self.Tabs) do
		local on = (x == tab)
		x.Page.Visible = on
		tween(x.Pill, { Size = UDim2.fromOffset(on and 56 or 0, 32) }, t)
		x.IconObj.tweenColor(on and C.onSecondaryContainer or C.onSurfaceVariant, t)
		tween(x.Label, { TextColor3 = on and C.onSurface or C.onSurfaceVariant }, t)
		x.Label.Font = on and FONT.Bold or FONT.Medium
	end
	self.Active = tab
	self.Subtitle.Text = tab.Name
	local col = tab.Page.CanvasPosition.Y > 2 and C.containerHigh or C.surface
	tween(self.HeaderBg, { BackgroundColor3 = col }, t)
	tween(self.HeaderFill, { BackgroundColor3 = col }, t)
end

function Tab:AddSection(title)
	local s = text({
		Parent = self.Page,
		LayoutOrder = self:_o(),
		Size = UDim2.new(1, 0, 0, 32),
		Text = title,
		Font = FONT.Bold,
		TextSize = 13,
		TextColor3 = C.primary,
	}, { padding(8, 0, 10, 0) })
	table.insert(self.Menu.Sections, s)
end

function Tab:AddGroup(title, open, icon)
	local menu = self.Menu
	local entry = { open = open ~= false }
	local wrap = create("Frame", {
		Parent = self.Page,
		LayoutOrder = self:_o(),
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
	}, { vlist(8) })
	local head = create("TextButton", {
		Parent = wrap,
		LayoutOrder = 1,
		Size = UDim2.new(1, 0, 0, 48),
		BackgroundColor3 = C.containerHigh,
		AutoButtonColor = false,
		Text = "",
		ClipsDescendants = true,
		BorderSizePixel = 0,
	}, { corner(24) })
	interact(head, 24, C.onSurface)
	local x = 20
	if icon then
		local ic = Icons.make(icon, head, 22, C.primary)
		ic.Root.Position = UDim2.fromOffset(18, 13)
		x = 52
	end
	text({
		Parent = head,
		Position = UDim2.fromOffset(x, 0),
		Size = UDim2.new(1, -(x + 56), 1, 0),
		Text = title,
		Font = FONT.Bold,
		TextSize = 14,
		TextColor3 = C.primary,
	})
	local arrow = Icons.make("chevron", head, 20, C.onSurfaceVariant)
	arrow.Root.AnchorPoint = Vector2.new(0.5, 0.5)
	arrow.Root.Position = UDim2.new(1, -28, 0.5, 0)
	arrow.Root.Rotation = entry.open and 180 or 0

	local body = create("Frame", {
		Parent = wrap,
		LayoutOrder = 2,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Visible = entry.open,
	}, { vlist(8) })

	local grp = setmetatable({
		Menu = menu,
		Name = self.Name,
		Page = body,
		Scroll = self.Scroll,
		Root = self.Root or self,
		IsGroup = true,
		_n = 0,
	}, Tab)

	entry.wrap, entry.body, entry.group = wrap, body, grp
	table.insert(menu.Groups, entry)

	entry.key = self.Name .. "/" .. title
	entry.setOpen = function(v)
		entry.open = v
		if menu._query == "" then
			body.Visible = v
		end
		arrow.Root.Rotation = v and 180 or 0
	end
	head.MouseButton1Click:Connect(function()
		entry.open = not entry.open
		if menu._query == "" then
			body.Visible = entry.open
		end
		tween(arrow.Root, { Rotation = entry.open and 180 or 0 }, 0.2)
	end)
	return grp
end

function Tab:AddSwitch(o)
	local menu = self.Menu
	local state = o.Default == true
	local r = row(self, o.Description and 64 or 56, true, o.Name)
	headline(r, o, o.Description and 64 or 56, 90)

	local track = create("Frame", {
		Parent = r,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -16, 0.5, 0),
		Size = UDim2.fromOffset(52, 32),
		BackgroundColor3 = C.containerHighest,
		BorderSizePixel = 0,
	}, { corner(16) })
	local tstroke = create("UIStroke", { Parent = track, Color = C.outline, Thickness = 2 })
	local thumb = create("Frame", {
		Parent = track,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(16, 16),
		Position = UDim2.new(0, 16, 0.5, 0),
		BackgroundColor3 = C.outline,
		BorderSizePixel = 0,
	}, { corner(16) })
	local chk = Icons.make("check", thumb, 14, C.onPrimaryContainer)
	chk.center()

	local function apply(v, silent, instant)
		state = v
		menu.Config[o.Name] = v
		local t = instant and 0 or 0.2
		tween(track, { BackgroundColor3 = v and C.primary or C.containerHighest }, t)
		tween(tstroke, { Color = v and C.primary or C.outline }, t)
		tween(thumb, {
			Size = v and UDim2.fromOffset(24, 24) or UDim2.fromOffset(16, 16),
			Position = UDim2.new(0, v and 36 or 16, 0.5, 0),
			BackgroundColor3 = v and C.onPrimary or C.outline,
		}, t)
		chk.setAlpha(v and 0 or 1, t)
		menu:_changed()
		if not silent and o.Callback then
			task.spawn(o.Callback, v)
		end
	end

	r.MouseButton1Click:Connect(function()
		apply(not state)
	end)

	local api = {
		Default = o.Default == true,
		Set = function(v)
			apply(v)
		end,
		Get = function()
			return state
		end,
		Export = function()
			return state
		end,
		Import = function(v)
			apply(v == true)
		end,
		Reset = function()
			apply(o.Default == true)
		end,
	}
	menu.Switches[o.Name] = api
	bind(menu, o, api)
	apply(state, true, true)
	return api
end

function Tab:AddSlider(o)
	local menu = self.Menu
	local min, max, step = o.Min, o.Max, o.Step or 1
	local value = nil
	local r = row(self, 84, false, o.Name)

	headline(r, o, 40, 110)
	local valL = text({
		Parent = r,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -16, 0, 0),
		Size = UDim2.fromOffset(100, 40),
		TextXAlignment = Enum.TextXAlignment.Right,
		Font = FONT.Bold,
		TextSize = 14,
		TextColor3 = C.primary,
	})

	local hit = create("TextButton", {
		Parent = r,
		Position = UDim2.new(0, 16, 0, 46),
		Size = UDim2.new(1, -32, 0, 28),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
	})
	local track = create("Frame", {
		Parent = hit,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0),
		Size = UDim2.new(1, 0, 0, 6),
		BackgroundColor3 = C.secondaryContainer,
		BorderSizePixel = 0,
	}, { corner(3) })
	local fill = create("Frame", {
		Parent = track,
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = C.primary,
		BorderSizePixel = 0,
	}, { corner(3) })
	local handle = create("Frame", {
		Parent = track,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(20, 20),
		Position = UDim2.fromScale(0, 0.5),
		BackgroundColor3 = C.primary,
		BorderSizePixel = 0,
		ZIndex = 2,
	}, { corner(10) })
	local halo = create("Frame", {
		Parent = handle,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(38, 38),
		BackgroundColor3 = C.primary,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 0,
	}, { corner(19) })

	local function fmt(v)
		local s = (step < 1) and string.format("%.2f", v) or tostring(v)
		return s .. (o.Suffix or "")
	end

	local function set(v, silent)
		v = math.clamp(math.round((v - min) / step) * step + min, min, max)
		v = tonumber(string.format("%.4f", v))
		local changed = (v ~= value)
		value = v
		local p = (max - min) == 0 and 0 or (v - min) / (max - min)
		fill.Size = UDim2.fromScale(p, 1)
		handle.Position = UDim2.fromScale(p, 0.5)
		valL.Text = fmt(v)
		menu.Config[o.Name] = v
		if changed and not silent and o.Callback then
			task.spawn(o.Callback, v)
		end
	end

	local isDragging = dragRegion(menu, hit, self.Scroll, function(input)
		local p = math.clamp((input.Position.X - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
		set(min + (max - min) * p)
	end, function(on)
		tween(halo, { BackgroundTransparency = on and 0.8 or 1 }, 0.12)
	end)
	hit.MouseEnter:Connect(function()
		if not isDragging() then
			tween(halo, { BackgroundTransparency = 0.88 }, 0.12)
		end
	end)
	hit.MouseLeave:Connect(function()
		if not isDragging() then
			tween(halo, { BackgroundTransparency = 1 }, 0.15)
		end
	end)

	local default = math.clamp(o.Default or min, min, max)
	set(default, true)
	local api = {
		Set = function(v)
			set(v)
		end,
		Get = function()
			return value
		end,
		Export = function()
			return value
		end,
		Import = function(v)
			if tonumber(v) then
				set(tonumber(v))
			end
		end,
		Reset = function()
			set(default)
		end,
	}
	bind(menu, o, api)
	return api
end

function Tab:AddDropdown(o)
	local menu = self.Menu
	local default = o.Default or o.Options[1]
	local current = default

	local box = create("Frame", {
		Parent = self.Page,
		LayoutOrder = self:_o(),
		Size = UDim2.new(1, 0, 0, 56),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = C.container,
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}, { corner(16), vlist(0) })
	register(self, box, o.Name)

	local head = create("TextButton", {
		Parent = box,
		LayoutOrder = 1,
		Size = UDim2.new(1, 0, 0, 56),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		ClipsDescendants = true,
	})
	interact(head, 16, C.onSurface)
	headline(head, o, 56, 170)
	local valL = text({
		Parent = head,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -46, 0, 0),
		Size = UDim2.fromOffset(130, 56),
		TextXAlignment = Enum.TextXAlignment.Right,
		Font = FONT.Bold,
		TextSize = 14,
		TextColor3 = C.primary,
	})
	local arrow = Icons.make("chevron", head, 20, C.onSurfaceVariant)
	arrow.Root.AnchorPoint = Vector2.new(0.5, 0.5)
	arrow.Root.Position = UDim2.new(1, -26, 0.5, 0)

	local list = create("Frame", {
		Parent = box,
		LayoutOrder = 2,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Visible = false,
	}, {
		create("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }),
		padding(8, 8, 0, 8),
	})

	local buttons = {}
	local function choose(v, silent)
		if not buttons[v] then
			return
		end
		current = v
		valL.Text = v
		menu.Config[o.Name] = v
		for name, b in pairs(buttons) do
			local on = (name == v)
			b.btn.BackgroundTransparency = on and 0 or 1
			b.chk.setAlpha(on and 0 or 1, 0)
		end
		if not silent and o.Callback then
			task.spawn(o.Callback, v)
		end
	end

	for i, opt in ipairs(o.Options) do
		local b = create("TextButton", {
			Parent = list,
			LayoutOrder = i,
			Size = UDim2.new(1, 0, 0, 42),
			BackgroundColor3 = C.secondaryContainer,
			BackgroundTransparency = 1,
			AutoButtonColor = false,
			Text = "",
			ClipsDescendants = true,
			BorderSizePixel = 0,
		}, { corner(12) })
		interact(b, 12, C.onSurface)
		text({
			Parent = b,
			Position = UDim2.fromOffset(16, 0),
			Size = UDim2.new(1, -56, 1, 0),
			Text = opt,
			Font = FONT.Medium,
			TextSize = 14,
			TextColor3 = C.onSecondaryContainer,
		})
		local chk = Icons.make("check", b, 18, C.onSecondaryContainer)
		chk.Root.AnchorPoint = Vector2.new(0.5, 0.5)
		chk.Root.Position = UDim2.new(1, -24, 0.5, 0)
		buttons[opt] = { btn = b, chk = chk }
		b.MouseButton1Click:Connect(function()
			choose(opt)
			list.Visible = false
			tween(arrow.Root, { Rotation = 0 }, 0.2)
		end)
	end

	menu._dropClosers = menu._dropClosers or {}
	local function closeList()
		if list.Visible then
			list.Visible = false
			tween(arrow.Root, { Rotation = 0 }, 0.2)
		end
	end
	table.insert(menu._dropClosers, closeList)
	head.MouseButton1Click:Connect(function()
		if not list.Visible then
			for _, f in ipairs(menu._dropClosers) do
				if f ~= closeList then
					f()
				end
			end
		end
		list.Visible = not list.Visible
		tween(arrow.Root, { Rotation = list.Visible and 180 or 0 }, 0.2)
	end)

	choose(current, true)
	local api = {
		Set = function(v)
			choose(v)
		end,
		Get = function()
			return current
		end,
		Export = function()
			return current
		end,
		Import = function(v)
			choose(v)
		end,
		Reset = function()
			choose(default)
		end,
	}
	bind(menu, o, api)
	return api
end

function Tab:AddSegmented(o)
	local menu = self.Menu
	local default = o.Default or o.Options[1]
	local current = default
	local n = #o.Options
	local r = row(self, 88, false, o.Name)
	headline(r, o, 40, 16)

	local bar = create("Frame", {
		Parent = r,
		Position = UDim2.new(0, 16, 0, 46),
		Size = UDim2.new(1, -32, 0, 34),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	}, { corner(17), stroke(C.outline, 1), hlist(0), padding(3, 3, 3, 3) })

	local btns = {}
	local function choose(v, silent)
		if not btns[v] then
			return
		end
		current = v
		menu.Config[o.Name] = v
		for name, b in pairs(btns) do
			local on = (name == v)
			tween(b, {
				BackgroundTransparency = on and 0 or 1,
				TextColor3 = on and C.onSecondaryContainer or C.onSurfaceVariant,
			}, 0.15)
			b.Font = on and FONT.Bold or FONT.Medium
		end
		if not silent and o.Callback then
			task.spawn(o.Callback, v)
		end
	end

	for i, opt in ipairs(o.Options) do
		local b = create("TextButton", {
			Parent = bar,
			LayoutOrder = i,
			Size = UDim2.new(1 / n, 0, 1, 0),
			BackgroundColor3 = C.secondaryContainer,
			BackgroundTransparency = 1,
			AutoButtonColor = false,
			Text = opt,
			Font = FONT.Medium,
			TextSize = 13,
			TextColor3 = C.onSurfaceVariant,
			ClipsDescendants = true,
			BorderSizePixel = 0,
		}, { corner(14) })
		interact(b, 14, C.onSurface)
		btns[opt] = b
		b.MouseButton1Click:Connect(function()
			choose(opt)
		end)
	end

	choose(current, true)
	local api = {
		Set = function(v)
			choose(v)
		end,
		Get = function()
			return current
		end,
		Export = function()
			return current
		end,
		Import = function(v)
			choose(v)
		end,
		Reset = function()
			choose(default)
		end,
	}
	bind(menu, o, api)
	return api
end

function Tab:AddChips(o)
	local menu = self.Menu
	local selected, defaults = {}, {}
	for _, v in ipairs(o.Default or {}) do
		selected[v] = true
		defaults[v] = true
	end

	local box = create("Frame", {
		Parent = self.Page,
		LayoutOrder = self:_o(),
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = C.container,
		BorderSizePixel = 0,
	}, { corner(16), vlist(0) })
	register(self, box, o.Name)

	local head = create("Frame", {
		Parent = box,
		LayoutOrder = 1,
		Size = UDim2.new(1, 0, 0, 44),
		BackgroundTransparency = 1,
	})
	headline(head, o, 44, 16)

	local flow = create("Frame", {
		Parent = box,
		LayoutOrder = 2,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
	}, {
		create("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			Wraps = true,
			Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		padding(16, 16, 0, 16),
	})

	local chips = {}

	local function list()
		local out = {}
		for _, opt in ipairs(o.Options) do
			if selected[opt] then
				table.insert(out, opt)
			end
		end
		return out
	end

	local function refresh(opt, instant)
		local on = selected[opt] == true
		local c = chips[opt]
		local t = instant and 0 or 0.15
		tween(c.btn, { BackgroundTransparency = on and 0 or 1 }, t)
		tween(c.stroke, { Transparency = on and 1 or 0 }, t)
		c.ck.Root.Visible = on
		tween(c.label, { TextColor3 = on and C.onSecondaryContainer or C.onSurfaceVariant }, t)
	end

	local function commit(silent)
		menu.Config[o.Name] = list()
		if not silent and o.Callback then
			task.spawn(o.Callback, list())
		end
	end

	for i, opt in ipairs(o.Options) do
		local b = create("TextButton", {
			Parent = flow,
			LayoutOrder = i,
			Size = UDim2.fromOffset(0, 32),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundColor3 = C.secondaryContainer,
			BackgroundTransparency = 1,
			AutoButtonColor = false,
			Text = "",
			ClipsDescendants = true,
			BorderSizePixel = 0,
		}, { corner(8) })
		local bs = stroke(C.outline, 1)
		bs.Parent = b
		interact(b, 8, C.onSurface)
		local holder = create("Frame", {
			Parent = b,
			Size = UDim2.fromOffset(0, 32),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
		}, { hlist(6), padding(12, 12, 0, 0) })
		local ck = Icons.make("check", holder, 16, C.onSecondaryContainer)
		ck.Root.LayoutOrder = 1
		ck.Root.Visible = false
		local lb = text({
			Parent = holder,
			LayoutOrder = 2,
			Size = UDim2.fromOffset(0, 32),
			AutomaticSize = Enum.AutomaticSize.X,
			Text = opt,
			Font = FONT.Medium,
			TextSize = 13,
			TextColor3 = C.onSurfaceVariant,
		})
		chips[opt] = { btn = b, stroke = bs, ck = ck, label = lb }
		b.MouseButton1Click:Connect(function()
			selected[opt] = not selected[opt] or nil
			refresh(opt)
			commit()
		end)
		refresh(opt, true)
	end

	commit(true)
	local api = {
		Get = list,
		Export = list,
		Import = function(v)
			selected = {}
			for _, x in ipairs(v) do
				selected[x] = true
			end
			for _, opt in ipairs(o.Options) do
				refresh(opt)
			end
			commit()
		end,
		Reset = function()
			selected = {}
			for k in pairs(defaults) do
				selected[k] = true
			end
			for _, opt in ipairs(o.Options) do
				refresh(opt)
			end
			commit()
		end,
	}
	bind(menu, o, api)
	return api
end

function Tab:AddSwatches(o)
	local menu = self.Menu
	local default = o.Default or o.Options[1].Name
	local current = default
	local r = row(self, 96, false, o.Name)
	headline(r, o, 40, 16)

	local holder = create("Frame", {
		Parent = r,
		Position = UDim2.fromOffset(16, 48),
		Size = UDim2.new(1, -32, 0, 36),
		BackgroundTransparency = 1,
	}, { hlist(10) })

	local items = {}
	local function choose(name, silent)
		if not items[name] then
			return
		end
		current = name
		menu.Config[o.Name] = name
		for n, it in pairs(items) do
			local on = (n == name)
			it.ck.Root.Visible = on
			tween(it.ring, { Transparency = on and 0 or 1 }, 0.15)
		end
		if not silent and o.Callback then
			task.spawn(o.Callback, name)
		end
	end

	for i, opt in ipairs(o.Options) do
		local b = create("TextButton", {
			Parent = holder,
			LayoutOrder = i,
			Size = UDim2.fromOffset(36, 36),
			BackgroundColor3 = opt.Color,
			AutoButtonColor = false,
			Text = "",
			BorderSizePixel = 0,
		}, { corner(18) })
		local ring = stroke(C.onSurface, 2)
		ring.Transparency = 1
		ring.Parent = b
		local lum = 0.299 * opt.Color.R + 0.587 * opt.Color.G + 0.114 * opt.Color.B
		local ck = Icons.make("check", b, 20, lum > 0.6 and Color3.new(0.1, 0.1, 0.1) or Color3.new(1, 1, 1))
		ck.center()
		ck.Root.Visible = false
		items[opt.Name] = { ring = ring, ck = ck }
		b.MouseButton1Click:Connect(function()
			choose(opt.Name)
		end)
	end

	choose(current, true)
	local api = {
		Get = function()
			return current
		end,
		Export = function()
			return current
		end,
		Import = function(v)
			choose(v)
		end,
		Reset = function()
			choose(default)
		end,
	}
	bind(menu, o, api)
	return api
end

function Tab:AddColorPicker(o)
	local menu = self.Menu
	local default = o.Default or Color3.fromRGB(255, 80, 80)
	local h, s, v = default:ToHSV()
	local value = default

	local box = create("Frame", {
		Parent = self.Page,
		LayoutOrder = self:_o(),
		Size = UDim2.new(1, 0, 0, 56),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = C.container,
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}, { corner(16), vlist(0) })
	register(self, box, o.Name)

	local head = create("TextButton", {
		Parent = box,
		LayoutOrder = 1,
		Size = UDim2.new(1, 0, 0, 56),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		ClipsDescendants = true,
	})
	interact(head, 16, C.onSurface)
	headline(head, o, 56, 150)
	local swatch = create("Frame", {
		Parent = head,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -16, 0.5, 0),
		Size = UDim2.fromOffset(30, 30),
		BackgroundColor3 = default,
		BorderSizePixel = 0,
	}, { corner(10), stroke(C.outlineVariant, 1) })
	local hexL = text({
		Parent = head,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -54, 0, 0),
		Size = UDim2.fromOffset(80, 56),
		TextXAlignment = Enum.TextXAlignment.Right,
		Font = FONT.Medium,
		TextSize = 12,
		TextColor3 = C.onSurfaceVariant,
	})

	local panel = create("Frame", {
		Parent = box,
		LayoutOrder = 2,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Visible = false,
	}, { padding(16, 16, 4, 16), vlist(14) })

	local sv = create("TextButton", {
		Parent = panel,
		LayoutOrder = 1,
		Size = UDim2.new(1, 0, 0, 140),
		BackgroundColor3 = Color3.fromHSV(h, 1, 1),
		AutoButtonColor = false,
		Text = "",
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}, { corner(12) })
	create("Frame", {
		Parent = sv,
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
	}, {
		corner(12),
		create("UIGradient", {
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0),
				NumberSequenceKeypoint.new(1, 1),
			}),
		}),
	})
	create("Frame", {
		Parent = sv,
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BorderSizePixel = 0,
	}, {
		corner(12),
		create("UIGradient", {
			Rotation = 90,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(1, 0),
			}),
		}),
	})
	local svThumb = create("Frame", {
		Parent = sv,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(18, 18),
		BackgroundColor3 = default,
		BorderSizePixel = 0,
		ZIndex = 3,
	}, { corner(9), stroke(Color3.new(1, 1, 1), 2) })

	local hue = create("TextButton", {
		Parent = panel,
		LayoutOrder = 2,
		Size = UDim2.new(1, 0, 0, 18),
		BackgroundColor3 = Color3.new(1, 1, 1),
		AutoButtonColor = false,
		Text = "",
		BorderSizePixel = 0,
	}, {
		corner(9),
		create("UIGradient", {
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 0, 0)),
				ColorSequenceKeypoint.new(1 / 6, Color3.fromRGB(255, 255, 0)),
				ColorSequenceKeypoint.new(2 / 6, Color3.fromRGB(0, 255, 0)),
				ColorSequenceKeypoint.new(3 / 6, Color3.fromRGB(0, 255, 255)),
				ColorSequenceKeypoint.new(4 / 6, Color3.fromRGB(0, 0, 255)),
				ColorSequenceKeypoint.new(5 / 6, Color3.fromRGB(255, 0, 255)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 0, 0)),
			}),
		}),
	})
	local hueThumb = create("Frame", {
		Parent = hue,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(22, 22),
		BackgroundColor3 = Color3.fromHSV(h, 1, 1),
		BorderSizePixel = 0,
		ZIndex = 3,
	}, { corner(11), stroke(Color3.new(1, 1, 1), 2) })

	local function set(nh, ns, nv, silent)
		h, s, v = nh, ns, nv
		value = Color3.fromHSV(h, s, v)
		sv.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
		svThumb.Position = UDim2.fromScale(s, 1 - v)
		svThumb.BackgroundColor3 = value
		hueThumb.Position = UDim2.fromScale(h, 0.5)
		hueThumb.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
		swatch.BackgroundColor3 = value
		hexL.Text = toHex(value)
		menu.Config[o.Name] = value
		if not silent and o.Callback then
			task.spawn(o.Callback, value)
		end
	end

	dragRegion(menu, sv, self.Scroll, function(input)
		local px = math.clamp((input.Position.X - sv.AbsolutePosition.X) / sv.AbsoluteSize.X, 0, 1)
		local py = math.clamp((input.Position.Y - sv.AbsolutePosition.Y) / sv.AbsoluteSize.Y, 0, 1)
		set(h, px, 1 - py)
	end)
	dragRegion(menu, hue, self.Scroll, function(input)
		local px = math.clamp((input.Position.X - hue.AbsolutePosition.X) / hue.AbsoluteSize.X, 0, 0.9999)
		set(px, s, v)
	end)

	head.MouseButton1Click:Connect(function()
		panel.Visible = not panel.Visible
	end)

	set(h, s, v, true)
	local api = {
		Get = function()
			return value
		end,
		Set = function(c)
			local nh, ns, nv = c:ToHSV()
			set(nh, ns, nv)
		end,
		Export = function()
			return toHex(value)
		end,
		Import = function(x)
			local c = fromHex(x)
			if c then
				local nh, ns, nv = c:ToHSV()
				set(nh, ns, nv)
			end
		end,
		Reset = function()
			local nh, ns, nv = default:ToHSV()
			set(nh, ns, nv)
		end,
	}
	bind(menu, o, api)
	return api
end

function Tab:AddTextField(o)
	local menu = self.Menu
	local default = o.Default or ""
	local r = row(self, 72, false, o.Name)

	local field = create("Frame", {
		Parent = r,
		Position = UDim2.fromOffset(16, 8),
		Size = UDim2.new(1, -32, 0, 56),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	}, { corner(12) })
	local fstroke = stroke(C.outline, 1)
	fstroke.Parent = field

	local box = create("TextBox", {
		Parent = field,
		Position = UDim2.fromOffset(16, 0),
		Size = UDim2.new(1, -32, 1, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Text = default,
		PlaceholderText = "",
		TextColor3 = C.onSurface,
		Font = FONT.Medium,
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		ClipsDescendants = true,
	})
	local label = text({
		Parent = field,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 14, 0.5, 0),
		Size = UDim2.fromOffset(0, 18),
		AutomaticSize = Enum.AutomaticSize.X,
		Text = o.Name,
		TextSize = 14,
		TextColor3 = C.onSurfaceVariant,
		ZIndex = 3,
	}, { padding(4, 4, 0, 0) })
	label.BackgroundColor3 = C.container

	local floating = false
	local function float(on)
		if on == floating then
			return
		end
		floating = on
		label.TextSize = on and 12 or 14
		label.BackgroundTransparency = on and 0 or 1
		tween(label, { Position = on and UDim2.new(0, 10, 0, 0) or UDim2.new(0, 14, 0.5, 0) }, 0.15)
	end

	local function refresh()
		local focused = box:IsFocused()
		float(focused or box.Text ~= "")
		tween(fstroke, { Color = focused and C.primary or C.outline, Thickness = focused and 2 or 1 }, 0.12)
		tween(label, { TextColor3 = focused and C.primary or C.onSurfaceVariant }, 0.12)
	end

	box.Focused:Connect(refresh)
	box.FocusLost:Connect(function()
		refresh()
		menu.Config[o.Name] = box.Text
		if o.Callback then
			task.spawn(o.Callback, box.Text)
		end
	end)
	box:GetPropertyChangedSignal("Text"):Connect(function()
		float(box:IsFocused() or box.Text ~= "")
	end)
	refresh()
	menu.Config[o.Name] = box.Text

	local api = {
		Get = function()
			return box.Text
		end,
		Set = function(x)
			box.Text = tostring(x)
			menu.Config[o.Name] = box.Text
			refresh()
		end,
		Export = function()
			return box.Text
		end,
		Import = function(x)
			box.Text = tostring(x)
			menu.Config[o.Name] = box.Text
			refresh()
		end,
		Reset = function()
			box.Text = default
			menu.Config[o.Name] = default
			refresh()
		end,
	}
	bind(menu, o, api)
	return api
end

function Tab:AddKeybind(o)
	local menu = self.Menu
	local default = o.Default or Enum.KeyCode.K
	local key = default
	local listening = false
	local r = row(self, 56, true, o.Name)
	headline(r, o, 56, 150)

	local chip = create("Frame", {
		Parent = r,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -16, 0.5, 0),
		Size = UDim2.fromOffset(72, 32),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = C.containerHighest,
		BorderSizePixel = 0,
	}, {
		corner(16),
		hlist(0, Enum.VerticalAlignment.Center, Enum.HorizontalAlignment.Center),
		padding(14, 14, 0, 0),
	})
	local chipText = text({
		Parent = chip,
		Size = UDim2.fromOffset(0, 32),
		AutomaticSize = Enum.AutomaticSize.X,
		Font = FONT.Bold,
		TextSize = 13,
		TextColor3 = C.primary,
		TextXAlignment = Enum.TextXAlignment.Center,
	})

	local function refresh()
		chipText.Text = listening and "Press a key..." or key.Name
		tween(chip, { BackgroundColor3 = listening and C.primaryContainer or C.containerHighest }, 0.15)
		chipText.TextColor3 = listening and C.onPrimaryContainer or C.primary
	end
	menu.Config[o.Name] = key.Name
	refresh()

	local function assign(k, silent)
		key = k
		menu.Config[o.Name] = key.Name
		refresh()
		if not silent and o.Callback then
			task.spawn(o.Callback, key)
		end
	end

	r.MouseButton1Click:Connect(function()
		listening = true
		menu._ignoreUntil = math.huge
		refresh()
	end)
	menu:_connect(UserInputService.InputBegan, function(input)
		if listening and input.UserInputType == Enum.UserInputType.Keyboard then
			listening = false
			menu._ignoreUntil = os.clock() + 0.2
			if input.KeyCode ~= Enum.KeyCode.Escape then
				assign(input.KeyCode)
			else
				refresh()
			end
		end
	end)

	local api = {
		Get = function()
			return key
		end,
		Export = function()
			return key.Name
		end,
		Import = function(name)
			local ok, k = pcall(function()
				return Enum.KeyCode[name]
			end)
			if ok and k then
				assign(k)
			end
		end,
		Reset = function()
			assign(default)
		end,
	}
	bind(menu, o, api)
	return api
end

function Tab:AddButton(o)
	local style = o.Style or "filled"
	local bg, fg, bgT = C.primary, C.onPrimary, 0
	if style == "tonal" then
		bg, fg = C.secondaryContainer, C.onSecondaryContainer
	elseif style == "outlined" then
		bg, fg, bgT = C.primary, C.primary, 1
	end

	local b = create("TextButton", {
		Parent = self.Page,
		LayoutOrder = self:_o(),
		Size = UDim2.new(1, 0, 0, 48),
		BackgroundColor3 = bg,
		BackgroundTransparency = bgT,
		AutoButtonColor = false,
		Text = "",
		ClipsDescendants = true,
		BorderSizePixel = 0,
	}, { corner(24) })
	if style == "outlined" then
		stroke(C.outline, 1).Parent = b
	end
	interact(b, 24, fg)
	register(self, b, o.Name)

	local holder = create("Frame", {
		Parent = b,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(0, 24),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
	}, { hlist(8, Enum.VerticalAlignment.Center, Enum.HorizontalAlignment.Center) })
	if o.Icon then
		local ic = Icons.make(o.Icon, holder, 20, fg)
		ic.Root.LayoutOrder = 1
	end
	text({
		Parent = holder,
		LayoutOrder = 2,
		Size = UDim2.fromOffset(0, 24),
		AutomaticSize = Enum.AutomaticSize.X,
		Text = o.Name,
		Font = FONT.Medium,
		TextSize = 15,
		TextColor3 = fg,
	})

	b.MouseButton1Click:Connect(function()
		if o.Callback then
			task.spawn(o.Callback)
		end
	end)
	return b
end

function Tab:AddCombo(o)
	local menu = self.Menu
	local on = false
	local r = row(self, 64, true, o.Name)
	o.Description = table.concat(o.Members, ", ")
	headline(r, o, 64, 100)

	local chip = create("Frame", {
		Parent = r,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -16, 0.5, 0),
		Size = UDim2.fromOffset(64, 32),
		BackgroundColor3 = C.containerHighest,
		BorderSizePixel = 0,
	}, { corner(16) })
	local chipText = text({
		Parent = chip,
		Size = UDim2.fromScale(1, 1),
		Text = "OFF",
		Font = FONT.Bold,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextColor3 = C.onSurfaceVariant,
	})

	local function refresh()
		local all = #o.Members > 0
		for _, n in ipairs(o.Members) do
			local s = menu.Switches[n]
			if not s or not s.Get() then
				all = false
				break
			end
		end
		on = all
		tween(chip, { BackgroundColor3 = on and C.primary or C.containerHighest }, 0.2)
		chipText.Text = on and "ON" or "OFF"
		chipText.TextColor3 = on and C.onPrimary or C.onSurfaceVariant
	end
	table.insert(menu._listeners, refresh)
	refresh()

	r.MouseButton1Click:Connect(function()
		local target = not on
		for _, n in ipairs(o.Members) do
			local s = menu.Switches[n]
			if s then
				s.Set(target)
			end
		end
		refresh()
		menu:Notify(o.Name .. ": " .. (target and "ON" or "OFF"))
		if o.Callback then
			task.spawn(o.Callback, target)
		end
	end)
end

function Tab:AddProfile()
	local card = create("Frame", {
		Parent = self.Page,
		LayoutOrder = self:_o(),
		Size = UDim2.new(1, 0, 0, 100),
		BackgroundColor3 = C.primaryContainer,
		BorderSizePixel = 0,
	}, { corner(24) })
	register(self, card, "")
	local av = create("ImageLabel", {
		Parent = card,
		Position = UDim2.fromOffset(18, 18),
		Size = UDim2.fromOffset(64, 64),
		BackgroundColor3 = C.containerHighest,
		BorderSizePixel = 0,
		Image = "",
	}, { corner(32) })
	task.spawn(function()
		local ok, img = pcall(function()
			return Players:GetUserThumbnailAsync(LP.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
		end)
		if ok and av.Parent then
			av.Image = img
		end
	end)
	text({
		Parent = card,
		Position = UDim2.fromOffset(98, 16),
		Size = UDim2.new(1, -114, 0, 26),
		Text = LP.DisplayName,
		Font = FONT.Bold,
		TextSize = 18,
		TextColor3 = C.onPrimaryContainer,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	text({
		Parent = card,
		Position = UDim2.fromOffset(98, 42),
		Size = UDim2.new(1, -114, 0, 18),
		Text = "@" .. LP.Name,
		TextSize = 13,
		TextColor3 = C.onPrimaryContainer,
		TextTransparency = 0.25,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	local chip = create("Frame", {
		Parent = card,
		Position = UDim2.fromOffset(98, 66),
		Size = UDim2.fromOffset(0, 22),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = C.primary,
		BorderSizePixel = 0,
	}, { corner(11), padding(10, 10, 0, 0), hlist(0) })
	text({
		Parent = chip,
		Size = UDim2.fromOffset(0, 22),
		AutomaticSize = Enum.AutomaticSize.X,
		Text = LP.AccountAge .. " days on Roblox",
		Font = FONT.Medium,
		TextSize = 12,
		TextColor3 = C.onPrimary,
	})
end

function Tab:AddStatTiles(defs)
	local menu = self.Menu
	local n = #defs
	local wrap = create("Frame", {
		Parent = self.Page,
		LayoutOrder = self:_o(),
		Size = UDim2.new(1, 0, 0, 92),
		BackgroundTransparency = 1,
	}, { hlist(8, Enum.VerticalAlignment.Top) })
	register(self, wrap, "")
	local off = -math.ceil(8 * (n - 1) / n)
	for i, d in ipairs(defs) do
		local tile = create("Frame", {
			Parent = wrap,
			LayoutOrder = i,
			Size = UDim2.new(1 / n, off, 1, 0),
			BackgroundColor3 = C.container,
			BorderSizePixel = 0,
		}, { corner(20) })
		local ic = Icons.make(d.Icon, tile, 20, C.onSurfaceVariant)
		ic.Root.Position = UDim2.fromOffset(14, 12)
		text({
			Parent = tile,
			Position = UDim2.fromOffset(40, 12),
			Size = UDim2.new(1, -48, 0, 20),
			Text = d.Name,
			TextSize = 12,
			Font = FONT.Medium,
			TextColor3 = C.onSurfaceVariant,
		})
		local valL = text({
			Parent = tile,
			Position = UDim2.fromOffset(14, 44),
			Size = UDim2.new(1, -28, 0, 32),
			Text = "-",
			Font = FONT.Bold,
			TextSize = 24,
		})
		table.insert(menu._ticks, function(st)
			if not menu.Visible or menu.Collapsed then
				return
			end
			local txt, col = d.Value(st)
			valL.Text = txt
			valL.TextColor3 = col or C.onSurface
		end)
	end
end

function Tab:AddGraph(o)
	local menu = self.Menu
	local n = o.Samples or 24
	local card = row(self, 132, false, o.Name)
	headline(card, { Name = o.Name, Icon = o.Icon }, 40, 120)
	local valL = text({
		Parent = card,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -16, 0, 0),
		Size = UDim2.fromOffset(110, 40),
		TextXAlignment = Enum.TextXAlignment.Right,
		Font = FONT.Bold,
		TextSize = 16,
		TextColor3 = C.primary,
	})
	local area = create("Frame", {
		Parent = card,
		Position = UDim2.fromOffset(16, 48),
		Size = UDim2.new(1, -32, 0, 70),
		BackgroundTransparency = 1,
	}, {
		create("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Bottom,
			Padding = UDim.new(0, 2),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	local bars, hist = {}, {}
	for i = 1, n do
		hist[i] = 0
		bars[i] = create("Frame", {
			Parent = area,
			LayoutOrder = i,
			Size = UDim2.new(1 / n, -2, 0.04, 0),
			BackgroundColor3 = C.primary,
			BackgroundTransparency = (i == n) and 0 or 0.5,
			BorderSizePixel = 0,
		}, { corner(2) })
	end
	table.insert(menu._ticks, function(st)
		if not menu.Visible or menu.Collapsed then
			return
		end
		local val = o.Value(st)
		table.remove(hist, 1)
		table.insert(hist, val)
		for i = 1, n do
			tween(bars[i], { Size = UDim2.new(1 / n, -2, math.clamp(hist[i] / o.Max, 0.04, 1), 0) }, 0.3)
		end
		valL.Text = o.Format and o.Format(val) or tostring(val)
	end)
end

function Tab:AddInfo(o)
	local card = create("Frame", {
		Parent = self.Page,
		LayoutOrder = self:_o(),
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = C.containerHighest,
		BorderSizePixel = 0,
	}, { corner(20), padding(16, 16, 14, 14), vlist(6) })
	register(self, card, "")
	text({
		Parent = card,
		LayoutOrder = 1,
		Size = UDim2.new(1, 0, 0, 20),
		Text = o.Title,
		Font = FONT.Bold,
		TextSize = 14,
	})
	text({
		Parent = card,
		LayoutOrder = 2,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Text = o.Text,
		TextSize = 13,
		TextColor3 = C.onSurfaceVariant,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
	})
end

local function fmtTime(sec)
	sec = math.floor(sec)
	return string.format("%02d:%02d", math.floor(sec / 60) % 100, sec % 60)
end

local Runtime = {
	Authorized = isOwnDevelopmentPlace(),
	Menu = nil,
	Character = nil,
	Original = nil,
	SpeedEnabled = false,
	SpeedValue = 32,
	JumpEnabled = false,
	JumpPower = 50,
	FlyEnabled = false,
	FlySpeed = 55,
	FlyUp = false,
	FlyDown = false,
	NoclipEnabled = false,
	NoclipParts = {},
	InfiniteJump = false,
	WallhopEnabled = false,
	WallhopPower = 42,
	WallhopRange = 3.2,
	WallhopCooldown = 0.22,
	LastWallhop = 0,
	SpinEnabled = false,
	SpinMode = "Spin",
	SpinSpeed = 360,
	ClearFog = false,
	FogDensity = 0.3,
	Connections = {},
}

local LightingDefaults = {
	Brightness = Lighting.Brightness,
	FogStart = Lighting.FogStart,
	FogEnd = Lighting.FogEnd,
	ClockTime = Lighting.ClockTime,
	Ambient = Lighting.Ambient,
	OutdoorAmbient = Lighting.OutdoorAmbient,
}

local function getCharacterParts()
	local character = LP.Character
	if not character then
		return nil, nil, nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if humanoid and Runtime.Character ~= character then
		Runtime.Character = character
		Runtime.Original = {
			WalkSpeed = humanoid.WalkSpeed,
			JumpPower = humanoid.JumpPower,
			JumpHeight = humanoid.JumpHeight,
			UseJumpPower = humanoid.UseJumpPower,
			AutoRotate = humanoid.AutoRotate,
		}
		Runtime.NoclipParts = {}
	end
	return character, humanoid, root
end

local function notifyRuntime(message, kind)
	if Runtime.Menu then
		Runtime.Menu:Notify(message, kind or "warning")
	end
end

local function requireDevelopmentAccess()
	if Runtime.Authorized then
		return true
	end
	notifyRuntime("Dev controls are locked: use Studio, your own user-owned place, or allow-list its PlaceId.", "warning")
	return false
end

local function updateAutoRotate()
	local _, humanoid = getCharacterParts()
	if not humanoid or not Runtime.Original then
		return
	end
	if Runtime.FlyEnabled or Runtime.SpinEnabled then
		humanoid.AutoRotate = false
	else
		humanoid.AutoRotate = Runtime.Original.AutoRotate
	end
end

local function setSpeedEnabled(enabled)
	Runtime.SpeedEnabled = enabled
	local _, humanoid = getCharacterParts()
	if humanoid and Runtime.Original then
		if enabled then
			humanoid.WalkSpeed = Runtime.SpeedValue
		else
			humanoid.WalkSpeed = Runtime.Original.WalkSpeed
		end
	end
end

local function setSpeedValue(value)
	Runtime.SpeedValue = value
	local _, humanoid = getCharacterParts()
	if Runtime.SpeedEnabled and humanoid then
		humanoid.WalkSpeed = value
	end
end

local function setJumpEnabled(enabled)
	Runtime.JumpEnabled = enabled
	local _, humanoid = getCharacterParts()
	if not humanoid or not Runtime.Original then
		return
	end
	if enabled then
		humanoid.UseJumpPower = true
		humanoid.JumpPower = Runtime.JumpPower
	else
		humanoid.UseJumpPower = Runtime.Original.UseJumpPower
		humanoid.JumpPower = Runtime.Original.JumpPower
		humanoid.JumpHeight = Runtime.Original.JumpHeight
	end
end

local function setJumpPower(value)
	Runtime.JumpPower = value
	local _, humanoid = getCharacterParts()
	if Runtime.JumpEnabled and humanoid then
		humanoid.UseJumpPower = true
		humanoid.JumpPower = value
	end
end

local function restoreNoclipParts()
	for part, originalCanCollide in pairs(Runtime.NoclipParts) do
		if part and part.Parent then
			pcall(function()
				part.CanCollide = originalCanCollide
			end)
		end
	end
	Runtime.NoclipParts = {}
end

local function setNoclipEnabled(enabled)
	Runtime.NoclipEnabled = enabled
	if not enabled then
		restoreNoclipParts()
	end
end

local function setFlyEnabled(enabled)
	Runtime.FlyEnabled = enabled
	Runtime.FlyUp = false
	Runtime.FlyDown = false
	if enabled then
		ContextActionService:BindAction("PlotonDLC_FlyUp", function(_, state)
			Runtime.FlyUp = state == Enum.UserInputState.Begin or state == Enum.UserInputState.Change
			return Enum.ContextActionResult.Sink
		end, true, Enum.KeyCode.Space)
		ContextActionService:SetTitle("PlotonDLC_FlyUp", "UP")
		ContextActionService:SetPosition("PlotonDLC_FlyUp", UDim2.new(1, -86, 1, -190))
		ContextActionService:BindAction("PlotonDLC_FlyDown", function(_, state)
			Runtime.FlyDown = state == Enum.UserInputState.Begin or state == Enum.UserInputState.Change
			return Enum.ContextActionResult.Sink
		end, true, Enum.KeyCode.LeftControl)
		ContextActionService:SetTitle("PlotonDLC_FlyDown", "DOWN")
		ContextActionService:SetPosition("PlotonDLC_FlyDown", UDim2.new(1, -86, 1, -115))
	else
		ContextActionService:UnbindAction("PlotonDLC_FlyUp")
		ContextActionService:UnbindAction("PlotonDLC_FlyDown")
		local _, _, root = getCharacterParts()
		if root then
			root.AssemblyLinearVelocity = Vector3.new(0, math.min(root.AssemblyLinearVelocity.Y, 0), 0)
		end
	end
	updateAutoRotate()
end

local function tryWallhop()
	if not Runtime.Authorized or not Runtime.WallhopEnabled then
		return
	end
	local character, humanoid, root = getCharacterParts()
	if not character or not humanoid or not root or humanoid.Health <= 0 then
		return
	end
	local now = os.clock()
	if now - Runtime.LastWallhop < Runtime.WallhopCooldown then
		return
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	params.IgnoreWater = true
	local right = root.CFrame.RightVector
	local directions = { root.CFrame.LookVector, -root.CFrame.LookVector, right, -right }
	local hit = nil
	for _, direction in ipairs(directions) do
		local result = workspace:Raycast(root.Position, direction * Runtime.WallhopRange, params)
		if result and math.abs(result.Normal.Y) < 0.25 then
			hit = result
			break
		end
	end
	if not hit then
		return
	end
	Runtime.LastWallhop = now
	local away = Vector3.new(hit.Normal.X, 0, hit.Normal.Z)
	if away.Magnitude < 0.01 then
		return
	end
	away = away.Unit
	local current = root.AssemblyLinearVelocity
	root.AssemblyLinearVelocity = Vector3.new(
		current.X * 0.45 + away.X * Runtime.WallhopPower,
		math.max(current.Y, Runtime.WallhopPower),
		current.Z * 0.45 + away.Z * Runtime.WallhopPower
	)
	humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
end

local function setSpinEnabled(enabled)
	Runtime.SpinEnabled = enabled
	updateAutoRotate()
end

local function applyFog()
	if Runtime.ClearFog then
		Lighting.FogStart = 0
		Lighting.FogEnd = 100000
	else
		local density = math.clamp(Runtime.FogDensity, 0, 1)
		Lighting.FogStart = LightingDefaults.FogStart
		Lighting.FogEnd = LightingDefaults.FogEnd + (100 - LightingDefaults.FogEnd) * density
	end
end

table.insert(Runtime.Connections, LP.CharacterAdded:Connect(function(character)
	task.spawn(function()
		character:WaitForChild("Humanoid", 10)
		character:WaitForChild("HumanoidRootPart", 10)
		local _, humanoid = getCharacterParts()
		if not humanoid then
			return
		end
		if Runtime.SpeedEnabled then
			humanoid.WalkSpeed = Runtime.SpeedValue
		end
		if Runtime.JumpEnabled then
			humanoid.UseJumpPower = true
			humanoid.JumpPower = Runtime.JumpPower
		end
		updateAutoRotate()
	end)
end))

table.insert(Runtime.Connections, UserInputService.JumpRequest:Connect(function()
	if Runtime.Authorized and Runtime.InfiniteJump then
		local _, humanoid = getCharacterParts()
		if humanoid and humanoid.Health > 0 then
			humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
		end
	end
end))

table.insert(Runtime.Connections, UserInputService.JumpRequest:Connect(function()
	tryWallhop()
end))

table.insert(Runtime.Connections, RunService.Stepped:Connect(function()
	if not Runtime.Authorized or not Runtime.NoclipEnabled then
		return
	end
	local character = LP.Character
	if not character then
		return
	end
	for _, item in ipairs(character:GetDescendants()) do
		if item:IsA("BasePart") then
			if Runtime.NoclipParts[item] == nil then
				Runtime.NoclipParts[item] = item.CanCollide
			end
			item.CanCollide = false
		end
	end
end))

table.insert(Runtime.Connections, RunService.RenderStepped:Connect(function(dt)
	if not Runtime.Authorized then
		return
	end
	local _, humanoid, root = getCharacterParts()
	if not humanoid or not root or humanoid.Health <= 0 then
		return
	end
	if Runtime.SpeedEnabled and humanoid.WalkSpeed ~= Runtime.SpeedValue then
		humanoid.WalkSpeed = Runtime.SpeedValue
	end
	if Runtime.JumpEnabled then
		humanoid.UseJumpPower = true
		if humanoid.JumpPower ~= Runtime.JumpPower then
			humanoid.JumpPower = Runtime.JumpPower
		end
	end
	if Runtime.FlyEnabled then
		humanoid.AutoRotate = false
		local move = humanoid.MoveDirection
		local vertical = (Runtime.FlyUp and 1 or 0) - (Runtime.FlyDown and 1 or 0)
		root.AssemblyLinearVelocity = Vector3.new(
			move.X * Runtime.FlySpeed,
			vertical * Runtime.FlySpeed,
			move.Z * Runtime.FlySpeed
		)
	end
	if Runtime.SpinEnabled then
		humanoid.AutoRotate = false
		local _, yaw, _ = root.CFrame:ToOrientation()
		if Runtime.SpinMode == "Spin" then
			yaw += math.rad(Runtime.SpinSpeed) * dt
		elseif Runtime.SpinMode == "Jitter" then
			yaw = (math.floor(os.clock() * math.max(1, Runtime.SpinSpeed / 90)) % 2 == 0) and 0 or math.pi
		else
			yaw = math.rad(Runtime.SpinSpeed % 360)
		end
		root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, yaw, 0)
	end
end))

Runtime.Cleanup = function()
	setFlyEnabled(false)
	setNoclipEnabled(false)
	setSpeedEnabled(false)
	setJumpEnabled(false)
	setSpinEnabled(false)
	for _, connection in ipairs(Runtime.Connections) do
		pcall(function() connection:Disconnect() end)
	end
	Runtime.Connections = {}
	ContextActionService:UnbindAction("PlotonDLC_FlyUp")
	ContextActionService:UnbindAction("PlotonDLC_FlyDown")
	Lighting.Brightness = LightingDefaults.Brightness
	Lighting.FogStart = LightingDefaults.FogStart
	Lighting.FogEnd = LightingDefaults.FogEnd
	Lighting.ClockTime = LightingDefaults.ClockTime
	Lighting.Ambient = LightingDefaults.Ambient
	Lighting.OutdoorAmbient = LightingDefaults.OutdoorAmbient
end
SharedEnvironment.__PlotonDLC_RUNTIME_CLEANUP = Runtime.Cleanup

local function createCrosshair(gui)
	local root = create("Frame", {
		Parent = gui,
		Name = "PlotCrosshair",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(48, 48),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 8,
	})
	local parts = {}
	for i = 1, 4 do
		parts[i] = create("Frame", {
			Parent = root,
			BackgroundColor3 = Color3.fromRGB(130, 255, 170),
			BorderSizePixel = 0,
			ZIndex = 9,
		}, { corner(2) })
	end
	local function setSize(value)
		local length = math.max(3, math.floor(value))
		local gap = math.max(3, math.floor(value * 0.3))
		root.Size = UDim2.fromOffset(length * 2 + gap * 2 + 4, length * 2 + gap * 2 + 4)
		parts[1].Position = UDim2.new(0.5, -1, 0.5, -gap - length)
		parts[1].Size = UDim2.fromOffset(2, length)
		parts[2].Position = UDim2.new(0.5, -1, 0.5, gap)
		parts[2].Size = UDim2.fromOffset(2, length)
		parts[3].Position = UDim2.new(0.5, -gap - length, 0.5, -1)
		parts[3].Size = UDim2.fromOffset(length, 2)
		parts[4].Position = UDim2.new(0.5, gap, 0.5, -1)
		parts[4].Size = UDim2.fromOffset(length, 2)
	end
	local function setColor(color)
		for _, part in ipairs(parts) do
			part.BackgroundColor3 = color
		end
	end
	setSize(12)
	return root, setSize, setColor
end

local function populate(m)
	Runtime.Menu = m
	local crosshair, setCrosshairSize, setCrosshairColor = createCrosshair(m.Gui)
	local crosshairEnabled = true
	m._onVisibilityChanged = function(menuVisible)
		crosshair.Visible = crosshairEnabled and not menuVisible
	end

	local overview = m:AddTab("Overview", "dashboard")
	overview:AddProfile()
	overview:AddStatTiles({
		{ Name = "FPS", Icon = "bolt", Value = function(s)
			return tostring(s.FPS), fpsColor(s.FPS)
		end },
		{ Name = "Ping", Icon = "signal", Value = function(s)
			return s.Ping .. " ms", pingColor(s.Ping)
		end },
		{ Name = "Memory", Icon = "memory", Value = function(s)
			return s.Memory .. " MB", C.onSurface
		end },
	})
	overview:AddStatTiles({
		{ Name = "Players", Icon = "person", Value = function(s)
			return tostring(s.Players), C.onSurface
		end },
		{ Name = "Session", Icon = "clock", Value = function(s)
			return fmtTime(s.Session), C.onSurface
		end },
		{ Name = "Local time", Icon = "clock", Value = function()
			return os.date("%H:%M"), C.onSurface
		end },
	})
	overview:AddGraph({
		Name = "FPS history", Icon = "bolt", Max = 120,
		Value = function(s) return s.FPS end,
		Format = function(v) return v .. " FPS" end,
	})
	overview:AddGraph({
		Name = "Ping history", Icon = "signal", Max = 300,
		Value = function(s) return s.Ping end,
		Format = function(v) return v .. " ms" end,
	})
	overview:AddInfo({
		Title = "Developer build",
		Text = Runtime.Authorized
			and "PlotonDLC is running in a development-authorized place. Movement controls are local test tools; server gameplay rules remain authoritative."
			or "Movement test controls are locked here. Run in Studio, use a place owned by your account, or add your own PlaceId to ALLOWED_PLACE_IDS at the top of the script.",
	})

	local visuals = m:AddTab("Visuals", "eye")
	local cross = visuals:AddGroup("Crosshair", true, "crosshair")
	cross:AddSwitch({ Name = "Show Crosshair", Icon = "eye", Default = true, Callback = function(v)
		crosshairEnabled = v
		crosshair.Visible = crosshairEnabled and not m.Visible
	end })
	cross:AddSlider({ Name = "Crosshair Size", Icon = "tune", Min = 4, Max = 40, Step = 1, Default = 12, Suffix = " px", Callback = function(v)
		setCrosshairSize(v)
	end })
	cross:AddColorPicker({ Name = "Crosshair Color", Icon = "palette", Default = Color3.fromRGB(130, 255, 170), Callback = function(v)
		setCrosshairColor(v)
	end })

	local camera = visuals:AddGroup("Camera", true, "camera")
	local cameraNow = workspace.CurrentCamera
	local defaultFov = cameraNow and cameraNow.FieldOfView or 70
	camera:AddSlider({ Name = "Field Of View", Icon = "camera", Min = 50, Max = 120, Step = 1, Default = defaultFov, Suffix = "°", Callback = function(v)
		local currentCamera = workspace.CurrentCamera
		if currentCamera then
			currentCamera.FieldOfView = v
		end
	end })

	local environment = visuals:AddGroup("Environment", true, "sun")
	environment:AddSwitch({ Name = "Bright Mode", Description = "Brighten the local scene", Icon = "sun", Default = false, Callback = function(v)
		Lighting.Brightness = v and 3 or LightingDefaults.Brightness
	end })
	environment:AddSwitch({ Name = "Clear Fog", Description = "Remove local distance fog", Icon = "cloud", Default = false, Callback = function(v)
		Runtime.ClearFog = v
		if v then
			Lighting.FogStart = 0
			Lighting.FogEnd = 100000
		else
			applyFog()
		end
	end })
	environment:AddSlider({ Name = "Fog Density", Icon = "cloud", Min = 0, Max = 1, Step = 0.05, Default = 0.3, Callback = function(v)
		Runtime.FogDensity = v
		applyFog()
	end })
	environment:AddDropdown({ Name = "Time Of Day", Icon = "clock", Options = { "Auto", "Day", "Dusk", "Night" }, Default = "Auto", Callback = function(v)
		local times = { Auto = LightingDefaults.ClockTime, Day = 14, Dusk = 18, Night = 0 }
		Lighting.ClockTime = times[v] or LightingDefaults.ClockTime
	end })
	environment:AddColorPicker({ Name = "Ambient Tint", Icon = "palette", Default = LightingDefaults.Ambient, Callback = function(v)
		Lighting.Ambient = v
		Lighting.OutdoorAmbient = v
	end })

	local movement = m:AddTab("Movement", "chevrons")
	local character = movement:AddGroup("Character", true, "person")
	character:AddSwitch({ Name = "Speedhack", Description = "Local walk-speed test for your own place", Icon = "chevrons", Default = false, Callback = function(v)
		if v and not requireDevelopmentAccess() then
			task.defer(function() if m.Switches["Speedhack"] and m.Switches["Speedhack"]:Get() then m.Switches["Speedhack"]:Set(false) end end)
			return
		end
		setSpeedEnabled(v)
	end })
	character:AddSlider({ Name = "Speed Value", Icon = "tune", Min = 16, Max = 100, Step = 1, Default = 32, Suffix = " studs/s", Callback = function(v)
		setSpeedValue(v)
	end })
	character:AddSwitch({ Name = "Custom Jump Power", Description = "Apply the jump-power value below", Icon = "arrowup", Default = false, Callback = function(v)
		if v and not requireDevelopmentAccess() then
			task.defer(function() if m.Switches["Custom Jump Power"] and m.Switches["Custom Jump Power"]:Get() then m.Switches["Custom Jump Power"]:Set(false) end end)
			return
		end
		setJumpEnabled(v)
	end })
	character:AddSlider({ Name = "Jump Power", Icon = "arrowup", Min = 25, Max = 150, Step = 1, Default = 50, Callback = function(v)
		setJumpPower(v)
	end })
	character:AddSwitch({ Name = "Infinite Jump", Description = "Repeat jump while the jump input is pressed", Icon = "chevrons", Default = false, Callback = function(v)
		if v and not requireDevelopmentAccess() then
			task.defer(function() if m.Switches["Infinite Jump"] and m.Switches["Infinite Jump"]:Get() then m.Switches["Infinite Jump"]:Set(false) end end)
			return
		end
		Runtime.InfiniteJump = v
	end })
	character:AddSwitch({ Name = "Wallhop", Description = "Wall-adjacent jump mechanic for your own test place", Icon = "arrow-up-right", Default = false, Callback = function(v)
		if v and not requireDevelopmentAccess() then
			task.defer(function() if m.Switches["Wallhop"] and m.Switches["Wallhop"]:Get() then m.Switches["Wallhop"]:Set(false) end end)
			return
		end
		Runtime.WallhopEnabled = v
	end })
	character:AddSlider({ Name = "Wallhop Power", Icon = "tune", Min = 20, Max = 85, Step = 1, Default = 42, Suffix = " power", Callback = function(v) Runtime.WallhopPower = v end })
	character:AddSlider({ Name = "Wall Detection", Icon = "scan", Min = 2, Max = 6, Step = 0.2, Default = 3.2, Suffix = " studs", Callback = function(v) Runtime.WallhopRange = v end })
	character:AddButton({ Name = "Restore Movement", Style = "tonal", Icon = "arrowleft", Callback = function()
		for _, name in ipairs({ "Speedhack", "Custom Jump Power", "Infinite Jump", "Wallhop", "Fly", "Noclip", "AntiAim Spin" }) do
			local control = m.Switches[name]
			if control then control:Set(false) end
		end
		local speed = m.Controls["Speed Value"]
		local jump = m.Controls["Jump Power"]
		local fly = m.Controls["Fly Speed"]
		local spinValue = m.Controls["AntiAim Value"]
		if speed then speed.Set(32) end
		if jump then jump.Set(50) end
		if fly then fly.Set(55) end
		if spinValue then spinValue.Set(360) end
		m:Notify("Movement settings restored.", "success")
	end })

	local mobility = movement:AddGroup("Flight & Collision", true, "distance")
	mobility:AddSwitch({ Name = "Fly", Description = "Use the joystick to move; UP/DOWN touch buttons control height", Icon = "arrowup", Default = false, Callback = function(v)
		if v and not requireDevelopmentAccess() then
			task.defer(function() if m.Switches["Fly"] and m.Switches["Fly"]:Get() then m.Switches["Fly"]:Set(false) end end)
			return
		end
		setFlyEnabled(v)
	end })
	mobility:AddSlider({ Name = "Fly Speed", Icon = "tune", Min = 10, Max = 120, Step = 1, Default = 55, Suffix = " studs/s", Callback = function(v)
		Runtime.FlySpeed = v
	end })
	mobility:AddSwitch({ Name = "Noclip", Description = "Disable character-part collisions locally", Icon = "eye", Default = false, Callback = function(v)
		if v and not requireDevelopmentAccess() then
			task.defer(function() if m.Switches["Noclip"] and m.Switches["Noclip"]:Get() then m.Switches["Noclip"]:Set(false) end end)
			return
		end
		setNoclipEnabled(v)
	end })

	local spin = movement:AddGroup("Rotation Test", true, "chevrons")
	spin:AddSwitch({ Name = "AntiAim Spin", Description = "Local visual rotation test only; no hitbox or server spoofing", Icon = "chevrons", Default = false, Callback = function(v)
		if v and not requireDevelopmentAccess() then
			task.defer(function() if m.Switches["AntiAim Spin"] and m.Switches["AntiAim Spin"]:Get() then m.Switches["AntiAim Spin"]:Set(false) end end)
			return
		end
		setSpinEnabled(v)
	end })
	spin:AddDropdown({ Name = "Spin Mode", Icon = "tune", Options = { "Spin", "Jitter", "Static" }, Default = "Spin", Callback = function(v)
		Runtime.SpinMode = v
	end })
	spin:AddSlider({ Name = "AntiAim Value", Icon = "tune", Min = 30, Max = 1440, Step = 30, Default = 360, Suffix = " °/s", Callback = function(v)
		Runtime.SpinSpeed = v
	end })

	local protection = movement:AddGroup("Protection", false, "warning")
	protection:AddInfo({ Title = "God Mode unavailable in Delta-only mode", Text = "True God Mode is controlled by the experience server. A LocalScript cannot reliably prevent server-authoritative damage or health changes, so no fake toggle is provided." })

	local presets = m:AddTab("Presets", "bolt")
	local combos = presets:AddGroup("Combos", true, "bolt")
	combos:AddCombo({ Name = "Visual Combo", Icon = "eye", Members = { "Show Crosshair" } })
	combos:AddCombo({ Name = "Movement Combo", Icon = "chevrons", Members = { "Speedhack", "Infinite Jump" } })
	local slots = presets:AddGroup("Slots", true, "save")
	local slot = slots:AddSegmented({ Name = "Slot", Icon = "save", Options = { "1", "2", "3" }, Default = "1", Persist = false })
	slots:AddButton({ Name = "Save To Slot", Style = "filled", Icon = "save", Callback = function()
		m.Slots[slot.Get()] = m:ExportConfig()
		m:Notify("Saved to slot " .. slot.Get(), "success")
	end })
	slots:AddButton({ Name = "Load From Slot", Style = "tonal", Icon = "download", Callback = function()
		local data = m.Slots[slot.Get()]
		if data then
			m:ImportConfig(data)
			m:Notify("Loaded slot " .. slot.Get(), "success")
		else
			m:Notify("Slot " .. slot.Get() .. " is empty", "warning")
		end
	end })
	local config = presets:AddGroup("Config", false, "copy")
	local json = config:AddTextField({ Name = "Config JSON", Persist = false })
	config:AddButton({ Name = "Export", Style = "tonal", Icon = "copy", Callback = function()
		json.Set(HttpService:JSONEncode(m:ExportConfig()))
		pcall(function() if setclipboard then setclipboard(json.Get()) end end)
		m:Notify("Config exported to the field", "success")
	end })
	config:AddButton({ Name = "Import", Style = "tonal", Icon = "download", Callback = function()
		local ok, data = pcall(function() return HttpService:JSONDecode(json.Get()) end)
		if ok and type(data) == "table" then
			m:ImportConfig(data)
			m:Notify("Config imported", "success")
		else
			m:Notify("Invalid JSON", "error")
		end
	end })
	config:AddButton({ Name = "Reset All", Style = "outlined", Icon = "arrowleft", Callback = function()
		m:Confirm({
			Title = "Reset all settings?",
			Text = "Every option will return to its default value.",
			Confirm = "Reset",
			Callback = function()
				m:ResetAll()
				m:Notify("All settings reset", "success")
			end,
		})
	end })

	local settings = m:AddTab("Settings", "gear")
	local appearance = settings:AddGroup("Appearance", true, "palette")
	appearance:AddSegmented({ Name = "Mode", Icon = "sun", Options = { "Dark", "Light" }, Default = Theme.Mode, Persist = false, Callback = function(v)
		if Theme.Mode ~= v then Theme.Mode = v; m:Rebuild() end
	end })
	local swatches = {}
	for _, name in ipairs(ACCENT_ORDER) do
		table.insert(swatches, { Name = name, Color = ACCENTS[name].Dark.primary })
	end
	appearance:AddSwatches({ Name = "Accent", Icon = "palette", Options = swatches, Default = Theme.Accent, Persist = false, Callback = function(v)
		if Theme.Accent ~= v then Theme.Accent = v; m:Rebuild() end
	end })
	appearance:AddSlider({ Name = "UI Scale", Icon = "tune", Min = 0.7, Max = 1.3, Step = 0.05, Default = 1, Callback = function(v)
		m:SetScale(v)
	end })

	local chip = settings:AddGroup("Watermark", true, "bolt")
	chip:AddSwitch({ Name = "Show Watermark", Description = "Compact PlotonDLC / FPS / PING chip", Icon = "bolt", Default = true, Callback = function(v)
		m.Watermark.Visible = v
	end })
	chip:AddDropdown({ Name = "Watermark Position", Icon = "distance", Options = { "Top Center", "Top Left", "Top Right", "Bottom Center", "Bottom Left" }, Default = "Top Center", Callback = function(v)
		m.WM.SetPosition(v)
	end })
	chip:AddSwitch({ Name = "Watermark: Title", Icon = "tag", Default = true, Callback = function(v) m.WM.SetSegment("title", v) end })
	chip:AddSwitch({ Name = "Watermark: FPS", Icon = "bolt", Default = true, Callback = function(v) m.WM.SetSegment("fps", v) end })
	chip:AddSwitch({ Name = "Watermark: Graph", Icon = "signal", Default = false, Callback = function(v) m.WM.SetSegment("graph", v) end })
	chip:AddSwitch({ Name = "Watermark: Ping", Icon = "signal", Default = true, Callback = function(v) m.WM.SetSegment("ping", v) end })
	chip:AddSwitch({ Name = "Watermark: Memory", Icon = "memory", Default = false, Callback = function(v) m.WM.SetSegment("mem", v) end })
	chip:AddSwitch({ Name = "Watermark: Clock", Icon = "clock", Default = false, Callback = function(v) m.WM.SetSegment("time", v) end })

	local interfaceGroup = settings:AddGroup("Interface", true, "keyboard")
	interfaceGroup:AddKeybind({ Name = "Toggle Key", Icon = "keyboard", Default = Enum.KeyCode.RightShift, Callback = function(key)
		m.ToggleKey = key
		m:Notify("Toggle key: " .. key.Name, "success")
	end })
	interfaceGroup:AddSwitch({ Name = "Notifications", Description = "Show toast messages", Icon = "info", Default = true, Callback = function(v)
		m.ToastsEnabled = v
	end })
	interfaceGroup:AddSlider({ Name = "Toast Duration", Icon = "clock", Min = 1, Max = 8, Step = 1, Default = 3, Suffix = " s", Callback = function(v)
		m.ToastTime = v
	end })
	interfaceGroup:AddButton({ Name = "Test Notification", Style = "tonal", Icon = "info", Callback = function()
		m:Notify("PlotonDLC notification system is working.", "success")
	end })
end

local savedTheme = readSaved()
if savedTheme then
	if savedTheme.Mode == "Dark" or savedTheme.Mode == "Light" then
		Theme.Mode = savedTheme.Mode
	end
	if ACCENTS[savedTheme.Accent] then
		Theme.Accent = savedTheme.Accent
	end
	applyScheme()
end

Menu.Current = Menu.new({
	Title = "PlotonDLC",
	ToggleKey = Enum.KeyCode.RightShift,
	Build = populate,
})

SharedEnvironment.__PlotonDLC_MENU_INSTANCE = Menu.Current
