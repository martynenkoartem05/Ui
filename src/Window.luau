--!nonstrict
--[[
	Window.luau — главное окно библиотеки.

	Структура (как в макете):
	  ┌──────────┬───────────────────────────────────┐
	  │ Sidebar  │ TopBar (поиск + кнопки окна)      │
	  │ (вкладки)├───────────────────────────────────┤
	  │          │ Main (страницы с карточками)      │
	  ├──────────┴───────────────────────────────────┤
	  │ StatusBar (статус по центру, иконка 4 стрелок)│
	  └──────────────────────────────────────────────┘

	Свои фишки:
	  • перетаскивание за верхнюю полосу и сайдбар, ресайз за уголок
	  • живой поиск по всем вкладкам (фильтр + счётчик на вкладке)
	  • командная палитра Ctrl+K, уведомления, живые часы и FPS
	  • смена акцента точками в сайдбаре, темы, сохранение конфига
]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local Theme = require(script.Parent.Theme)
local Util = require(script.Parent.Util)
local Icon = require(script.Parent.Icon)
local Card = require(script.Parent.Card)
local Notification = require(script.Parent.Notification)
local Palette = require(script.Parent.Palette)

local Window = {}
Window.__index = Window

--// Страница вкладки ---------------------------------------------------------

local Page = {}
Page.__index = Page

function Page.Create(window: any, tab: any, columns: number): any
	local self: any = setmetatable({}, Page)
	self.Window = window
	self.Tab = tab
	self.ColumnsCount = columns or 1
	self.Cards = {}
	self.Columns = {}
	self._nextColumn = 1

	local scroll = Util.Create("ScrollingFrame", {
		Name = "Page_" .. tab.Id,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = Theme.Colors.Border,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		Visible = false,
		Parent = window.PagesContainer,
	}, nil)
	self.Frame = scroll

	local content = Util.Create("Frame", {
		Name = "Content",
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = scroll,
	}, nil)
	content:SetAttribute("NovaContent", true)
	-- Освобождаем место под полосу прокрутки, чтобы не появлялся горизонтальный скролл
	content.Size = UDim2.new(1, -4, 0, 0)
	Util.Pad(content, Theme.Sizes.WindowPadding, Theme.Sizes.WindowPadding, Theme.Sizes.WindowPadding, Theme.Sizes.WindowPadding + 4)
	Util.Create("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Top,
		Padding = UDim.new(0, Theme.Sizes.Gap),
		Parent = content,
	}, nil)
	self.Content = content

	-- Пустое состояние поиска
	local empty = Util.Create("TextLabel", {
		Name = "Empty",
		Position = UDim2.fromOffset(0, 40),
		Size = UDim2.new(1, 0, 0, 60),
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Body,
		TextSize = 13,
		TextColor3 = Theme.Colors.TextDim,
		ThemeRoleText = "TextDim",
		Text = "Ничего не найдено",
		Visible = false,
		Parent = scroll,
	}, nil)
	self.EmptyLabel = empty

	self:_BuildColumns()
	return self
end

function Page:_BuildColumns()
	for _, col in self.Columns do
		col:Destroy()
	end
	self.Columns = {}
	for i = 1, self.ColumnsCount do
		local width = self.ColumnsCount == 1 and UDim2.new(1, 0, 0, 0) or UDim2.new(0.5, -Theme.Sizes.Gap / 2, 0, 0)
		local col = Util.Create("Frame", {
			Name = "Column" .. i,
			Size = width,
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			LayoutOrder = i,
			Parent = self.Content,
		}, nil)
		Util.Create("UIListLayout", {
			Padding = UDim.new(0, Theme.Sizes.Gap),
			Parent = col,
		}, nil)
		table.insert(self.Columns, col)
	end
	self._nextColumn = 1
end

function Page:SetColumns(count: number)
	if count == self.ColumnsCount then
		return
	end
	-- Сохраняем карточки по порядку и перераспределяем
	local frames: { Frame } = {}
	for _, card in self.Cards do
		table.insert(frames, card.Frame)
		card.Frame.Parent = self.Frame -- временно, чтобы не уничтожить при удалении колонок
	end
	self.ColumnsCount = count
	self:_BuildColumns()
	for i, frame in frames do
		local col = self.Columns[((i - 1) % count) + 1]
		frame.Parent = col
		frame.LayoutOrder = i
	end
end

--- Добавить карточку. opts.Column — номер колонки (1..N), по умолчанию round-robin.
function Page:AddCard(opts: any): any
	opts = opts or {}
	local colIndex = opts.Column or self._nextColumn
	colIndex = Util.Clamp(colIndex, 1, self.ColumnsCount)
	self._nextColumn = (colIndex % self.ColumnsCount) + 1
	opts.Window = self.Window
	opts.Page = self
	local card = Card.Create(self.Columns[colIndex], opts)
	table.insert(self.Cards, card)
	self.EmptyLabel.Visible = false
	return card
end

--- Обновить подпись пустого состояния (нет карточек / нет совпадений).
function Page:RefreshEmpty(query: string?, matchCount: number?)
	local hasCards = #self.Cards > 0
	if query and query ~= "" then
		self.EmptyLabel.Visible = (matchCount or 0) == 0
		self.EmptyLabel.Text = "Ничего не найдено по запросу «" .. query .. "»"
	else
		self.EmptyLabel.Visible = not hasCards
		self.EmptyLabel.Text = "На этой вкладке пока нет карточек"
	end
end

-- Алиас
function Page:CreateCard(opts: any): any
	return self:AddCard(opts)
end

function Page:SetVisible(visible: boolean)
	self.Frame.Visible = visible
end

--// Вкладка ------------------------------------------------------------------

local Tab = {}
Tab.__index = Tab

