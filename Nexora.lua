local AccentKey = "Accent"

local HomeScriptUsers = {}
local Discord = ""

local TweenService = game:GetService"TweenService"
local UserInputService = game:GetService"UserInputService"
local GuiService = game:GetService"GuiService"
local RunService = game:GetService"RunService"
local HttpService = game:GetService"HttpService"
local Players = game:GetService"Players"
local LocalPlayer = Players.LocalPlayer

local Nexora = {}
Nexora.Flags = {}
Nexora.Windows = {}

local function normalizeOptions(config2, aliases)
    local value2 = {}
    if type(config2) == "string" then
        value2.Name = config2
    elseif type(config2) == "table" then
        for index2, item in pairs(config2) do value2[index2] = item end
    end
    for index3, item2 in pairs(aliases or {}) do
        if value2[item2] == nil and value2[index3] ~= nil then value2[item2] = value2[index3] end
    end
    if value2.Range then
        value2.Min = value2.Min or value2.Range[1]
        value2.Max = value2.Max or value2.Range[2]
    end
    return value2
end

local attachControlMethods

local function registerControl(section, options, control, frame, controlType, callbackName)
    control._type = controlType
    control._frame = frame
    control._listeners = control._listeners or {}
    local flags = section and section.Window
    if options.Flag then
        Nexora.Flags[options.Flag] = control
        if flags then
            flags.Flags[options.Flag] = control
            callbackName = callbackName or "Callback"
            local data = options[callbackName]
            options[callbackName] = function(...)
                if type(data) == "function" then data(...) end
                flags:_autoSave()
            end
        end
    end
    function control:Destroy()
        if control._destroyed then return end
        control._destroyed = true
        for index4, item3 in ipairs(control._listeners) do item3() end
        control._listeners = {}
        if options.Flag then
            if Nexora.Flags[options.Flag] == control then Nexora.Flags[options.Flag] = nil end
            if flags and flags.Flags[options.Flag] == control then flags.Flags[options.Flag] = nil end
        end
        if flags then flags._controlsDirty = true end
        if frame then frame:Destroy() end
    end
    if frame then attachControlMethods(control, frame, options) end
    return control
end

local themeKeys = {
    "Background", "Surface", "Surface2", "Surface3",
    "Stroke", "StrokeHover", AccentKey,
    "AccentDark", "Text", "Muted", "Glow",
    "Warning", "Success", "Error"
}

local function rgb(red, green, blue) return Color3.fromRGB(red, green, blue) end

local ThemesUrl = "https://raw.githubusercontent.com/kielsvu/Nexora/refs/heads/main/Config/Themes.lua"

local function loadThemes()
    local themes = {}
    local success, config = pcall(function()
        local source = game:HttpGet(ThemesUrl)
        local chunk, compileError = loadstring(source)
        assert(type(chunk) == "function", compileError or "theme file could not be compiled")
        local result = chunk()
        assert(type(result) == "table", "theme file did not return a table")
        return result
    end)
    if not success then
        warn("[Nexora] could not load Config/Themes.lua: " .. tostring(config))
        return themes
    end

    local shared = type(config.Shared) == "table" and config.Shared or {}
    for name, colors in pairs(config) do
        if type(name) == "string" and name ~= "Shared" and name ~= "DefaultTheme" then
            if type(colors) ~= "table" then
                warn("[Nexora] theme skipped, not a table: " .. name)
            else
                local theme, missing = {}, {}
                for index5, key in ipairs(themeKeys) do
                    local color = colors[key]
                    if color == nil then color = shared[key] end
                    if typeof(color) == "Color3" then
                        theme[key] = color
                    else
                        table.insert(missing, key)
                    end
                end
                if #missing == 0 then
                    themes[name] = theme
                else
                    warn("[Nexora] theme skipped: " .. name .. " is missing " .. table.concat(missing, ", "))
                end
            end
        end
    end
    return themes, config.DefaultTheme
end

local function pickTheme(themes, preferred)
    if type(preferred) == "string" then
        if themes[preferred] then return preferred end
        warn("[Nexora] DefaultTheme is not a valid theme: " .. preferred)
    end
    if themes.Rose then return "Rose" end
    if themes.Default then return "Default" end
    local names = {}
    for name in pairs(themes) do table.insert(names, name) end
    table.sort(names)
    return names[1]
end

local loadedThemes, preferredTheme = loadThemes()
local activeTheme = pickTheme(loadedThemes, preferredTheme)

Nexora.Themes = loadedThemes
Nexora.ThemeName = activeTheme

if activeTheme then
    Nexora.Theme = table.clone(Nexora.Themes[activeTheme])
else
    warn("[Nexora] NO THEMES LOADED. Using a plain black and white display until Config/Themes.lua is fixed")
    local black, gray, white = Color3.new(0, 0, 0), Color3.new(.5, .5, .5), Color3.new(1, 1, 1)
    Nexora.Theme = {
        Background = black, Surface = black, Surface2 = black, Surface3 = gray,
        Stroke = gray, StrokeHover = white, Accent = white, AccentDark = black,
        Text = white, Muted = gray, Glow = white,
        Warning = white, Success = white, Error = white
    }
end

Nexora.Assets = {
    Shadow = "rbxassetid://6014261993",
    Glow = "rbxassetid://8992230677",
    Logo = "rbxassetid://103859712365480"
}

local iconLibrary
local function loadIconLibrary()
    if iconLibrary ~= nil then return iconLibrary end
    local success2, success3 = pcall(function()
        local value3 = game:HttpGet"https://raw.githubusercontent.com/Footagesus/Icons/refs/heads/main/lucide/dist/Icons.lua"
        return loadstring(value3)()
    end)
    if success2 and type(success3) == "table" then
        iconLibrary = success3
    else
        iconLibrary = false
        warn("[Nexora] lucide icons unavailable: " .. tostring(success3))
    end
    return iconLibrary
end

local CustomFontUrls = {
    ValleySans = {
        Regular = "https://raw.githubusercontent.com/HelsinkiTypeStudio/valley-sans/main/fonts/ttf/ValleySans-Regular.ttf",
        Medium = "https://raw.githubusercontent.com/HelsinkiTypeStudio/valley-sans/main/fonts/ttf/ValleySans-Medium.ttf",
        SemiBold = "https://raw.githubusercontent.com/HelsinkiTypeStudio/valley-sans/main/fonts/ttf/ValleySans-SemiBold.ttf"
    }
}

local FontWeights = {
    Regular = {400, Enum.FontWeight.Regular},
    Medium = {500, Enum.FontWeight.Medium},
    SemiBold = {600, Enum.FontWeight.SemiBold},
    Bold = {700, Enum.FontWeight.Bold}
}

function Nexora:LoadFont(value4)
    local callback = "function"
    value4 = normalizeOptions(value4, {})
    if type(writefile) ~= callback or type(isfile) ~= callback or typeof(getcustomasset) ~= callback then
        warn"[Nexora] custom fonts need writefile, isfile and getcustomasset"
        return false
    end
    local value5 = value4.Name or "CustomFont"
    local group = value4.Weights or CustomFontUrls[value5]
    if type(group) ~= "table" then
        warn("[Nexora] no font weights for " .. value5)
        return false
    end
    local data2 = value4.Folder or "NexoraFonts"
    pcall(function()
        if type(isfolder) == "function" and type(makefolder) == "function" and not isfolder(data2) then
            makefolder(data2)
        end
    end)
    local items = {}
    for index6, item4 in pairs(group) do
        local element = FontWeights[index6]
        if element then
            local frame2, group2 = data2 .. "/" .. value5 .. "-" .. index6 .. ".ttf", true
            if not isfile(frame2) then
                group2 = pcall(function() writefile(frame2, game:HttpGet(item4)) end)
            end
            if group2 then
                table.insert(items, {name = index6, weight = element[1], style = "normal", assetId = getcustomasset(frame2)})
            else
                warn("[Nexora] could not download " .. index6 .. " weight of " .. value5)
            end
        end
    end
    if #items == 0 then return false end
    local index7 = data2 .. "/" .. value5 .. ".json"
    local success4 = pcall(function()
        writefile(index7, HttpService:JSONEncode{name = value5, faces = items})
    end)
    if not success4 then return false end
    local key2 = getcustomasset(index7)
    local function createInstance(className, properties)
        local item5 = FontWeights[className]
        if item5 and group[className] then return Font.new(key2, item5[2]) end
        return properties
    end
    Nexora.Fonts.Regular = createInstance("Regular", Nexora.Fonts.Regular)
    Nexora.Fonts.Medium = createInstance("Medium", createInstance("Regular", Nexora.Fonts.Medium))
    Nexora.Fonts.Bold = createInstance("SemiBold", createInstance("Bold", Nexora.Fonts.Bold))
    return true
end

function Nexora:PreloadIcons() return loadIconLibrary() ~= false end

local function resolveIcon(icon)
    if typeof(icon) == "table" then return icon.Image, icon.RectOffset, icon.RectSize end
    if type(icon) ~= "string" then return nil end
    if icon:find"^rbxassetid://" or icon:find"^rbxasset://" or icon:find"^http" then return icon end
    local data3 = icon:gsub("^lucide:", "")
    local item6 = loadIconLibrary()
    if not item6 then return nil end
    local image = item6.Icons and item6.Icons[data3] or item6[data3]
    if type(image) == "table" then
        local value6 = image.Image
        if type(value6) == "number" then value6 = "rbxassetid://" .. tostring(value6) end
        local data4 = item6.Spritesheets and item6.Spritesheets[tostring(value6)] or value6
        return data4, image.ImageRectPosition, image.ImageRectSize
    elseif type(image) == "string" then
        return image
    end
    warn("[Nexora] unknown lucide icon: " .. data3)
    return nil
end

local BuilderSansFont = "rbxasset://fonts/families/BuilderSans.json"

Nexora.Fonts = {
    Regular = Font.new(BuilderSansFont, Enum.FontWeight.Regular),
    Medium = Font.new(BuilderSansFont, Enum.FontWeight.Medium),
    Bold = Font.new(BuilderSansFont, Enum.FontWeight.SemiBold)
}

local theme2 = Nexora.Theme
local assets = Nexora.Assets
local fonts = Nexora.Fonts
local isTouch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
Nexora.Touch = isTouch
local headerHeight = isTouch and 54 or 48
local rowHeight = isTouch and 70 or 64
local searchHeight = isTouch and 40 or 34
local smallHeight = isTouch and 34 or 28

local TweenInfoCache = {}

local function tween(instance, properties2, duration, easingStyle, easingDirection)
    duration = duration or .2
    if duration <= 0 then
        for index8, item7 in pairs(properties2) do instance[index8] = item7 end
        return nil
    end
    easingStyle = easingStyle or Enum.EasingStyle.Quart
    easingDirection = easingDirection or Enum.EasingDirection.Out
    local group3 = duration .. easingStyle.Name .. easingDirection.Name
    local data5 = TweenInfoCache[group3]
    if not data5 then
        data5 = TweenInfo.new(duration, easingStyle, easingDirection)
        TweenInfoCache[group3] = data5
    end
    local handle = TweenService:Create(instance, data5, properties2)
    handle:Play()
    return handle
end

local function createInstance2(className2, properties3, children)
    local parent2 = Instance.new(className2)
    for index9, item8 in pairs(properties3) do
        if index9 ~= "Parent" then parent2[index9] = item8 end
    end
    if children then for index10, item9 in ipairs(children) do item9.Parent = parent2 end end
    if properties3.Parent then parent2.Parent = properties3.Parent end
    return parent2
end

local function addCorner(instance2, radius) return createInstance2("UICorner", {CornerRadius = radius or UDim.new(0, 8), Parent = instance2}) end

local function addStroke(instance3, color2, transparency, thickness)
    return createInstance2("UIStroke", {
        Color = color2 or theme2.Stroke,
        Transparency = transparency or 0,
        Thickness = thickness or 1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        Parent = instance3
    })
end

local function addPadding(instance4, left, right, top, bottom)
    return createInstance2("UIPadding", {
        PaddingLeft = UDim.new(0, left or 0),
        PaddingRight = UDim.new(0, right or 0),
        PaddingTop = UDim.new(0, top or 0),
        PaddingBottom = UDim.new(0, bottom or 0),
        Parent = instance4
    })
end

local function createLabel(properties4)
    local item10 = {
        BackgroundTransparency = 1,
        TextColor3 = theme2.Text,
        TextSize = 14,
        FontFace = fonts.Medium,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextTruncate = Enum.TextTruncate.AtEnd
    }
    for index11, item11 in pairs(properties4) do item10[index11] = item11 end
    return createInstance2("TextLabel", item10)
end

local function createGlow(parent3, size, position, transparency2, rotation)
    local item12 = createInstance2("ImageLabel", {
        AnchorPoint = Vector2.new(.5, .5),
        Position = position,
        Size = size,
        BackgroundTransparency = 1,
        Image = assets.Glow,
        ImageColor3 = theme2.Glow,
        ImageTransparency = transparency2,
        ZIndex = 0,
        Parent = parent3
    })
    createInstance2("UIGradient", {
        Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), theme2.Accent),
        Rotation = rotation or 90,
        Parent = item12
    })
    return item12
end

local function createDivider(parent4)
    return createInstance2("Frame", {
        Position = UDim2.fromOffset(0, 0),
        Size = UDim2.new(1, 0, 0, 1),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BackgroundTransparency = .93,
        BorderSizePixel = 0,
        ZIndex = 0,
        Parent = parent4
    })
end

local function setIconImage(imageLabel, icon2)
    local item13, data6, state = resolveIcon(icon2)
    if not item13 then return end
    imageLabel.Image = item13
    imageLabel.ImageRectOffset = data6 or Vector2.zero
    imageLabel.ImageRectSize = state or Vector2.zero
end

local function getGuiParent()
    local item14
    pcall(function()
        if typeof(gethui) == "function" then item14 = gethui() end
    end)
    if typeof(item14) == "Instance" then return item14 end
    local value7
    pcall(function()
        value7 = game:GetService"CoreGui"
        local parent5 = Instance.new"Folder"
        parent5.Parent = value7
        parent5:Destroy()
    end)
    if value7 then return value7 end
    return LocalPlayer:WaitForChild"PlayerGui"
end

local lastInsetTime, cachedGuiInset = nil, Vector2.zero

local function getMousePosition()
    local value8 = time()
    if lastInsetTime ~= value8 then lastInsetTime = value8; cachedGuiInset = GuiService:GetGuiInset() end
    return UserInputService:GetMouseLocation() - cachedGuiInset
end

local function isPrimaryInput(input)
    return input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch
end

local function isPointerInput(input2)
    return input2.UserInputType == Enum.UserInputType.MouseMovement
        or input2.UserInputType == Enum.UserInputType.Touch
end

local function createIcon(parent6, icon3, color3, position2)
    local value9 = createInstance2("Frame", {
        AnchorPoint = Vector2.new(0, .5),
        Position = position2,
        Size = UDim2.fromOffset(16, 16),
        BackgroundTransparency = 1,
        Parent = parent6
    })
    local item15 = createInstance2("ImageLabel", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        ImageColor3 = color3,
        ScaleType = Enum.ScaleType.Fit,
        Parent = value9
    })
    setIconImage(item15, icon3)
    return value9, item15
end

local function createDropdownArrow(parent7, alignment, offset)
    local optionIndex = createInstance2("Frame", {
        AnchorPoint = Vector2.new(alignment, .5),
        Position = UDim2.new(alignment, offset, .5, 0),
        Size = UDim2.fromOffset(18, 18),
        BackgroundTransparency = 1,
        Parent = parent7
    })
    local items2 = {}
    local image2 = createInstance2("ImageLabel", {
        AnchorPoint = Vector2.new(.5, .5),
        Position = UDim2.fromScale(.5, .5),
        Size = UDim2.fromOffset(16, 16),
        BackgroundTransparency = 1,
        ImageColor3 = theme2.Muted,
        ScaleType = Enum.ScaleType.Fit,
        Parent = optionIndex
    })
    setIconImage(image2, "chevron-down")
    if image2.Image ~= "" then
        function items2:Set(value10)
            tween(image2, {
                Rotation = value10 and 180 or 0,
                ImageColor3 = value10 and theme2.Accent or theme2.Muted
            }, .3, Enum.EasingStyle.Quint)
        end
        return items2
    end
    image2:Destroy()
    local function addStroke2(instance5, color4)
        return createLabel{
            AnchorPoint = Vector2.new(.5, .5),
            Position = UDim2.fromScale(.5, .5),
            Size = UDim2.fromOffset(18, 18),
            Text = "›",
            TextSize = 22,
            TextXAlignment = Enum.TextXAlignment.Center,
            TextColor3 = theme2.Muted,
            TextTransparency = color4,
            Rotation = instance5,
            Parent = optionIndex
        }
    end
    local optionIndex2 = addStroke2(90, 0)
    local optionIndex3 = addStroke2(270, 1)
    function items2:Set(value11)
        tween(optionIndex2, {TextTransparency = value11 and 1 or 0}, .2)
        tween(optionIndex3, {TextTransparency = value11 and 0 or 1, TextColor3 = value11 and theme2.Accent or theme2.Muted}, .2)
    end
    return items2
end

local RipplePool = {}

local function playRipple(button, color5)
    local frame3 = getMousePosition()
    local handle2 = math.max(button.AbsoluteSize.X, button.AbsoluteSize.Y) * 2.2
    local parent8 = table.remove(RipplePool)
    if not parent8 then
        parent8 = createInstance2("Frame", {AnchorPoint = Vector2.new(.5, .5), BorderSizePixel = 0})
        addCorner(parent8, UDim.new(1, 0))
    end
    parent8.BackgroundColor3 = color5 or theme2.Accent
    parent8.Position = UDim2.fromOffset(frame3.X - button.AbsolutePosition.X, frame3.Y - button.AbsolutePosition.Y)
    parent8.Size = UDim2.fromOffset(0, 0)
    parent8.BackgroundTransparency = .82
    parent8.ZIndex = button.ZIndex + 1
    parent8.Parent = button
    tween(parent8, {Size = UDim2.fromOffset(handle2, handle2), BackgroundTransparency = 1}, .55)
    task.delay(.55, function()
        if parent8.Parent ~= button then return end
        parent8.Parent = nil
        if #RipplePool < 4 then table.insert(RipplePool, parent8) else parent8:Destroy() end
    end)
end

local function flashStroke(stroke)
    if not stroke then return end
    tween(stroke, {Color = theme2.Accent, Transparency = .2}, .08)
    task.delay(.12, function()
        tween(stroke, {Color = theme2.Stroke, Transparency = 0}, .35)
    end)
end

local function connectHoverStroke(button2, stroke2)
    button2.MouseEnter:Connect(function() tween(stroke2, {Color = theme2.StrokeHover}, .12) end)
    button2.MouseLeave:Connect(function() tween(stroke2, {Color = theme2.Stroke}, .25) end)
end

local KeyCodeNames = {
    [Enum.KeyCode.LeftControl] = "LCtrl",
    [Enum.KeyCode.RightControl] = "RCtrl",
    [Enum.KeyCode.LeftShift] = "LShift",
    [Enum.KeyCode.RightShift] = "RShift",
    [Enum.KeyCode.LeftAlt] = "LAlt",
    [Enum.KeyCode.RightAlt] = "RAlt",
    [Enum.KeyCode.Return] = "Enter",
    [Enum.KeyCode.Escape] = "Esc",
    [Enum.KeyCode.Backspace] = "Backspace"
}

local function formatKeyCode(keyCode) if keyCode == nil then return "None" end return KeyCodeNames[keyCode] or keyCode.Name end

local function parseKeyCode(keyName)
    if typeof(keyName) == "EnumItem" then return keyName end
    if type(keyName) ~= "string" or keyName == "" or keyName == "None" then return nil end
    local success5, success6 = pcall(function() return Enum.KeyCode[keyName] end)
    if success5 then return success6 end
    warn("[Nexora] unknown key name: " .. keyName)
    return nil
end

local function runCallback(callback2, ...)
    if type(callback2) ~= "function" then return end
    local success7, success8 = pcall(callback2, ...)
    if not success7 then warn("[Nexora] callback error: " .. tostring(success8)) end
end

local function createNumberFormatter(minimum, maximum, step)
    if maximum < minimum then minimum, maximum = maximum, minimum end
    if not step or step <= 0 then step = 1 end
    local data7 = 0
    while data7 < 6 do
        local item16 = step * 10 ^ data7
        if math.abs(item16 - math.floor(item16 + .5)) < 1e-9 then break end
        data7 += 1
    end
    local state2 = "%." .. data7 .. "f"
    return {
        snap = function(value12)
            value12 = math.floor(value12 / step + .5) * step
            value12 = tonumber(string.format(state2, value12)) or value12
            return math.clamp(value12, minimum, maximum)
        end,
        format = function(value13) return string.format(state2, value13) end
    }
end

local function createRow(window, className3, height2, options2)
    local data8 = {
        Size = UDim2.new(1, 0, 0, height2),
        BackgroundColor3 = theme2.Surface2,
        BorderSizePixel = 0,
        LayoutOrder = window:_nextOrder(),
        Parent = window.List
    }
    if className3 == "TextButton" then
        data8.AutoButtonColor = false
        data8.Text = ""
    end
    local item17 = createInstance2(className3, data8)
    item17:SetAttribute("NoDrag", true)
    addCorner(item17)
    local entry = addStroke(item17, theme2.Stroke)
    return item17, entry
end

local function createRowLabels(parent9, title, description, rightPadding)
    local data9, handle3
    if description then
        local index12 = (rowHeight - 38) / 2
        data9 = createLabel{Name = "Title", Position = UDim2.fromOffset(14, index12), Size = UDim2.new(1, -(14 + rightPadding), 0, 18), Text = title, Parent = parent9}
        handle3 = createLabel{Name = "Desc", Position = UDim2.fromOffset(14, index12 + 20), Size = UDim2.new(1, -(14 + rightPadding), 0, 17), Text = description, TextSize = 13, FontFace = fonts.Regular, TextColor3 = theme2.Muted, Parent = parent9}
    else
        data9 = createLabel{Name = "Title", Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -(14 + rightPadding), 1, 0), Text = title, Parent = parent9}
    end
    return data9, handle3
end

local function createControlRow(window2, options3, className4, height3, showLabels, fallbackName)
    options3 = normalizeOptions(options3, className4)
    local data10 = options3.Desc and rowHeight or headerHeight
    local item18, state3 = createRow(window2, height3 or "Frame", data10, options3)
    connectHoverStroke(item18, state3)
    local frame4, group4
    if showLabels then frame4, group4 = createRowLabels(item18, options3.Name or fallbackName, options3.Desc, showLabels) end
    return options3, item18, state3, data10, frame4, group4
end

local function resizeRowLabels(titleLabel, descriptionLabel, rightPadding2)
    if titleLabel then titleLabel.Size = UDim2.new(1, -(14 + rightPadding2), titleLabel.Size.Y.Scale, titleLabel.Size.Y.Offset) end
    if descriptionLabel then descriptionLabel.Size = UDim2.new(1, -(14 + rightPadding2), 0, descriptionLabel.Size.Y.Offset) end
