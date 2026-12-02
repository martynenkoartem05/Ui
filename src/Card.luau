--!nonstrict
--[[
	Card.luau — карточка с заголовком и сворачиванием.

	Карточка из макета: прямоугольник со скруглёнными углами и тонкой
	обводкой, сверху заголовок со стрелкой вниз. Стрелка сворачивает
	тело карточки с анимацией высоты.

	API:
	  local card = page:AddCard({ Title = "Настройки", Icon = "gear", Collapsible = true })
	  card:AddToggle({...})
	  card:AddButton({...})
	  card:AddLabel({...})
	  card:SetCollapsed(true)
	  card:Destroy()
]]

local Theme = require(script.Parent.Theme)
local Util = require(script.Parent.Util)
local Icon = require(script.Parent.Icon)
local Controls = require(script.Parent.Controls)

local Card = {}
Card.__index = Card

--- Создать карточку внутри страницы (ScrollingFrame или Frame с UIListLayout).
--- opts: { Title, Icon, Collapsible=true, DefaultCollapsed=false, WidthScale=1, Window, Page }
function Card.Create(parent: Instance, opts: any): any
	opts = opts or {}
	local self: any = setmetatable({}, Card)
	self.Title = opts.Title or "Карточка"
	self.Collapsible = opts.Collapsible ~= false
	self.Collapsed = opts.DefaultCollapsed == true
	self.Controls = {}
	self.Destroyed = false

	local order = (parent:GetAttribute("UiOrder") or 0) :: number
	order += 1
	parent:SetAttribute("UiOrder", order)

	local card = Util.Create("Frame", {
		Name = "Card",
		Size = UDim2.new(opts.WidthScale or 1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Theme.Colors.Card,
		ThemeRole = "CardBg",
		BorderSizePixel = 0,
		LayoutOrder = order,
		Parent = parent,
	}, nil)
	Util.Corner(card, Theme.Sizes.CardRadius)
	Util.Stroke(card, Theme.Colors.Border, 1)
	self.Frame = card

	-- Шапка
	local header = Util.Create("TextButton", {
		Name = "Header",
		Size = UDim2.new(1, 0, 0, 42),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		Parent = card,
	}, nil)
	self.Header = header

	local hpad = Theme.Sizes.CardPadding
	Util.Pad(header, 0, 0, hpad, hpad)

	-- Иконка (если задана)
	local iconSize = 0
	local iconRoot: Frame? = nil
	if opts.Icon then
		iconRoot = Icon.Create(opts.Icon, 16, Theme.Colors.Accent, header)
		iconRoot.AnchorPoint = Vector2.new(0, 0.5)
		iconRoot.Position = UDim2.fromOffset(0, 0)
		iconSize = 16 + 8
		Theme.OnAccentChanged(function(color: Color3)
			if iconRoot then
				Icon.SetColor(iconRoot, color)
			end
		end)
	end

	local titleLabel = Util.Create("TextLabel", {
		Name = "Title",
		Position = UDim2.fromOffset(iconSize, 0),
		Size = UDim2.new(1, -(iconSize + 24), 1, 0),
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Heading,
		TextSize = 14,
		TextColor3 = Theme.Colors.Text,
		ThemeRoleText = "Text",
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = self.Title,
		Parent = header,
	}, nil)
	self.TitleLabel = titleLabel

	local chevron = Icon.Create("chevron", 16, Theme.Colors.TextDim, header)
	chevron.AnchorPoint = Vector2.new(1, 0.5)
	chevron.Position = UDim2.new(1, 0, 0.5, 0)
	self.Chevron = chevron
	if not self.Collapsible then
		chevron.Visible = false
	end

	-- Разделитель под шапкой
	local divider = Util.Create("Frame", {
		Name = "Divider",
		Size = UDim2.new(1, -Theme.Sizes.CardPadding * 2, 0, 1),
		Position = UDim2.fromOffset(Theme.Sizes.CardPadding, 42),
		BackgroundColor3 = Theme.Colors.BorderSoft,
		ThemeRole = "BorderSoft",
		BorderSizePixel = 0,
		Parent = card,
	}, nil)
	self.Divider = divider

	-- Тело
	local body = Util.Create("Frame", {
		Name = "Body",
		Position = UDim2.fromOffset(0, 42),
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Parent = card,
	}, nil)
	Util.Pad(body, 4, Theme.Sizes.CardPadding, Theme.Sizes.CardPadding, Theme.Sizes.CardPadding)
	Util.Create("UIListLayout", {
		Padding = UDim.new(0, 10),
		Parent = body,
	}, nil)
	self.Body = body

	-- Сворачивание
	local function paintCollapsed(animate: boolean?)
		if self.Collapsed then
			-- Автоматический размер выключаем: карточка должна схлопнуться до шапки
			body.AutomaticSize = Enum.AutomaticSize.None
			body.Visible = false
			divider.Visible = false
			if animate then
				Util.Tween(chevron, 0.2, { Rotation = -90 })
			else
				chevron.Rotation = -90
			end
		else
			body.AutomaticSize = Enum.AutomaticSize.Y
			body.Visible = true
			divider.Visible = true
			-- Небольшая анимация «раскрытия»
			Util.Tween(body, 0.22, { Size = UDim2.new(1, 0, 0, 0) }, "Quad")
			if animate then
				Util.Tween(chevron, 0.2, { Rotation = 0 })
			else
				chevron.Rotation = 0
			end
		end
	end

	if self.Collapsible then
		header.MouseButton1Click:Connect(function()
			self.Collapsed = not self.Collapsed
			paintCollapsed(true)
		end)
	end
	paintCollapsed(false)

	-- Hover по шапке
	header.MouseEnter:Connect(function()
		Util.Tween(titleLabel, 0.15, { TextColor3 = Theme.Colors.AccentHover })
	end)
	header.MouseLeave:Connect(function()
		Util.Tween(titleLabel, 0.15, { TextColor3 = Theme.Colors.Text })
	end)

	self._opts = opts
	self._paintCollapsed = paintCollapsed
	return self
end

function Card:SetCollapsed(collapsed: boolean, animate: boolean?)
	self.Collapsed = collapsed == true
	self._paintCollapsed(animate ~= false)
end

function Card:SetTitle(title: string)
	self.Title = title
	self.TitleLabel.Text = title
end

--- Перевести карточку в режим поиска / обратно.
--- В режиме поиска карточка без совпадений скрывается, а карточка
--- с совпадениями раскрывается, чтобы найденные строки были видны.
function Card:SetSearchState(searching: boolean, hasMatches: boolean)
	if searching then
		if hasMatches and self.Collapsed then
			if self._prevCollapsed == nil then
				self._prevCollapsed = self.Collapsed
			end
			self:SetCollapsed(false, false)
		end
		self.Frame.Visible = hasMatches
	else
		self.Frame.Visible = true
		if self._prevCollapsed ~= nil then
			self:SetCollapsed(self._prevCollapsed, false)
			self._prevCollapsed = nil
		end
	end
end

function Card:SetVisible(visible: boolean)
	self.Frame.Visible = visible
end

function Card:Destroy()
	self.Destroyed = true
	self.Frame:Destroy()
end

--// Методы добавления контролов (делегируют в Controls) ----------------------

local function withContext(self: any, opts: any): any
	opts = opts or {}
	if opts.Window == nil then
		opts.Window = self._opts.Window
	end
	if opts.Page == nil then
		opts.Page = self._opts.Page
	end
	return opts
end

function Card:AddToggle(opts: any): any
	local handle = Controls.Toggle(self.Body, withContext(self, opts))
	table.insert(self.Controls, handle)
	return handle
end

function Card:AddCheckbox(opts: any): any
	local handle = Controls.Checkbox(self.Body, withContext(self, opts))
	table.insert(self.Controls, handle)
	return handle
end

function Card:AddButton(opts: any): any
	local handle = Controls.Button(self.Body, withContext(self, opts))
	table.insert(self.Controls, handle)
	return handle
end

function Card:AddSlider(opts: any): any
	local handle = Controls.Slider(self.Body, withContext(self, opts))
	table.insert(self.Controls, handle)
	return handle
end

function Card:AddDropdown(opts: any): any
	local handle = Controls.Dropdown(self.Body, withContext(self, opts))
	table.insert(self.Controls, handle)
	return handle
end

function Card:AddKeybind(opts: any): any
	local handle = Controls.Keybind(self.Body, withContext(self, opts))
	table.insert(self.Controls, handle)
	return handle
end

function Card:AddTextInput(opts: any): any
	local handle = Controls.TextInput(self.Body, withContext(self, opts))
	table.insert(self.Controls, handle)
	return handle
end

function Card:AddProgressBar(opts: any): any
	local handle = Controls.ProgressBar(self.Body, withContext(self, opts))
	table.insert(self.Controls, handle)
	return handle
end

function Card:AddColorPicker(opts: any): any
	local handle = Controls.ColorPicker(self.Body, withContext(self, opts))
	table.insert(self.Controls, handle)
	return handle
end

function Card:AddSparkline(opts: any): any
	local handle = Controls.Sparkline(self.Body, withContext(self, opts))
	table.insert(self.Controls, handle)
	return handle
end

function Card:AddSegmented(opts: any): any
	local handle = Controls.Segmented(self.Body, withContext(self, opts))
	table.insert(self.Controls, handle)
	return handle
end

function Card:AddSection(opts: any): any
	local handle = Controls.Section(self.Body, withContext(self, opts))
	table.insert(self.Controls, handle)
	return handle
end

function Card:AddDivider(opts: any): any
	local handle = Controls.Divider(self.Body, withContext(self, opts))
	table.insert(self.Controls, handle)
	return handle
end

function Card:AddLabel(opts: any): any
	local handle = Controls.Label(self.Body, withContext(self, opts))
	table.insert(self.Controls, handle)
	return handle
end

function Card:AddAvatar(opts: any): any
	local handle = Controls.Avatar(self.Body, withContext(self, opts))
	table.insert(self.Controls, handle)
	return handle
end

return Card
