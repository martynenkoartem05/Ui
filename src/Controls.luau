--!nonstrict
--[[
	Controls.luau — все контролы библиотеки.

	Каждый контрол создаёт строку (Row) внутри родителя (обычно тела карточки)
	и возвращает хэндл:
	  {
	    Row: Frame,
	    GetValue(): any,
	    SetValue(value: any, silent?: boolean),
	    SetVisible(visible: boolean),
	    SetTitle(title: string),
	    Destroy(),
	  }

	Общие параметры (opts):
	  Title, Description, Default, Callback(value), Disabled,
	  Window (для поиска), Page (для поиска), SearchTags (строка ключевых слов)
]]

local UserInputService = game:GetService("UserInputService")
local Theme = require(script.Parent.Theme)
local Util = require(script.Parent.Util)
local Icon = require(script.Parent.Icon)

local Controls = {}

--// Внутренние помощники ----------------------------------------------------

local function NextOrder(parent: Instance): number
	local n = (parent:GetAttribute("UiOrder") or 0) :: number
	n += 1
	parent:SetAttribute("UiOrder", n)
	return n
end

--- Подписка на смену темы/акцента с автоотпиской при уничтожении контрола.
local function OnThemeChange(row: Instance, callback: () -> ())
	local disconnectAccent = Theme.OnAccentChanged(callback)
	local disconnectTheme = Theme.OnThemeChanged(callback)
	row.Destroying:Connect(function()
		disconnectAccent()
		disconnectTheme()
	end)
end

local function RegisterSearch(opts: any, row: Frame)
	if opts and opts.Window and opts.Window.RegisterControl then
		opts.Window:RegisterControl({
			Row = row,
			Title = opts.Title or opts.Text or "",
			Tags = opts.SearchTags or opts.Keywords or "",
			Page = opts.Page,
		})
	end
end

