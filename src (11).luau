-- UI made by claude and @aqrip with love for user deadlink.cc
-- HvH UI Library. загрузка через loadstring, см. manual.txt
local Library = {Version = 8}

-- Иконки Lucide: модуль deividcomsono/lucide-roblox-direct (сторонний код)
local LUCIDE_URL = "https://raw.githubusercontent.com/deividcomsono/lucide-roblox-direct/refs/heads/main/source.lua"

-- короткие имена -> имя в Lucide, или сразу "rbxassetid://..."
Library.Icons = {
	logo="crosshair", main="house", home="house", combat="swords", visuals="eye", configs="save", config="folder",
	dev="code", profile="user", pistol="crosshair", gun="crosshair", knife="sword",
}
function Library:AddIcon(name, value) Library.Icons[name:lower()] = value end

local lucide, tried
local function getLucide()
	if tried then return lucide end
	tried = true
	local ok, result = pcall(function()
		local module = game:GetService("ReplicatedStorage"):FindFirstChild("Lucide")
		if module then return require(module) end
		return loadstring(game:HttpGet(LUCIDE_URL))()
	end)
	if ok then lucide = result else warn("Lucide not loaded: " .. tostring(result)) end
	return lucide
end

local function applyIcon(img, name)
	name = Library.Icons[name:lower()] or name
	img.ImageRectSize, img.ImageRectOffset = Vector2.zero, Vector2.zero
	if name:match("^rbx") then img.Image = name return end
	local pack = getLucide()
	local asset = pack and pack.GetAsset(name:lower())
	if not asset then img.Image = "" return end
	img.Image = asset.Url
	img.ImageRectSize, img.ImageRectOffset = asset.ImageRectSize, asset.ImageRectOffset
end
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local TS = game:GetService("TweenService")
local Run = game:GetService("RunService")
local Http = game:GetService("HttpService")
local player = Players.LocalPlayer
local rgb, u2, ud = Color3.fromRGB, UDim2.new, UDim.new

function Library:CreateWindow(opts)
opts = opts or {}
local title = opts.Title or "HvH menu"
local conns, defaults = {}, {}
local Texts, labels = table.clone(opts.Text or {}), {}
local function L(str) return Texts[str] or str end
local size = opts.Size or Vector2.new(660, 580)
local function conn(sig, fn) table.insert(conns, sig:Connect(fn)) end
local function want(part)
	if opts.Settings == false then return false end
	return type(opts.Settings) ~= "table" or opts.Settings[part] ~= false
end

local ICONS = opts.Icons or {}
local T = {
	Accent=rgb(190,245,30), Line1=rgb(60,200,255), Line2=rgb(225,70,255), Line3=rgb(225,230,60),
	Background=rgb(18,15,18), Panel=rgb(27,23,27), Element=rgb(44,39,45), Text=rgb(232,232,232), SubText=rgb(132,127,134),
	Transparency=0, PanelTransparency=0, Rounding=4, Font="GothamMedium", TextSize=12, Scale=1,
	AnimOn=true, AnimTime=0.25, AnimStyle="Quint", Rainbow=false, RainbowSpeed=0.2,
}

for k, v in opts.Theme or {} do T[k] = v end
local painters, flags, order, anims = {}, {}, 0, {}
local function paint(fn) table.insert(painters, fn) fn() end
local function refresh() for _, fn in painters do fn() end end

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in props do o[k] = v end
	o.Parent = parent
	return o
end
local function nextOrder() order += 1 return order end
local function tween(o, props)
	TS:Create(o, TweenInfo.new(T.AnimOn and T.AnimTime or 0, Enum.EasingStyle[T.AnimStyle]), props):Play()
end
local function lum(c) return .3*c.R + .59*c.G + .11*c.B end
local function readable(c)
	if math.abs(lum(c)-lum(T.Panel)) >= .3 then return c end
	return lum(T.Panel) > .5 and Color3.new() or Color3.new(1,1,1)
end
local function box(parent, size, key, props, class)
	local f = new(class or "Frame", {Size=size, BorderSizePixel=0, LayoutOrder=nextOrder()}, parent)
	for k, v in props or {} do f[k] = v end
	local c = new("UICorner", {}, f)
	paint(function() f.BackgroundColor3 = T[key] c.CornerRadius = ud(0, T.Rounding) end)
	return f
end
local function text(parent, str, size, pos, key, class)
	local l = new(class or "TextLabel", {Text=L(str), Size=size, Position=pos or u2(), BackgroundTransparency=1,
		TextXAlignment=Enum.TextXAlignment.Left, TextTruncate=Enum.TextTruncate.AtEnd}, parent)
	if str ~= "" then table.insert(labels, {l, str}) end
	paint(function() l.TextColor3 = readable(T[key or "Text"]) l.Font = Enum.Font[T.Font] l.TextSize = T.TextSize end)
	return l
end
local function list(parent, pad)
	return new("UIListLayout", {Padding=ud(0, pad), SortOrder=Enum.SortOrder.LayoutOrder}, parent)
end

local old = player:WaitForChild("PlayerGui"):FindFirstChild("HvHMenu")
if old then old:Destroy() end
local gui = new("ScreenGui", {Name="HvHMenu", ResetOnSpawn=false, IgnoreGuiInset=true, DisplayOrder=50,
	ZIndexBehavior=Enum.ZIndexBehavior.Sibling}, player:WaitForChild("PlayerGui"))
-- Для твоих механик: gui.MenuChanged.Event:Connect(function(id, value) end)
local Changed = new("BindableEvent", {Name="MenuChanged"}, gui)

local function register(id, get, set)
	flags[id] = {get=get, set=set}
	local v = get()
	defaults[id] = type(v) == "table" and table.clone(v) or v
	return {Id=id, Get=get, Set=set}
