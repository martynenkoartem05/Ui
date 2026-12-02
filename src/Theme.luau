--!nonstrict
--[[
	Theme.luau — дизайн-токены NOVA UI

	Все цвета, шрифты и размеры живут в одном месте.
	Компоненты читают цвета через Theme.Colors и подписываются
	на Theme.OnAccentChanged / Theme.OnThemeChanged, поэтому
	смена акцента и темы применяется ко всем уже созданным
	элементам без пересоздания окна.

	Роли (ThemeRole) — способ «живой» перекраски:
	каждый элемент, созданный через Util.Create с полем ThemeRole,
	регистрируется здесь. При смене темы все зарегистрированные
	экземпляры перекрашиваются автоматически.
]]

local Theme = {}

--// Цвета по умолчанию (тёмный синий, как в макете)
Theme.Colors = {
	-- Фон окна: очень тёмный синий
	Background = Color3.fromRGB(7, 11, 22),
	-- Фон сайдбара / верхней полосы (чуть темнее окна)
	Chrome = Color3.fromRGB(9, 14, 28),
	-- Карточки: чуть светлее фона
	Card = Color3.fromRGB(16, 24, 46),
	CardHover = Color3.fromRGB(22, 32, 58),
	CardActive = Color3.fromRGB(26, 38, 68),
	-- Поля ввода
	Input = Color3.fromRGB(12, 19, 38),
	InputHover = Color3.fromRGB(16, 25, 48),
	-- Акцент: яркий синий
	Accent = Color3.fromRGB(46, 116, 255),
	AccentHover = Color3.fromRGB(78, 142, 255),
	AccentPress = Color3.fromRGB(30, 96, 230),
	AccentSoft = Color3.fromRGB(46, 116, 255), -- используется с прозрачностью
	AccentText = Color3.fromRGB(255, 255, 255),
	-- Текст: светло-голубой
	Text = Color3.fromRGB(205, 225, 255),
	TextDim = Color3.fromRGB(125, 148, 190),
	TextFaint = Color3.fromRGB(85, 105, 145),
	-- Тонкие обводки
	Border = Color3.fromRGB(38, 56, 98),
	BorderSoft = Color3.fromRGB(28, 42, 76),
	-- Состояния
	Success = Color3.fromRGB(52, 199, 123),
	Warning = Color3.fromRGB(255, 176, 32),
	Danger = Color3.fromRGB(255, 84, 84),
	Info = Color3.fromRGB(46, 116, 255),
	-- Тень / оверлей
	Shadow = Color3.fromRGB(0, 0, 0),
	Overlay = Color3.fromRGB(3, 5, 12),
}

-- Пресеты тем: имя -> таблица переопределений Colors
Theme.Presets = {
	Midnight = {}, -- по умолчанию (Colors выше)
	Abyss = {
		Background = Color3.fromRGB(4, 7, 14),
		Chrome = Color3.fromRGB(6, 10, 20),
		Card = Color3.fromRGB(11, 17, 32),
		CardHover = Color3.fromRGB(16, 24, 44),
		Input = Color3.fromRGB(8, 13, 26),
		Border = Color3.fromRGB(26, 40, 72),
		BorderSoft = Color3.fromRGB(20, 30, 56),
		Text = Color3.fromRGB(190, 212, 245),
		TextDim = Color3.fromRGB(110, 132, 172),
	},
	Graphite = {
		Background = Color3.fromRGB(14, 14, 18),
		Chrome = Color3.fromRGB(18, 18, 24),
		Card = Color3.fromRGB(26, 26, 34),
		CardHover = Color3.fromRGB(34, 34, 44),
		Input = Color3.fromRGB(20, 20, 28),
		Border = Color3.fromRGB(52, 52, 66),
		BorderSoft = Color3.fromRGB(40, 40, 52),
		Text = Color3.fromRGB(225, 230, 240),
		TextDim = Color3.fromRGB(150, 158, 175),
		TextFaint = Color3.fromRGB(105, 112, 130),
	},
	Violet = {
		Background = Color3.fromRGB(12, 8, 24),
		Chrome = Color3.fromRGB(16, 11, 30),
		Card = Color3.fromRGB(24, 16, 46),
		CardHover = Color3.fromRGB(32, 22, 60),
		Input = Color3.fromRGB(18, 12, 36),
		Border = Color3.fromRGB(58, 40, 104),
		BorderSoft = Color3.fromRGB(44, 30, 80),
		Text = Color3.fromRGB(222, 210, 255),
		TextDim = Color3.fromRGB(150, 132, 195),
		Accent = Color3.fromRGB(139, 92, 246),
		AccentHover = Color3.fromRGB(160, 115, 255),
		AccentPress = Color3.fromRGB(118, 74, 220),
	},
}

Theme.Fonts = {
	Title = Enum.Font.GothamBlack,
	Heading = Enum.Font.GothamBold,
	Body = Enum.Font.Gotham,
	BodyMedium = Enum.Font.GothamMedium,
	Small = Enum.Font.Gotham,
	Mono = Enum.Font.Code,
}

-- Размеры / сетка
Theme.Sizes = {
	WindowRadius = 14,
	CardRadius = 12,
	ControlRadius = 8,
	InputRadius = 10,
	SidebarWidth = 178,
	TopBarHeight = 56,
	StatusHeight = 30,
	WindowPadding = 14,
	CardPadding = 14,
	Gap = 12,
	TabHeight = 36,
	ControlHeight = 36,
	Stroke = 1,
}

