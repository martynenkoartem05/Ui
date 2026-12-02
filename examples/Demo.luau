--!nonstrict
--[[
	Demo.luau — пример, повторяющий макет и показывающий возможности библиотеки.

	Куда положить:
	  • как LocalScript в StarterPlayerScripts / StarterGui, рядом — папка с модулями;
	  • или собрать через Rojo: default.project.json уже содержит Demo.

	Что здесь есть:
	  1. Окно с сайдбаром из 5 вкладок (первая подсвечена, у остальных тусклые).
	  2. Верхняя полоса поиска с лупой и крестиком.
	  3. Две карточки рядом: слева две строки текста, справа переключатель
	     и две кнопки с тонкой рамкой друг под другом.
	  4. Нижняя тонкая полоса: статус по центру, иконка из четырёх стрелок справа.
	  5. Свои фишки: палитра Ctrl+K, уведомления, смена акцента, сохранение конфига.
]]

local Players = game:GetService("Players")

-- Путь к библиотеке: src/init.luau (Rojo: ReplicatedStorage.NovaUi)
local Ui = require(game:GetService("ReplicatedStorage"):WaitForChild("NovaUi"))

local player = Players.LocalPlayer

--// Окно ---------------------------------------------------------------------

local window = Ui.CreateWindow({
	Title = "NOVA",
	Subtitle = "CONTROL PANEL",
	Size = UDim2.fromOffset(880, 540),
	Accent = Color3.fromRGB(46, 116, 255),
	SearchPlaceholder = "Поиск по настройкам...",
	StatusText = "Подключено  •  " .. player.Name,
})

--// Вкладки (пять, как в макете) ---------------------------------------------

local general = window:AddTab({ Id = "general", Title = "Общее", Icon = "grid", Badge = 2, Columns = 2 })
local interface = window:AddTab({ Id = "interface", Title = "Интерфейс", Icon = "palette", Columns = 2 })
local modules = window:AddTab({ Id = "modules", Title = "Модули", Icon = "layers", Columns = 2 })
local scripts = window:AddTab({ Id = "scripts", Title = "Скрипты", Icon = "cpu", Columns = 2 })
local settings = window:AddTab({ Id = "settings", Title = "Настройки", Icon = "gear", Columns = 2 })

--// Общее: две карточки рядом, как в макете -----------------------------------

local infoCard = general.Page:AddCard({
	Title = "Обзор",
	Icon = "info",
	Collapsible = true,
	Column = 1,
})
infoCard:AddLabel({
	Text = "NOVA UI — библиотека интерфейсов на Luau.",
	Size = 14,
})
infoCard:AddLabel({
	Text = "Тёмная тема, скругления и аккуратная сетка.",
	Description = "Поддержка тем, акцентов и живого поиска.",
	Size = 13,
})
infoCard:AddDivider()
infoCard:AddAvatar({
	Name = player.Name,
	Status = "online",
	StatusText = "Администратор",
})
infoCard:AddProgressBar({
	Title = "Загрузка модулей",
	Value = 0.68,
	Description = "12 из 18 модулей готовы",
})

local quickCard = general.Page:AddCard({
	Title = "Быстрые действия",
	Icon = "zap",
	Column = 2,
})
local masterToggle = quickCard:AddToggle({
	Title = "Включить интерфейс",
	Description = "Главный переключатель",
	Default = true,
	Callback = function(value: boolean)
		window:Notify({
			Title = value and "Интерфейс включён" or "Интерфейс выключен",
			Text = value and "Все модули активны." or "Модули приостановлены.",
			Type = value and "success" or "warning",
		})
	end,
})
quickCard:AddButton({
	Title = "Перезагрузить",
	Variant = "Secondary",
	Icon = "arrowRight",
	Callback = function()
		window:Notify({ Title = "Перезагрузка", Text = "Настройки перечитаны.", Type = "info" })
	end,
})
quickCard:AddButton({
	Title = "Сбросить настройки",
	Variant = "Ghost",
	Icon = "trash",
	Callback = function()
		window:Notify({ Title = "Сброс", Text = "Изменения отменены.", Type = "warning" })
	end,
})
window:RegisterConfig("master", masterToggle)

