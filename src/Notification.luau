--!nonstrict
--[[
	Notification.luau — тосты-уведомления.

	Своя фишка библиотеки: стек уведомлений в правом верхнем углу окна
	с прогресс-баром времени жизни, иконкой по типу и свайпом/кликом
	для закрытия.

	Типы: success | info | warning | error
]]

local Theme = require(script.Parent.Theme)
local Util = require(script.Parent.Util)
local Icon = require(script.Parent.Icon)

local Notification = {}
Notification.__index = Notification

local TYPE_STYLE: { [string]: { icon: string, color: string } } = {
	success = { icon = "check", color = "Success" },
	info = { icon = "info", color = "Info" },
	warning = { icon = "warning", color = "Warning" },
	error = { icon = "close", color = "Danger" },
}

--- Создать менеджер. parent — контейнер (обычно область окна или ScreenGui).
--- opts: { Width=320, Offset=12, ZIndex=500 }
function Notification.Create(parent: Instance, opts: any): any
	opts = opts or {}
	local self: any = setmetatable({}, Notification)
	self.Parent = parent
	self.Items = {}

	local container = Util.Create("Frame", {
		Name = "Notifications",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -(opts.Offset or 12), 0, opts.Offset or 12),
		Size = UDim2.new(0, opts.Width or 320, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = opts.ZIndex or 500,
		Parent = parent,
	}, nil)
	Util.Create("UIListLayout", {
		Padding = UDim.new(0, 8),
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		Parent = container,
	}, nil)
	self.Container = container
	self.ZIndex = opts.ZIndex or 500
	container.ZIndex = self.ZIndex
	return self
end

--- Показать уведомление.
--- opts: { Title, Text, Type="info", Duration=4, OnClick }
function Notification:Notify(opts: any)
	opts = opts or {}
	local style = TYPE_STYLE[opts.Type or "info"] or TYPE_STYLE.info
	local duration = opts.Duration or 4
	local color = Theme.Colors[style.color] or Theme.Colors.Info

	local toast = Util.Create("TextButton", {
		Name = "Toast",
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Theme.Colors.Card,
		ThemeRole = "CardBg",
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		ZIndex = self.ZIndex + 1,
		Parent = self.Container,
	}, nil)
	Util.Corner(toast, Theme.Sizes.CardRadius)
	Util.Stroke(toast, Theme.Colors.Border, 1)
	Util.Pad(toast, 12, 12, 12, 12)

	-- Цветная полоска слева
	local accentBar = Util.Create("Frame", {
		Name = "AccentBar",
		Size = UDim2.new(0, 3, 1, -16),
		Position = UDim2.fromOffset(0, 8),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		ZIndex = self.ZIndex + 2,
		Parent = toast,
	}, nil)
	Util.Corner(accentBar, 999)

	local iconRoot = Icon.Create(style.icon, 20, color, toast)
	iconRoot.Position = UDim2.fromOffset(14, 12)
	iconRoot.ZIndex = self.ZIndex + 2

	local title = Util.Create("TextLabel", {
		Name = "Title",
		Position = UDim2.fromOffset(44, 10),
		Size = UDim2.new(1, -56, 0, 20),
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Heading,
		TextSize = 14,
		TextColor3 = Theme.Colors.Text,
		ThemeRoleText = "Text",
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = opts.Title or "Уведомление",
		ZIndex = self.ZIndex + 2,
		Parent = toast,
	}, nil)

	local textLabel: TextLabel? = nil
	if opts.Text then
		textLabel = Util.Create("TextLabel", {
			Name = "Text",
			Position = UDim2.fromOffset(44, 30),
			Size = UDim2.new(1, -56, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			Font = Theme.Fonts.Small,
			TextSize = 12,
			TextColor3 = Theme.Colors.TextDim,
			ThemeRoleText = "TextDim",
			TextXAlignment = Enum.TextXAlignment.Left,
			TextWrapped = true,
			Text = opts.Text,
			ZIndex = self.ZIndex + 2,
			Parent = toast,
		}, nil)
	end
	-- использовано выше
	-- использовано выше

	-- Прогресс-бар жизни
	local progressTrack = Util.Create("Frame", {
		Name = "ProgressTrack",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, 0),
		Size = UDim2.new(1, 0, 0, 3),
		BackgroundColor3 = Theme.Colors.BorderSoft,
		BorderSizePixel = 0,
		ZIndex = self.ZIndex + 2,
		Parent = toast,
	}, nil)
	Util.Corner(progressTrack, 999)
	local progressFill = Util.Create("Frame", {
		Name = "ProgressFill",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		ZIndex = self.ZIndex + 3,
		Parent = progressTrack,
	}, nil)
	Util.Corner(progressFill, 999)

	local destroyed = false
	local function dismiss()
		if destroyed then
			return
		end
		destroyed = true
		Util.Tween(toast, 0.25, {
			Position = UDim2.new(1, 40, 0, toast.Position.Y.Offset),
			BackgroundTransparency = 1,
		}, "Quad")
		task.delay(0.26, function()
			toast:Destroy()
		end)
	end

	toast.MouseButton1Click:Connect(function()
		if opts.OnClick then
			opts.OnClick()
		end
		dismiss()
	end)

	-- Появление
	toast.Position = UDim2.new(1, 40, 0, 0)
	toast.BackgroundTransparency = 1
	Util.Tween(toast, 0.3, { Position = UDim2.new(0, 0, 0, 0), BackgroundTransparency = 0 }, "Back")
	Util.Tween(progressFill, duration, { Size = UDim2.fromScale(0, 1) }, "Linear")

	task.delay(duration, dismiss)
	return toast
end

--- Очистить все уведомления.
function Notification:Clear()
	for _, child in self.Container:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

return Notification
