# NOVA UI

Мощная UI-библиотека на **Luau** для Roblox: тёмный минималистичный интерфейс с аккуратной сеткой, скруглениями, тонкими обводками и живым акцентом. Полностью рисуется примитивами — никаких внешних ассетов, иконки векторные.

**[▶ Живое превью интерфейса](docs/preview.html)** — HTML-версия макета с рабочими вкладками, тумблером, поиском и сменой акцента (открывается в браузере без Roblox).

```
┌────────────────┬────────────────────────────────────────┐
│  NOVA          │  ⌕  Поиск...                     ✕     │
│  CONTROL PANEL ├────────────────────────────────────────┤
│ ┃▮ Общее       │  ┌──────────────┐  ┌──────────────┐    │
│   Интерфейс    │  │ Обзор      ⌄ │  │ Быстрые    ⌄ │    │
│   Модули       │  │ две строки   │  │  ( o)        │    │
│   Скрипты      │  │ текста       │  │ [Кнопка]     │    │
│   Настройки    │  │              │  │ [Кнопка]     │    │
│                │  └──────────────┘  └──────────────┘    │
├────────────────┴────────────────────────────────────────┤
│                  Готово             60 FPS  12:30   ⤢   │
└─────────────────────────────────────────────────────────┘
```

## Возможности

| Модуль | Что делает |
| --- | --- |
| `Theme` | Все цвета/шрифты/размеры в одном месте. 4 пресета тем, смена акцента, живая перекраска уже созданных элементов по ролям. |
| `Util` | Фабрика `Util.Create` с шорткатами (`Corner`, `Stroke`, `Padding`, `Gradient`, `Layout`, `ThemeRole*`), `Debounce`, `Throttle`, `FuzzyMatch`, `Ripple`, `Tooltip`, `FadeIn/Out`. |
| `Tween` | Обёртка над `TweenService`: пресеты, `Play`, `Delayed`, `Sequence`, `Parallel`, `Pulse`. |
| `Icon` | 40+ векторных иконок из примитивов (без `rbxassetid`), перекраска и вращение. |
| `Window` | Окно: сайдбар с вкладками, верхняя полоса поиска, страницы с карточками, статус-бар, drag & resize, свернуть/закрыть. |
| `Card` | Карточка с заголовком, иконкой и сворачиванием; методы `AddToggle`, `AddButton`, `AddSlider`, … |
| `Controls` | Toggle, Checkbox, Button (4 варианта), Slider, Dropdown, Keybind, TextInput, ProgressBar, ColorPicker, Sparkline, Segmented, Section, Divider, Label, Avatar. |
| `Notification` | Тосты с типом, иконкой, прогресс-баром времени жизни и кликом для закрытия. |
| `Palette` | Командная палитра `Ctrl+K` с нечётким поиском и навигацией стрелками. |

### Что добавлено сверх макета

- **Командная палитра `Ctrl+K`** — поиск по всем командам и вкладкам, `↑ ↓` + `Enter`.
- **Живой поиск** (`Ctrl+F`) с подсветкой количества совпадений в бейджах вкладок, скрытием пустых карточек и автопереходом на вкладку с результатом.
- **Смена акцента в один клик** — палитра из шести цветов в футере сайдбара, перекрашивает все элементы мгновенно (без пересоздания окна).
- **Сохранение и загрузка конфига** — `window:SaveConfig()` / `window:LoadConfig()` + `RegisterConfig`, значения сериализуются в JSON (`Color3` и `Enum.KeyCode` тоже).
- **Уведомления** со стеком, типами (`success`, `info`, `warning`, `error`) и индикатором времени жизни.
- **Статус-бар с часами и FPS**, иконка из четырёх стрелок в правом углу — ресайз окна.
- **Перетаскивание** за верхнюю полосу и за блок заголовка, ограничение размеров, анимация появления.
- **Сворачивание карточек и окна**, ripple-эффект на кнопках, hover-анимации, нечёткий поиск.

## Установка

### Rojo

```bash
rojo serve
```