Theme.CurrentTheme = "Midnight"

--// Реестр ролей для живой перекраски
-- role -> { [instance] = kind } где kind = "bg" | "text" | "stroke" | "image"
local _registry: { [string]: { [Instance]: string } } = {}
local _accentListeners: { [number]: (Color3) -> () } = {}
local _themeListeners: { [number]: (string) -> () } = {}
local _nextListenerId = 0

local ROLE_COLOR: { [string]: string } = {
	WindowBg = "Background",
	ChromeBg = "Chrome",
	CardBg = "Card",
	CardHoverBg = "CardHover",
	InputBg = "Input",
	AccentBg = "Accent",
	AccentHoverBg = "AccentHover",
	Text = "Text",
	TextDim = "TextDim",
	TextFaint = "TextFaint",
	Border = "Border",
	BorderSoft = "BorderSoft",
	Success = "Success",
	Warning = "Warning",
	Danger = "Danger",
	Info = "Info",
	White = "AccentText",
}

function Theme.Register(instance: Instance, role: string, kind: string?)
	if not instance or not role then
		return
	end
	kind = kind or "bg"
	if not _registry[role] then
		_registry[role] = {}
	end
	_registry[role][instance] = kind
	-- Авто-отписка при уничтожении
	instance.Destroying:Connect(function()
		if _registry[role] then
			_registry[role][instance] = nil
		end
	end)
	Theme._Paint(instance, role, kind)
end

function Theme._Paint(instance: Instance, role: string, kind: string)
	local colorKey = ROLE_COLOR[role]
	if not colorKey then
		return
	end
	local color = Theme.Colors[colorKey]
	if kind == "text" then
		(instance :: TextLabel).TextColor3 = color
	elseif kind == "stroke" then
		(instance :: UIStroke).Color = color
	elseif kind == "image" then
		(instance :: ImageLabel).ImageColor3 = color
	else
		(instance :: GuiObject).BackgroundColor3 = color
	end
end

function Theme._RepaintAll()
	for role, instances in _registry do
		for instance, kind in instances do
			if instance.Parent ~= nil then
				Theme._Paint(instance, role, kind)
			end
		end
	end
end

function Theme.OnAccentChanged(callback: (Color3) -> ()): () -> ()
	_nextListenerId += 1
	local id = _nextListenerId
	_accentListeners[id] = callback
	return function()
		_accentListeners[id] = nil
	end
end

function Theme.OnThemeChanged(callback: (string) -> ()): () -> ()
	_nextListenerId += 1
	local id = _nextListenerId
	_themeListeners[id] = callback
	return function()
		_themeListeners[id] = nil
	end
end

--- Сменить акцентный цвет. Все элементы с ролью Accent* перекрасятся сами.
function Theme.SetAccent(color: Color3)
	Theme.Colors.Accent = color
	Theme.Colors.AccentSoft = color
	Theme.Colors.AccentHover = color:Lerp(Color3.fromRGB(255, 255, 255), 0.18)
	Theme.Colors.AccentPress = color:Lerp(Color3.fromRGB(0, 0, 0), 0.18)
	Theme._RepaintAll()
	for _, callback in _accentListeners do
		task.spawn(callback, color)
	end
end

--- Применить пресет темы по имени. Возвращает true, если тема найдена.
function Theme.SetTheme(name: string): boolean
	local preset = Theme.Presets[name]
	if not preset then
		return false
	end
	-- Сброс к дефолту, затем наложение пресета
	local defaults = {
		Background = Color3.fromRGB(7, 11, 22),
		Chrome = Color3.fromRGB(9, 14, 28),
		Card = Color3.fromRGB(16, 24, 46),
		CardHover = Color3.fromRGB(22, 32, 58),
		CardActive = Color3.fromRGB(26, 38, 68),
		Input = Color3.fromRGB(12, 19, 38),
		InputHover = Color3.fromRGB(16, 25, 48),
		Accent = Color3.fromRGB(46, 116, 255),
		AccentHover = Color3.fromRGB(78, 142, 255),
		AccentPress = Color3.fromRGB(30, 96, 230),
		AccentSoft = Color3.fromRGB(46, 116, 255),
		Text = Color3.fromRGB(205, 225, 255),
		TextDim = Color3.fromRGB(125, 148, 190),
		TextFaint = Color3.fromRGB(85, 105, 145),
		Border = Color3.fromRGB(38, 56, 98),
		BorderSoft = Color3.fromRGB(28, 42, 76),
	}
	for key, value in defaults do
		Theme.Colors[key] = value
	end
	for key, value in preset do
		Theme.Colors[key] = value
	end
	Theme.CurrentTheme = name
	Theme._RepaintAll()
	for _, callback in _themeListeners do
		task.spawn(callback, name)
	end
	return true
end

--- Цвет акцента, смешанный с фоном: имитация прозрачности для подсветки.
--- @param amount 0..1 — насколько сильно примешивать фон
function Theme.AccentSoft(amount: number): Color3
	return Theme.Colors.Accent:Lerp(Theme.Colors.Chrome, math.clamp(amount, 0, 1))
end

--- Акцент с прозрачностью: удобно для UIStroke / заливок.
function Theme.WithAlpha(color: Color3, transparency: number): Color3
	return color:Lerp(Theme.Colors.Background, math.clamp(transparency, 0, 1))
end

return Theme