function Tab.Create(window: any, opts: any): any
	local self: any = setmetatable({}, Tab)
	self.Window = window
	self.Id = opts.Id or ("tab" .. (#window.Tabs + 1))
	self.Title = opts.Title or self.Id
	self.IconName = opts.Icon or "dot"
	self.BadgeValue = opts.Badge or 0
	self.UserBadge = opts.Badge or 0
	self.Keywords = opts.Keywords or ""

	local button = Util.Create("TextButton", {
		Name = "Tab_" .. self.Id,
		Size = UDim2.new(1, 0, 0, Theme.Sizes.TabHeight),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		LayoutOrder = #window.Tabs + 1,
		Parent = window.TabsContainer,
	}, nil)
	Util.Corner(button, Theme.Sizes.ControlRadius)
	self.Button = button

	-- Вертикальная полоска-индикатор слева (как в макете)
	local indicator = Util.Create("Frame", {
		Name = "Indicator",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromOffset(0, Theme.Sizes.TabHeight / 2),
		Size = UDim2.fromOffset(3, 20),
		BackgroundColor3 = Theme.Colors.Accent,
		ThemeRole = "AccentBg",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = button,
	}, nil)
	Util.Corner(indicator, 999)
	self.Indicator = indicator

	local iconRoot = Icon.Create(self.IconName, 16, Theme.Colors.TextDim, button)
	iconRoot.Position = UDim2.fromOffset(14, 10)
	self.IconRoot = iconRoot

	local title = Util.Create("TextLabel", {
		Name = "Title",
		Position = UDim2.fromOffset(38, 0),
		Size = UDim2.new(1, -64, 1, 0),
		BackgroundTransparency = 1,
		Font = Theme.Fonts.BodyMedium,
		TextSize = 13,
		TextColor3 = Theme.Colors.TextDim,
		ThemeRoleText = "TextDim",
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = self.Title,
		Parent = button,
	}, nil)
	self.TitleLabel = title

	local badge = Util.Create("Frame", {
		Name = "Badge",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.fromOffset(22, 18),
		BackgroundColor3 = Theme.Colors.Accent,
		ThemeRole = "AccentBg",
		BorderSizePixel = 0,
		Visible = false,
		Parent = button,
	}, nil)
	Util.Corner(badge, 999)
	local badgeLabel = Util.Create("TextLabel", {
		Name = "BadgeText",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Heading,
		TextSize = 11,
		TextColor3 = Color3.fromRGB(255, 255, 255),
		Text = "0",
		Parent = badge,
	}, nil)
	self.Badge = badge
	self.BadgeLabel = badgeLabel

	button.MouseButton1Click:Connect(function()
		window:SelectTab(self.Id)
	end)
	button.MouseEnter:Connect(function()
		if window.CurrentTab ~= self then
			Util.Tween(button, 0.15, { BackgroundColor3 = Theme.Colors.CardHover, BackgroundTransparency = 0.4 })
		end
	end)
	button.MouseLeave:Connect(function()
		if window.CurrentTab ~= self then
			Util.Tween(button, 0.15, { BackgroundTransparency = 1 })
		end
	end)

	self.Page = Page.Create(window, self, opts.Columns or 1)
	self:SetBadge(self.BadgeValue)
	return self
end

--- Пользовательский бейдж (счётчик поиска его не затирает).
function Tab:SetUserBadge(value: number)
	self.UserBadge = value or 0
	self:SetBadge(self.UserBadge)
end

function Tab:SetBadge(value: number)
	self.BadgeValue = value or 0
	if self.BadgeValue > 0 then
		self.Badge.Visible = true
		self.BadgeLabel.Text = value > 99 and "99+" or tostring(value)
		-- ширина под текст
		local w = value > 9 and 26 or 22
		self.Badge.Size = UDim2.fromOffset(w, 18)
	else
		self.Badge.Visible = false
	end
end

function Tab:SetActive(active: boolean)
	self.Active = active
	if active then
		self.Button.BackgroundColor3 = Theme.Colors.Accent
		self.Button.BackgroundTransparency = 0.82
		self.TitleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
		Icon.SetColor(self.IconRoot, Color3.fromRGB(255, 255, 255))
		Util.Tween(self.Indicator, 0.25, { BackgroundTransparency = 0 }, "Back")
	else
		self.Button.BackgroundTransparency = 1
		self.TitleLabel.TextColor3 = Theme.Colors.TextDim
		Icon.SetColor(self.IconRoot, Theme.Colors.TextDim)
		Util.Tween(self.Indicator, 0.2, { BackgroundTransparency = 1 })
	end
end

--- Перекраска после смены темы/акцента.
function Tab:Repaint()
	self.Badge.BackgroundColor3 = Theme.Colors.Accent
	if self.Active then
		self.Button.BackgroundColor3 = Theme.Colors.Accent
		self.Button.BackgroundTransparency = 0.82
	end
end

--// Окно ---------------------------------------------------------------------

local function GetGuiParent(opts: any): Instance
	if opts.Parent then
		return opts.Parent
	end
	local player = Players.LocalPlayer
	if player then
		local playerGui = player:FindFirstChildOfClass("PlayerGui")
		if playerGui then
			return playerGui
		end
	end
	local ok, coreGui = pcall(function()
		return game:GetService("CoreGui")
	end)
	if ok and coreGui then
		return coreGui
	end
	return game:GetService("StarterGui")
end

--- Создать окно.
--- opts: { Title, Subtitle, Size, Accent, Theme, Draggable, Resizable,
---         SearchPlaceholder, StatusText, Parent, OnClose, OnSave, OnLoad }
function Window.Create(opts: any): any
	opts = opts or {}
	local self: any = setmetatable({}, Window)
	self._opts = opts
	self.Title = opts.Title or "NOVA"
	self.Subtitle = opts.Subtitle or "CONTROL PANEL"
	self.Tabs = {}
	self.CurrentTab = nil
	self.Controls = {}
	self._config = {}
	self._commands = {}
	self.Draggable = opts.Draggable ~= false
	self.Resizable = opts.Resizable ~= false
	self.Minimizable = opts.Minimizable ~= false
	self.Destroyed = false
	self._minimized = false
	self._searchQuery = ""

	if opts.Theme then
		Theme.SetTheme(opts.Theme)
	end
	if opts.Accent then
		Theme.SetAccent(opts.Accent)
	end

	-- ScreenGui
	local guiParent = GetGuiParent(opts)
	local screenGui = Util.Create("ScreenGui", {
		Name = "NovaUi",
		ResetOnSpawn = false,
		DisplayOrder = 10,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = guiParent,
	}, nil)
	self.ScreenGui = screenGui
	-- Порядок слоёв: окно (1) < палитра (200) < уведомления (400)

	-- Окно
	local size = opts.Size or UDim2.fromOffset(760, 500)
	local windowFrame = Util.Create("Frame", {
		Name = "Window",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = opts.Position or UDim2.fromScale(0.5, 0.5),
		Size = size,
		BackgroundColor3 = Theme.Colors.Background,
		ThemeRole = "WindowBg",
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Parent = screenGui,
	}, nil)
	Util.Corner(windowFrame, Theme.Sizes.WindowRadius)
	Util.Stroke(windowFrame, Theme.Colors.Border, 1)
	self.Frame = windowFrame
	self._originalSize = size
	self._baseSize = Vector2.new(size.X.Offset, size.Y.Offset)

	-- Тень окна (полупрозрачная рамка снаружи через UIStroke нельзя,
	-- поэтому добавляем мягкий градиент по краям — лёгкий эффект глубины)
	-- (реальная тень в Roblox недоступна без ImageLabel, пропускаем)

	--// StatusBar (низ окна, на всю ширину)
	local statusBar = Util.Create("Frame", {
		Name = "StatusBar",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, 0),
		Size = UDim2.new(1, 0, 0, Theme.Sizes.StatusHeight),
		BackgroundColor3 = Theme.Colors.Chrome,
		ThemeRole = "ChromeBg",
		BorderSizePixel = 0,
		Parent = windowFrame,
	}, nil)
	self.StatusBar = statusBar
	Util.Create("Frame", {
		Name = "StatusTopLine",
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = Theme.Colors.BorderSoft,
		ThemeRole = "BorderSoft",
		BorderSizePixel = 0,
		Parent = statusBar,
	}, nil)

	-- Слева: акцентная точка + тема + версия
	local accentDot = Util.Create("Frame", {
		Name = "AccentDot",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromOffset(12, Theme.Sizes.StatusHeight / 2),
		Size = UDim2.fromOffset(8, 8),
		BackgroundColor3 = Theme.Colors.Accent,
		ThemeRole = "AccentBg",
		BorderSizePixel = 0,
		Parent = statusBar,
	}, nil)
	Util.Corner(accentDot, 999)

	local themeLabel = Util.Create("TextLabel", {
		Name = "ThemeLabel",
		Position = UDim2.fromOffset(26, 0),
		Size = UDim2.new(0, 150, 1, 0),
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Small,
		TextSize = 11,
		TextColor3 = Theme.Colors.TextFaint,
		ThemeRoleText = "TextFaint",
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = Theme.CurrentTheme .. "  •  v1.0.0",
		Parent = statusBar,
	}, nil)
	self.ThemeLabel = themeLabel
	Theme.OnThemeChanged(function(name: string)
		themeLabel.Text = name .. "  •  v1.0.0"
	end)

	-- Центр: статус (маленькая надпись по центру, как в макете)
	local statusText = Util.Create("TextLabel", {
		Name = "StatusText",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(0.5, 0, 1, 0),
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Small,
		TextSize = 11,
		TextColor3 = Theme.Colors.TextDim,
		ThemeRoleText = "TextDim",
		TextXAlignment = Enum.TextXAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = opts.StatusText or "Готово",
		Parent = statusBar,
	}, nil)
	self.StatusTextLabel = statusText

	-- Справа: часы + FPS + иконка из четырёх стрелок (ресайз)
	local clockLabel = Util.Create("TextLabel", {
		Name = "Clock",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -44, 0.5, 0),
		Size = UDim2.fromOffset(52, 20),
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Mono,
		TextSize = 11,
		TextColor3 = Theme.Colors.TextFaint,
		ThemeRoleText = "TextFaint",
		TextXAlignment = Enum.TextXAlignment.Right,
		Text = "--:--",
		Parent = statusBar,
	}, nil)
	self.ClockLabel = clockLabel

	local fpsLabel = Util.Create("TextLabel", {
		Name = "Fps",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -100, 0.5, 0),
		Size = UDim2.fromOffset(48, 20),
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Mono,
		TextSize = 11,
		TextColor3 = Theme.Colors.TextFaint,
		ThemeRoleText = "TextFaint",
		TextXAlignment = Enum.TextXAlignment.Right,
		Text = "60 FPS",
		Parent = statusBar,
	}, nil)
	self.FpsLabel = fpsLabel

	local resizeButton = Util.Create("TextButton", {
		Name = "ResizeHandle",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -6, 0.5, 0),
		Size = UDim2.fromOffset(28, 24),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		Parent = statusBar,
	}, nil)
	local expandIcon = Icon.Create("expand", 16, Theme.Colors.TextDim, resizeButton)
	expandIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	expandIcon.Position = UDim2.fromScale(0.5, 0.5)
	self.ResizeButton = resizeButton
	if not self.Resizable then
		resizeButton.Visible = false
	end

	--// Sidebar (левая узкая панель)
	local sidebar = Util.Create("Frame", {
		Name = "Sidebar",
		Size = UDim2.new(0, Theme.Sizes.SidebarWidth, 1, -Theme.Sizes.StatusHeight),
		BackgroundColor3 = Theme.Colors.Chrome,
		ThemeRole = "ChromeBg",
		BorderSizePixel = 0,
		Parent = windowFrame,
	}, nil)
	self.Sidebar = sidebar
	-- правая граница сайдбара
	Util.Create("Frame", {
		Name = "SidebarLine",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.new(0, 1, 1, 0),
		BackgroundColor3 = Theme.Colors.BorderSoft,
		ThemeRole = "BorderSoft",
		BorderSizePixel = 0,
		Parent = sidebar,
	}, nil)

	-- Крупный заголовок вверху панели
	local titleBlock = Util.Create("Frame", {
		Name = "TitleBlock",
		Size = UDim2.new(1, 0, 0, 76),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = sidebar,
	}, nil)
	self.TitleBlock = titleBlock

	local titleLabel = Util.Create("TextLabel", {
		Name = "Title",
		Position = UDim2.fromOffset(16, 14),
		Size = UDim2.new(1, -32, 0, 30),
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Title,
		TextSize = 24,
		TextColor3 = Theme.Colors.Text,
		ThemeRoleText = "Text",
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = self.Title,
		Parent = titleBlock,
	}, nil)
	self.TitleLabel = titleLabel

	-- Акцентный квадрат после заголовка
	local titleDot = Util.Create("Frame", {
		Name = "TitleDot",
		Position = UDim2.fromOffset(16 + 74, 36),
		Size = UDim2.fromOffset(7, 7),
		BackgroundColor3 = Theme.Colors.Accent,
		ThemeRole = "AccentBg",
		BorderSizePixel = 0,
		Parent = titleBlock,
	}, nil)
	Util.Corner(titleDot, 2)
	-- Держим акцентный квадрат сразу после текста заголовка
	local function alignTitleDot()
		local textBounds = titleLabel.TextBounds.X
		titleDot.Position = UDim2.fromOffset(16 + math.min(textBounds, titleLabel.AbsoluteSize.X) + 6, 36)
	end
	titleLabel:GetPropertyChangedSignal("Text"):Connect(alignTitleDot)
	titleLabel:GetPropertyChangedSignal("AbsoluteSize"):Connect(alignTitleDot)
	task.defer(alignTitleDot)

	local subtitleLabel = Util.Create("TextLabel", {
		Name = "Subtitle",
		Position = UDim2.fromOffset(16, 44),
		Size = UDim2.new(1, -32, 0, 16),
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Small,
		TextSize = 10,
		TextColor3 = Theme.Colors.TextFaint,
		ThemeRoleText = "TextFaint",
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = self.Subtitle,
		Parent = titleBlock,
	}, nil)
	self.SubtitleLabel = subtitleLabel

	-- Вкладки
	local tabsContainer = Util.Create("Frame", {
		Name = "Tabs",
		Position = UDim2.fromOffset(0, 76),
		Size = UDim2.new(1, 0, 1, -76 - 64),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = sidebar,
	}, nil)
	Util.Pad(tabsContainer, 6, 6, 10, 10)
	Util.Create("UIListLayout", {
		Padding = UDim.new(0, 4),
		Parent = tabsContainer,
	}, nil)
	self.TabsContainer = tabsContainer

	-- Футер сайдбара: точки акцента (своя фишка — быстрая смена цвета)
	local sidebarFooter = Util.Create("Frame", {
		Name = "SidebarFooter",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, 0),
		Size = UDim2.new(1, 0, 0, 64),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = sidebar,
	}, nil)
	Util.Create("Frame", {
		Name = "FooterLine",
		Size = UDim2.new(1, -20, 0, 1),
		Position = UDim2.fromOffset(10, 0),
		BackgroundColor3 = Theme.Colors.BorderSoft,
		ThemeRole = "BorderSoft",
		BorderSizePixel = 0,
		Parent = sidebarFooter,
	}, nil)
	local accentLabel = Util.Create("TextLabel", {
		Name = "AccentLabel",
		Position = UDim2.fromOffset(16, 8),
		Size = UDim2.new(1, -32, 0, 14),
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Small,
		TextSize = 10,
		TextColor3 = Theme.Colors.TextFaint,
		ThemeRoleText = "TextFaint",
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "АКЦЕНТ",
		Parent = sidebarFooter,
	}, nil)
	-- использовано выше
	local dotsRow = Util.Create("Frame", {
		Name = "AccentDots",
		Position = UDim2.fromOffset(16, 26),
		Size = UDim2.new(1, -32, 0, 20),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = sidebarFooter,
	}, nil)
	Util.Create("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 8),
		Parent = dotsRow,
	}, nil)
	local accentColors = {
		Color3.fromRGB(46, 116, 255), -- синий
		Color3.fromRGB(139, 92, 246), -- фиолетовый
		Color3.fromRGB(52, 199, 123), -- зелёный
		Color3.fromRGB(255, 176, 32), -- оранжевый
		Color3.fromRGB(255, 84, 120), -- розовый
		Color3.fromRGB(45, 212, 191), -- бирюзовый
	}
	for _, color in accentColors do
		local dot = Util.Create("TextButton", {
			Name = "AccentDot",
			Size = UDim2.fromOffset(16, 16),
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Text = "",
			Parent = dotsRow,
		}, nil)
		Util.Corner(dot, 999)
		dot.MouseButton1Click:Connect(function()
			self:SetAccent(color)
		end)
		dot.MouseEnter:Connect(function()
			Util.Tween(dot, 0.15, { Size = UDim2.fromOffset(19, 19) })
		end)
		dot.MouseLeave:Connect(function()
			Util.Tween(dot, 0.15, { Size = UDim2.fromOffset(16, 16) })
		end)
	end

	--// Main column (верхняя полоса + страницы)
	local main = Util.Create("Frame", {
		Name = "Main",
		Position = UDim2.fromOffset(Theme.Sizes.SidebarWidth, 0),
		Size = UDim2.new(1, -Theme.Sizes.SidebarWidth, 1, -Theme.Sizes.StatusHeight),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = windowFrame,
	}, nil)
	self.Main = main

	local topBar = Util.Create("Frame", {
		Name = "TopBar",
		Size = UDim2.new(1, 0, 0, Theme.Sizes.TopBarHeight),
		BackgroundColor3 = Theme.Colors.Chrome,
		ThemeRole = "ChromeBg",
		BorderSizePixel = 0,
		Parent = main,
	}, nil)
	self.TopBar = topBar
	Util.Create("Frame", {
		Name = "TopBarLine",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = Theme.Colors.BorderSoft,
		ThemeRole = "BorderSoft",
		BorderSizePixel = 0,
		Parent = topBar,
	}, nil)

	-- Поиск: длинное поле с лупой слева и крестиком справа
	local searchWrap = Util.Create("Frame", {
		Name = "SearchWrap",
		Position = UDim2.fromOffset(14, 10),
		Size = UDim2.new(1, -14 - 84, 0, 36),
		BackgroundColor3 = Theme.Colors.Input,
		ThemeRole = "InputBg",
		BorderSizePixel = 0,
		Parent = topBar,
	}, nil)
	Util.Corner(searchWrap, Theme.Sizes.InputRadius)
	Util.Stroke(searchWrap, Theme.Colors.Border, 1)
	self.SearchWrap = searchWrap

	local searchIcon = Icon.Create("search", 16, Theme.Colors.TextDim, searchWrap)
	searchIcon.Position = UDim2.fromOffset(12, 10)
	self.SearchIcon = searchIcon

	local searchBox = Util.Create("TextBox", {
		Name = "SearchBox",
		Position = UDim2.fromOffset(36, 0),
		Size = UDim2.new(1, -36 - 36, 1, 0),
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Body,
		TextSize = 13,
		TextColor3 = Theme.Colors.Text,
		ThemeRoleText = "Text",
		PlaceholderText = opts.SearchPlaceholder or "Поиск...",
		PlaceholderColor3 = Theme.Colors.TextFaint,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		Parent = searchWrap,
	}, nil)
	self.SearchBox = searchBox

	local clearButton = Util.Create("TextButton", {
		Name = "Clear",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -6, 0.5, 0),
		Size = UDim2.fromOffset(24, 24),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		Visible = false,
		Parent = searchWrap,
	}, nil)
	Util.Corner(clearButton, 999)
	local clearIcon = Icon.Create("close", 12, Theme.Colors.TextDim, clearButton)
	clearIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	clearIcon.Position = UDim2.fromScale(0.5, 0.5)
	self.ClearButton = clearButton

	local paletteHint = Util.Create("Frame", {
		Name = "PaletteHint",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.fromOffset(52, 20),
		BackgroundColor3 = Theme.Colors.Card,
		ThemeRole = "CardBg",
		BorderSizePixel = 0,
		Parent = searchWrap,
	}, nil)
	Util.Corner(paletteHint, 6)
	Util.Stroke(paletteHint, Theme.Colors.Border, 1)
	Util.Create("TextLabel", {
		Name = "HintText",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Small,
		TextSize = 10,
		TextColor3 = Theme.Colors.TextFaint,
		ThemeRoleText = "TextFaint",
		Text = "Ctrl+K",
		Parent = paletteHint,
	}, nil)
	self.PaletteHint = paletteHint

	-- Кнопки окна: свернуть / закрыть
	local minimizeButton = Util.Create("TextButton", {
		Name = "Minimize",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -42, 0.5, 0),
		Size = UDim2.fromOffset(32, 32),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		Parent = topBar,
	}, nil)
	Util.Corner(minimizeButton, 8)
	local minIcon = Icon.Create("minus", 14, Theme.Colors.TextDim, minimizeButton)
	minIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	minIcon.Position = UDim2.fromScale(0.5, 0.5)

	local closeButton = Util.Create("TextButton", {
		Name = "Close",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.fromOffset(32, 32),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		Parent = topBar,
	}, nil)
	Util.Corner(closeButton, 8)
	local closeIcon = Icon.Create("close", 14, Theme.Colors.TextDim, closeButton)
	closeIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	closeIcon.Position = UDim2.fromScale(0.5, 0.5)

	minimizeButton.MouseEnter:Connect(function()
		Util.Tween(minimizeButton, 0.15, { BackgroundColor3 = Theme.Colors.CardHover, BackgroundTransparency = 0 })
	end)
	minimizeButton.MouseLeave:Connect(function()
		Util.Tween(minimizeButton, 0.15, { BackgroundTransparency = 1 })
	end)
	closeButton.MouseEnter:Connect(function()
		Util.Tween(closeButton, 0.15, { BackgroundColor3 = Theme.Colors.Danger, BackgroundTransparency = 0 })
		Icon.SetColor(closeIcon, Color3.fromRGB(255, 255, 255))
	end)
	closeButton.MouseLeave:Connect(function()
		Util.Tween(closeButton, 0.15, { BackgroundTransparency = 1 })
		Icon.SetColor(closeIcon, Theme.Colors.TextDim)
	end)

	closeButton.MouseButton1Click:Connect(function()
		self:Hide()
		if opts.OnClose then
			opts.OnClose()
		end
	end)
	minimizeButton.MouseButton1Click:Connect(function()
		self:ToggleMinimize()
	end)

	-- Страницы
	local pagesContainer = Util.Create("Frame", {
		Name = "Pages",
		Position = UDim2.fromOffset(0, Theme.Sizes.TopBarHeight),
		Size = UDim2.new(1, 0, 1, -Theme.Sizes.TopBarHeight),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = main,
	}, nil)
	self.PagesContainer = pagesContainer

	--// Уведомления и палитра (поверх окна, в ScreenGui)
	self.Notifications = Notification.Create(windowFrame, { Width = 300, Offset = 12, ZIndex = 400 })
	self:_UpdateNotificationPos()

	self.Palette = Palette.Create(screenGui, { Window = self })
	self:RegisterCommand({ Title = "Открыть командную палитру", Hint = "Ctrl+K", Icon = "search", Keywords = "palette command", Callback = function()
		self.Palette:Open()
	end })
	self:RegisterCommand({ Title = "Показать / скрыть окно", Hint = "Toggle", Icon = "eye", Keywords = "show hide window", Callback = function()
		self:Toggle()
	end })
	self:RegisterCommand({ Title = "Тестовое уведомление", Hint = "Notify", Icon = "bell", Keywords = "test notification", Callback = function()
		self:Notify({ Title = "Тест", Text = "Уведомления работают.", Type = "success" })
	end })
	for themeName, _ in Theme.Presets do
		local name = themeName
		self:RegisterCommand({ Title = "Тема: " .. name, Hint = "Theme", Icon = "palette", Keywords = "theme color", Callback = function()
			self:SetTheme(name)
		end })
	end

	--// Поиск: события
	local applySearch = Util.Debounce(0.12, function()
		self:_ApplySearch(self.SearchBox.Text)
	end)
	searchBox:GetPropertyChangedSignal("Text"):Connect(function()
		local hasText = searchBox.Text ~= ""
		clearButton.Visible = hasText
		paletteHint.Visible = not hasText
		applySearch()
	end)
	searchBox.Focused:Connect(function()
		Util.Stroke(searchWrap, Theme.Colors.Accent, 1)
		Icon.SetColor(searchIcon, Theme.Colors.Accent)
	end)
	searchBox.FocusLost:Connect(function()
		Util.Stroke(searchWrap, Theme.Colors.Border, 1)
		Icon.SetColor(searchIcon, Theme.Colors.TextDim)
	end)
	clearButton.MouseButton1Click:Connect(function()
		searchBox.Text = ""
		searchBox:CaptureFocus()
	end)

	--// Drag / Resize
	self:_SetupDrag(topBar, titleBlock)
	self:_SetupResize(resizeButton)

	--// Горячие клавиши
	UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		if self.Destroyed then
			return
		end
		local ctrl = UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.RightControl)
		if ctrl and input.KeyCode == Enum.KeyCode.K then
			self.Palette:Toggle()
		elseif ctrl and input.KeyCode == Enum.KeyCode.F then
			searchBox:CaptureFocus()
		elseif input.KeyCode == Enum.KeyCode.Escape and not processed then
			if self.Palette.Visible then
				self.Palette:Close()
			elseif searchBox:IsFocused() then
				searchBox:ReleaseFocus()
			end
		end
	end)

	--// Перекраска вкладок и точек акцента при смене темы/акцента
	local function repaintTabs()
		for _, tab in self.Tabs do
			tab:Repaint()
		end
		accentDot.BackgroundColor3 = Theme.Colors.Accent
		titleDot.BackgroundColor3 = Theme.Colors.Accent
	end
	Theme.OnThemeChanged(repaintTabs)
	Theme.OnAccentChanged(repaintTabs)

	--// Часы и FPS
	task.spawn(function()
		while not self.Destroyed do
			local t = os.date("*t")
			clockLabel.Text = string.format("%02d:%02d", t.hour, t.min)
			task.wait(5)
		end
	end)
	local frames = 0
	local lastFpsTime = os.clock()
	RunService.RenderStepped:Connect(function()
		if self.Destroyed then
			return
		end
		frames += 1
		local now = os.clock()
		if now - lastFpsTime >= 0.5 then
			local fps = math.floor(frames / (now - lastFpsTime) + 0.5)
			fpsLabel.Text = fps .. " FPS"
			frames = 0
			lastFpsTime = now
		end
	end)

	-- Появление окна
	windowFrame.Size = UDim2.fromOffset(size.X.Offset * 0.96, size.Y.Offset * 0.96)
	Util.Tween(windowFrame, 0.3, { Size = size }, "Back")

	-- Загрузка конфига, если предоставлен OnLoad
	if opts.OnLoad then
		local ok, data = pcall(opts.OnLoad)
		if ok and data then
			if type(data) == "string" then
				local HttpService = game:GetService("HttpService")
				local decodeOk, decoded = pcall(function()
					return HttpService:JSONDecode(data)
				end)
				if decodeOk then
					self:ImportConfig(decoded)
				end
			elseif type(data) == "table" then
				self:ImportConfig(data)
			end
		end
	end

	return self
