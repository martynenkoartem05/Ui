--!nonstrict
--[[
	Palette.luau — командная палитра (Ctrl+K).

	Своя фишка: по Ctrl+K открывается центрированная палитра с нечётким
	поиском по всем командам (вкладки, действия окна, пользовательские
	команды). Навигация стрелками, Enter — выполнить, Esc — закрыть.
]]

local UserInputService = game:GetService("UserInputService")
local Theme = require(script.Parent.Theme)
local Util = require(script.Parent.Util)
local Icon = require(script.Parent.Icon)

local Palette = {}
Palette.__index = Palette

--- opts: { Window (для команд вкладок), OnClose }
function Palette.Create(parent: Instance, opts: any): any
	local self: any = setmetatable({}, Palette)
	self.Commands = {}
	self.Selected = 1
	self.Visible = false
	self.Window = opts and opts.Window

	-- Корневой контейнер палитры: держит порядок отрисовки
	local root = Util.Create("Frame", {
		Name = "PaletteRoot",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 200,
		Parent = parent,
	}, nil)
	self.Root = root

	-- Затемнение
	local overlay = Util.Create("TextButton", {
		Name = "PaletteOverlay",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Theme.Colors.Overlay,
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		Visible = false,
		ZIndex = 200,
		Parent = root,
	}, nil)
	self.Overlay = overlay
	overlay.Modal = true

	local panel = Util.Create("Frame", {
		Name = "Palette",
		AnchorPoint = Vector2.new(0.5, 0.35),
		Position = UDim2.fromScale(0.5, 0.35),
		Size = UDim2.fromOffset(520, 360),
		BackgroundColor3 = Theme.Colors.Card,
		ThemeRole = "CardBg",
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 201,
		Parent = root,
	}, nil)
	Util.Corner(panel, 14)
	Util.Stroke(panel, Theme.Colors.Border, 1)
	self.Panel = panel

	-- Поле ввода
	local inputWrap = Util.Create("Frame", {
		Name = "InputWrap",
		Size = UDim2.new(1, 0, 0, 52),
		BackgroundColor3 = Theme.Colors.Input,
		ThemeRole = "InputBg",
		BorderSizePixel = 0,
		ZIndex = 202,
		Parent = panel,
	}, nil)
	Util.Corner(inputWrap, 14)
	-- нижние углы прямые: перекрываем радиус снизу полосой
	Util.Create("Frame", {
		Name = "InputFix",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 14),
		BackgroundColor3 = Theme.Colors.Input,
		BorderSizePixel = 0,
		ZIndex = 202,
		Parent = inputWrap,
	}, nil)

	local searchIcon = Icon.Create("search", 18, Theme.Colors.TextDim, inputWrap)
	searchIcon.Position = UDim2.fromOffset(16, 17)
	searchIcon.ZIndex = 203

	local input = Util.Create("TextBox", {
		Name = "Input",
		Position = UDim2.fromOffset(44, 0),
		Size = UDim2.new(1, -60, 1, 0),
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Body,
		TextSize = 15,
		TextColor3 = Theme.Colors.Text,
		ThemeRoleText = "Text",
		PlaceholderText = "Введите команду...",
		PlaceholderColor3 = Theme.Colors.TextFaint,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		ZIndex = 203,
		Parent = inputWrap,
	}, nil)
	self.Input = input

	local hint = Util.Create("TextLabel", {
		Name = "Hint",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.fromOffset(90, 20),
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Small,
		TextSize = 11,
		TextColor3 = Theme.Colors.TextFaint,
		ThemeRoleText = "TextFaint",
		TextXAlignment = Enum.TextXAlignment.Right,
		Text = "↑↓  Enter",
		ZIndex = 203,
		Parent = inputWrap,
	}, nil)
	-- использовано выше

	local divider = Util.Create("Frame", {
		Name = "Divider",
		Position = UDim2.fromOffset(0, 52),
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = Theme.Colors.BorderSoft,
		ThemeRole = "BorderSoft",
		BorderSizePixel = 0,
		ZIndex = 202,
		Parent = panel,
	}, nil)
	-- использовано выше

	local list = Util.Create("ScrollingFrame", {
		Name = "List",
		Position = UDim2.fromOffset(0, 53),
		Size = UDim2.new(1, 0, 1, -53),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = Theme.Colors.Border,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		ZIndex = 202,
		Parent = panel,
	}, nil)
	Util.Pad(list, 8, 8, 8, 8)
	Util.Create("UIListLayout", {
		Padding = UDim.new(0, 4),
		Parent = list,
	}, nil)
	self.List = list
	self._rows = {}

	overlay.MouseButton1Click:Connect(function()
		self:Close()
	end)

	input:GetPropertyChangedSignal("Text"):Connect(function()
		self:_Refresh()
	end)

	UserInputService.InputBegan:Connect(function(inputObj: InputObject, processed: boolean)
		if not self.Visible then
			return
		end
		if inputObj.KeyCode == Enum.KeyCode.Escape then
			self:Close()
		elseif inputObj.KeyCode == Enum.KeyCode.Down then
			self.Selected = math.min(self.Selected + 1, #self._rows)
			self:_PaintSelection()
		elseif inputObj.KeyCode == Enum.KeyCode.Up then
			self.Selected = math.max(self.Selected - 1, 1)
			self:_PaintSelection()
		elseif inputObj.KeyCode == Enum.KeyCode.Return or inputObj.KeyCode == Enum.KeyCode.KeypadEnter then
			local row = self._rows[self.Selected]
			if row and row.Command then
				self:Close()
				if row.Command.Callback then
					row.Command.Callback()
				end
			end
		end
	end)

	return self
end

function Palette:RegisterCommand(command: any)
	table.insert(self.Commands, command)
end

function Palette:_Filtered(): { any }
	local query = self.Input.Text
	local result: { any } = {}
	for _, command in self.Commands do
		if Util.FuzzyMatch(query, command.Title .. " " .. (command.Hint or "") .. " " .. (command.Keywords or "")) then
			table.insert(result, command)
		end
	end
	return result
end

function Palette:_Refresh()
	for _, row in self._rows do
		row.Frame:Destroy()
	end
	self._rows = {}
	local filtered = self:_Filtered()
	self.Selected = Util.Clamp(self.Selected, 1, math.max(1, #filtered))

	if #filtered == 0 then
		local empty = Util.Create("TextLabel", {
			Name = "Empty",
			Size = UDim2.new(1, 0, 0, 40),
			BackgroundTransparency = 1,
			Font = Theme.Fonts.Body,
			TextSize = 13,
			TextColor3 = Theme.Colors.TextDim,
			ThemeRoleText = "TextDim",
			Text = "Ничего не найдено",
			Parent = self.List,
		}, nil)
		-- использовано выше
		return
	end

	for i, command in filtered do
		local isSelected = i == self.Selected
		local row = Util.Create("TextButton", {
			Name = "Command",
			Size = UDim2.new(1, 0, 0, 38),
			BackgroundColor3 = isSelected and Theme.Colors.Accent or Theme.Colors.Card,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Text = "",
			LayoutOrder = i,
			ZIndex = 203,
			Parent = self.List,
		}, nil)
		Util.Corner(row, 8)

		local iconRoot = Icon.Create(command.Icon or "dot", 16, isSelected and Color3.fromRGB(255, 255, 255) or Theme.Colors.TextDim, row)
		iconRoot.Position = UDim2.fromOffset(12, 11)
		iconRoot.ZIndex = 204

		Util.Create("TextLabel", {
			Name = "Title",
			Position = UDim2.fromOffset(38, 0),
			Size = UDim2.new(1, -110, 1, 0),
			BackgroundTransparency = 1,
			Font = Theme.Fonts.BodyMedium,
			TextSize = 13,
			TextColor3 = isSelected and Color3.fromRGB(255, 255, 255) or Theme.Colors.Text,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Text = command.Title,
			ZIndex = 204,
			Parent = row,
		}, nil)

		if command.Hint then
			Util.Create("TextLabel", {
				Name = "Hint",
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -12, 0.5, 0),
				Size = UDim2.fromOffset(70, 20),
				BackgroundTransparency = 1,
				Font = Theme.Fonts.Small,
				TextSize = 11,
				TextColor3 = isSelected and Color3.fromRGB(255, 255, 255) or Theme.Colors.TextFaint,
				TextXAlignment = Enum.TextXAlignment.Right,
				Text = command.Hint,
				ZIndex = 204,
				Parent = row,
			}, nil)
		end

		row.MouseEnter:Connect(function()
			self.Selected = i
			self:_PaintSelection()
		end)
		row.MouseButton1Click:Connect(function()
			self:Close()
			if command.Callback then
				command.Callback()
			end
		end)

		table.insert(self._rows, { Frame = row, Command = command })
	end
end

function Palette:_PaintSelection()
	for i, row in self._rows do
		local isSelected = i == self.Selected
		row.Frame.BackgroundColor3 = isSelected and Theme.Colors.Accent or Theme.Colors.Card
		for _, descendant in row.Frame:GetDescendants() do
			if descendant:IsA("TextLabel") then
				if descendant.Name == "Title" then
					descendant.TextColor3 = isSelected and Color3.fromRGB(255, 255, 255) or Theme.Colors.Text
				elseif descendant.Name == "Hint" then
					descendant.TextColor3 = isSelected and Color3.fromRGB(255, 255, 255) or Theme.Colors.TextFaint
				end
			end
		end
	end
end

function Palette:Open()
	self.Visible = true
	self.Root.Visible = true
	self.Overlay.Visible = true
	self.Panel.Visible = true
	self.Panel.Size = UDim2.fromOffset(500, 340)
	Util.Tween(self.Panel, 0.22, { Size = UDim2.fromOffset(520, 360) }, "Back")
	self.Input.Text = ""
	self.Selected = 1
	self:_Refresh()
	task.defer(function()
		self.Input:CaptureFocus()
	end)
end

function Palette:Close()
	self.Visible = false
	self.Root.Visible = false
	self.Overlay.Visible = false
	self.Panel.Visible = false
	if self.Input then
		self.Input:ReleaseFocus()
	end
end

function Palette:Toggle()
	if self.Visible then
		self:Close()
	else
		self:Open()
	end
end

return Palette