--- Строка: слева заголовок + описание, справа контейнер для самого контрола.
local function MakeRow(parent: Instance, opts: any, height: number?, rightWidth: number?): (Frame, TextLabel, TextLabel?, Frame)
	local row = Util.Create("Frame", {
		Name = "Row",
		Size = UDim2.new(1, 0, 0, height or 44),
		AutomaticSize = height and Enum.AutomaticSize.None or Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		LayoutOrder = NextOrder(parent),
		Parent = parent,
	}, nil)

	local reserved = (rightWidth or 56) + 12
	local left = Util.Create("Frame", {
		Name = "Left",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.new(1, -reserved, 1, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = row,
	}, nil)

	local title = Util.Create("TextLabel", {
		Name = "Title",
		Size = UDim2.new(1, 0, 0, opts.Description and 18 or 20),
		Position = UDim2.fromOffset(0, opts.Description and 2 or 0),
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Heading,
		TextSize = 14,
		TextColor3 = Theme.Colors.Text,
		ThemeRoleText = "Text",
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = opts.Title or "",
		Parent = left,
	}, nil)

	local desc: TextLabel? = nil
	if opts.Description then
		desc = Util.Create("TextLabel", {
			Name = "Description",
			Size = UDim2.new(1, 0, 0, 16),
			Position = UDim2.fromOffset(0, 20),
			BackgroundTransparency = 1,
			Font = Theme.Fonts.Small,
			TextSize = 12,
			TextColor3 = Theme.Colors.TextDim,
			ThemeRoleText = "TextDim",
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Text = opts.Description,
			Parent = left,
		}, nil)
	end

	local right = Util.Create("Frame", {
		Name = "Right",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(1, 0.5),
		Size = UDim2.new(0, 56, 0, 32),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = row,
	}, nil)

	if opts.Disabled then
		row.BackgroundTransparency = 0
		-- затемнение через прозрачность текста выставит сам контрол
	end

	return row, title, desc, right
end

local function MakeHandle(row: Frame, getValue: (() -> any)?, setValue: ((any, boolean?) -> ())?): any
	local handle: any = {
		Row = row,
		GetValue = function()
			if getValue then
				return getValue()
			end
			return nil
		end,
		-- Вызов вида handle:SetValue(value) передаёт handle первым аргументом,
		-- поэтому сдвигаем параметры
		SetValue = function(_, ...)
			if setValue then
				setValue(...)
			end
		end,
		SetVisible = function(visible: boolean)
			row.Visible = visible
		end,
		SetTitle = function(title: string)
			local t = row:FindFirstChild("Left", true)
			if t then
				local label = t:FindFirstChild("Title")
				if label and label:IsA("TextLabel") then
					label.Text = title
				end
			end
		end,
		Destroy = function()
			row:Destroy()
		end,
	}
	return handle
end

--// Toggle (круглый переключатель) --------------------------------------------

--- opts: { Title, Description, Default=false, Callback(bool), Disabled }
function Controls.Toggle(parent: Instance, opts: any): any
	opts = opts or {}
	local row, _, _, right = MakeRow(parent, opts, opts.Description and 48 or 36, 46)
	RegisterSearch(opts, row)

	local value = opts.Default == true
	local disabled = opts.Disabled == true

	local track = Util.Create("TextButton", {
		Name = "Track",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(1, 0.5),
		Size = UDim2.fromOffset(46, 26),
		BackgroundColor3 = value and Theme.Colors.Accent or Theme.Colors.BorderSoft,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		Parent = right,
	}, nil)
	Util.Corner(track, 999)
	Util.Stroke(track, Theme.Colors.Border, 1)

	local knob = Util.Create("Frame", {
		Name = "Knob",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = value and UDim2.new(1, -14, 0.5, 0) or UDim2.new(0, 14, 0.5, 0),
		Size = UDim2.fromOffset(20, 20),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BorderSizePixel = 0,
		Parent = track,
	}, nil)
	Util.Corner(knob, 999)
	-- лёгкая тень knob
	local knobStroke = Util.Stroke(knob, Color3.fromRGB(0, 0, 0), 1)
	knobStroke.Transparency = 0.7

	local function paint()
		if value then
			track.BackgroundColor3 = Theme.Colors.Accent
			Util.Tween(knob, 0.22, { Position = UDim2.new(1, -14, 0.5, 0) }, "Back")
		else
			track.BackgroundColor3 = Theme.Colors.BorderSoft
			Util.Tween(knob, 0.22, { Position = UDim2.new(0, 14, 0.5, 0) }, "Back")
		end
		if disabled then
			track.BackgroundTransparency = 0.4
		else
			track.BackgroundTransparency = 0
		end
	end

	local function setValue(newValue: boolean, silent: boolean?)
		value = newValue == true
		paint()
		if not silent and opts.Callback then
			opts.Callback(value)
		end
	end

	-- Живая реакция на смену акцента и темы
	OnThemeChange(row, paint)

	track.MouseButton1Click:Connect(function()
		if disabled then
			return
		end
		setValue(not value)
	end)
	-- hover-подсветка knob
	track.MouseEnter:Connect(function()
		if not disabled then
			Util.Tween(knob, 0.15, { Size = UDim2.fromOffset(22, 22) })
		end
	end)
	track.MouseLeave:Connect(function()
		Util.Tween(knob, 0.15, { Size = UDim2.fromOffset(20, 20) })
	end)

	paint()
	return MakeHandle(row, function()
		return value
	end, setValue)
end

--// Checkbox -----------------------------------------------------------------

function Controls.Checkbox(parent: Instance, opts: any): any
	opts = opts or {}
	local row, _, _, right = MakeRow(parent, opts, opts.Description and 48 or 36, 22)
	RegisterSearch(opts, row)

	local value = opts.Default == true
	local disabled = opts.Disabled == true

	local box = Util.Create("TextButton", {
		Name = "Box",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(1, 0.5),
		Size = UDim2.fromOffset(22, 22),
		BackgroundColor3 = value and Theme.Colors.Accent or Theme.Colors.Input,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		Parent = right,
	}, nil)
	Util.Corner(box, 6)
	Util.Stroke(box, Theme.Colors.Border, 1)

	local checkIcon = Icon.Create("check", 14, Color3.fromRGB(255, 255, 255), box)
	checkIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	checkIcon.Position = UDim2.fromScale(0.5, 0.5)
	checkIcon.Visible = value

	local function setValue(newValue: boolean, silent: boolean?)
		value = newValue == true
		box.BackgroundColor3 = value and Theme.Colors.Accent or Theme.Colors.Input
		checkIcon.Visible = value
		if value then
			checkIcon.Size = UDim2.fromOffset(8, 8)
			Util.Tween(checkIcon, 0.18, { Size = UDim2.fromOffset(14, 14) }, "Back")
		end
		if not silent and opts.Callback then
			opts.Callback(value)
		end
	end

	box.MouseButton1Click:Connect(function()
		if not disabled then
			setValue(not value)
		end
	end)
	OnThemeChange(row, function()
		box.BackgroundColor3 = value and Theme.Colors.Accent or Theme.Colors.Input
	end)

	return MakeHandle(row, function()
		return value
	end, setValue)
end

--// Button -------------------------------------------------------------------

--- opts: { Title/Text, Variant="Primary"|"Secondary"|"Ghost"|"Danger", Icon, Callback, Height }
function Controls.Button(parent: Instance, opts: any): any
	opts = opts or {}
	local variant = opts.Variant or "Secondary"
	local height = opts.Height or 36

	local row = Util.Create("TextButton", {
		Name = "Button",
		Size = UDim2.new(1, 0, 0, height),
		BackgroundColor3 = Theme.Colors.CardHover,
		ThemeRole = "CardHoverBg",
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Font = Theme.Fonts.Heading,
		TextSize = 13,
		TextColor3 = Theme.Colors.Text,
		ThemeRoleText = "Text",
		Text = "",
		LayoutOrder = NextOrder(parent),
		Parent = parent,
	}, nil)
	Util.Corner(row, Theme.Sizes.ControlRadius)
	Util.Stroke(row, Theme.Colors.Border, 1)

	local function paintVariant()
		if variant == "Primary" then
			row.BackgroundColor3 = Theme.Colors.Accent
			row.TextColor3 = Theme.Colors.AccentText
			Util.Stroke(row, Theme.Colors.Accent, 1)
		elseif variant == "Danger" then
			row.BackgroundColor3 = Theme.Colors.Danger
			row.TextColor3 = Color3.fromRGB(255, 255, 255)
			Util.Stroke(row, Theme.Colors.Danger, 1)
		elseif variant == "Ghost" then
			row.BackgroundTransparency = 1
			row.TextColor3 = Theme.Colors.TextDim
			Util.Stroke(row, Theme.Colors.BorderSoft, 1)
		else -- Secondary
			row.BackgroundColor3 = Theme.Colors.CardHover
			row.TextColor3 = Theme.Colors.Text
			Util.Stroke(row, Theme.Colors.Border, 1)
		end
	end
	paintVariant()
	OnThemeChange(row, paintVariant)

	-- Содержимое: иконка + текст по центру
	local content = Util.Create("Frame", {
		Name = "Content",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = row,
	}, nil)
	local layout = Util.Create("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 8),
		Parent = content,
	}, nil)
	-- использовано выше

	local iconRoot: Frame? = nil
	if opts.Icon then
		iconRoot = Icon.Create(opts.Icon, 16, row.TextColor3, content)
		iconRoot.LayoutOrder = 1
	end
	local label = Util.Create("TextLabel", {
		Name = "Label",
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Heading,
		TextSize = 13,
		TextColor3 = row.TextColor3,
		Text = opts.Title or opts.Text or "Кнопка",
		LayoutOrder = 2,
		Parent = content,
	}, nil)

	RegisterSearch(opts, row)

	local disabled = opts.Disabled == true
	if disabled then
		row.BackgroundTransparency = 0.5
	end

	row.MouseEnter:Connect(function()
		if disabled then
			return
		end
		if variant == "Primary" then
			Util.Tween(row, 0.15, { BackgroundColor3 = Theme.Colors.AccentHover })
		elseif variant == "Ghost" then
			Util.Tween(row, 0.15, { BackgroundTransparency = 0.6 })
		else
			Util.Tween(row, 0.15, { BackgroundColor3 = Theme.Colors.CardActive })
		end
	end)
	row.MouseLeave:Connect(function()
		if disabled then
			return
		end
		paintVariant()
		if variant == "Ghost" then
			row.BackgroundTransparency = 1
		end
	end)
	row.MouseButton1Down:Connect(function(input: InputObject)
		if disabled then
			return
		end
		local pos = row.AbsolutePosition
		local rel = Vector2.new(input.Position.X - pos.X, input.Position.Y - pos.Y)
		Util.Ripple(row, rel)
		Util.Tween(row, 0.08, { Size = UDim2.new(1, 0, 0, height - 2) })
	end)
	row.MouseButton1Up:Connect(function()
		if not disabled then
			Util.Tween(row, 0.12, { Size = UDim2.new(1, 0, 0, height) })
		end
	end)
	row.MouseButton1Click:Connect(function()
		if disabled then
			return
		end
		if opts.Callback then
			opts.Callback()
		end
	end)

	local handle = MakeHandle(row, function()
		return nil
	end, function() end)
	handle.SetText = function(text: string)
		label.Text = text
	end
	return handle