end

--// Drag / Resize ------------------------------------------------------------

function Window:_SetupDrag(handle: GuiObject, secondHandle: GuiObject?)
	if not self.Draggable then
		return
	end
	local dragging = false
	local dragStart: Vector2? = nil
	local startPos: UDim2? = nil

	local function begin(input: InputObject)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		-- Не таскать за кнопками окна и поиском
		if handle == self.TopBar then
			local pos = input.Position
			local searchPos = self.SearchWrap.AbsolutePosition
			local searchSize = self.SearchWrap.AbsoluteSize
			if pos.X >= searchPos.X and pos.X <= searchPos.X + searchSize.X and pos.Y >= searchPos.Y and pos.Y <= searchPos.Y + searchSize.Y then
				return
			end
			-- кнопки свернуть/закрыть — справа
			if pos.X >= self.TopBar.AbsolutePosition.X + self.TopBar.AbsoluteSize.X - 84 then
				return
			end
		end
		dragging = true
		dragStart = Vector2.new(input.Position.X, input.Position.Y)
		startPos = self.Frame.Position
	end

	handle.InputBegan:Connect(begin)
	if secondHandle then
		secondHandle.InputBegan:Connect(begin)
	end

	UserInputService.InputChanged:Connect(function(input: InputObject)
		if not dragging or not dragStart or not startPos then
			return
		end
		if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		local delta = Vector2.new(input.Position.X, input.Position.Y) - dragStart
		self.Frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
		self:_UpdateNotificationPos()
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
end

function Window:_SetupResize(handle: GuiObject)
	if not self.Resizable then
		return
	end
	local resizing = false
	local startMouse: Vector2? = nil
	local startSize: UDim2? = nil
	local startPos: UDim2? = nil

	handle.InputBegan:Connect(function(input: InputObject)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		resizing = true
		startMouse = Vector2.new(input.Position.X, input.Position.Y)
		startSize = self.Frame.Size
		startPos = self.Frame.Position
	end)
	UserInputService.InputChanged:Connect(function(input: InputObject)
		if not resizing or not startMouse or not startSize or not startPos then
			return
		end
		if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		local delta = Vector2.new(input.Position.X, input.Position.Y) - startMouse
		local newW = Util.Clamp(startSize.X.Offset + delta.X, 560, 1600)
		local newH = Util.Clamp(startSize.Y.Offset + delta.Y, 360, 1000)
		-- AnchorPoint 0.5: сдвигаем центр на половину дельты, чтобы левый верх стоял
		local dw = newW - startSize.X.Offset
		local dh = newH - startSize.Y.Offset
		self.Frame.Size = UDim2.fromOffset(newW, newH)
		self.Frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + dw / 2, startPos.Y.Scale, startPos.Y.Offset + dh / 2)
		self:_UpdateNotificationPos()
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			resizing = false
		end
	end)