end
local function emit(id, v) Changed:Fire(id, v) end

-- Окно
local dim = new("Frame", {Size=u2(1,0,1,0), BackgroundColor3=Color3.new(), BackgroundTransparency=1, BorderSizePixel=0}, gui)
local win = box(gui, u2(0,size.X,0,size.Y), "Background", {AnchorPoint=Vector2.new(.5,.5), Position=u2(.5,0,.5,0), Active=true})
paint(function() win.BackgroundTransparency = T.Transparency end)
local scale = new("UIScale", {}, win)
local function targetScale()
	local vp = workspace.CurrentCamera.ViewportSize
	if vp.X < 100 then return T.Scale end
	return math.min(T.Scale, (vp.X-24)/size.X, (vp.Y-60)/size.Y)
end
paint(function() scale.Scale = targetScale() end)

local line = new("Frame", {Size=u2(1,0,0,2), BorderSizePixel=0, BackgroundColor3=Color3.new(1,1,1), ZIndex=5}, win)
local grad = new("UIGradient", {}, line)
paint(function()
	if T.Rainbow then
		local keys, t = {}, os.clock()*T.RainbowSpeed
		for i = 0, 6 do keys[i+1] = ColorSequenceKeypoint.new(i/6, Color3.fromHSV((t+i/6)%1,.8,1)) end
		grad.Color = ColorSequence.new(keys)
		return
	end
	grad.Color = ColorSequence.new({ColorSequenceKeypoint.new(0,T.Line1), ColorSequenceKeypoint.new(.6,T.Line2), ColorSequenceKeypoint.new(1,T.Line3)})
end)

local side = box(win, u2(0,86,1,-2), "Background", {Position=u2(0,0,0,2)})
paint(function() side.BackgroundTransparency = T.Transparency end)

local header = new("Frame", {Size=u2(1,-86,0,30), Position=u2(0,86,0,2), BackgroundTransparency=1, Active=true}, win)
local titleLabel = text(header, title, u2(1,-40,1,0), u2(0,12,0,0), "Text")
local function stroke_(parent, x, rotation, length)
	local f = new("Frame", {AnchorPoint=Vector2.new(.5,.5), Position=u2(.5,x,.5,0), Size=u2(0,length,0,2),
		Rotation=rotation, BorderSizePixel=0}, parent)
	paint(function() f.BackgroundColor3 = readable(T.Text) end)
	return f
end
local close = new("TextButton", {Text="", Size=u2(0,26,0,26), Position=u2(1,-32,0,2), BorderSizePixel=0,
	BackgroundColor3=rgb(220,60,70), BackgroundTransparency=1}, header)
new("UICorner", {CornerRadius=ud(0,4)}, close)
stroke_(close, 0, 45, 13)
stroke_(close, 0, -45, 13)

-- анимации наведения и раскрытия
local function hover(btn, obj, prop, on, off)
	btn.MouseEnter:Connect(function() tween(obj, {[prop]=on}) end)
	btn.MouseLeave:Connect(function() tween(obj, {[prop]=off}) end)
end
local function expand(f, h, open)
	f:SetAttribute("open", open)
	if open then f.Visible = true end
	tween(f, {Size=u2(1,0,0,open and h or 0)})
	if not open then
		task.delay(T.AnimOn and T.AnimTime or 0, function() if not f:GetAttribute("open") then f.Visible = false end end)
	end
end
hover(close, close, "BackgroundTransparency", 0, 1)

-- стрелка списка: вниз = закрыт, вверх = открыт
local function chevron(parent, pos, target)
	local f = new("Frame", {Size=u2(0,12,0,12), AnchorPoint=Vector2.new(.5,.5), Position=pos, BackgroundTransparency=1}, parent)
	local a, b = stroke_(f, -2, 45, 7), stroke_(f, 2, -45, 7)
	local function flip()
		local angle = target:GetAttribute("open") and -45 or 45
		tween(a, {Rotation=angle})
		tween(b, {Rotation=-angle})
	end
	target:GetAttributeChangedSignal("open"):Connect(flip)
	flip()
end

local function icon(parent, name, size, pos)
	local img = new("ImageLabel", {Name=name.."Icon", Size=size, Position=pos, AnchorPoint=Vector2.new(.5,.5),
		BackgroundTransparency=1, ScaleType=Enum.ScaleType.Fit}, parent)
	local id = ICONS[name]
	applyIcon(img, (id and id ~= "") and id or name)
	paint(function() img.ImageColor3 = readable(T.Text) end)
	return img
end
icon(side, "Logo", u2(0,40,0,40), u2(.5,0,0,38))

-- Вкладки
local pages, tabs, current, builtinCurrent = {}, {}, nil, false
local holderTabs = new("ScrollingFrame", {ScrollBarThickness=0, BorderSizePixel=0, CanvasSize=u2(), AutomaticCanvasSize=Enum.AutomaticSize.Y,Size=u2(1,0,1,-80), Position=u2(0,0,0,80), BackgroundTransparency=1}, side)
list(holderTabs, 2)
local function paintTabs()
	for name, b in tabs do
		b.BackgroundColor3 = T.Panel
		b.BackgroundTransparency = name == current and T.PanelTransparency or 1
		b.Marker.BackgroundColor3 = T.Accent
		b.Marker.Visible = name == current
		pages[name].frame.Visible = name == current
	end