end

--// Slider -------------------------------------------------------------------

--- opts: { Title, Description, Min=0, Max=100, Default, Step=1, Suffix, Callback }
function Controls.Slider(parent: Instance, opts: any): any
	opts = opts or {}
	local min = opts.Min or 0
	local max = opts.Max or 100
	local step = opts.Step or 1
	local suffix = opts.Suffix or ""
	local value = opts.Default or min
	value = Util.Clamp(value, min, max)

	local row, title, _, _ = MakeRow(parent, opts, opts.Description and 64 or 52, 70)
	RegisterSearch(opts, row)

	-- Заголовок не должен заезжать под значение
	title.Size = UDim2.new(1, -74, 0, opts.Description and 18 or 20)

	-- Значение справа сверху
	local valueLabel = Util.Create("TextLabel", {
		Name = "Value",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 2),
		Size = UDim2.new(0, 66, 0, 18),
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Heading,
		TextSize = 13,
		TextColor3 = Theme.Colors.Accent,
		ThemeRoleText = "AccentBg",
		TextXAlignment = Enum.TextXAlignment.Right,
		Text = "",
		Parent = row,
	}, nil)

	local track = Util.Create("TextButton", {
		Name = "Track",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, -6),
		Size = UDim2.new(1, 0, 0, 6),
		BackgroundColor3 = Theme.Colors.BorderSoft,
		ThemeRole = "BorderSoft",
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		Parent = row,
	}, nil)
	Util.Corner(track, 999)

	local fill = Util.Create("Frame", {
		Name = "Fill",
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = Theme.Colors.Accent,
		ThemeRole = "AccentBg",
		BorderSizePixel = 0,
		Parent = track,
	}, nil)
	Util.Corner(fill, 999)
	local fillGradient = Instance.new("UIGradient")
	fillGradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Theme.Colors.Accent),
		ColorSequenceKeypoint.new(1, Theme.Colors.AccentHover),
	})
	fillGradient.Parent = fill

	local knob = Util.Create("Frame", {
		Name = "Knob",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.fromOffset(16, 16),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BorderSizePixel = 0,
		Parent = track,
	}, nil)
	Util.Corner(knob, 999)
	Util.Stroke(knob, Theme.Colors.Accent, 2)

	local function format(v: number): string
		if step >= 1 then
			return tostring(math.floor(v + 0.5)) .. suffix
		end
		return string.format("%.2f", v) .. suffix
	end

	local function paint(animate: boolean?)
		local t = (value - min) / math.max(1, max - min)
		valueLabel.Text = format(value)
		if animate then
			Util.Tween(fill, 0.15, { Size = UDim2.fromScale(t, 1) })
			Util.Tween(knob, 0.15, { Position = UDim2.fromScale(t, 0.5) })
		else
			fill.Size = UDim2.fromScale(t, 1)
			knob.Position = UDim2.fromScale(t, 0.5)
		end
	end

	local function setValue(newValue: number, silent: boolean?)
		newValue = Util.Clamp(newValue, min, max)
		if step > 0 then
			newValue = math.floor(newValue / step + 0.5) * step
			newValue = Util.Round(newValue, 2)
		end
		value = newValue
		paint(true)
		if not silent and opts.Callback then
			opts.Callback(value)
		end
	end

	local dragging = false
	local function valueFromInput(input: InputObject): number
		local pos = track.AbsolutePosition
		local size = track.AbsoluteSize.X
		if size <= 0 then
			return value
		end
		local t = Util.Clamp((input.Position.X - pos.X) / size, 0, 1)
		return min + t * (max - min)
	end

	track.MouseButton1Down:Connect(function(input: InputObject)
		dragging = true
		setValue(valueFromInput(input))
	end)
	UserInputService.InputChanged:Connect(function(input: InputObject)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			setValue(valueFromInput(input))
		end
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)

	-- Живая перекраска заливки, градиента и обводки ползунка
	OnThemeChange(row, function()
		fill.BackgroundColor3 = Theme.Colors.Accent
		fillGradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Theme.Colors.Accent),
			ColorSequenceKeypoint.new(1, Theme.Colors.AccentHover),
		})
		for _, child in knob:GetChildren() do
			if child:IsA("UIStroke") then
				child.Color = Theme.Colors.Accent
			end
		end
		valueLabel.TextColor3 = Theme.Colors.Accent
		track.BackgroundColor3 = Theme.Colors.BorderSoft
	end)

	paint(false)
	return MakeHandle(row, function()
		return value
	end, setValue)