end

--- Уведомления живут внутри окна (правый верхний угол), поэтому
--- при перемещении и ресайзе окна их позиция сохраняется автоматически.
function Window:_UpdateNotificationPos() end

--// Вкладки ------------------------------------------------------------------

--- Добавить вкладку. opts: { Id, Title, Icon, Badge, Keywords, Columns }
function Window:AddTab(opts: any): any
	opts = opts or {}
	local tab = Tab.Create(self, opts)
	table.insert(self.Tabs, tab)
	tab.Page:RefreshEmpty(nil, 0)
	if #self.Tabs == 1 then
		self:SelectTab(tab.Id)
	end
	-- Команда палитры для перехода
	self:RegisterCommand({
		Title = "Перейти: " .. tab.Title,
		Hint = "Tab",
		Icon = tab.IconName,
		Keywords = tab.Keywords,
		Callback = function()
			self:SelectTab(tab.Id)
		end,
	})
	return tab
end

function Window:SelectTab(id: string)
	local target: any = nil
	for _, tab in self.Tabs do
		if tab.Id == id then
			target = tab
			break
		end
	end
	if not target then
		return
	end
	self.CurrentTab = target
	local matches = 0
	if self._searchQuery ~= "" then
		for _, handle in self.Controls do
			if handle.Page == target.Page and handle.Row and handle.Row.Visible then
				matches += 1
			end
		end
	end
	target.Page:RefreshEmpty(self._searchQuery ~= "" and self._searchQuery or nil, matches)
	for _, tab in self.Tabs do
		local active = tab == target
		tab:SetActive(active)
		tab.Page:SetVisible(active)
	end
	self:SetStatus(target.Title)