end

attachControlMethods = function(control2, frame5, options4)
    local function helperFunction(value14) return frame5:FindFirstChild(value14, true) end
    if control2.SetTitle == nil then
        function control2:SetTitle(title2)
            local textLabel = helperFunction"Title"
            if textLabel then textLabel.Text = tostring(title2) end
        end
    end
    if control2.SetDesc == nil then
        function control2:SetDesc(value15)
            local textLabel2 = helperFunction"Desc"
            if textLabel2 then textLabel2.Text = tostring(value15)
            else warn"[Nexora] SetDesc needs the element to be created with a Desc" end
        end
    end
    control2.Visible = true
    function control2:SetVisible(value16)
        control2.Visible = value16 ~= false
        frame5.Visible = control2.Visible
    end
    control2.Locked = false
    local visibility, textLabel3
    function control2:SetLocked(value17, options5)
        control2.Locked = value17 == true
        if control2.Locked and type(control2.SetOpen) == "function" then control2:SetOpen(false) end
        if not visibility then
            if not control2.Locked then return end
            visibility = createInstance2("TextButton", {
                Name = "Lock",
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = theme2.Background,
                BackgroundTransparency = 1,
                Text = "",
                AutoButtonColor = false,
                ZIndex = 20,
                Parent = frame5
            })
            addCorner(visibility)
            local handle4 = createInstance2("Frame", {
                AnchorPoint = Vector2.new(1, .5),
                Position = UDim2.new(1, -10, .5, 0),
                Size = UDim2.fromOffset(0, smallHeight),
                AutomaticSize = Enum.AutomaticSize.X,
                BackgroundColor3 = theme2.Surface,
                BorderSizePixel = 0,
                ZIndex = 21,
                Parent = visibility
            })
            addCorner(handle4, UDim.new(0, 6))
            addStroke(handle4)
            addPadding(handle4, 8, 10)
            createInstance2("UIListLayout", {
                FillDirection = Enum.FillDirection.Horizontal,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                SortOrder = Enum.SortOrder.LayoutOrder,
                Padding = UDim.new(0, 6),
                Parent = handle4
            })
            local entry2 = createInstance2("ImageLabel", {
                Size = UDim2.fromOffset(14, 14),
                BackgroundTransparency = 1,
                ImageColor3 = theme2.Muted,
                ScaleType = Enum.ScaleType.Fit,
                LayoutOrder = 1,
                ZIndex = 22,
                Parent = handle4
            })
            setIconImage(entry2, "lock")
            textLabel3 = createLabel{
                Size = UDim2.new(0, 0, 1, 0),
                AutomaticSize = Enum.AutomaticSize.X,
                TextSize = 12,
                TextColor3 = theme2.Muted,
                TextTruncate = Enum.TextTruncate.None,
                LayoutOrder = 2,
                ZIndex = 22,
                Parent = handle4
            }
        end
        textLabel3.Text = options5 or "Locked"
        visibility.Visible = control2.Locked
        visibility.BackgroundTransparency = control2.Locked and .35 or 1
    end
    if options4.Locked then control2:SetLocked(true, options4.LockedReason) end
    if options4.Visible == false then control2:SetVisible(false) end
end

local TabMethods = {}
TabMethods.__index = TabMethods

function TabMethods:_nextOrder()
    self._order += 1
    return self._order
end

function TabMethods:Section()
    local data11 = createInstance2("Frame", {Visible = false})
    return registerControl(self, {}, {
        Set = function() end
    }, data11, "Section")
end

function TabMethods:Divider()
    local item19 = createInstance2("Frame", {
        Size = UDim2.new(1, 0, 0, 1),
        BackgroundColor3 = theme2.Stroke,
        BorderSizePixel = 0,
        LayoutOrder = self:_nextOrder(),
        Parent = self.List
    })
    return registerControl(self, {}, {}, item19, "Divider")
end

function TabMethods:Label(options6)
    options6 = normalizeOptions(options6, {Name = "Text", Title = "Text"})
    local textLabel4 = createLabel{
        Size = UDim2.new(1, 0, 0, 18),
        Text = options6.Text or "",
        TextSize = 13,
        FontFace = fonts.Regular,
        TextColor3 = options6.Color or theme2.Muted,
        LayoutOrder = self:_nextOrder(),
        Parent = self.List
    }
    addPadding(textLabel4, 2)
    local callback3 = {
        Set = function(value18, options7) textLabel4.Text = tostring(options7) end,
        Get = function() return textLabel4.Text end
    }
    if type(options6.Update) == "function" then
        local value19, state4 = math.max(tonumber(options6.UpdateRate) or 1, .05), true
        callback3._listeners = callback3._listeners or {}
        table.insert(callback3._listeners, function() state4 = false end)
        task.spawn(function()
            while state4 and textLabel4.Parent do
                local success9, success10 = pcall(options6.Update)
                if success9 and success10 ~= nil then textLabel4.Text = tostring(success10)
                elseif not success9 then warn("[Nexora] label update error: " .. tostring(success10)) end
                task.wait(value19)
            end
        end)
        function callback3:SetUpdateRate(value20) value19 = math.max(tonumber(value20) or value19, .05) end
    end
    return registerControl(self, options6, callback3, textLabel4, "Label")
end

function TabMethods:Paragraph(options8)
    options8 = normalizeOptions(options8, {Title = "Name"})
    local data12 = createRow(self, "Frame", 0, options8)
    data12.AutomaticSize = Enum.AutomaticSize.Y
    addPadding(data12, 14, 14, 11, 12)
    createInstance2("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4), Parent = data12})
    createLabel{Name = "Title", Size = UDim2.new(1, 0, 0, 14), Text = options8.Name or "", LayoutOrder = 1, Parent = data12}
    local textLabel5 = createLabel{
        Name = "Content",
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Text = options8.Content or "",
        TextSize = 13,
        FontFace = fonts.Regular,
        TextColor3 = theme2.Muted,
        TextWrapped = true,
        TextTruncate = Enum.TextTruncate.None,
        TextYAlignment = Enum.TextYAlignment.Top,
        LayoutOrder = 2,
        Parent = data12
    }
    return registerControl(self, options8, {
        Set = function(value21, options9) textLabel5.Text = tostring(options9) end,
        Get = function() return textLabel5.Text end
    }, data12, "Paragraph")
end

local ButtonStyles = {Primary = AccentKey, Danger = "Error"}

function TabMethods:Button(options10)
    options10 = normalizeOptions(options10, {Title = "Name", Description = "Desc"})
    local index13 = ButtonStyles[options10.Style]
    local state5 = index13 ~= nil
    local entry3 = options10.Desc and rowHeight or headerHeight
    local element2, color6 = createRow(self, "TextButton", entry3, options10)
    element2.ClipsDescendants = true
    if state5 then
        element2.BackgroundColor3 = theme2[index13]
        element2.BackgroundTransparency = .12
        color6.Color = theme2[index13]
        color6.Transparency = .4
        element2.MouseEnter:Connect(function()
            tween(element2, {BackgroundTransparency = 0}, .12)
            tween(color6, {Transparency = 0}, .12)
        end)
        element2.MouseLeave:Connect(function()
            tween(element2, {BackgroundTransparency = .12}, .25)
            tween(color6, {Transparency = .4}, .25)
        end)
    else
        connectHoverStroke(element2, color6)
    end
    local key3, group5 = state5 and theme2.AccentDark or theme2.Text, 0
    if options10.Icon then
        createIcon(element2, options10.Icon, state5 and theme2.AccentDark or theme2.Accent, UDim2.new(0, 14, .5, 0))
        group5 = 26
    end
    local textLabel6 = createRowLabels(element2, options10.Name or "Button", options10.Desc, 30)
    if group5 > 0 then
        for index14, item20 in ipairs(element2:GetChildren()) do
            if item20:IsA"TextLabel" then
                item20.Position += UDim2.fromOffset(group5, 0)
                item20.Size -= UDim2.fromOffset(group5, 0)
            end
        end
    end
    if state5 then
        for index15, item21 in ipairs(element2:GetChildren()) do
            if item21:IsA"TextLabel" then item21.TextColor3 = key3 end
        end
    end
    createIcon(element2, "chevron-right", state5 and theme2.AccentDark or theme2.Muted, UDim2.new(1, -30, .5, 0))
    element2.MouseButton1Click:Connect(function()
        playRipple(element2, state5 and theme2.AccentDark or theme2.Accent)
        runCallback(options10.Callback)
    end)
    local items3 = {}
    function items3:SetText(value22) textLabel6.Text = tostring(value22) end
    items3.SetTitle = items3.SetText
    return registerControl(self, options10, items3, element2, "Button")
end

function TabMethods:Toggle(options11)
    local toggleValue, toggleValue2
    options11, toggleValue, toggleValue2 = createControlRow(self, options11, {Title = "Name", Description = "Desc", CurrentValue = "Default", Value = "Default"}, "TextButton", 56, "Toggle")
    local toggleValue3 = createInstance2("Frame", {
        AnchorPoint = Vector2.new(1, .5),
        Position = UDim2.new(1, -14, .5, 0),
        Size = isTouch and UDim2.fromOffset(44, 24) or UDim2.fromOffset(36, 20),
        BackgroundColor3 = theme2.Surface3,
        BorderSizePixel = 0,
        Parent = toggleValue
    })
    addCorner(toggleValue3, UDim.new(1, 0))
    addStroke(toggleValue3, theme2.Stroke)
    local toggleValue4 = createInstance2("Frame", {
        AnchorPoint = Vector2.new(0, .5),
        Position = UDim2.new(0, 3, .5, 0),
        Size = isTouch and UDim2.fromOffset(18, 18) or UDim2.fromOffset(14, 14),
        BackgroundColor3 = theme2.Muted,
        BorderSizePixel = 0,
        Parent = toggleValue3
    })
    addCorner(toggleValue4, UDim.new(1, 0))
    local toggleValue5 = createInstance2("ImageLabel", {
        AnchorPoint = Vector2.new(.5, .5),
        Position = UDim2.fromScale(.5, .5),
        Size = UDim2.new(1, 24, 1, 24),
        BackgroundTransparency = 1,
        Image = assets.Glow,
        ImageColor3 = theme2.Accent,
        ImageTransparency = 1,
        ZIndex = 0,
        Parent = toggleValue3
    })
    local value23 = {Value = options11.Default == true}
    local function addPadding2(instance6)
        local state6 = value23.Value
        local group6 = instance6 and .25 or 0
        tween(toggleValue3, {BackgroundColor3 = state6 and theme2.Accent or theme2.Surface3}, group6)
        tween(toggleValue5, {ImageTransparency = state6 and .75 or 1}, group6)
        local element3 = isTouch and 18 or 14
        tween(toggleValue4, {
            Position = state6 and UDim2.new(0, (isTouch and 44 or 36) - 3 - element3, .5, 0)
                or UDim2.new(0, 3, .5, 0)
        }, group6, Enum.EasingStyle.Back)
        tween(toggleValue4, {BackgroundColor3 = state6 and theme2.AccentDark or theme2.Muted}, group6)
        if instance6 then
            tween(toggleValue4, {Size = UDim2.fromOffset(element3 + 4, element3 - 2)}, .08)
            task.delay(.08, function()
                tween(toggleValue4, {Size = UDim2.fromOffset(element3, element3)}, .2, Enum.EasingStyle.Back)
            end)
        end
    end
    local toggleValue6 = false
    function value23:Set(value24, options12)
        value24 = value24 == true
        if value24 == value23.Value then return end
        value23.Value = value24
        addPadding2(true)
        if not toggleValue6 then flashStroke(toggleValue2) end
        if not options12 then runCallback(options11.Callback, value24) end
    end
    function value23:Get() return value23.Value end
    addPadding2(false)
    toggleValue.MouseButton1Click:Connect(function()
        toggleValue6 = true
        value23:Set(not value23.Value)
        toggleValue6 = false
    end)
    local toggleValue7 = registerControl(self, options11, value23, toggleValue, "Toggle")
    if value23.Value then runCallback(options11.Callback, true) end
    return toggleValue7
end

function TabMethods:Slider(options13)
    local sliderValue = "Frame"
    options13 = normalizeOptions(options13, {Title = "Name", Description = "Desc", CurrentValue = "Default", Value = "Default", Increment = "Step"})
    local sliderValue2 = math.min(options13.Min or 0, options13.Max or 100)
    local sliderValue3 = math.max(options13.Min or 0, options13.Max or 100)
    local sliderValue4 = options13.Step or 1
    local sliderValue5 = options13.Suffix or ""
    local sliderValue6 = createNumberFormatter(sliderValue2, sliderValue3, sliderValue4)
    local sliderValue7 = rowHeight + (options13.Desc and 18 or 0)
    local sliderValue8, sliderValue9 = createRow(self, sliderValue, sliderValue7, options13)
    connectHoverStroke(sliderValue8, sliderValue9)
    createLabel{Name = "Title", Position = UDim2.fromOffset(14, 12), Size = UDim2.new(1, -120, 0, 18), Text = options13.Name or "Slider", Parent = sliderValue8}
    if options13.Desc then
        createLabel{Name = "Desc", Position = UDim2.fromOffset(14, 31), Size = UDim2.new(1, -28, 0, 17), Text = options13.Desc, TextSize = 13, FontFace = fonts.Regular, TextColor3 = theme2.Muted, Parent = sliderValue8}
    end
    local size2 = createInstance2(sliderValue, {
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -10, 0, 9),
        Size = UDim2.fromOffset(40, 24),
        BackgroundColor3 = theme2.Surface,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        Parent = sliderValue8
    })
    addCorner(size2, UDim.new(0, 6))
    local sliderValue10 = addStroke(size2)
    local visibility2 = createLabel{Size = UDim2.new(1, 0, 1, 0), TextSize = 13, TextColor3 = theme2.Accent, TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.None, Parent = size2}
    local absoluteSize = createInstance2("TextBox", {
        Position = UDim2.fromOffset(9, 0),
        Size = UDim2.new(0, 0, 1, 0),
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundTransparency = 1,
        Text = "",
        TextColor3 = theme2.Text,
        TextSize = 13,
        FontFace = fonts.Medium,
        TextXAlignment = Enum.TextXAlignment.Left,
        ClearTextOnFocus = false,
        Visible = false,
        Parent = size2
    })
    createInstance2("UISizeConstraint", {MinSize = Vector2.new(14, 0), Parent = absoluteSize})
    local visibility3 = createLabel{Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Text = sliderValue5, TextSize = 13, TextColor3 = theme2.Accent, TextTruncate = Enum.TextTruncate.None, Visible = false, Parent = size2}
    local visibility4, sliderValue11 = createInstance2("TextButton", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 2,
        Parent = size2
    }), false
    local function parseKeyCode2(keyName2)
        local value25
        if sliderValue11 then
            value25 = 9 + absoluteSize.AbsoluteSize.X / self.Window.Scale.Scale + visibility3.TextBounds.X + 9
            visibility3.Position = UDim2.fromOffset(9 + absoluteSize.AbsoluteSize.X / self.Window.Scale.Scale, 0)
        else
            value25 = visibility2.TextBounds.X + 18
        end
        value25 = math.max(value25, 36)
        if keyName2 then size2.Size = UDim2.fromOffset(value25, 24)
        else tween(size2, {Size = UDim2.fromOffset(value25, 24)}, .2) end
    end
    visibility2:GetPropertyChangedSignal"TextBounds":Connect(function()
        if not sliderValue11 then parseKeyCode2(false) end
    end)
    absoluteSize:GetPropertyChangedSignal"AbsoluteSize":Connect(function()
        if sliderValue11 then parseKeyCode2(false) end
    end)
    local absoluteSize2 = createInstance2(sliderValue, {
        Position = UDim2.new(0, 14, 0, sliderValue7 - 18),
        Size = UDim2.new(1, -28, 0, 5),
        BackgroundColor3 = theme2.Surface3,
        BorderSizePixel = 0,
        Parent = sliderValue8
    })
    addCorner(absoluteSize2, UDim.new(1, 0))
    local sliderValue12 = createInstance2(sliderValue, {Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = theme2.Accent, BorderSizePixel = 0, Parent = absoluteSize2})
    addCorner(sliderValue12, UDim.new(1, 0))
    local sliderValue13 = createInstance2("ImageLabel", {
        AnchorPoint = Vector2.new(.5, .5),
        Position = UDim2.new(0, 0, .5, 0),
        Size = UDim2.fromOffset(28, 28),
        BackgroundTransparency = 1,
        Image = assets.Glow,
        ImageColor3 = theme2.Accent,
        ImageTransparency = .85,
        ZIndex = 2,
        Parent = absoluteSize2
    })
    local sliderValue14 = createInstance2(sliderValue, {
        AnchorPoint = Vector2.new(.5, .5),
        Position = UDim2.new(0, 0, .5, 0),
        Size = UDim2.fromOffset(12, 12),
        BackgroundColor3 = theme2.Accent,
        BorderSizePixel = 0,
        ZIndex = 3,
        Parent = absoluteSize2
    })
    addCorner(sliderValue14, UDim.new(1, 0))
    local sliderValue15 = createInstance2("TextButton", {
        Position = UDim2.new(0, 8, 0, sliderValue7 - (isTouch and 37 or 31)),
        Size = UDim2.new(1, -16, 0, isTouch and 40 or 28),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 4,
        Parent = sliderValue8
    })
    local value26, sliderValue16 = {Value = math.clamp(options13.Default or sliderValue2, sliderValue2, sliderValue3)}, false
    visibility4.MouseEnter:Connect(function() tween(sliderValue10, {Color = theme2.StrokeHover}, .12) end)
    visibility4.MouseLeave:Connect(function()
        if not absoluteSize:IsFocused() then tween(sliderValue10, {Color = theme2.Stroke}, .2) end
    end)
    visibility4.MouseButton1Click:Connect(function()
        sliderValue11 = true
        absoluteSize.Text = sliderValue6.format(value26.Value)
        visibility2.Visible = false
        absoluteSize.Visible = true
        visibility3.Visible = sliderValue5 ~= ""
        visibility4.Visible = false
        tween(sliderValue10, {Color = theme2.StrokeHover}, .12)
        absoluteSize:CaptureFocus()
        task.defer(parseKeyCode2, false)
    end)
    absoluteSize.FocusLost:Connect(function()
        local element4 = tonumber(absoluteSize.Text)
        sliderValue11 = false
        absoluteSize.Visible = false
        visibility3.Visible = false
        visibility2.Visible = true
        visibility4.Visible = true
        tween(sliderValue10, {Color = theme2.Stroke}, .2)
        if element4 then value26:Set(element4) end
        parseKeyCode2(false)
    end)
    sliderValue15.MouseEnter:Connect(function()
        if not sliderValue16 then tween(sliderValue13, {ImageTransparency = .78, Size = UDim2.fromOffset(34, 34)}, .15) end
    end)
    sliderValue15.MouseLeave:Connect(function()
        if not sliderValue16 then tween(sliderValue13, {ImageTransparency = .85, Size = UDim2.fromOffset(28, 28)}, .2) end
    end)
    local sliderValue17 = sliderValue6.snap
    local function createRowLabels2()
        return sliderValue3 - sliderValue2 == 0 and 0 or (value26.Value - sliderValue2) / (sliderValue3 - sliderValue2)
    end
    local function loadIconLibrary2(value27, options14, callback4)
        callback4 = callback4 or Enum.EasingStyle.Linear
        tween(sliderValue12, {Size = UDim2.new(value27, 0, 1, 0)}, options14, callback4)
        tween(sliderValue14, {Position = UDim2.new(value27, 0, .5, 0)}, options14, callback4)
        tween(sliderValue13, {Position = UDim2.new(value27, 0, .5, 0)}, options14, callback4)
    end
    local function createDivider2(parent10, options15)
        loadIconLibrary2(createRowLabels2(), parent10, options15)
        visibility2.Text = sliderValue6.format(value26.Value) .. sliderValue5
    end
    local function helperFunction2(value28)
        local value29 = createRowLabels2()
        local element5 = math.max(absoluteSize2.AbsoluteSize.X, 1)
        local data13 = (value29 >= value28 and 1 or -1) * (5 / element5)
        loadIconLibrary2(math.clamp(value29 + data13, 0, 1), .22, Enum.EasingStyle.Quint)
        task.delay(.22, function()
            if not sliderValue16 then loadIconLibrary2(createRowLabels2(), .18, Enum.EasingStyle.Quint) end
        end)
        visibility2.Text = sliderValue6.format(value26.Value) .. sliderValue5
    end
    local function getConfigPath()
        tween(sliderValue14, {Size = UDim2.fromOffset(14, 12)}, .08)
        tween(sliderValue13, {Size = UDim2.fromOffset(32, 32), ImageTransparency = .78}, .12)
        task.delay(.1, function()
            tween(sliderValue14, {Size = UDim2.fromOffset(12, 12)}, .25, Enum.EasingStyle.Quint)
            tween(sliderValue13, {Size = UDim2.fromOffset(28, 28), ImageTransparency = .85}, .25)
        end)
    end
    function value26:Set(value30, options16)
        value30 = sliderValue17(tonumber(value30) or sliderValue2)
        if value30 == value26.Value then return end
        local element6 = createRowLabels2()
        value26.Value = value30
        if sliderValue16 then createDivider2(.05) else helperFunction2(element6) getConfigPath() flashStroke(sliderValue9) end
        if not options16 then runCallback(options13.Callback, value30) end
    end
    function value26:Get() return value26.Value end
    local function helperFunction3(value31)
        local value32 = absoluteSize2.AbsoluteSize.X
        if value32 <= 0 then return end
        local element7 = math.clamp((value31 - absoluteSize2.AbsolutePosition.X) / value32, 0, 1)
        value26:Set(sliderValue2 + (sliderValue3 - sliderValue2) * element7)
    end
    sliderValue15.InputBegan:Connect(function(value33)
        if isPrimaryInput(value33) then
            sliderValue16 = true
            tween(sliderValue14, {Size = UDim2.fromOffset(16, 16)}, .15, Enum.EasingStyle.Back)
            tween(sliderValue13, {Size = UDim2.fromOffset(44, 44), ImageTransparency = .7}, .15)
            helperFunction3(getMousePosition().X)
        end
    end)
    self.Window:_listen("Changed", function(value34)
        if sliderValue16 and isPointerInput(value34) then helperFunction3(getMousePosition().X) end
    end, value26)
    self.Window:_listen("Ended", function(value35)
        if sliderValue16 and isPrimaryInput(value35) then
            sliderValue16 = false
            tween(sliderValue14, {Size = UDim2.fromOffset(12, 12)}, .2)
            tween(sliderValue13, {Size = UDim2.fromOffset(28, 28), ImageTransparency = .85}, .2)
            runCallback(options13.OnRelease, value26.Value)
        end
    end, value26)
    value26.Value = sliderValue17(value26.Value)
    createDivider2(0)
    task.defer(parseKeyCode2, true)
    return registerControl(self, options13, value26, sliderValue8, "Slider")
end