`default.project.json` уже описывает сборку: `src/` → `ReplicatedStorage.NovaUi`, `examples/Demo.luau` → `StarterPlayerScripts.NovaDemo`.

### Вручную

1. Создайте `ModuleScript` и назовите его `NovaUi`.
2. Поместите в него папку с файлами из `src/` (тот же набор имён: `Theme`, `Util`, `Tween`, `Icon`, `Window`, `Card`, `Controls`, `Notification`, `Palette`, а `init.luau` — сам `ModuleScript`).
3. Требуйте библиотеку: `local Ui = require(ReplicatedStorage.NovaUi)`.

## Быстрый старт

```lua
local Ui = require(game:GetService("ReplicatedStorage").NovaUi)

local window = Ui.CreateWindow({
	Title = "NOVA",
	Subtitle = "CONTROL PANEL",
	Size = UDim2.fromOffset(880, 540),
})

local tab = window:AddTab({ Id = "general", Title = "Общее", Icon = "grid", Columns = 2 })

local card = tab.Page:AddCard({ Title = "Настройки", Icon = "gear", Column = 1 })
card:AddToggle({
	Title = "Включить функцию",
	Description = "Подробное описание",
	Default = true,
	Callback = function(value) print("toggle:", value) end,
})
card:AddButton({
	Title = "Применить",
	Variant = "Primary",
	Icon = "check",
	Callback = function() window:Notify({ Title = "Готово", Type = "success" }) end,
})
```

## API

### Окно

```lua
Ui.CreateWindow({
	Title = "NOVA",                 -- крупный заголовок в сайдбаре
	Subtitle = "CONTROL PANEL",     -- подпись под заголовком
	Size = UDim2.fromOffset(880, 540),
	Position = UDim2.fromScale(0.5, 0.5),
	Accent = Color3.fromRGB(46, 116, 255),
	Theme = "Midnight",             -- Midnight | Abyss | Graphite | Violet
	SearchPlaceholder = "Поиск...",
	StatusText = "Готово",
	Draggable = true,
	Resizable = true,
	Minimizable = true,
	Parent = nil,                   -- по умолчанию PlayerGui
	OnClose = function() end,
	OnSave = function(json) end,    -- свой способ хранения конфига
	OnLoad = function() return json end,
})
```

Методы окна:

| Метод | Описание |
| --- | --- |
| `AddTab{ Id, Title, Icon, Badge, Keywords, Columns }` | Добавить вкладку, вернуть `Tab` |
| `SelectTab(id)` | Переключить вкладку программно |
| `GetTab(id)` | Получить вкладку |
| `Notify{ Title, Text, Type, Duration, OnClick }` | Показать тост |
| `SetStatus(text)` | Текст в нижней полосе по центру |
| `SetAccent(color)` / `SetTheme(name)` | Глобальная смена оформления |
| `RegisterCommand{ Title, Hint, Icon, Keywords, Callback }` | Добавить команду в палитру |
| `RegisterConfig(key, handle)` | Привязать контрол к ключу конфига |
| `SaveConfig()` / `LoadConfig()` / `ExportConfig()` / `ImportConfig(data)` | Конфиг |
| `Show()` / `Hide()` / `Toggle()` / `ToggleMinimize()` / `Destroy()` | Управление окном |
| `SetTitle(title, subtitle?)` | Поменять заголовок |

### Вкладка и страница

```lua
local tab = window:AddTab({ Id = "main", Title = "Главное", Icon = "grid", Columns = 2 })
tab.Page:AddCard({ Title = "Карточка", Icon = "gear", Column = 1, Collapsible = true })
tab:SetBadge(3)
tab.Page:SetColumns(3)
```

### Карточки

```lua
local card = tab.Page:AddCard({
	Title = "Профиль",
	Icon = "user",
	Column = 1,             -- в какую колонку (1..N)
	Collapsible = true,
	DefaultCollapsed = false,
})
card:SetCollapsed(true)
card:AddSection({ Title = "Основное" })
card:AddDivider()
```