--// Общее, вторая карточка: статистика ---------------------------------------

local statsCard = general.Page:AddCard({
	Title = "Активность",
	Icon = "clock",
	Column = 1,
})
statsCard:AddSparkline({
	Title = "Запросы за неделю",
	Data = { 0.3, 0.45, 0.28, 0.62, 0.55, 0.8, 0.95 },
})
statsCard:AddSegmented({
	Title = "Период",
	Options = { "День", "Неделя", "Месяц" },
	Default = "Неделя",
})

--// Интерфейс ---------------------------------------------------------------

local themeCard = interface.Page:AddCard({ Title = "Тема", Icon = "palette", Column = 1 })

themeCard:AddDropdown({
	Title = "Тема оформления",
	Description = "Применяется сразу ко всем окнам",
	Options = { "Midnight", "Abyss", "Graphite", "Violet" },
	Default = "Midnight",
	Callback = function(value: string)
		window:SetTheme(value)
	end,
})

themeCard:AddColorPicker({
	Title = "Акцентный цвет",
	Default = Ui.Theme.Colors.Accent,
	Callback = function(color: Color3)
		Ui.SetAccent(color)
	end,
})

local themeAccent = themeCard:AddColorPicker({
	Title = "Цвет обводки карточек",
	Default = Ui.Theme.Colors.Border,
	Callback = function(color: Color3)
		Ui.Theme.Colors.Border = color
		Ui.Theme._RepaintAll()
	end,
})
window:RegisterConfig("borderColor", themeAccent)

local layoutCard = interface.Page:AddCard({ Title = "Раскладка", Icon = "grid", Column = 2 })
layoutCard:AddToggle({
	Title = "Компактный режим",
	Description = "Меньше отступов в карточках",
	Default = false,
})
layoutCard:AddSlider({
	Title = "Масштаб интерфейса",
	Min = 75,
	Max = 125,
	Default = 100,
	Suffix = "%",
	Callback = function(value: number)
		window:SetStatus(string.format("Масштаб: %d%%", value))
	end,
})
layoutCard:AddKeybind({
	Title = "Открыть палитру",
	Default = Enum.KeyCode.K,
})
layoutCard:AddTextInput({
	Title = "Имя профиля",
	Placeholder = "Например, Nova",
	Default = player.Name,
})

--// Модули ------------------------------------------------------------------

local modulesCard = modules.Page:AddCard({ Title = "Список модулей", Icon = "layers", Column = 1 })
modulesCard:AddSection({ Title = "Основные" })

local moduleList = {
	{ name = "Aimbot", state = "success", value = true },
	{ name = "ESP", state = "success", value = true },
	{ name = "Fly", state = "warning", value = false },
	{ name = "FullBright", state = "success", value = true },
	{ name = "Anti-AFK", state = "offline", value = false },
}

for _, module in moduleList do
	local toggle = modulesCard:AddToggle({
		Title = module.name,
		Description = module.state == "success" and "Работает стабильно" or (module.state == "warning" and "Экспериментальный" or "Отключён"),
		Default = module.value,
		Callback = function(value: boolean)
			window:Notify({
				Title = module.name .. (value and " включён" or " выключен"),
				Type = value and "success" or "info",
				Duration = 2.5,
			})
		end,
	})
	window:RegisterConfig("module_" .. module.name, toggle)
end

local memoryCard = modules.Page:AddCard({ Title = "Производительность", Icon = "cpu", Column = 2 })
memoryCard:AddProgressBar({ Title = "Память", Value = 0.42 })
memoryCard:AddProgressBar({ Title = "CPU", Value = 0.27 })
memoryCard:AddSparkline({ Title = "FPS", Data = { 0.9, 0.86, 0.88, 0.92, 0.95, 0.93, 0.96 } })
memoryCard:AddButton({
	Title = "Открыть палитру команд",
	Variant = "Primary",
	Icon = "search",
	Callback = function()
		window.Palette:Open()
	end,
})