end

function Window:GetTab(id: string): any
	for _, tab in self.Tabs do
		if tab.Id == id then
			return tab
		end
	end
	return nil
end

--// Поиск --------------------------------------------------------------------

--- Регистрация контрола для поиска (вызывается из Controls).
function Window:RegisterControl(entry: any)
	if entry.Row then
		entry.Row:SetAttribute("SearchTitle", entry.Title or "")
		entry.Row:SetAttribute("SearchTags", entry.Tags or "")
	end
	table.insert(self.Controls, entry)
end

function Window:_ApplySearch(query: string)
	self._searchQuery = query
	local q = Util.Lower(query or "")
	local hasQuery = q ~= ""

	-- Подсчёт совпадений по вкладкам
	local counts: { [string]: number } = {}
	for _, entry in self.Controls do
		local haystack = Util.Lower((entry.Title or "") .. " " .. (entry.Tags or ""))
		local match = not hasQuery or Util.FuzzyMatch(q, haystack)
		if entry.Row and entry.Row.Parent ~= nil then
			entry.Row.Visible = match
		end
		if match and entry.Page and entry.Page.Tab then
			counts[entry.Page.Tab.Id] = (counts[entry.Page.Tab.Id] or 0) + 1
		end
	end

	-- Карточки без видимых контролов скрываем при активном поиске
	for _, tab in self.Tabs do
		for _, card in tab.Page.Cards do
			if hasQuery then
				local anyVisible = false
				for _, handle in card.Controls do
					if handle.Row and handle.Row.Visible then
						anyVisible = true
						break
					end
				end
				card:SetSearchState(true, anyVisible)
			else
				card:SetSearchState(false, true)
			end
		end
		-- Пустое состояние страницы: при поиске и при отсутствии карточек
		tab.Page:RefreshEmpty(hasQuery and query or nil, counts[tab.Id] or 0)
		-- Бейдж со счётчиком совпадений (только при поиске)
		if hasQuery then
			tab:SetBadge(counts[tab.Id] or 0)
		else
			tab:SetBadge(tab.UserBadge)
		end
	end

	-- Автопереход на первую вкладку с совпадениями
	if hasQuery and self.CurrentTab and (counts[self.CurrentTab.Id] or 0) == 0 then
		for _, tab in self.Tabs do
			if (counts[tab.Id] or 0) > 0 then
				self:SelectTab(tab.Id)
				break
			end
		end
	end
