--!nonstrict
--[[
	NOVA UI — мощная UI-библиотека на Luau для Roblox.

	Быстрый старт:
	  local Ui = require(game.ReplicatedStorage.Ui) -- или где лежит модуль
	  local window = Ui.CreateWindow({
	    Title = "NOVA",
	    Subtitle = "CONTROL PANEL",
	  })
	  local tab = window:AddTab({ Id = "general", Title = "Общее", Icon = "grid", Columns = 2 })
	  local card = tab.Page:AddCard({ Title = "Настройки", Icon = "gear" })
	  card:AddToggle({ Title = "Включить", Default = true, Callback = function(v) print(v) end })
	  card:AddButton({ Title = "Применить", Variant = "Primary", Callback = function() end })

	Горячие клавиши: Ctrl+K — палитра команд, Ctrl+F — поиск, Esc — закрыть.
]]

local Theme = require(script.Theme)
local Util = require(script.Util)
local Tween = require(script.Tween)
local Icon = require(script.Icon)
local Window = require(script.Window)
local Card = require(script.Card)
local Controls = require(script.Controls)
local Notification = require(script.Notification)
local Palette = require(script.Palette)

local Ui = {
	Version = "1.0.0",
	Theme = Theme,
	Util = Util,
	Tween = Tween,
	Icon = Icon,
	Window = Window,
	Card = Card,
	Controls = Controls,
	Notification = Notification,
	Palette = Palette,
}

--- Создать окно (алиас Window.Create).
function Ui.CreateWindow(opts: any): any
	return Window.Create(opts)
end

--- Список доступных иконок.
function Ui.GetIcons(): { string }
	return Icon.Names
end

--- Сменить акцент глобально (для всех окон).
function Ui.SetAccent(color: Color3)
	Theme.SetAccent(color)
end

--- Сменить тему глобально.
function Ui.SetTheme(name: string): boolean
	return Theme.SetTheme(name)
end

return Ui