end
paint(paintTabs)
local function addTab(name, image, builtin)
	assert(not tabs[name], "Tab already exists: "..name)
	if image and image ~= "" then ICONS[name] = image end
	local b = new("TextButton", {Name=name, Text="", Size=u2(1,0,0,68), BorderSizePixel=0, AutoButtonColor=false,
		LayoutOrder=builtin or nextOrder()}, holderTabs)
	new("Frame", {Name="Marker", Size=u2(0,2,1,0), BorderSizePixel=0}, b)
	icon(b, name, u2(0,32,0,32), u2(.5,0,.5,-6))
	local cap = text(b, name, u2(1,0,0,14), u2(0,0,1,-18), "SubText")
	cap.TextXAlignment = Enum.TextXAlignment.Center
	tabs[name] = b

	local frame = new("Frame", {Size=u2(1,-102,1,-44), Position=u2(0,94,0,36), BackgroundTransparency=1}, win)
	local cols = {}
	for c = 1, 2 do
		local s = new("ScrollingFrame", {Size=c==1 and u2(.57,-4,1,0) or u2(.43,-4,1,0), Position=c==1 and u2() or u2(.57,4,0,0),
			BackgroundTransparency=1, BorderSizePixel=0, ScrollBarThickness=2, CanvasSize=u2(),
			AutomaticCanvasSize=Enum.AutomaticSize.Y}, frame)
		list(s, 8)
		cols[c] = s
	end
	pages[name] = {frame=frame, cols=cols}
	local ic = b:FindFirstChild(name.."Icon")
	hover(b, ic, "Size", u2(0,36,0,36), u2(0,32,0,32))
	b.Activated:Connect(function()
		if current == name then return end
		current = name
		paintTabs()
		b.Marker.Size = u2(0,2,0,0)
		b.BackgroundTransparency = 1
		tween(b.Marker, {Size=u2(0,2,1,0)})
		tween(b, {BackgroundTransparency=T.PanelTransparency})
		frame.Position = u2(0,94,0,66)
		tween(frame, {Position=u2(0,94,0,36)})
	end)
	if not current or (builtinCurrent and not builtin) then
		current, builtinCurrent = name, builtin ~= nil
	end
	paintTabs()
end

local function group(page, col, title)
	local f = box(pages[page].cols[col], u2(1,-4,0,0), "Panel", {AutomaticSize=Enum.AutomaticSize.Y})
	paint(function() f.BackgroundTransparency = T.PanelTransparency end)
	new("UIPadding", {PaddingTop=ud(0,6), PaddingBottom=ud(0,8), PaddingLeft=ud(0,10), PaddingRight=ud(0,8)}, f)
	list(f, 4)
	text(f, title, u2(1,0,0,16)).LayoutOrder = nextOrder()
	return {f=f, id=page.."."..title}
end

local function row(parent, h)
	return new("Frame", {Size=u2(1,0,0,h), BackgroundTransparency=1, LayoutOrder=nextOrder()}, parent)
end

local toasts = new("Frame", {Size=u2(0,220,1,-20), Position=u2(1,-232,0,0), BackgroundTransparency=1}, gui)
list(toasts, 6).VerticalAlignment = Enum.VerticalAlignment.Bottom
local function toast(msg)
	local f = box(toasts, u2(1,0,0,30), "Panel", {GroupTransparency=1}, "CanvasGroup")
	text(f, msg, u2(1,-16,1,0), u2(0,10,0,0))
	local bar = box(f, u2(1,0,0,2), "Accent", {Position=u2(0,0,1,-2)})
	tween(f, {GroupTransparency=0})
	TS:Create(bar, TweenInfo.new(2, Enum.EasingStyle.Linear), {Size=u2(0,0,0,2)}):Play()
	task.delay(2, function()
		tween(f, {GroupTransparency=1})
		task.wait(T.AnimTime)
		f:Destroy()
	end)
end

local function button(g, name, cb)
	local bg = box(g.f, u2(1,0,0,24), "Element")
	local b = text(bg, name, u2(1,0,1,0), nil, "Text", "TextButton")
	b.TextXAlignment = Enum.TextXAlignment.Center
	hover(b, bg, "BackgroundTransparency", .35, 0)
	b.Activated:Connect(function()
		bg.BackgroundColor3 = T.Accent
		tween(bg, {BackgroundColor3=T.Element})
		local ok, err = pcall(cb)
		if ok then toast(b.Text) else warn(err) toast(tostring(err):sub(-40)) end
	end)
	return b
end

-- Тоггл + бинд клавиши
local binding, keybinds = nil, {}
local function toggle(g, name, default, cb)
	local id, state = g.id.."."..name, default or false
	local r = row(g.f, 18)
	local sq = box(r, u2(0,10,0,10), "Element", {Position=u2(0,1,0,4)})
	new("UIStroke", {Color=Color3.new(), Thickness=1}, sq)
	new("UIGradient", {Rotation=90, Color=ColorSequence.new(Color3.new(1,1,1), Color3.fromRGB(165,165,165))}, sq)
	local hit = text(r, "", u2(1,-42,1,0), nil, "Text", "TextButton")
	local lbl = text(r, name, u2(1,-60,1,0), u2(0,18,0,0))
	local kb = text(r, "[-]", u2(0,42,1,0), u2(1,-42,0,0), "SubText", "TextButton")
	kb.TextXAlignment = Enum.TextXAlignment.Right
	paint(function() sq.BackgroundColor3 = state and T.Accent or T.Element end)
	local function set(v)
		state = v and true or false
		tween(sq, {BackgroundColor3 = state and T.Accent or T.Element})
		emit(id, state)
		if cb then cb(state) end
	end
	local bind = {key=nil, fire=function() set(not state) end}
	function bind.set(keyName)
		bind.key = keyName ~= "" and Enum.KeyCode[keyName] or nil
		kb.Text = bind.key and "["..keyName.."]" or "[-]"
	end
	table.insert(keybinds, bind)
	hover(hit, lbl, "Position", u2(0,21,0,0), u2(0,18,0,0))
	hover(hit, sq, "BackgroundTransparency", .25, 0)
	paint(function() sq.BackgroundColor3 = state and T.Accent or T.Element end)
	hit.Activated:Connect(bind.fire)
	kb.Activated:Connect(function() binding = bind kb.Text = "[...]" end)
	local api = register(id, function() return state end, set)
	register(id.."_key", function() return bind.key and bind.key.Name or "" end, bind.set)
	return api