end

--// Dropdown -----------------------------------------------------------------

--- opts: { Title, Description, Options={...}, Default, Callback(value, index) }
function Controls.Dropdown(parent: Instance, opts: any): any
	opts = opts or {}
	local options: { string } = opts.Options or {}
	local selectedIndex = 1
	if opts.Default then
		for i, option in options do
			if option == opts.Default then
				selectedIndex = i
				break
			end
		end
	elseif type(opts.Default) == "number" then
		selectedIndex = Util.Clamp(opts.Default, 1, #options)
	end

	local row, _, _, right = MakeRow(parent, opts, opts.Description and 52 or 40, 150)
	RegisterSearch(opts, row)
	right.Size = UDim2.new(0, 150, 0, 32)

	local button = Util.Create("TextButton", {
		Name = "Button",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Theme.Colors.Input,
		ThemeRole = "InputBg",
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		Parent = right,
	}, nil)
	Util.Corner(button, Theme.Sizes.ControlRadius)
	Util.Stroke(button, Theme.Colors.Border, 1)

	local label = Util.Create("TextLabel", {
		Name = "Label",
		Size = UDim2.new(1, -36, 1, 0),
		Position = UDim2.fromOffset(10, 0),
		BackgroundTransparency = 1,
		Font = Theme.Fonts.BodyMedium,
		TextSize = 13,
		TextColor3 = Theme.Colors.Text,
		ThemeRoleText = "Text",
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = options[selectedIndex] or "—",
		Parent = button,
	}, nil)

	local chevron = Icon.Create("chevron", 14, Theme.Colors.TextDim, button)
	chevron.AnchorPoint = Vector2.new(1, 0.5)
	chevron.Position = UDim2.new(1, -8, 0.5, 0)

	-- Выпадающий список (поверх всего, внутри ScreenGui окна)
	local list: Frame? = nil
	local open = false

	local function closeList()
		if not open then
			return
		end
		open = false
		Util.Tween(chevron, 0.15, { Rotation = 0 })
		if list then
			local l = list
			list = nil
			Util.Tween(l, 0.15, { Size = UDim2.new(1, 0, 0, 0), BackgroundTransparency = 1 })
			task.delay(0.16, function()
				l:Destroy()
			end)
		end
	end

	local function openList()
		if open then
			closeList()
			return
		end
		open = true
		Util.Tween(chevron, 0.15, { Rotation = 180 })
		local gui = row:FindFirstAncestorOfClass("ScreenGui")
		list = Util.Create("Frame", {
			Name = "DropdownList",
			AnchorPoint = Vector2.new(0, 0),
			Position = UDim2.fromOffset(button.AbsolutePosition.X, button.AbsolutePosition.Y + 36),
			Size = UDim2.new(0, button.AbsoluteSize.X, 0, 0),
			BackgroundColor3 = Theme.Colors.Card,
			ThemeRole = "CardBg",
			BorderSizePixel = 0,
			ClipsDescendants = true,
			ZIndex = 300,
			Parent = gui,
		}, nil)
		Util.Corner(list, Theme.Sizes.ControlRadius)
		Util.Stroke(list, Theme.Colors.Border, 1)
		Util.Pad(list, 4, 4, 4, 4)
		Util.Create("UIListLayout", {
			Padding = UDim.new(0, 2),
			Parent = list,
		}, nil)

		for i, option in options do
			local isSelected = i == selectedIndex
			local item = Util.Create("TextButton", {
				Name = "Option",
				Size = UDim2.new(1, 0, 0, 30),
				BackgroundColor3 = isSelected and Theme.Colors.Accent or Theme.Colors.Card,
				BorderSizePixel = 0,
				AutoButtonColor = false,
				Font = Theme.Fonts.BodyMedium,
				TextSize = 13,
				TextColor3 = isSelected and Color3.fromRGB(255, 255, 255) or Theme.Colors.Text,
				TextXAlignment = Enum.TextXAlignment.Left,
				Text = "  " .. option,
				ZIndex = 301,
				Parent = list,
			}, nil)
			Util.Corner(item, 6)
			item.MouseEnter:Connect(function()
				if i ~= selectedIndex then
					item.BackgroundColor3 = Theme.Colors.CardHover
				end
			end)
			item.MouseLeave:Connect(function()
				if i ~= selectedIndex then
					item.BackgroundColor3 = Theme.Colors.Card
				end
			end)
			item.MouseButton1Click:Connect(function()
				selectedIndex = i
				label.Text = option
				closeList()
				if opts.Callback then
					opts.Callback(option, i)
				end
			end)
		end

		local targetHeight = math.min(#options * 32 + 8, 220)
		Util.Tween(list, 0.2, { Size = UDim2.new(0, button.AbsoluteSize.X, 0, targetHeight) }, "Quad")
	end

	button.MouseButton1Click:Connect(openList)
	-- Закрытие по клику вне списка
	UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		if not open or processed then
			return
		end
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		local pos = input.Position
		local inside = false
		if button.AbsolutePosition.X <= pos.X and pos.X <= button.AbsolutePosition.X + button.AbsoluteSize.X
			and button.AbsolutePosition.Y <= pos.Y and pos.Y <= button.AbsolutePosition.Y + button.AbsoluteSize.Y then
			inside = true
		end
		if list and list.AbsolutePosition.X <= pos.X and pos.X <= list.AbsolutePosition.X + list.AbsoluteSize.X
			and list.AbsolutePosition.Y <= pos.Y and pos.Y <= list.AbsolutePosition.Y + list.AbsoluteSize.Y then
			inside = true
		end
		if not inside then
			closeList()
		end
	end)

	local function setValue(newValue: any, silent: boolean?)
		if type(newValue) == "number" then
			selectedIndex = Util.Clamp(newValue, 1, #options)
		else
			for i, option in options do
				if option == newValue then
					selectedIndex = i
					break
				end
			end
		end
		label.Text = options[selectedIndex] or "—"
		if not silent and opts.Callback then
			opts.Callback(options[selectedIndex], selectedIndex)
		end
	end

	return MakeHandle(row, function()
		return options[selectedIndex]
	end, setValue)
end

--// Keybind ------------------------------------------------------------------

--- opts: { Title, Description, Default=Enum.KeyCode, Callback(keyCode) }
function Controls.Keybind(parent: Instance, opts: any): any
	opts = opts or {}
	local row, _, _, right = MakeRow(parent, opts, opts.Description and 52 or 40, 130)
	RegisterSearch(opts, row)
	right.Size = UDim2.new(0, 130, 0, 32)

	local keyCode: Enum.KeyCode? = opts.Default
	local listening = false

	local button = Util.Create("TextButton", {
		Name = "Button",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Theme.Colors.Input,
		ThemeRole = "InputBg",
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Font = Theme.Fonts.Heading,
		TextSize = 12,
		TextColor3 = Theme.Colors.Text,
		ThemeRoleText = "Text",
		Text = keyCode and keyCode.Name or "Не назначено",
		Parent = right,
	}, nil)
	Util.Corner(button, Theme.Sizes.ControlRadius)
	Util.Stroke(button, Theme.Colors.Border, 1)

	local function paint()
		if listening then
			button.Text = "..."
			button.TextColor3 = Theme.Colors.Accent
			Util.Stroke(button, Theme.Colors.Accent, 1)
		else
			button.Text = keyCode and keyCode.Name or "Не назначено"
			button.TextColor3 = Theme.Colors.Text
			Util.Stroke(button, Theme.Colors.Border, 1)
		end
	end

	button.MouseButton1Click:Connect(function()
		if listening then
			return
		end
		listening = true
		paint()
		local connection: RBXScriptConnection
		connection = UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
			if processed then
				return
			end
			if input.UserInputType ~= Enum.UserInputType.Keyboard then
				return
			end
			connection:Disconnect()
			listening = false
			if input.KeyCode == Enum.KeyCode.Escape then
				-- Esc — отмена, старое значение остаётся
			elseif input.KeyCode == Enum.KeyCode.Backspace then
				keyCode = nil
				if opts.Callback then
					opts.Callback(nil)
				end
			else
				keyCode = input.KeyCode
				if opts.Callback then
					opts.Callback(keyCode)
				end
			end
			paint()
		end)
	end)

	local function setValue(newValue: any, silent: boolean?)
		keyCode = newValue
		paint()
		if not silent and opts.Callback then
			opts.Callback(keyCode)
		end
	end

	return MakeHandle(row, function()
		return keyCode
	end, setValue)
end

--// TextInput ----------------------------------------------------------------

--- opts: { Title, Placeholder, Default, Callback(text) }
function Controls.TextInput(parent: Instance, opts: any): any
	opts = opts or {}
	local row, _, _, right = MakeRow(parent, opts, opts.Description and 52 or 40, 170)
	RegisterSearch(opts, row)
	right.Size = UDim2.new(0, 170, 0, 32)

	local box = Util.Create("TextBox", {
		Name = "Input",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Theme.Colors.Input,
		ThemeRole = "InputBg",
		BorderSizePixel = 0,
		Font = Theme.Fonts.Body,
		TextSize = 13,
		TextColor3 = Theme.Colors.Text,
		ThemeRoleText = "Text",
		PlaceholderText = opts.Placeholder or "Введите...",
		PlaceholderColor3 = Theme.Colors.TextFaint,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = opts.Default or "",
		ClearTextOnFocus = false,
		Parent = right,
	}, nil)
	Util.Corner(box, Theme.Sizes.ControlRadius)
	Util.Stroke(box, Theme.Colors.Border, 1)
	Util.Pad(box, 0, 0, 10, 10)

	box.Focused:Connect(function()
		Util.Stroke(box, Theme.Colors.Accent, 1)
	end)
	-- Колбэк вызывается по завершении ввода (Enter или потеря фокуса):
	-- так не дёргаем тяжёлую логику на каждом символе.
	box.FocusLost:Connect(function()
		Util.Stroke(box, Theme.Colors.Border, 1)
		if opts.Callback then
			opts.Callback(box.Text)
		end
	end)

	local function setValue(newValue: any, silent: boolean?)
		box.Text = tostring(newValue or "")
		if not silent and opts.Callback then
			opts.Callback(box.Text)
		end
	end

	return MakeHandle(row, function()
		return box.Text
	end, setValue)
end

--// ProgressBar --------------------------------------------------------------

--- opts: { Title, Description, Value=0..1, Color }
function Controls.ProgressBar(parent: Instance, opts: any): any
	opts = opts or {}
	local value = Util.Clamp(opts.Value or 0, 0, 1)
	local row, title2, _, _ = MakeRow(parent, opts, opts.Description and 56 or 44, 60)
	RegisterSearch(opts, row)
	title2.Size = UDim2.new(1, -64, 0, opts.Description and 18 or 20)

	local percent = Util.Create("TextLabel", {
		Name = "Percent",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 2),
		Size = UDim2.new(0, 60, 0, 18),
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Heading,
		TextSize = 13,
		TextColor3 = Theme.Colors.Accent,
		ThemeRoleText = "AccentBg",
		TextXAlignment = Enum.TextXAlignment.Right,
		Text = math.floor(value * 100) .. "%",
		Parent = row,
	}, nil)

	local track = Util.Create("Frame", {
		Name = "Track",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, -4),
		Size = UDim2.new(1, 0, 0, 8),
		BackgroundColor3 = Theme.Colors.BorderSoft,
		ThemeRole = "BorderSoft",
		BorderSizePixel = 0,
		Parent = row,
	}, nil)
	Util.Corner(track, 999)

	local fill = Util.Create("Frame", {
		Name = "Fill",
		Size = UDim2.fromScale(value, 1),
		BackgroundColor3 = opts.Color or Theme.Colors.Accent,
		BorderSizePixel = 0,
		Parent = track,
	}, nil)
	Util.Corner(fill, 999)
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, opts.Color or Theme.Colors.Accent),
		ColorSequenceKeypoint.new(1, (opts.Color or Theme.Colors.Accent):Lerp(Color3.fromRGB(255, 255, 255), 0.25)),
	})
	gradient.Parent = fill

	local function setValue(newValue: any, silent: boolean?)
		value = Util.Clamp(tonumber(newValue) or 0, 0, 1)
		percent.Text = math.floor(value * 100) .. "%"
		Util.Tween(fill, 0.4, { Size = UDim2.fromScale(value, 1) }, "Quad")
	end

	if not opts.Color then
		OnThemeChange(row, function()
			fill.BackgroundColor3 = Theme.Colors.Accent
			gradient.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Theme.Colors.Accent),
				ColorSequenceKeypoint.new(1, Theme.Colors.AccentHover),
			})
			percent.TextColor3 = Theme.Colors.Accent
			track.BackgroundColor3 = Theme.Colors.BorderSoft
		end)
	end

	return MakeHandle(row, function()
		return value
	end, setValue)