function TabMethods:Dropdown(options17)
    local optionIndex4 = "Frame"
    options17 = normalizeOptions(options17, {Title = "Name", Description = "Desc", CurrentOption = "Default", Value = "Default", MultipleOptions = "Multi", Values = "Options"})
    if options17.Multi and type(options17.Default) ~= "table" and options17.Default ~= nil then
        options17.Default = {options17.Default}
    elseif not options17.Multi and type(options17.Default) == "table" then
        options17.Default = options17.Default[1]
    end
    local optionIndex5 = options17.Multi == true
    local items4 = options17.Options or {}
    local optionIndex6, optionValue, dropdownValue
    options17, optionIndex6, optionValue, dropdownValue = createControlRow(self, options17, {}, optionIndex4)
    optionIndex6.ClipsDescendants = true
    local optionIndex7 = createInstance2("TextButton", {
        Size = UDim2.new(1, 0, 0, dropdownValue),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
        Parent = optionIndex6
    })
    local optionIndex8, optionValue2 = createRowLabels(optionIndex7, options17.Name or "Dropdown", options17.Desc, 180)
    local size3 = createInstance2(optionIndex4, {
        AnchorPoint = Vector2.new(1, .5),
        Position = UDim2.new(1, -10, .5, 0),
        Size = UDim2.fromOffset(60, smallHeight),
        BackgroundColor3 = theme2.Surface,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        Parent = optionIndex7
    })
    addCorner(size3, UDim.new(0, 6))
    local optionIndex9 = addStroke(size3)
    local optionIndex10 = createLabel{Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -34, 1, 0), TextColor3 = theme2.Muted, TextSize = 13, TextTruncate = Enum.TextTruncate.None, ClipsDescendants = true, Parent = size3}
    local optionIndex11 = createDropdownArrow(size3, 1, -6)
    local textLabel7, optionValue3 = createLabel{Size = UDim2.fromOffset(0, smallHeight), AutomaticSize = Enum.AutomaticSize.X, TextSize = 13, Visible = false, Parent = size3}, ""
    local function helperFunction4()
        textLabel7.Text = optionValue3
        if textLabel7.TextBounds.X <= 146 then return optionValue3 end
        local element8 = utf8.len(optionValue3)
        local function rgb2(red2)
            if not element8 then return optionValue3:sub(1, red2) end
            return optionValue3:sub(1, (utf8.offset(optionValue3, red2 + 1) or #optionValue3 + 1) - 1)
        end
        local value36, item22 = 0, (element8 or #optionValue3) - 1
        while value36 < item22 do
            local element9 = math.ceil((value36 + item22) / 2)
            textLabel7.Text = rgb2(element9) .. ".."
            if textLabel7.TextBounds.X <= 146 then value36 = element9 else item22 = element9 - 1 end
        end
        return rgb2(value36) .. ".."
    end
    local function helperFunction5(value37)
        local value38 = math.clamp(optionIndex10.TextBounds.X + 10 + 34, 60, 190)
        resizeRowLabels(optionIndex8, optionValue2, value38 + 20)
        if value37 then size3.Size = UDim2.fromOffset(value38, smallHeight)
        else tween(size3, {Size = UDim2.fromOffset(value38, smallHeight)}, .2) end
    end
    optionIndex10:GetPropertyChangedSignal"TextBounds":Connect(function() helperFunction5(false) end)
    local optionIndex12 = createInstance2(optionIndex4, {
        Position = UDim2.new(0, 10, 0, dropdownValue),
        Size = UDim2.new(1, -20, 0, 0),
        BackgroundTransparency = 1,
        Parent = optionIndex6
    })
    createInstance2("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4), Parent = optionIndex12})
    local isOpen = {Open = false}
    local items5 = {}
    local items6, items7 = {}, ""
    local optionIndex13 = options17.SearchAfter or 6
    local optionIndex14 = options17.Placeholder or "None"
    local visibility5 = createInstance2(optionIndex4, {
        Size = UDim2.new(1, 0, 0, searchHeight),
        BackgroundColor3 = theme2.Surface,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        LayoutOrder = 0,
        Visible = false,
        Parent = optionIndex12
    })
    addCorner(visibility5, UDim.new(0, 6))
    local optionIndex15 = addStroke(visibility5, theme2.Stroke, 1)
    local textLabel8 = createInstance2("TextBox", {
        Position = UDim2.fromOffset(12, 0),
        Size = UDim2.new(1, -20, 1, 0),
        BackgroundTransparency = 1,
        Text = "",
        PlaceholderText = "Search",
        PlaceholderColor3 = theme2.Muted,
        TextColor3 = theme2.Text,
        TextSize = 13,
        FontFace = fonts.Regular,
        TextXAlignment = Enum.TextXAlignment.Left,
        ClearTextOnFocus = false,
        TextTransparency = 1,
        Parent = visibility5
    })
    local function helperFunction6(value39)
        return items7 == "" or string.find(string.lower(tostring(value39)), items7, 1, true) ~= nil
    end
    if optionIndex5 then
        for index16, item23 in ipairs(options17.Default or {}) do items5[item23] = true end
    elseif options17.Default ~= nil then
        items5[options17.Default] = true
    end
    local function isPointInside()
        if optionIndex5 then
            local value40 = {}
            for index17, item24 in ipairs(items4) do if items5[item24] then table.insert(value40, item24) end end
            return value40
        end
        for index18, item25 in ipairs(items4) do if items5[item25] then return item25 end end
        return nil
    end
    local function helperFunction7()
        local element10 = isPointInside()
        if optionIndex5 then
            local value41 = {}
            for index19, item26 in ipairs(element10) do value41[index19] = tostring(item26) end
            optionValue3 = #value41 > 0 and table.concat(value41, ", ") or optionIndex14
        else
            optionValue3 = element10 ~= nil and tostring(element10) or optionIndex14
        end
        optionIndex10.Text = helperFunction4()
        for index20, item27 in pairs(items6) do
            local element11 = items5[index20] == true
            if item27.On ~= element11 then
                item27.On = element11
                tween(item27.Label, {TextColor3 = element11 and theme2.Text or theme2.Muted}, .15)
                if isOpen.Open then
                    tween(item27.Check, {ImageTransparency = element11 and 0 or 1}, .15)
                    tween(item27.CheckScale, {Scale = element11 and 1 or .6}, element11 and .3 or .15, element11 and Enum.EasingStyle.Back or Enum.EasingStyle.Quint)
                end
            end
        end
    end
    local function helperFunction8()
        local value42 = 0
        for index21, item28 in ipairs(items4) do if helperFunction6(item28) then value42 += 1 end end
        return value42
    end
    local function helperFunction9()
        for index22, item29 in pairs(items6) do item29.Frame.Visible = helperFunction6(index22) end
    end
    local function helperFunction10()
        local value43 = helperFunction8() + (visibility5.Visible and 1 or 0)
        return dropdownValue + value43 * (searchHeight + 4) + 8
    end
    local function parseKeyCode3(keyName3)
        isOpen.Open = keyName3
        visibility5.Visible = #items4 > optionIndex13
        if not keyName3 then items7 = ""; textLabel8.Text = ""; helperFunction9() end
        tween(optionIndex6, {Size = UDim2.new(1, 0, 0, keyName3 and helperFunction10() or dropdownValue)}, .3, Enum.EasingStyle.Quint)
        tween(visibility5, {BackgroundTransparency = keyName3 and 0 or 1}, .2)
        tween(optionIndex15, {Transparency = keyName3 and 0 or 1}, .2)
        tween(textLabel8, {TextTransparency = keyName3 and 0 or 1}, .2)
        optionIndex11:Set(keyName3)
        tween(optionIndex9, {Color = keyName3 and theme2.StrokeHover or theme2.Stroke}, .2)
        local function rgb3(red3)
            if not red3.Stroke then red3.Stroke = addStroke(red3.Frame, theme2.Stroke, 1) end
            local state7 = keyName3 and red3.On
            tween(red3.Check, {ImageTransparency = state7 and 0 or 1}, .18)
            red3.CheckScale.Scale = state7 and 1 or .6
            tween(red3.Label, {TextTransparency = keyName3 and 0 or 1}, .18)
            tween(red3.Stroke, {Transparency = keyName3 and 0 or 1}, .18)
            tween(red3.Frame, {BackgroundTransparency = keyName3 and 0 or 1}, .18)
        end
        if keyName3 then
            local value44 = (isOpen._openGeneration or 0) + 1
            isOpen._openGeneration = value44
            task.spawn(function()
                local item30 = true
                for index23, item31 in ipairs(items4) do
                    local frame6 = items6[item31]
                    if frame6 and frame6.Frame.Visible then
                        if not item30 then
                            task.wait(.025)
                            if isOpen._openGeneration ~= value44 or not isOpen.Open then return end
                        end
                        item30 = false
                        rgb3(frame6)
                    end
                end
            end)
        else
            local item32 = (isOpen._openGeneration or 0) + 1
            isOpen._openGeneration = item32
            local value45 = {}
            for index24, item33 in ipairs(items4) do
                local frame7 = items6[item33]
                if frame7 and frame7.Frame.Visible then table.insert(value45, frame7) end
            end
            task.spawn(function()
                for index25 = #value45, 1, -1 do
                    rgb3(value45[index25])
                    if index25 > 1 then
                        task.wait(.015)
                        if isOpen._openGeneration ~= item32 or isOpen.Open then return end
                    end
                end
            end)
        end
    end
    local function helperFunction11()
        local items8 = {}
        for index26, item34 in ipairs(items4) do items8[item34] = index26 end
        for index27, item35 in pairs(items6) do
            if not items8[index27] then item35.Frame:Destroy(); items6[index27] = nil end
        end
        for index28, item36 in ipairs(items4) do
            local frame8 = items6[item36]
            if frame8 then frame8.Frame.LayoutOrder = index28; continue end
            local index29 = createInstance2("TextButton", {
                Size = UDim2.new(1, 0, 0, searchHeight),
                BackgroundColor3 = theme2.Surface,
                BackgroundTransparency = 1,
                Text = "",
                AutoButtonColor = false,
                LayoutOrder = index28,
                Parent = optionIndex12
            })
            addCorner(index29, UDim.new(0, 6))
            local entry4 = createInstance2("ImageLabel", {
                AnchorPoint = Vector2.new(1, .5),
                Position = UDim2.new(1, -10, .5, 0),
                Size = UDim2.fromOffset(14, 14),
                BackgroundTransparency = 1,
                ImageColor3 = theme2.Accent,
                ImageTransparency = 1,
                ScaleType = Enum.ScaleType.Fit,
                Parent = index29
            })
            setIconImage(entry4, "check")
            local position3 = createInstance2("UIScale", {Scale = .6, Parent = entry4})
            local key4 = createLabel{Position = UDim2.fromOffset(12, -1), Size = UDim2.new(1, -36, 1, 0), Text = tostring(item36), TextSize = 13, TextColor3 = theme2.Muted, TextTransparency = 1, Parent = index29}
            index29.MouseEnter:Connect(function()
                tween(key4, {TextColor3 = theme2.Text}, .15)
                local stroke3 = items6[item36]
                if stroke3 and stroke3.Stroke then tween(stroke3.Stroke, {Color = theme2.StrokeHover}, .12) end
            end)
            index29.MouseLeave:Connect(function()
                tween(key4, {TextColor3 = items5[item36] and theme2.Text or theme2.Muted}, .2)
                local stroke4 = items6[item36]
                if stroke4 and stroke4.Stroke then tween(stroke4.Stroke, {Color = theme2.Stroke}, .2) end
            end)
            index29.MouseButton1Click:Connect(function()
                if items5[item36] then items5[item36] = nil
                else
                    if not optionIndex5 then items5 = {} end
                    items5[item36] = true
                end
                helperFunction7()
                runCallback(options17.Callback, isPointInside())
                if not optionIndex5 and items5[item36] then parseKeyCode3(false) end
            end)
            items6[item36] = {Frame = index29, Label = key4, Check = entry4, CheckScale = position3, Stroke = nil, On = nil}
        end
        helperFunction9()
        if isOpen.Open then optionIndex6.Size = UDim2.new(1, 0, 0, helperFunction10()) end
    end
    function isOpen:Set(value46, options18)
        items5 = {}
        if optionIndex5 then
            for index30, item37 in ipairs(type(value46) == "table" and value46 or {value46}) do items5[item37] = true end
        elseif value46 ~= nil then
            items5[value46] = true
        end
        helperFunction7()
        flashStroke(optionValue)
        if not options18 then runCallback(options17.Callback, isPointInside()) end
    end
    function isOpen:Get() return isPointInside() end
    function isOpen:Refresh(value47, options19)
        items4 = value47 or {}
        if not options19 then items5 = {} end
        helperFunction11()
        helperFunction7()
        if isOpen.Open then parseKeyCode3(true) end
    end
    function isOpen:SetOpen(value48) parseKeyCode3(value48 == true) end
    optionIndex7.MouseButton1Click:Connect(function() parseKeyCode3(not isOpen.Open) end)
    textLabel8:GetPropertyChangedSignal"Text":Connect(function()
        items7 = string.lower(textLabel8.Text)
        helperFunction9()
        if isOpen.Open then tween(optionIndex6, {Size = UDim2.new(1, 0, 0, helperFunction10())}, .2, Enum.EasingStyle.Quint) end
    end)
    helperFunction11()
    helperFunction7()
    task.defer(helperFunction5, true)
    return registerControl(self, options17, isOpen, optionIndex6, "Dropdown")
end

function TabMethods:Input(options20)
    local absoluteSize3, state8, xPosition, text, instance7
    options20, absoluteSize3, state8, xPosition, text, instance7 = createControlRow(self, options20, {Title = "Name", Description = "Desc", PlaceholderText = "Placeholder", CurrentValue = "Default", Value = "Default"}, "Frame", 160, "Input")
    local frame9 = createInstance2("Frame", {
        AnchorPoint = Vector2.new(1, .5),
        Position = UDim2.new(1, -10, .5, 0),
        Size = UDim2.fromOffset(170, 30),
        BackgroundColor3 = theme2.Surface,
        BorderSizePixel = 0,
        Parent = absoluteSize3
    })
    addCorner(frame9, UDim.new(0, 6))
    local visible = addStroke(frame9)
    local items9 = options20.Icon
    if items9 then createIcon(frame9, items9, theme2.Muted, UDim2.new(0, 8, .5, 0)) end
    local options21 = tonumber(options20.MaxLength)
    local function helperFunction12(value49)
        value49 = tostring(value49 or "")
        if options21 and #value49 > options21 then return value49:sub(1, options21) end
        return value49
    end
    local textLabel9 = createInstance2("TextBox", {
        Position = UDim2.fromOffset(items9 and 30 or 8, 0),
        Size = UDim2.new(1, items9 and -38 or -16, 1, 0),
        BackgroundTransparency = 1,
        Text = helperFunction12(options20.Default),
        PlaceholderText = options20.Placeholder or "",
        PlaceholderColor3 = theme2.Muted,
        TextColor3 = theme2.Text,
        TextSize = 14,
        FontFace = fonts.Regular,
        TextXAlignment = Enum.TextXAlignment.Left,
        ClearTextOnFocus = options20.ClearOnFocus == true,
        TextTruncate = Enum.TextTruncate.None,
        ClipsDescendants = true,
        Parent = frame9
    })
    frame9.ClipsDescendants = true
    local result2 = false
    local yPosition = (items9 and 30 or 8) + 8
    local function helperFunction13(value50)
        local handle5 = absoluteSize3.AbsoluteSize.X / self.Window.Scale.Scale
        local element12 = math.clamp(handle5 - 14 - 110 - 20, 100, 200)
        local index31 = textLabel9.Text
        local state9 = textLabel9.TextBounds.X
        if #index31 == 0 then state9 = math.min(textLabel9.TextBounds.X, 90) end
        local value51 = math.clamp(state9 + yPosition + 12, 90, element12) + (result2 and 8 or 0)
        value51 = math.min(value51, element12 + 8)
        resizeRowLabels(text, instance7, value51 + 20)
        if value50 then frame9.Size = UDim2.fromOffset(value51, 30)
        else tween(frame9, {Size = UDim2.fromOffset(value51, 30)}, .18) end
    end
    absoluteSize3:GetPropertyChangedSignal"AbsoluteSize":Connect(function() helperFunction13(true) end)
    textLabel9:GetPropertyChangedSignal"Text":Connect(function()
        local value52 = helperFunction12(textLabel9.Text)
        if value52 ~= textLabel9.Text then textLabel9.Text = value52; return end
        helperFunction13(false)
        if textLabel9:IsFocused() then runCallback(options20.OnChanged, textLabel9.Text) end
    end)
    textLabel9:GetPropertyChangedSignal"TextBounds":Connect(function() helperFunction13(false) end)
    task.defer(helperFunction13, true)
    textLabel9.Focused:Connect(function()
        result2 = true
        tween(visible, {Color = theme2.StrokeHover}, .15)
        helperFunction13(false)
    end)
    textLabel9.FocusLost:Connect(function(value53)
        result2 = false
        tween(visible, {Color = theme2.Stroke}, .15)
        helperFunction13(false)
        if options20.Numeric and not tonumber(textLabel9.Text) then textLabel9.Text = ""; return end
        runCallback(options20.Callback, textLabel9.Text, value53)
    end)
    local items10 = {}
    function items10:Set(value54, options22)
        textLabel9.Text = helperFunction12(value54); flashStroke(state8)
        if not options22 then runCallback(options20.Callback, textLabel9.Text, false) end
    end
    function items10:Get() return textLabel9.Text end
    function items10:SetPlaceholder(value55) textLabel9.PlaceholderText = tostring(value55) end
    return registerControl(self, options20, items10, absoluteSize3, "Input")
end

function TabMethods:Keybind(options23)
    local name2, options24, yPosition2, result3, state10
    options23, name2, options24, yPosition2, result3, state10 = createControlRow(self, options23, {Title = "Name", Description = "Desc", CurrentKeybind = "Default", Value = "Default"}, "Frame", 110, "Keybind")
    options23.Default = parseKeyCode(options23.Default)
    local instance8 = options23.Mode == "Hold"
    local size4 = createInstance2("TextButton", {
        AnchorPoint = Vector2.new(1, .5),
        Position = UDim2.new(1, -10, .5, 0),
        Size = UDim2.fromOffset(44, smallHeight),
        BackgroundColor3 = theme2.Surface,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        ClipsDescendants = true,
        Parent = name2
    })
    addCorner(size4, UDim.new(0, 6))
    local object = addStroke(size4)
    local key5 = createLabel{Size = UDim2.new(1, 0, 1, 0), TextSize = 13, TextColor3 = theme2.Muted, TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.None, Parent = size4}
    local data14 = {Value = options23.Default, Listening = false, Held = false}
    local function helperFunction14(value56)
        local value57 = math.max(key5.TextBounds.X + 20, isTouch and 44 or 36)
        resizeRowLabels(result3, state10, value57 + 20)
        if value56 then size4.Size = UDim2.fromOffset(value57, smallHeight)
        else tween(size4, {Size = UDim2.fromOffset(value57, smallHeight)}, .2) end
    end
    key5:GetPropertyChangedSignal"TextBounds":Connect(function() helperFunction14(false) end)
    local function helperFunction15()
        key5.Text = data14.Listening and "..." or formatKeyCode(data14.Value)
        tween(object, {Color = data14.Listening and theme2.StrokeHover or theme2.Stroke}, .15)
        tween(key5, {TextColor3 = data14.Listening and theme2.Accent or theme2.Muted}, .15)
    end
    local function helperFunction16()
        if data14.Held then data14.Held = false; runCallback(options23.Callback, false) end
    end
    function data14:Set(value58, options25)
        local element13 = data14.Listening
        helperFunction16()
        value58 = parseKeyCode(value58)
        data14.Value = value58
        data14.Listening = false
        helperFunction15()
        if not element13 then flashStroke(options24) end
        if not options25 then runCallback(options23.OnChanged, value58) end
    end
    size4.MouseButton1Click:Connect(function()
        data14.Listening = not data14.Listening
        helperFunction15()
    end)
    self.Window:_listen("Began", function(value59, options26)
        if value59.UserInputType ~= Enum.UserInputType.Keyboard then return end
        if data14.Listening and UserInputService:GetFocusedTextBox() then
            data14.Listening = false; helperFunction15(); return
        end
        if data14.Listening then
            self.Window._consumedKey = value59.KeyCode
            self.Window._consumedAt = os.clock()
            if value59.KeyCode == Enum.KeyCode.Escape then
                data14.Listening = false; helperFunction15()
            elseif value59.KeyCode == Enum.KeyCode.Backspace or value59.KeyCode == Enum.KeyCode.Delete then
                data14:Set(nil)
            else
                data14:Set(value59.KeyCode)
            end
            return
        end
        if options26 or data14.Locked or data14.Value == nil or value59.KeyCode ~= data14.Value then return end
        if instance8 then data14.Held = true; runCallback(options23.Callback, true)
        else runCallback(options23.Callback, value59.KeyCode) end
    end, data14)
    if instance8 then
        self.Window:_listen("Ended", function(value60)
            if value60.KeyCode == data14.Value then helperFunction16() end
        end, data14)
    end
    helperFunction15()
    task.defer(helperFunction14, true)
    function data14:Get() return data14.Value end
    return registerControl(self, options23, data14, name2, "Keybind", "OnChanged")
end

function TabMethods:ColorPicker(options27)
    local value61, key6, group7, httpService = "Default", "Frame", "TextButton", "UIGradient"
    local items11, key7, visible2
    options27, items11, key7, visible2 = createControlRow(self, options27, {Title = "Name", Description = "Desc", Color = value61, CurrentValue = value61, Value = value61}, key6)
    items11.ClipsDescendants = true
    local object2 = createInstance2(group7, {Size = UDim2.new(1, 0, 0, visible2), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Parent = items11})
    createRowLabels(object2, options27.Name or "Color", options27.Desc, 90)
    local count = createInstance2(key6, {
        AnchorPoint = Vector2.new(1, .5),
        Position = UDim2.new(1, -34, .5, 0),
        Size = UDim2.fromOffset(36, 20),
        BorderSizePixel = 0,
        Parent = object2
    })
    count:SetAttribute("NexoraNoTheme", true)
    addCorner(count, UDim.new(0, 6))
    addStroke(count, theme2.Stroke)
    local state11 = createDropdownArrow(object2, 1, -12)
    local visibility6 = createInstance2(key6, {
        Position = UDim2.fromOffset(14, visible2 + 2),
        Size = UDim2.new(1, -28, 0, 156),
        BackgroundTransparency = 1,
        Visible = false,
        Parent = items11
    })
    local absolutePosition = createInstance2(group7, {
        Size = UDim2.new(1, -30, 0, 110),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        ClipsDescendants = true,
        Parent = visibility6
    })
    addCorner(absolutePosition, UDim.new(0, 6))
    local color7 = createInstance2(httpService, {Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(1, 0, 0)), Parent = absolutePosition})
    local value62 = createInstance2(key6, {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Parent = absolutePosition})
    createInstance2(httpService, {
        Transparency = NumberSequence.new{
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(1, 0)
        },
        Rotation = 90,
        Parent = value62
    })
    local xPosition2 = createInstance2(key6, {
        AnchorPoint = Vector2.new(.5, .5),
        Size = UDim2.fromOffset(10, 10),
        BackgroundTransparency = 1,
        ZIndex = 3,
        Parent = absolutePosition
    })
    addCorner(xPosition2, UDim.new(1, 0))
    addStroke(xPosition2, Color3.new(1, 1, 1), 0, 2)
    local absolutePosition2 = createInstance2(group7, {
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, 0, 0, 0),
        Size = UDim2.fromOffset(14, 110),
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        Parent = visibility6
    })
    addCorner(absolutePosition2, UDim.new(0, 6))
    createInstance2(httpService, {
        Color = ColorSequence.new{
            ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 0, 0)),
            ColorSequenceKeypoint.new(.16666666666666666, Color3.fromRGB(255, 255, 0)),
            ColorSequenceKeypoint.new(.3333333333333333, Color3.fromRGB(0, 255, 0)),
            ColorSequenceKeypoint.new(.5, Color3.fromRGB(0, 255, 255)),
            ColorSequenceKeypoint.new(.6666666666666666, Color3.fromRGB(0, 0, 255)),
            ColorSequenceKeypoint.new(.8333333333333334, Color3.fromRGB(255, 0, 255)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 0, 0))
        },
        Rotation = 90,
        Parent = absolutePosition2
    })
    local yPosition3 = createInstance2(key6, {
        AnchorPoint = Vector2.new(.5, .5),
        Position = UDim2.new(.5, 0, 0, 0),
        Size = UDim2.fromOffset(18, 5),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0,
        ZIndex = 3,
        Parent = absolutePosition2
    })
    addCorner(yPosition3, UDim.new(1, 0))
    addStroke(yPosition3, theme2.AccentDark, .4)
    local index32 = createInstance2(key6, {
        Position = UDim2.fromOffset(6, 122),
        Size = UDim2.fromOffset(118, 28),
        BackgroundColor3 = theme2.Surface,
        BorderSizePixel = 0,
        Parent = visibility6
    })
    addCorner(index32, UDim.new(0, 6))
    local layout = addStroke(index32)
    local textLabel10 = createInstance2("TextBox", {
        Position = UDim2.fromOffset(14, 0),
        Size = UDim2.new(1, -24, 1, 0),
        BackgroundTransparency = 1,
        Text = "",
        TextTruncate = Enum.TextTruncate.None,
        ClipsDescendants = false,
        TextColor3 = theme2.Text,
        TextSize = 13,
        FontFace = fonts.Regular,
        TextXAlignment = Enum.TextXAlignment.Left,
        ClearTextOnFocus = false,
        Parent = index32
    })
    local textLabel11 = createLabel{Position = UDim2.fromOffset(134, 122), Size = UDim2.new(1, -134, 0, 28), TextXAlignment = Enum.TextXAlignment.Right, TextSize = 13, FontFace = fonts.Regular, TextColor3 = theme2.Muted, Parent = visibility6}
    local value63 = {Open = false}
    local text2 = options27.Default
    if type(text2) == "string" then
        local success11, success12 = pcall(Color3.fromHex, text2)
        text2 = success11 and success12 or nil
    end
    if typeof(text2) ~= "Color3" then text2 = theme2.Accent end
    local object3, data15, enabled = Color3.toHSV(text2)
    local instance9
    local function resizeRowLabels2(titleLabel2)
        return string.format("#%02X%02X%02X", math.floor(titleLabel2.R * 255 + .5), math.floor(titleLabel2.G * 255 + .5), math.floor(titleLabel2.B * 255 + .5))
    end
    local function helperFunction17(value64)
        local value65 = Color3.fromHSV(object3, data15, enabled)
        value63.Value = value65
        count.BackgroundColor3 = value65
        color7.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromHSV(object3, 1, 1))
        tween(xPosition2, {Position = UDim2.fromScale(data15, 1 - enabled)}, value64, Enum.EasingStyle.Linear)
        tween(yPosition3, {Position = UDim2.new(.5, 0, object3, 0)}, value64, Enum.EasingStyle.Linear)
        if not textLabel10:IsFocused() then textLabel10.Text = resizeRowLabels2(value65) end
        textLabel11.Text = string.format("RGB %d, %d, %d", math.floor(value65.R * 255 + .5), math.floor(value65.G * 255 + .5), math.floor(value65.B * 255 + .5))
    end
    local function helperFunction18(value66, options28)
        helperFunction17(value66)
        if not options28 then runCallback(options27.Callback, value63.Value) end
    end
    function value63:Set(value67, options29)
        if type(value67) == "string" then
            local success13, success14 = pcall(Color3.fromHex, value67)
            value67 = success13 and success14 or nil
        end
        if typeof(value67) ~= "Color3" then
            warn"[Nexora] ColorPicker:Set expects a Color3 or hex string"
            return
        end
        object3, data15, enabled = Color3.toHSV(value67)
        helperFunction18(.25, options29)
        flashStroke(key7)
    end
    function value63:Get() return value63.Value end
    local function loadIconLibrary3(value68)
        value63.Open = value68
        tween(items11, {Size = UDim2.new(1, 0, 0, value68 and visible2 + 168 or visible2)}, .35, Enum.EasingStyle.Quint)
        state11:Set(value68)
        if value68 then visibility6.Visible = true
        else
            task.delay(.35, function()
                if not value63.Open then visibility6.Visible = false end
            end)
        end
    end
    function value63:SetOpen(value69) loadIconLibrary3(value69 == true) end
    object2.MouseButton1Click:Connect(function() loadIconLibrary3(not value63.Open) end)
    local function helperFunction19(value70)
        data15 = math.clamp((value70.X - absolutePosition.AbsolutePosition.X) / absolutePosition.AbsoluteSize.X, 0, 1)
        enabled = 1 - math.clamp((value70.Y - absolutePosition.AbsolutePosition.Y) / absolutePosition.AbsoluteSize.Y, 0, 1)
        helperFunction18(.04)
    end
    local function helperFunction20(value71)
        object3 = math.clamp((value71.Y - absolutePosition2.AbsolutePosition.Y) / absolutePosition2.AbsoluteSize.Y, 0, .999)
        helperFunction18(.04)
    end
    absolutePosition.InputBegan:Connect(function(value72)
        if isPrimaryInput(value72) then
            instance9 = "sv"
            tween(xPosition2, {Size = UDim2.fromOffset(14, 14)}, .15, Enum.EasingStyle.Back)
            helperFunction19(getMousePosition())
        end
    end)
    absolutePosition2.InputBegan:Connect(function(value73)
        if isPrimaryInput(value73) then
            instance9 = "hue"
            tween(yPosition3, {Size = UDim2.fromOffset(20, 7)}, .15, Enum.EasingStyle.Back)
            helperFunction20(getMousePosition())
        end
    end)
    self.Window:_listen("Changed", function(value74)
        if not instance9 or not isPointerInput(value74) then return end
        local value75 = getMousePosition()
        if instance9 == "sv" then helperFunction19(value75) else helperFunction20(value75) end
    end, value63)
    self.Window:_listen("Ended", function(value76)
        if instance9 and isPrimaryInput(value76) then
            instance9 = nil
            tween(xPosition2, {Size = UDim2.fromOffset(10, 10)}, .2)
            tween(yPosition3, {Size = UDim2.fromOffset(18, 5)}, .2)
        end
    end, value63)
    textLabel10.Focused:Connect(function() tween(layout, {Color = theme2.StrokeHover}, .15) end)
    textLabel10.FocusLost:Connect(function()
        tween(layout, {Color = theme2.Stroke}, .15)
        local element14, state12, frame10 = textLabel10.Text:match"^%s*#?(%x%x)(%x%x)(%x%x)%s*$"
        if element14 then
            value63:Set(Color3.fromRGB(tonumber(element14, 16), tonumber(state12, 16), tonumber(frame10, 16)))
        else
            textLabel10.Text = resizeRowLabels2(value63.Value)
        end
    end)
    helperFunction17(0)
    return registerControl(self, options27, value63, items11, "ColorPicker")