end

-- Слайдер
local drag
local function lockScroll(on)
	for _, pg in pages do
		for _, col in pg.cols do col.ScrollingEnabled = not on end
	end
end
local function startDrag(btn, fn)
	btn.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			drag = fn
			lockScroll(true)
			fn(i.Position)
		end
	end)
end
local function slider(g, name, min, max, default, suffix, cb, step, internal)
	local id, value = g.id.."."..name, default
	step = step or 1
	local r = row(g.f, 30)
	text(r, name, u2(1,0,0,16))
	local bar = box(r, u2(1,-6,0,6), "Element", {Position=u2(0,0,0,20)})
	local fill = box(bar, u2(0,0,1,0), "Accent")
	local grip = new("Frame", {AnchorPoint=Vector2.new(.5,.5), Position=u2(1,0,.5,0), Size=u2(0,11,0,11), BorderSizePixel=0}, fill)
	new("UICorner", {CornerRadius=ud(1,0)}, grip)
	new("UIStroke", {Transparency=.6}, grip)
	paint(function() grip.BackgroundColor3 = T.Accent end)
	local val = text(bar, "", u2(0,50,0,14), nil, "Text")
	val.TextXAlignment = Enum.TextXAlignment.Center
	val.TextStrokeTransparency = .3
	val.AnchorPoint = Vector2.new(.5,1)
	local shown = default
	local function render()
		local a = (shown-min)/(max-min)
		local n = math.round(shown/step)*step
		fill.Size = u2(a,0,1,0)
		val.Position = u2(a,0,0,0)
		val.Text = (step < 1 and string.format("%.2f", n) or tostring(n))..(suffix or "")
	end
	table.insert(anims, function(k)
		if shown == value then return end
		shown += (value-shown)*k
		if math.abs(value-shown) < step*.05 then shown = value end
		render()
	end)
	local function set(v, silent)
		value = math.clamp(math.round(v/step)*step, min, max)
		if not silent then
			if not internal then emit(id, value) end
			if cb then cb(value) end
		end
	end
	local hit = new("TextButton", {Text="", BackgroundTransparency=1, Size=u2(1,0,0,18), Position=u2(0,0,0,13)}, r)
	startDrag(hit, function(pos) set(min + (max-min)*math.clamp((pos.X-bar.AbsolutePosition.X)/bar.AbsoluteSize.X, 0, 1)) end)
	set(default, true)
	render()
	return register(id, function() return value end, set)
end