end

--// ColorPicker --------------------------------------------------------------

--- opts: { Title, Description, Default=Color3, Callback(color) }
function Controls.ColorPicker(parent: Instance, opts: any): any
	opts = opts or {}
	local color: Color3 = opts.Default or Theme.Colors.Accent
	local row, _, _, right = MakeRow(parent, opts, opts.Description and 64 or 52, 190)
	RegisterSearch(opts, row)
	right.Size = UDim2.new(0, 190, 0, 40)

	local preview = Util.Create("Frame", {
		Name = "Preview",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.fromOffset(40, 40),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		Parent = right,
	}, nil)
	Util.Corner(preview, 8)
	Util.Stroke(preview, Theme.Colors.Border, 1)

	local hexLabel = Util.Create("TextLabel", {
		Name = "Hex",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 48, 1, 0),
		Size = UDim2.new(0, 70, 0, 16),
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Mono,
		TextSize = 11,
		TextColor3 = Theme.Colors.TextDim,
		ThemeRoleText = "TextDim",
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = string.format("#%02X%02X%02X", math.floor(color.R * 255), math.floor(color.G * 255), math.floor(color.B * 255)),
		Parent = right,
	}, nil)

	local hueTrack = Util.Create("TextButton", {
		Name = "Hue",
		AnchorPoint = Vector2.new(0, 0),
		Position = UDim2.fromOffset(48, 4),
		Size = UDim2.new(1, -48, 0, 10),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		Parent = right,
	}, nil)
	Util.Corner(hueTrack, 999)
	local hueGradient = Instance.new("UIGradient")
	hueGradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 0, 0)),
		ColorSequenceKeypoint.new(0.17, Color3.fromRGB(255, 255, 0)),
		ColorSequenceKeypoint.new(0.33, Color3.fromRGB(0, 255, 0)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(0, 255, 255)),
		ColorSequenceKeypoint.new(0.67, Color3.fromRGB(0, 0, 255)),
		ColorSequenceKeypoint.new(0.83, Color3.fromRGB(255, 0, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 0, 0)),
	})
	hueGradient.Parent = hueTrack

	local hueKnob = Util.Create("Frame", {
		Name = "Knob",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(14, 14),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BorderSizePixel = 0,
		Parent = hueTrack,
	}, nil)
	Util.Corner(hueKnob, 999)
	Util.Stroke(hueKnob, Color3.fromRGB(0, 0, 0), 1)

	local function paint()
		preview.BackgroundColor3 = color
		hexLabel.Text = string.format("#%02X%02X%02X", math.floor(color.R * 255), math.floor(color.G * 255), math.floor(color.B * 255))
		local h, _, _ = color:ToHSV()
		hueKnob.Position = UDim2.fromScale(h, 0.5)
	end

	local dragging = false
	local function pickFromInput(input: InputObject)
		local pos = hueTrack.AbsolutePosition
		local size = hueTrack.AbsoluteSize.X
		if size <= 0 then
			return
		end
		local t = Util.Clamp((input.Position.X - pos.X) / size, 0, 1)
		local _, s, v = color:ToHSV()
		color = Color3.fromHSV(t, s, v)
		paint()
		if opts.Callback then
			opts.Callback(color)
		end
	end

	hueTrack.MouseButton1Down:Connect(function(input: InputObject)
		dragging = true
		pickFromInput(input)
	end)
	UserInputService.InputChanged:Connect(function(input: InputObject)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			pickFromInput(input)
		end
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)

	local function setValue(newValue: any, silent: boolean?)
		if typeof(newValue) == "Color3" then
			color = newValue
			paint()
			if not silent and opts.Callback then
				opts.Callback(color)
			end
		end
	end

	paint()
	return MakeHandle(row, function()
		return color
	end, setValue)