end

--// Уведомления / команды / статус -------------------------------------------

function Window:Notify(opts: any)
	return self.Notifications:Notify(opts)
end

function Window:RegisterCommand(command: any)
	table.insert(self._commands, command)
	if self.Palette then
		self.Palette:RegisterCommand(command)
	end
end

function Window:SetStatus(text: string)
	self.StatusTextLabel.Text = text
end

function Window:SetTitle(title: string, subtitle: string?)
	self.Title = title
	self.TitleLabel.Text = title
	if subtitle then
		self.Subtitle = subtitle
		self.SubtitleLabel.Text = subtitle
	end
end

function Window:SetAccent(color: Color3)
	Theme.SetAccent(color)
	self:SetStatus("Акцент изменён")
end

function Window:SetTheme(name: string): boolean
	local ok = Theme.SetTheme(name)
	if ok then
		self:SetStatus("Тема: " .. name)
		self:Notify({ Title = "Тема изменена", Text = "Применена тема «" .. name .. "».", Type = "info" })
	end
	return ok
end

--// Конфиг -------------------------------------------------------------------

--- Привязать контрол к ключу конфига (для Save/Load).
function Window:RegisterConfig(key: string, handle: any)
	self._config[key] = handle
end

function Window:ExportConfig(): { [string]: any }
	local data: { [string]: any } = {}
	for key, handle in self._config do
		local ok, value = pcall(function()
			return handle:GetValue()
		end)
		if ok and value ~= nil then
			if typeof(value) == "Color3" then
				data[key] = { __color = { value.R, value.G, value.B } }
			elseif typeof(value) == "EnumItem" then
				data[key] = { __keycode = value.Name }
			else
				data[key] = value
			end
		end
	end
	return data