--// Скрипты -----------------------------------------------------------------

local scriptsCard = scripts.Page:AddCard({ Title = "Исполнитель", Icon = "cpu", Column = 1 })
local codeInput = scriptsCard:AddTextInput({
	Title = "Команда",
	Placeholder = "print('hello')",
})
scriptsCard:AddButton({
	Title = "Выполнить",
	Variant = "Primary",
	Icon = "zap",
	Callback = function()
		local code = codeInput:GetValue()
		if code == nil or code == "" then
			window:Notify({ Title = "Пустая команда", Text = "Введите код.", Type = "warning" })
			return
		end
		local fn = loadstring or load
		local ok, result = pcall(function()
			return fn(code)()
		end)
		window:Notify({
			Title = ok and "Выполнено" or "Ошибка",
			Text = tostring(result),
			Type = ok and "success" or "error",
		})
	end,
})
scriptsCard:AddDivider()
scriptsCard:AddLabel({
	Text = "Журнал",
	Description = "Последние события библиотеки",
})
for i = 1, 3 do
	scriptsCard:AddLabel({
		Text = "[12:0" .. i .. "] Модуль загружен успешно",
		Size = 12,
		Color = Ui.Theme.Colors.TextDim,
	})
end

local helpCard = scripts.Page:AddCard({ Title = "Справка", Icon = "info", Column = 2 })
helpCard:AddLabel({
	Text = "Ctrl+K — палитра команд\nCtrl+F — поиск\nEsc — закрыть",
	Size = 12,
})

--// Настройки ---------------------------------------------------------------

local settingsCard = settings.Page:AddCard({ Title = "Конфигурация", Icon = "gear", Column = 1 })
settingsCard:AddButton({
	Title = "Сохранить конфиг",
	Variant = "Primary",
	Icon = "download",
	Callback = function()
		window:SaveConfig()
	end,
})
settingsCard:AddButton({
	Title = "Загрузить конфиг",
	Variant = "Secondary",
	Icon = "folder",
	Callback = function()
		window:LoadConfig()
	end,
})
settingsCard:AddButton({
	Title = "Сбросить всё",
	Variant = "Danger",
	Icon = "trash",
	Callback = function()
		window:Notify({ Title = "Сброс", Text = "Конфиг очищен.", Type = "error" })
	end,
})

local aboutCard = settings.Page:AddCard({ Title = "О библиотеке", Icon = "star", Column = 2 })
aboutCard:AddLabel({
	Text = "NOVA UI v" .. Ui.Version,
	Size = 15,
})
aboutCard:AddLabel({
	Text = "Модули: Theme, Util, Tween, Icon, Window, Card, Controls, Notification, Palette.",
	Size = 12,
	Color = Ui.Theme.Colors.TextDim,
})
aboutCard:AddAvatar({
	Name = "Nova Team",
	Status = "away",
	StatusText = "Документация в README",
})

--// Приветствие -------------------------------------------------------------

task.delay(0.6, function()
	window:Notify({
		Title = "Добро пожаловать",
		Text = "Нажмите Ctrl+K для палитры команд.",
		Type = "info",
		Duration = 5,
	})
end)

--// Пользовательские команды палитры -----------------------------------------

window:RegisterCommand({
	Title = "Переключить окно",
	Hint = "Toggle",
	Icon = "eye",
	Keywords = "hide show toggle",
	Callback = function()
		window:Toggle()
	end,
})

window:RegisterCommand({
	Title = "Сменить акцент на бирюзовый",
	Hint = "Accent",
	Icon = "palette",
	Keywords = "accent color teal",
	Callback = function()
		window:SetAccent(Color3.fromRGB(45, 212, 191))
	end,
})

return window
