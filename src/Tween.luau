--!nonstrict
--[[
	Tween.luau — тонкая обёртка над TweenService с пресетами
	и управлением жизненным циклом (отмена, цепочки).

	Пример:
	  local tween = Tween.Play(frame, 0.3, { Size = UDim2.fromScale(1, 1) }, "Back")
	  tween.Completed:Connect(function() ... end)
	  tween:Cancel()
]]

local TweenService = game:GetService("TweenService")

local Tween = {}

Tween.Easing = {
	Quad = Enum.EasingStyle.Quad,
	Cubic = Enum.EasingStyle.Cubic,
	Quart = Enum.EasingStyle.Quart,
	Sine = Enum.EasingStyle.Sine,
	Back = Enum.EasingStyle.Back,
	Bounce = Enum.EasingStyle.Bounce,
	Elastic = Enum.EasingStyle.Elastic,
	Linear = Enum.EasingStyle.Linear,
}

Tween.Direction = {
	Out = Enum.EasingDirection.Out,
	In = Enum.EasingDirection.In,
	InOut = Enum.EasingDirection.InOut,
}

--- Создать и запустить твин. Возвращает Tween.
function Tween.Play(instance: Instance, time: number, props: { [string]: any }, easing: string?, direction: string?): Tween
	local style = Tween.Easing[easing or "Quad"] or Enum.EasingStyle.Quad
	local dir = Tween.Direction[direction or "Out"] or Enum.EasingDirection.Out
	local tween = TweenService:Create(instance, TweenInfo.new(time, style, dir), props)
	tween:Play()
	return tween
end

--- Твин с задержкой перед стартом. Возвращает Tween, который стартует позже.
function Tween.Delayed(delay: number, instance: Instance, time: number, props: { [string]: any }, easing: string?): Tween
	local style = Tween.Easing[easing or "Quad"] or Enum.EasingStyle.Quad
	local tween = TweenService:Create(instance, TweenInfo.new(time, style, Enum.EasingDirection.Out), props)
	task.delay(delay, function()
		if instance.Parent ~= nil and instance:IsDescendantOf(game) then
			tween:Play()
		end
	end)
	return tween
end

--- Последовательные твины: steps = { {props=..., time=..., easing=...}, ... }
--- onDone вызывается после последнего шага.
function Tween.Sequence(instance: Instance, steps: { any }, onDone: (() -> ())?)
	local index = 0
	local function nextStep()
		index += 1
		local step = steps[index]
		if not step then
			if onDone then
				onDone()
			end
			return
		end
		local tween = Tween.Play(instance, step.time or 0.2, step.props, step.easing, step.direction)
		tween.Completed:Connect(function()
			nextStep()
		end)
	end
	nextStep()
end

--- Параллельные твины на нескольких инстансах.
function Tween.Parallel(items: { any }, onDone: (() -> ())?)
	local remaining = #items
	if remaining == 0 then
		if onDone then
			onDone()
		end
		return
	end
	for _, item in items do
		local tween = Tween.Play(item.instance, item.time or 0.2, item.props, item.easing)
		tween.Completed:Connect(function()
			remaining -= 1
			if remaining <= 0 and onDone then
				onDone()
			end
		end)
	end
end

--- Пульс: бесконечно повторять твин туда-обратно. Возвращает Tween.
function Tween.Pulse(instance: Instance, time: number, props: { [string]: any }): Tween
	local style = Enum.EasingStyle.Sine
	local tween = TweenService:Create(
		instance,
		TweenInfo.new(time, style, Enum.EasingDirection.InOut, -1, true),
		props
	)
	tween:Play()
	return tween
end

--- Отменить список твинов, созданных этим модулем.
function Tween.CancelAll(tweens: { Tween })
	for _, tween in tweens do
		if tween then
			pcall(function()
				tween:Cancel()
			end)
		end
	end
end

return Tween