end

function Window:ImportConfig(data: { [string]: any })
	if type(data) ~= "table" then
		return
	end
	for key, value in data do
		local handle = self._config[key]
		if handle then
			-- Ключи, обёрнутые при экспорте ({ __color = {...} } и т.п.),
			-- разворачиваем обратно в Color3 / EnumItem
			if type(value) == "table" and value.__color then
				local c = value.__color
				value = Color3.new(c[1], c[2], c[3])
			elseif type(value) == "table" and value.__keycode then
				local ok, keyCode = pcall(function()
					return Enum.KeyCode[value.__keycode]
				end)
				value = ok and keyCode or nil
			end
			if value ~= nil then
				local okSet, err = pcall(function()
					handle:SetValue(value, true)
				end)
				if not okSet then
					warn("NOVA: не удалось применить «" .. key .. "»: " .. tostring(err))
				end
			end
		end
	end
end

function Window:SaveConfig()
	local data = self:ExportConfig()
	local HttpService = game:GetService("HttpService")
	local json = HttpService:JSONEncode(data)
	if self._opts and self._opts.OnSave then
		self._opts.OnSave(json)
	else
		self._savedConfig = json
	end
	self:SetStatus("Конфиг сохранён")
end

function Window:LoadConfig()
	if self._opts and self._opts.OnLoad then
		local data = self._opts.OnLoad()
		if type(data) == "string" then
			local HttpService = game:GetService("HttpService")
			local ok, decoded = pcall(function()
				return HttpService:JSONDecode(data)
			end)
			if ok then
				self:ImportConfig(decoded)
			end
		elseif type(data) == "table" then
			self:ImportConfig(data)
		end
	elseif self._savedConfig then
		local HttpService = game:GetService("HttpService")
		local ok, decoded = pcall(function()
			return HttpService:JSONDecode(self._savedConfig)
		end)
		if ok then
			self:ImportConfig(decoded)
		end
	end
	self:SetStatus("Конфиг загружен")