end

function TabMethods:Stepper(options30)
    local name3, state13, index33, instance10, visible3
    options30, name3, state13, index33, instance10, visible3 = createControlRow(self, options30, {Title = "Name", Description = "Desc", CurrentValue = "Default", Value = "Default", Increment = "Step"}, "Frame", 150, "Stepper")
    local key8 = math.min(options30.Min or 0, options30.Max or 100)
    local options31 = math.max(options30.Min or 0, options30.Max or 100)
    local xPosition3 = options30.Step or 1
    local player = options30.Suffix or ""
    local yPosition4 = createNumberFormatter(key8, options31, xPosition3)
    local handle6 = createInstance2("Frame", {
        AnchorPoint = Vector2.new(1, .5),
        Position = UDim2.new(1, -10, .5, 0),
        Size = UDim2.fromOffset(0, smallHeight),
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundColor3 = theme2.Surface,
        BorderSizePixel = 0,
        Parent = name3
    })
    addCorner(handle6, UDim.new(0, 6))
    local object4 = addStroke(handle6)
    createInstance2("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center, Parent = handle6})
    local function createIcon2(parent11, icon4)
        local data16 = createInstance2("TextButton", {
            Size = UDim2.fromOffset(smallHeight, smallHeight),
            BackgroundTransparency = 1,
            Text = parent11,
            TextColor3 = theme2.Muted,
            TextSize = 18,
            FontFace = fonts.Medium,
            AutoButtonColor = false,
            LayoutOrder = icon4,
            Parent = handle6
        })
        data16.MouseEnter:Connect(function() tween(data16, {TextColor3 = theme2.Accent}, .12) end)
        data16.MouseLeave:Connect(function() tween(data16, {TextColor3 = theme2.Muted}, .2) end)
        return data16
    end
    local count2 = createIcon2("−", 1)
    local items12 = createLabel{Size = UDim2.new(0, 30, 1, 0), TextSize = 13, TextColor3 = theme2.Accent, TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.None, LayoutOrder = 2, Parent = handle6}
    local data17 = createIcon2("+", 3)
    local function helperFunction21(value77)
        local value78 = math.max(items12.TextBounds.X + 12, 30)
        if value77 then items12.Size = UDim2.new(0, value78, 1, 0)
        else tween(items12, {Size = UDim2.new(0, value78, 1, 0)}, .2) end
    end
    items12:GetPropertyChangedSignal"TextBounds":Connect(function() helperFunction21(false) end)
    handle6:GetPropertyChangedSignal"AbsoluteSize":Connect(function()
        resizeRowLabels(instance10, visible3, handle6.AbsoluteSize.X / self.Window.Scale.Scale + 20)
    end)
    local value79 = {Value = math.clamp(options30.Default or key8, key8, options31)}
    local key9, position4 = yPosition4.snap, false
    local function parseKeyCode4()
        items12.Text = yPosition4.format(value79.Value) .. player
        tween(count2, {TextTransparency = value79.Value <= key8 and .6 or 0}, .15)
        tween(data17, {TextTransparency = value79.Value >= options31 and .6 or 0}, .15)
    end
    function value79:Set(value80, options32)
        value80 = key9(tonumber(value80) or key8)
        if value80 == value79.Value then return end
        value79.Value = value80
        parseKeyCode4()
        if not position4 then flashStroke(state13) end
        if not options32 then runCallback(options30.Callback, value80) end
    end
    function value79:Get() return value79.Value end
    local function createRow2(window3)
        position4 = true
        value79:Set(value79.Value + window3 * xPosition3)
        position4 = false
        tween(object4, {Color = theme2.StrokeHover}, .08)
        task.delay(.12, function() tween(object4, {Color = theme2.Stroke}, .2) end)
    end
    local layout2, manager = .4, .07
    local function helperFunction22(value81, options33)
        local element15, item38 = 0, false
        value81.InputBegan:Connect(function(value82)
            if not isPrimaryInput(value82) then return end
            element15 += 1
            local group8 = element15
            item38 = true
            createRow2(options33)
            task.delay(layout2, function()
                while item38 and element15 == group8 and not value79.Locked and not value79._destroyed and value81.Parent do
                    createRow2(options33)
                    task.wait(manager)
                end
            end)
        end)
        value81.InputEnded:Connect(function(value83) if isPrimaryInput(value83) then item38 = false end end)
        value81.MouseLeave:Connect(function() item38 = false end)
    end
    helperFunction22(count2, -1)
    helperFunction22(data17, 1)
    parseKeyCode4()
    task.defer(helperFunction21, true)
    return registerControl(self, options30, value79, name3, "Stepper")
end

function TabMethods:Progress(options34)
    options34 = normalizeOptions(options34, {Title = "Name", Description = "Desc", CurrentValue = "Default", Value = "Default"})
    local handle7, state14 = createRow(self, "Frame", options34.Desc and rowHeight + 10 or headerHeight + 10, options34)
    connectHoverStroke(handle7, state14)
    local index34 = options34.Desc and (rowHeight - 38) / 2 - 2 or 12
    createLabel{Name = "Title", Position = UDim2.fromOffset(14, index34), Size = UDim2.new(1, -110, 0, 18), Text = options34.Name or "Progress", Parent = handle7}
    if options34.Desc then
        createLabel{Name = "Desc", Position = UDim2.fromOffset(14, index34 + 20), Size = UDim2.new(1, -110, 0, 17), Text = options34.Desc, TextSize = 13, FontFace = fonts.Regular, TextColor3 = theme2.Muted, Parent = handle7}
    end
    local textLabel12 = createLabel{AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, index34), Size = UDim2.fromOffset(90, 18), TextXAlignment = Enum.TextXAlignment.Right, TextSize = 13, TextColor3 = theme2.Accent, Parent = handle7}
    local options35 = createInstance2("Frame", {
        Position = UDim2.new(0, 14, 1, -16),
        Size = UDim2.new(1, -28, 0, 5),
        BackgroundColor3 = theme2.Surface3,
        BorderSizePixel = 0,
        Parent = handle7
    })
    addCorner(options35, UDim.new(1, 0))
    local key10 = createInstance2("Frame", {Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = options34.Color or theme2.Accent, BorderSizePixel = 0, Parent = options35})
    addCorner(key10, UDim.new(1, 0))
    local value84 = {Value = math.clamp(options34.Default or 0, 0, 1)}
    local position5 = options34.Format
    local function isPrimaryInput2(input3)
        local value85 = value84.Value
        tween(key10, {Size = UDim2.new(value85, 0, 1, 0)}, input3, Enum.EasingStyle.Quint)
        if type(position5) == "function" then textLabel12.Text = tostring(position5(value85))
        else textLabel12.Text = string.format("%d%%", math.floor(value85 * 100 + .5)) end
    end
    function value84:Set(value86, options36)
        value86 = math.clamp(tonumber(value86) or 0, 0, 1)
        if value86 == value84.Value then return end
        value84.Value = value86
        isPrimaryInput2(.35)
        if not options36 then runCallback(options34.Callback, value86) end
    end
    function value84:Get() return value84.Value end
    function value84:SetColor(value87) key10.BackgroundColor3 = value87 end
    isPrimaryInput2(0)
    return registerControl(self, options34, value84, handle7, "Progress")
end