end

--// Sparkline (мини-график столбиками) ---------------------------------------

--- opts: { Title, Data={number,...}, Color, Callback? }
function Controls.Sparkline(parent: Instance, opts: any): any
	opts = opts or {}
	local data: { number } = opts.Data or { 0.3, 0.5, 0.4, 0.7, 0.6, 0.9, 0.8 }
	local row, _, _, _ = MakeRow(parent, opts, opts.Description and 84 or 72)
	RegisterSearch(opts, row)

	local chart = Util.Create("Frame", {
		Name = "Chart",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, -2),
		Size = UDim2.new(1, 0, 0, 44),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = row,
	}, nil)
	Util.Create("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
		Padding = UDim.new(0, 4),
		Parent = chart,
	}, nil)

	local function rebuild()
		for _, child in chart:GetChildren() do
			if child:IsA("Frame") then
				child:Destroy()
			end
		end
		local maxValue = math.max(table.unpack(data))
		if maxValue <= 0 then
			maxValue = 1
		end
		for i, value in data do
			local h = math.max(4, (value / maxValue) * 44)
			local isLast = i == #data
			local bar = Util.Create("Frame", {
				Name = "Bar",
				Size = UDim2.new(1 / #data, -4, 0, 0),
				BackgroundColor3 = isLast and Theme.Colors.Accent or Theme.Colors.Border,
				BorderSizePixel = 0,
				LayoutOrder = i,
				Parent = chart,
			}, nil)
			Util.Corner(bar, 3)
			-- анимация роста
			bar.Size = UDim2.new(1 / #data, -4, 0, 0)
			Util.Tween(bar, 0.35 + i * 0.03, { Size = UDim2.new(1 / #data, -4, 0, h) }, "Back")
		end
	end

	local function setValue(newData: any, silent: boolean?)
		if type(newData) == "table" then
			data = newData
			rebuild()
		end
	end

	rebuild()
	return MakeHandle(row, function()
		return data
	end, setValue)
end

--// RadioGroup / Segmented ---------------------------------------------------

--- opts: { Title, Description, Options={...}, Default, Callback(value, index) }
function Controls.Segmented(parent: Instance, opts: any): any
	opts = opts or {}
	local options: { string } = opts.Options or {}
	local selectedIndex = 1
	if opts.Default then
		for i, option in options do
			if option == opts.Default then
				selectedIndex = i
				break
			end
		end
	end

	local row, _, _, right = MakeRow(parent, opts, opts.Description and 52 or 40, math.max(120, #options * 52))
	RegisterSearch(opts, row)
	right.Size = UDim2.new(0, math.max(120, #options * 52), 0, 32)

	local container = Util.Create("Frame", {
		Name = "Segmented",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Theme.Colors.Input,
		ThemeRole = "InputBg",
		BorderSizePixel = 0,
		Parent = right,
	}, nil)
	Util.Corner(container, Theme.Sizes.ControlRadius)
	Util.Stroke(container, Theme.Colors.Border, 1)
	Util.Pad(container, 3, 3, 3, 3)
	Util.Create("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 3),
		Parent = container,
	}, nil)

	local buttons: { TextButton } = {}
	local function paint()
		for i, btn in buttons do
			if i == selectedIndex then
				btn.BackgroundColor3 = Theme.Colors.Accent
				btn.TextColor3 = Color3.fromRGB(255, 255, 255)
			else
				btn.BackgroundColor3 = Theme.Colors.Card
				btn.TextColor3 = Theme.Colors.TextDim
			end
		end
	end

	for i, option in options do
		local btn = Util.Create("TextButton", {
			Name = "Segment",
			Size = UDim2.new(1 / #options, -3, 1, 0),
			BackgroundColor3 = Theme.Colors.Card,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Font = Theme.Fonts.Heading,
			TextSize = 12,
			TextColor3 = Theme.Colors.TextDim,
			Text = option,
			LayoutOrder = i,
			Parent = container,
		}, nil)
		Util.Corner(btn, 6)
		btn.MouseButton1Click:Connect(function()
			selectedIndex = i
			paint()
			if opts.Callback then
				opts.Callback(option, i)
			end
		end)
		table.insert(buttons, btn)
	end
	paint()
	OnThemeChange(row, paint)

	local function setValue(newValue: any, silent: boolean?)
		if type(newValue) == "number" then
			selectedIndex = Util.Clamp(newValue, 1, #options)
		else
			for i, option in options do
				if option == newValue then
					selectedIndex = i
					break
				end
			end
		end
		paint()
		if not silent and opts.Callback then
			opts.Callback(options[selectedIndex], selectedIndex)
		end
	end

	return MakeHandle(row, function()
		return options[selectedIndex]
	end, setValue)
end

--// Section / Divider / Label ------------------------------------------------

--- Заголовок секции с линией.
function Controls.Section(parent: Instance, opts: any): any
	opts = opts or {}
	local row = Util.Create("Frame", {
		Name = "Section",
		Size = UDim2.new(1, 0, 0, 28),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		LayoutOrder = NextOrder(parent),
		Parent = parent,
	}, nil)
	local title = Util.Create("TextLabel", {
		Name = "Title",
		Size = UDim2.new(0, 140, 1, 0),
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Heading,
		TextSize = 12,
		TextColor3 = Theme.Colors.TextDim,
		ThemeRoleText = "TextDim",
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = string.upper(opts.Title or "Секция"),
		Parent = row,
	}, nil)
	local line = Util.Create("Frame", {
		Name = "Line",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 140, 0.5, 0),
		Size = UDim2.new(1, -140, 0, 1),
		BackgroundColor3 = Theme.Colors.BorderSoft,
		ThemeRole = "BorderSoft",
		BorderSizePixel = 0,
		Parent = row,
	}, nil)
	-- использовано выше
	-- использовано выше
	RegisterSearch(opts, row)
	return MakeHandle(row, function()
		return nil
	end, function() end)
end

function Controls.Divider(parent: Instance, opts: any): any
	opts = opts or {}
	local row = Util.Create("Frame", {
		Name = "Divider",
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = Theme.Colors.BorderSoft,
		ThemeRole = "BorderSoft",
		BorderSizePixel = 0,
		LayoutOrder = NextOrder(parent),
		Parent = parent,
	}, nil)
	return MakeHandle(row, function()
		return nil
	end, function() end)
end

--- Текстовая строка (как две строки в левой карточке макета).
--- opts: { Text, Description, Size, Color, Align, RichText }
function Controls.Label(parent: Instance, opts: any): any
	opts = opts or {}
	local row = Util.Create("Frame", {
		Name = "LabelRow",
		Size = UDim2.new(1, 0, 0, opts.Description and 40 or 22),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		LayoutOrder = NextOrder(parent),
		Parent = parent,
	}, nil)
	local label = Util.Create("TextLabel", {
		Name = "Text",
		Size = UDim2.new(1, 0, 0, opts.Description and 20 or 22),
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Body,
		TextSize = opts.Size or 13,
		TextColor3 = opts.Color or Theme.Colors.Text,
		TextXAlignment = opts.Align or Enum.TextXAlignment.Left,
		TextWrapped = true,
		Text = opts.Text or "",
		Parent = row,
	}, nil)
	if opts.Description then
		Util.Create("TextLabel", {
			Name = "Description",
			Size = UDim2.new(1, 0, 0, 18),
			Position = UDim2.fromOffset(0, 20),
			BackgroundTransparency = 1,
			Font = Theme.Fonts.Small,
			TextSize = 12,
			TextColor3 = Theme.Colors.TextDim,
			ThemeRoleText = "TextDim",
			TextXAlignment = opts.Align or Enum.TextXAlignment.Left,
			TextWrapped = true,
			Text = opts.Description,
			Parent = row,
		}, nil)
	end
	RegisterSearch(opts, row)
	local handle = MakeHandle(row, function()
		return label.Text
	end, function(newValue: any)
		label.Text = tostring(newValue or "")
	end)
	handle.SetText = function(text: string)
		label.Text = text
	end
	return handle
end

--// Avatar (своя фишка: аватар со статусом) ----------------------------------

--- opts: { Name, Status="online"|"away"|"offline", Image }
function Controls.Avatar(parent: Instance, opts: any): any
	opts = opts or {}
	local row = Util.Create("Frame", {
		Name = "AvatarRow",
		Size = UDim2.new(1, 0, 0, 44),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		LayoutOrder = NextOrder(parent),
		Parent = parent,
	}, nil)

	local avatar = Util.Create("Frame", {
		Name = "Avatar",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.fromOffset(36, 36),
		BackgroundColor3 = Theme.Colors.Accent,
		ThemeRole = "AccentBg",
		BorderSizePixel = 0,
		Parent = row,
	}, nil)
	Util.Corner(avatar, 999)
	Util.Stroke(avatar, Theme.Colors.Border, 1)

	if opts.Image then
		Util.Create("ImageLabel", {
			Name = "Photo",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Image = opts.Image,
			ScaleType = Enum.ScaleType.Crop,
			Parent = avatar,
		}, nil)
	else
		local initials = ""
		local name = opts.Name or "?"
		for word in string.gmatch(name, "%S+") do
			initials ..= string.sub(word, 1, 1)
			if #initials >= 2 then
				break
			end
		end
		Util.Create("TextLabel", {
			Name = "Initials",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Font = Theme.Fonts.Heading,
			TextSize = 14,
			TextColor3 = Color3.fromRGB(255, 255, 255),
			Text = string.upper(initials),
			Parent = avatar,
		}, nil)
	end

	local statusColor = Theme.Colors.Success
	if opts.Status == "away" then
		statusColor = Theme.Colors.Warning
	elseif opts.Status == "offline" then
		statusColor = Theme.Colors.TextFaint
	end
	local dot = Util.Create("Frame", {
		Name = "Status",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.fromScale(1, 1),
		Size = UDim2.fromOffset(12, 12),
		BackgroundColor3 = statusColor,
		BorderSizePixel = 0,
		Parent = avatar,
	}, nil)
	Util.Corner(dot, 999)
	Util.Stroke(dot, Theme.Colors.Background, 2)

	Util.Create("TextLabel", {
		Name = "Name",
		Position = UDim2.fromOffset(48, 4),
		Size = UDim2.new(1, -48, 0, 20),
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Heading,
		TextSize = 14,
		TextColor3 = Theme.Colors.Text,
		ThemeRoleText = "Text",
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = opts.Name or "Пользователь",
		Parent = row,
	}, nil)
	Util.Create("TextLabel", {
		Name = "StatusText",
		Position = UDim2.fromOffset(48, 24),
		Size = UDim2.new(1, -48, 0, 16),
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Small,
		TextSize = 12,
		TextColor3 = Theme.Colors.TextDim,
		ThemeRoleText = "TextDim",
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = opts.StatusText or (opts.Status == "online" and "В сети" or opts.Status == "away" and "Отошёл" or "Не в сети"),
		Parent = row,
	}, nil)

	RegisterSearch(opts, row)
	return MakeHandle(row, function()
		return opts.Status
	end, function() end)
end

return Controls