end

--// Видимость / жизненный цикл ------------------------------------------------

function Window:Show()
	self.ScreenGui.Enabled = true
	self.Frame.Visible = true
	Util.Tween(self.Frame, 0.25, { Size = self._originalSize }, "Back")
end

function Window:Hide()
	self.ScreenGui.Enabled = false
end

function Window:Toggle()
	if self.ScreenGui.Enabled then
		self:Hide()
	else
		self:Show()
	end
end

function Window:ToggleMinimize()
	if not self.Minimizable then
		return
	end
	self._minimized = not self._minimized
	if self._minimized then
		self._minSize = self.Frame.Size
		self.Main.Visible = false
		self.Sidebar.Visible = false
		Util.Tween(self.Frame, 0.25, { Size = UDim2.fromOffset(self.Frame.Size.X.Offset, Theme.Sizes.TopBarHeight + Theme.Sizes.StatusHeight) }, "Quad")
	else
		self.Main.Visible = true
		self.Sidebar.Visible = true
		Util.Tween(self.Frame, 0.25, { Size = self._minSize or self._originalSize }, "Quad")
	end
end

function Window:Destroy()
	self.Destroyed = true
	self.ScreenGui:Destroy()
end

--- Обновить набор опций (используется OnSave/OnLoad).
function Window:SetOptions(opts: any)
	self._opts = opts or {}
end

return Window