function TabMethods:ConfigManager(options37)
    options37 = normalizeOptions(options37, {})
    local config3 = self.Window
    local items13 = {}
    self:Section(options37.Name or "Configs")
    local callback5 = self:Input{
        Name = "Config name",
        Placeholder = config3.ConfigName,
        Callback = function(value88, options38) if options38 and #value88 > 0 then items13:Save(value88) end end
    }
    local callback6 = self:Dropdown{
        Name = "Saved configs",
        Options = config3:ListConfigs(),
        Default = config3.ConfigName,
        Callback = function(value89) if value89 then callback5:Set(value89, true) end end
    }
    function items13:Refresh() callback6:Refresh(config3:ListConfigs(), true) end
    function items13:Save(value90)
        value90 = value90 or callback6:Get() or config3.ConfigName
        local data18, frame11 = config3:SaveConfig(value90)
        items13:Refresh()
        if data18 then callback6:Set(config3.ConfigName, true) end
        config3:Notify{Title = data18 and "Config saved" or "Save failed", Content = data18 and config3.ConfigName or tostring(frame11), Type = data18 and "Success" or "Error", Duration = 3}
    end
    function items13:Load(value91)
        value91 = value91 or callback6:Get()
        if not value91 then return end
        local data19, state15 = config3:LoadConfig(value91)
        config3:Notify{Title = data19 and "Config loaded" or "Load failed", Content = data19 and value91 or tostring(state15), Type = data19 and "Success" or "Error", Duration = 3}
    end
    function items13:Delete(value92)
        value92 = value92 or callback6:Get()
        if not value92 then return end
        local state16, frame12 = config3:DeleteConfig(value92)
        items13:Refresh()
        config3:Notify{Title = state16 and "Config deleted" or "Delete failed", Content = state16 and value92, Type = state16 and "Info" or "Error", Duration = 3}
    end
    self:Button{Name = "Save", Desc = "Writes every flagged element to the selected name", Icon = "save", Style = "Primary", Callback = function()
        local value93 = callback5:Get()
        items13:Save(#value93 > 0 and value93 or nil)
    end}
    self:Button{Name = "Load", Icon = "folder-open", Callback = function() items13:Load() end}
    self:Button{Name = "Delete", Icon = "trash-2", Callback = function()
        local data20 = callback6:Get()
        if not data20 then return end
        config3:Confirm{Title = "Delete config", Content = "Remove " .. data20 .. "? This cannot be undone.", Icon = "trash-2", ConfirmText = "Delete", Callback = function() items13:Delete(data20) end}
    end}
    self:Toggle{Name = "Auto save", Desc = "Save whenever a flagged element changes", Default = config3._autoSaveEnabled, Callback = function(value94) config3:SetAutoSave(value94) end}
    return items13
end

function TabMethods:ThemePicker(options39)
    options39 = normalizeOptions(options39, {Title = "Name", Description = "Desc"})
    local theme3 = options39.Callback
    return self:Dropdown{
        Name = options39.Name or "Theme",
        Desc = options39.Desc,
        Options = Nexora:GetThemes(),
        Default = Nexora.ThemeName,
        Flag = options39.Flag,
        Callback = function(value95)
            if value95 then Nexora:SetTheme(value95) end
            runCallback(theme3, value95)
        end
    }
end

local GeneratedMethodExclusions = {Select = true}

function TabMethods:Select()
    self.Window:SelectTab(self)
end

for index35, item39 in pairs(table.clone(TabMethods)) do
    if type(item39) == "function" and index35:sub(1, 1) ~= "_" and index35:sub(1, 6) ~= "Create" and not GeneratedMethodExclusions[index35] then
        TabMethods["Create" .. index35] = item39
    end
end

local function getExecutorName()
    local value96
    pcall(function()
        if typeof(identifyexecutor) == "function" then value96 = (identifyexecutor())
        elseif typeof(getexecutorname) == "function" then value96 = getexecutorname() end
    end)
    if type(value96) == "string" and #value96 > 0 then return value96 end
    return RunService:IsStudio() and "Studio" or "Unknown"
end

local function getGameName()
    local success15, success16 = pcall(function()
        return game:GetService"MarketplaceService":GetProductInfo(game.PlaceId)
    end)
    if success15 and type(success16) == "table" and success16.Name then return success16.Name end
    return "Unknown game"
end

local CountryNames = {
    US = "United States", GB = "United Kingdom", DE = "Germany", FR = "France",
    NL = "Netherlands", SG = "Singapore", JP = "Japan", AU = "Australia",
    BR = "Brazil", IN = "India", HK = "Hong Kong", CA = "Canada"
}

local function getLocationLabel(callback7)
    task.spawn(function()
        local item40 = request or http_request or syn and syn.request or http and http.request
        local element16
        if type(item40) == "function" then
            pcall(function()
                local value97 = item40{Url = "https://ipinfo.io/json", Method = "GET"}
                local data21 = type(value97) == "table" and (value97.Body or value97.body) or nil
                if type(data21) == "string" then
                    local value98 = HttpService:JSONDecode(data21)
                    if type(value98) == "table" and value98.country then
                        local item41 = CountryNames[value98.country] or value98.country
                        element16 = value98.city and value98.city .. ", " .. item41 or item41
                    end
                end
            end)
        end
        callback7(element16 or "Unavailable")
    end)
end

local NotificationStyles = {Info = AccentKey, Success = "Success", Warning = "Warning", Error = "Error"}

local WindowMethods = {}
WindowMethods.__index = WindowMethods

function Nexora.Window(unusedArgument, options40)
    local httpService2, value99, index36, manager2, player2, bounds = "NexoraUI", "Frame", "CanvasGroup", "UIListLayout", "AbsoluteSize", "table"
    options40 = normalizeOptions(options40, {Name = "Title", LoadingSubtitle = "Subtitle", ToggleUIKeybind = "Keybind"})
    if options40.Theme ~= nil then Nexora:SetTheme(options40.Theme) end
    local value100 = UDim2.fromOffset(700, 410)
    local name4 = parseKeyCode(options40.Keybind) or Enum.KeyCode.LeftShift
    local items14 = setmetatable({
        Tabs = {},
        Flags = {},
        CurrentTab = nil,
        Open = true,
        Keybind = name4,
        _connections = {},
        _controls = {},
        _inputListeners = {Began = {}, Changed = {}, Ended = {}, Render = {}},
        _frameSteps = {},
        _destroyed = false
    }, WindowMethods)
    local function replaceThemeColor(instance11)
        return function(...)
            for index37, item42 in ipairs(items14._inputListeners[instance11]) do item42(...) end
        end
    end
    local xPosition4 = replaceThemeColor"Render"
    table.insert(items14._connections, RunService.RenderStepped:Connect(function(value101)
        xPosition4(value101)
        for index38, item43 in ipairs(items14._frameSteps) do item43(value101) end
    end))
    table.insert(items14._connections, UserInputService.InputBegan:Connect(replaceThemeColor"Began"))
    table.insert(items14._connections, UserInputService.InputChanged:Connect(replaceThemeColor"Changed"))
    table.insert(items14._connections, UserInputService.InputEnded:Connect(replaceThemeColor"Ended"))
    local state17 = createInstance2("ScreenGui", {
        Name = options40.Name or httpService2,
        IgnoreGuiInset = true,
        ResetOnSpawn = false,
        DisplayOrder = 999,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    })
    items14.Gui = state17
    local visibility7 = createInstance2(value99, {
        Name = "Window",
        AnchorPoint = Vector2.new(.5, .5),
        Position = UDim2.fromScale(.5, .5),
        Size = value100,
        BackgroundTransparency = 1,
        Parent = state17
    })
    items14.Root = visibility7
    local scale2 = createInstance2("UIScale", {Parent = visibility7})
    items14.Scale = scale2
    local position6 = createInstance2("ImageLabel", {
        Position = UDim2.fromOffset(-25, -25),
        Size = UDim2.new(1, 50, 1, 50),
        BackgroundTransparency = 1,
        Image = assets.Shadow,
        ImageColor3 = Color3.new(0, 0, 0),
        ImageTransparency = .6,
        ScaleType = Enum.ScaleType.Slice,
        SliceCenter = Rect.new(49, 49, 450, 450),
        Parent = visibility7
    })
    items14.Shadow = position6
    local callback8 = createInstance2(index36, {
        Name = "Body",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = theme2.Background,
        BorderSizePixel = 0,
        Parent = visibility7
    })
    items14.Body = callback8
    addCorner(callback8, UDim.new(0, 10))
    items14.BodyStroke = addStroke(callback8, theme2.Stroke)
    createDivider(callback8)
    createGlow(callback8, UDim2.fromOffset(500, 180), UDim2.new(.5, 0, 1, 8), .86, 270)
    createGlow(callback8, UDim2.fromOffset(130, 60), UDim2.new(0, -10, 1, -10), .75, 90)
    createGlow(callback8, UDim2.fromOffset(520, 240), UDim2.new(1, -14, 0, 10), .92, 90)
    local data22 = createInstance2(value99, {Name = "Sidebar", Size = UDim2.new(0, 170, 1, 0), BackgroundTransparency = 1, Parent = callback8})
    createInstance2(value99, {
        Position = UDim2.new(0, 170, 0, 28),
        Size = UDim2.new(0, 1, 1, -56),
        BackgroundColor3 = theme2.Stroke,
        BorderSizePixel = 0,
        Parent = callback8
    })
    local themeKeys2 = createInstance2(value99, {Name = "Header", Size = UDim2.new(1, 0, 0, 72), BackgroundTransparency = 1, Parent = data22})
    local query = createInstance2("ImageLabel", {
        Position = UDim2.fromOffset(22, 27),
        Size = UDim2.fromOffset(30, 28),
        BackgroundTransparency = 1,
        Image = "",
        ImageColor3 = theme2.Accent,
        ScaleType = Enum.ScaleType.Fit,
        Parent = themeKeys2
    })
    setIconImage(query, options40.Icon or assets.Logo)
    items14._logo = query
    items14._titleLabel = createLabel{Position = UDim2.fromOffset(60, 25), Size = UDim2.new(1, -70, 0, 20), Text = options40.Title or "Nexora", TextSize = 20, Parent = themeKeys2}
    items14._subtitleLabel = createLabel{Position = UDim2.fromOffset(60, 45), Size = UDim2.new(1, -70, 0, 14), Text = options40.Subtitle or "", TextSize = 13, FontFace = fonts.Regular, TextColor3 = theme2.Muted, Parent = themeKeys2}
    local text3 = createInstance2("ScrollingFrame", {
        Name = "Tabs",
        Position = UDim2.fromOffset(0, 80),
        Size = UDim2.new(1, 0, 1, -116),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 0,
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.new(),
        Parent = data22
    })
    items14.TabList = text3
    if isTouch then text3:SetAttribute("NoDrag", true) end
    addPadding(text3, 16, 16, 4, 4)
    createInstance2(manager2, {SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4), Parent = text3})
    local visibility8 = createInstance2(value99, {
        AnchorPoint = Vector2.new(0, .5),
        Position = UDim2.fromOffset(6, 0),
        Size = UDim2.fromOffset(3, 18),
        BackgroundColor3 = theme2.Accent,
        BorderSizePixel = 0,
        Visible = false,
        ZIndex = 2,
        Parent = data22
    })
    addCorner(visibility8, UDim.new(1, 0))
    items14.Indicator = visibility8
    local result4 = text3.CanvasPosition.Y
    table.insert(items14._frameSteps, function()
        local item44 = text3.CanvasPosition.Y
        if item44 == result4 or not items14.CurrentTab or not items14._introDone then return end
        result4 = item44
        local value102 = items14:_indicatorY(items14.CurrentTab)
        local element17 = text3.Position.Y.Offset
        local state18 = element17 + text3.AbsoluteSize.Y / items14.Scale.Scale
        visibility8.Visible = value102 > element17 and value102 < state18
        visibility8.Position = UDim2.fromOffset(6, value102)
    end)
    local state19 = createInstance2(value99, {
        Position = UDim2.new(0, 22, 1, -36),
        Size = UDim2.new(1, -44, 0, 22),
        BackgroundTransparency = 1,
        Visible = false,
        Parent = data22
    })
    local absoluteSize4 = createInstance2(value99, {
        Size = UDim2.fromOffset(0, 22),
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundColor3 = theme2.Surface,
        BorderSizePixel = 0,
        Parent = state19
    })
    addCorner(absoluteSize4, UDim.new(0, 5))
    addStroke(absoluteSize4)
    addPadding(absoluteSize4, 7, 7)
    local yPosition5 = createLabel{Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Text = formatKeyCode(name4), TextSize = 11, TextColor3 = theme2.Muted, TextTruncate = Enum.TextTruncate.None, Parent = absoluteSize4}
    items14._keyChipLabel = yPosition5
    local position7 = createLabel{Size = UDim2.new(1, 0, 1, 0), Text = isTouch and "or tap the pill" or "to hide", TextSize = 12, FontFace = fonts.Regular, TextColor3 = theme2.Muted, Parent = state19}
    local function isPointerInput2()
        position7.Position = UDim2.fromOffset(absoluteSize4.AbsoluteSize.X / items14.Scale.Scale + 8, 0)
    end
    absoluteSize4:GetPropertyChangedSignal(player2):Connect(isPointerInput2)
    task.defer(isPointerInput2)
    local group9 = createInstance2(value99, {
        Name = "Content",
        Position = UDim2.fromOffset(171, 0),
        Size = UDim2.new(1, -171, 1, 0),
        BackgroundTransparency = 1,
        ClipsDescendants = true,
        Parent = callback8
    })
    items14.Content = group9
    items14._outLayer = createInstance2(index36, {Name = "TransitionOut", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 2, Parent = group9})
    items14._inLayer = createInstance2(index36, {Name = "TransitionIn", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 3, Parent = group9})
    local window4 = createInstance2("TextButton", {
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -14, 0, 14),
        Size = UDim2.fromOffset(34, 34),
        BackgroundColor3 = theme2.Surface2,
        BackgroundTransparency = 1,
        Text = "×",
        TextColor3 = theme2.Muted,
        TextSize = 28,
        FontFace = fonts.Bold,
        AutoButtonColor = false,
        ZIndex = 5,
        Parent = group9
    })
    addPadding(window4, 0, 0, 1, 0)
    addCorner(window4, UDim.new(0, 8))
    window4.MouseEnter:Connect(function() tween(window4, {BackgroundTransparency = 0, TextColor3 = theme2.Text}, .15) end)
    window4.MouseLeave:Connect(function() tween(window4, {BackgroundTransparency = 1, TextColor3 = theme2.Muted}, .2) end)
    window4.MouseButton1Click:Connect(function() items14:Toggle(false) end)
    local size5 = createInstance2(value99, {
        Name = "Notifications",
        AnchorPoint = Vector2.new(1, 1),
        Position = UDim2.new(1, -20, 1, -20),
        Size = UDim2.new(0, 280, 1, -40),
        BackgroundTransparency = 1,
        Parent = state17
    })
    local function helperFunction23()
        size5.Size = UDim2.new(0, math.min(280, state17.AbsoluteSize.X - 40), 1, -40)
    end
    table.insert(items14._connections, state17:GetPropertyChangedSignal(player2):Connect(helperFunction23))
    createInstance2(manager2, {SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Bottom, Padding = UDim.new(0, 4), Parent = size5})
    items14.NotifyHolder = size5
    items14._notifyOrder = 0
    items14._toasts = {}
    items14.MaxNotifications = options40.MaxNotifications or 4
    items14._controlsDirty = true
    table.insert(items14._connections, callback8.DescendantAdded:Connect(function() items14._controlsDirty = true end))
    table.insert(items14._connections, callback8.DescendantRemoving:Connect(function() items14._controlsDirty = true end))
    items14.MaxSize = options40.MaxSize
    items14.KeepOnScreen = options40.KeepOnScreen ~= false
    local enabled2 = options40.ConfigurationSaving
    if type(enabled2) == bounds and enabled2.Enabled ~= false then
        items14.ConfigFolder = enabled2.FolderName or httpService2
        items14.ConfigName = enabled2.FileName or "default"
        items14._autoSaveEnabled = enabled2.AutoSave == true
    else
        items14.ConfigFolder = httpService2
        items14.ConfigName = "default"
        items14._autoSaveEnabled = false
    end
    table.insert(items14._connections, UserInputService.InputBegan:Connect(function(value103, options41)
        if options41 then return end
        if value103.KeyCode == Enum.KeyCode.Escape and items14._dialog and items14._dialog.Dismissable then
            items14._dialog.Cancel()
            return
        end
        if value103.UserInputType == Enum.UserInputType.Keyboard and value103.KeyCode == items14.Keybind then
            task.defer(function()
                local item45 = items14._consumedKey == value103.KeyCode and os.clock() - (items14._consumedAt or 0) < .2
                items14._consumedKey = nil
                if not item45 and not items14._destroyed then items14:Toggle(not items14.Open) end
            end)
        end
    end))
    pcall(function()
        if typeof(syn) == "table" and typeof(syn.protect_gui) == "function" then syn.protect_gui(state17) end
    end)
    state17.Parent = options40.Parent or getGuiParent()
    scale2.Scale = .9
    callback8.GroupTransparency = 1
    position6.ImageTransparency = 1
    items14.BodyStroke.Transparency = 1
    visibility7.Visible = false
    items14:_enableDrag()
    items14:_fitToScreen(true)
    table.insert(items14._connections, state17:GetPropertyChangedSignal(player2):Connect(function()
        items14:_fitToScreen()
        items14:_clampToScreen()
    end))
    if options40.OpenButton ~= nil and options40.OpenButton ~= false or options40.OpenButton == nil and isTouch then
        items14:_createOpenButton(type(options40.OpenButton) == bounds and options40.OpenButton or {})
    end
    items14._introDone = false
    table.insert(Nexora.Windows, items14)
    if options40.Home then items14:_buildHome(type(options40.Home) == bounds and options40.Home or {}) end
    if next(Nexora.Themes) == nil then
        task.defer(function()
            items14:Notify{Title = "Themes unavailable", Content = "Config/Themes.lua could not be used. Check the console for details.", Type = "Warning", Duration = 8}
        end)
    end
    local result5 = options40.Loading
    if type(result5) == bounds then
        options40.LoadingDuration = result5.Duration or options40.LoadingDuration
        options40.LoadingText = result5.Text or result5.Subtitle or options40.LoadingText
        options40.LoadingSteps = result5.Steps or options40.LoadingSteps
        options40.LoadingTitle = result5.Title or options40.LoadingTitle
        options40.LoadingCompleteText = result5.CompleteText or options40.LoadingCompleteText
        result5 = result5.Enabled ~= false
    end
    if result5 == false then
        task.defer(function() items14:_playIntro() end)
    else
        items14:_showLoader(options40)
    end
    return items14
end

Nexora.CreateWindow = Nexora.Window

local function replaceThemeColor2(instance12, propertyName, colorMap)
    local theme4 = instance12[propertyName]:ToHex()
    local theme5 = colorMap[theme4]
    if theme5 then instance12[propertyName] = theme5 end
end

local function replaceGradientColors(gradient, colorMap2)
    local item46 = false
    local items15 = {}
    for index39, item47 in ipairs(gradient.Color.Keypoints) do
        local state20 = colorMap2[item47.Value:ToHex()]
        if state20 then item46 = true end
        items15[index39] = ColorSequenceKeypoint.new(item47.Time, state20 or item47.Value)
    end
    if item46 then gradient.Color = ColorSequence.new(items15) end
end

local function recolorInstance(instance13, colorMap3)
    if instance13:GetAttribute"NexoraNoTheme" then return end
    if instance13:IsA"GuiObject" then replaceThemeColor2(instance13, "BackgroundColor3", colorMap3) end
    if instance13:IsA"TextLabel" or instance13:IsA"TextButton" or instance13:IsA"TextBox" then replaceThemeColor2(instance13, "TextColor3", colorMap3) end
    if instance13:IsA"TextBox" then replaceThemeColor2(instance13, "PlaceholderColor3", colorMap3) end
    if instance13:IsA"ImageLabel" or instance13:IsA"ImageButton" then replaceThemeColor2(instance13, "ImageColor3", colorMap3) end
    if instance13:IsA"ScrollingFrame" then replaceThemeColor2(instance13, "ScrollBarImageColor3", colorMap3) end
    if instance13:IsA"UIStroke" then replaceThemeColor2(instance13, "Color", colorMap3)
    elseif instance13:IsA"UIGradient" then replaceGradientColors(instance13, colorMap3) end
end

local function recolorWindows(colorMap4)
    for index40, item48 in ipairs(Nexora.Windows) do
        if item48.Gui and item48.Gui.Parent then
            for index41, item49 in ipairs(item48.Gui:GetDescendants()) do recolorInstance(item49, colorMap4) end
        end
    end
end

local function resolveTheme(themeInput)
    if type(themeInput) == "string" then
        local theme6 = Nexora.Themes[themeInput]
        if not theme6 then warn("[Nexora] unknown theme: " .. themeInput); return nil end
        return table.clone(theme6), themeInput
    elseif type(themeInput) == "table" then
        local theme7 = Nexora.Themes[themeInput.Base or "Default"] or Nexora.Themes.Default or Nexora.Theme
        local theme8 = table.clone(theme7)
        for index42, item50 in ipairs(themeKeys) do if typeof(themeInput[item50]) == "Color3" then theme8[item50] = themeInput[item50] end end
        return theme8, themeInput.Name or "Custom"
    end
    warn"[Nexora] SetTheme expects a theme name or a table of colours"
    return nil
end

function Nexora:GetThemes()
    local theme9 = {}
    for index43 in pairs(Nexora.Themes) do if index43 ~= "Default" then table.insert(theme9, index43) end end
    table.sort(theme9)
    if Nexora.Themes.Default then table.insert(theme9, 1, "Default") end
    return theme9
end

function Nexora:AddTheme(options42, options43)
    assert(type(options42) == "string" and options42 ~= "", "AddTheme needs a name")
    local theme10 = resolveTheme(options43)
    if theme10 then Nexora.Themes[options42] = theme10 end
    return theme10 ~= nil
end

local themeTransitionGeneration = 0

function Nexora:SetTheme(options44)
    local theme11, theme12 = resolveTheme(options44)
    if not theme11 then return false end
    local items16, items17 = {}, {}
    for index44, item51 in ipairs(themeKeys) do items17[theme11[item51]:ToHex()] = true end
    for index45, item52 in ipairs(themeKeys) do
        local theme13, theme14 = theme2[item52], theme11[item52]
        local theme15 = theme13:ToHex()
        if theme13 ~= theme14 and items16[theme15] == nil then items16[theme15] = theme14 end
    end
    for index46, item53 in ipairs(themeKeys) do theme2[item53] = theme11[item53] end
    Nexora.ThemeName = theme12
    recolorWindows(items16)
    themeTransitionGeneration += 1
    local theme16 = themeTransitionGeneration
    local items18 = {}
    for index47, item54 in pairs(items16) do if not items17[index47] then items18[index47] = item54 end end
    task.delay(.6, function() if theme16 == themeTransitionGeneration then recolorWindows(items18) end end)
    return true
end

