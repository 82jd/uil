-- ______________SERVICES__________
local Players = game:GetService("Players")
local Input = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Tweens = game:GetService("TweenService")
local Run = game:GetService("RunService")
local Http = game:GetService("HttpService")
local TextService = game:GetService("TextService")
local Stats = game:GetService("Stats")
local player = Players.LocalPlayer
assert(player, "run this on the client")

local state = { ["alive"] = true, ["connections"] = {}, ["cleanups"] = {} }
local function connect(signal, callback)
    local connection = signal:Connect(function(...)
        if state.alive then
            callback(...)
        end
    end)
    table.insert(state.connections, connection)
    return connection
end
local function apply(object, properties)
    if properties then
        for key, value in pairs(properties) do
            object[key] = value
        end
    end
    return object
end
local function make(class, parent, properties)
    local object = apply(Instance.new(class), properties)
    if parent then
        object.Parent = parent
    end
    return object
end
local function tween(object, properties, time, style)
    local info = TweenInfo.new(time or 0.15, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    local t = Tweens:Create(object, info, properties)
    t:Play()
    return t
end

-- ______________THEME__________
local rgb = Color3.fromRGB
local theme = {
    ["accent"] = rgb(122, 162, 255),
    ["edge"] = rgb(0, 0, 0),
    ["line"] = rgb(32, 32, 32),
    ["strip"] = rgb(8, 8, 8),
    ["bg"] = rgb(11, 11, 11),
    ["group"] = rgb(15, 15, 15),
    ["field"] = rgb(24, 24, 24),
    ["hover"] = rgb(32, 32, 32),
    ["off"] = rgb(30, 30, 30),
    ["offHover"] = rgb(42, 42, 42),
    ["selected"] = rgb(26, 26, 26),
    ["text"] = rgb(206, 206, 206),
    ["bright"] = rgb(255, 255, 255),
    ["dim"] = rgb(126, 126, 126),
    ["dark"] = rgb(74, 74, 74),
    ["faint"] = rgb(44, 44, 44),
    ["friendly"] = rgb(137, 207, 240),
}
local FONT, SIZE, SMALL = Enum.Font.Code, 12, 11
local LEFT, RIGHT, CENTER = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right, Enum.TextXAlignment.Center
local CLICK = Enum.UserInputType.MouseButton1
local SHADE = ColorSequence.new(rgb(255, 255, 255), rgb(176, 176, 176))
local function gradientPoint(time, value)
    if typeof(value) == "Color3" then
        return ColorSequenceKeypoint.new(time, value)
    end
    return NumberSequenceKeypoint.new(time, value)
end
local FADE_RIGHT = NumberSequence.new({ gradientPoint(0, 0), gradientPoint(0.55, 0.5), gradientPoint(1, 0.92) })
local SHINE = NumberSequence.new({ gradientPoint(0, 1), gradientPoint(0.44, 1), gradientPoint(0.5, 0.2), gradientPoint(0.56, 1), gradientPoint(1, 1) })

local accentHooks, shines = {}, {}
local function onAccent(callback)
    table.insert(accentHooks, callback)
    callback(theme.accent)
end
local function paint(object, property)
    onAccent(function(color)
        object[property] = color
    end)
end
local function setAccent(color)
    theme.accent = color
    for _, callback in ipairs(accentHooks) do
        pcall(callback, color)
    end
end
local function textWidth(text, size)
    return TextService:GetTextSize(text, size or SIZE, FONT, Vector2.new(4000, 100)).X
end
local function escape(text)
    local safe = string.gsub(tostring(text), "&", "&amp;")
    safe = string.gsub(safe, "<", "&lt;")
    safe = string.gsub(safe, ">", "&gt;")
    return safe
end

local host
pcall(function()
    if type(gethui) == "function" then
        host = gethui()
    end
end)
if typeof(host) ~= "Instance" then
    host = player:WaitForChild("PlayerGui")
end
local old = host:FindFirstChild("Menu")
if old then
    old:Destroy()
end
local screen = make("ScreenGui", nil, {
    ["Name"] = "Menu",
    ["ResetOnSpawn"] = false,
    ["IgnoreGuiInset"] = false,
    ["ZIndexBehavior"] = Enum.ZIndexBehavior.Sibling,
    ["DisplayOrder"] = 120,
})
screen.Parent = host
table.insert(state.cleanups, function()
    screen:Destroy()
end)

local function pointerPosition()
    return Input:GetMouseLocation() - GuiService:GetGuiInset()
end

-- ______________DRAWING__________
local function panel(parent, color, properties)
    local outer = make("Frame", parent, { ["BackgroundColor3"] = theme.edge, ["BorderSizePixel"] = 0 })
    local mid = make("Frame", outer, {
        ["Name"] = "Line",
        ["BackgroundColor3"] = theme.line,
        ["BorderSizePixel"] = 0,
        ["Position"] = UDim2.fromOffset(1, 1),
        ["Size"] = UDim2.new(1, -2, 1, -2),
    })
    local inner = make("Frame", mid, {
        ["Name"] = "Inner",
        ["BackgroundColor3"] = color or theme.bg,
        ["BorderSizePixel"] = 0,
        ["Position"] = UDim2.fromOffset(1, 1),
        ["Size"] = UDim2.new(1, -2, 1, -2),
    })
    return apply(outer, properties), inner
end
local function field(parent, properties)
    local outer = make("Frame", parent, { ["BackgroundColor3"] = theme.edge, ["BorderSizePixel"] = 0 })
    local fill = make("Frame", outer, {
        ["BackgroundColor3"] = theme.field,
        ["BorderSizePixel"] = 0,
        ["Position"] = UDim2.fromOffset(1, 1),
        ["Size"] = UDim2.new(1, -2, 1, -2),
    })
    make("UIGradient", fill, { ["Color"] = SHADE, ["Rotation"] = 90 })
    return apply(outer, properties), fill
end
local function label(parent, properties)
    return make(
        "TextLabel",
        parent,
        apply({
            ["BackgroundTransparency"] = 1,
            ["BorderSizePixel"] = 0,
            ["Font"] = FONT,
            ["TextSize"] = SIZE,
            ["TextColor3"] = theme.text,
            ["TextXAlignment"] = LEFT,
            ["Text"] = "",
        }, properties)
    )
end
local function hit(parent, properties)
    return make(
        "TextButton",
        parent,
        apply({
            ["BackgroundTransparency"] = 1,
            ["BorderSizePixel"] = 0,
            ["AutoButtonColor"] = false,
            ["Text"] = "",
            ["Size"] = UDim2.fromScale(1, 1),
        }, properties)
    )
end
local function rule(parent, y, color)
    return make("Frame", parent, {
        ["BackgroundColor3"] = color or theme.edge,
        ["BorderSizePixel"] = 0,
        ["Position"] = UDim2.fromOffset(0, y),
        ["Size"] = UDim2.new(1, 0, 0, 1),
    })
end
local function accentRule(parent, y, persistent)
    local line = rule(parent, y, theme.accent)
    if persistent then
        paint(line, "BackgroundColor3")
    end
    make("UIGradient", line, { ["Transparency"] = FADE_RIGHT })
    local shine =
        make("Frame", line, { ["BackgroundColor3"] = theme.bright, ["BorderSizePixel"] = 0, ["Size"] = UDim2.fromScale(1, 1) })
    table.insert(shines, make("UIGradient", shine, { ["Transparency"] = SHINE }))
    return line
end

-- ______________VALUES__________
local flags, setters, watchers, bindFlags = {}, {}, {}, {}
local kbDirty = false
local function fire(name, value)
    for _, callback in ipairs(watchers[name] or {}) do
        local ok, err = pcall(callback, value)
        if not ok then
            warn("[menu] " .. name .. ": " .. tostring(err))
        end
    end
end
local function emit(flag, value)
    flags[flag] = value
    if bindFlags[flag] then
        kbDirty = true
    end
    fire(flag, value)
end
local function on(flag, callback)
    watchers[flag] = watchers[flag] or {}
    table.insert(watchers[flag], callback)
end

local overlay = make(
    "Frame",
    screen,
    { ["Name"] = "Overlay", ["BackgroundTransparency"] = 1, ["Size"] = UDim2.fromScale(1, 1), ["ZIndex"] = 40 }
)
local popup, drag
local function closePopup()
    if popup then
        local current = popup
        popup = nil
        current.frame:Destroy()
        if current.onClose then
            current.onClose()
        end
    end
end
local function inside(gui, pos)
    local p, s = gui.AbsolutePosition, gui.AbsoluteSize
    return pos.X >= p.X and pos.X <= p.X + s.X and pos.Y >= p.Y and pos.Y <= p.Y + s.Y
end
local function place(frame, anchor, width, height, alignRight)
    local ap, as, ss = anchor.AbsolutePosition, anchor.AbsoluteSize, screen.AbsoluteSize
    local x = alignRight and (ap.X + as.X - width) or ap.X
    x = math.clamp(x, 4, math.max(4, ss.X - width - 4))
    local y = ap.Y + as.Y + 3
    if y + height > ss.Y - 4 then
        y = math.max(4, ap.Y - height - 3)
    end
    frame.Position = UDim2.fromOffset(x, y)
end
local function openList(anchor, options, isSelected, onPick, multi, onClose, colorOf)
    if popup and popup.anchor == anchor then
        closePopup()
        return
    end
    closePopup()
    local rowH, shown = 16, math.min(#options, 8)
    local width = math.max(anchor.AbsoluteSize.X, 84)
    local height = shown * rowH + 6
    local outer, inner = panel(overlay, theme.group, { ["Size"] = UDim2.fromOffset(width, 0), ["ClipsDescendants"] = true })
    place(outer, anchor, width, height)
    tween(outer, { ["Size"] = UDim2.fromOffset(width, height) }, 0.15)
    local scroll = make("ScrollingFrame", inner, {
        ["BackgroundTransparency"] = 1,
        ["BorderSizePixel"] = 0,
        ["Position"] = UDim2.fromOffset(0, 1),
        ["Size"] = UDim2.new(1, 0, 1, -2),
        ["CanvasSize"] = UDim2.fromOffset(0, #options * rowH),
        ["ScrollBarThickness"] = #options > shown and 2 or 0,
        ["ScrollBarImageColor3"] = theme.accent,
        ["ScrollingDirection"] = Enum.ScrollingDirection.Y,
    })
    local rows = {}
    local function newGlow(y)
        local glow = make("Frame", scroll, {
            ["BackgroundColor3"] = theme.accent,
            ["BorderSizePixel"] = 0,
            ["Position"] = UDim2.fromOffset(0, y),
            ["Size"] = UDim2.new(1, 0, 0, rowH),
            ["Visible"] = false,
        })
        make("UIGradient", glow, { ["Rotation"] = 90, ["Transparency"] = NumberSequence.new({ gradientPoint(0, 1), gradientPoint(1, 0.78) }) })
        return glow
    end
    local slider = newGlow(0)
    local function refresh()
        for i, option in ipairs(options) do
            local chosen = isSelected(option)
            local color = colorOf and colorOf(option) or theme.accent
            local row = rows[i]
            if colorOf then
                row.text.TextColor3 = color
            else
                row.text.TextColor3 = chosen and theme.accent or theme.dim
            end
            if multi then
                row.glow.BackgroundColor3 = color
                row.glow.Visible = chosen
            elseif chosen then
                local spot = UDim2.fromOffset(0, (i - 1) * rowH)
                if slider.Visible then
                    tween(slider, { ["Position"] = spot, ["BackgroundColor3"] = color }, 0.22)
                else
                    slider.Position = spot
                    slider.BackgroundColor3 = color
                    slider.Visible = true
                end
            end
        end
    end
    for i, option in ipairs(options) do
        local glow = multi and newGlow((i - 1) * rowH) or nil
        local button = hit(scroll, {
            ["Size"] = UDim2.new(1, 0, 0, rowH),
            ["Position"] = UDim2.fromOffset(0, (i - 1) * rowH),
            ["BackgroundColor3"] = theme.hover,
        })
        local text = label(button, {
            ["Text"] = option,
            ["Position"] = UDim2.fromOffset(9, 0),
            ["Size"] = UDim2.new(1, -12, 1, 0),
            ["TextTruncate"] = Enum.TextTruncate.AtEnd,
        })
        button.MouseEnter:Connect(function()
            button.BackgroundTransparency = 0.35
        end)
        button.MouseLeave:Connect(function()
            button.BackgroundTransparency = 1
        end)
        button.MouseButton1Click:Connect(function()
            button.BackgroundTransparency = 0
            tween(button, { ["BackgroundTransparency"] = 1 }, 0.2)
            onPick(option)
            refresh()
            if not multi then
                local current = popup
                task.delay(0.22, function()
                    if popup == current then
                        closePopup()
                    end
                end)
            end
        end)
        rows[i] = { ["text"] = text, ["glow"] = glow }
    end
    refresh()
    popup = { ["frame"] = outer, ["anchor"] = anchor, ["onClose"] = onClose }
end

local toasts = {}
local function arrangeNotices()
    for i, toast in ipairs(toasts) do
        tween(toast, { ["Position"] = UDim2.fromOffset(12, 12 + (i - 1) * 28) }, 0.2)
    end
end
local function notify(message, duration)
    duration = duration or 3
    local width = textWidth(message) + 26
    local outer, inner = panel(screen, theme.bg, {
        ["Size"] = UDim2.fromOffset(width, 24),
        ["Position"] = UDim2.fromOffset(-width - 20, 12 + #toasts * 28),
        ["ZIndex"] = 30,
    })
    make("Frame", inner, { ["BackgroundColor3"] = theme.accent, ["BorderSizePixel"] = 0, ["Size"] = UDim2.new(0, 2, 1, 0) })
    label(inner, { ["Text"] = message, ["Position"] = UDim2.fromOffset(10, 0), ["Size"] = UDim2.new(1, -12, 1, -1) })
    local timer = make("Frame", inner, {
        ["BackgroundColor3"] = theme.accent,
        ["BorderSizePixel"] = 0,
        ["Position"] = UDim2.new(0, 0, 1, -1),
        ["Size"] = UDim2.new(1, 0, 0, 1),
    })
    table.insert(toasts, outer)
    arrangeNotices()
    tween(timer, { ["Size"] = UDim2.new(0, 0, 0, 1) }, duration, Enum.EasingStyle.Linear)
    task.delay(duration, function()
        local index = table.find(toasts, outer)
        if index then
            table.remove(toasts, index)
        end
        if outer.Parent then
            tween(outer, { ["Position"] = UDim2.fromOffset(-width - 20, outer.Position.Y.Offset) }, 0.25)
            task.delay(0.3, function()
                outer:Destroy()
            end)
        end
        arrangeNotices()
    end)
end

local function button(parent, properties, text, callback)
    local outer, fill = field(parent, properties)
    local caption = label(fill, { ["Text"] = text, ["Size"] = UDim2.fromScale(1, 1), ["TextXAlignment"] = CENTER })
    local click = hit(outer)
    click.MouseEnter:Connect(function()
        fill.BackgroundColor3 = theme.hover
    end)
    click.MouseLeave:Connect(function()
        fill.BackgroundColor3 = theme.field
    end)
    click.MouseButton1Click:Connect(function()
        caption.TextColor3 = theme.accent
        tween(caption, { ["TextColor3"] = theme.text }, 0.4)
        task.spawn(callback, caption)
    end)
    return caption, outer
end
local function addonStrip(row)
    local strip = make("Frame", row, {
        ["BackgroundTransparency"] = 1,
        ["AnchorPoint"] = Vector2.new(1, 0),
        ["Position"] = UDim2.new(1, -8, 0, 0),
        ["Size"] = UDim2.new(0, 120, 1, 0),
    })
    make("UIListLayout", strip, {
        ["FillDirection"] = Enum.FillDirection.Horizontal,
        ["HorizontalAlignment"] = Enum.HorizontalAlignment.Right,
        ["VerticalAlignment"] = Enum.VerticalAlignment.Center,
        ["Padding"] = UDim.new(0, 4),
        ["SortOrder"] = Enum.SortOrder.LayoutOrder,
    })
    return strip
end

-- ______________KEYBINDS__________
local listening
local binds = {}
local activeBinds = {}
local SHORT = {
    ["None"] = "-",
    ["LeftShift"] = "lshift",
    ["RightShift"] = "rshift",
    ["LeftControl"] = "lctrl",
    ["RightControl"] = "rctrl",
    ["LeftAlt"] = "lalt",
    ["RightAlt"] = "ralt",
    ["MouseButton1"] = "mb1",
    ["MouseButton2"] = "mb2",
    ["MouseButton3"] = "mb3",
    ["Insert"] = "ins",
    ["Delete"] = "del",
    ["CapsLock"] = "caps",
    ["PageUp"] = "pgup",
    ["PageDown"] = "pgdn",
    ["Return"] = "enter",
    ["Backquote"] = "`",
}
local function keyName(key)
    return SHORT[key] or string.lower(tostring(key))
end
local function matches(input, key)
    if not key or key == "None" then
        return false
    end
    if input.UserInputType == Enum.UserInputType.Keyboard then
        return input.KeyCode.Name == key
    end
    return input.UserInputType.Name == key
end
local function keyButton(parent, keyFlag, default, mode, withModes, order)
    local value = { ["key"] = default or "None", ["mode"] = mode or "Toggle" }
    local waiting, boundAt = false, -1
    local bind = make("TextButton", parent, {
        ["BackgroundTransparency"] = 1,
        ["BorderSizePixel"] = 0,
        ["AutoButtonColor"] = false,
        ["Font"] = FONT,
        ["TextSize"] = SMALL,
        ["TextColor3"] = theme.dark,
        ["Text"] = "",
        ["LayoutOrder"] = order or 0,
        ["Size"] = UDim2.fromOffset(24, 14),
    })
    local function render()
        local text = waiting and "[...]" or ("[" .. keyName(value.key) .. "]")
        bind.Text = text
        bind.TextColor3 = waiting and theme.accent or theme.dark
        bind.Size = UDim2.fromOffset(textWidth(text, SMALL) + 2, 14)
    end
    setters[keyFlag] = function(v)
        if type(v) == "table" then
            value = { ["key"] = tostring(v.key or "None"), ["mode"] = v.mode or value.mode }
        end
        render()
        emit(keyFlag, { ["key"] = value.key, ["mode"] = value.mode })
    end
    bind.MouseButton1Click:Connect(function()
        if listening then
            listening.finish(false)
        end
        waiting = true
        render()
        listening = {
            ["finish"] = function(name)
                waiting = false
                if name then
                    value.key = name
                    boundAt = os.clock()
                end
                setters[keyFlag](value)
            end,
        }
    end)
    bind.MouseEnter:Connect(function()
        if not waiting then
            bind.TextColor3 = theme.dim
        end
    end)
    bind.MouseLeave:Connect(function()
        if not waiting then
            bind.TextColor3 = theme.dark
        end
    end)
    if withModes then
        bind.MouseButton2Click:Connect(function()
            if waiting or os.clock() - boundAt < 0.4 then
                return
            end
            openList(bind, { "Toggle", "Hold", "Always" }, function(option)
                return value.mode == option
            end, function(option)
                value.mode = option
                setters[keyFlag](value)
            end)
        end)
    end
    setters[keyFlag](value)
    return bind
end

-- ______________COLOR PICKER__________
local function openPicker(anchor, value, onChange)
    if popup and popup.anchor == anchor then
        closePopup()
        return
    end
    closePopup()
    local h, s, v = value.c:ToHSV()
    local a = value.a or 0
    local outer, inner = panel(overlay, theme.group, { ["Size"] = UDim2.fromOffset(186, 204) })
    place(outer, anchor, 186, 204, true)

    local svOuter = make("Frame", inner, {
        ["BackgroundColor3"] = theme.edge,
        ["BorderSizePixel"] = 0,
        ["Position"] = UDim2.fromOffset(6, 6),
        ["Size"] = UDim2.fromOffset(152, 152),
    })
    local sv = make(
        "Frame",
        svOuter,
        { ["BorderSizePixel"] = 0, ["Position"] = UDim2.fromOffset(1, 1), ["Size"] = UDim2.new(1, -2, 1, -2) }
    )
    local white =
        make("Frame", sv, { ["BorderSizePixel"] = 0, ["Size"] = UDim2.fromScale(1, 1), ["BackgroundColor3"] = theme.bright })
    make("UIGradient", white, { ["Transparency"] = NumberSequence.new(0, 1) })
    local black =
        make("Frame", sv, { ["BorderSizePixel"] = 0, ["Size"] = UDim2.fromScale(1, 1), ["BackgroundColor3"] = theme.edge })
    make("UIGradient", black, { ["Transparency"] = NumberSequence.new(1, 0), ["Rotation"] = 90 })
    local svCursor = make("Frame", sv, {
        ["AnchorPoint"] = Vector2.new(0.5, 0.5),
        ["Size"] = UDim2.fromOffset(4, 4),
        ["BackgroundColor3"] = theme.bright,
        ["BorderColor3"] = theme.edge,
        ["BorderSizePixel"] = 1,
    })

    local hueOuter = make("Frame", inner, {
        ["BackgroundColor3"] = theme.edge,
        ["BorderSizePixel"] = 0,
        ["Position"] = UDim2.fromOffset(164, 6),
        ["Size"] = UDim2.fromOffset(14, 152),
    })
    local hue = make("Frame", hueOuter, {
        ["BorderSizePixel"] = 0,
        ["BackgroundColor3"] = theme.bright,
        ["Position"] = UDim2.fromOffset(1, 1),
        ["Size"] = UDim2.new(1, -2, 1, -2),
    })
    local rainbow = {}
    for i = 0, 6 do
        table.insert(rainbow, gradientPoint(i / 6, Color3.fromHSV(i / 6, 1, 1)))
    end
    make("UIGradient", hue, { ["Color"] = ColorSequence.new(rainbow), ["Rotation"] = 90 })
    local hueCursor = make("Frame", hue, {
        ["AnchorPoint"] = Vector2.new(0, 0.5),
        ["Size"] = UDim2.new(1, 0, 0, 2),
        ["BackgroundColor3"] = theme.bright,
        ["BorderColor3"] = theme.edge,
        ["BorderSizePixel"] = 1,
    })

    local alphaOuter = make("Frame", inner, {
        ["BackgroundColor3"] = theme.edge,
        ["BorderSizePixel"] = 0,
        ["Position"] = UDim2.fromOffset(6, 162),
        ["Size"] = UDim2.fromOffset(172, 10),
    })
    local alphaTrack = make("Frame", alphaOuter, {
        ["BorderSizePixel"] = 0,
        ["BackgroundColor3"] = rgb(38, 38, 38),
        ["Position"] = UDim2.fromOffset(1, 1),
        ["Size"] = UDim2.new(1, -2, 1, -2),
    })
    local alphaFill = make("Frame", alphaTrack, { ["BorderSizePixel"] = 0, ["Size"] = UDim2.fromScale(1, 1) })
    make("UIGradient", alphaFill, { ["Transparency"] = NumberSequence.new(0, 1) })
    local alphaCursor = make("Frame", alphaTrack, {
        ["AnchorPoint"] = Vector2.new(0.5, 0),
        ["Size"] = UDim2.new(0, 2, 1, 0),
        ["BackgroundColor3"] = theme.bright,
        ["BorderColor3"] = theme.edge,
        ["BorderSizePixel"] = 1,
    })

    local _, hexFill = field(inner, { ["Position"] = UDim2.fromOffset(6, 178), ["Size"] = UDim2.fromOffset(72, 18) })
    local hexBox = make("TextBox", hexFill, {
        ["BackgroundTransparency"] = 1,
        ["BorderSizePixel"] = 0,
        ["Font"] = FONT,
        ["TextSize"] = SMALL,
        ["TextColor3"] = theme.text,
        ["ClearTextOnFocus"] = false,
        ["Size"] = UDim2.fromScale(1, 1),
        ["Text"] = "",
    })
    local _, alphaBoxFill = field(inner, { ["Position"] = UDim2.fromOffset(80, 178), ["Size"] = UDim2.fromOffset(36, 18) })
    local alphaBox = make("TextBox", alphaBoxFill, {
        ["BackgroundTransparency"] = 1,
        ["BorderSizePixel"] = 0,
        ["Font"] = FONT,
        ["TextSize"] = SMALL,
        ["TextColor3"] = theme.text,
        ["ClearTextOnFocus"] = false,
        ["Size"] = UDim2.fromScale(1, 1),
        ["Text"] = "",
        ["TextXAlignment"] = CENTER,
    })

    local function render(changed)
        local color = Color3.fromHSV(h, s, v)
        sv.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
        svCursor.Position = UDim2.fromScale(s, 1 - v)
        hueCursor.Position = UDim2.fromScale(0, h)
        alphaFill.BackgroundColor3 = color
        alphaCursor.Position = UDim2.fromScale(a, 0)
        if not alphaBox:IsFocused() then
            alphaBox.Text = math.floor(a * 100 + 0.5) .. "%"
        end
        if not hexBox:IsFocused() then
            hexBox.Text = "#" .. string.upper(color:ToHex())
        end
        if changed then
            onChange(color, a)
        end
    end
    local function area(gui, callback)
        local grab = hit(gui)
        grab.InputBegan:Connect(function(input)
            if input.UserInputType ~= CLICK then
                return
            end
            drag = {
                ["move"] = function(pos)
                    local p, size = gui.AbsolutePosition, gui.AbsoluteSize
                    callback(math.clamp((pos.X - p.X) / size.X, 0, 1), math.clamp((pos.Y - p.Y) / size.Y, 0, 1))
                    render(true)
                end,
            }
            drag.move(pointerPosition())
        end)
    end
    area(sv, function(x, y)
        s, v = x, 1 - y
    end)
    area(hue, function(_, y)
        h = y
    end)
    area(alphaTrack, function(x)
        a = x
    end)
    hexBox.FocusLost:Connect(function()
        local hex = string.match(hexBox.Text, "^#?(%x%x%x%x%x%x)$")
        if hex then
            local ok, color = pcall(Color3.fromHex, hex)
            if ok then
                h, s, v = color:ToHSV()
            end
        end
        render(hex ~= nil)
    end)
    alphaBox.FocusLost:Connect(function()
        local num = string.match(alphaBox.Text, "^(%d+)%%?$")
        if num then
            a = math.clamp(tonumber(num) or 0, 0, 100) / 100
        end
        render(num ~= nil)
    end)
    button(inner, { ["Position"] = UDim2.fromOffset(118, 178), ["Size"] = UDim2.fromOffset(60, 18) }, "Copy", function()
        if type(setclipboard) == "function" then
            pcall(setclipboard, "#" .. string.upper(Color3.fromHSV(h, s, v):ToHex()))
        end
    end)
    render(false)
    popup = { ["frame"] = outer, ["anchor"] = anchor }
end
local function colorSwatch(parent, flag, default, alpha, order)
    local value = { ["c"] = default or theme.bright, ["a"] = alpha or 0 }
    local swatch = make("TextButton", parent, {
        ["BackgroundColor3"] = theme.edge,
        ["BorderSizePixel"] = 0,
        ["AutoButtonColor"] = false,
        ["Text"] = "",
        ["LayoutOrder"] = order or 1,
        ["Size"] = UDim2.fromOffset(16, 9),
    })
    local back = make("Frame", swatch, {
        ["BackgroundColor3"] = rgb(40, 40, 40),
        ["BorderSizePixel"] = 0,
        ["Position"] = UDim2.fromOffset(1, 1),
        ["Size"] = UDim2.new(1, -2, 1, -2),
    })
    local fill = make("Frame", back, { ["BorderSizePixel"] = 0, ["Size"] = UDim2.fromScale(1, 1) })
    make("UIGradient", fill, { ["Color"] = SHADE, ["Rotation"] = 90 })
    setters[flag] = function(v)
        if type(v) == "table" and typeof(v.c) == "Color3" then
            value = { ["c"] = v.c, ["a"] = math.clamp(tonumber(v.a) or 0, 0, 1) }
        end
        fill.BackgroundColor3 = value.c
        fill.BackgroundTransparency = value.a
        emit(flag, { ["c"] = value.c, ["a"] = value.a })
    end
    swatch.MouseButton1Click:Connect(function()
        openPicker(swatch, value, function(color, transparency)
            setters[flag]({ ["c"] = color, ["a"] = transparency })
        end)
    end)
    swatch.MouseEnter:Connect(function()
        swatch.BackgroundColor3 = theme.dim
    end)
    swatch.MouseLeave:Connect(function()
        swatch.BackgroundColor3 = theme.edge
    end)
    setters[flag](value)
    return swatch
end

-- ______________CONTROLS__________
local Group = {}
Group.__index = Group

function Group:row(height)
    self.order = self.order + 1
    return make("Frame", self.holder, {
        ["BackgroundTransparency"] = 1,
        ["Size"] = UDim2.new(1, 0, 0, height),
        ["LayoutOrder"] = self.order,
    })
end

function Group:toggle(settings)
    local flag = settings.flag
    local row = self:row(16)
    local click = hit(row, { ["Size"] = UDim2.new(0, 24 + textWidth(settings.label), 1, 0) })
    local box = make("Frame", row, {
        ["BackgroundColor3"] = theme.edge,
        ["BorderSizePixel"] = 0,
        ["Position"] = UDim2.fromOffset(8, 3),
        ["Size"] = UDim2.fromOffset(10, 10),
    })
    local fill = make("Frame", box, {
        ["BackgroundColor3"] = theme.off,
        ["BorderSizePixel"] = 0,
        ["Position"] = UDim2.fromOffset(1, 1),
        ["Size"] = UDim2.new(1, -2, 1, -2),
    })
    make("UIGradient", fill, { ["Color"] = SHADE, ["Rotation"] = 90 })
    local text = label(row, {
        ["Text"] = settings.label,
        ["Position"] = UDim2.fromOffset(24, 0),
        ["Size"] = UDim2.new(1, -32, 1, 0),
        ["TextColor3"] = theme.dim,
    })
    local strip = addonStrip(row)
    local state, hovered = false, false
    local function render(animate)
        local color = state and theme.accent or (hovered and theme.offHover or theme.off)
        if animate then
            tween(fill, { ["BackgroundColor3"] = color }, 0.12)
            tween(box, { ["Size"] = UDim2.fromOffset(state and 11 or 10, state and 11 or 10) }, 0.08)
            task.delay(0.08, function()
                if box.Parent then tween(box, { ["Size"] = UDim2.fromOffset(10, 10) }, 0.1) end
            end)
        else
            fill.BackgroundColor3 = color
        end
        text.TextColor3 = hovered and theme.bright or (state and theme.text or theme.dim)
    end
    setters[flag] = function(v)
        state = v == true
        render(true)
        emit(flag, state)
    end
    onAccent(function()
        if state then
            fill.BackgroundColor3 = theme.accent
        end
    end)
    click.MouseButton1Click:Connect(function()
        setters[flag](not state)
    end)
    click.MouseEnter:Connect(function()
        hovered = true
        render(false)
    end)
    click.MouseLeave:Connect(function()
        hovered = false
        render(false)
    end)
    if settings.key then
        local keyFlag = flag .. "_key"
        keyButton(strip, keyFlag, settings.key, settings.mode, true, 0)
        table.insert(binds, { ["flag"] = flag, ["keyFlag"] = keyFlag, ["label"] = settings.bindName or settings.label })
        bindFlags[flag], bindFlags[keyFlag] = true, true
        on(keyFlag, function(v)
            activeBinds[flag] = v.mode == "Always"
            kbDirty = true
        end)
        on(flag, function(enabled)
            if not enabled then
                activeBinds[flag] = false
            end
            kbDirty = true
        end)
    end
    if settings.color then
        colorSwatch(strip, flag .. "_color", settings.color, settings.alpha, 1)
    end
    if settings.color2 then
        colorSwatch(strip, flag .. "_color2", settings.color2, settings.alpha2, 2)
    end
    state = settings.default == true
    render(false)
    emit(flag, state)
end

function Group:slider(settings)
    local flag, min, max, step = settings.flag, settings.min, settings.max, settings.step or 1
    local decimals, probe = 0, step
    while probe < 0.999 and decimals < 4 do
        probe = probe * 10
        decimals = decimals + 1
    end
    local row = self:row(30)
    local text = label(row, {
        ["Text"] = settings.label,
        ["Position"] = UDim2.fromOffset(8, 0),
        ["Size"] = UDim2.new(1, -16, 0, 14),
        ["TextColor3"] = theme.dim,
    })
    local valueText = label(row, {
        ["AnchorPoint"] = Vector2.new(1, 0),
        ["Position"] = UDim2.new(1, -8, 0, 0),
        ["Size"] = UDim2.new(0, 90, 0, 14),
        ["TextXAlignment"] = RIGHT,
    })
    local _, track = field(row, { ["Position"] = UDim2.fromOffset(8, 17), ["Size"] = UDim2.new(1, -16, 0, 8) })
    local bar =
        make("Frame", track, { ["BackgroundColor3"] = theme.accent, ["BorderSizePixel"] = 0, ["Size"] = UDim2.fromScale(0, 1) })
    paint(bar, "BackgroundColor3")
    make("UIGradient", bar, { ["Color"] = SHADE, ["Rotation"] = 90 })
    local grab = hit(row, { ["Position"] = UDim2.fromOffset(4, 13), ["Size"] = UDim2.new(1, -8, 0, 16) })
    local value = min
    local function updateValue(v, animate)
        v = math.clamp(tonumber(v) or min, min, max)
        v = min + math.floor((v - min) / step + 0.5) * step
        v = math.clamp(tonumber(string.format("%." .. decimals .. "f", v)) or min, min, max)
        value = v
        local pct = (max > min) and (v - min) / (max - min) or 0
        if animate then
            tween(bar, { ["Size"] = UDim2.fromScale(pct, 1) }, 0.08)
        else
            bar.Size = UDim2.fromScale(pct, 1)
        end
        valueText.Text = string.format("%." .. decimals .. "f", v) .. (settings.suffix or "")
        emit(flag, v)
    end
    setters[flag] = function(v)
        updateValue(v, true)
    end
    grab.InputBegan:Connect(function(input)
        if input.UserInputType ~= CLICK then
            return
        end
        drag = {
            ["move"] = function(pos)
                local p, size = track.AbsolutePosition, track.AbsoluteSize
                local nextValue = min + math.clamp((pos.X - p.X) / size.X, 0, 1) * (max - min)
                updateValue(nextValue, false)
            end,
        }
        drag.move(pointerPosition())
    end)
    grab.MouseEnter:Connect(function()
        track.BackgroundColor3 = theme.hover
        text.TextColor3 = theme.bright
    end)
    grab.MouseLeave:Connect(function()
        track.BackgroundColor3 = theme.field
        text.TextColor3 = theme.dim
    end)
    updateValue(settings.default or min, false)
    return value
end

function Group:dropdown(settings)
    local flag, options = settings.flag, settings.options
    local row = self:row(22)
    local outer, box = field(row, { ["Position"] = UDim2.fromOffset(8, 2), ["Size"] = UDim2.new(1, -16, 0, 18) })
    local text = label(box, {
        ["Position"] = UDim2.fromOffset(6, 0),
        ["Size"] = UDim2.new(1, -22, 1, 0),
        ["RichText"] = true,
        ["TextTruncate"] = Enum.TextTruncate.AtEnd,
    })
    local arrow = label(box, {
        ["Text"] = "+",
        ["AnchorPoint"] = Vector2.new(1, 0),
        ["Position"] = UDim2.new(1, -4, 0, 0),
        ["Size"] = UDim2.new(0, 10, 1, 0),
        ["TextColor3"] = theme.dark,
        ["TextXAlignment"] = CENTER,
    })
    local click = hit(outer)
    local value
    local function render()
        local shown
        if settings.multi then
            local picked = {}
            for _, option in ipairs(options) do
                if value[option] then
                    table.insert(picked, option)
                end
            end
            shown = #picked > 0 and table.concat(picked, ", ") or "None"
        else
            shown = value
        end
        text.Text = string.format('<font color="#%s">%s:</font> %s', theme.dim:ToHex(), escape(settings.label), escape(shown))
    end
    setters[flag] = function(v)
        if settings.multi then
            local chosen = {}
            if type(v) == "table" then
                for key, item in pairs(v) do
                    if type(key) == "number" and table.find(options, item) then
                        chosen[item] = true
                    elseif type(key) == "string" and item and table.find(options, key) then
                        chosen[key] = true
                    end
                end
            end
            value = chosen
            local copy = {}
            for key in pairs(chosen) do
                copy[key] = true
            end
            emit(flag, copy)
        else
            value = table.find(options, v) and v or options[1]
            emit(flag, value)
        end
        render()
    end
    click.MouseButton1Click:Connect(function()
        arrow.Text = "-"
        openList(
            outer,
            options,
            function(option)
                if settings.multi then
                    return value[option] == true
                end
                return value == option
            end,
            function(option)
                if settings.multi then
                    local nextValue = {}
                    for key in pairs(value) do
                        nextValue[key] = true
                    end
                    nextValue[option] = not value[option] or nil
                    setters[flag](nextValue)
                else
                    setters[flag](option)
                end
            end,
            settings.multi,
            function()
                arrow.Text = "+"
            end
        )
        if not popup then
            arrow.Text = "+"
        end
    end)
    click.MouseEnter:Connect(function()
        box.BackgroundColor3 = theme.hover
    end)
    click.MouseLeave:Connect(function()
        box.BackgroundColor3 = theme.field
    end)
    if settings.multi then
        setters[flag](settings.default or {})
    else
        setters[flag](settings.default or options[1])
    end
end

function Group:buttons(list)
    local row = self:row(22)
    local n = #list
    local spare = (16 + (n - 1) * 4) / n
    for i, settings in ipairs(list) do
        button(row, {
            ["Position"] = UDim2.new((i - 1) / n, 8 - (i - 1) * spare + (i - 1) * 4, 0, 2),
            ["Size"] = UDim2.new(1 / n, -spare, 0, 18),
        }, settings.label, settings.callback)
    end
end
function Group:button(settings)
    self:buttons({ settings })
end

function Group:textbox(settings)
    local row = self:row(22)
    local _, fill = field(row, { ["Position"] = UDim2.fromOffset(8, 2), ["Size"] = UDim2.new(1, -16, 0, 18) })
    local box = make("TextBox", fill, {
        ["BackgroundTransparency"] = 1,
        ["BorderSizePixel"] = 0,
        ["Font"] = FONT,
        ["TextSize"] = SIZE,
        ["TextColor3"] = theme.text,
        ["PlaceholderText"] = settings.placeholder or settings.label,
        ["PlaceholderColor3"] = theme.dark,
        ["Text"] = "",
        ["ClearTextOnFocus"] = false,
        ["TextXAlignment"] = LEFT,
        ["TextTruncate"] = Enum.TextTruncate.AtEnd,
        ["Position"] = UDim2.fromOffset(6, 0),
        ["Size"] = UDim2.new(1, -12, 1, 0),
    })
    box.Focused:Connect(function()
        fill.BackgroundColor3 = theme.hover
    end)
    box.FocusLost:Connect(function(enter)
        fill.BackgroundColor3 = theme.field
        if settings.flag then
            emit(settings.flag, box.Text)
        end
        if settings.callback then
            task.spawn(settings.callback, box.Text, enter)
        end
    end)
    if settings.flag then
        setters[settings.flag] = function(v)
            box.Text = tostring(v or "")
            emit(settings.flag, box.Text)
        end
        setters[settings.flag](settings.default or "")
    end
    return box
end

function Group:keybind(settings)
    local row = self:row(16)
    label(row, {
        ["Text"] = settings.label,
        ["Position"] = UDim2.fromOffset(8, 0),
        ["Size"] = UDim2.new(1, -60, 1, 0),
        ["TextColor3"] = theme.dim,
    })
    keyButton(addonStrip(row), settings.flag, settings.default, settings.mode, settings.modes, 0)
end

function Group:colorpicker(settings)
    local row = self:row(16)
    label(row, {
        ["Text"] = settings.label,
        ["Position"] = UDim2.fromOffset(8, 0),
        ["Size"] = UDim2.new(1, -40, 1, 0),
        ["TextColor3"] = theme.dim,
    })
    colorSwatch(addonStrip(row), settings.flag, settings.default, settings.alpha, 1)
end

function Group:label(text)
    local row = self:row(15)
    label(row, {
        ["Text"] = text,
        ["Position"] = UDim2.fromOffset(8, 0),
        ["Size"] = UDim2.new(1, -16, 1, 0),
        ["TextSize"] = SMALL,
        ["TextColor3"] = theme.dark,
        ["TextTruncate"] = Enum.TextTruncate.AtEnd,
    })
    return row
end

function Group:custom(height)
    return self:row(height)
end

-- ______________MENU__________
local menuOpen = false
local menuMoving = false
local mainOuter, mainInner = panel(screen, theme.bg, {
    ["Name"] = "Main",
    ["Size"] = UDim2.fromOffset(655, 431),
    ["Position"] = UDim2.new(0.5, -569, 0.5, -210),
    ["ZIndex"] = 10,
    ["Visible"] = false,
})
make("TextButton", mainOuter, { ["Modal"] = true, ["BackgroundTransparency"] = 1, ["Text"] = "", ["Size"] = UDim2.fromOffset(0, 0) })

local function draggable(handle, window, ignore)
    handle.InputBegan:Connect(function(input)
        if input.UserInputType ~= CLICK or menuMoving then
            return
        end
        local start = pointerPosition()
        if ignore and inside(ignore, start) then
            return
        end
        local origin = window.AbsolutePosition
        closePopup()
        drag = {
            ["move"] = function(pos)
                local delta = pos - start
                window.Position = UDim2.fromOffset(origin.X + delta.X, origin.Y + delta.Y)
            end,
        }
    end)
end

local header =
    make("Frame", mainInner, { ["BackgroundColor3"] = theme.strip, ["BorderSizePixel"] = 0, ["Size"] = UDim2.new(1, 0, 0, 22) })
rule(mainInner, 22)
accentRule(mainInner, 23, true)
rule(mainInner, 24)
label(header, {
    ["RichText"] = true,
    ["Text"] = '<font color="#ffffff">erome</font><font color="#7aa2ff">.tv</font>',
    ["Size"] = UDim2.fromOffset(124, 22),
    ["TextXAlignment"] = CENTER,
    ["TextColor3"] = theme.bright,
})
local selector =
    make("Frame", header, { ["BackgroundColor3"] = theme.accent, ["BorderSizePixel"] = 0, ["Size"] = UDim2.fromOffset(0, 22) })
paint(selector, "BackgroundColor3")
make("UIGradient", selector, { ["Rotation"] = 90, ["Transparency"] = NumberSequence.new({ gradientPoint(0, 1), gradientPoint(1, 0.78) }) })

draggable(header, mainOuter)

local body = make("Frame", mainInner, {
    ["BackgroundTransparency"] = 1,
    ["Position"] = UDim2.fromOffset(0, 25),
    ["Size"] = UDim2.new(1, 0, 1, -44),
})
make("Frame", mainInner, {
    ["BackgroundColor3"] = theme.edge,
    ["BorderSizePixel"] = 0,
    ["Position"] = UDim2.new(0, 0, 1, -19),
    ["Size"] = UDim2.new(1, 0, 0, 1),
})
local footer = make("Frame", mainInner, {
    ["BackgroundColor3"] = theme.strip,
    ["BorderSizePixel"] = 0,
    ["Position"] = UDim2.new(0, 0, 1, -18),
    ["Size"] = UDim2.new(1, 0, 0, 18),
})
local footerSize = label(footer, {
    ["AnchorPoint"] = Vector2.new(1, 0),
    ["Position"] = UDim2.new(1, -18, 0, 0),
    ["Size"] = UDim2.new(0, 220, 1, 0),
    ["TextSize"] = SMALL,
    ["TextColor3"] = theme.dark,
    ["TextXAlignment"] = RIGHT,
    ["Text"] = "",
})
local function updateFooterSize()
    local s = mainOuter.AbsoluteSize
    footerSize.Text = string.format("%d x %d", math.floor(s.X + 0.5), math.floor(s.Y + 0.5))
end
mainOuter:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateFooterSize)
updateFooterSize()
draggable(footer, mainOuter)

local _, side =
    panel(body, theme.group, { ["Position"] = UDim2.fromOffset(6, 6), ["Size"] = UDim2.new(0, 112, 1, -12) })
make("UIGradient", side, { ["Color"] = ColorSequence.new(rgb(255, 255, 255), rgb(196, 196, 196)), ["Rotation"] = 90 })
local sideList = make("Frame", side, {
    ["BackgroundTransparency"] = 1,
    ["Position"] = UDim2.fromOffset(0, 4),
    ["Size"] = UDim2.new(1, 0, 1, -48),
})
local subSelector = make("Frame", sideList, {
    ["BackgroundTransparency"] = 1,
    ["Size"] = UDim2.new(1, 0, 0, 20),
    ["Visible"] = false,
    ["ZIndex"] = 2,
})
make("UIGradient", make("Frame", subSelector, {
    ["BackgroundColor3"] = rgb(36, 36, 36),
    ["BorderSizePixel"] = 0,
    ["Position"] = UDim2.fromOffset(0, 1),
    ["Size"] = UDim2.new(1, 0, 1, -2),
}), { ["Transparency"] = NumberSequence.new(0, 1) })
make("Frame", side, {
    ["BackgroundColor3"] = theme.line,
    ["BorderSizePixel"] = 0,
    ["Position"] = UDim2.new(0, 6, 1, -40),
    ["Size"] = UDim2.new(1, -12, 0, 1),
})
local _, avatarFill = field(side, { ["Position"] = UDim2.new(0, 6, 1, -33), ["Size"] = UDim2.fromOffset(28, 28) })
local selfAvatar = make("ImageLabel", avatarFill, { ["BackgroundTransparency"] = 1, ["Size"] = UDim2.fromScale(1, 1) })
label(side, {
    ["Text"] = player.DisplayName,
    ["Position"] = UDim2.new(0, 40, 1, -33),
    ["Size"] = UDim2.new(1, -44, 0, 14),
    ["TextTruncate"] = Enum.TextTruncate.AtEnd,
})
label(side, {
    ["Text"] = "@" .. string.lower(player.Name),
    ["Position"] = UDim2.new(0, 40, 1, -19),
    ["Size"] = UDim2.new(1, -44, 0, 12),
    ["TextSize"] = SMALL,
    ["TextColor3"] = theme.dark,
    ["TextTruncate"] = Enum.TextTruncate.AtEnd,
})

local content = make("Frame", body, {
    ["BackgroundTransparency"] = 1,
    ["Position"] = UDim2.fromOffset(124, 6),
    ["Size"] = UDim2.new(1, -130, 1, -12),
    ["ClipsDescendants"] = true,
})

local grip = hit(mainOuter, {
    ["AnchorPoint"] = Vector2.new(1, 1),
    ["Position"] = UDim2.new(1, -4, 1, -4),
    ["Size"] = UDim2.fromOffset(9, 9),
    ["ZIndex"] = 2,
})
local gripDots = {}
for _, p in ipairs({ { 6, 0 }, { 3, 3 }, { 6, 3 }, { 0, 6 }, { 3, 6 }, { 6, 6 } }) do
    table.insert(
        gripDots,
        make("Frame", grip, {
            ["BackgroundColor3"] = theme.dark,
            ["BorderSizePixel"] = 0,
            ["Position"] = UDim2.fromOffset(p[1], p[2]),
            ["Size"] = UDim2.fromOffset(2, 2),
        })
    )
end
local function paintGrip(color)
    for _, dot in ipairs(gripDots) do
        dot.BackgroundColor3 = color
    end
end
grip.MouseEnter:Connect(function()
    paintGrip(theme.accent)
end)
grip.MouseLeave:Connect(function()
    paintGrip(theme.dark)
end)
grip.InputBegan:Connect(function(input)
    if input.UserInputType ~= CLICK then
        return
    end
    local start, base = pointerPosition(), mainOuter.AbsoluteSize
    closePopup()
    drag = {
        ["move"] = function(pos)
            local delta = pos - start
            mainOuter.Size = UDim2.fromOffset(math.max(560, base.X + delta.X), math.max(340, base.Y + delta.Y))
        end,
        ["stop"] = function()
            local size = mainOuter.AbsoluteSize
            notify(string.format("Menu size %d x %d", size.X, size.Y), 2)
        end,
    }
end)

-- ______________PLAYER LIST__________
local relations = {}
local RELATIONS = { "Relation1", "Relation2", "Relation3" }
local RELATION_COLORS = {
    ["Relation1"] = rgb(220, 60, 60),
    ["Relation2"] = rgb(60, 120, 220),
    ["Relation3"] = rgb(60, 200, 80),
}
local function relationOf(target)
    return relations[target.UserId] or "Relation1"
end
local function relationColor(relation)
    return RELATION_COLORS[relation] or theme.dark
end
local thumbs = {}
local function loadAvatar(userId, image, still)
    if thumbs[userId] then
        image.Image = thumbs[userId]
        return
    end
    image.Image = ""
    task.spawn(function()
        local ok, url = pcall(function()
            return Players:GetUserThumbnailAsync(userId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48)
        end)
        if ok and type(url) == "string" then
            thumbs[userId] = url
            if image.Parent and (not still or still()) then
                image.Image = url
            end
        end
    end)
end
loadAvatar(player.UserId, selfAvatar)

local playerList = { ["rows"] = {}, ["selected"] = nil }
local paintPlayers: () -> ()
local paintSpectate: () -> ()
local spectating, spectateBefore
local function setSpectate(target)
    local camera = workspace.CurrentCamera
    if not camera then
        return
    end
    local humanoid = target and target.Character and target.Character:FindFirstChildOfClass("Humanoid")
    if humanoid then
        if not spectating then
            spectateBefore = camera.CameraSubject
        end
        spectating = target
        camera.CameraSubject = humanoid
    elseif spectating then
        spectating = nil
        local own = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
        camera.CameraSubject = own or spectateBefore
    end
    if paintSpectate then
        paintSpectate()
    end
end
-- ______________CLEANUP__________
local function closeMenu()
    if not state.alive then
        return
    end
    state.alive = false
    pcall(setSpectate, nil)
    for _, connection in ipairs(state.connections) do
        connection:Disconnect()
    end
    for i = #state.cleanups, 1, -1 do
        pcall(state.cleanups[i])
    end
end

connect(screen.Destroying, closeMenu)

do
    local outer, inner = panel(mainOuter, theme.bg, {
        ["Name"] = "PlayerList",
        ["Size"] = UDim2.new(0, 440, 1, 0),
        ["Position"] = UDim2.new(1, 6, 0, 0),
        ["Visible"] = false,
    })
    playerList.outer = outer
    local head =
        make("Frame", inner, { ["BackgroundColor3"] = theme.strip, ["BorderSizePixel"] = 0, ["Size"] = UDim2.new(1, 0, 0, 20) })
    label(head, { ["Text"] = "Players", ["Position"] = UDim2.fromOffset(6, 0), ["Size"] = UDim2.fromOffset(206, 20), ["TextXAlignment"] = CENTER })
    playerList.count = label(head, {
        ["Position"] = UDim2.fromOffset(218, 0),
        ["Size"] = UDim2.new(1, -224, 1, 0),
        ["TextXAlignment"] = CENTER,
        ["TextSize"] = SMALL,
        ["TextColor3"] = rgb(60, 120, 220),
    })
    rule(inner, 20)
    accentRule(inner, 21, true)
    rule(inner, 22)
    draggable(head, mainOuter)

    local _, searchFill = field(inner, { ["Position"] = UDim2.fromOffset(6, 29), ["Size"] = UDim2.new(0, 206, 0, 16) })
    playerList.searchBox = make("TextBox", searchFill, {
        ["BackgroundTransparency"] = 1,
        ["BorderSizePixel"] = 0,
        ["Font"] = FONT,
        ["TextSize"] = SMALL,
        ["TextColor3"] = theme.text,
        ["PlaceholderText"] = "Search",
        ["PlaceholderColor3"] = theme.dark,
        ["Text"] = "",
        ["ClearTextOnFocus"] = false,
        ["TextXAlignment"] = CENTER,
        ["Size"] = UDim2.fromScale(1, 1),
    })
    local _, listInner =
        panel(inner, theme.group, { ["Position"] = UDim2.fromOffset(6, 51), ["Size"] = UDim2.new(0, 206, 1, -57) })
    playerList.list = make("ScrollingFrame", listInner, {
        ["BackgroundTransparency"] = 1,
        ["BorderSizePixel"] = 0,
        ["Position"] = UDim2.fromOffset(0, 2),
        ["Size"] = UDim2.new(1, 0, 1, -4),
        ["CanvasSize"] = UDim2.new(),
        ["ScrollBarThickness"] = 2,
        ["ScrollingDirection"] = Enum.ScrollingDirection.Y,
    })
    playerList.glow = make("Frame", playerList.list, {
        ["BackgroundColor3"] = theme.accent,
        ["BorderSizePixel"] = 0,
        ["Size"] = UDim2.new(1, -4, 0, 18),
        ["Position"] = UDim2.fromOffset(2, 0),
        ["Visible"] = false,
    })
    paint(playerList.glow, "BackgroundColor3")
    make("UIGradient", playerList.glow, { ["Rotation"] = 90, ["Transparency"] = NumberSequence.new({ gradientPoint(0, 1), gradientPoint(1, 0.78) }) })
    paint(playerList.list, "ScrollBarImageColor3")

    local _, info =
        panel(inner, theme.group, { ["Position"] = UDim2.fromOffset(218, 29), ["Size"] = UDim2.new(1, -224, 1, -35) })
    local card = make("Frame", info, { ["BackgroundTransparency"] = 1, ["Size"] = UDim2.fromScale(1, 1) })
    local _, portrait = field(card, { ["Position"] = UDim2.fromOffset(8, 8), ["Size"] = UDim2.fromOffset(50, 50) })
    playerList.avatar = make("ImageLabel", portrait, { ["BackgroundTransparency"] = 1, ["Size"] = UDim2.fromScale(1, 1) })
    playerList.name = label(card, {
        ["Position"] = UDim2.fromOffset(66, 9),
        ["Size"] = UDim2.new(1, -74, 0, 14),
        ["TextColor3"] = theme.bright,
        ["TextTruncate"] = Enum.TextTruncate.AtEnd,
    })
    playerList.user = label(card, {
        ["Position"] = UDim2.fromOffset(66, 24),
        ["Size"] = UDim2.new(1, -74, 0, 12),
        ["TextSize"] = SMALL,
        ["TextColor3"] = theme.dim,
        ["TextTruncate"] = Enum.TextTruncate.AtEnd,
    })
    playerList.id = label(card, {
        ["Position"] = UDim2.fromOffset(66, 38),
        ["Size"] = UDim2.new(1, -74, 0, 12),
        ["TextSize"] = SMALL,
        ["TextColor3"] = theme.dark,
    })
    make("Frame", card, {
        ["BackgroundColor3"] = theme.line,
        ["BorderSizePixel"] = 0,
        ["Position"] = UDim2.fromOffset(8, 66),
        ["Size"] = UDim2.new(1, -16, 0, 1),
    })
    playerList.preview = make("ViewportFrame", card, {
        ["BackgroundTransparency"] = 1,
        ["Position"] = UDim2.fromOffset(8, 72),
        ["Size"] = UDim2.new(1, -16, 1, -208),
        ["Ambient"] = rgb(180, 180, 180),
        ["LightColor"] = rgb(255, 255, 255),
        ["LightDirection"] = Vector3.new(-1, -1, -1),
    })
    playerList.previewWorld = make("WorldModel", playerList.preview)
    playerList.previewCamera = make("Camera", playerList.preview, { ["FieldOfView"] = 35 })
    playerList.preview.CurrentCamera = playerList.previewCamera
    playerList.previewNote = label(playerList.preview, {
        ["Size"] = UDim2.fromScale(1, 1),
        ["TextXAlignment"] = CENTER,
        ["TextSize"] = SMALL,
    })
    label(card, {
        ["Text"] = "Health",
        ["Position"] = UDim2.new(0, 8, 1, -79),
        ["Size"] = UDim2.new(0.5, 0, 0, 14),
        ["TextSize"] = SMALL,
        ["TextColor3"] = theme.dim,
    })
    playerList.healthText = label(card, {
        ["AnchorPoint"] = Vector2.new(1, 0),
        ["Position"] = UDim2.new(1, -8, 1, -79),
        ["Size"] = UDim2.new(0.5, 0, 0, 14),
        ["TextSize"] = SMALL,
        ["TextXAlignment"] = RIGHT,
    })
    local _, healthTrack = field(card, { ["Position"] = UDim2.new(0, 8, 1, -62), ["Size"] = UDim2.new(1, -16, 0, 8) })
    playerList.healthBar = make("Frame", healthTrack, {
        ["BorderSizePixel"] = 0,
        ["Size"] = UDim2.fromScale(0, 1),
    })
    make("UIGradient", playerList.healthBar, { ["Color"] = SHADE, ["Rotation"] = 90 })
    playerList.stats = {}
    for i, key in ipairs({ "Team", "Account" }) do
        local y = -128 + (i - 1) * 15
        label(card, {
            ["Text"] = key,
            ["Position"] = UDim2.new(0, 8, 1, y),
            ["Size"] = UDim2.new(0.5, 0, 0, 14),
            ["TextSize"] = SMALL,
            ["TextColor3"] = theme.dim,
        })
        playerList.stats[key] = label(card, {
            ["AnchorPoint"] = Vector2.new(1, 0),
            ["Position"] = UDim2.new(1, -8, 1, y),
            ["Size"] = UDim2.new(0.6, 0, 0, 14),
            ["TextSize"] = SMALL,
            ["TextXAlignment"] = RIGHT,
        })
    end

    local relOuter, relFill = field(card, { ["Position"] = UDim2.new(0, 8, 1, -50), ["Size"] = UDim2.new(1, -16, 0, 18) })
    playerList.relText =
        label(relFill, { ["Position"] = UDim2.fromOffset(6, 0), ["Size"] = UDim2.new(1, -20, 1, 0), ["RichText"] = true })
    local relArrow = label(relFill, {
        ["Text"] = "+",
        ["AnchorPoint"] = Vector2.new(1, 0),
        ["Position"] = UDim2.new(1, -4, 0, 0),
        ["Size"] = UDim2.new(0, 10, 1, 0),
        ["TextColor3"] = theme.dark,
        ["TextXAlignment"] = CENTER,
    })
    local relHit = hit(relOuter)
    relHit.MouseEnter:Connect(function()
        relFill.BackgroundColor3 = theme.hover
    end)
    relHit.MouseLeave:Connect(function()
        relFill.BackgroundColor3 = theme.field
    end)
    relHit.MouseButton1Click:Connect(function()
        local target = playerList.selected
        if not target then
            return
        end
        relArrow.Text = "-"
        openList(
            relOuter,
            RELATIONS,
            function(option)
                return relationOf(target) == option
            end,
            function(option)
                relations[target.UserId] = option ~= "Relation1" and option or nil
                fire("relations", relations)
                paintPlayers()
            end,
            false,
            function()
                relArrow.Text = "+"
            end,
            relationColor
        )
        if not popup then
            relArrow.Text = "+"
        end
    end)

    playerList.specText = button(
        card,
        { ["Position"] = UDim2.new(0, 8, 1, -28), ["Size"] = UDim2.new(0.5, -10, 0, 18) },
        "Spectate",
        function()
            local target = playerList.selected
            if target and spectating ~= target then
                setSpectate(target)
            else
                setSpectate(nil)
            end
        end
    )
    button(
        card,
        { ["Position"] = UDim2.new(0.5, 2, 1, -28), ["Size"] = UDim2.new(0.5, -10, 0, 18) },
        "Copy name",
        function()
            local target = playerList.selected or player
            if type(setclipboard) == "function" then
                pcall(setclipboard, target.Name)
                notify("Copied " .. target.Name)
            else
                notify("No clipboard access")
            end
        end
    )
end
paintSpectate = function()
    if playerList.specText then
        playerList.specText.Text = (spectating and spectating == playerList.selected) and "Stop" or "Spectate"
    end
end
paintPlayers = function()
    local glow = playerList.glow
    local chosenRow
    for target, row in pairs(playerList.rows) do
        local chosen = target == playerList.selected
        local relation = relationOf(target)
        row.rel.Text = relation
        row.rel.TextColor3 = relationColor(relation)
        row.name.TextColor3 = chosen and theme.bright or theme.text
        row.button.BackgroundTransparency = (not chosen and row.hover) and 0.5 or 1
        if chosen then
            chosenRow = row
        end
    end
    if not chosenRow then
        glow.Visible = false
    elseif glow.Visible then
        tween(glow, { ["Position"] = chosenRow.button.Position }, 0.22)
    else
        glow.Position = chosenRow.button.Position
        glow.Visible = true
    end
    local target = playerList.selected
    if target then
        local relation = relationOf(target)
        playerList.relText.Text = string.format(
            '<font color="#%s">Relation:</font> <font color="#%s">%s</font>',
            theme.dim:ToHex(),
            relationColor(relation):ToHex(),
            relation
        )
    else
        playerList.relText.Text = string.format('<font color="#%s">You</font>', theme.dim:ToHex())
    end
    paintSpectate()
end
-- ______________HEALTH__________
local HP_NAMES = { ["health"] = true, ["hp"] = true, ["currenthealth"] = true }
local MAX_NAMES = { ["maxhealth"] = true, ["maxhp"] = true }
local function customHealth(target, character, humanoid)
    local places = { character, humanoid, target }
    for _, owner in ipairs({ character, target }) do
        for _, child in ipairs(owner:GetChildren()) do
            if child:IsA("Folder") or child:IsA("Configuration") then
                table.insert(places, child)
            end
        end
    end
    local hp, max
    local function take(name, value)
        local key = string.lower(name)
        if type(value) ~= "number" or value ~= value then
            return
        end
        if HP_NAMES[key] then
            hp = hp or value
        elseif MAX_NAMES[key] then
            max = max or value
        end
    end
    for _, place in ipairs(places) do
        for name, value in pairs(place:GetAttributes()) do
            take(name, value)
        end
        for _, child in ipairs(place:GetChildren()) do
            if child:IsA("NumberValue") or child:IsA("IntValue") then
                take(child.Name, child.Value)
            end
        end
        if hp and max then
            break
        end
    end
    return hp, max
end
local function readHealth(target)
    local character = target.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not humanoid then
        return nil, nil
    end
    local hp, max = humanoid.Health, humanoid.MaxHealth
    local broken = hp ~= hp or max ~= max or max <= 0 or max > 1e6 or hp > 1e6
    local custom, customMax = customHealth(target, character, humanoid)
    if custom and (broken or (hp >= max and custom < (customMax or max))) then
        if customMax and customMax > 0 then
            max = customMax
        elseif broken then
            max = 100
        end
        return math.max(0, custom), math.max(max, custom)
    end
    if broken then
        return math.huge, math.huge
    end
    return math.max(0, hp), max
end

function playerList.update(force)
    if not ((mainOuter.Visible and playerList.outer.Visible) or force) then
        return
    end
    local target = playerList.selected or player
    playerList.stats.Team.Text = target.Team and target.Team.Name or "None"
    playerList.stats.Team.TextColor3 = target.Team and target.TeamColor.Color or theme.text
    playerList.stats.Account.Text = target.AccountAge .. " days"

    local health, maximum = readHealth(target)
    local ratio, shown = 0, nil
    if health == math.huge then
        ratio, shown = 1, "inf"
    elseif health and health > 0 then
        ratio, shown = math.clamp(health / maximum, 0, 1), tostring(math.ceil(health))
    end
    if playerList.healthBar.Size.X.Scale ~= ratio then
        tween(playerList.healthBar, { ["Size"] = UDim2.fromScale(ratio, 1) }, 0.2)
    end
    playerList.healthBar.BackgroundColor3 = Color3.fromHSV(ratio / 3, 0.45, 0.55)
    playerList.healthText.Text = shown or "Dead"
    playerList.healthText.TextColor3 = shown and Color3.fromHSV(ratio / 3, 0.4, 0.75) or theme.dark
end

-- ______________PLAYER PREVIEW__________
local previewRequest = 0
local previewAngle = 0
local previewCenter = Vector3.zero
local previewRadius = 5

local BODY_PARTS = {}
for _, name in ipairs({
    "Head", "Torso", "HumanoidRootPart", "Left Arm", "Right Arm", "Left Leg", "Right Leg",
    "UpperTorso", "LowerTorso", "LeftUpperArm", "LeftLowerArm", "LeftHand", "RightUpperArm", "RightLowerArm", "RightHand",
    "LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot",
}) do
    BODY_PARTS[name] = true
end

local function accessorySpot(handle, bodyAtts, model)
    for _, att in ipairs(handle:GetChildren()) do
        local body = att:IsA("Attachment") and bodyAtts[att.Name]
        if body then
            return body.WorldCFrame * att.CFrame:Inverse()
        end
    end
    for _, w in ipairs(handle:GetChildren()) do
        if w:IsA("Weld") then
            if w.Part0 == handle and w.Part1 and w.Part1:IsDescendantOf(model) then
                return w.Part1.CFrame * w.C1 * w.C0:Inverse()
            elseif w.Part1 == handle and w.Part0 and w.Part0:IsDescendantOf(model) then
                return w.Part0.CFrame * w.C0 * w.C1:Inverse()
            end
        end
    end
    return nil
end

local function prepareModel(model)
    for _, child in ipairs(model:GetChildren()) do
        if child:IsA("Tool") or child:IsA("BackpackItem") then
            child:Destroy()
        end
    end
    for _, part in ipairs(model:GetDescendants()) do
        if part:IsA("BasePart") then
            part.Anchored = true
            part.CanCollide = false
        elseif part:IsA("Script") or part:IsA("LocalScript") then
            part:Destroy()
        end
    end
    model.Parent = playerList.previewWorld
    model:PivotTo(CFrame.new())
    local bodyAtts = {}
    for _, att in ipairs(model:GetDescendants()) do
        if att:IsA("Attachment") and att.Parent and BODY_PARTS[att.Parent.Name] then
            bodyAtts[att.Name] = att
        end
    end
    for _, acc in ipairs(model:GetChildren()) do
        local handle = acc:IsA("Accoutrement") and acc:FindFirstChild("Handle")
        if handle and handle:IsA("BasePart") then
            local spot = accessorySpot(handle, bodyAtts, model)
            if spot then
                for _, joint in ipairs(handle:GetChildren()) do
                    if joint:IsA("JointInstance") or joint:IsA("WeldConstraint") or joint:IsA("RigidConstraint") then
                        joint:Destroy()
                    end
                end
                handle.CFrame = spot
            end
        end
    end
    local low, high
    for _, part in ipairs(model:GetDescendants()) do
        if part:IsA("BasePart") and BODY_PARTS[part.Name] then
            local half = part.Size / 2
            low = low and low:Min(part.Position - half) or part.Position - half
            high = high and high:Max(part.Position + half) or part.Position + half
        end
    end
    if low then
        previewCenter = (low + high) / 2
        previewRadius = math.clamp((high - low).Magnitude / 2, 2, 8)
    else
        previewCenter = Vector3.zero
        previewRadius = 4
    end
    previewAngle = 0
    playerList.previewNote.Text = ""
end

local function loadPreview(target)
    previewRequest = previewRequest + 1
    local request = previewRequest
    playerList.previewWorld:ClearAllChildren()
    playerList.previewNote.Text = target and "Loading avatar" or ""
    if not target then
        return
    end
    task.spawn(function()
        local function stale()
            return not state.alive or request ~= previewRequest or (playerList.selected or player) ~= target
        end
        local character = target.Character
        if character and character:FindFirstChild("HumanoidRootPart") then
            local ok, clone = pcall(character.Clone, character)
            if ok and clone then
                if stale() then
                    clone:Destroy()
                else
                    prepareModel(clone)
                end
                return
            end
        end
        local done, result = false, nil
        task.spawn(function()
            local ok, model = pcall(function()
                local description = Players:GetHumanoidDescriptionFromUserIdAsync(target.UserId)
                local created = Players:CreateHumanoidModelFromDescriptionAsync(description, Enum.HumanoidRigType.R6)
                description:Destroy()
                return created
            end)
            if done then
                if ok then
                    model:Destroy()
                end
                return
            end
            done = true
            result = ok and model or nil
        end)
        local waited = 0
        while not done and waited < 8 do
            waited = waited + task.wait(0.25)
        end
        done = true
        if stale() then
            if result then
                result:Destroy()
            end
            return
        end
        if not result then
            playerList.previewNote.Text = "Avatar unavailable"
            return
        end
        prepareModel(result)
    end)
end

function playerList.select(target)
    playerList.selected = target
    local show = target or player
    loadPreview(show)
    playerList.name.Text = show.DisplayName
    playerList.user.Text = "@" .. show.Name
    playerList.id.Text = "id " .. show.UserId
    loadAvatar(show.UserId, playerList.avatar, function()
        return (playerList.selected or player) == show
    end)
    paintPlayers()
    playerList.update(true)
end
function playerList.rebuild(exclude)
    for _, row in pairs(playerList.rows) do
        row.button:Destroy()
    end
    playerList.rows = {}
    local query = string.lower(string.match(playerList.searchBox.Text, "^%s*(.-)%s*$") or "")
    local function found(text)
        return string.find(string.lower(text), query, 1, true) ~= nil
    end
    local list = {}
    for _, target in ipairs(Players:GetPlayers()) do
        if target ~= player and target ~= exclude and target.Parent == Players then
            if query == "" or found(target.DisplayName) or found(target.Name) then
                table.insert(list, target)
            end
        end
    end
    table.sort(list, function(a, b)
        return string.lower(a.DisplayName) < string.lower(b.DisplayName)
    end)
    for i, target in ipairs(list) do
        local row = {}
        row.button = hit(playerList.list, {
            ["Size"] = UDim2.new(1, -4, 0, 18),
            ["Position"] = UDim2.fromOffset(2, (i - 1) * 18),
            ["BackgroundColor3"] = theme.selected,
        })
        row.name = label(row.button, {
            ["Text"] = target.DisplayName,
            ["Position"] = UDim2.fromOffset(6, 0),
            ["Size"] = UDim2.new(1, -66, 1, 0),
            ["TextTruncate"] = Enum.TextTruncate.AtEnd,
        })
        row.rel = label(row.button, {
            ["AnchorPoint"] = Vector2.new(1, 0),
            ["Position"] = UDim2.new(1, -6, 0, 0),
            ["Size"] = UDim2.new(0, 58, 1, 0),
            ["TextXAlignment"] = RIGHT,
            ["TextSize"] = SMALL,
        })
        row.button.MouseEnter:Connect(function()
            row.hover = true
            paintPlayers()
        end)
        row.button.MouseLeave:Connect(function()
            row.hover = false
            paintPlayers()
        end)
        row.button.MouseButton1Click:Connect(function()
            if playerList.selected == target then
                playerList.select(nil)
            else
                playerList.select(target)
            end
        end)
        playerList.rows[target] = row
    end
    playerList.list.CanvasSize = UDim2.fromOffset(0, #list * 18 + 2)
    playerList.count.Text = tostring(#list)
    if playerList.selected and not playerList.rows[playerList.selected] then
        playerList.select(nil)
    end
    paintPlayers()
    playerList.update(true)
end

-- ______________KEYBIND LIST__________
local keybindList = {}
do
    local outer, inner = panel(screen, theme.bg, {
        ["Name"] = "Keybinds",
        ["Size"] = UDim2.fromOffset(196, 44),
        ["Position"] = UDim2.new(0, 12, 0.42, 0),
        ["ZIndex"] = 8,
        ["Visible"] = false,
    })
    keybindList.outer = outer
    local head =
        make("Frame", inner, { ["BackgroundColor3"] = theme.strip, ["BorderSizePixel"] = 0, ["Size"] = UDim2.new(1, 0, 0, 18) })
    label(head, { ["Text"] = "Keybinds", ["Position"] = UDim2.fromOffset(8, 0), ["Size"] = UDim2.new(1, -16, 1, 0) })
    accentRule(inner, 18, true)
    keybindList.holder = make(
        "Frame",
        inner,
        { ["BackgroundTransparency"] = 1, ["Position"] = UDim2.fromOffset(0, 22), ["Size"] = UDim2.new(1, 0, 1, -22) }
    )
    draggable(head, outer)
end
function keybindList.refresh()
    for _, child in ipairs(keybindList.holder:GetChildren()) do
        child:Destroy()
    end
    local count = 0
    for _, bind in ipairs(binds) do
        local key = flags[bind.keyFlag]
        if key and key.key ~= "None" then
            local y = count * 15
            count = count + 1
            local active = flags[bind.flag] == true and (key.mode == "Always" or activeBinds[bind.flag] == true)
            label(keybindList.holder, {
                ["Text"] = bind.label,
                ["Position"] = UDim2.fromOffset(8, y),
                ["Size"] = UDim2.new(1, -96, 0, 15),
                ["TextSize"] = SMALL,
                ["TextColor3"] = active and theme.text or theme.dark,
                ["TextTruncate"] = Enum.TextTruncate.AtEnd,
            })
            label(keybindList.holder, {
                ["Text"] = "[" .. keyName(key.key) .. "] " .. string.lower(key.mode),
                ["AnchorPoint"] = Vector2.new(1, 0),
                ["Position"] = UDim2.new(1, -8, 0, y),
                ["Size"] = UDim2.new(0, 90, 0, 15),
                ["TextSize"] = SMALL,
                ["TextXAlignment"] = RIGHT,
                ["TextColor3"] = active and theme.accent or theme.dark,
            })
        end
    end
    if count == 0 then
        label(keybindList.holder, {
            ["Text"] = "No binds set",
            ["Position"] = UDim2.fromOffset(8, 0),
            ["Size"] = UDim2.new(1, -16, 0, 15),
            ["TextSize"] = SMALL,
            ["TextColor3"] = theme.dark,
        })
        count = 1
    end
    keybindList.outer.Size = UDim2.fromOffset(196, 28 + count * 15)
end

-- ______________WATERMARK__________
local watermark = {}
do
    local outer, inner = panel(screen, theme.bg, {
        ["Name"] = "Watermark",
        ["AnchorPoint"] = Vector2.new(1, 0),
        ["Position"] = UDim2.new(1, -12, 0, 12),
        ["Size"] = UDim2.fromOffset(220, 22),
        ["ZIndex"] = 7,
        ["Visible"] = false,
    })
    watermark.outer = outer
    accentRule(inner, 0, true)
    watermark.text = label(inner, { ["Position"] = UDim2.fromOffset(8, 1), ["Size"] = UDim2.new(1, -16, 1, -1), ["RichText"] = true })
end
function watermark.update(fps)
    if not watermark.outer.Visible then
        return
    end
    local ping = 0
    local ok, value = pcall(function()
        return Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
    end)
    if ok and type(value) == "number" then
        ping = value
    else
        pcall(function()
            ping = player:GetNetworkPing() * 1000
        end)
    end
    local info = table.concat({
        string.lower(player.Name),
        (fps or 0) .. " fps",
        math.floor(ping + 0.5) .. " ms",
        os.date("%H:%M"),
    }, " | ")
    watermark.text.Text = string.format(
        '<font color="#ffffff">erome</font><font color="#%s">.tv</font> | %s',
        theme.accent:ToHex(),
        escape(info)
    )
    watermark.outer.Size = UDim2.fromOffset(textWidth("erome.tv | " .. info) + 18, 22)
end

-- ______________TABS__________
local tabs, currentTab = {}, nil
local tabX = 124

local function updateTabs()
    for _, tab in ipairs(tabs) do
        if tab == currentTab then
            tab.label.TextColor3 = theme.bright
        else
            tab.label.TextColor3 = tab.hover and theme.dim or theme.dark
        end
        for _, page in ipairs(tab.subs) do
            if tab.current == page then
                page.label.TextColor3 = theme.bright
            else
                page.label.TextColor3 = page.hover and theme.text or theme.dim
            end
        end
    end
end
local function selectPage(page, snap)
    local tab = page.tab
    local wasVisible = page.page.Visible
    for _, other in ipairs(tab.subs) do
        other.page.Visible = other == page
    end
    if not wasVisible then
        page.page.Position = UDim2.fromOffset(0, 6)
        tween(page.page, { ["Position"] = UDim2.fromOffset(0, 0) }, 0.2)
    end
    local spot = UDim2.fromOffset(0, ((table.find(tab.subs, page) or 1) - 1) * 20)
    if snap or not subSelector.Visible then
        subSelector.Position = spot
        subSelector.Visible = true
    else
        tween(subSelector, { ["Position"] = spot }, 0.22)
    end
    tab.current = page
    closePopup()
    updateTabs()
end
local function selectTab(tab)
    if currentTab ~= tab then
        for _, other in ipairs(tabs) do
            other.side.Visible = other == tab
            if other ~= tab then
                for _, page in ipairs(other.subs) do
                    page.page.Visible = false
                end
            end
        end
        tween(selector, { ["Position"] = UDim2.fromOffset(tab.x, 0), ["Size"] = UDim2.fromOffset(tab.w, 22) }, 0.22)
    end
    currentTab = tab
    selectPage(tab.current or tab.subs[1], true)
end
local function newTab(name)
    local width = textWidth(name) + 18
    local tab = { ["name"] = name, ["subs"] = {}, ["x"] = tabX, ["w"] = width }
    tab.button = hit(header, { ["Position"] = UDim2.fromOffset(tabX, 0), ["Size"] = UDim2.new(0, width, 1, 0), ["ZIndex"] = 2 })
    tab.label = label(tab.button, {
        ["Text"] = name,
        ["Size"] = UDim2.fromScale(1, 1),
        ["TextXAlignment"] = CENTER,
        ["TextColor3"] = theme.dark,
    })
    tabX = tabX + width
    tab.side = make("Frame", sideList, { ["BackgroundTransparency"] = 1, ["Size"] = UDim2.fromScale(1, 1), ["Visible"] = false })
    make("UIListLayout", tab.side, { ["SortOrder"] = Enum.SortOrder.LayoutOrder })
    tab.button.MouseButton1Click:Connect(function()
        selectTab(tab)
    end)
    tab.button.MouseEnter:Connect(function()
        tab.hover = true
        updateTabs()
    end)
    tab.button.MouseLeave:Connect(function()
        tab.hover = false
        updateTabs()
    end)
    table.insert(tabs, tab)
    return tab
end
local function newPage(tab, name)
    local page = { ["tab"] = tab, ["name"] = name, ["groups"] = {} }
    page.button = hit(tab.side, { ["Size"] = UDim2.new(1, 0, 0, 20), ["LayoutOrder"] = #tab.subs + 1 })
    page.label = label(page.button, {
        ["Text"] = name,
        ["Position"] = UDim2.fromOffset(12, 0),
        ["Size"] = UDim2.new(1, -14, 1, 0),
        ["TextColor3"] = theme.dim,
    })
    page.page = make("ScrollingFrame", content, {
        ["BackgroundTransparency"] = 1,
        ["BorderSizePixel"] = 0,
        ["Size"] = UDim2.fromScale(1, 1),
        ["CanvasSize"] = UDim2.new(),
        ["ScrollBarThickness"] = 2,
        ["ScrollingDirection"] = Enum.ScrollingDirection.Y,
        ["ElasticBehavior"] = Enum.ElasticBehavior.Never,
        ["Visible"] = false,
    })
    paint(page.page, "ScrollBarImageColor3")
    page.columns = {}
    local heights = { 0, 0 }
    for i = 1, 2 do
        local column = make("Frame", page.page, {
            ["BackgroundTransparency"] = 1,
            ["Position"] = UDim2.new((i - 1) * 0.5, i == 1 and 0 or 2, 0, 0),
            ["Size"] = UDim2.new(0.5, -6, 0, 0),
        })
        local layout =
            make("UIListLayout", column, { ["SortOrder"] = Enum.SortOrder.LayoutOrder, ["Padding"] = UDim.new(0, 8) })
        layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
            heights[i] = layout.AbsoluteContentSize.Y
            column.Size = UDim2.new(0.5, -6, 0, heights[i])
            page.page.CanvasSize = UDim2.fromOffset(0, math.max(heights[1], heights[2]) + 2)
        end)
        page.columns[i] = column
    end
    page.page:GetPropertyChangedSignal("CanvasPosition"):Connect(closePopup)
    page.button.MouseButton1Click:Connect(function()
        selectPage(page)
    end)
    page.button.MouseEnter:Connect(function()
        page.hover = true
        updateTabs()
    end)
    page.button.MouseLeave:Connect(function()
        page.hover = false
        updateTabs()
    end)
    table.insert(tab.subs, page)
    return page
end
local function newGroup(page, title, column)
    local outer, inner = panel(page.columns[column or 1], theme.group, {
        ["Size"] = UDim2.new(1, 0, 0, 40),
        ["LayoutOrder"] = #page.groups + 1,
    })
    make("UIGradient", inner, { ["Color"] = ColorSequence.new(rgb(255, 255, 255), rgb(205, 205, 205)), ["Rotation"] = 90 })
    label(inner, { ["Text"] = title, ["Position"] = UDim2.fromOffset(8, 2), ["Size"] = UDim2.new(1, -16, 0, 15) })
    local divider = make("Frame", inner, {
        ["BackgroundColor3"] = theme.bright,
        ["BorderSizePixel"] = 0,
        ["Position"] = UDim2.fromOffset(6, 18),
        ["Size"] = UDim2.new(1, -12, 0, 1),
    })
    local shade = make("UIGradient", divider)
    onAccent(function(color)
        shade.Color =
            ColorSequence.new({ gradientPoint(0, color), gradientPoint(0.22, theme.line), gradientPoint(0.5, theme.edge), gradientPoint(0.78, theme.line), gradientPoint(1, theme.line) })
    end)
    local holder = make(
        "Frame",
        inner,
        { ["BackgroundTransparency"] = 1, ["Position"] = UDim2.fromOffset(0, 23), ["Size"] = UDim2.new(1, 0, 0, 0) }
    )
    local layout =
        make("UIListLayout", holder, { ["SortOrder"] = Enum.SortOrder.LayoutOrder, ["Padding"] = UDim.new(0, 2) })
    layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        local y = layout.AbsoluteContentSize.Y
        holder.Size = UDim2.new(1, 0, 0, y)
        outer.Size = UDim2.new(1, 0, 0, y + 33)
    end)
    local group = setmetatable({ ["holder"] = holder, ["order"] = 0 }, Group)
    table.insert(page.groups, group)
    return group
end

playerList.searchBox:GetPropertyChangedSignal("Text"):Connect(function()
    playerList.rebuild()
end)

-- ______________MENU ANIMATION__________
local menuTweens = {}
local menuFade = {}
local menuPosition = mainOuter.Position
local menuAnimation = 0

local function setMenu(open)
    if menuOpen == open then
        return
    end
    menuOpen = open
    menuAnimation = menuAnimation + 1
    local animation = menuAnimation
    closePopup()
    drag = nil
    if listening then
        local pending = listening
        listening = nil
        pending.finish(false)
    end
    for _, activeTween in ipairs(menuTweens) do
        activeTween:Cancel()
    end
    table.clear(menuTweens)

    if not menuMoving then
        menuPosition = mainOuter.Position
        table.clear(menuFade)
        local objects = mainOuter:GetDescendants()
        table.insert(objects, mainOuter)
        for _, object in ipairs(objects) do
            local properties = {}
            if object:IsA("GuiObject") then
                properties.BackgroundTransparency = object.BackgroundTransparency
            end
            if object:IsA("TextLabel") or object:IsA("TextButton") or object:IsA("TextBox") then
                properties.TextTransparency = object.TextTransparency
                properties.TextStrokeTransparency = object.TextStrokeTransparency
            elseif object:IsA("ImageLabel") or object:IsA("ImageButton") or object:IsA("ViewportFrame") then
                properties.ImageTransparency = object.ImageTransparency
            elseif object:IsA("UIStroke") then
                properties.Transparency = object.Transparency
            end
            if object:IsA("ScrollingFrame") then
                properties.ScrollBarImageTransparency = object.ScrollBarImageTransparency
            end
            if next(properties) then
                menuFade[object] = properties
            end
        end
        if open then
            mainOuter.Position = menuPosition + UDim2.fromOffset(0, 12)
            for object, properties in pairs(menuFade) do
                for property in pairs(properties) do
                    object[property] = 1
                end
            end
        end
    end

    menuMoving = true
    mainOuter.Visible = true
    playerList.outer.Visible = flags.ui_playerlist == true
    if open then
        playerList.update(true)
    else
        local focused = Input:GetFocusedTextBox()
        if focused and focused:IsDescendantOf(mainOuter) then
            focused:ReleaseFocus()
        end
    end
    for object, properties in pairs(menuFade) do
        if object.Parent then
            local target = {}
            for property, value in pairs(properties) do
                target[property] = open and value or 1
            end
            table.insert(menuTweens, tween(object, target, 0.18))
        end
    end
    table.insert(menuTweens, tween(mainOuter, {
        ["Position"] = open and menuPosition or menuPosition + UDim2.fromOffset(0, 12),
    }, 0.18))

    task.delay(0.18, function()
        if not state.alive or animation ~= menuAnimation then
            return
        end
        mainOuter.Visible = open
        mainOuter.Position = menuPosition
        for object, properties in pairs(menuFade) do
            if object.Parent then
                apply(object, properties)
            end
        end
        menuMoving = false
        table.clear(menuTweens)
        table.clear(menuFade)
    end)
end

-- ______________MENU SETTINGS__________
on("ui_playerlist", function(v)
    closePopup()
    playerList.outer.Visible = menuOpen and v == true
end)
on("ui_keybinds", function(v)
    keybindList.outer.Visible = v
    kbDirty = true
end)
on("ui_watermark", function(v)
    watermark.outer.Visible = v
    watermark.update()
end)
on("ui_accent", function(v)
    setAccent(v.c)
    paintPlayers()
end)
-- ______________CONFIGS__________
local function exploit(fn)
    return type(fn) == "function" and fn or nil
end
local files = {
    ["write"] = exploit(writefile),
    ["read"] = exploit(readfile),
    ["list"] = exploit(listfiles),
    ["remove"] = exploit(delfile),
    ["mkdir"] = exploit(makefolder),
    ["isdir"] = exploit(isfolder),
}
local configBase = "ero"
pcall(function()
    local appData = (os :: any).getenv("LOCALAPPDATA")
    if type(appData) == "string" and #appData > 0 then
        configBase = appData .. "\\ero"
    end
end)
local CONFIG = {
    ["root"] = configBase,
    ["dir"] = configBase .. "/configs",
    ["memory"] = {},
}
local useFiles = files.write ~= nil and files.read ~= nil and files.list ~= nil
local function cleanConfigName(name)
    local clean = string.gsub(tostring(name or ""), "[^%w%-_ ]", "")
    clean = string.match(clean, "^%s*(.-)%s*$") or ""
    return string.sub(clean, 1, 32)
end
local function configPath(name)
    return CONFIG.dir .. "/" .. name .. ".json"
end
local function ensureFolders()
    if files.mkdir and files.isdir then
        pcall(function()
            if not files.isdir(CONFIG.root) then
                files.mkdir(CONFIG.root)
            end
            if not files.isdir(CONFIG.dir) then
                files.mkdir(CONFIG.dir)
            end
        end)
    end
end
local function encodeConfig()
    local out = {}
    for flag, value in pairs(flags) do
        if type(value) == "table" and typeof(value.c) == "Color3" then
            out[flag] = { ["__color"] = { value.c.R, value.c.G, value.c.B, value.a or 0 } }
        else
            out[flag] = value
        end
    end
    out.__ts = os.time()
    return Http:JSONEncode(out)
end
local function decodeConfig(text)
    local ok, data = pcall(function()
        return Http:JSONDecode(text)
    end)
    if not ok or type(data) ~= "table" then
        return false
    end
    for flag, value in pairs(data) do
        if type(value) == "table" and type(value.__color) == "table" then
            local c = value.__color
            value = { ["c"] = Color3.new(c[1] or 1, c[2] or 1, c[3] or 1), ["a"] = c[4] or 0 }
        end
        if setters[flag] then
            pcall(setters[flag], value)
        end
    end
    return true
end
local function savedAt(raw)
    local ok, data = pcall(Http.JSONDecode, Http, raw)
    return ok and type(data) == "table" and tonumber(data.__ts) or 0
end
local function listConfigs()
    local items = {}
    if useFiles then
        pcall(function()
            if files.isdir and not files.isdir(CONFIG.dir) then
                return
            end
            for _, path in ipairs(files.list(CONFIG.dir)) do
                local name = string.match(tostring(path), "([^/\\]+)%.json$")
                if name then
                    local ok, raw = pcall(files.read, path)
                    table.insert(items, { ["name"] = name, ["ts"] = ok and savedAt(raw) or 0 })
                end
            end
        end)
    else
        for name, raw in pairs(CONFIG.memory) do
            table.insert(items, { ["name"] = name, ["ts"] = savedAt(raw) })
        end
    end
    table.sort(items, function(a, b)
        return string.lower(a.name) < string.lower(b.name)
    end)
    return items
end
local function saveConfig(name)
    name = cleanConfigName(name)
    if name == "" then
        notify("Type a config name first")
        return false
    end
    local data = encodeConfig()
    if useFiles then
        ensureFolders()
        if not pcall(files.write, configPath(name), data) then
            notify("Couldn't save " .. name)
            return false
        end
    else
        CONFIG.memory[name] = data
    end
    notify("Saved " .. name)
    return true
end
local function loadConfig(name)
    local data
    if useFiles then
        local ok, text = pcall(files.read, configPath(name))
        data = ok and text or nil
    else
        data = CONFIG.memory[name]
    end
    if data and decodeConfig(data) then
        notify("Loaded " .. name)
    else
        notify("Couldn't load " .. name)
    end
end
local function deleteConfig(name)
    if useFiles then
        if files.remove then
            pcall(files.remove, configPath(name))
        end
    else
        CONFIG.memory[name] = nil
    end
    notify("Deleted " .. name)
end

-- ______________MENU CONTENT__________
do
    local tab, page, group
    local options = { "Option A", "Option B", "Option C" }

    local function samplePage(name, prefix)
        page = newPage(tab, name)
        group = newGroup(page, "Checkboxes", 1)
        for i = 1, 4 do
            group:toggle({ ["flag"] = prefix .. "_toggle" .. i, ["label"] = "Toggle " .. i, ["key"] = "None" })
        end
        group = newGroup(page, "Option box", 2)
        for i = 1, 3 do
            group:dropdown({ ["flag"] = prefix .. "_dropdown" .. i, ["label"] = "Option " .. i, ["options"] = options })
        end
        group = newGroup(page, "Color picker", 1)
        for i = 1, 3 do
            local default = i == 2 and theme.accent or theme.bright
            group:colorpicker({ ["flag"] = prefix .. "_color" .. i, ["label"] = "Color " .. i, ["default"] = default })
        end
        group = newGroup(page, "Value slider", 2)
        for i, default in ipairs({ 50, 25, 75 }) do
            group:slider({ ["flag"] = prefix .. "_slider" .. i, ["label"] = "Value " .. i, ["min"] = 0, ["max"] = 100, ["default"] = default })
        end
    end

    -- ______________COMBAT__________
    tab = newTab("Combat")
    samplePage("SubTab1", "c1")
    samplePage("SubTab2", "c2")

    -- ______________VISUALS__________
    tab = newTab("Visuals")
    samplePage("SubTab1", "v1")
    samplePage("SubTab2", "v2")

    -- ______________SETTINGS__________
    tab = newTab("Settings")
    page = newPage(tab, "Menu")
    group = newGroup(page, "Menu", 1)
    group:keybind({ ["flag"] = "menu_key", ["label"] = "Menu key", ["default"] = "RightShift" })
    group:colorpicker({ ["flag"] = "ui_accent", ["label"] = "Accent", ["default"] = theme.accent })
    group:toggle({ ["flag"] = "ui_playerlist", ["label"] = "Player list", ["default"] = true })
    group:toggle({ ["flag"] = "ui_keybinds", ["label"] = "Keybind list" })
    group:toggle({ ["flag"] = "ui_watermark", ["label"] = "Watermark" })

    group = newGroup(page, "Session", 2)
    do
        local row = group:custom(42)
        local _, thumbFill = field(row, { ["Position"] = UDim2.fromOffset(8, 4), ["Size"] = UDim2.fromOffset(34, 34) })
        local thumb = make("ImageLabel", thumbFill, { ["BackgroundTransparency"] = 1, ["Size"] = UDim2.fromScale(1, 1) })
        local gameName = label(row, {
            ["Text"] = "Loading",
            ["Position"] = UDim2.fromOffset(50, 4),
            ["Size"] = UDim2.new(1, -58, 0, 14),
            ["TextTruncate"] = Enum.TextTruncate.AtEnd,
            ["TextColor3"] = theme.bright,
        })
        label(row, {
            ["Text"] = tostring(game.PlaceId),
            ["Position"] = UDim2.fromOffset(50, 20),
            ["Size"] = UDim2.new(1, -58, 0, 12),
            ["TextSize"] = SMALL,
            ["TextColor3"] = theme.dark,
        })
        task.spawn(function()
            local ok, info = pcall(function()
                return game:GetService("MarketplaceService"):GetProductInfoAsync(game.PlaceId)
            end)
            gameName.Text = ok and info and info.Name or "Unknown game"
            if ok and info and info.IconImageAssetId then
                thumb.Image = "rbxassetid://" .. info.IconImageAssetId
            end
        end)
    end
    group:buttons({
        {
            ["label"] = "Copy game ID",
            ["callback"] = function()
                if type(setclipboard) == "function" then
                    pcall(setclipboard, tostring(game.PlaceId))
                    notify("Copied " .. game.PlaceId)
                else
                    notify("No clipboard access")
                end
            end,
        },
        {
            ["label"] = "Rejoin",
            ["callback"] = function()
                pcall(function()
                    game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId, game.JobId)
                end)
            end,
        },
    })
    group:button({ ["label"] = "Detach", ["callback"] = closeMenu })

    page = newPage(tab, "Configs")
    group = newGroup(page, "Config", 1)
    local nameBox = group:textbox({ ["label"] = "Config name" })
    local refreshList
    group:button({
        ["label"] = "Save config",
        ["callback"] = function()
            if saveConfig(nameBox.Text) and refreshList then
                refreshList()
            end
        end,
    })
    if not useFiles then
        group:label("No file access, configs reset on rejoin")
    elseif configBase == "ero" then
        group:label("Saved in workspace\\ero\\configs")
    else
        group:label("Saved in %localappdata%\\ero\\configs")
    end

    group = newGroup(page, "Config list", 2)
    local holder = group:custom(150)
    local _, listFill = field(holder, { ["Position"] = UDim2.fromOffset(8, 2), ["Size"] = UDim2.new(1, -16, 1, -4) })
    listFill.BackgroundColor3 = rgb(17, 17, 17)
    local scroll = make("ScrollingFrame", listFill, {
        ["BackgroundTransparency"] = 1,
        ["BorderSizePixel"] = 0,
        ["Size"] = UDim2.fromScale(1, 1),
        ["CanvasSize"] = UDim2.new(),
        ["ScrollBarThickness"] = 2,
        ["ScrollingDirection"] = Enum.ScrollingDirection.Y,
    })
    paint(scroll, "ScrollBarImageColor3")
    local function rowButton(row, text, x, width, callback)
        local caption = button(row, {
            ["AnchorPoint"] = Vector2.new(1, 0.5),
            ["Position"] = UDim2.new(1, x, 0.5, 0),
            ["Size"] = UDim2.fromOffset(width, 14),
        }, text, callback or function() end)
        caption.TextSize = SMALL
    end
    local function addRow(i, name, date, onLoad, onDelete)
        local row = make("Frame", scroll, {
            ["BackgroundColor3"] = theme.selected,
            ["BackgroundTransparency"] = i % 2 == 0 and 0.5 or 1,
            ["BorderSizePixel"] = 0,
            ["Position"] = UDim2.fromOffset(0, (i - 1) * 18),
            ["Size"] = UDim2.new(1, -2, 0, 18),
        })
        label(row, {
            ["Text"] = name,
            ["Position"] = UDim2.fromOffset(6, 0),
            ["Size"] = UDim2.new(1, -164, 1, 0),
            ["TextTruncate"] = Enum.TextTruncate.AtEnd,
        })
        label(row, {
            ["Text"] = date,
            ["AnchorPoint"] = Vector2.new(1, 0),
            ["Position"] = UDim2.new(1, -98, 0, 0),
            ["Size"] = UDim2.new(0, 56, 1, 0),
            ["TextSize"] = SMALL,
            ["TextColor3"] = theme.dim,
            ["TextXAlignment"] = RIGHT,
        })
        rowButton(row, "Delete", -4, 46, onDelete)
        rowButton(row, "Load", -54, 38, onLoad)
    end
    refreshList = function()
        for _, child in ipairs(scroll:GetChildren()) do
            if child:IsA("GuiObject") then
                child:Destroy()
            end
        end
        local items = listConfigs()
        for i, item in ipairs(items) do
            local date = item.ts > 0 and os.date("%m/%d/%y", item.ts) or "--"
            addRow(i, item.name, date, function()
                nameBox.Text = item.name
                loadConfig(item.name)
            end, function()
                deleteConfig(item.name)
                refreshList()
            end)
        end
        if #items == 0 then
            addRow(1, "Config1", "11/10/26")
            addRow(2, "Config2", "11/08/26")
            addRow(3, "Config3", "11/05/26")
        end
        scroll.CanvasSize = UDim2.fromOffset(0, math.max(#items, 3) * 18)
    end
    group:button({ ["label"] = "Refresh", ["callback"] = refreshList })
    refreshList()
end

-- ______________INPUT__________
connect(Input.InputBegan, function(input, processed)
    local kind = input.UserInputType
    if listening then
        local name
        if kind == Enum.UserInputType.Keyboard then
            if input.KeyCode == Enum.KeyCode.Escape then
                name = false
            elseif input.KeyCode == Enum.KeyCode.Backspace or input.KeyCode == Enum.KeyCode.Delete then
                name = "None"
            else
                name = input.KeyCode.Name
            end
        elseif kind == Enum.UserInputType.MouseButton2 or kind == Enum.UserInputType.MouseButton3 then
            name = kind.Name
        elseif kind == CLICK then
            name = false
        end
        if name ~= nil then
            local pending = listening
            listening = nil
            pending.finish(name)
            return
        end
    end
    if popup and (kind == CLICK or kind == Enum.UserInputType.MouseButton2) then
        local pos = pointerPosition()
        if not inside(popup.frame, pos) and not inside(popup.anchor, pos) then
            closePopup()
        end
    end
    local menuKey = flags.menu_key
    if menuKey and matches(input, menuKey.key) then
        setMenu(not menuOpen)
        return
    end
    if Input:GetFocusedTextBox() or (processed and kind == Enum.UserInputType.Keyboard) then
        return
    end
    for _, bind in ipairs(binds) do
        local key = flags[bind.keyFlag]
        if flags[bind.flag] == true and key and matches(input, key.key) then
            if key.mode == "Toggle" then
                activeBinds[bind.flag] = not activeBinds[bind.flag]
                kbDirty = true
            elseif key.mode == "Hold" then
                activeBinds[bind.flag] = true
                kbDirty = true
            end
        end
    end
end)
connect(Input.InputEnded, function(input)
    if input.UserInputType == CLICK and drag then
        local finished = drag
        drag = nil
        if finished.stop then
            finished.stop()
        end
    end
    for _, bind in ipairs(binds) do
        local key = flags[bind.keyFlag]
        if key and key.mode == "Hold" and matches(input, key.key) then
            activeBinds[bind.flag] = false
            kbDirty = true
        end
    end
end)
connect(Input.InputChanged, function(input)
    if drag and input.UserInputType == Enum.UserInputType.MouseMovement then
        drag.move(pointerPosition())
    end
end)

-- ______________LOOP__________
local frames, lastTick = 0, os.clock()
connect(Run.RenderStepped, function(dt)
    if menuOpen and playerList.outer.Visible then
        previewAngle = (previewAngle + dt * 0.6) % (math.pi * 2)
        local size = playerList.preview.AbsoluteSize
        local aspect = math.max(0.1, size.X / math.max(size.Y, 1))
        local halfFov = math.atan(math.tan(math.rad(17.5)) * math.min(1, aspect))
        local distance = previewRadius / math.sin(halfFov) * 1.05
        local position = previewCenter + Vector3.new(math.sin(previewAngle), 0.12, -math.cos(previewAngle)) * distance
        playerList.previewCamera.CFrame = CFrame.lookAt(position, previewCenter)
    end
    frames = frames + 1
    local now = os.clock()
    local offset = Vector2.new(((now * 0.45) % 1.8) - 0.9, 0)
    for i = #shines, 1, -1 do
        local shine = shines[i]
        if shine.Parent then
            shine.Offset = offset
        else
            table.remove(shines, i)
        end
    end
    if kbDirty then
        kbDirty = false
        keybindList.refresh()
    end
    if now - lastTick >= 0.5 then
        local fps = math.floor(frames / (now - lastTick) + 0.5)
        frames, lastTick = 0, now
        watermark.update(fps)
        playerList.update(false)
    end
end)
connect(Players.PlayerAdded, function()
    task.defer(playerList.rebuild)
end)
connect(Players.PlayerRemoving, function(leaving)
    if spectating == leaving then
        setSpectate(nil)
    end
    task.defer(playerList.rebuild, leaving)
end)
connect(player.CharacterAdded, function()
    task.delay(0.5, function()
        if not state.alive then
            return
        end
        thumbs[player.UserId] = nil
        if not playerList.selected then
            playerList.select(nil)
        end
    end)
end)

-- ______________START__________
playerList.rebuild()
playerList.select(nil)
keybindList.refresh()
selectTab(tabs[1])

setMenu(true)