### Контролы

Любой контрол возвращает хэндл:

```lua
local handle = card:AddSlider({ Title = "Громкость", Min = 0, Max = 100, Default = 50, Suffix = "%" })
handle:GetValue()      -- 50
handle:SetValue(80)
handle:SetVisible(false)
handle:SetTitle("Новая подпись")
handle:Destroy()
```

| Контрол | Параметры |
| --- | --- |
| `AddToggle` | `Title`, `Description`, `Default`, `Callback(bool)` |
| `AddCheckbox` | `Title`, `Default`, `Callback(bool)` |
| `AddButton` | `Title`, `Variant` (`Primary`/`Secondary`/`Ghost`/`Danger`), `Icon`, `Callback`, `Height` |
| `AddSlider` | `Min`, `Max`, `Default`, `Step`, `Suffix`, `Callback(number)` |
| `AddDropdown` | `Options`, `Default`, `Callback(value, index)` |
| `AddKeybind` | `Default = Enum.KeyCode.X`, `Callback(keyCode)` |
| `AddTextInput` | `Placeholder`, `Default`, `Callback(text)` |
| `AddProgressBar` | `Value` (0..1), `Color` |
| `AddColorPicker` | `Default = Color3`, `Callback(color)` |
| `AddSparkline` | `Data = {0.2, 0.8, ...}` |
| `AddSegmented` | `Options`, `Default`, `Callback(value, index)` |
| `AddSection` | `Title` |
| `AddDivider` | — |
| `AddLabel` | `Text`, `Description`, `Size`, `Color`, `Align` |
| `AddAvatar` | `Name`, `Status` (`online`/`away`/`offline`), `StatusText`, `Image` |

### Темизация в своём коде

```lua
local Theme = Ui.Theme

-- Своя кнопка в стиле библиотеки:
local button = Ui.Util.Create("TextButton", {
	Size = UDim2.fromOffset(120, 36),
	BackgroundColor3 = Theme.Colors.Accent,
	ThemeRole = "AccentBg",       -- перекрасится при смене акцента/темы
	ThemeRoleText = "Text",       -- только для TextLabel/TextButton/TextBox
	Corner = Theme.Sizes.ControlRadius,
	Stroke = true,
	Padding = 10,
	Text = "Кнопка",
	Parent = screenGui,
}, nil)

Ui.SetAccent(Color3.fromRGB(139, 92, 246))
Ui.SetTheme("Violet")
Theme.OnAccentChanged(function(color) print("новый акцент", color) end)
```

### Иконки

```lua
local icon = Ui.Icon.Create("search", 18, Ui.Theme.Colors.TextDim, parent)
Ui.Icon.SetColor(icon, Ui.Theme.Colors.Accent)
print(table.concat(Ui.GetIcons(), ", "))
```

Доступные имена: `search, close, x, chevron, expand, grid, gear, bell, user, shield, zap, check, plus, minus, eye, lock, folder, message, star, home, layers, cpu, palette, key, download, trash, info, warning, arrowRight, dot, clock, music, image, video, link, menu, spinner`.

### Горячие клавиши

| Комбинация | Действие |
| --- | --- |
| `Ctrl+K` | Командная палитра |
| `Ctrl+F` | Фокус на поиске |
| `Esc` | Закрыть палитру / снять фокус |

## Структура

```
src/
  init.luau        -- точка входа, собирает публичное API
  Theme.luau       -- токены, пресеты, живая перекраска
  Util.luau        -- фабрика элементов и помощники
  Tween.luau       -- анимации
  Icon.luau        -- векторные иконки
  Window.luau      -- окно, вкладки, страницы, поиск, drag/resize
  Card.luau        -- карточка с контролами
  Controls.luau    -- все контролы
  Notification.luau-- тосты
  Palette.luau     -- Ctrl+K палитра
examples/
  Demo.luau        -- демо, повторяющее макет
docs/
  preview.html     -- интерактивное превью внешнего вида
default.project.json
```

## Лицензия

MIT — используйте свободно в своих проектах.