function Nexora:Notify(options45)
    local value104 = Nexora.Windows[#Nexora.Windows]
    if value104 then return value104:Notify(options45) end
end

function Nexora:Confirm(options46)
    local value105 = Nexora.Windows[#Nexora.Windows]
    if value105 then return value105:Confirm(options46) end
end

function Nexora:Dialog(options47)
    local value106 = Nexora.Windows[#Nexora.Windows]
    if value106 then return value106:Dialog(options47) end
end

local function isPointInside2(point, guiObject)
    local item55, data23 = guiObject.AbsolutePosition, guiObject.AbsoluteSize
    return point.X >= item55.X and point.X <= item55.X + data23.X and point.Y >= item55.Y and point.Y <= item55.Y + data23.Y
end

local function isVisibleInClipArea(instance14, ancestor, point2)
    local value107 = instance14
    while value107 and value107 ~= ancestor and value107:IsA"GuiObject" do
        if not value107.Visible then return false end
        local element18 = value107.Parent
        if element18 and element18 ~= ancestor and element18:IsA"GuiObject" and (element18.ClipsDescendants or element18:IsA"ScrollingFrame") and not isPointInside2(point2, element18) then
            return false
        end
        value107 = element18
    end
    return true
end

function WindowMethods:_refreshControls()
    local value108 = {}
    for index48, item56 in ipairs(self.Body:GetDescendants()) do
        if item56:IsA"GuiButton" or item56:IsA"TextBox" or item56:GetAttribute"NoDrag" then table.insert(value108, item56) end
    end
    self._controls = value108
    self._controlsDirty = false
end

function WindowMethods:_overControl(control3)
    if self._dialog then return true end
    if self._controlsDirty then self:_refreshControls() end
    for index49, item57 in ipairs(self._controls) do
        if item57.Parent and isPointInside2(control3, item57) and isVisibleInClipArea(item57, self.Body, control3) then return true end
    end
    return false
end

function WindowMethods:_overOverlay(position8)
    if self._grip and isPointInside2(position8, self._grip) then return true end
    if self.OpenButton and self.OpenButton.Visible and isPointInside2(position8, self.OpenButton) then return true end
    for index50, item58 in ipairs(self.NotifyHolder:GetChildren()) do
        if item58:IsA"GuiObject" and isPointInside2(position8, item58) then return true end
    end
    return false
end

function WindowMethods:_enableDrag()
    local value109 = false
    local element19 = Vector2.zero
    local item59
    local function rgb4()
        local absolutePosition3 = self.Root
        return absolutePosition3.AbsolutePosition + absolutePosition3.AbsoluteSize * absolutePosition3.AnchorPoint - self.Gui.AbsolutePosition
    end
    table.insert(self._connections, UserInputService.InputBegan:Connect(function(value110)
        if not isPrimaryInput(value110) then return end
        if not self.Open or not self.Root.Visible then return end
        local item60 = getMousePosition()
        if not isPointInside2(item60, self.Body) or self:_overControl(item60) or self:_overOverlay(item60) then return end
        value109 = true
        element19 = item60 - rgb4()
    end))
    table.insert(self._connections, UserInputService.InputEnded:Connect(function(value111)
        if not value109 then return end
        if isPrimaryInput(value111) then
            value109, item59 = false, nil
            self:_clampToScreen()
        end
    end))
    table.insert(self._frameSteps, function(value112)
        if not value109 then return end
        item59 = getMousePosition() - element19
        local group10 = rgb4()
        local handle8 = 1 - math.exp(-value112 * 45)
        local state21 = group10:Lerp(item59, handle8)
        self.Root.Position = UDim2.fromOffset(state21.X, state21.Y)
    end)
end

local function revealFrame(frame13, delay, force)
    if not frame13.Visible and not force then return end
    frame13.Visible = false
    task.delay(delay, function()
        if not frame13.Parent then return end
        local data24 = createInstance2("UIScale", {Scale = .94, Parent = frame13})
        frame13.Visible = true
        tween(data24, {Scale = 1}, .4, Enum.EasingStyle.Back)
        task.delay(.4, function() data24:Destroy() end)
    end)
end

function WindowMethods:_revealCards(tab, delay2)
    if tab._revealed then return end
    tab._revealed = true
    local item61 = 0
    for index51, item62 in ipairs(tab.List:GetChildren()) do
        if item62:IsA"GuiObject" then
            revealFrame(item62, (delay2 or 0) + item61 * .035)
            item61 += 1
        end
    end
end

function WindowMethods:_playIntro(animateImmediately)
    if self._introDone then return end
    self._introDone = true
    task.delay(1, function() self._autoSaveReady = true end)
    local position9, data25, state22, scale3 = self.Root, self.Body, self.Shadow, self.Scale
    if self.CurrentTab then self:_revealCards(self.CurrentTab, animateImmediately and .15 or .25) end
    position9.Visible = true
    if animateImmediately then
        scale3.Scale = self._fitScale or 1
        position9.Position = UDim2.fromScale(.5, .5)
        tween(data25, {GroupTransparency = 0}, .3)
        tween(self.BodyStroke, {Transparency = 0}, .3)
        tween(state22, {ImageTransparency = .6}, .3)
    else
        position9.Position = UDim2.new(.5, 0, .5, 24)
        tween(scale3, {Scale = self._fitScale or 1}, .5, Enum.EasingStyle.Back)
        tween(position9, {Position = UDim2.fromScale(.5, .5)}, .5, Enum.EasingStyle.Quint)
        tween(data25, {GroupTransparency = 0}, .35)
        tween(self.BodyStroke, {Transparency = 0}, .35)
    end
    if not animateImmediately then tween(state22, {ImageTransparency = .6}, .5) end
    for index52, item63 in ipairs(self.Tabs) do revealFrame(item63._button, .1 + index52 * .05, true) end
    self.Indicator.Visible = false
    task.delay(.15 + #self.Tabs * .05, function()
        if self.CurrentTab then self:_placeIndicator(self.CurrentTab) end
    end)
end

function WindowMethods:_showLoader(options48)
    local handle9 = "Frame"
    local items19 = options48.LoadingDuration or 4.5
    local window5 = self.Gui
    local parent12 = createInstance2("CanvasGroup", {
        AnchorPoint = Vector2.new(.5, .5),
        Position = UDim2.new(.5, 0, .5, 16),
        Size = UDim2.fromOffset(320, 150),
        BackgroundColor3 = theme2.Background,
        BackgroundTransparency = 0.2,
        BorderSizePixel = 0,
        GroupTransparency = 1,
        ZIndex = 10,
        Parent = window5
    })
    local xPosition5 = addCorner(parent12, UDim.new(0, 12))
    local yPosition6 = addStroke(parent12, theme2.Stroke, 1)
    createDivider(parent12)
    createGlow(parent12, UDim2.fromOffset(320, 140), UDim2.new(1, -20, 0, -20), .85, 90)
    createGlow(parent12, UDim2.fromOffset(240, 100), UDim2.new(0, 10, 1, 10), .9, 270)
    local position10 = createInstance2("UIScale", {Scale = .92, Parent = parent12})
    local value113 = createInstance2("ImageLabel", {
        Position = UDim2.fromOffset(-25, -25),
        Size = UDim2.new(1, 50, 1, 50),
        BackgroundTransparency = 1,
        Image = assets.Shadow,
        ImageColor3 = Color3.new(0, 0, 0),
        ImageTransparency = 1,
        ScaleType = Enum.ScaleType.Slice,
        SliceCenter = Rect.new(49, 49, 450, 450),
        ZIndex = 0,
        Parent = parent12
    })
    local result6 = createInstance2(handle9, {Position = UDim2.fromOffset(24, 26), Size = UDim2.fromOffset(40, 40), BackgroundTransparency = 1, Parent = parent12})
    local name5 = createInstance2("ImageLabel", {
        AnchorPoint = Vector2.new(.5, .5),
        Position = UDim2.fromScale(.5, .5),
        Size = UDim2.fromScale(.5, .5),
        Rotation = -14,
        BackgroundTransparency = 1,
        ImageColor3 = theme2.Accent,
        ImageTransparency = 1,
        ScaleType = Enum.ScaleType.Fit,
        Parent = result6
    })
    setIconImage(name5, options48.Icon or assets.Logo)
    task.delay(.15, function()
        tween(name5, {Size = UDim2.fromScale(.85, .85), Rotation = 0}, .6, Enum.EasingStyle.Back)
        tween(name5, {ImageTransparency = 0}, .4)
    end)
    createLabel{Position = UDim2.fromOffset(78, 30), Size = UDim2.new(1, -100, 0, 22), Text = options48.LoadingTitle or options48.Title or "Nexora", TextSize = 20, Parent = parent12}
    local textLabel13 = createLabel{Position = UDim2.fromOffset(78, 52), Size = UDim2.new(1, -100, 0, 16), Text = options48.LoadingText or options48.Subtitle or "Loading", TextSize = 13, FontFace = fonts.Regular, TextColor3 = theme2.Muted, Parent = parent12}
    local percentage = createLabel{
        Position = UDim2.new(1, -70, 1, -55),
        Size = UDim2.fromOffset(46, 16),
        Text = "0%",
        TextSize = 11,
        TextColor3 = theme2.Accent,
        TextXAlignment = Enum.TextXAlignment.Right,
        Parent = parent12
    }
    local key11 = createInstance2(handle9, {Position = UDim2.new(0, 24, 1, -30), Size = UDim2.new(1, -48, 0, 4), BackgroundColor3 = theme2.Surface3, BorderSizePixel = 0, ClipsDescendants = true, Parent = parent12})
    addCorner(key11, UDim.new(1, 0))
    local callback9 = createInstance2(handle9, {Size = UDim2.fromScale(0, 1), BackgroundColor3 = theme2.Accent, BorderSizePixel = 0, Parent = key11})
    addCorner(callback9, UDim.new(1, 0))
    local options49 = createInstance2(handle9, {
        Position = UDim2.fromScale(-.4, 0),
        Size = UDim2.fromScale(.4, 1),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BackgroundTransparency = .6,
        BorderSizePixel = 0,
        ZIndex = 2,
        Parent = key11
    })
    createInstance2("UIGradient", {
        Transparency = NumberSequence.new{
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(.5, 0),
            NumberSequenceKeypoint.new(1, 1)
        },
        Parent = options49
    })
    tween(parent12, {GroupTransparency = 0, Position = UDim2.fromScale(.5, .5)}, .4, Enum.EasingStyle.Quint)
    tween(position10, {Scale = 1}, .5, Enum.EasingStyle.Back)
    tween(value113, {ImageTransparency = .6}, .4)
    local state23 = TweenService:Create(options49, TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1), {Position = UDim2.fromScale(1, 0)})
    state23:Play()
    tween(callback9, {Size = UDim2.fromScale(.85, 1)}, items19 * .8, Enum.EasingStyle.Quart)
    task.spawn(loadIconLibrary)
    local text4 = options48.LoadingSteps or {
        "Preparing interface",
        "Loading icons",
        "Initializing components",
        "Almost there"
    }

    task.spawn(function()
        local startedAt = os.clock()
        while parent12.Parent do
            local progress = math.clamp((os.clock() - startedAt) / items19, 0, 1)
            percentage.Text = string.format("%d%%", math.floor(progress * 100 + .5))
            if progress >= 1 then break end
            task.wait(.05)
        end
    end)

    for index53, item64 in ipairs(text4) do
        task.delay(items19 * (index53 - 1) / #text4, function()
            if parent12.Parent then textLabel13.Text = item64 end
        end)
    end

    task.delay(items19, function()
        if not parent12.Parent then return end
        textLabel13.Text = options48.LoadingCompleteText or "Initialization complete"
        percentage.Text = "100%"
        tween(callback9, {Size = UDim2.fromScale(1, 1)}, .25, Enum.EasingStyle.Quint)
        task.delay(.25, function()
            state23:Cancel()
            for index54, item65 in ipairs(parent12:GetChildren()) do
                if item65:IsA"TextLabel" then tween(item65, {TextTransparency = 1}, .15) end
            end
            for index55, item66 in ipairs(result6:GetChildren()) do tween(item66, {ImageTransparency = 1}, .15) end
            tween(key11, {BackgroundTransparency = 1}, .15)
            tween(callback9, {BackgroundTransparency = 1}, .15)
            tween(options49, {BackgroundTransparency = 1}, .1)
            local value114 = self._fitScale or 1
            local element20 = self.Root.Size
            tween(parent12, {Size = UDim2.fromOffset(element20.X.Offset * value114, element20.Y.Offset * value114), Position = UDim2.fromScale(.5, .5)}, .5, Enum.EasingStyle.Quint)
            tween(xPosition5, {CornerRadius = UDim.new(0, 10)}, .5, Enum.EasingStyle.Quint)
            tween(position10, {Scale = 1}, .5, Enum.EasingStyle.Quint)
            task.delay(.28, function()
                self:_playIntro(true)
                tween(parent12, {GroupTransparency = 1}, .25)
                tween(yPosition6, {Transparency = 1}, .2)
                tween(value113, {ImageTransparency = 1}, .2)
            end)
            task.delay(.6, function() parent12:Destroy() end)
        end)
    end)
end

function WindowMethods:_fitToScreen(availableSize)
    local value115 = self.Gui.AbsoluteSize
    if value115.X == 0 or value115.Y == 0 then return end
    local element21 = self.Root.Size
    local state24 = math.min(1, (value115.X - 24) / math.max(element21.X.Offset, 1), (value115.Y - 24) / math.max(element21.Y.Offset, 1))
    self._fitScale = math.max(state24, .45)
    if self._introDone and self.Open then
        if availableSize then self.Scale.Scale = self._fitScale
        else tween(self.Scale, {Scale = self._fitScale}, .2) end
    end
end

function WindowMethods:_clampToScreen()
    if not self.KeepOnScreen then return end
    local value116 = self.Gui.AbsoluteSize
    local absoluteSize5 = self.Root
    local element22 = absoluteSize5.AbsoluteSize / 2
    local state25 = absoluteSize5.AbsolutePosition + element22 - self.Gui.AbsolutePosition
    local frame14 = Vector2.new(
        math.clamp(state25.X, math.min(element22.X, value116.X / 2), math.max(value116.X - element22.X, value116.X / 2)),
        math.clamp(state25.Y, math.min(element22.Y, value116.Y / 2), math.max(value116.Y - element22.Y, value116.Y / 2))
    )
    if (frame14 - state25).Magnitude > .5 then
        tween(absoluteSize5, {Position = UDim2.fromOffset(frame14.X, frame14.Y)}, .25, Enum.EasingStyle.Quint)
    end
end

function WindowMethods:_createOpenButton(options50)
    options50 = options50 or {}
    options50.Locked = true
    local absoluteSize6 = self.Gui
    local absoluteSize7 = createInstance2("TextButton", {
        AnchorPoint = Vector2.new(.5, 0),
        Position = UDim2.new(.5, 0, 0, 14),
        Size = UDim2.fromOffset(0, 29),
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundColor3 = theme2.Background,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 30,
        Parent = absoluteSize6
    })
    addCorner(absoluteSize7, UDim.new(1, 0))
    addStroke(absoluteSize7, theme2.Stroke)
    addPadding(absoluteSize7, 9, 11)
    local items20 = createInstance2("ImageLabel", {
        AnchorPoint = Vector2.new(0, .5),
        Position = UDim2.new(0, 0, .5, 0),
        Size = UDim2.fromOffset(17, 17),
        BackgroundTransparency = 1,
        ImageColor3 = theme2.Accent,
        ScaleType = Enum.ScaleType.Fit,
        ZIndex = 31,
        Parent = absoluteSize7
    })
    setIconImage(items20, "lucide:code")
    createLabel{Position = UDim2.fromOffset(23, 0), Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Text = options50.Title or "Nexora", TextSize = 11, TextTruncate = Enum.TextTruncate.None, ZIndex = 31, Parent = absoluteSize7}
    self.OpenButton = absoluteSize7
    local state26, handle10 = false, false
    local callback10, entry5 = Vector2.zero, Vector2.zero
    absoluteSize7.InputBegan:Connect(function(value117)
        if isPrimaryInput(value117) then
            state26, handle10 = true, false
            entry5 = getMousePosition()
            callback10 = entry5 - absoluteSize7.AbsolutePosition
        end
    end)
    table.insert(self._connections, UserInputService.InputChanged:Connect(function(value118)
        if not state26 then return end
        if options50.Locked then state26 = false; return end
        if isPointerInput(value118) then
            local value119 = getMousePosition()
            if (value119 - entry5).Magnitude > 4 then handle10 = true end
            if not handle10 then return end
            local element23 = value119 - callback10 - absoluteSize6.AbsolutePosition
            absoluteSize7.AnchorPoint = Vector2.new(0, 0)
            absoluteSize7.Position = UDim2.fromOffset(
                math.clamp(element23.X, 0, math.max(absoluteSize6.AbsoluteSize.X - absoluteSize7.AbsoluteSize.X, 0)),
                math.clamp(element23.Y, 0, math.max(absoluteSize6.AbsoluteSize.Y - absoluteSize7.AbsoluteSize.Y, 0))
            )
        end
    end))
    table.insert(self._connections, UserInputService.InputEnded:Connect(function(value120)
        if state26 and isPrimaryInput(value120) then
            state26 = false
            if not handle10 then self:Toggle() end
        end
    end))
end

function WindowMethods:_enableResize(grip)
    local entry6 = self.MaxSize or Vector2.new(math.huge, math.huge)
    local frame15 = createInstance2("Frame", {
        AnchorPoint = Vector2.new(.5, .5),
        Position = UDim2.new(1, 4, 1, 4),
        Size = UDim2.fromOffset(32, 32),
        BackgroundTransparency = 1,
        Active = true,
        ZIndex = 20,
        Parent = self.Root
    })
    self._grip = frame15
    local group11, data26 = createInstance2("ImageLabel", {
        AnchorPoint = Vector2.new(.5, .5),
        Position = UDim2.new(.5, -16, .5, -16),
        Size = UDim2.fromOffset(96, 96),
        BackgroundTransparency = 1,
        Image = "rbxassetid://120997033468887",
        ImageColor3 = theme2.Accent,
        ImageTransparency = .8,
        ZIndex = 20,
        Parent = frame15
    }), false
    local handle11 = self.Root.Size
    local key12 = Vector2.zero
    local state27
    frame15.InputBegan:Connect(function(value121)
        if isPrimaryInput(value121) then
            data26 = true
            handle11 = self.Root.Size
            key12 = getMousePosition()
            tween(group11, {ImageTransparency = .35}, .1)
        end
    end)
    frame15.MouseEnter:Connect(function()
        if not data26 then tween(group11, {ImageTransparency = .35}, .1) end
    end)
    frame15.MouseLeave:Connect(function()
        if not data26 then tween(group11, {ImageTransparency = .8}, .17) end
    end)
    table.insert(self._connections, UserInputService.InputEnded:Connect(function(value122)
        if data26 and isPrimaryInput(value122) then
            data26 = false
            tween(group11, {ImageTransparency = .8}, .17)
            if state27 then
                self.Root.Size = UDim2.fromOffset(state27.X, state27.Y)
                state27 = nil
            end
            self:_fitToScreen()
            self:_clampToScreen()
        end
    end))
    table.insert(self._frameSteps, function(value123)
        if not data26 then return end
        local item67 = (getMousePosition() - key12) / self.Scale.Scale
        state27 = Vector2.new(
            math.clamp(handle11.X.Offset + item67.X * 2, grip.X, entry6.X),
            math.clamp(handle11.Y.Offset + item67.Y * 2, grip.Y, entry6.Y)
        )
        local element24 = Vector2.new(self.Root.Size.X.Offset, self.Root.Size.Y.Offset)
        local group12 = 1 - math.exp(-value123 * 35)
        local value124 = element24:Lerp(state27, group12)
        value124 = Vector2.new(math.floor(value124.X + .5), math.floor(value124.Y + .5))
        if value124 ~= element24 then self.Root.Size = UDim2.fromOffset(value124.X, value124.Y) end
    end)
end

local function sanitizeConfigName(name6)
    name6 = tostring(name6 or ""):gsub('[%c/\\:%*%?"<>|]', ""):gsub("%.%.+", "."):gsub("^[%s%.]+", ""):gsub("[%s%.]+$", "")
    if name6 == "" then return nil end
    return name6
end

local function getConfigPath2(window6, name7)
    local config4 = sanitizeConfigName(name7)
    if not config4 then return nil, "invalid config name" end
    return window6.ConfigFolder .. "/" .. config4 .. ".json", config4
end

local function hasFileApis()
    local callback11 = "function"
    return type(writefile) == callback11 and type(readfile) == callback11 and type(isfile) == callback11
end

local function ensureFolder(folderPath)
    if type(isfolder) == "function" and type(makefolder) == "function" and not isfolder(folderPath) then
        makefolder(folderPath)
    end
end

local function serializeControl(control4)
    local item68 = control4._type
    local name8 = control4:Get()
    if item68 == "Keybind" then return {Type = item68, Value = name8 and name8.Name or nil}
    elseif item68 == "ColorPicker" then return {Type = item68, Value = {name8.R, name8.G, name8.B}} end
    return {Type = item68, Value = name8}
end

local function applyControlState(control5, state28, silent)
    local data27 = control5._type
    local value125 = state28.Value
    if data27 == "Keybind" then control5:Set(parseKeyCode(value125), silent)
    elseif data27 == "ColorPicker" then
        if type(value125) == "table" then control5:Set(Color3.new(value125[1], value125[2], value125[3]), silent) end
    elseif value125 ~= nil then control5:Set(value125, silent) end
end

function WindowMethods:SaveConfig(name9)
    if not hasFileApis() then return false, "file API unavailable" end
    local config5, config6 = getConfigPath2(self, name9 or self.ConfigName)
    if not config5 then return false, config6 end
    local items21 = {}
    for index56, item69 in pairs(self.Flags) do
        if item69._type and type(item69.Get) == "function" then items21[index56] = serializeControl(item69) end
    end
    local success17, success18 = pcall(function()
        ensureFolder(self.ConfigFolder)
        writefile(config5, HttpService:JSONEncode(items21))
    end)
    if success17 then self.ConfigName = config6 end
    return success17, success18
end

function WindowMethods:LoadConfig(name10, silent2)
    if not hasFileApis() then return false, "file API unavailable" end
    local config7, config8 = getConfigPath2(self, name10 or self.ConfigName)
    if not config7 then return false, config8 end
    name10 = config8
    if not isfile(config7) then return false, "no config named " .. name10 end
    local success19, success20 = pcall(function() return HttpService:JSONDecode(readfile(config7)) end)
    if not success19 or type(success20) ~= "table" then return false, "config is not valid JSON" end
    local config9 = self._autoSaveEnabled
    self._autoSaveEnabled = false
    for index57, item70 in pairs(success20) do
        local config10 = self.Flags[index57]
        if config10 and type(config10.Set) == "function" and type(item70) == "table" and item70.Type == config10._type then
            local success21, success22 = pcall(applyControlState, config10, item70, silent2 == true)
            if not success21 then warn("[Nexora] could not load flag " .. tostring(index57) .. ": " .. tostring(success22)) end
        end
    end
    self._autoSaveEnabled = config9
    self._autoSaveReady = true
    self.ConfigName = name10
    return true
end

function WindowMethods:DeleteConfig(name11)
    if not hasFileApis() or type(delfile) ~= "function" then return false, "file API unavailable" end
    local config11, config12 = getConfigPath2(self, name11)
    if not config11 then return false, config12 end
    if not isfile(config11) then return false, "no config named " .. config12 end
    local success23, success24 = pcall(delfile, config11)
    return success23, success24
end

function WindowMethods:ListConfigs()
    local config13 = {}
    if type(listfiles) ~= "function" or type(isfolder) ~= "function" or not isfolder(self.ConfigFolder) then
        return config13
    end
    for index58, item71 in ipairs(listfiles(self.ConfigFolder)) do
        local config14 = item71:match"([^/\\]+)%.json$"
        if config14 then table.insert(config13, config14) end
    end
    table.sort(config13)
    return config13
end

function WindowMethods:SetAutoSave(enabled3) self._autoSaveEnabled = enabled3 == true end

function WindowMethods:_autoSave()
    if not self._autoSaveEnabled or self._destroyed or not self._autoSaveReady then return end
    if self._autoSavePending then return end
    self._autoSavePending = true
    task.delay(.5, function()
        self._autoSavePending = false
        if not self._destroyed then self:SaveConfig(self.ConfigName) end
    end)
end

local function createEmptyState(parent13, icon5, message)
    local item72 = createInstance2("Frame", {AnchorPoint = Vector2.new(.5, .5), Position = UDim2.new(.5, 0, .5, -10), Size = UDim2.fromOffset(200, 70), BackgroundTransparency = 1, Parent = parent13})
    local data28 = createInstance2("ImageLabel", {
        AnchorPoint = Vector2.new(.5, 0),
        Position = UDim2.new(.5, 0, 0, 0),
        Size = UDim2.fromOffset(26, 26),
        BackgroundTransparency = 1,
        ImageColor3 = theme2.Muted,
        ImageTransparency = .15,
        ScaleType = Enum.ScaleType.Fit,
        Parent = item72
    })
    setIconImage(data28, icon5)
    local index59 = createLabel{Position = UDim2.fromOffset(0, 36), Size = UDim2.new(1, 0, 0, 16), Text = message, TextSize = 13, FontFace = fonts.Regular, TextColor3 = theme2.Muted, TextXAlignment = Enum.TextXAlignment.Center, Parent = item72}
    return item72, index59, data28
end

local function createStatCard(parent14, order2, icon6, label2)
    local item73 = createInstance2("Frame", {
        Size = UDim2.new(.5, -4, 0, 62),
        BackgroundColor3 = theme2.Surface2,
        BorderSizePixel = 0,
        LayoutOrder = order2,
        Parent = parent14
    })
    addCorner(item73)
    addStroke(item73)
    item73:SetAttribute("NoDrag", true)
    if icon6 then createIcon(item73, icon6, theme2.Muted, UDim2.new(0, 14, 0, 21)) end
    createLabel{Position = UDim2.fromOffset(icon6 and 36 or 14, 12), Size = UDim2.new(1, -(icon6 and 50 or 28), 0, 16), Text = label2, TextSize = 12, TextColor3 = theme2.Muted, Parent = item73}
    return createLabel{Position = UDim2.fromOffset(14, 34), Size = UDim2.new(1, -28, 0, 18), Text = "…", TextSize = 15, Parent = item73}
end

local TransparencyCache = setmetatable({}, {__mode = "k"})

local function fadeDescendants(root)
    local items22 = {}
    local function helperFunction24(value126, options51)
        local item74 = TransparencyCache[value126]
        if item74 == nil then
            item74 = value126[options51]
            TransparencyCache[value126] = item74
        end
        table.insert(items22, {value126, options51, item74})
    end
    local function helperFunction25(value127)
        for index60, item75 in ipairs(value127:GetChildren()) do
            if item75:IsA"TextLabel" or item75:IsA"TextButton" or item75:IsA"TextBox" then
                helperFunction24(item75, "TextTransparency")
            elseif item75:IsA"ImageLabel" or item75:IsA"ImageButton" then
                helperFunction24(item75, "ImageTransparency")
            elseif item75:IsA"UIStroke" then
                helperFunction24(item75, "Transparency")
            elseif item75:IsA"Frame" then
                helperFunction24(item75, "BackgroundTransparency")
            end
            helperFunction25(item75)
        end
    end
    if root:IsA"Frame" then helperFunction24(root, "BackgroundTransparency") end
    helperFunction25(root)
    for index61, item76 in ipairs(items22) do
        item76[1][item76[2]] = 1
        tween(item76[1], {[item76[2]] = item76[3]}, .28)
    end
end

local function animateIn(frame16, offset2)
    offset2 = offset2 or 0
    frame16.GroupTransparency = 1
    frame16.Position = UDim2.fromOffset(0, offset2 + 14)
    frame16.Visible = true
    tween(frame16, {GroupTransparency = 0, Position = UDim2.fromOffset(0, offset2)}, .32, Enum.EasingStyle.Quint)
end

function WindowMethods:_buildHome(value128)
    local state29, name12, position11, window7 = "Frame", "UIListLayout", "NoDrag", "Executor"
    local list = self:Tab{Name = value128.Name or "Home", Desc = value128.Desc, Icon = value128.Icon or "house"}
    local value129 = list.List
    local xPosition6 = value128.Pages or value128.Tabs
    local items23 = {}
    local state30
    if type(xPosition6) == "table" and #xPosition6 > 0 then
        state30 = createInstance2(state29, {Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, LayoutOrder = 1, Parent = value129})
        createInstance2(name12, {FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6), Parent = state30})
    end
    local yPosition7 = value128.Greeting
    if yPosition7 == nil then
        local value130 = tonumber(os.date"%H") or 12
        local item77 = value130 < 12 and "morning" or (value130 < 18 and "afternoon" or "evening")
        yPosition7 = "Good " .. item77 .. "."
    end
    local backgroundAsset
    local backgroundConfigUrl = "https://raw.githubusercontent.com/kielsvu/utilities/refs/heads/main/Config/GameBackgrounds.lua"
    local backgroundConfig = {}

    local configOk, configResult = pcall(function()
        local source = game:HttpGet(backgroundConfigUrl)
        local chunk, compileError = loadstring(source)
        assert(type(chunk) == "function", compileError or "background config could not be compiled")
        return chunk()
    end)

    if configOk and type(configResult) == "table" then
        backgroundConfig = configResult
    elseif not configOk then
        warn("[Nexora] background config load failed: " .. tostring(configResult))
    end

    local placeId = game.PlaceId
    local gameId = game.GameId
    local gameBackgrounds = type(backgroundConfig.Games) == "table" and backgroundConfig.Games or {}
    local backgroundUrl = gameBackgrounds[placeId]
        or gameBackgrounds[gameId]
        or backgroundConfig.Default
        or value128.BackgroundUrl
        or "https://raw.githubusercontent.com/kielsvu/utilities/refs/heads/main/assets/Baseplate.png"

    local backgroundPath = "NexoraHub/Assets/GameBackground_" .. tostring(placeId) .. ".png"
    local canUseFiles = type(writefile) == "function"
        and type(isfile) == "function"
        and type(getcustomasset) == "function"

    if canUseFiles then
        local folderOk = pcall(function()
            if type(isfolder) == "function" and type(makefolder) == "function" then
                if not isfolder("NexoraHub") then makefolder("NexoraHub") end
                if not isfolder("NexoraHub/Assets") then makefolder("NexoraHub/Assets") end
            elseif type(makefolder) == "function" then
                pcall(makefolder, "NexoraHub")
                pcall(makefolder, "NexoraHub/Assets")
            end
        end)

        if folderOk then
            local checked, cached = pcall(isfile, backgroundPath)
            if not checked then
                warn("[Nexora] could not check game background cache: " .. tostring(cached))
            end

            if not (checked and cached) and type(backgroundUrl) == "string" and backgroundUrl ~= "" then
                local downloaded, downloadError = pcall(function()
                    local imageData = game:HttpGet(backgroundUrl)
                    assert(type(imageData) == "string" and #imageData > 0, "empty background response")
                    writefile(backgroundPath, imageData)
                end)
                if downloaded then
                    cached = true
                else
                    warn("[Nexora] background download failed: " .. tostring(downloadError))
                end
            end

            if cached == true then
                local assetOk, asset = pcall(getcustomasset, backgroundPath)
                if assetOk then
                    backgroundAsset = asset
                else
                    warn("[Nexora] could not load cached game background: " .. tostring(asset))
                end
            end
        end
    else
        warn("[Nexora] game background cache needs writefile, isfile and getcustomasset")
    end

    if not backgroundAsset and (type(backgroundUrl) ~= "string" or backgroundUrl == "") then
        warn("[Nexora] add a game image to Config/GameBackgrounds.lua or set Home.BackgroundUrl")
    end

    local backgroundTransparency = tonumber(value128.BackgroundTransparency)
    if backgroundTransparency == nil then backgroundTransparency = 0.08 end
    backgroundTransparency = math.clamp(backgroundTransparency, 0, 1)

    local overlayTransparency = tonumber(value128.OverlayTransparency)
    if overlayTransparency == nil then overlayTransparency = 0.76 end
    overlayTransparency = math.clamp(overlayTransparency, 0, 1)

    local handle12 = createInstance2(state29, {
        Size = UDim2.new(1, 0, 0, 112),
        BackgroundColor3 = theme2.Surface2,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        LayoutOrder = 2,
        Parent = value129
    })
    handle12:SetAttribute(position11, true)
    addCorner(handle12, UDim.new(0, 12))
    addStroke(handle12)

    if backgroundAsset then
        local backgroundImage = createInstance2("ImageLabel", {
            Name = "GameBackground",
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            Image = backgroundAsset,
            ScaleType = Enum.ScaleType.Crop,
            ImageTransparency = backgroundTransparency,
            ZIndex = 1,
            Parent = handle12
        })
        addCorner(backgroundImage, UDim.new(0, 12))
    end

    createInstance2(state29, {
        Name = "BackgroundShade",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.fromRGB(8, 11, 16),
        BackgroundTransparency = backgroundAsset and overlayTransparency or 0,
        BorderSizePixel = 0,
        ZIndex = 2,
        Parent = handle12
    })

    local image3 = createInstance2("ImageLabel", {
        Position = UDim2.fromOffset(18, 27),
        Size = UDim2.fromOffset(58, 58),
        BackgroundColor3 = theme2.Surface,
        BorderSizePixel = 0,
        Image = "",
        ScaleType = Enum.ScaleType.Crop,
        ZIndex = 3,
        Parent = handle12
    })
    addCorner(image3, UDim.new(1, 0))
    addStroke(image3)
    task.spawn(function()
        local success25, success26 = pcall(function()
            return Players:GetUserThumbnailAsync(LocalPlayer.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
        end)
        if success25 and success26 then image3.Image = success26 end
    end)

    createInstance2(state29, {
        Name = "OnlineIndicator",
        AnchorPoint = Vector2.new(1, 1),
        Position = UDim2.fromOffset(80, 82),
        Size = UDim2.fromOffset(15, 15),
        BackgroundColor3 = Color3.fromRGB(67, 218, 112),
        BorderSizePixel = 0,
        ZIndex = 5,
        Parent = handle12
    })
    local online = handle12:FindFirstChild("OnlineIndicator")
    if online then
        addCorner(online, UDim.new(1, 0))
        addStroke(online)
    end

    createLabel{
        Position = UDim2.fromOffset(92, 34),
        Size = UDim2.new(1, -145, 0, 16),
        Text = yPosition7,
        TextSize = 13,
        FontFace = fonts.Regular,
        TextColor3 = Color3.fromRGB(218, 224, 232),
        ZIndex = 4,
        Parent = handle12
    }

    local username = LocalPlayer.Name

    local usernameLabel = createLabel{
        Position = UDim2.fromOffset(92, 50),
        Size = UDim2.new(1, -110, 0, 30),
        Text = username,
        TextSize = 20,
        Font = Enum.Font.FredokaOne,
        TextColor3 = Color3.fromRGB(255, 255, 255),
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 4,
        Parent = handle12
    }

    local gameNameLabel = createLabel{
        AnchorPoint = Vector2.new(1, 1),
        Position = UDim2.new(1, -18, 1, -12),
        Size = UDim2.new(0, 220, 0, 16),
        Text = "Loading game...",
        TextSize = 11,
        Font = Enum.Font.Arimo,
        TextColor3 = Color3.fromRGB(218, 224, 232),
        TextTruncate = Enum.TextTruncate.AtEnd,
        TextXAlignment = Enum.TextXAlignment.Right,
        ZIndex = 4,
        Parent = handle12
    }

    task.spawn(function()
        local gameName = getGameName()
        if gameNameLabel and gameNameLabel.Parent then
            gameNameLabel.Text = gameName
        end
    end)

    local text5 = createInstance2(state29, {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 3, Parent = value129})
    createInstance2(name12, {SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8), Parent = text5})
    local performanceRow = createInstance2(state29, {
        Size = UDim2.new(1, 0, 0, 76),
        BackgroundTransparency = 1,
        LayoutOrder = 2,
        Parent = text5
    })
    local count3 = createInstance2(state29, {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 3, Parent = text5})
    createInstance2("UIGridLayout", {CellSize = UDim2.new(.5, -4, 0, 62), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = count3})
    local name13 = type(value128.Stats) == "table" and value128.Stats or {}
    local items24 = {FPS = true, Ping = true}
    for index62, item78 in ipairs(name13) do
        if type(item78) == "string" then items24[item78] = true end
    end
    local enabled4 = 0

    local function createPerformancePanel(parent, label, iconName, suffix, order)
        local panel = createInstance2("Frame", {
            Size = UDim2.new(.5, 0, 1, 0),
            Position = UDim2.new(order == 1 and 0 or .5, 0, 0, 0),
            BackgroundTransparency = 1,
            LayoutOrder = order,
            Parent = parent
        })

        createIcon(panel, iconName, theme2.Muted, UDim2.new(0, 12, 0, 12))
        createLabel{
            Position = UDim2.fromOffset(32, 7),
            Size = UDim2.new(0, 70, 0, 16),
            Text = label,
            TextSize = 12,
            TextColor3 = theme2.Muted,
            Parent = panel
        }

        local valueLabel = createLabel{
            Position = UDim2.fromOffset(12, 31),
            Size = UDim2.new(0, 58, 0, 24),
            Text = "…",
            TextSize = 19,
            FontFace = fonts.Bold,
            Parent = panel
        }

        local graph = createInstance2("Frame", {
            Position = UDim2.new(0, 76, 0, 25),
            Size = UDim2.new(1, -88, 0, 34),
            BackgroundTransparency = 1,
            ClipsDescendants = true,
            Parent = panel
        })

        createInstance2("Frame", {
            AnchorPoint = Vector2.new(0, 1),
            Position = UDim2.new(0, 0, 1, 0),
            Size = UDim2.new(1, 0, 0, 1),
            BackgroundColor3 = theme2.Stroke,
            BorderSizePixel = 0,
            Parent = graph
        })

        local barsHolder = createInstance2("Frame", {
            Size = UDim2.new(1, 0, 1, -1),
            BackgroundTransparency = 1,
            Parent = graph
        })

        createInstance2("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            VerticalAlignment = Enum.VerticalAlignment.Bottom,
            SortOrder = Enum.SortOrder.LayoutOrder,
            Padding = UDim.new(0, 1),
            Parent = barsHolder
        })

        local bars, samples = {}, {}
        local sampleCount = 32

        for index = 1, sampleCount do
            bars[index] = createInstance2("Frame", {
                Size = UDim2.new(1 / sampleCount, -1, 0, 0),
                BackgroundColor3 = theme2.Accent,
                BackgroundTransparency = .25,
                BorderSizePixel = 0,
                LayoutOrder = index,
                Parent = barsHolder
            })
        end

        local graphObject = {}

        function graphObject:Set(rawValue)
            local value = math.max(0, math.floor(tonumber(rawValue) or 0))
            valueLabel.Text = tostring(value) .. " " .. suffix

            table.insert(samples, value)
            if #samples > sampleCount then
                table.remove(samples, 1)
            end

            local scale = 1
            for index63, sample in ipairs(samples) do
                scale = math.max(scale, sample)
            end

            local emptyBars = sampleCount - #samples
            for index, bar in ipairs(bars) do
                local sample = samples[index - emptyBars]
                if sample ~= nil then
                    local height = math.max(sample / scale, .08)
                    tween(bar, {
                        Size = UDim2.new(1 / sampleCount, -1, height, 0),
                        BackgroundColor3 = theme2.Accent,
                        BackgroundTransparency = index == sampleCount and 0 or .28
                    }, .2, Enum.EasingStyle.Quint)
                else
                    tween(bar, {
                        Size = UDim2.new(1 / sampleCount, -1, 0, 0),
                        BackgroundTransparency = 1
                    }, .12)
                end
            end
        end

        return graphObject
    end

    local performanceCard = createInstance2("Frame", {
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundColor3 = theme2.Surface2,
        BorderSizePixel = 0,
        Parent = performanceRow
    })
    addCorner(performanceCard)
    addStroke(performanceCard)
    performanceCard:SetAttribute("NoDrag", true)

    local performanceDivider = createInstance2("Frame", {
        AnchorPoint = Vector2.new(.5, .5),
        Position = UDim2.new(.5, 0, .5, 0),
        Size = UDim2.new(0, 1, 0, 42),
        BackgroundColor3 = theme2.Stroke,
        BorderSizePixel = 0,
        Parent = performanceCard
    })

    local function helperFunction26(value131, options52, callback12)
        if not items24[value131] then return nil end
        enabled4 += 1
        return createStatCard(count3, enabled4, options52, callback12)
    end

    local value132 = items24.FPS and createPerformancePanel(performanceCard, "FPS", "activity", "fps", 1) or nil
    local group13 = items24.Ping and createPerformancePanel(performanceCard, "Ping", "wifi", "ms", 2) or nil
    if not value132 and not group13 then
        performanceRow.Visible = false
        performanceRow.Size = UDim2.new(1, 0, 0, 0)
    elseif not value132 then
        performanceDivider.Visible = false
    elseif not group13 then
        performanceDivider.Visible = false
    end
    local textLabel14 = helperFunction26(window7, "terminal", window7)
    local textLabel15 = helperFunction26("Game", "gamepad-2", "Game")
    local textLabel16 = helperFunction26("Region", "globe", "Server region")
    local textLabel17 = helperFunction26("Time", "clock", "Time of day")
    local textLabel18 = helperFunction26("Players", "users", "Players")
    local textLabel19 = helperFunction26("Uptime", "timer", "Session")
    if textLabel14 then textLabel14.Text = getExecutorName() end
    if textLabel15 then
        textLabel15.Text = "Loading"
        task.spawn(function() textLabel15.Text = getGameName() end)
    end
    if textLabel16 then
        textLabel16.Text = "Loading"
        getLocationLabel(function(value133) textLabel16.Text = value133 end)
    end
    local visible4 = 0
    local object5 = os.clock()
    self:_listen("Render", function() visible4 += 1 end)
    task.spawn(function()
        while not self._destroyed and list.List.Parent and list._page.Parent do
            if not self.Open or self.CurrentTab ~= list then
                visible4 = 0
                task.wait(1)
                continue
            end
            if value132 then value132:Set(visible4) end
            visible4 = 0
            if group13 then
                local success27, success28 = pcall(function() return math.floor(LocalPlayer:GetNetworkPing() * 1e3) end)
                group13:Set(success27 and success28 or 0)
            end
            if textLabel17 then textLabel17.Text = os.date(value128.TimeFormat or "%H:%M") end
            if textLabel18 then textLabel18.Text = #Players:GetPlayers() .. " / " .. Players.MaxPlayers end
            if textLabel19 then
                local value134 = math.floor(os.clock() - object5)
                textLabel19.Text = string.format("%d:%02d", math.floor(value134 / 60), value134 % 60)
            end
            task.wait(1)
        end
    end)

    local function createHomePanel(title, content, layoutOrder)
        local panel = createInstance2(state29, {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundColor3 = theme2.Surface2,
            BorderSizePixel = 0,
            LayoutOrder = layoutOrder,
            Parent = text5
        })
        panel:SetAttribute(position11, true)
        addCorner(panel)
        addStroke(panel)
        addPadding(panel, 14, 14, 12, 12)
        createInstance2(name12, {
            SortOrder = Enum.SortOrder.LayoutOrder,
            Padding = UDim.new(0, 6),
            Parent = panel
        })
        createLabel{
            Size = UDim2.new(1, 0, 0, 18),
            Text = title,
            TextSize = 14,
            LayoutOrder = 1,
            Parent = panel
        }
        local contentLabel = createLabel{
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            Text = content or "",
            TextSize = 13,
            FontFace = fonts.Regular,
            TextColor3 = theme2.Muted,
            TextWrapped = true,
            TextTruncate = Enum.TextTruncate.None,
            TextYAlignment = Enum.TextYAlignment.Top,
            LayoutOrder = 2,
            Parent = panel
        }
        return panel, contentLabel
    end

    local scriptUserNames = {}
    for index, user in ipairs(HomeScriptUsers) do
        local username = type(user) == "table" and (user.Username or user.Name) or user
        if type(username) == "string" and username ~= "" then
            table.insert(scriptUserNames, username)
        end
    end

    local scriptUsersPanel = createHomePanel(
        "Script Users",
        tostring(#scriptUserNames) .. (#scriptUserNames == 1 and " user listed" or " users listed"),
        4
    )
    local usersButton = createInstance2("TextButton", {
        Size = UDim2.new(1, 0, 0, 32),
        BackgroundColor3 = theme2.Surface3,
        BorderSizePixel = 0,
        Text = "Show Users",
        TextColor3 = theme2.Text,
        TextSize = 13,
        FontFace = fonts.Medium,
        AutoButtonColor = false,
        LayoutOrder = 3,
        Parent = scriptUsersPanel
    })
    usersButton:SetAttribute(position11, true)
    addCorner(usersButton, UDim.new(0, 6))
    local usersButtonStroke = addStroke(usersButton, theme2.Stroke)
    connectHoverStroke(usersButton, usersButtonStroke)

    local usersList = createInstance2(state29, {
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = theme2.Surface,
        BorderSizePixel = 0,
        Visible = false,
        LayoutOrder = 4,
        Parent = scriptUsersPanel
    })
    addCorner(usersList, UDim.new(0, 6))
    addPadding(usersList, 10, 10, 8, 8)
    local usersListLabel = createLabel{
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Text = #scriptUserNames > 0 and table.concat(scriptUserNames, "\n") or "No users have been added yet.",
        TextSize = 13,
        FontFace = fonts.Regular,
        TextColor3 = theme2.Muted,
        TextWrapped = true,
        TextTruncate = Enum.TextTruncate.None,
        TextYAlignment = Enum.TextYAlignment.Top,
        Parent = usersList
    }
    usersButton.MouseButton1Click:Connect(function()
        usersList.Visible = not usersList.Visible
        usersButton.Text = usersList.Visible and "Hide Users" or "Show Users"
    end)

    createHomePanel(
        "About",
        "Thank you for choosing Nexora. We appreciate your support and hope you enjoy using the hub. Built with care by ykiel & day.\n\n"
            .. "We put time and effort into making scripts for the community and we hope you enjoy using them. If you want to support our project, consider joining our server. It helps us keep going and gives us more motivation to make new scripts and improve the ones we already have.\n\n"
            .. "We really appreciate everyone who supports us. Thank you for being part of Nexora!\n\n"
            .. "- Nexora Team",
        5
    )

    createLabel{
        Size = UDim2.new(1, 0, 0, 22),
        Text = "Community",
        TextSize = 14,
        FontFace = fonts.Bold,
        TextColor3 = theme2.Text,
        LayoutOrder = 6,
        Parent = text5
    }

    local discordButton = createInstance2("TextButton", {
        Size = UDim2.new(1, 0, 0, 38),
        BackgroundColor3 = theme2.Accent,
        BorderSizePixel = 0,
        Text = "Join Discord",
        TextColor3 = theme2.AccentDark,
        TextSize = 13,
        FontFace = fonts.Medium,
        AutoButtonColor = false,
        LayoutOrder = 7,
        Parent = text5
    })
    discordButton:SetAttribute(position11, true)
    addCorner(discordButton)
    local discordButtonStroke = addStroke(discordButton, theme2.Accent)
    connectHoverStroke(discordButton, discordButtonStroke)
    discordButton.MouseButton1Click:Connect(function()
        local invite = "discord.gg/" .. Discord
        local opened = pcall(function()
            GuiService:OpenBrowserWindow("https://" .. invite)
        end)

        local copied = false
        if type(setclipboard) == "function" then
            copied = pcall(setclipboard, invite)
        elseif type(toclipboard) == "function" then
            copied = pcall(toclipboard, invite)
        end

        self:Notify{
            Title = "Discord",
            Content = opened and copied and "invite opened + copied"
                or (copied and "invite copied" or (opened and "invite opened" or "could not open or copy invite")),
            Type = (opened or copied) and "Success" or "Error",
            Duration = 3
        }
    end)

    table.insert(items23, {Title = value128.SectionName or "Details", Icon = value128.TabIcon or "layout-grid", Frame = text5})
    if state30 then
        for index64, item79 in ipairs(xPosition6) do
            local data29 = createInstance2(state29, {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Visible = false, LayoutOrder = 3, Parent = value129})
            createInstance2(name12, {SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8), Parent = data29})
            if type(item79.Content) == "string" then
                local handle13 = createInstance2(state29, {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = theme2.Surface2, BorderSizePixel = 0, LayoutOrder = 1, Parent = data29})
                handle13:SetAttribute(position11, true)
                addCorner(handle13)
                addStroke(handle13)
                addPadding(handle13, 14, 14, 12, 14)
                createLabel{Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = item79.Content, TextSize = 13, FontFace = fonts.Regular, TextColor3 = theme2.Muted, TextWrapped = true, TextTruncate = Enum.TextTruncate.None, TextYAlignment = Enum.TextYAlignment.Top, Parent = handle13}
            end
            if type(item79.Entries) == "table" then
                for index65, item80 in ipairs(item79.Entries) do
                    local handle14 = createInstance2(state29, {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = theme2.Surface2, BorderSizePixel = 0, LayoutOrder = index65, Parent = data29})
                    handle14:SetAttribute(position11, true)
                    addCorner(handle14)
                    addStroke(handle14)
                    addPadding(handle14, 14, 14, 12, 14)
                    createInstance2(name12, {SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4), Parent = handle14})
                    local callback13 = createInstance2(state29, {Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, LayoutOrder = 1, Parent = handle14})
                    createLabel{Size = UDim2.new(1, -70, 1, 0), Text = item80.Title or item80.Version or "Update", TextSize = 14, Parent = callback13}
                    if item80.Date or item80.Tag then
                        local data30 = createInstance2(state29, {AnchorPoint = Vector2.new(1, .5), Position = UDim2.new(1, 0, .5, 0), Size = UDim2.fromOffset(0, 20), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = theme2.Surface, BorderSizePixel = 0, Parent = callback13})
                        addCorner(data30, UDim.new(0, 5))
                        addStroke(data30)
                        addPadding(data30, 8, 8)
                        createLabel{Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Text = item80.Tag or item80.Date, TextSize = 11, TextColor3 = theme2.Muted, TextTruncate = Enum.TextTruncate.None, Parent = data30}
                    end
                    local key13 = item80.Content or item80.Body
                    if type(item80.Changes) == "table" then key13 = "• " .. table.concat(item80.Changes, "\n• ") end
                    if key13 then
                        createLabel{Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = key13, TextSize = 13, FontFace = fonts.Regular, TextColor3 = theme2.Muted, TextWrapped = true, TextTruncate = Enum.TextTruncate.None, TextYAlignment = Enum.TextYAlignment.Top, LayoutOrder = 2, Parent = handle14}
                    end
                end
            end
            if type(item79.Build) == "function" then
                runCallback(item79.Build, data29)
                for index66, item81 in ipairs(data29:GetChildren()) do
                    if item81:IsA"GuiObject" then item81:SetAttribute(position11, true) end
                end
            end
            table.insert(items23, {Title = item79.Name or item79.Title or "Page", Icon = item79.Icon, Frame = data29})
        end
    end
    local items25 = {}
    local function helperFunction27(value135, options53)
        local frame17 = self._homeIndex ~= value135
        self._homeIndex = value135
        handle12.Visible = value135 == 1
        if value135 == 1 and frame17 and not options53 then fadeDescendants(handle12) end
        for index67, item82 in ipairs(items23) do
            local group14 = index67 == value135
            local visibility9 = item82.Frame
            visibility9.Visible = group14
            if group14 and frame17 and not options53 then
                for index68, item83 in ipairs(visibility9:GetChildren()) do
                    if item83:IsA"GuiObject" then fadeDescendants(item83) end
                end
            end
            local handle15 = items25[index67]
            if handle15 then
                tween(handle15.Frame, {BackgroundTransparency = group14 and 0 or 1}, .15)
                tween(handle15.Stroke, {Transparency = group14 and 0 or 1}, .15)
                tween(handle15.Label, {TextColor3 = group14 and theme2.Text or theme2.Muted}, .15)
                if handle15.Icon then tween(handle15.Icon, {ImageColor3 = group14 and theme2.Accent or theme2.Muted}, .15) end
            end
        end
    end
    for index69, item84 in ipairs(items23) do
        local state31 = createInstance2("TextButton", {
            Size = UDim2.fromOffset(0, 32),
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundColor3 = theme2.Surface2,
            BackgroundTransparency = 1,
            Text = "",
            AutoButtonColor = false,
            LayoutOrder = index69,
            Parent = state30
        })
        addCorner(state31, UDim.new(0, 7))
        local items26 = addStroke(state31, theme2.Stroke, 1)
        addPadding(state31, 12, 12)
        local entry7
        if item84.Icon then
            entry7 = createInstance2("ImageLabel", {
                AnchorPoint = Vector2.new(0, .5),
                Position = UDim2.new(0, 0, .5, 0),
                Size = UDim2.fromOffset(14, 14),
                BackgroundTransparency = 1,
                ImageColor3 = theme2.Muted,
                ScaleType = Enum.ScaleType.Fit,
                Parent = state31
            })
            setIconImage(entry7, item84.Icon)
        end
        local name14 = createLabel{Position = UDim2.fromOffset(entry7 and 20 or 0, 0), Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Text = item84.Title, TextSize = 13, TextColor3 = theme2.Muted, TextTruncate = Enum.TextTruncate.None, Parent = state31}
        items25[index69] = {Frame = state31, Stroke = items26, Label = name14, Icon = entry7}
        state31.MouseEnter:Connect(function()
            if self._homeIndex ~= index69 then
                tween(state31, {BackgroundTransparency = .4}, .12)
                tween(items26, {Transparency = .5}, .12)
            end
        end)
        state31.MouseLeave:Connect(function()
            if self._homeIndex ~= index69 then
                tween(state31, {BackgroundTransparency = 1}, .2)
                tween(items26, {Transparency = 1}, .2)
            end
        end)
        state31.MouseButton1Click:Connect(function() helperFunction27(index69) end)
    end
    helperFunction27(1)
    list._order = 10
    self.Home = list
    return list