-- Выпадающий список (multi = несколько значений)
local function dropdown(g, name, options, default, multi, cb)
	local id = g.id.."."..name
	local value = multi and table.clone(default) or default
	text(g.f, name, u2(1,0,0,15)).LayoutOrder = nextOrder()
	local head = text(box(g.f, u2(1,0,0,21), "Element"), "", u2(1,-22,1,0), u2(0,7,0,0), "Text", "TextButton")
	local holder = box(g.f, u2(1,0,0,0), "Element", {ClipsDescendants=true, Visible=false})
	list(holder, 0)
	chevron(head.Parent, u2(1,-11,.5,0), holder)
	local items = {}
	local function selected(o) if multi then return table.find(value, o) ~= nil end return value == o end
	local function update()
		head.Text = multi and (#value > 0 and table.concat(value, ", ") or "-") or L(value)
		for o, b in items do b.TextColor3 = readable(selected(o) and T.Accent or T.Text) end
	end
	local function set(v)
		value = multi and table.clone(v) or v
		update()
		emit(id, value)
		if cb then cb(value) end
	end
	for _, o in options do
		local b = text(holder, "  "..o, u2(1,0,0,19), nil, "Text", "TextButton")
		b.LayoutOrder = nextOrder()
		items[o] = b
		b.Activated:Connect(function()
			if multi then
				local v = table.clone(value)
				local n = table.find(v, o)
				if n then table.remove(v, n) else table.insert(v, o) end
				set(v)
			else
				set(o)
				expand(holder, 0, false)
			end
		end)
	end
	hover(head, head.Parent, "BackgroundTransparency", .3, 0)
	head.Activated:Connect(function() expand(holder, 19*#options, not holder:GetAttribute("open")) end)
	paint(update)
	return register(id, function() return value end, set)
end

-- Цветпикер: квадрат насыщенность/яркость + полоса оттенка
local function colorpicker(g, name, key, default, cb)
	key = key or g.id.."."..name
	if default then T[key] = default end
	local r = row(g.f, 18)
	local open = text(r, name, u2(1,0,1,0), nil, "Text", "TextButton")
	box(r, u2(0,24,0,10), key, {Position=u2(1,-24,0,4)})
	local holder = new("Frame", {Size=u2(1,0,0,0), BackgroundTransparency=1, ClipsDescendants=true,
		Visible=false, LayoutOrder=nextOrder()}, g.f)
	local white = Color3.new(1,1,1)
	local function layer(parent, size, color)
		return new("Frame", {Size=size, BorderSizePixel=0, BackgroundColor3=color}, parent)
	end
	local sv = layer(holder, u2(1,-24,0,110), white)
	new("UIGradient", {Transparency=NumberSequence.new(0,1)}, layer(sv, u2(1,0,1,0), white))
	new("UIGradient", {Rotation=90, Transparency=NumberSequence.new(1,0)}, layer(sv, u2(1,0,1,0), Color3.new()))
	local hue = layer(holder, u2(0,14,0,110), white)
	hue.Position = u2(1,-16,0,0)
	local keys = {}
	for i = 0, 6 do keys[i+1] = ColorSequenceKeypoint.new(i/6, Color3.fromHSV(i/6,1,1)) end
	new("UIGradient", {Rotation=90, Color=ColorSequence.new(keys)}, hue)
	local dot = layer(sv, u2(0,9,0,9), white)
	dot.AnchorPoint = Vector2.new(.5,.5)
	new("UICorner", {CornerRadius=ud(1,0)}, dot)
	new("UIStroke", {Thickness=1.5}, dot)
	local mark = layer(hue, u2(1,4,0,3), white)
	mark.Position = u2(0,-2,0,0)
	new("UIStroke", {Thickness=1}, mark)
	local h, s, v = T[key]:ToHSV()
	local function render()
		sv.BackgroundColor3 = Color3.fromHSV(h,1,1)
		dot.Position = u2(s,0,1-v,0)
		mark.Position = u2(0,-2,h,-1)
	end
	local function apply()
		T[key] = Color3.fromHSV(h,s,v) render() refresh()
		emit(g.id.."."..name, T[key])
		if cb then cb(T[key]) end
	end
	local function area(f, fn)
		local b = new("TextButton", {Text="", BackgroundTransparency=1, Size=u2(1,0,1,0), ZIndex=3}, f)
		startDrag(b, function(pos)
			local d = Vector2.new(pos.X, pos.Y) - f.AbsolutePosition
			fn(math.clamp(d.X/f.AbsoluteSize.X,0,1), math.clamp(d.Y/f.AbsoluteSize.Y,0,1))
			apply()
		end)
	end
	area(sv, function(x, y) s, v = x, 1-y end)
	area(hue, function(_, y) h = math.min(y, .999) end)
	render()
	open.Activated:Connect(function() expand(holder, 112, not holder:GetAttribute("open")) end)
	return register(g.id.."."..name, function() local c = T[key] return {c.R, c.G, c.B} end, function(c)
		T[key] = Color3.new(c[1], c[2], c[3])
		h, s, v = T[key]:ToHSV()
		render()
		refresh()
		if cb then cb(T[key]) end
	end)
end

-- SETTINGS
local isOpen, dimOn, dimValue = true, false, 40
local function updateDim()
	tween(dim, {BackgroundTransparency = (isOpen and dimOn) and 1-dimValue/100 or 1})
end
local wm = box(gui, u2(0,0,0,26), "Background", {AnchorPoint=Vector2.new(1,0), Position=u2(1,-12,0,60),
	AutomaticSize=Enum.AutomaticSize.X})
new("UIStroke", {Color=Color3.new(), Thickness=1}, wm)
local wmLine = new("Frame", {Size=u2(1,0,0,2), BorderSizePixel=0, BackgroundColor3=Color3.new(1,1,1)}, wm)
local wmGradient = new("UIGradient", {}, wmLine)
paint(function() wmGradient.Color = grad.Color end)
local mark = text(wm, "", u2(0,0,1,0), u2(0,0,0,1))
mark.AutomaticSize = Enum.AutomaticSize.X
mark.TextTruncate = Enum.TextTruncate.None
mark.RichText = true
new("UIPadding", {PaddingLeft=ud(0,9), PaddingRight=ud(0,9)}, mark)
wm.Visible = opts.Watermark ~= false
local menuKey, keyButton = opts.MenuKey or Enum.KeyCode.RightShift, nil
local menuBind = {set=function(n)
	if n ~= "" then menuKey = Enum.KeyCode[n] end
	if keyButton then keyButton.Text = L("Menu key")..": "..menuKey.Name end
end}
if want("Colors") or want("Menu") then addTab("Settings", nil, 100000) end
if want("Colors") then
local c = group("Settings", 1, "Colors")
colorpicker(c, "Accent", "Accent")
for _, k in {"Line1","Line2","Line3","Background","Panel","Element","Text","SubText"} do colorpicker(c, k, k) end
local savedAccent
toggle(c, "Rainbow accent", false, function(on)
	if on and not T.Rainbow then savedAccent = T.Accent elseif not on and T.Rainbow and savedAccent then T.Accent = savedAccent end
	T.Rainbow = on refresh()
end)
slider(c, "Rainbow speed", .05, 1, T.RainbowSpeed, "", function(x) T.RainbowSpeed = x end, .05)

end
if want("Menu") then
local s = group("Settings", 2, "Menu")
local function setting(name, min, max, key, step, mult, suffix)
	mult = mult or 1
	slider(s, name, min, max, T[key]*mult, suffix, function(x) T[key] = x/mult refresh() end, step)
end
setting("Window transparency", 0, 90, "Transparency", 1, 100, "%")
setting("Panel transparency", 0, 90, "PanelTransparency", 1, 100, "%")
setting("Menu scale", 60, 130, "Scale", 5, 100, "%")
setting("Corner rounding", 0, 14, "Rounding")
setting("Text size", 10, 14, "TextSize")
dropdown(s, "Font", {"GothamMedium","Gotham","Arial","Code","Ubuntu","SourceSansSemibold"}, T.Font, false, function(x) T.Font = x refresh() end)
toggle(s, "Animations", true, function(x) T.AnimOn = x end)
setting("Animation time", 5, 60, "AnimTime", 1, 100, "0ms")
dropdown(s, "Animation style", {"Quint","Quad","Sine","Quart","Back","Bounce","Elastic","Linear"}, T.AnimStyle, false, function(x) T.AnimStyle = x end)
toggle(s, "Gradient line", true, function(x) line.Visible = x end)

toggle(s, "Dim background", false, function(x) dimOn = x updateDim() end)
slider(s, "Dim strength", 0, 90, dimValue, "%", function(x) dimValue = x updateDim() end)

toggle(s, "Watermark", wm.Visible, function(x) wm.Visible = x end)

keyButton = button(s, L("Menu key")..": "..menuKey.Name, function()
	binding = menuBind
	keyButton.Text = L("Press a key...")
end)
register("Settings.Menu.Key", function() return menuKey.Name end, menuBind.set)

end

-- CONFIGS
local function load(data)
	local rainbow = flags["Settings.Colors.Rainbow accent"]
	if rainbow then rainbow.set(false) end
	for id, v in data do
		if flags[id] and not id:match("^Configs%.") then
			local ok, err = pcall(flags[id].set, v)
			if not ok then warn(id, err) end
		end
	end
end
local FOLDER = opts.ConfigFolder or "DeadLink"
local AUTO = FOLDER.."/autoload.txt"
local hasFiles = writefile and readfile and isfile
if hasFiles and makefolder then pcall(function() if not (isfolder and isfolder(FOLDER)) then makefolder(FOLDER) end end) end
local INDEX = FOLDER.."/index.txt"

local function path(n) return FOLDER.."/"..n..".json" end
local function autoName() return hasFiles and isfile(AUTO) and readfile(AUTO) or "" end
local function snapshot()
	local data = {}
	for id, f in flags do
		if not id:match("^Configs%.") then data[id] = f.get() end
	end
	return data
end
local function saveConfig(n) writefile(path(n), Http:JSONEncode(snapshot())) end
local function loadConfig(n)
	if not (hasFiles and n ~= "" and isfile(path(n))) then return false end
	local ok, data = pcall(Http.JSONDecode, Http, readfile(path(n)))
	if ok and type(data) == "table" then load(data) return true end
	return false
end

if want("Configs") then
	addTab("Configs", nil, 100001)
	local cfg = group("Configs", 1, "Configs")
	local actions = group("Configs", 2, "Actions")
	local selected, items, autoToggle = "", {}, nil

	local nameBox = new("TextBox", {Text="", PlaceholderText=L("Config name"), ClearTextOnFocus=false,
		BorderSizePixel=0, Size=u2(1,0,1,0), BackgroundTransparency=1}, box(cfg.f, u2(1,0,0,24), "Element"))
	paint(function() nameBox.TextColor3 = T.Text nameBox.TextSize = T.TextSize nameBox.Font = Enum.Font[T.Font] end)
	local listFrame = new("Frame", {Size=u2(1,0,0,32),
		BackgroundTransparency=1, LayoutOrder=nextOrder()}, cfg.f)
	list(listFrame, 2)

	local function highlight()
		local auto = autoName()
		for n, b in items do
			b.TextColor3 = readable(n == selected and T.Accent or T.Text)
			b.BackgroundColor3 = T.Element
			b.Text = "  "..n..(n == auto and "  (auto)" or "")
		end
	end
	paint(highlight)
	local function select_(n)
		selected = n
		highlight()
		if autoToggle then autoToggle.Set(n ~= "" and autoName() == n) end
	end
	-- не пишем в painters: кнопки списка пересоздаются
	local function refreshList()
		for _, child in listFrame:GetChildren() do
			if child:IsA("TextButton") or child:IsA("TextLabel") then child:Destroy() end
		end
		table.clear(items)
		if not hasFiles then return end
		local found = {}
		if isfile(INDEX) then
			for n in readfile(INDEX):gmatch("[^\r\n]+") do found[n] = true end
		end
		if listfiles then
			pcall(function()
				for _, file in listfiles(FOLDER) do
					local n = file:match("([^/\\]+)%.json$")
					if n then found[n] = true end
				end
			end)
		end
		local names = {}
		for n in found do if isfile(path(n)) then table.insert(names, n) end end
		table.sort(names)
		writefile(INDEX, table.concat(names, "\n"))
		for _, n in names do
			local b = new("TextButton", {Size=u2(1,0,0,22), BorderSizePixel=0, TextXAlignment=Enum.TextXAlignment.Left,
				LayoutOrder=nextOrder(), BackgroundColor3=T.Element, Font=Enum.Font[T.Font], TextSize=T.TextSize}, listFrame)
			items[n] = b
			b.Activated:Connect(function() select_(n) end)
		end
		if #names == 0 then
			new("TextLabel", {Text=L("No configs yet: type a name, press Create"), Size=u2(1,0,0,32), BackgroundTransparency=1,
				TextColor3=readable(T.SubText), Font=Enum.Font[T.Font], TextSize=11, TextWrapped=true}, listFrame)
		end
		listFrame.Size = u2(1,0,0, math.max(32, #names*24))
		highlight()
	end
	local function need()
		if not hasFiles then toast("File API unavailable") return false end
		if selected == "" or not isfile(path(selected)) then toast(L("Select a config")) return false end
		return true
	end

	button(actions, "Create", function()
		if not hasFiles then toast("File API unavailable") return end
		local n = nameBox.Text:gsub('[\\/:*?"<>|%.]', ""):match("^%s*(.-)%s*$")
		if n == "" then
			local k = 1
			while isfile(path("config"..k)) do k += 1 end
			n = "config"..k
		end
		if isfile(path(n)) then toast(L("Already exists")) return end
		saveConfig(n)
		writefile(INDEX, (isfile(INDEX) and readfile(INDEX).."\n" or "")..n)
		nameBox.Text = ""
		refreshList()
		select_(n)
	end)
	button(actions, "Save", function() if need() then saveConfig(selected) end end)
	button(actions, "Load", function() if need() and not loadConfig(selected) then toast(L("Invalid JSON")) end end)
	button(actions, "Delete", function()
		if not need() then return end
		if autoName() == selected then writefile(AUTO, "") end
		if delfile then delfile(path(selected)) else toast("delfile unavailable") end
		refreshList()
		select_("")
	end)
	button(actions, "Refresh", refreshList)
	button(actions, "Reset to default", function() load(defaults) end)
	autoToggle = toggle(actions, "Auto Load", false, function(on)
		if on then
			if need() then writefile(AUTO, selected) else autoToggle.Set(false) end
		elseif selected ~= "" and autoName() == selected then
			writefile(AUTO, "")
		end
		highlight()
	end)
	refreshList()
	select_(autoName())
end

-- Открытие / закрытие
local goal = win.Position
conn(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), function() -- поворот телефона
	scale.Scale = targetScale()
	goal = u2(.5,0,.5,0)
end)
local function setOpen(v)
	isOpen = v
	if v then
		win.Visible = true
		scale.Scale = targetScale()*.94
		win.Position = goal + UDim2.fromOffset(0, 26)
		tween(scale, {Scale=targetScale()})
	else
		tween(scale, {Scale=targetScale()*.92})
		task.delay(T.AnimOn and T.AnimTime or 0, function() if not isOpen then win.Visible = false end end)
	end
	updateDim()
end
local mobile = text(box(gui, u2(0,40,0,40), "Panel", {Position=u2(0,10,.5,0)}), "≡", u2(1,0,1,0), nil, "Accent", "TextButton")
mobile.TextXAlignment = Enum.TextXAlignment.Center
close.Activated:Connect(function() setOpen(false) toast(L("Open")..": "..menuKey.Name) end)
mobile.Activated:Connect(function() setOpen(not isOpen) end)

-- круглая кнопка с логотипом для телефонов
local mobileBox = mobile.Parent
mobile.Text = ""
mobile.ZIndex = 3
mobileBox.Size = u2(0,52,0,52)
mobileBox.Visible = UIS.TouchEnabled
paint(function() mobileBox:FindFirstChildOfClass("UICorner").CornerRadius = ud(1,0) end)
local mobileStroke = new("UIStroke", {Thickness=1.5}, mobileBox)
paint(function() mobileStroke.Color = T.Accent end)
local mobileLogo = icon(mobileBox, "Logo", u2(0,36,0,36), u2(.5,0,.5,0))

-- Ввод и перетаскивание (за боковую панель или пустое место окна)
local moveStart, winStart
for _, handle in {header, side} do
	handle.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			moveStart, winStart = i.Position, goal
		end
	end)
end
conn(UIS.InputChanged, function(i)
	if i.UserInputType ~= Enum.UserInputType.MouseMovement and i.UserInputType ~= Enum.UserInputType.Touch then return end
	if drag then drag(i.Position)
	elseif moveStart then
		local d = i.Position - moveStart
		goal = winStart + UDim2.fromOffset(d.X, d.Y)
	end
end)
conn(UIS.InputEnded, function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
		drag, moveStart = nil, nil
		lockScroll(false)
	end
end)
conn(UIS.InputBegan, function(i)
	if i.UserInputType ~= Enum.UserInputType.Keyboard then return end
	if binding then
		-- Backspace убирает бинд
		binding.set(i.KeyCode == Enum.KeyCode.Backspace and "" or i.KeyCode.Name)
		binding = nil
		return
	end
	if UIS:GetFocusedTextBox() then return end
	if i.KeyCode == menuKey then setOpen(not isOpen) return end
	for _, b in keybinds do
		if b.key == i.KeyCode then b.fire() end
	end
end)

local acc, frames, clock = 0, 0, 0
conn(Run.RenderStepped, function(dt)
	acc += dt clock += dt frames += 1
	local k = T.AnimOn and 1-math.exp(-dt*3/T.AnimTime) or 1
	for _, fn in anims do fn(k) end
	win.Position = win.Position:Lerp(goal, 1-math.exp(-dt*25))
	if T.Rainbow and acc > .03 then
		acc = 0
		T.Accent = Color3.fromHSV((os.clock()*T.RainbowSpeed)%1, .8, 1)
		refresh()
	end
	if clock >= .5 then
		local line_ = opts.WatermarkText and opts.WatermarkText(player.Name, math.round(frames/clock), math.round(player:GetNetworkPing()*1000))
			or string.format("%s | %s | %d fps | %d ms | %s", title, player.Name, math.round(frames/clock), math.round(player:GetNetworkPing()*1000), os.date("%H:%M"))
		mark.Text = line_:gsub("%.cc", '<font color="#' .. T.Accent:ToHex() .. '">.cc</font>', 1)
		clock, frames = 0, 0
	end
end)

gui.Destroying:Connect(function() for _, c in conns do c:Disconnect() end end)

local function setImage(img, source)
	if source == "" then return end
	if source:match("^rbx") then img.Image = source return end
	if getcustomasset and isfile then
		local ok, asset = pcall(function()
			local path = source
			if source:match("^https?://") then
				path = "hvhui_" .. source:gsub("%W", ""):sub(-60) .. ".png"
				if not isfile(path) then writefile(path, game:HttpGet(source)) end
			end
			return isfile(path) and getcustomasset(path) or nil
		end)
		if ok and asset then img.Image = asset return end
	end
	applyIcon(img, source)
end

-- сетка картинок: 2 квадрата в ряд, Wide = одна длинная на весь ряд
local function imageList(g, name, items, default, cb)
	local id, value = g.id.."."..name, default or (items[1] and items[1].Name)
	local top = row(g.f, 17)
	local open = text(top, name, u2(1,0,1,0), nil, "Text", "TextButton")
	local outer = new("Frame", {Size=u2(1,0,0,0), BackgroundTransparency=1, ClipsDescendants=true,
		LayoutOrder=nextOrder()}, g.f)
	local inner = new("Frame", {Size=u2(1,0,0,0), AutomaticSize=Enum.AutomaticSize.Y, BackgroundTransparency=1}, outer)
	list(inner, 4)
	new("UIPadding", {PaddingTop=ud(0,2), PaddingBottom=ud(0,2)}, inner)
	outer:SetAttribute("open", true)
	chevron(top, u2(1,-11,.5,0), outer)
	local function height() return inner.AbsoluteSize.Y / scale.Scale end
	inner:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if outer:GetAttribute("open") then outer.Size = u2(1,0,0,height()) end
	end)
	open.Activated:Connect(function() expand(outer, height(), not outer:GetAttribute("open")) end)
	local strokes, line_, used = {}, nil, 0
	local function update()
		for n, st in strokes do
			st.Color = T.Accent
			tween(st, {Transparency = n == value and 0 or 1})
		end
	end
	local function set(v)
		value = v
		update()
		emit(id, v)
		if cb then cb(v) end
	end
	for _, item in items do
		local wide = item.Wide
		if wide or not line_ or used == 2 then
			local current_ = row(inner, wide and (item.Height or 70) or 90)
			line_, used = current_, 0
			if not wide then
				local function fit()
					local w = current_.AbsoluteSize.X / scale.Scale
					if w > 0 then current_.Size = u2(1,0,0,math.floor((w-10)/2)) end
				end
				current_:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
				fit()
			end
		end
		local tile = box(line_, wide and u2(1,-4,1,-2) or u2(.5,-5,1,-2), "Element",
			{Position = u2(used == 1 and .5 or 0, used == 1 and 3 or 2, 0, 1)}, "ImageButton")
		tile.AutoButtonColor = false
		tile.ScaleType = Enum.ScaleType.Crop
		setImage(tile, item.Image or "")
		local cap = text(tile, item.Name, u2(1,0,0,16), u2(0,0,1,-16))
		cap.TextXAlignment = Enum.TextXAlignment.Center
		cap.BackgroundColor3, cap.BackgroundTransparency = Color3.new(), .4
		new("UICorner", {CornerRadius=ud(0,T.Rounding)}, cap)
		strokes[item.Name] = new("UIStroke", {Thickness=1.5, Transparency=1,
			ApplyStrokeMode=Enum.ApplyStrokeMode.Border}, tile)
		hover(tile, tile, "ImageTransparency", .25, 0)
		tile.Activated:Connect(function() set(item.Name) end)
		used = wide and 2 or used + 1
	end
	paint(update)
	return register(id, function() return value end, set)
end

-- свой логотип: скачать картинку и открыть через getcustomasset
if opts.Logo then
	task.spawn(function()
		local ok, err = pcall(function()
			local getAsset = getcustomasset or getsynasset
			assert(getAsset and writefile, "executor без getcustomasset")
			local data = game:HttpGet(opts.Logo .. "?t=" .. os.time())
			assert(data:sub(2,4) == "PNG" or data:sub(1,2) == "\255\216", "логотип не PNG/JPG")
			writefile("deadlink_logo.png", data)
			local asset = getAsset("deadlink_logo.png")
			for _, img in {side:FindFirstChild("LogoIcon"), mobileLogo} do
				img.ImageRectSize, img.ImageRectOffset = Vector2.zero, Vector2.zero
				img.Image = asset
				paint(function() img.ImageColor3 = Color3.new(1,1,1) end) -- без перекраски темой
			end
		end)
		if not ok then warn("Logo:", err) toast("Logo: " .. tostring(err):sub(-40)) end
	end)
end

local function wrap(g)
	return {
		AddToggle = function(_, n, d, cb) return toggle(g, n, d, cb) end,
		AddSlider = function(_, n, min, max, d, suffix, cb, step) return slider(g, n, min, max, d or min, suffix, cb, step) end,
		AddDropdown = function(_, n, list_, d, multi, cb)
			if d == nil then d = multi and {} or list_[1] end
			return dropdown(g, n, list_, d, multi, cb)
		end,
		AddColorPicker = function(_, n, d, cb) return colorpicker(g, n, nil, d or T.Accent, cb) end,
		AddImageList = function(_, n, items, d, cb) return imageList(g, n, items, d, cb) end,
		AddImage = function(_, source, height)
			local img = box(g.f, u2(1,0,0,height or 70), "Element", nil, "ImageLabel")
			img.ScaleType = Enum.ScaleType.Crop
			setImage(img, source)
			return img
		end,
		SetVisible = function(_, v) g.f.Visible = v end,
		AddFrame = function(_, h) return box(g.f, u2(1,0,0,h), "Element") end,
		AddButton = function(_, n, cb) return button(g, n, cb or function() end) end,
	}
end
local function tabObject(name)
	return {AddGroup = function(_, t, sideName, groupIcon)
		local g = group(name, sideName == "Right" and 2 or 1, t)
		if groupIcon then
			local img = new("ImageLabel", {Size=u2(0,14,0,14), Position=u2(1,-16,0,1), BackgroundTransparency=1},
				g.f:FindFirstChildOfClass("TextLabel"))
			paint(function() img.ImageColor3 = T.Accent end)
			applyIcon(img, groupIcon)
		end
		return wrap(g)
	end}
end

local Window = {Changed = Changed.Event}
function Window:AddTab(name, image) addTab(name, image) return tabObject(name) end
if tabs.Settings then Window.SettingsTab = tabObject("Settings") end
function Window:Get(id) return flags[id] and flags[id].get() end
function Window:Set(id, v) if flags[id] then flags[id].set(v) end end
function Window:SetTheme(t) for k, v in t do T[k] = v end refresh() end
function Window:SetOpen(v) setOpen(v) end
function Window:Notify(msg) toast(msg) end
function Window:SetTitle(t) title = t titleLabel.Text = t end
function Window:SetText(key, new_)
	Texts[key] = new_
	for _, x in labels do
		if x[2] == key and x[1].Parent then x[1].Text = new_ end
	end
end
-- вызывать после создания всех элементов
function Window:LoadAutoConfig() return loadConfig(autoName()) end
function Window:AddFlag(id, get, set) return register(id, get, set) end
function Window:IsOpen() return isOpen end
function Window:Destroy() gui:Destroy() end
return Window
end

return Library