end

function WindowMethods:Tab(options54, tabOptions)
    options54 = normalizeOptions(options54, {Title = "Name", Description = "Desc"})
    if tabOptions ~= nil and options54.Icon == nil then options54.Icon = tabOptions end
    local name15 = setmetatable({Name = options54.Name or "Tab", Window = self, _order = 0}, TabMethods)
    local handle16 = createInstance2("TextButton", {
        Size = UDim2.new(1, 0, 0, 38),
        BackgroundColor3 = theme2.Surface2,
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
        LayoutOrder = #self.Tabs + 1,
        Parent = self.TabList
    })
    addCorner(handle16)
    local result7 = addStroke(handle16, theme2.Stroke, 1)
    name15._button = handle16
    local state32 = options54.Icon ~= nil
    if state32 then
        local item85 = createInstance2("ImageLabel", {
            AnchorPoint = Vector2.new(0, .5),
            Position = UDim2.new(0, 12, .5, 0),
            Size = UDim2.fromOffset(16, 16),
            BackgroundTransparency = 1,
            ImageColor3 = theme2.Muted,
            ScaleType = Enum.ScaleType.Fit,
            Parent = handle16
        })
        setIconImage(item85, options54.Icon)
        name15._icon = item85
    end
    name15._label = createLabel{Position = UDim2.fromOffset(state32 and 36 or 14, 0), Size = UDim2.new(1, -(state32 and 44 or 22), 1, 0), Text = name15.Name, TextColor3 = theme2.Muted, Parent = handle16}
    local position12 = createInstance2("Frame", {Name = name15.Name, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, Parent = self.Content})
    name15._page = position12
    createLabel{Position = UDim2.fromOffset(24, 20), Size = UDim2.new(1, -72, 0, 24), Text = name15.Name, TextSize = 22, Parent = position12}
    if options54.Desc then
        createLabel{Position = UDim2.fromOffset(24, 44), Size = UDim2.new(1, -72, 0, 16), Text = options54.Desc, TextSize = 13, FontFace = fonts.Regular, TextColor3 = theme2.Muted, Parent = position12}
    end
    local window8 = options54.Desc and 70 or 58
    local callback14 = createInstance2("ScrollingFrame", {
        Position = UDim2.fromOffset(0, window8),
        Size = UDim2.new(1, 0, 1, -window8),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 2,
        ScrollBarImageColor3 = theme2.Accent,
        ScrollBarImageTransparency = .5,
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.new(),
        Parent = position12
    })
    addPadding(callback14, 24, 24, 2, 24)
    if isTouch then callback14:SetAttribute("NoDrag", true) end
    createInstance2("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8), Parent = callback14})
    name15.List = callback14
    local visibility10, value136 = createEmptyState(position12, options54.Icon or "layout-grid", options54.EmptyText or "Nothing here yet"), 0
    callback14.ChildAdded:Connect(function(value137)
        if value137:IsA"GuiObject" then
            value136 += 1
            visibility10.Visible = false
        end
    end)
    callback14.ChildRemoved:Connect(function(value138)
        if value138:IsA"GuiObject" then
            value136 = math.max(value136 - 1, 0)
            visibility10.Visible = value136 <= 0
        end
    end)
    visibility10.Visible = true
    handle16.MouseEnter:Connect(function()
        if self.CurrentTab ~= name15 then
            tween(handle16, {BackgroundTransparency = .4}, .12)
            tween(result7, {Transparency = .5}, .12)
        end
    end)
    handle16.MouseLeave:Connect(function()
        if self.CurrentTab ~= name15 then
            tween(handle16, {BackgroundTransparency = 1}, .2)
            tween(result7, {Transparency = 1}, .2)
        end
    end)
    handle16.MouseButton1Click:Connect(function() self:SelectTab(name15) end)
    name15._stroke = result7
    if not self._introDone then handle16.Visible = false end
    table.insert(self.Tabs, name15)
    if #self.Tabs == 1 then
        task.defer(function()
            if not self.CurrentTab then self:SelectTab(name15) end
        end)
    end
    return name15
end

WindowMethods.CreateTab = WindowMethods.Tab

function WindowMethods:Dialog(options55)
    local state33, text6 = "TextButton", "TextTransparency"
    options55 = normalizeOptions(options55, {Text = "Content", Message = "Content"})
    if self._dialog then self._dialog.Close() end
    local data31 = 18
    local value139 = createInstance2(state33, {
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.new(0, 0, 0),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 40,
        Parent = self.Body
    })
    local size6 = createInstance2(state33, {
        AnchorPoint = Vector2.new(.5, .5),
        Position = UDim2.new(.5, 0, .5, 10),
        Size = UDim2.fromOffset(300, 120),
        BackgroundColor3 = theme2.Background,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 41,
        Parent = value139
    })
    addCorner(size6, UDim.new(0, 10))
    local visible5 = addStroke(size6, theme2.Stroke, 1)
    local window9 = createInstance2("UIScale", {Scale = .94, Parent = size6})
    local items27, items28 = {}, 0
    if options55.Icon then
        local element25, item86 = createIcon(size6, options55.Icon, theme2.Accent, UDim2.new(0, data31, 0, data31 + 9))
        item86.ImageTransparency = 1
        element25.ZIndex = 42
        item86.ZIndex = 42
        table.insert(items27, {item86, "ImageTransparency", 0})
        items28 = 24
    end
    local yPosition8 = createLabel{Position = UDim2.fromOffset(data31 + items28, data31), Size = UDim2.new(1, -(data31 * 2 + items28), 0, 18), Text = options55.Title or "Are you sure?", TextSize = 15, TextTransparency = 1, ZIndex = 42, Parent = size6}
    table.insert(items27, {yPosition8, text6, 0})
    local position13 = 0
    if options55.Content then
        local item87 = createLabel{Position = UDim2.fromOffset(data31, data31 + 24), Size = UDim2.new(1, -data31 * 2, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = options55.Content, TextSize = 13, FontFace = fonts.Regular, TextColor3 = theme2.Muted, TextWrapped = true, TextTransparency = 1, TextTruncate = Enum.TextTruncate.None, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 42, Parent = size6}
        table.insert(items27, {item87, text6, 0})
        position13 = math.max(item87.TextBounds.Y, 16) + 6
        item87:GetPropertyChangedSignal"TextBounds":Connect(function()
            local value140 = math.max(item87.TextBounds.Y, 16) + 6
            if value140 ~= position13 then
                position13 = value140
                size6.Size = UDim2.fromOffset(300, data31 + 24 + position13 + 12 + 34 + data31)
                local position14 = size6:FindFirstChild"ButtonRow"
                if position14 then position14.Position = UDim2.fromOffset(data31, data31 + 24 + position13 + 12) end
            end
        end)
    end
    local xPosition7 = createInstance2("Frame", {Name = "ButtonRow", Position = UDim2.fromOffset(data31, data31 + 24 + position13 + 12), Size = UDim2.new(1, -data31 * 2, 0, 34), BackgroundTransparency = 1, ZIndex = 42, Parent = size6})
    createInstance2("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8), Parent = xPosition7})
    size6.Size = UDim2.fromOffset(300, data31 + 24 + position13 + 12 + 34 + data31)
    local items29, items30 = {}, false
    function items29.Close()
        if items30 then return end
        items30 = true
        if self._dialog == items29 then self._dialog = nil end
        tween(value139, {BackgroundTransparency = 1}, .18)
        tween(size6, {BackgroundTransparency = 1, Position = UDim2.new(.5, 0, .5, 8)}, .18, Enum.EasingStyle.Quint)
        tween(window9, {Scale = .96}, .18, Enum.EasingStyle.Quint)
        tween(visible5, {Transparency = 1}, .12)
        for index70, item88 in ipairs(items27) do tween(item88[1], {[item88[2]] = 1}, .12) end
        task.delay(.2, function() value139:Destroy() end)
    end
    for index71, item89 in ipairs(options55.Buttons or {}) do
        local state34 = item89.Variant == "Primary"
        local data32 = createInstance2(state33, {
            Size = UDim2.fromOffset(0, 34),
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundColor3 = state34 and theme2.Accent or theme2.Surface2,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Text = "",
            AutoButtonColor = false,
            ClipsDescendants = true,
            LayoutOrder = index71,
            ZIndex = 43,
            Parent = xPosition7
        })
        addCorner(data32, UDim.new(0, 7))
        local handle17 = addStroke(data32, state34 and theme2.Accent or theme2.Stroke, 1)
        addPadding(data32, 14, 14)
        local instance15 = createLabel{Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Text = item89.Title or item89.Name or "OK", TextSize = 13, TextColor3 = state34 and theme2.AccentDark or theme2.Text, TextXAlignment = Enum.TextXAlignment.Center, TextTransparency = 1, ZIndex = 44, Parent = data32}
        local name16 = state34 and .12 or 0
        local position15 = state34 and .4 or 0
        table.insert(items27, {data32, "BackgroundTransparency", name16})
        table.insert(items27, {handle17, "Transparency", position15})
        table.insert(items27, {instance15, text6, 0})
        data32.MouseEnter:Connect(function()
            if items30 then return end
            if state34 then
                tween(data32, {BackgroundTransparency = 0}, .12)
                tween(handle17, {Transparency = 0}, .12)
            else
                tween(handle17, {Color = theme2.StrokeHover}, .12)
            end
        end)
        data32.MouseLeave:Connect(function()
            if items30 then return end
            if state34 then
                tween(data32, {BackgroundTransparency = name16}, .2)
                tween(handle17, {Transparency = position15}, .2)
            else
                tween(handle17, {Color = theme2.Stroke}, .2)
            end
        end)
        data32.MouseButton1Click:Connect(function()
            items29.Close()
            runCallback(item89.Callback)
        end)
    end
    function items29.Cancel()
        if items30 then return end
        items29.Close()
        runCallback(options55.OnCancel)
    end
    items29.Dismissable = options55.CloseOnBackdrop ~= false
    if items29.Dismissable then value139.MouseButton1Click:Connect(items29.Cancel) end
    self._dialog = items29
    tween(value139, {BackgroundTransparency = .45}, .25)
    tween(size6, {BackgroundTransparency = 0, Position = UDim2.fromScale(.5, .5)}, .3, Enum.EasingStyle.Quint)
    tween(visible5, {Transparency = 0}, .25)
    tween(window9, {Scale = 1}, .4, Enum.EasingStyle.Back)
    for index72, item90 in ipairs(items27) do tween(item90[1], {[item90[2]] = item90[3]}, .25) end
    return items29
end

function WindowMethods:Confirm(options56)
    options56 = normalizeOptions(options56, {Text = "Content", Message = "Content"})
    return self:Dialog{
        Title = options56.Title or "Are you sure?",
        Content = options56.Content,
        Icon = options56.Icon,
        OnCancel = options56.OnCancel,
        Buttons = {
            {Title = options56.CancelText or "Cancel", Callback = options56.OnCancel},
            {Title = options56.ConfirmText or "Confirm", Variant = "Primary", Callback = options56.Callback}
        }
    }
end

function WindowMethods:_listen(eventName, callback15, owner)
    local item91 = self._inputListeners[eventName]
    table.insert(item91, callback15)
    local function rgb5()
        for index73, item92 in ipairs(item91) do
            if item92 == callback15 then
                table.remove(item91, index73)
                break
            end
        end
    end
    if owner then
        owner._listeners = owner._listeners or {}
        table.insert(owner._listeners, rgb5)
    end
    return rgb5
end

function WindowMethods:_indicatorY(tab2)
    local absolutePosition4 = self.TabList
    local element26 = self.Scale.Scale
    return (tab2._button.AbsolutePosition.Y - absolutePosition4.AbsolutePosition.Y + tab2._button.AbsoluteSize.Y / 2) / element26 + absolutePosition4.Position.Y.Offset
end

function WindowMethods:_placeIndicator(tab3)
    local visibility11 = self.Indicator
    local element27 = self:_indicatorY(tab3)
    if not visibility11.Visible then
        visibility11.Visible = true
        visibility11.Position = UDim2.fromOffset(6, element27)
        visibility11.Size = UDim2.fromOffset(3, 0)
    end
    tween(visibility11, {Position = UDim2.fromOffset(6, element27), Size = UDim2.fromOffset(3, 18)}, .35, Enum.EasingStyle.Back)
end

function WindowMethods:SelectTab(tab4)
    if type(tab4) == "string" then
        for index74, item93 in ipairs(self.Tabs) do
            if item93.Name == tab4 then
                tab4 = item93
                break
            end
        end
    end
    if type(tab4) ~= "table" or self.CurrentTab == tab4 then return end
    local data33 = self.CurrentTab
    self.CurrentTab = tab4
    self:_settleTransition()
    local frame18 = (self._transitionGeneration or 0) + 1
    self._transitionGeneration = frame18
    if data33 then
        tween(data33._button, {BackgroundTransparency = 1}, .2)
        tween(data33._stroke, {Transparency = 1}, .2)
        tween(data33._label, {TextColor3 = theme2.Muted}, .2)
        if data33._icon then tween(data33._icon, {ImageColor3 = theme2.Muted}, .2) end
        local element28 = self._outLayer
        data33._page.Parent = element28
        self._outPage = data33._page
        element28.GroupTransparency = 0
        element28.Position = UDim2.fromOffset(0, 0)
        element28.Visible = true
        tween(element28, {GroupTransparency = 1, Position = UDim2.fromOffset(0, -10)}, .18)
        task.delay(.18, function()
            if self._transitionGeneration == frame18 then self:_settleOut() end
        end)
    end
    tween(tab4._button, {BackgroundTransparency = 0}, .2)
    tween(tab4._stroke, {Transparency = 0}, .2)
    tween(tab4._label, {TextColor3 = theme2.Text}, .2)
    if tab4._icon then tween(tab4._icon, {ImageColor3 = theme2.Accent}, .2) end
    self:_placeIndicator(tab4)
    local position16 = tab4._page
    position16.Position = UDim2.fromOffset(0, 0)
    position16.Visible = true
    position16.Parent = self._inLayer
    self._inPage = position16
    animateIn(self._inLayer)
    task.delay(.32, function()
        if self._transitionGeneration == frame18 then self:_settleIn() end
    end)
end

function WindowMethods:_settleOut()
    local parent15 = self._outPage
    if parent15 then
        parent15.Parent = self.Content
        parent15.Visible = false
        self._outPage = nil
    end
    self._outLayer.Visible = false
end

function WindowMethods:_settleIn()
    local parent16 = self._inPage
    if parent16 then
        parent16.Parent = self.Content
        parent16.Position = UDim2.fromOffset(0, 0)
        self._inPage = nil
    end
    self._inLayer.Visible = false
end

function WindowMethods:_settleTransition()
    self:_settleOut()
    self:_settleIn()
end

function WindowMethods:Toggle(options57)
    if not self._introDone then return end
    if options57 == nil then options57 = not self.Open end
    if options57 == self.Open then return end
    self.Open = options57
    if options57 then
        self.Root.Visible = true
        tween(self.Scale, {Scale = self._fitScale or 1}, .4, Enum.EasingStyle.Back)
        tween(self.Body, {GroupTransparency = 0}, .25)
        tween(self.BodyStroke, {Transparency = 0}, .25)
        tween(self.Shadow, {ImageTransparency = .6}, .3)
    else
        tween(self.Scale, {Scale = (self._fitScale or 1) * .94}, .2, Enum.EasingStyle.Quint)
        tween(self.Body, {GroupTransparency = 1}, .16)
        tween(self.BodyStroke, {Transparency = 1}, .12)
        tween(self.Shadow, {ImageTransparency = 1}, .16)
        task.delay(.2, function()
            if not self.Open then self.Root.Visible = false end
        end)
    end
end

function WindowMethods:SetKeepOnScreen(enabled5)
    self.KeepOnScreen = enabled5 ~= false
    if self.KeepOnScreen then self:_clampToScreen() end
end

function WindowMethods:SetKeybind(keyCode2)
    keyCode2 = parseKeyCode(keyCode2)
    if not keyCode2 then return end
    self.Keybind = keyCode2
    self._keyChipLabel.Text = formatKeyCode(keyCode2)
end

function WindowMethods:SetTitle(title3) self._titleLabel.Text = tostring(title3) end
function WindowMethods:SetSubtitle(subtitle) self._subtitleLabel.Text = tostring(subtitle) end
function WindowMethods:SetIcon(icon7) setIconImage(self._logo, icon7) end

function WindowMethods:Notify(options58)
    local handle18 = "Frame"
    options58 = normalizeOptions(options58, {Text = "Content", Message = "Content", Image = "Icon"})
    local instance16 = options58.Duration or 4
    local text7 = NotificationStyles[options58.Type]
    local result8 = text7 and theme2[text7] or theme2.Accent
    local count4 = text7 and options58.Type ~= "Info" and result8 or theme2.Text
    self._notifyOrder += 1
    local parent17 = createInstance2(handle18, {Size = UDim2.new(1, 0, 0, 0), BackgroundTransparency = 1, LayoutOrder = self._notifyOrder, Parent = self.NotifyHolder})
    local state35 = createInstance2(handle18, {Position = UDim2.fromOffset(320, 0), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = parent17})
    local window10 = createInstance2("ImageLabel", {
        Position = UDim2.fromOffset(-20, -20),
        Size = UDim2.new(1, 40, 1, 40),
        BackgroundTransparency = 1,
        Image = assets.Shadow,
        ImageColor3 = Color3.new(0, 0, 0),
        ImageTransparency = 1,
        ScaleType = Enum.ScaleType.Slice,
        SliceCenter = Rect.new(49, 49, 450, 450),
        ZIndex = 0,
        Parent = state35
    })
    local absoluteSize8 = createInstance2("CanvasGroup", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = theme2.Background, BorderSizePixel = 0, GroupTransparency = 1, Parent = state35})
    addCorner(absoluteSize8, UDim.new(0, 10))
    local data34 = addStroke(absoluteSize8, theme2.Stroke)
    createDivider(absoluteSize8)
    createGlow(absoluteSize8, UDim2.fromOffset(260, 120), UDim2.new(1, -10, 0, -10), .86, 90)
    local callback16 = createInstance2(handle18, {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = absoluteSize8})
    addPadding(callback16, 16, 16, 14, 24)
    local items31 = 0
    local enabled6 = createInstance2(handle18, {Position = UDim2.fromOffset(0, 14), Size = UDim2.new(0, 2, 1, -28), BackgroundColor3 = result8, BorderSizePixel = 0, Parent = absoluteSize8})
    addCorner(enabled6, UDim.new(1, 0))
    if options58.Icon then
        createIcon(callback16, options58.Icon, result8, UDim2.new(0, 0, 0, 8))
        items31 = 24
    end
    createLabel{Position = UDim2.fromOffset(items31, 0), Size = UDim2.new(1, -28 - items31, 0, 16), Text = options58.Title or "Notification", TextSize = 14, TextColor3 = count4, Parent = callback16}
    local position17 = createInstance2("TextButton", {
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, 6, 0, -5),
        Size = UDim2.fromOffset(24, 24),
        BackgroundTransparency = 1,
        Text = "×",
        TextColor3 = theme2.Muted,
        TextSize = 22,
        FontFace = fonts.Bold,
        AutoButtonColor = false,
        Parent = callback16
    })
    position17.MouseEnter:Connect(function() tween(position17, {TextColor3 = theme2.Text}, .15) end)
    position17.MouseLeave:Connect(function() tween(position17, {TextColor3 = theme2.Muted}, .2) end)
    if options58.Content then
        createLabel{Position = UDim2.fromOffset(items31, 21), Size = UDim2.new(1, -items31, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = options58.Content, TextSize = 13, FontFace = fonts.Regular, TextColor3 = theme2.Muted, TextWrapped = true, TextTruncate = Enum.TextTruncate.None, TextYAlignment = Enum.TextYAlignment.Top, Parent = callback16}
    end
    local xPosition8 = createInstance2(handle18, {AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 16, 1, -8), Size = UDim2.new(1, -32, 0, 3), BackgroundColor3 = theme2.Surface3, BorderSizePixel = 0, Parent = absoluteSize8})
    addCorner(xPosition8, UDim.new(1, 0))
    local yPosition9 = createInstance2(handle18, {Size = UDim2.fromScale(1, 1), BackgroundColor3 = result8, BorderSizePixel = 0, Parent = xPosition8})
    addCorner(yPosition9, UDim.new(1, 0))
    task.defer(function()
        if parent17.Parent then tween(parent17, {Size = UDim2.new(1, 0, 0, absoluteSize8.AbsoluteSize.Y)}, .3, Enum.EasingStyle.Quint) end
    end)
    tween(state35, {Position = UDim2.fromOffset(0, 0)}, .5, Enum.EasingStyle.Back)
    tween(absoluteSize8, {GroupTransparency = 0}, .3)
    tween(window10, {ImageTransparency = .6}, .4)
    tween(yPosition9, {Size = UDim2.fromScale(0, 1)}, instance16, Enum.EasingStyle.Linear)
    local bounds2 = false
    local function registerControl2()
        if bounds2 then return end
        bounds2 = true
        for index75, item94 in ipairs(self._toasts) do
            if item94 == registerControl2 then table.remove(self._toasts, index75); break end
        end
        tween(state35, {Position = UDim2.fromOffset(320, 0)}, .3, Enum.EasingStyle.Quint)
        tween(absoluteSize8, {GroupTransparency = 1}, .2)
        tween(data34, {Transparency = 1}, .15)
        tween(window10, {ImageTransparency = 1}, .2)
        task.delay(.22, function()
            parent17.ClipsDescendants = true
            tween(parent17, {Size = UDim2.new(1, 0, 0, -4)}, .22, Enum.EasingStyle.Quint)
            task.delay(.24, function() parent17:Destroy() end)
        end)
    end
    task.delay(instance16, registerControl2)
    position17.MouseButton1Click:Connect(registerControl2)
    table.insert(self._toasts, registerControl2)
    while #self._toasts > self.MaxNotifications do
        local value141 = table.remove(self._toasts, 1)
        value141()
    end
    return {Dismiss = registerControl2}
end

function WindowMethods:Destroy()
    if self._destroyed then return end
    self._destroyed = true
    for index76, item95 in ipairs(Nexora.Windows) do
        if item95 == self then
            table.remove(Nexora.Windows, index76)
            break
        end
    end
    for index77, item96 in ipairs(self._connections) do item96:Disconnect() end
    self._connections = {}
    for index78, item97 in pairs(self.Flags) do
        if Nexora.Flags[index78] == item97 then Nexora.Flags[index78] = nil end
    end
    self.Flags = {}
    tween(self.Scale, {Scale = .9}, .2)
    tween(self.Body, {GroupTransparency = 1}, .2)
    tween(self.BodyStroke, {Transparency = 1}, .12)
    tween(self.Shadow, {ImageTransparency = 1}, .2)
    task.delay(.22, function() self.Gui:Destroy() end)
end

return Nexora
