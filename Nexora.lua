local accentColorKey = "Accent"

local aa = game:GetService"TweenService"
local p = game:GetService"UserInputService"
local ao = game:GetService"GuiService"
local runService = game:GetService"RunService"
local httpService = game:GetService"HttpService"
local playersService = game:GetService"Players"
local localPlayer = playersService.LocalPlayer
local isStudio = runService:IsStudio()
local uiTransparency = 0.2

local e = {}
e.Flags = {}
e.Windows = {}

local function n(b, c)
    local a = {}
    if type(b) == "string" then
        a.Name = b
    elseif type(b) == "table" then
        for b, c in pairs(b) do a[b] = c end
    end
    for b, c in pairs(c or {}) do
        if a[c] == nil and a[b] ~= nil then a[c] = a[b] end
    end
    if a.Range then
        a.Min = a.Min or a.Range[1]
        a.Max = a.Max or a.Range[2]
    end
    return a
end

local ac

local function q(g, b, a, d, h, f)
    a._type = h
    a._frame = d
    a._options = b
    a._listeners = a._listeners or {}
    local c = g and g.Window
    a._window = c
    if b.Flag then
        e.Flags[b.Flag] = a
        if c then
            c.Flags[b.Flag] = a
            f = f or "Callback"
            local d = b[f]
            b[f] = function(...)
                c:_markConfigDirty()
                if type(d) == "function" then d(...) end
                c:_autoSave()
            end
        end
    end
    function a:Destroy()
        if a._destroyed then return end
        a._destroyed = true
        for b, a in ipairs(a._listeners) do a() end
        a._listeners = {}
        if c and a._searchEntry then c:_unregisterSearchControl(a) end
        if b.Flag then
            if e.Flags[b.Flag] == a then e.Flags[b.Flag] = nil end
            if c and c.Flags[b.Flag] == a then c.Flags[b.Flag] = nil end
        end
        if c then c._controlsDirty = true end
        if d then d:Destroy() end
    end
    if d then ac(a, d, b) end
    if c and g and g.Window == c and type(b.Name) == "string" then
        c:_registerSearchControl(g, a, d, b)
    end
    return a
end

local themeColorKeys = {
    "Background", "Surface", "Surface2", "Surface3",
    "Stroke", "StrokeHover", accentColorKey,
    "AccentDark", "Text", "Muted", "Glow",
    "Warning", "Success", "Error"
}

local function d(a, b, c) return Color3.fromRGB(a, b, c) end

local ThemesUrl = "https://raw.githubusercontent.com/kielsvu/Nexora/refs/heads/main/Config/Themes.lua"

-- Returns every complete theme in the external file, plus its DefaultTheme.
local function loadThemes()
    local themes = {}
    local ok, config = pcall(function()
        local source = game:HttpGet(ThemesUrl)
        local chunk, compileError = loadstring(source)
        assert(type(chunk) == "function", compileError or "theme file could not be compiled")
        local result = chunk()
        assert(type(result) == "table", "theme file did not return a table")
        return result
    end)
    if not ok then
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
                for _, key in ipairs(themeColorKeys) do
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

local loadedThemes, preferredTheme = {}, nil
if not isStudio then loadedThemes, preferredTheme = loadThemes() end
local activeTheme = pickTheme(loadedThemes, preferredTheme)

e.Themes = loadedThemes
e.ThemeName = activeTheme

if activeTheme then
    e.Theme = table.clone(e.Themes[activeTheme])
else
    if not isStudio then
        warn("[Nexora] NO THEMES LOADED. Using a plain black and white display until Config/Themes.lua is fixed")
    end
    -- Not a theme. Only keeps the interface readable so scripts do not crash.
    local black, gray, white = Color3.new(0, 0, 0), Color3.new(.5, .5, .5), Color3.new(1, 1, 1)
    e.Theme = {
        Background = black, Surface = black, Surface2 = black, Surface3 = gray,
        Stroke = gray, StrokeHover = white, Accent = white, AccentDark = black,
        Text = white, Muted = gray, Glow = white,
        Warning = white, Success = white, Error = white
    }
end

e.Assets = {
    Shadow = "rbxassetid://6014261993",
    Glow = "rbxassetid://8992230677",
    Logo = "rbxassetid://103859712365480"
}

local E
local function P()
    if E ~= nil then return E end
    if isStudio then
        E = false
        return E
    end
    local b, a = pcall(function()
        local a = game:HttpGet"https://raw.githubusercontent.com/Footagesus/Icons/refs/heads/main/lucide/dist/Icons.lua"
        return loadstring(a)()
    end)
    if b and type(a) == "table" then
        E = a
    else
        E = false
        warn("[Nexora] lucide icons unavailable: " .. tostring(a))
    end
    return E
end

local aq = {
    ValleySans = {
        Regular = "https://raw.githubusercontent.com/HelsinkiTypeStudio/valley-sans/main/fonts/ttf/ValleySans-Regular.ttf",
        Medium = "https://raw.githubusercontent.com/HelsinkiTypeStudio/valley-sans/main/fonts/ttf/ValleySans-Medium.ttf",
        SemiBold = "https://raw.githubusercontent.com/HelsinkiTypeStudio/valley-sans/main/fonts/ttf/ValleySans-SemiBold.ttf"
    }
}

local ad = {
    Regular = {400, Enum.FontWeight.Regular},
    Medium = {500, Enum.FontWeight.Medium},
    SemiBold = {600, Enum.FontWeight.SemiBold},
    Bold = {700, Enum.FontWeight.Bold}
}

function e:LoadFont(b)
    local f = "function"
    b = n(b, {})
    if type(writefile) ~= f or type(isfile) ~= f or typeof(getcustomasset) ~= f then
        warn"[Nexora] custom fonts need writefile, isfile and getcustomasset"
        return false
    end
    local a = b.Name or "CustomFont"
    local g = b.Weights or aq[a]
    if type(g) ~= "table" then
        warn("[Nexora] no font weights for " .. a)
        return false
    end
    local d = b.Folder or "NexoraFonts"
    pcall(function()
        if type(isfolder) == "function" and type(makefolder) == "function" and not isfolder(d) then
            makefolder(d)
        end
    end)
    local h = {}
    for b, e in pairs(g) do
        local c = ad[b]
        if c then
            local f, g = d .. "/" .. a .. "-" .. b .. ".ttf", true
            if not isfile(f) then
                g = pcall(function() writefile(f, game:HttpGet(e)) end)
            end
            if g then
                table.insert(h, {name = b, weight = c[1], style = "normal", assetId = getcustomasset(f)})
            else
                warn("[Nexora] could not download " .. b .. " weight of " .. a)
            end
        end
    end
    if #h == 0 then return false end
    local i = d .. "/" .. a .. ".json"
    local j = pcall(function()
        writefile(i, httpService:JSONEncode{name = a, faces = h})
    end)
    if not j then return false end
    local k = getcustomasset(i)
    local function c(a, c)
        local b = ad[a]
        if b and g[a] then return Font.new(k, b[2]) end
        return c
    end
    e.Fonts.Regular = c("Regular", e.Fonts.Regular)
    e.Fonts.Medium = c("Medium", c("Regular", e.Fonts.Medium))
    e.Fonts.Bold = c("SemiBold", c("Bold", e.Fonts.Bold))
    return true
end

function e:PreloadIcons() return P() ~= false end

local function ar(a)
    if typeof(a) == "table" then return a.Image, a.RectOffset, a.RectSize end
    if type(a) ~= "string" then return nil end
    if a:find"^rbxassetid://" or a:find"^rbxasset://" or a:find"^http" then return a end
    local d = a:gsub("^lucide:", "")
    local b = P()
    if not b then return nil end
    local c = b.Icons and b.Icons[d] or b[d]
    if type(c) == "table" then
        local a = c.Image
        if type(a) == "number" then a = "rbxassetid://" .. tostring(a) end
        local d = b.Spritesheets and b.Spritesheets[tostring(a)] or a
        return d, c.ImageRectPosition, c.ImageRectSize
    elseif type(c) == "string" then
        return c
    end
    warn("[Nexora] unknown lucide icon: " .. d)
    return nil
end

local studioIconGlyphs = {
    ["chevron-right"] = "›",
    check = "✓",
    ["layout-grid"] = "▦",
    settings = "⚙",
}

local defaultFontFamily = "rbxasset://fonts/families/BuilderSans.json"

e.Fonts = {
    Regular = Font.new(defaultFontFamily, Enum.FontWeight.Regular),
    Medium = Font.new(defaultFontFamily, Enum.FontWeight.Medium),
    Bold = Font.new(defaultFontFamily, Enum.FontWeight.SemiBold)
}

local a = e.Theme
local v = e.Assets
local j = e.Fonts
local m = p.TouchEnabled and not p.KeyboardEnabled
e.Touch = m
local defaultCardHeight = m and 54 or 48
local y = m and 70 or 64
local compactOptionHeight = m and 40 or 34
local t = m and 34 or 28

local ae = {}

local function b(e, f, a, b, c)
    a = a or .2
    if a <= 0 then
        for a, b in pairs(f) do e[a] = b end
        return nil
    end
    b = b or Enum.EasingStyle.Quart
    c = c or Enum.EasingDirection.Out
    local g = a .. b.Name .. c.Name
    local d = ae[g]
    if not d then
        d = TweenInfo.new(a, b, c)
        ae[g] = d
    end
    local h = aa:Create(e, d, f)
    h:Play()
    return h
end

local function c(d, b, c)
    local a = Instance.new(d)
    for b, c in pairs(b) do
        if b ~= "Parent" then a[b] = c end
    end
    if c then for c, b in ipairs(c) do b.Parent = a end end
    if b.Parent then a.Parent = b.Parent end
    return a
end

local function g(a, b) return c("UICorner", {CornerRadius = b or UDim.new(0, 8), Parent = a}) end

local function i(b, d, e, f)
    return c("UIStroke", {
        Color = d or a.Stroke,
        Transparency = e or 0,
        Thickness = f or 1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        Parent = b
    })
end

local function o(a, b, d, e, f)
    return c("UIPadding", {
        PaddingLeft = UDim.new(0, b or 0),
        PaddingRight = UDim.new(0, d or 0),
        PaddingTop = UDim.new(0, e or 0),
        PaddingBottom = UDim.new(0, f or 0),
        Parent = a
    })
end

local function f(d)
    local b = {
        BackgroundTransparency = 1,
        TextColor3 = a.Text,
        TextSize = 14,
        FontFace = j.Medium,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextTruncate = Enum.TextTruncate.AtEnd
    }
    for a, c in pairs(d) do b[a] = c end
    return c("TextLabel", b)
end

local function z(d, e, f, g, h)
    local b = c("ImageLabel", {
        AnchorPoint = Vector2.new(.5, .5),
        Position = f,
        Size = e,
        BackgroundTransparency = 1,
        Image = v.Glow,
        ImageColor3 = a.Glow,
        ImageTransparency = g,
        ZIndex = 0,
        Parent = d
    })
    c("UIGradient", {
        Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), a.Accent),
        Rotation = h or 90,
        Parent = b
    })
    return b
end

local function T(a)
    return c("Frame", {
        Position = UDim2.fromOffset(0, 0),
        Size = UDim2.new(1, 0, 0, 1),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BackgroundTransparency = .93,
        BorderSizePixel = 0,
        ZIndex = 0,
        Parent = a
    })
end

local function u(imageLabel, iconName)
    local iconImage, rectOffset, rectSize = ar(iconName)
    if not iconImage then
        if isStudio and type(iconName) == "string" then
            local glyph = studioIconGlyphs[iconName:gsub("^lucide:", "")]
            if glyph then
                local fallback = Instance.new("TextLabel")
                fallback.Name = "NexoraStudioGlyph"
                fallback.Size = UDim2.fromScale(1, 1)
                fallback.BackgroundTransparency = 1
                fallback.Text = glyph
                fallback.TextColor3 = imageLabel.ImageColor3
                fallback.TextSize = 16
                fallback.Font = Enum.Font.Gotham
                fallback.TextXAlignment = Enum.TextXAlignment.Center
                fallback.TextYAlignment = Enum.TextYAlignment.Center
                fallback.ZIndex = imageLabel.ZIndex + 1
                fallback.Parent = imageLabel
                imageLabel:GetPropertyChangedSignal("ImageTransparency"):Connect(function()
                    fallback.TextTransparency = imageLabel.ImageTransparency
                end)
            end
        end
        return
    end
    imageLabel.Image = iconImage
    imageLabel.ImageRectOffset = rectOffset or Vector2.zero
    imageLabel.ImageRectSize = rectSize or Vector2.zero
end

local function as()
    if isStudio then return localPlayer:WaitForChild"PlayerGui" end
    local b
    pcall(function()
        if typeof(gethui) == "function" then b = gethui() end
    end)
    if typeof(b) == "Instance" then return b end
    local a
    pcall(function()
        a = game:GetService"CoreGui"
        local b = Instance.new"Folder"
        b.Parent = a
        b:Destroy()
    end)
    if a then return a end
    return localPlayer:WaitForChild"PlayerGui"
end

local af, ag = nil, Vector2.zero

local function s()
    local a = time()
    if af ~= a then af = a; ag = ao:GetGuiInset() end
    return p:GetMouseLocation() - ag
end

local function r(a)
    return a.UserInputType == Enum.UserInputType.MouseButton1
        or a.UserInputType == Enum.UserInputType.Touch
end

local function U(a)
    return a.UserInputType == Enum.UserInputType.MouseMovement
        or a.UserInputType == Enum.UserInputType.Touch
end

local function A(d, e, f, g)
    local a = c("Frame", {
        AnchorPoint = Vector2.new(0, .5),
        Position = g,
        Size = UDim2.fromOffset(16, 16),
        BackgroundTransparency = 1,
        Parent = d
    })
    local b = c("ImageLabel", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        ImageColor3 = f,
        ScaleType = Enum.ScaleType.Fit,
        Parent = a
    })
    u(b, e)
    return a, b
end

local function ah(j, g, k)
    local h = c("Frame", {
        AnchorPoint = Vector2.new(g, .5),
        Position = UDim2.new(g, k, .5, 0),
        Size = UDim2.fromOffset(18, 18),
        BackgroundTransparency = 1,
        Parent = j
    })
    local d = {}
    local e = c("ImageLabel", {
        AnchorPoint = Vector2.new(.5, .5),
        Position = UDim2.fromScale(.5, .5),
        Size = UDim2.fromOffset(16, 16),
        BackgroundTransparency = 1,
        ImageColor3 = a.Muted,
        ScaleType = Enum.ScaleType.Fit,
        Parent = h
    })
    u(e, "chevron-down")
    if e.Image ~= "" then
        function d:Set(c)
            b(e, {
                Rotation = c and 180 or 0,
                ImageColor3 = c and a.Accent or a.Muted
            }, .3, Enum.EasingStyle.Quint)
        end
        return d
    end
    e:Destroy()
    local function i(b, c)
        return f{
            AnchorPoint = Vector2.new(.5, .5),
            Position = UDim2.fromScale(.5, .5),
            Size = UDim2.fromOffset(18, 18),
            Text = "›",
            TextSize = 22,
            TextXAlignment = Enum.TextXAlignment.Center,
            TextColor3 = a.Muted,
            TextTransparency = c,
            Rotation = b,
            Parent = h
        }
    end
    local l = i(90, 0)
    local m = i(270, 1)
    function d:Set(c)
        b(l, {TextTransparency = c and 1 or 0}, .2)
        b(m, {TextTransparency = c and 0 or 1, TextColor3 = c and a.Accent or a.Muted}, .2)
    end
    return d
end

local ripplePool = {}

local function at(e, i)
    local f = s()
    local h = math.max(e.AbsoluteSize.X, e.AbsoluteSize.Y) * 2.2
    local d = table.remove(ripplePool)
    if not d then
        d = c("Frame", {AnchorPoint = Vector2.new(.5, .5), BorderSizePixel = 0})
        g(d, UDim.new(1, 0))
    end
    d.BackgroundColor3 = i or a.Accent
    d.Position = UDim2.fromOffset(f.X - e.AbsolutePosition.X, f.Y - e.AbsolutePosition.Y)
    d.Size = UDim2.fromOffset(0, 0)
    d.BackgroundTransparency = .82
    d.ZIndex = e.ZIndex + 1
    d.Parent = e
    b(d, {Size = UDim2.fromOffset(h, h), BackgroundTransparency = 1}, .55)
    task.delay(.55, function()
        if d.Parent ~= e then return end
        d.Parent = nil
        if #ripplePool < 4 then table.insert(ripplePool, d) else d:Destroy() end
    end)
end

local function w(c)
    if not c then return end
    b(c, {Color = a.Accent, Transparency = .2}, .08)
    task.delay(.12, function()
        b(c, {Color = a.Stroke, Transparency = 0}, .35)
    end)
end

local function L(c, d)
    c.MouseEnter:Connect(function() b(d, {Color = a.StrokeHover}, .12) end)
    c.MouseLeave:Connect(function() b(d, {Color = a.Stroke}, .25) end)
end

local au = {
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

local function W(a) if a == nil then return "None" end return au[a] or a.Name end

local function F(a)
    if typeof(a) == "EnumItem" then return a end
    if type(a) ~= "string" or a == "" or a == "None" then return nil end
    local b, c = pcall(function() return Enum.KeyCode[a] end)
    if b then return c end
    warn("[Nexora] unknown key name: " .. a)
    return nil
end

local function l(a, ...)
    if type(a) ~= "function" then return end
    local b, c = pcall(a, ...)
    if not b then warn("[Nexora] callback error: " .. tostring(c)) end
end

local function ai(b, c, a)
    if c < b then b, c = c, b end
    if not a or a <= 0 then a = 1 end
    local d = 0
    while d < 6 do
        local b = a * 10 ^ d
        if math.abs(b - math.floor(b + .5)) < 1e-9 then break end
        d += 1
    end
    local e = "%." .. d .. "f"
    return {
        snap = function(d)
            d = math.floor(d / a + .5) * a
            d = tonumber(string.format(e, d)) or d
            return math.clamp(d, b, c)
        end,
        format = function(a) return string.format(e, a) end
    }
end

local function G(e, f, h, k)
    local d = {
        Size = UDim2.new(1, 0, 0, h),
        BackgroundColor3 = a.Surface2,
        BackgroundTransparency = uiTransparency,
        BorderSizePixel = 0,
        LayoutOrder = e:_nextOrder(),
        Parent = e.List
    }
    if f == "TextButton" then
        d.AutoButtonColor = false
        d.Text = ""
    end
    local b = c(f, d)
    b:SetAttribute("NoDrag", true)
    g(b)
    local j = i(b, a.Stroke)
    return b, j
end

local function M(b, e, g, c)
    local d, h
    if g then
        local i = (y - 38) / 2
        d = f{Name = "Title", Position = UDim2.fromOffset(14, i), Size = UDim2.new(1, -(14 + c), 0, 18), Text = e, Parent = b}
        h = f{Name = "Desc", Position = UDim2.fromOffset(14, i + 20), Size = UDim2.new(1, -(14 + c), 0, 17), Text = g, TextSize = 13, FontFace = j.Regular, TextColor3 = a.Muted, Parent = b}
    else
        d = f{Name = "Title", Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -(14 + c), 1, 0), Text = e, Parent = b}
    end
    return d, h
end

local function B(h, a, i, j, c, k)
    a = n(a, i)
    local d = a.Desc and y or defaultCardHeight
    local b, e = G(h, j or "Frame", d, a)
    L(b, e)
    local f, g
    if c then f, g = M(b, a.Name or k, a.Desc, c) end
    return a, b, e, d, f, g
end

local function N(a, b, c)
    if a then a.Size = UDim2.new(1, -(14 + c), a.Size.Y.Scale, a.Size.Y.Offset) end
    if b then b.Size = UDim2.new(1, -(14 + c), 0, b.Size.Y.Offset) end
end

ac = function(b, e, h)
    local function j(a) return e:FindFirstChild(a, true) end
    if b.SetTitle == nil then
        function b:SetTitle(title)
            local a = j"Title"
            if a then a.Text = tostring(title) end
            if self._searchEntry then
                self._searchEntry.Name = tostring(title)
                self._window:_applySearch(self._window._searchBox.Text)
            end
        end
    end
    if b.SetDesc == nil then
        function b:SetDesc(description)
            local a = j"Desc"
            if a then a.Text = tostring(description)
            else warn"[Nexora] SetDesc needs the element to be created with a Desc" end
            if self._searchEntry then
                self._searchEntry.Description = tostring(description)
                self._window:_applySearch(self._window._searchBox.Text)
            end
        end
    end
    b.Visible = true
    function b:SetVisible(a)
        b.Visible = a ~= false
        e.Visible = b.Visible and not b._searchHidden
    end
    b.Locked = false
    local d, k
    function b:SetLocked(h, j)
        b.Locked = h == true
        if b.Locked and type(b.SetOpen) == "function" then b:SetOpen(false) end
        if not d then
            if not b.Locked then return end
            d = c("TextButton", {
                Name = "Lock",
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = a.Background,
                BackgroundTransparency = 1,
                Text = "",
                AutoButtonColor = false,
                ZIndex = 20,
                Parent = e
            })
            g(d)
            local h = c("Frame", {
                AnchorPoint = Vector2.new(1, .5),
                Position = UDim2.new(1, -10, .5, 0),
                Size = UDim2.fromOffset(0, t),
                AutomaticSize = Enum.AutomaticSize.X,
                BackgroundColor3 = a.Surface,
                BorderSizePixel = 0,
                ZIndex = 21,
                Parent = d
            })
            g(h, UDim.new(0, 6))
            i(h)
            o(h, 8, 10)
            c("UIListLayout", {
                FillDirection = Enum.FillDirection.Horizontal,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                SortOrder = Enum.SortOrder.LayoutOrder,
                Padding = UDim.new(0, 6),
                Parent = h
            })
            local j = c("ImageLabel", {
                Size = UDim2.fromOffset(14, 14),
                BackgroundTransparency = 1,
                ImageColor3 = a.Muted,
                ScaleType = Enum.ScaleType.Fit,
                LayoutOrder = 1,
                ZIndex = 22,
                Parent = h
            })
            u(j, "lock")
            k = f{
                Size = UDim2.new(0, 0, 1, 0),
                AutomaticSize = Enum.AutomaticSize.X,
                TextSize = 12,
                TextColor3 = a.Muted,
                TextTruncate = Enum.TextTruncate.None,
                LayoutOrder = 2,
                ZIndex = 22,
                Parent = h
            }
        end
        k.Text = j or "Locked"
        d.Visible = b.Locked
        d.BackgroundTransparency = b.Locked and .35 or 1
    end
    if h.Locked then b:SetLocked(true, h.LockedReason) end
    if h.Visible == false then b:SetVisible(false) end
end

local k = {}
k.__index = k
local controlMethods = k

function k:_nextOrder()
    self._order += 1
    return self._order
end

function k:Section()
    -- Headings are not drawn. The frame is hidden and never parented, so the
    -- returned handle still works and the layout gets no empty gap.
    local d = c("Frame", {Visible = false})
    return q(self, {}, {
        Set = function() end
    }, d, "Section")
end

function k:Divider()
    local b = c("Frame", {
        Size = UDim2.new(1, 0, 0, 1),
        BackgroundColor3 = a.Stroke,
        BorderSizePixel = 0,
        LayoutOrder = self:_nextOrder(),
        Parent = self.List
    })
    return q(self, {}, {}, b, "Divider")
end

function k:Label(b)
    b = n(b, {Name = "Text", Title = "Text"})
    local c = f{
        Size = UDim2.new(1, 0, 0, 18),
        Text = b.Text or "",
        TextSize = 13,
        FontFace = j.Regular,
        TextColor3 = b.Color or a.Muted,
        LayoutOrder = self:_nextOrder(),
        Parent = self.List
    }
    o(c, 2)
    local d = {
        Set = function(b, a) c.Text = tostring(a) end,
        Get = function() return c.Text end
    }
    if type(b.Update) == "function" then
        local a, e = math.max(tonumber(b.UpdateRate) or 1, .05), true
        d._listeners = d._listeners or {}
        table.insert(d._listeners, function() e = false end)
        task.spawn(function()
            while e and c.Parent do
                local e, d = pcall(b.Update)
                if e and d ~= nil then c.Text = tostring(d)
                elseif not e then warn("[Nexora] label update error: " .. tostring(d)) end
                task.wait(a)
            end
        end)
        function d:SetUpdateRate(b) a = math.max(tonumber(b) or a, .05) end
    end
    return q(self, b, d, c, "Label")
end

function k:Paragraph(b)
    b = n(b, {Title = "Name"})
    local d = G(self, "Frame", 0, b)
    d.AutomaticSize = Enum.AutomaticSize.Y
    o(d, 14, 14, 11, 12)
    c("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4), Parent = d})
    f{Name = "Title", Size = UDim2.new(1, 0, 0, 14), Text = b.Name or "", LayoutOrder = 1, Parent = d}
    local e = f{
        Name = "Content",
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Text = b.Content or "",
        TextSize = 13,
        FontFace = j.Regular,
        TextColor3 = a.Muted,
        TextWrapped = true,
        TextTruncate = Enum.TextTruncate.None,
        TextYAlignment = Enum.TextYAlignment.Top,
        LayoutOrder = 2,
        Parent = d
    }
    return q(self, b, {
        Set = function(b, a) e.Text = tostring(a) end,
        Get = function() return e.Text end
    }, d, "Paragraph")
end

local av = {Primary = accentColorKey, Danger = "Error"}

function k:Button(d)
    d = n(d, {Title = "Name", Description = "Desc"})
    local i = av[d.Style]
    local e = i ~= nil
    local j = d.Desc and y or defaultCardHeight
    local c, f = G(self, "TextButton", j, d)
    c.ClipsDescendants = true
    if e then
        c.BackgroundColor3 = a[i]
        c.BackgroundTransparency = .12
        f.Color = a[i]
        f.Transparency = .4
        c.MouseEnter:Connect(function()
            b(c, {BackgroundTransparency = 0}, .12)
            b(f, {Transparency = 0}, .12)
        end)
        c.MouseLeave:Connect(function()
            b(c, {BackgroundTransparency = .12}, .25)
            b(f, {Transparency = .4}, .25)
        end)
    else
        L(c, f)
    end
    local k, g = e and a.AccentDark or a.Text, 0
    if d.Icon then
        A(c, d.Icon, e and a.AccentDark or a.Accent, UDim2.new(0, 14, .5, 0))
        g = 26
    end
    local m = M(c, d.Name or "Button", d.Desc, 30)
    if g > 0 then
        for b, a in ipairs(c:GetChildren()) do
            if a:IsA"TextLabel" then
                a.Position += UDim2.fromOffset(g, 0)
                a.Size -= UDim2.fromOffset(g, 0)
            end
        end
    end
    if e then
        for b, a in ipairs(c:GetChildren()) do
            if a:IsA"TextLabel" then a.TextColor3 = k end
        end
    end
    A(c, "chevron-right", e and a.AccentDark or a.Muted, UDim2.new(1, -30, .5, 0))
    c.MouseButton1Click:Connect(function()
        at(c, e and a.AccentDark or a.Accent)
        l(d.Callback)
    end)
    local h = {}
    function h:SetText(a)
        m.Text = tostring(a)
        if self._searchEntry then
            self._searchEntry.Name = m.Text
            self._window:_applySearch(self._window._searchBox.Text)
        end
    end
    h.SetTitle = h.SetText
    return q(self, d, h, c, "Button")
end

function k:Toggle(e)
    local j, n
    e, j, n = B(self, e, {Title = "Name", Description = "Desc", CurrentValue = "Default", Value = "Default"}, "TextButton", 56, "Toggle")
    local f = c("Frame", {
        AnchorPoint = Vector2.new(1, .5),
        Position = UDim2.new(1, -14, .5, 0),
        Size = m and UDim2.fromOffset(44, 24) or UDim2.fromOffset(36, 20),
        BackgroundColor3 = a.Surface3,
        BorderSizePixel = 0,
        Parent = j
    })
    g(f, UDim.new(1, 0))
    i(f, a.Stroke)
    local h = c("Frame", {
        AnchorPoint = Vector2.new(0, .5),
        Position = UDim2.new(0, 3, .5, 0),
        Size = m and UDim2.fromOffset(18, 18) or UDim2.fromOffset(14, 14),
        BackgroundColor3 = a.Muted,
        BorderSizePixel = 0,
        Parent = f
    })
    g(h, UDim.new(1, 0))
    local p = c("ImageLabel", {
        AnchorPoint = Vector2.new(.5, .5),
        Position = UDim2.fromScale(.5, .5),
        Size = UDim2.new(1, 24, 1, 24),
        BackgroundTransparency = 1,
        Image = v.Glow,
        ImageColor3 = a.Accent,
        ImageTransparency = 1,
        ZIndex = 0,
        Parent = f
    })
    local d = {Value = e.Default == true}
    local function o(i)
        local e = d.Value
        local g = i and .25 or 0
        b(f, {BackgroundColor3 = e and a.Accent or a.Surface3}, g)
        b(p, {ImageTransparency = e and .75 or 1}, g)
        local c = m and 18 or 14
        b(h, {
            Position = e and UDim2.new(0, (m and 44 or 36) - 3 - c, .5, 0)
                or UDim2.new(0, 3, .5, 0)
        }, g, Enum.EasingStyle.Back)
        b(h, {BackgroundColor3 = e and a.AccentDark or a.Muted}, g)
        if i then
            b(h, {Size = UDim2.fromOffset(c + 4, c - 2)}, .08)
            task.delay(.08, function()
                b(h, {Size = UDim2.fromOffset(c, c)}, .2, Enum.EasingStyle.Back)
            end)
        end
    end
    local k = false
    function d:Set(a, b)
        a = a == true
        if a == d.Value then return end
        d.Value = a
        o(true)
        if not k then w(n) end
        if not b then l(e.Callback, a) end
    end
    function d:Get() return d.Value end
    o(false)
    j.MouseButton1Click:Connect(function()
        k = true
        d:Set(not d.Value)
        k = false
    end)
    local r = q(self, e, d, j, "Toggle")
    if d.Value then l(e.Callback, true) end
    return r
end

function k:Slider(d)
    local B = "Frame"
    d = n(d, {Title = "Name", Description = "Desc", CurrentValue = "Default", Value = "Default", Increment = "Step"})
    local k = math.min(d.Min or 0, d.Max or 100)
    local C = math.max(d.Min or 0, d.Max or 100)
    local W = d.Step or 1
    local H = d.Suffix or ""
    local I = ai(k, C, W)
    local N = y + (d.Desc and 18 or 0)
    local t, Q = G(self, B, N, d)
    L(t, Q)
    f{Name = "Title", Position = UDim2.fromOffset(14, 12), Size = UDim2.new(1, -120, 0, 18), Text = d.Name or "Slider", Parent = t}
    if d.Desc then
        f{Name = "Desc", Position = UDim2.fromOffset(14, 31), Size = UDim2.new(1, -28, 0, 17), Text = d.Desc, TextSize = 13, FontFace = j.Regular, TextColor3 = a.Muted, Parent = t}
    end
    local o = c(B, {
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -10, 0, 9),
        Size = UDim2.fromOffset(40, 24),
        BackgroundColor3 = a.Surface,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        Parent = t
    })
    g(o, UDim.new(0, 6))
    local J = i(o)
    local z = f{Size = UDim2.new(1, 0, 1, 0), TextSize = 13, TextColor3 = a.Accent, TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.None, Parent = o}
    local h = c("TextBox", {
        Position = UDim2.fromOffset(9, 0),
        Size = UDim2.new(0, 0, 1, 0),
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundTransparency = 1,
        Text = "",
        TextColor3 = a.Text,
        TextSize = 13,
        FontFace = j.Medium,
        TextXAlignment = Enum.TextXAlignment.Left,
        ClearTextOnFocus = false,
        Visible = false,
        Parent = o
    })
    c("UISizeConstraint", {MinSize = Vector2.new(14, 0), Parent = h})
    local K = f{Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Text = H, TextSize = 13, TextColor3 = a.Accent, TextTruncate = Enum.TextTruncate.None, Visible = false, Parent = o}
    local D, E = c("TextButton", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 2,
        Parent = o
    }), false
    local function F(c)
        local a
        if E then
            a = 9 + h.AbsoluteSize.X / self.Window.Scale.Scale + K.TextBounds.X + 9
            K.Position = UDim2.fromOffset(9 + h.AbsoluteSize.X / self.Window.Scale.Scale, 0)
        else
            a = z.TextBounds.X + 18
        end
        a = math.max(a, 36)
        if c then o.Size = UDim2.fromOffset(a, 24)
        else b(o, {Size = UDim2.fromOffset(a, 24)}, .2) end
    end
    z:GetPropertyChangedSignal"TextBounds":Connect(function()
        if not E then F(false) end
    end)
    h:GetPropertyChangedSignal"AbsoluteSize":Connect(function()
        if E then F(false) end
    end)
    local u = c(B, {
        Position = UDim2.new(0, 14, 0, N - 18),
        Size = UDim2.new(1, -28, 0, 5),
        BackgroundColor3 = a.Surface3,
        BorderSizePixel = 0,
        Parent = t
    })
    g(u, UDim.new(1, 0))
    local R = c(B, {Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = a.Accent, BorderSizePixel = 0, Parent = u})
    g(R, UDim.new(1, 0))
    local x = c("ImageLabel", {
        AnchorPoint = Vector2.new(.5, .5),
        Position = UDim2.new(0, 0, .5, 0),
        Size = UDim2.fromOffset(28, 28),
        BackgroundTransparency = 1,
        Image = v.Glow,
        ImageColor3 = a.Accent,
        ImageTransparency = .85,
        ZIndex = 2,
        Parent = u
    })
    local A = c(B, {
        AnchorPoint = Vector2.new(.5, .5),
        Position = UDim2.new(0, 0, .5, 0),
        Size = UDim2.fromOffset(12, 12),
        BackgroundColor3 = a.Accent,
        BorderSizePixel = 0,
        ZIndex = 3,
        Parent = u
    })
    g(A, UDim.new(1, 0))
    local O = c("TextButton", {
        Position = UDim2.new(0, 8, 0, N - (m and 37 or 31)),
        Size = UDim2.new(1, -16, 0, m and 40 or 28),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 4,
        Parent = t
    })
    local e, p = {Value = math.clamp(d.Default or k, k, C)}, false
    D.MouseEnter:Connect(function() b(J, {Color = a.StrokeHover}, .12) end)
    D.MouseLeave:Connect(function()
        if not h:IsFocused() then b(J, {Color = a.Stroke}, .2) end
    end)
    D.MouseButton1Click:Connect(function()
        E = true
        h.Text = I.format(e.Value)
        z.Visible = false
        h.Visible = true
        K.Visible = H ~= ""
        D.Visible = false
        b(J, {Color = a.StrokeHover}, .12)
        h:CaptureFocus()
        task.defer(F, false)
    end)
    h.FocusLost:Connect(function()
        local c = tonumber(h.Text)
        E = false
        h.Visible = false
        K.Visible = false
        z.Visible = true
        D.Visible = true
        b(J, {Color = a.Stroke}, .2)
        if c then e:Set(c) end
        F(false)
    end)
    O.MouseEnter:Connect(function()
        if not p then b(x, {ImageTransparency = .78, Size = UDim2.fromOffset(34, 34)}, .15) end
    end)
    O.MouseLeave:Connect(function()
        if not p then b(x, {ImageTransparency = .85, Size = UDim2.fromOffset(28, 28)}, .2) end
    end)
    local S = I.snap
    local function M()
        return C - k == 0 and 0 or (e.Value - k) / (C - k)
    end
    local function P(c, d, a)
        a = a or Enum.EasingStyle.Linear
        b(R, {Size = UDim2.new(c, 0, 1, 0)}, d, a)
        b(A, {Position = UDim2.new(c, 0, .5, 0)}, d, a)
        b(x, {Position = UDim2.new(c, 0, .5, 0)}, d, a)
    end
    local function T(a, b)
        P(M(), a, b)
        z.Text = I.format(e.Value) .. H
    end
    local function X(b)
        local a = M()
        local c = math.max(u.AbsoluteSize.X, 1)
        local d = (a >= b and 1 or -1) * (5 / c)
        P(math.clamp(a + d, 0, 1), .22, Enum.EasingStyle.Quint)
        task.delay(.22, function()
            if not p then P(M(), .18, Enum.EasingStyle.Quint) end
        end)
        z.Text = I.format(e.Value) .. H
    end
    local function Y()
        b(A, {Size = UDim2.fromOffset(14, 12)}, .08)
        b(x, {Size = UDim2.fromOffset(32, 32), ImageTransparency = .78}, .12)
        task.delay(.1, function()
            b(A, {Size = UDim2.fromOffset(12, 12)}, .25, Enum.EasingStyle.Quint)
            b(x, {Size = UDim2.fromOffset(28, 28), ImageTransparency = .85}, .25)
        end)
    end
    function e:Set(a, b)
        a = S(tonumber(a) or k)
        if a == e.Value then return end
        local c = M()
        e.Value = a
        if p then T(.05) else X(c) Y() w(Q) end
        if not b then l(d.Callback, a) end
    end
    function e:Get() return e.Value end
    local function V(b)
        local a = u.AbsoluteSize.X
        if a <= 0 then return end
        local c = math.clamp((b - u.AbsolutePosition.X) / a, 0, 1)
        e:Set(k + (C - k) * c)
    end
    O.InputBegan:Connect(function(a)
        if r(a) then
            p = true
            b(A, {Size = UDim2.fromOffset(16, 16)}, .15, Enum.EasingStyle.Back)
            b(x, {Size = UDim2.fromOffset(44, 44), ImageTransparency = .7}, .15)
            V(s().X)
        end
    end)
    self.Window:_listen("Changed", function(a)
        if p and U(a) then V(s().X) end
    end, e)
    self.Window:_listen("Ended", function(a)
        if p and r(a) then
            p = false
            b(A, {Size = UDim2.fromOffset(12, 12)}, .2)
            b(x, {Size = UDim2.fromOffset(28, 28), ImageTransparency = .85}, .2)
            l(d.OnRelease, e.Value)
        end
    end, e)
    e.Value = S(e.Value)
    T(0)
    task.defer(F, true)
    return q(self, d, e, t, "Slider")
end

function k:Dropdown(d)
    local y = "Frame"
    d = n(d, {Title = "Name", Description = "Desc", CurrentOption = "Default", Value = "Default", MultipleOptions = "Multi", Values = "Options"})
    if d.Multi and type(d.Default) ~= "table" and d.Default ~= nil then
        d.Default = {d.Default}
    elseif not d.Multi and type(d.Default) == "table" then
        d.Default = d.Default[1]
    end
    local s = d.Multi == true
    local o = d.Options or {}
    local p, L, x
    d, p, L, x = B(self, d, {}, y)
    p.ClipsDescendants = true
    local G = c("TextButton", {
        Size = UDim2.new(1, 0, 0, x),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
        Parent = p
    })
    local T, U = M(G, d.Name or "Dropdown", d.Desc, 180)
    local r = c(y, {
        AnchorPoint = Vector2.new(1, .5),
        Position = UDim2.new(1, -10, .5, 0),
        Size = UDim2.fromOffset(60, t),
        BackgroundColor3 = a.Surface,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        Parent = G
    })
    g(r, UDim.new(0, 6))
    local V = i(r)
    local H = f{Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -34, 1, 0), TextColor3 = a.Muted, TextSize = 13, TextTruncate = Enum.TextTruncate.None, ClipsDescendants = true, Parent = r}
    local W = ah(r, 1, -6)
    local z, k = f{Size = UDim2.fromOffset(0, t), AutomaticSize = Enum.AutomaticSize.X, TextSize = 13, Visible = false, Parent = r}, ""
    local function X()
        z.Text = k
        if z.TextBounds.X <= 146 then return k end
        local c = utf8.len(k)
        local function d(a)
            if not c then return k:sub(1, a) end
            return k:sub(1, (utf8.offset(k, a + 1) or #k + 1) - 1)
        end
        local a, b = 0, (c or #k) - 1
        while a < b do
            local c = math.ceil((a + b) / 2)
            z.Text = d(c) .. ".."
            if z.TextBounds.X <= 146 then a = c else b = c - 1 end
        end
        return d(a) .. ".."
    end
    local function O(c)
        local a = math.clamp(H.TextBounds.X + 10 + 34, 60, 190)
        N(T, U, a + 20)
        if c then r.Size = UDim2.fromOffset(a, t)
        else b(r, {Size = UDim2.fromOffset(a, t)}, .2) end
    end
    H:GetPropertyChangedSignal"TextBounds":Connect(function() O(false) end)
    local I = c(y, {
        Position = UDim2.new(0, 10, 0, x),
        Size = UDim2.new(1, -20, 0, 0),
        BackgroundTransparency = 1,
        Parent = p
    })
    c("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4), Parent = I})
    local e = {Open = false}
    local h = {}
    local m, A = {}, ""
    local Y = d.SearchAfter or 6
    local P = d.Placeholder or "None"
    local v = c(y, {
        Size = UDim2.new(1, 0, 0, compactOptionHeight),
        BackgroundColor3 = a.Surface,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        LayoutOrder = 0,
        Visible = false,
        Parent = I
    })
    g(v, UDim.new(0, 6))
    local Z = i(v, a.Stroke, 1)
    local C = c("TextBox", {
        Position = UDim2.fromOffset(12, 0),
        Size = UDim2.new(1, -20, 1, 0),
        BackgroundTransparency = 1,
        Text = "",
        PlaceholderText = "Search",
        PlaceholderColor3 = a.Muted,
        TextColor3 = a.Text,
        TextSize = 13,
        FontFace = j.Regular,
        TextXAlignment = Enum.TextXAlignment.Left,
        ClearTextOnFocus = false,
        TextTransparency = 1,
        Parent = v
    })
    local function Q(a)
        return A == "" or string.find(string.lower(tostring(a)), A, 1, true) ~= nil
    end
    if s then
        for b, a in ipairs(d.Default or {}) do h[a] = true end
    elseif d.Default ~= nil then
        h[d.Default] = true
    end
    local function D()
        if s then
            local a = {}
            for c, b in ipairs(o) do if h[b] then table.insert(a, b) end end
            return a
        end
        for b, a in ipairs(o) do if h[a] then return a end end
        return nil
    end
    local function E()
        local c = D()
        if s then
            local a = {}
            for b, c in ipairs(c) do a[b] = tostring(c) end
            k = #a > 0 and table.concat(a, ", ") or P
        else
            k = c ~= nil and tostring(c) or P
        end
        H.Text = X()
        for f, d in pairs(m) do
            local c = h[f] == true
            if d.On ~= c then
                d.On = c
                b(d.Label, {TextColor3 = c and a.Text or a.Muted}, .15)
                if e.Open then
                    b(d.Check, {ImageTransparency = c and 0 or 1}, .15)
                    b(d.CheckScale, {Scale = c and 1 or .6}, c and .3 or .15, c and Enum.EasingStyle.Back or Enum.EasingStyle.Quint)
                end
            end
        end
    end
    local function aa()
        local a = 0
        for c, b in ipairs(o) do if Q(b) then a += 1 end end
        return a
    end
    local function J()
        for a, b in pairs(m) do b.Frame.Visible = Q(a) end
    end
    local function K()
        local a = aa() + (v.Visible and 1 or 0)
        return x + a * (compactOptionHeight + 4) + 8
    end
    local function F(c)
        e.Open = c
        v.Visible = #o > Y
        if not c then A = ""; C.Text = ""; J() end
        b(p, {Size = UDim2.new(1, 0, 0, c and K() or x)}, .3, Enum.EasingStyle.Quint)
        b(v, {BackgroundTransparency = c and 0 or 1}, .2)
        b(Z, {Transparency = c and 0 or 1}, .2)
        b(C, {TextTransparency = c and 0 or 1}, .2)
        W:Set(c)
        b(V, {Color = c and a.StrokeHover or a.Stroke}, .2)
        local function d(d)
            if not d.Stroke then d.Stroke = i(d.Frame, a.Stroke, 1) end
            local e = c and d.On
            b(d.Check, {ImageTransparency = e and 0 or 1}, .18)
            d.CheckScale.Scale = e and 1 or .6
            b(d.Label, {TextTransparency = c and 0 or 1}, .18)
            b(d.Stroke, {Transparency = c and 0 or 1}, .18)
            b(d.Frame, {BackgroundTransparency = c and 0 or 1}, .18)
        end
        if c then
            local a = (e._openGeneration or 0) + 1
            e._openGeneration = a
            task.spawn(function()
                local b = true
                for g, f in ipairs(o) do
                    local c = m[f]
                    if c and c.Frame.Visible then
                        if not b then
                            task.wait(.025)
                            if e._openGeneration ~= a or not e.Open then return end
                        end
                        b = false
                        d(c)
                    end
                end
            end)
        else
            local b = (e._openGeneration or 0) + 1
            e._openGeneration = b
            local a = {}
            for d, c in ipairs(o) do
                local b = m[c]
                if b and b.Frame.Visible then table.insert(a, b) end
            end
            task.spawn(function()
                for c = #a, 1, -1 do
                    d(a[c])
                    if c > 1 then
                        task.wait(.015)
                        if e._openGeneration ~= b or e.Open then return end
                    end
                end
            end)
        end
    end
    local function R()
        local i = {}
        for a, b in ipairs(o) do i[b] = a end
        for a, b in pairs(m) do
            if not i[a] then b.Frame:Destroy(); m[a] = nil end
        end
        for n, e in ipairs(o) do
            local o = m[e]
            if o then o.Frame.LayoutOrder = n; continue end
            local i = c("TextButton", {
                Size = UDim2.new(1, 0, 0, compactOptionHeight),
                BackgroundColor3 = a.Surface,
                BackgroundTransparency = 1,
                Text = "",
                AutoButtonColor = false,
                LayoutOrder = n,
                Parent = I
            })
            g(i, UDim.new(0, 6))
            local j = c("ImageLabel", {
                AnchorPoint = Vector2.new(1, .5),
                Position = UDim2.new(1, -10, .5, 0),
                Size = UDim2.fromOffset(14, 14),
                BackgroundTransparency = 1,
                ImageColor3 = a.Accent,
                ImageTransparency = 1,
                ScaleType = Enum.ScaleType.Fit,
                Parent = i
            })
            u(j, "check")
            local p = c("UIScale", {Scale = .6, Parent = j})
            local k = f{Position = UDim2.fromOffset(12, -1), Size = UDim2.new(1, -36, 1, 0), Text = tostring(e), TextSize = 13, TextColor3 = a.Muted, TextTransparency = 1, Parent = i}
            i.MouseEnter:Connect(function()
                b(k, {TextColor3 = a.Text}, .15)
                local c = m[e]
                if c and c.Stroke then b(c.Stroke, {Color = a.StrokeHover}, .12) end
            end)
            i.MouseLeave:Connect(function()
                b(k, {TextColor3 = h[e] and a.Text or a.Muted}, .2)
                local c = m[e]
                if c and c.Stroke then b(c.Stroke, {Color = a.Stroke}, .2) end
            end)
            i.MouseButton1Click:Connect(function()
                if h[e] then h[e] = nil
                else
                    if not s then h = {} end
                    h[e] = true
                end
                E()
                l(d.Callback, D())
                if not s and h[e] then F(false) end
            end)
            m[e] = {Frame = i, Label = k, Check = j, CheckScale = p, Stroke = nil, On = nil}
        end
        J()
        if e.Open then p.Size = UDim2.new(1, 0, 0, K()) end
    end
    function e:Set(a, b)
        h = {}
        if s then
            for b, a in ipairs(type(a) == "table" and a or {a}) do h[a] = true end
        elseif a ~= nil then
            h[a] = true
        end
        E()
        w(L)
        if not b then l(d.Callback, D()) end
    end
    function e:Get() return D() end
    function e:Refresh(a, b)
        o = a or {}
        if not b then h = {} end
        R()
        E()
        if e.Open then F(true) end
    end
    function e:SetOpen(a) F(a == true) end
    G.MouseButton1Click:Connect(function() F(not e.Open) end)
    C:GetPropertyChangedSignal"Text":Connect(function()
        A = string.lower(C.Text)
        J()
        if e.Open then b(p, {Size = UDim2.new(1, 0, 0, K())}, .2, Enum.EasingStyle.Quint) end
    end)
    R()
    E()
    task.defer(O, true)
    return q(self, d, e, p, "Dropdown")
end

function k:Input(e)
    local k, s, x, t, u
    e, k, s, x, t, u = B(self, e, {Title = "Name", Description = "Desc", PlaceholderText = "Placeholder", CurrentValue = "Default", Value = "Default"}, "Frame", 160, "Input")
    local f = c("Frame", {
        AnchorPoint = Vector2.new(1, .5),
        Position = UDim2.new(1, -10, .5, 0),
        Size = UDim2.fromOffset(170, 30),
        BackgroundColor3 = a.Surface,
        BorderSizePixel = 0,
        Parent = k
    })
    g(f, UDim.new(0, 6))
    local v = i(f)
    local m = e.Icon
    if m then A(f, m, a.Muted, UDim2.new(0, 8, .5, 0)) end
    local o = tonumber(e.MaxLength)
    local function p(a)
        a = tostring(a or "")
        if o and #a > o then return a:sub(1, o) end
        return a
    end
    local d = c("TextBox", {
        Position = UDim2.fromOffset(m and 30 or 8, 0),
        Size = UDim2.new(1, m and -38 or -16, 1, 0),
        BackgroundTransparency = 1,
        Text = p(e.Default),
        PlaceholderText = e.Placeholder or "",
        PlaceholderColor3 = a.Muted,
        TextColor3 = a.Text,
        TextSize = 14,
        FontFace = j.Regular,
        TextXAlignment = Enum.TextXAlignment.Left,
        ClearTextOnFocus = e.ClearOnFocus == true,
        TextTruncate = Enum.TextTruncate.None,
        ClipsDescendants = true,
        Parent = f
    })
    f.ClipsDescendants = true
    local r = false
    local y = (m and 30 or 8) + 8
    local function h(g)
        local h = k.AbsoluteSize.X / self.Window.Scale.Scale
        local c = math.clamp(h - 14 - 110 - 20, 100, 200)
        local i = d.Text
        local e = d.TextBounds.X
        if #i == 0 then e = math.min(d.TextBounds.X, 90) end
        local a = math.clamp(e + y + 12, 90, c) + (r and 8 or 0)
        a = math.min(a, c + 8)
        N(t, u, a + 20)
        if g then f.Size = UDim2.fromOffset(a, 30)
        else b(f, {Size = UDim2.fromOffset(a, 30)}, .18) end
    end
    k:GetPropertyChangedSignal"AbsoluteSize":Connect(function() h(true) end)
    d:GetPropertyChangedSignal"Text":Connect(function()
        local a = p(d.Text)
        if a ~= d.Text then d.Text = a; return end
        h(false)
        if d:IsFocused() then l(e.OnChanged, d.Text) end
    end)
    d:GetPropertyChangedSignal"TextBounds":Connect(function() h(false) end)
    task.defer(h, true)
    d.Focused:Connect(function()
        r = true
        b(v, {Color = a.StrokeHover}, .15)
        h(false)
    end)
    d.FocusLost:Connect(function(c)
        r = false
        b(v, {Color = a.Stroke}, .15)
        h(false)
        if e.Numeric and not tonumber(d.Text) then d.Text = ""; return end
        l(e.Callback, d.Text, c)
    end)
    local n = {}
    function n:Set(a, b)
        d.Text = p(a); w(s)
        if not b then l(e.Callback, d.Text, false) end
    end
    function n:Get() return d.Text end
    function n:SetPlaceholder(a) d.PlaceholderText = tostring(a) end
    return q(self, e, n, k, "Input")
end

function k:Keybind(e)
    local n, o, y, r, s
    e, n, o, y, r, s = B(self, e, {Title = "Name", Description = "Desc", CurrentKeybind = "Default", Value = "Default"}, "Frame", 110, "Keybind")
    e.Default = F(e.Default)
    local u = e.Mode == "Hold"
    local h = c("TextButton", {
        AnchorPoint = Vector2.new(1, .5),
        Position = UDim2.new(1, -10, .5, 0),
        Size = UDim2.fromOffset(44, t),
        BackgroundColor3 = a.Surface,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        ClipsDescendants = true,
        Parent = n
    })
    g(h, UDim.new(0, 6))
    local z = i(h)
    local k = f{Size = UDim2.new(1, 0, 1, 0), TextSize = 13, TextColor3 = a.Muted, TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.None, Parent = h}
    local d = {Value = e.Default, Listening = false, Held = false}
    local function v(c)
        local a = math.max(k.TextBounds.X + 20, m and 44 or 36)
        N(r, s, a + 20)
        if c then h.Size = UDim2.fromOffset(a, t)
        else b(h, {Size = UDim2.fromOffset(a, t)}, .2) end
    end
    k:GetPropertyChangedSignal"TextBounds":Connect(function() v(false) end)
    local function j()
        k.Text = d.Listening and "..." or W(d.Value)
        b(z, {Color = d.Listening and a.StrokeHover or a.Stroke}, .15)
        b(k, {TextColor3 = d.Listening and a.Accent or a.Muted}, .15)
    end
    local function x()
        if d.Held then d.Held = false; l(e.Callback, false) end
    end
    function d:Set(a, b)
        local c = d.Listening
        x()
        a = F(a)
        d.Value = a
        d.Listening = false
        j()
        if not c then w(o) end
        if not b then l(e.OnChanged, a) end
    end
    h.MouseButton1Click:Connect(function()
        d.Listening = not d.Listening
        j()
    end)
    self.Window:_listen("Began", function(a, b)
        if a.UserInputType ~= Enum.UserInputType.Keyboard then return end
        if d.Listening and p:GetFocusedTextBox() then
            d.Listening = false; j(); return
        end
        if d.Listening then
            self.Window._consumedKey = a.KeyCode
            self.Window._consumedAt = os.clock()
            if a.KeyCode == Enum.KeyCode.Escape then
                d.Listening = false; j()
            elseif a.KeyCode == Enum.KeyCode.Backspace or a.KeyCode == Enum.KeyCode.Delete then
                d:Set(nil)
            else
                d:Set(a.KeyCode)
            end
            return
        end
        if b or d.Locked or d.Value == nil or a.KeyCode ~= d.Value then return end
        if u then d.Held = true; l(e.Callback, true)
        else l(e.Callback, a.KeyCode) end
    end, d)
    if u then
        self.Window:_listen("Ended", function(a)
            if a.KeyCode == d.Value then x() end
        end, d)
    end
    j()
    task.defer(v, true)
    function d:Get() return d.Value end
    return q(self, e, d, n, "Keybind", "OnChanged")
end

function k:ColorPicker(h)
    local F, k, G, H = "Default", "Frame", "TextButton", "UIGradient"
    local m, K, v
    h, m, K, v = B(self, h, {Title = "Name", Description = "Desc", Color = F, CurrentValue = F, Value = F}, k)
    m.ClipsDescendants = true
    local A = c(G, {Size = UDim2.new(1, 0, 0, v), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Parent = m})
    M(A, h.Name or "Color", h.Desc, 90)
    local C = c(k, {
        AnchorPoint = Vector2.new(1, .5),
        Position = UDim2.new(1, -34, .5, 0),
        Size = UDim2.fromOffset(36, 20),
        BorderSizePixel = 0,
        Parent = A
    })
    C:SetAttribute("NexoraNoTheme", true)
    g(C, UDim.new(0, 6))
    i(C, a.Stroke)
    local S = ah(A, 1, -12)
    local n = c(k, {
        Position = UDim2.fromOffset(14, v + 2),
        Size = UDim2.new(1, -28, 0, 156),
        BackgroundTransparency = 1,
        Visible = false,
        Parent = m
    })
    local e = c(G, {
        Size = UDim2.new(1, -30, 0, 110),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        ClipsDescendants = true,
        Parent = n
    })
    g(e, UDim.new(0, 6))
    local T = c(H, {Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(1, 0, 0)), Parent = e})
    local V = c(k, {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Parent = e})
    c(H, {
        Transparency = NumberSequence.new{
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(1, 0)
        },
        Rotation = 90,
        Parent = V
    })
    local x = c(k, {
        AnchorPoint = Vector2.new(.5, .5),
        Size = UDim2.fromOffset(10, 10),
        BackgroundTransparency = 1,
        ZIndex = 3,
        Parent = e
    })
    g(x, UDim.new(1, 0))
    i(x, Color3.new(1, 1, 1), 0, 2)
    local o = c(G, {
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, 0, 0, 0),
        Size = UDim2.fromOffset(14, 110),
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        Parent = n
    })
    g(o, UDim.new(0, 6))
    c(H, {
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
        Parent = o
    })
    local y = c(k, {
        AnchorPoint = Vector2.new(.5, .5),
        Position = UDim2.new(.5, 0, 0, 0),
        Size = UDim2.fromOffset(18, 5),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0,
        ZIndex = 3,
        Parent = o
    })
    g(y, UDim.new(1, 0))
    i(y, a.AccentDark, .4)
    local I = c(k, {
        Position = UDim2.fromOffset(6, 122),
        Size = UDim2.fromOffset(118, 28),
        BackgroundColor3 = a.Surface,
        BorderSizePixel = 0,
        Parent = n
    })
    g(I, UDim.new(0, 6))
    local L = i(I)
    local p = c("TextBox", {
        Position = UDim2.fromOffset(14, 0),
        Size = UDim2.new(1, -24, 1, 0),
        BackgroundTransparency = 1,
        Text = "",
        TextTruncate = Enum.TextTruncate.None,
        ClipsDescendants = false,
        TextColor3 = a.Text,
        TextSize = 13,
        FontFace = j.Regular,
        TextXAlignment = Enum.TextXAlignment.Left,
        ClearTextOnFocus = false,
        Parent = I
    })
    local W = f{Position = UDim2.fromOffset(134, 122), Size = UDim2.new(1, -134, 0, 28), TextXAlignment = Enum.TextXAlignment.Right, TextSize = 13, FontFace = j.Regular, TextColor3 = a.Muted, Parent = n}
    local d = {Open = false}
    local t = h.Default
    if type(t) == "string" then
        local a, b = pcall(Color3.fromHex, t)
        t = a and b or nil
    end
    if typeof(t) ~= "Color3" then t = a.Accent end
    local z, D, E = Color3.toHSV(t)
    local u
    local function N(a)
        return string.format("#%02X%02X%02X", math.floor(a.R * 255 + .5), math.floor(a.G * 255 + .5), math.floor(a.B * 255 + .5))
    end
    local function O(c)
        local a = Color3.fromHSV(z, D, E)
        d.Value = a
        C.BackgroundColor3 = a
        T.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromHSV(z, 1, 1))
        b(x, {Position = UDim2.fromScale(D, 1 - E)}, c, Enum.EasingStyle.Linear)
        b(y, {Position = UDim2.new(.5, 0, z, 0)}, c, Enum.EasingStyle.Linear)
        if not p:IsFocused() then p.Text = N(a) end
        W.Text = string.format("RGB %d, %d, %d", math.floor(a.R * 255 + .5), math.floor(a.G * 255 + .5), math.floor(a.B * 255 + .5))
    end
    local function J(a, b)
        O(a)
        if not b then l(h.Callback, d.Value) end
    end
    function d:Set(a, b)
        if type(a) == "string" then
            local b, c = pcall(Color3.fromHex, a)
            a = b and c or nil
        end
        if typeof(a) ~= "Color3" then
            warn"[Nexora] ColorPicker:Set expects a Color3 or hex string"
            return
        end
        z, D, E = Color3.toHSV(a)
        J(.25, b)
        w(K)
    end
    function d:Get() return d.Value end
    local function P(a)
        d.Open = a
        b(m, {Size = UDim2.new(1, 0, 0, a and v + 168 or v)}, .35, Enum.EasingStyle.Quint)
        S:Set(a)
        if a then n.Visible = true
        else
            task.delay(.35, function()
                if not d.Open then n.Visible = false end
            end)
        end
    end
    function d:SetOpen(a) P(a == true) end
    A.MouseButton1Click:Connect(function() P(not d.Open) end)
    local function Q(a)
        D = math.clamp((a.X - e.AbsolutePosition.X) / e.AbsoluteSize.X, 0, 1)
        E = 1 - math.clamp((a.Y - e.AbsolutePosition.Y) / e.AbsoluteSize.Y, 0, 1)
        J(.04)
    end
    local function R(a)
        z = math.clamp((a.Y - o.AbsolutePosition.Y) / o.AbsoluteSize.Y, 0, .999)
        J(.04)
    end
    e.InputBegan:Connect(function(a)
        if r(a) then
            u = "sv"
            b(x, {Size = UDim2.fromOffset(14, 14)}, .15, Enum.EasingStyle.Back)
            Q(s())
        end
    end)
    o.InputBegan:Connect(function(a)
        if r(a) then
            u = "hue"
            b(y, {Size = UDim2.fromOffset(20, 7)}, .15, Enum.EasingStyle.Back)
            R(s())
        end
    end)
    self.Window:_listen("Changed", function(b)
        if not u or not U(b) then return end
        local a = s()
        if u == "sv" then Q(a) else R(a) end
    end, d)
    self.Window:_listen("Ended", function(a)
        if u and r(a) then
            u = nil
            b(x, {Size = UDim2.fromOffset(10, 10)}, .2)
            b(y, {Size = UDim2.fromOffset(18, 5)}, .2)
        end
    end, d)
    p.Focused:Connect(function() b(L, {Color = a.StrokeHover}, .15) end)
    p.FocusLost:Connect(function()
        b(L, {Color = a.Stroke}, .15)
        local c, e, f = p.Text:match"^%s*#?(%x%x)(%x%x)(%x%x)%s*$"
        if c then
            d:Set(Color3.fromRGB(tonumber(c, 16), tonumber(e, 16), tonumber(f, 16)))
        else
            p.Text = N(d.Value)
        end
    end)
    O(0)
    return q(self, h, d, m, "ColorPicker")
end

function k:Stepper(e)
    local n, s, I, u, v
    e, n, s, I, u, v = B(self, e, {Title = "Name", Description = "Desc", CurrentValue = "Default", Value = "Default", Increment = "Step"}, "Frame", 150, "Stepper")
    local k = math.min(e.Min or 0, e.Max or 100)
    local o = math.max(e.Min or 0, e.Max or 100)
    local x = e.Step or 1
    local J = e.Suffix or ""
    local y = ai(k, o, x)
    local h = c("Frame", {
        AnchorPoint = Vector2.new(1, .5),
        Position = UDim2.new(1, -10, .5, 0),
        Size = UDim2.fromOffset(0, t),
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundColor3 = a.Surface,
        BorderSizePixel = 0,
        Parent = n
    })
    g(h, UDim.new(0, 6))
    local z = i(h)
    c("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center, Parent = h})
    local function A(e, f)
        local d = c("TextButton", {
            Size = UDim2.fromOffset(t, t),
            BackgroundTransparency = 1,
            Text = e,
            TextColor3 = a.Muted,
            TextSize = 18,
            FontFace = j.Medium,
            AutoButtonColor = false,
            LayoutOrder = f,
            Parent = h
        })
        d.MouseEnter:Connect(function() b(d, {TextColor3 = a.Accent}, .12) end)
        d.MouseLeave:Connect(function() b(d, {TextColor3 = a.Muted}, .2) end)
        return d
    end
    local C = A("−", 1)
    local m = f{Size = UDim2.new(0, 30, 1, 0), TextSize = 13, TextColor3 = a.Accent, TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.None, LayoutOrder = 2, Parent = h}
    local D = A("+", 3)
    local function E(c)
        local a = math.max(m.TextBounds.X + 12, 30)
        if c then m.Size = UDim2.new(0, a, 1, 0)
        else b(m, {Size = UDim2.new(0, a, 1, 0)}, .2) end
    end
    m:GetPropertyChangedSignal"TextBounds":Connect(function() E(false) end)
    h:GetPropertyChangedSignal"AbsoluteSize":Connect(function()
        N(u, v, h.AbsoluteSize.X / self.Window.Scale.Scale + 20)
    end)
    local d = {Value = math.clamp(e.Default or k, k, o)}
    local K, p = y.snap, false
    local function F()
        m.Text = y.format(d.Value) .. J
        b(C, {TextTransparency = d.Value <= k and .6 or 0}, .15)
        b(D, {TextTransparency = d.Value >= o and .6 or 0}, .15)
    end
    function d:Set(a, b)
        a = K(tonumber(a) or k)
        if a == d.Value then return end
        d.Value = a
        F()
        if not p then w(s) end
        if not b then l(e.Callback, a) end
    end
    function d:Get() return d.Value end
    local function G(c)
        p = true
        d:Set(d.Value + c * x)
        p = false
        b(z, {Color = a.StrokeHover}, .08)
        task.delay(.12, function() b(z, {Color = a.Stroke}, .2) end)
    end
    local L, M = .4, .07
    local function H(a, e)
        local c, b = 0, false
        a.InputBegan:Connect(function(f)
            if not r(f) then return end
            c += 1
            local g = c
            b = true
            G(e)
            task.delay(L, function()
                while b and c == g and not d.Locked and not d._destroyed and a.Parent do
                    G(e)
                    task.wait(M)
                end
            end)
        end)
        a.InputEnded:Connect(function(a) if r(a) then b = false end end)
        a.MouseLeave:Connect(function() b = false end)
    end
    H(C, -1)
    H(D, 1)
    F()
    task.defer(E, true)
    return q(self, e, d, n, "Stepper")
end

function k:Progress(d)
    d = n(d, {Title = "Name", Description = "Desc", CurrentValue = "Default", Value = "Default"})
    local h, s = G(self, "Frame", d.Desc and y + 10 or defaultCardHeight + 10, d)
    L(h, s)
    local i = d.Desc and (y - 38) / 2 - 2 or 12
    f{Name = "Title", Position = UDim2.fromOffset(14, i), Size = UDim2.new(1, -110, 0, 18), Text = d.Name or "Progress", Parent = h}
    if d.Desc then
        f{Name = "Desc", Position = UDim2.fromOffset(14, i + 20), Size = UDim2.new(1, -110, 0, 17), Text = d.Desc, TextSize = 13, FontFace = j.Regular, TextColor3 = a.Muted, Parent = h}
    end
    local m = f{AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, i), Size = UDim2.fromOffset(90, 18), TextXAlignment = Enum.TextXAlignment.Right, TextSize = 13, TextColor3 = a.Accent, Parent = h}
    local o = c("Frame", {
        Position = UDim2.new(0, 14, 1, -16),
        Size = UDim2.new(1, -28, 0, 5),
        BackgroundColor3 = a.Surface3,
        BorderSizePixel = 0,
        Parent = h
    })
    g(o, UDim.new(1, 0))
    local k = c("Frame", {Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = d.Color or a.Accent, BorderSizePixel = 0, Parent = o})
    g(k, UDim.new(1, 0))
    local e = {Value = math.clamp(d.Default or 0, 0, 1)}
    local p = d.Format
    local function r(c)
        local a = e.Value
        b(k, {Size = UDim2.new(a, 0, 1, 0)}, c, Enum.EasingStyle.Quint)
        if type(p) == "function" then m.Text = tostring(p(a))
        else m.Text = string.format("%d%%", math.floor(a * 100 + .5)) end
    end
    function e:Set(a, b)
        a = math.clamp(tonumber(a) or 0, 0, 1)
        if a == e.Value then return end
        e.Value = a
        r(.35)
        if not b then l(d.Callback, a) end
    end
    function e:Get() return e.Value end
    function e:SetColor(a) k.BackgroundColor3 = a end
    r(0)
    return q(self, d, e, h, "Progress")
end

function k:ConfigManager(d)
    d = n(d, {})
    local window = self.Window
    if window._configManager then return window._configManager end
    local manager = {}
    window._configManager = manager
    self:Section(d.Name or "Configs")
    local configNameInput = self:Input{
        Name = "Config name",
        Placeholder = window.ConfigName,
        Callback = function(configName, enterPressed)
            if enterPressed and #configName > 0 then manager:Save(configName) end
        end
    }
    local configDropdown = self:Dropdown{
        Name = "Saved configs",
        Options = window:ListConfigs(),
        Default = window.ConfigName,
        Callback = function(configName)
            if configName then configNameInput:Set(configName, true) end
        end
    }
    window._configStatusLabel = self:Label{Name = "Profile status", Text = "No saved profile"}
    window:_updateConfigStatus()

    function manager:Refresh()
        configDropdown:Refresh(window:ListConfigs(), true)
        window:_updateConfigStatus()
    end

    function manager:Save(configName)
        configName = configName or configDropdown:Get() or window.ConfigName
        local success, saveError = window:SaveConfig(configName)
        manager:Refresh()
        if success then configDropdown:Set(window.ConfigName, true) end
        window:Notify{
            Title = success and "Config saved" or "Save failed",
            Content = success and window.ConfigName or tostring(saveError),
            Type = success and "Success" or "Error",
            Duration = 3
        }
        return success, saveError
    end

    local function loadConfig(configName)
        local success, loadError = window:LoadConfig(configName)
        if success then
            configNameInput:Set(window.ConfigName, true)
            configDropdown:Set(window.ConfigName, true)
        end
        window:_updateConfigStatus()
        window:Notify{
            Title = success and "Config loaded" or "Load failed",
            Content = success and window.ConfigName or tostring(loadError),
            Type = success and "Success" or "Error",
            Duration = 3
        }
        return success, loadError
    end

    function manager:Load(configName)
        configName = configName or configDropdown:Get()
        if not configName then return false, "no config selected" end
        if window:IsConfigDirty() then
            window:Confirm{
                Title = "Discard unsaved changes?",
                Content = "Loading " .. configName .. " will replace your unsaved changes.",
                Icon = "folder-open",
                ConfirmText = "Load",
                Callback = function() loadConfig(configName) end
            }
            return true
        end
        return loadConfig(configName)
    end

    function manager:Delete(configName)
        configName = configName or configDropdown:Get()
        if not configName then return false, "no config selected" end
        local success, deleteError = window:DeleteConfig(configName)
        manager:Refresh()
        window:Notify{
            Title = success and "Config deleted" or "Delete failed",
            Content = success and configName or tostring(deleteError),
            Type = success and "Info" or "Error",
            Duration = 3
        }
        return success, deleteError
    end

    function manager:Export()
        return window:ExportConfig()
    end

    function manager:Import(configJson, suppressCallbacks)
        local success, importError = window:ImportConfig(configJson, suppressCallbacks)
        if success then manager:Refresh() end
        return success, importError
    end

    self:Button{
        Name = "Save",
        Desc = "Writes every flagged element to the selected profile",
        Icon = "save",
        Style = "Primary",
        Callback = function()
            local configName = configNameInput:Get()
            manager:Save(#configName > 0 and configName or nil)
        end
    }
    self:Button{
        Name = "Load",
        Icon = "folder-open",
        Callback = function() manager:Load() end
    }
    self:Button{
        Name = "Delete",
        Icon = "trash-2",
        Callback = function()
            local configName = configDropdown:Get()
            if not configName then return end
            window:Confirm{
                Title = "Delete config",
                Content = "Remove " .. configName .. "? This cannot be undone.",
                Icon = "trash-2",
                ConfirmText = "Delete",
                Callback = function() manager:Delete(configName) end
            }
        end
    }
    self:Toggle{
        Name = "Auto save",
        Desc = "Save whenever a flagged element changes",
        Default = window._autoSaveEnabled,
        Callback = function(enabled) window:SetAutoSave(enabled) end
    }
    return manager
end

function k:ThemePicker(a)
    a = n(a, {Title = "Name", Description = "Desc"})
    local b = a.Callback
    return self:Dropdown{
        Name = a.Name or "Theme",
        Desc = a.Desc,
        Options = e:GetThemes(),
        Default = e.ThemeName,
        Flag = a.Flag,
        Callback = function(a)
            if a then e:SetTheme(a) end
            l(b, a)
        end
    }
end

local aw = {Select = true}

function k:Select()
    self.Window:SelectTab(self)
end

for a, b in pairs(table.clone(k)) do
    if type(b) == "function" and a:sub(1, 1) ~= "_" and a:sub(1, 6) ~= "Create" and not aw[a] then
        k["Create" .. a] = b
    end
end

local function ax()
    local a
    pcall(function()
        if typeof(identifyexecutor) == "function" then a = (identifyexecutor())
        elseif typeof(getexecutorname) == "function" then a = getexecutorname() end
    end)
    if type(a) == "string" and #a > 0 then return a end
    return runService:IsStudio() and "Studio" or "Unknown"
end

local function ay()
    local b, a = pcall(function()
        return game:GetService"MarketplaceService":GetProductInfo(game.PlaceId)
    end)
    if b and type(a) == "table" and a.Name then return a.Name end
    return "Unknown game"
end

local az = {
    US = "United States", GB = "United Kingdom", DE = "Germany", FR = "France",
    NL = "Netherlands", SG = "Singapore", JP = "Japan", AU = "Australia",
    BR = "Brazil", IN = "India", HK = "Hong Kong", CA = "Canada"
}

local function aA(a)
    task.spawn(function()
        local b = request or http_request or syn and syn.request or http and http.request
        local c
        if type(b) == "function" then
            pcall(function()
                local a = b{Url = "https://ipinfo.io/json", Method = "GET"}
                local d = type(a) == "table" and (a.Body or a.body) or nil
                if type(d) == "string" then
                    local a = httpService:JSONDecode(d)
                    if type(a) == "table" and a.country then
                        local b = az[a.country] or a.country
                        c = a.city and a.city .. ", " .. b or b
                    end
                end
            end)
        end
        a(c or "Unavailable")
    end)
end

local aB = {Info = accentColorKey, Success = "Success", Warning = "Warning", Error = "Error"}

local h = {}
h.__index = h

local offlineTranslations = {
    Spanish = {
        ["Quick settings"] = "Ajustes rápidos",
        Theme = "Tema",
        Language = "Idioma",
        Done = "Listo",
        Home = "Inicio",
        Settings = "Configuración",
        Profiles = "Perfiles",
        ["JSON import and export"] = "Importar y exportar JSON",
        ["Export JSON"] = "Exportar JSON",
        ["Import JSON"] = "Importar JSON",
        Search = "Buscar",
        ["Search tabs and controls"] = "Buscar pestañas y controles",
    },
    French = {
        ["Quick settings"] = "Réglages rapides",
        Theme = "Thème",
        Language = "Langue",
        Done = "Terminé",
        Home = "Accueil",
        Settings = "Paramètres",
        Profiles = "Profils",
        ["JSON import and export"] = "Importer et exporter JSON",
        ["Export JSON"] = "Exporter JSON",
        ["Import JSON"] = "Importer JSON",
        Search = "Rechercher",
        ["Search tabs and controls"] = "Rechercher des onglets et contrôles",
    },
    Portuguese = {
        ["Quick settings"] = "Configurações rápidas",
        Theme = "Tema",
        Language = "Idioma",
        Done = "Concluído",
        Home = "Início",
        Settings = "Configurações",
        Profiles = "Perfis",
        ["JSON import and export"] = "Importar e exportar JSON",
        ["Export JSON"] = "Exportar JSON",
        ["Import JSON"] = "Importar JSON",
        Search = "Pesquisar",
        ["Search tabs and controls"] = "Pesquisar abas e controles",
    },
    Japanese = {
        ["Quick settings"] = "クイック設定",
        Theme = "テーマ",
        Language = "言語",
        Done = "完了",
        Home = "ホーム",
        Settings = "設定",
        Profiles = "プロフィール",
        ["JSON import and export"] = "JSONのインポートとエクスポート",
        ["Export JSON"] = "JSONをエクスポート",
        ["Import JSON"] = "JSONをインポート",
        Search = "検索",
        ["Search tabs and controls"] = "タブとコントロールを検索",
    },
    Korean = {
        ["Quick settings"] = "빠른 설정",
        Theme = "테마",
        Language = "언어",
        Done = "완료",
        Home = "홈",
        Settings = "설정",
        Profiles = "프로필",
        ["JSON import and export"] = "JSON 가져오기 및 내보내기",
        ["Export JSON"] = "JSON 내보내기",
        ["Import JSON"] = "JSON 가져오기",
        Search = "검색",
        ["Search tabs and controls"] = "탭 및 컨트롤 검색",
    },
}

local function getOfflineTranslationMap(configured, language)
    if type(configured) == "table" then
        local languageMap = configured[language]
        if type(languageMap) == "table" then return languageMap end
        for _, value in pairs(configured) do
            if type(value) == "string" then return configured end
        end
    end
    return offlineTranslations[language] or {}
end

function e.Window(ac, k)
    local H, q, I, M, J, B = "NexoraUI", "Frame", "CanvasGroup", "UIListLayout", "AbsoluteSize", "table"
    k = n(k, {Name = "Title", LoadingSubtitle = "Subtitle", ToggleUIKeybind = "Keybind"})
    if k.Theme ~= nil then e:SetTheme(k.Theme) end
    local languageOptions = {}
    if type(k.LanguageOptions) == "table" then
        for _, language in ipairs(k.LanguageOptions) do
            if type(language) == "string" and language ~= "" then
                table.insert(languageOptions, language)
            end
        end
    end
    if #languageOptions == 0 then
        languageOptions = {"English", "Spanish", "French", "Portuguese", "Japanese", "Korean"}
    end
    local sourceLanguage = type(k.SourceLanguage) == "string" and k.SourceLanguage ~= ""
        and k.SourceLanguage or "English"
    if not table.find(languageOptions, sourceLanguage) then
        table.insert(languageOptions, 1, sourceLanguage)
    end
    local language = type(k.Language) == "string" and k.Language ~= "" and k.Language or languageOptions[1]
    if not table.find(languageOptions, language) then
        table.insert(languageOptions, language)
    end
    local translationProvider = k.TranslationProvider
    if k.TranslationProvider ~= nil and type(k.TranslationProvider) ~= "function" then
        warn("[Nexora] TranslationProvider must be a function and will be ignored")
    end
    if k.TranslationRemote ~= nil
        and (typeof(k.TranslationRemote) ~= "Instance" or not k.TranslationRemote:IsA("RemoteFunction")) then
        warn("[Nexora] TranslationRemote must be a RemoteFunction and will be ignored")
    end
    if type(translationProvider) ~= "function"
        and typeof(k.TranslationRemote) == "Instance"
        and k.TranslationRemote:IsA("RemoteFunction") then
        local translationRemote = k.TranslationRemote
        translationProvider = function(texts, targetLanguage)
            return translationRemote:InvokeServer(targetLanguage, texts)
        end
    end
    local V = UDim2.fromOffset(620, 380)
    local N = F(k.Keybind) or Enum.KeyCode.LeftShift
    local d = setmetatable({
        Tabs = {},
        Flags = {},
        CurrentTab = nil,
        Open = true,
        Keybind = N,
        Language = language,
        LanguageOptions = languageOptions,
        _sourceLanguage = sourceLanguage,
        _translationProvider = translationProvider,
        _languageChangedCallback = k.OnLanguageChanged,
        _offlineTranslations = k.OfflineTranslations,
        _translationCache = {},
        _translationInFlight = {},
        _translationRecords = setmetatable({}, {__mode = "k"}),
        _connections = {},
        _controls = {},
        _searchControls = {},
        _searchQuery = "",
        _configBaselineSet = false,
        _configHasSavedProfile = false,
        _configDirty = false,
        _applyingConfig = false,
        _inputListeners = {Began = {}, Changed = {}, Ended = {}, Render = {}},
        _frameSteps = {},
        _destroyed = false
    }, h)
    local function C(a)
        return function(...)
            for b, a in ipairs(d._inputListeners[a]) do a(...) end
        end
    end
    local X = C"Render"
    table.insert(d._connections, runService.RenderStepped:Connect(function(a)
        X(a)
        for c, b in ipairs(d._frameSteps) do b(a) end
    end))
    table.insert(d._connections, p.InputBegan:Connect(C"Began"))
    table.insert(d._connections, p.InputChanged:Connect(C"Changed"))
    table.insert(d._connections, p.InputEnded:Connect(C"Ended"))
    local s = c("ScreenGui", {
        Name = k.Name or H,
        IgnoreGuiInset = true,
        ResetOnSpawn = false,
        DisplayOrder = 999,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    })
    d.Gui = s
    local y = c(q, {
        Name = "Window",
        AnchorPoint = Vector2.new(.5, .5),
        Position = UDim2.fromScale(.5, .5),
        Size = V,
        BackgroundTransparency = 1,
        Parent = s
    })
    d.Root = y
    local O = c("UIScale", {Parent = y})
    d.Scale = O
    local P = c("ImageLabel", {
        Position = UDim2.fromOffset(-25, -25),
        Size = UDim2.new(1, 50, 1, 50),
        BackgroundTransparency = 1,
        Image = v.Shadow,
        ImageColor3 = Color3.new(0, 0, 0),
        ImageTransparency = .6,
        ScaleType = Enum.ScaleType.Slice,
        SliceCenter = Rect.new(49, 49, 450, 450),
        Parent = y
    })
    d.Shadow = P
    local l = c(I, {
        Name = "Body",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = a.Background,
        BackgroundTransparency = uiTransparency,
        BorderSizePixel = 0,
        Parent = y
    })
    d.Body = l
    g(l, UDim.new(0, 10))
    d.BodyStroke = i(l, a.Stroke)
    T(l)
    z(l, UDim2.fromOffset(500, 180), UDim2.new(.5, 0, 1, 8), .86, 270)
    z(l, UDim2.fromOffset(130, 60), UDim2.new(0, -10, 1, -10), .75, 90)
    z(l, UDim2.fromOffset(520, 240), UDim2.new(1, -14, 0, 10), .92, 90)
    local D = c(q, {Name = "Sidebar", Size = UDim2.new(0, 170, 1, 0), BackgroundTransparency = 1, Parent = l})
    c(q, {
        Position = UDim2.new(0, 170, 0, 28),
        Size = UDim2.new(0, 1, 1, -56),
        BackgroundColor3 = a.Stroke,
        BorderSizePixel = 0,
        Parent = l
    })
    local K = c(q, {Name = "Header", Size = UDim2.new(1, 0, 0, 72), BackgroundTransparency = 1, Parent = D})
    local Q = c("ImageLabel", {
        Position = UDim2.fromOffset(22, 27),
        Size = UDim2.fromOffset(30, 28),
        BackgroundTransparency = 1,
        Image = "",
        ImageColor3 = a.Accent,
        ScaleType = Enum.ScaleType.Fit,
        Parent = K
    })
    u(Q, k.Icon or v.Logo)
    d._logo = Q
    d._titleLabel = f{Position = UDim2.fromOffset(60, 25), Size = UDim2.new(1, -70, 0, 20), Text = k.Title or "Nexora", TextSize = 20, Parent = K}
    d._subtitleLabel = f{Position = UDim2.fromOffset(60, 45), Size = UDim2.new(1, -70, 0, 14), Text = k.Subtitle or "", TextSize = 13, FontFace = j.Regular, TextColor3 = a.Muted, Parent = K}
    local searchBox = c("TextBox", {
        Name = "Search",
        Position = UDim2.fromOffset(12, 78),
        Size = UDim2.new(1, -24, 0, 30),
        BackgroundColor3 = a.Surface,
        BorderSizePixel = 0,
        Text = "",
        PlaceholderText = "Search tabs and controls",
        PlaceholderColor3 = a.Muted,
        TextColor3 = a.Text,
        TextSize = 13,
        FontFace = j.Regular,
        TextXAlignment = Enum.TextXAlignment.Left,
        ClearTextOnFocus = false,
        Parent = D
    })
    g(searchBox, UDim.new(0, 7))
    i(searchBox)
    o(searchBox, 10, 10)
    d._searchBox = searchBox
    searchBox:GetPropertyChangedSignal("Text"):Connect(function()
        d:_applySearch(searchBox.Text)
    end)
    local t = c("ScrollingFrame", {
        Name = "Tabs",
        Position = UDim2.fromOffset(0, 116),
        Size = UDim2.new(1, 0, 1, -152),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 0,
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.new(),
        Parent = D
    })
    d.TabList = t
    if m then t:SetAttribute("NoDrag", true) end
    o(t, 16, 16, 4, 4)
    c(M, {SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4), Parent = t})
    local E = c(q, {
        AnchorPoint = Vector2.new(0, .5),
        Position = UDim2.fromOffset(6, 0),
        Size = UDim2.fromOffset(3, 18),
        BackgroundColor3 = a.Accent,
        BorderSizePixel = 0,
        Visible = false,
        ZIndex = 2,
        Parent = D
    })
    g(E, UDim.new(1, 0))
    d.Indicator = E
    local R = t.CanvasPosition.Y
    table.insert(d._frameSteps, function()
        local b = t.CanvasPosition.Y
        if b == R or not d.CurrentTab or not d._introDone then return end
        R = b
        local a = d:_indicatorY(d.CurrentTab)
        local c = t.Position.Y.Offset
        local e = c + t.AbsoluteSize.Y / d.Scale.Scale
        E.Visible = a > c and a < e
        E.Position = UDim2.fromOffset(6, a)
    end)
    local S = c(q, {
        Position = UDim2.new(0, 22, 1, -36),
        Size = UDim2.new(1, -44, 0, 22),
        BackgroundTransparency = 1,
        Visible = false,
        Parent = D
    })
    local x = c(q, {
        Size = UDim2.fromOffset(0, 22),
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundColor3 = a.Surface,
        BorderSizePixel = 0,
        Parent = S
    })
    g(x, UDim.new(0, 5))
    i(x)
    o(x, 7, 7)
    local Y = f{Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Text = W(N), TextSize = 11, TextColor3 = a.Muted, TextTruncate = Enum.TextTruncate.None, Parent = x}
    d._keyChipLabel = Y
    local Z = f{Size = UDim2.new(1, 0, 1, 0), Text = m and "or tap the pill" or "to hide", TextSize = 12, FontFace = j.Regular, TextColor3 = a.Muted, Parent = S}
    local function U()
        Z.Position = UDim2.fromOffset(x.AbsoluteSize.X / d.Scale.Scale + 8, 0)
    end
    x:GetPropertyChangedSignal(J):Connect(U)
    task.defer(U)
    local G = c(q, {
        Name = "Content",
        Position = UDim2.fromOffset(171, 0),
        Size = UDim2.new(1, -171, 1, 0),
        BackgroundTransparency = 1,
        ClipsDescendants = true,
        Parent = l
    })
    d.Content = G
    d._searchEmptyLabel = f{
        AnchorPoint = Vector2.new(.5, .5),
        Position = UDim2.fromScale(.5, .5),
        Size = UDim2.new(1, -48, 0, 24),
        Text = "",
        TextColor3 = a.Muted,
        TextXAlignment = Enum.TextXAlignment.Center,
        Visible = false,
        ZIndex = 5,
        Parent = G
    }
    d._outLayer = c(I, {Name = "TransitionOut", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 2, Parent = G})
    d._inLayer = c(I, {Name = "TransitionIn", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 3, Parent = G})
    local w = c("TextButton", {
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -14, 0, 14),
        Size = UDim2.fromOffset(34, 34),
        BackgroundColor3 = a.Surface2,
        BackgroundTransparency = 1,
        Text = "×",
        TextColor3 = a.Muted,
        TextSize = 28,
        FontFace = j.Bold,
        AutoButtonColor = false,
        ZIndex = 5,
        Parent = G
    })
    o(w, 0, 0, 1, 0)
    g(w, UDim.new(0, 8))
    w.MouseEnter:Connect(function() b(w, {BackgroundTransparency = 0, TextColor3 = a.Text}, .15) end)
    w.MouseLeave:Connect(function() b(w, {BackgroundTransparency = 1, TextColor3 = a.Muted}, .2) end)
    w.MouseButton1Click:Connect(function() d:Toggle(false) end)
    if k.Settings ~= false then
        local settingsButton = c("TextButton", {
            Name = "SettingsButton",
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, -54, 0, 14),
            Size = UDim2.fromOffset(34, 34),
            BackgroundColor3 = a.Surface2,
            BackgroundTransparency = 1,
            Text = "",
            AutoButtonColor = false,
            ZIndex = 5,
            Parent = G
        })
        g(settingsButton, UDim.new(0, 8))
        local settingsStroke = i(settingsButton, a.Stroke, 1)
        local settingsIcon = c("ImageLabel", {
            AnchorPoint = Vector2.new(.5, .5),
            Position = UDim2.fromScale(.5, .5),
            Size = UDim2.fromOffset(18, 18),
            BackgroundTransparency = 1,
            ImageColor3 = a.Muted,
            ZIndex = 6,
            Parent = settingsButton
        })
        u(settingsIcon, "settings")
        settingsButton.MouseEnter:Connect(function()
            b(settingsButton, {BackgroundTransparency = 0, TextColor3 = a.Text}, .15)
            b(settingsStroke, {Transparency = 0}, .15)
            b(settingsIcon, {ImageColor3 = a.Text}, .15)
        end)
        settingsButton.MouseLeave:Connect(function()
            b(settingsButton, {BackgroundTransparency = 1}, .2)
            b(settingsStroke, {Transparency = 1}, .2)
            b(settingsIcon, {ImageColor3 = a.Muted}, .2)
        end)
        settingsButton.MouseButton1Click:Connect(function()
            if d._quickSettingsDialog then
                d._quickSettingsDialog.Close()
                d._quickSettingsDialog = nil
                return
            end

            local fallback = getOfflineTranslationMap(d._offlineTranslations, d.Language)
            local dialog
            dialog = d:Dialog{
                Title = "Quick settings",
                Width = 352,
                ContentHeight = 112,
                CloseOnBackdrop = true,
                ContentBuilder = function(contentFrame)
                    c(M, {
                        SortOrder = Enum.SortOrder.LayoutOrder,
                        Padding = UDim.new(0, 8),
                        Parent = contentFrame
                    })
                    local dropdownContext = setmetatable({
                        Window = d,
                        List = contentFrame,
                        _order = 0,
                    }, controlMethods)
                    local themeControl
                    themeControl = dropdownContext:ThemePicker{
                        Name = fallback.Theme or "Theme",
                        Callback = function(themeName)
                            if not themeName then
                                themeControl:Set(e.ThemeName, true)
                            end
                        end,
                    }
                    local languageControl
                    languageControl = dropdownContext:Dropdown{
                        Name = fallback.Language or "Language",
                        Options = d.LanguageOptions,
                        Default = d.Language,
                        SearchAfter = 6,
                        Callback = function(language)
                            if language then
                                d:SetLanguage(language)
                            else
                                languageControl:Set(d.Language, true)
                            end
                        end,
                    }
                    themeControl._frame:SetAttribute("NexoraNoTranslate", true)
                    languageControl._frame:SetAttribute("NexoraNoTranslate", true)
                    d:_unregisterSearchControl(themeControl)
                    d:_unregisterSearchControl(languageControl)
                    themeControl._searchEntry = nil
                    languageControl._searchEntry = nil
                    d._quickSettingsThemeControl = themeControl
                    d._quickSettingsLanguageControl = languageControl
                    for _, instance in ipairs(contentFrame:GetDescendants()) do
                        if instance:IsA("GuiObject") then instance.ZIndex = 42 end
                    end
                end,
                Buttons = {
                    {
                        Title = "Done",
                        Variant = "Primary",
                        Callback = function()
                            if d._quickSettingsDialog == dialog then
                                d._quickSettingsDialog = nil
                            end
                        end,
                    },
                },
                OnCancel = function()
                    if d._quickSettingsDialog == dialog then
                        d._quickSettingsDialog = nil
                    end
                end,
            }
            d._quickSettingsDialog = dialog
        end)
        d._settingsButton = settingsButton
    end
    local L = c(q, {
        Name = "Notifications",
        AnchorPoint = Vector2.new(1, 1),
        Position = UDim2.new(1, -20, 1, -20),
        Size = UDim2.new(0, 280, 1, -40),
        BackgroundTransparency = 1,
        Parent = s
    })
    local function aa()
        L.Size = UDim2.new(0, math.min(280, s.AbsoluteSize.X - 40), 1, -40)
    end
    table.insert(d._connections, s:GetPropertyChangedSignal(J):Connect(aa))
    c(M, {SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Bottom, Padding = UDim.new(0, 4), Parent = L})
    d.NotifyHolder = L
    d._notifyOrder = 0
    d._toasts = {}
    d.MaxNotifications = k.MaxNotifications or 4
    d._controlsDirty = true
    table.insert(d._connections, l.DescendantAdded:Connect(function() d._controlsDirty = true end))
    table.insert(d._connections, l.DescendantRemoving:Connect(function() d._controlsDirty = true end))
    d.MaxSize = k.MaxSize
    d.KeepOnScreen = k.KeepOnScreen ~= false
    local A = k.ConfigurationSaving
    d.ConfigurationSavingEnabled = type(A) == B and A.Enabled ~= false
    if type(A) == B and A.Enabled ~= false then
        d.ConfigFolder = A.FolderName or H
        d.ConfigName = A.FileName or "default"
        d._autoSaveEnabled = A.AutoSave == true
    else
        d.ConfigFolder = H
        d.ConfigName = "default"
        d._autoSaveEnabled = false
    end
    table.insert(d._connections, p.InputBegan:Connect(function(a, b)
        if b then return end
        if a.KeyCode == Enum.KeyCode.Escape and d._dialog and d._dialog.Dismissable then
            d._dialog.Cancel()
            return
        end
        if a.UserInputType == Enum.UserInputType.Keyboard and a.KeyCode == d.Keybind then
            task.defer(function()
                local b = d._consumedKey == a.KeyCode and os.clock() - (d._consumedAt or 0) < .2
                d._consumedKey = nil
                if not b and not d._destroyed then d:Toggle(not d.Open) end
            end)
        end
    end))
    pcall(function()
        if typeof(syn) == "table" and typeof(syn.protect_gui) == "function" then syn.protect_gui(s) end
    end)
    s.Parent = k.Parent or as()
    table.insert(d._connections, s.DescendantAdded:Connect(function()
        if d.Language == d._sourceLanguage or d._translationRefreshQueued then return end
        d._translationRefreshQueued = true
        task.defer(function()
            d._translationRefreshQueued = false
            if not d._destroyed and s.Parent then
                d:_refreshLanguageTranslations()
            end
        end)
    end))
    O.Scale = .9
    l.GroupTransparency = 1
    P.ImageTransparency = 1
    d.BodyStroke.Transparency = 1
    y.Visible = false
    d:_enableDrag()
    d:_fitToScreen(true)
    table.insert(d._connections, s:GetPropertyChangedSignal(J):Connect(function()
        d:_fitToScreen()
        d:_clampToScreen()
    end))
    if k.OpenButton ~= nil and k.OpenButton ~= false or k.OpenButton == nil and m then
        d:_createOpenButton(type(k.OpenButton) == B and k.OpenButton or {})
    end
    d._introDone = false
    table.insert(e.Windows, d)
    if k.Home then d:_buildHome(type(k.Home) == B and k.Home or {}) end
    if k.Settings ~= false then d:_buildSettings() end
    if d.Language ~= d._sourceLanguage then d:SetLanguage(d.Language) end
    if next(e.Themes) == nil and not isStudio then
        task.defer(function()
            d:Notify{Title = "Themes unavailable", Content = "Config/Themes.lua could not be used. Check the console for details.", Type = "Warning", Duration = 8}
        end)
    end
    local r = k.Loading
    if type(r) == B then
        k.LoadingDuration = r.Duration or k.LoadingDuration
        k.LoadingText = r.Text or r.Subtitle or k.LoadingText
        k.LoadingSteps = r.Steps or k.LoadingSteps
        k.LoadingTitle = r.Title or k.LoadingTitle
        r = r.Enabled ~= false
    end
    if r == false then
        task.defer(function() d:_playIntro() end)
    else
        d:_showLoader(k)
    end
    return d
end

e.CreateWindow = e.Window

local function searchTextMatches(query, title, description)
    if query == "" then return true end
    local searchableText = (tostring(title or "") .. " " .. tostring(description or "")):lower()
    return string.find(searchableText, query, 1, true) ~= nil
end

function h:_registerSearchControl(tab, control, frame, options)
    if not frame or not options.Name then return end
    local searchEntry = {
        Tab = tab,
        Control = control,
        Frame = frame,
        Name = tostring(options.Name),
        Description = options.Desc or options.Description or options.Content,
    }
    control._searchEntry = searchEntry
    table.insert(self._searchControls, searchEntry)
    self:_applySearch(self._searchBox.Text)
end

function h:_unregisterSearchControl(control)
    for index = #self._searchControls, 1, -1 do
        if self._searchControls[index].Control == control then
            table.remove(self._searchControls, index)
            break
        end
    end
    self:_applySearch(self._searchBox.Text)
end

function h:_applySearch(searchQuery)
    searchQuery = string.lower(tostring(searchQuery or "")):match("^%s*(.-)%s*$")
    self._searchQuery = searchQuery
    local firstVisibleTab

    for _, tab in ipairs(self.Tabs) do
        local tabMatches = searchTextMatches(searchQuery, tab.Name, tab.Description)
        local controlMatches = false
        for index = #self._searchControls, 1, -1 do
            local searchEntry = self._searchControls[index]
            if not searchEntry.Frame.Parent then
                table.remove(self._searchControls, index)
            elseif searchEntry.Tab == tab then
                local matches = searchTextMatches(searchQuery, searchEntry.Name, searchEntry.Description)
                controlMatches = controlMatches or matches
                local shouldShow = searchQuery == "" or tabMatches or matches
                searchEntry.Control._searchHidden = not shouldShow
                searchEntry.Frame.Visible = searchEntry.Control.Visible and shouldShow
            end
        end

        tab._searchVisible = searchQuery == "" or tabMatches or controlMatches
        tab._button.Visible = self._introDone and tab._searchVisible
        if tab._searchVisible and not firstVisibleTab then
            firstVisibleTab = tab
        end
    end

    if firstVisibleTab and (not self.CurrentTab or not self.CurrentTab._searchVisible) then
        self:SelectTab(firstVisibleTab)
    end

    local hasResults = firstVisibleTab ~= nil
    self._searchEmptyLabel.Visible = searchQuery ~= "" and not hasResults
    if searchQuery ~= "" and not hasResults then
        self._searchEmptyLabel.Text = 'No results for "' .. searchQuery .. '"'
    end
end

local function C(a, b, d)
    local e = a[b]:ToHex()
    local c = d[e]
    if c then a[b] = c end
end

local function aC(a, d)
    local b = false
    local c = {}
    for f, a in ipairs(a.Color.Keypoints) do
        local e = d[a.Value:ToHex()]
        if e then b = true end
        c[f] = ColorSequenceKeypoint.new(a.Time, e or a.Value)
    end
    if b then a.Color = ColorSequence.new(c) end
end

local function aD(a, b)
    if a:GetAttribute"NexoraNoTheme" then return end
    if a:IsA"GuiObject" then C(a, "BackgroundColor3", b) end
    if a:IsA"TextLabel" or a:IsA"TextButton" or a:IsA"TextBox" then C(a, "TextColor3", b) end
    if a:IsA"TextBox" then C(a, "PlaceholderColor3", b) end
    if a:IsA"ImageLabel" or a:IsA"ImageButton" then C(a, "ImageColor3", b) end
    if a:IsA"ScrollingFrame" then C(a, "ScrollBarImageColor3", b) end
    if a:IsA"UIStroke" then C(a, "Color", b)
    elseif a:IsA"UIGradient" then aC(a, b) end
end

local function aj(a)
    for c, b in ipairs(e.Windows) do
        if b.Gui and b.Gui.Parent then
            for c, b in ipairs(b.Gui:GetDescendants()) do aD(b, a) end
        end
    end
end

local function ak(a)
    if type(a) == "string" then
        local b = e.Themes[a]
        if not b then warn("[Nexora] unknown theme: " .. a); return nil end
        return table.clone(b), a
    elseif type(a) == "table" then
        local c = e.Themes[a.Base or "Default"] or e.Themes.Default or e.Theme
        local b = table.clone(c)
        for d, c in ipairs(themeColorKeys) do if typeof(a[c]) == "Color3" then b[c] = a[c] end end
        return b, a.Name or "Custom"
    end
    warn"[Nexora] SetTheme expects a theme name or a table of colours"
    return nil
end

function e:GetThemes()
    local a = {}
    for b in pairs(e.Themes) do if b ~= "Default" then table.insert(a, b) end end
    table.sort(a)
    if e.Themes.Default then table.insert(a, 1, "Default") end
    return a
end

function e:AddTheme(a, c)
    assert(type(a) == "string" and a ~= "", "AddTheme needs a name")
    local b = ak(c)
    if b then e.Themes[a] = b end
    return b ~= nil
end

local themeTransitionVersion = 0

function e:SetTheme(g)
    local b, h = ak(g)
    if not b then return false end
    local c, d = {}, {}
    for c, a in ipairs(themeColorKeys) do d[b[a]:ToHex()] = true end
    for h, d in ipairs(themeColorKeys) do
        local e, f = a[d], b[d]
        local g = e:ToHex()
        if e ~= f and c[g] == nil then c[g] = f end
    end
    for d, c in ipairs(themeColorKeys) do a[c] = b[c] end
    e.ThemeName = h
    aj(c)
    themeTransitionVersion += 1
    local i = themeTransitionVersion
    local f = {}
    for a, b in pairs(c) do if not d[a] then f[a] = b end end
    task.delay(.6, function() if i == themeTransitionVersion then aj(f) end end)
    return true
end

function e:Notify(b)
    local a = e.Windows[#e.Windows]
    if a then return a:Notify(b) end
end

function e:Confirm(b)
    local a = e.Windows[#e.Windows]
    if a then return a:Confirm(b) end
end

function e:Dialog(b)
    local a = e.Windows[#e.Windows]
    if a then return a:Dialog(b) end
end

local function D(a, c)
    local b, d = c.AbsolutePosition, c.AbsoluteSize
    return a.X >= b.X and a.X <= b.X + d.X and a.Y >= b.Y and a.Y <= b.Y + d.Y
end

local function aE(c, b, d)
    local a = c
    while a and a ~= b and a:IsA"GuiObject" do
        if not a.Visible then return false end
        local c = a.Parent
        if c and c ~= b and c:IsA"GuiObject" and (c.ClipsDescendants or c:IsA"ScrollingFrame") and not D(d, c) then
            return false
        end
        a = c
    end
    return true
end

function h:_refreshControls()
    local a = {}
    for c, b in ipairs(self.Body:GetDescendants()) do
        if b:IsA"GuiButton" or b:IsA"TextBox" or b:GetAttribute"NoDrag" then table.insert(a, b) end
    end
    self._controls = a
    self._controlsDirty = false
end

function h:_overControl(a)
    if self._dialog then return true end
    if self._controlsDirty then self:_refreshControls() end
    for c, b in ipairs(self._controls) do
        if b.Parent and D(a, b) and aE(b, self.Body, a) then return true end
    end
    return false
end

function h:_overOverlay(a)
    if self._grip and D(a, self._grip) then return true end
    if self.OpenButton and self.OpenButton.Visible and D(a, self.OpenButton) then return true end
    for c, b in ipairs(self.NotifyHolder:GetChildren()) do
        if b:IsA"GuiObject" and D(a, b) then return true end
    end
    return false
end

function h:_enableDrag()
    local a = false
    local c = Vector2.zero
    local b
    local function d()
        local a = self.Root
        return a.AbsolutePosition + a.AbsoluteSize * a.AnchorPoint - self.Gui.AbsolutePosition
    end
    table.insert(self._connections, p.InputBegan:Connect(function(e)
        if not r(e) then return end
        if not self.Open or not self.Root.Visible then return end
        local b = s()
        if not D(b, self.Body) or self:_overControl(b) or self:_overOverlay(b) then return end
        a = true
        c = b - d()
    end))
    table.insert(self._connections, p.InputEnded:Connect(function(c)
        if not a then return end
        if r(c) then
            a, b = false, nil
            self:_clampToScreen()
        end
    end))
    table.insert(self._frameSteps, function(f)
        if not a then return end
        b = s() - c
        local g = d()
        local h = 1 - math.exp(-f * 45)
        local e = g:Lerp(b, h)
        self.Root.Position = UDim2.fromOffset(e.X, e.Y)
    end)
end

local function al(a, d, e)
    if not a.Visible and not e then return end
    a.Visible = false
    task.delay(d, function()
        if not a.Parent then return end
        local d = c("UIScale", {Scale = .94, Parent = a})
        a.Visible = true
        b(d, {Scale = 1}, .4, Enum.EasingStyle.Back)
        task.delay(.4, function() d:Destroy() end)
    end)
end

function h:_revealCards(a, c)
    if a._revealed then return end
    a._revealed = true
    local b = 0
    for d, a in ipairs(a.List:GetChildren()) do
        if a:IsA"GuiObject" then
            al(a, (c or 0) + b * .035)
            b += 1
        end
    end
end

function h:_playIntro(c)
    if self._introDone then return end
    self._introDone = true
    task.delay(1, function()
        self._autoSaveReady = true
        self._configBaselineSet = true
    end)
    local a, d, e, f = self.Root, self.Body, self.Shadow, self.Scale
    if self.CurrentTab then self:_revealCards(self.CurrentTab, c and .15 or .25) end
    a.Visible = true
    if c then
        f.Scale = self._fitScale or 1
        a.Position = UDim2.fromScale(.5, .5)
        b(d, {GroupTransparency = 0}, .3)
        b(self.BodyStroke, {Transparency = 0}, .3)
        b(e, {ImageTransparency = .6}, .3)
    else
        a.Position = UDim2.new(.5, 0, .5, 24)
        b(f, {Scale = self._fitScale or 1}, .5, Enum.EasingStyle.Back)
        b(a, {Position = UDim2.fromScale(.5, .5)}, .5, Enum.EasingStyle.Quint)
        b(d, {GroupTransparency = 0}, .35)
        b(self.BodyStroke, {Transparency = 0}, .35)
    end
    if not c then b(e, {ImageTransparency = .6}, .5) end
    for a, b in ipairs(self.Tabs) do
        if b._searchVisible then
            al(b._button, .1 + a * .05, true)
        else
            b._button.Visible = false
        end
    end
    self.Indicator.Visible = false
    task.delay(.15 + #self.Tabs * .05, function()
        if self.CurrentTab then self:_placeIndicator(self.CurrentTab) end
    end)
end

function h:_showLoader(e)
    local h = "Frame"
    local m = e.LoadingDuration or 1.6
    local w = self.Gui
    local d = c("CanvasGroup", {
        AnchorPoint = Vector2.new(.5, .5),
        Position = UDim2.new(.5, 0, .5, 16),
        Size = UDim2.fromOffset(300, 132),
        BackgroundColor3 = a.Background,
        BorderSizePixel = 0,
        GroupTransparency = 1,
        ZIndex = 10,
        Parent = w
    })
    local x = g(d, UDim.new(0, 12))
    local y = i(d, a.Stroke, 1)
    T(d)
    z(d, UDim2.fromOffset(320, 140), UDim2.new(1, -20, 0, -20), .85, 90)
    z(d, UDim2.fromOffset(240, 100), UDim2.new(0, 10, 1, 10), .9, 270)
    local p = c("UIScale", {Scale = .92, Parent = d})
    local q = c("ImageLabel", {
        Position = UDim2.fromOffset(-25, -25),
        Size = UDim2.new(1, 50, 1, 50),
        BackgroundTransparency = 1,
        Image = v.Shadow,
        ImageColor3 = Color3.new(0, 0, 0),
        ImageTransparency = 1,
        ScaleType = Enum.ScaleType.Slice,
        SliceCenter = Rect.new(49, 49, 450, 450),
        ZIndex = 0,
        Parent = d
    })
    local r = c(h, {Position = UDim2.fromOffset(24, 26), Size = UDim2.fromOffset(40, 40), BackgroundTransparency = 1, Parent = d})
    local n = c("ImageLabel", {
        AnchorPoint = Vector2.new(.5, .5),
        Position = UDim2.fromScale(.5, .5),
        Size = UDim2.fromScale(.5, .5),
        Rotation = -14,
        BackgroundTransparency = 1,
        ImageColor3 = a.Accent,
        ImageTransparency = 1,
        ScaleType = Enum.ScaleType.Fit,
        Parent = r
    })
    u(n, e.Icon or v.Logo)
    task.delay(.15, function()
        b(n, {Size = UDim2.fromScale(.85, .85), Rotation = 0}, .6, Enum.EasingStyle.Back)
        b(n, {ImageTransparency = 0}, .4)
    end)
    f{Position = UDim2.fromOffset(78, 30), Size = UDim2.new(1, -100, 0, 22), Text = e.LoadingTitle or e.Title or "Nexora", TextSize = 20, Parent = d}
    local A = f{Position = UDim2.fromOffset(78, 52), Size = UDim2.new(1, -100, 0, 16), Text = e.LoadingText or e.Subtitle or "Loading", TextSize = 13, FontFace = j.Regular, TextColor3 = a.Muted, Parent = d}
    local k = c(h, {Position = UDim2.new(0, 24, 1, -30), Size = UDim2.new(1, -48, 0, 4), BackgroundColor3 = a.Surface3, BorderSizePixel = 0, ClipsDescendants = true, Parent = d})
    g(k, UDim.new(1, 0))
    local l = c(h, {Size = UDim2.fromScale(0, 1), BackgroundColor3 = a.Accent, BorderSizePixel = 0, Parent = k})
    g(l, UDim.new(1, 0))
    local o = c(h, {
        Position = UDim2.fromScale(-.4, 0),
        Size = UDim2.fromScale(.4, 1),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BackgroundTransparency = .6,
        BorderSizePixel = 0,
        ZIndex = 2,
        Parent = k
    })
    c("UIGradient", {
        Transparency = NumberSequence.new{
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(.5, 0),
            NumberSequenceKeypoint.new(1, 1)
        },
        Parent = o
    })
    b(d, {GroupTransparency = 0, Position = UDim2.fromScale(.5, .5)}, .4, Enum.EasingStyle.Quint)
    b(p, {Scale = 1}, .5, Enum.EasingStyle.Back)
    b(q, {ImageTransparency = .6}, .4)
    local s = aa:Create(o, TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1), {Position = UDim2.fromScale(1, 0)})
    s:Play()
    b(l, {Size = UDim2.fromScale(.85, 1)}, m * .8, Enum.EasingStyle.Quart)
    task.spawn(P)
    local t = e.LoadingSteps or {"Preparing interface", "Loading icons", "Almost there"}
    for a, b in ipairs(t) do
        task.delay(m * (a - 1) / #t, function()
            if d.Parent then A.Text = b end
        end)
    end
    task.delay(m, function()
        b(l, {Size = UDim2.fromScale(1, 1)}, .25, Enum.EasingStyle.Quint)
        task.delay(.25, function()
            s:Cancel()
            for c, a in ipairs(d:GetChildren()) do
                if a:IsA"TextLabel" then b(a, {TextTransparency = 1}, .15) end
            end
            for c, a in ipairs(r:GetChildren()) do b(a, {ImageTransparency = 1}, .15) end
            b(k, {BackgroundTransparency = 1}, .15)
            b(l, {BackgroundTransparency = 1}, .15)
            b(o, {BackgroundTransparency = 1}, .1)
            local a = self._fitScale or 1
            local c = self.Root.Size
            b(d, {Size = UDim2.fromOffset(c.X.Offset * a, c.Y.Offset * a), Position = UDim2.fromScale(.5, .5)}, .5, Enum.EasingStyle.Quint)
            b(x, {CornerRadius = UDim.new(0, 10)}, .5, Enum.EasingStyle.Quint)
            b(p, {Scale = 1}, .5, Enum.EasingStyle.Quint)
            task.delay(.28, function()
                self:_playIntro(true)
                b(d, {GroupTransparency = 1}, .25)
                b(y, {Transparency = 1}, .2)
                b(q, {ImageTransparency = 1}, .2)
            end)
            task.delay(.6, function() d:Destroy() end)
        end)
    end)
end

function h:_fitToScreen(d)
    local a = self.Gui.AbsoluteSize
    if a.X == 0 or a.Y == 0 then return end
    local c = self.Root.Size
    local e = math.min(1, (a.X - 24) / math.max(c.X.Offset, 1), (a.Y - 24) / math.max(c.Y.Offset, 1))
    self._fitScale = math.max(e, .45)
    if self._introDone and self.Open then
        if d then self.Scale.Scale = self._fitScale
        else b(self.Scale, {Scale = self._fitScale}, .2) end
    end
end

function h:_clampToScreen()
    if not self.KeepOnScreen then return end
    local a = self.Gui.AbsoluteSize
    local d = self.Root
    local c = d.AbsoluteSize / 2
    local e = d.AbsolutePosition + c - self.Gui.AbsolutePosition
    local f = Vector2.new(
        math.clamp(e.X, math.min(c.X, a.X / 2), math.max(a.X - c.X, a.X / 2)),
        math.clamp(e.Y, math.min(c.Y, a.Y / 2), math.max(a.Y - c.Y, a.Y / 2))
    )
    if (f - e).Magnitude > .5 then
        b(d, {Position = UDim2.fromOffset(f.X, f.Y)}, .25, Enum.EasingStyle.Quint)
    end
end

function h:_createOpenButton(k)
    k = k or {}
    k.Locked = true
    local d = self.Gui
    local b = c("TextButton", {
        AnchorPoint = Vector2.new(.5, 0),
        Position = UDim2.new(.5, 0, 0, 14),
        Size = UDim2.fromOffset(0, 29),
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundColor3 = a.Background,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 30,
        Parent = d
    })
    g(b, UDim.new(1, 0))
    i(b, a.Stroke)
    o(b, 9, 11)
    local m = c("ImageLabel", {
        AnchorPoint = Vector2.new(0, .5),
        Position = UDim2.new(0, 0, .5, 0),
        Size = UDim2.fromOffset(17, 17),
        BackgroundTransparency = 1,
        ImageColor3 = a.Accent,
        ScaleType = Enum.ScaleType.Fit,
        ZIndex = 31,
        Parent = b
    })
    u(m, "lucide:code")
    f{Position = UDim2.fromOffset(23, 0), Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Text = k.Title or "Nexora", TextSize = 11, TextTruncate = Enum.TextTruncate.None, ZIndex = 31, Parent = b}
    self.OpenButton = b
    local e, h = false, false
    local l, j = Vector2.zero, Vector2.zero
    b.InputBegan:Connect(function(a)
        if r(a) then
            e, h = true, false
            j = s()
            l = j - b.AbsolutePosition
        end
    end)
    table.insert(self._connections, p.InputChanged:Connect(function(a)
        if not e then return end
        if k.Locked then e = false; return end
        if U(a) then
            local a = s()
            if (a - j).Magnitude > 4 then h = true end
            if not h then return end
            local c = a - l - d.AbsolutePosition
            b.AnchorPoint = Vector2.new(0, 0)
            b.Position = UDim2.fromOffset(
                math.clamp(c.X, 0, math.max(d.AbsoluteSize.X - b.AbsoluteSize.X, 0)),
                math.clamp(c.Y, 0, math.max(d.AbsoluteSize.Y - b.AbsoluteSize.Y, 0))
            )
        end
    end))
    table.insert(self._connections, p.InputEnded:Connect(function(a)
        if e and r(a) then
            e = false
            if not h then self:Toggle() end
        end
    end))
end

function h:_enableResize(i)
    local j = self.MaxSize or Vector2.new(math.huge, math.huge)
    local f = c("Frame", {
        AnchorPoint = Vector2.new(.5, .5),
        Position = UDim2.new(1, 4, 1, 4),
        Size = UDim2.fromOffset(32, 32),
        BackgroundTransparency = 1,
        Active = true,
        ZIndex = 20,
        Parent = self.Root
    })
    self._grip = f
    local g, d = c("ImageLabel", {
        AnchorPoint = Vector2.new(.5, .5),
        Position = UDim2.new(.5, -16, .5, -16),
        Size = UDim2.fromOffset(96, 96),
        BackgroundTransparency = 1,
        Image = "rbxassetid://120997033468887",
        ImageColor3 = a.Accent,
        ImageTransparency = .8,
        ZIndex = 20,
        Parent = f
    }), false
    local h = self.Root.Size
    local k = Vector2.zero
    local e
    f.InputBegan:Connect(function(a)
        if r(a) then
            d = true
            h = self.Root.Size
            k = s()
            b(g, {ImageTransparency = .35}, .1)
        end
    end)
    f.MouseEnter:Connect(function()
        if not d then b(g, {ImageTransparency = .35}, .1) end
    end)
    f.MouseLeave:Connect(function()
        if not d then b(g, {ImageTransparency = .8}, .17) end
    end)
    table.insert(self._connections, p.InputEnded:Connect(function(a)
        if d and r(a) then
            d = false
            b(g, {ImageTransparency = .8}, .17)
            if e then
                self.Root.Size = UDim2.fromOffset(e.X, e.Y)
                e = nil
            end
            self:_fitToScreen()
            self:_clampToScreen()
        end
    end))
    table.insert(self._frameSteps, function(f)
        if not d then return end
        local b = (s() - k) / self.Scale.Scale
        e = Vector2.new(
            math.clamp(h.X.Offset + b.X * 2, i.X, j.X),
            math.clamp(h.Y.Offset + b.Y * 2, i.Y, j.Y)
        )
        local c = Vector2.new(self.Root.Size.X.Offset, self.Root.Size.Y.Offset)
        local g = 1 - math.exp(-f * 35)
        local a = c:Lerp(e, g)
        a = Vector2.new(math.floor(a.X + .5), math.floor(a.Y + .5))
        if a ~= c then self.Root.Size = UDim2.fromOffset(a.X, a.Y) end
    end)
end

local configSchemaVersion = 1

local function sanitizeConfigName(configName)
    configName = tostring(configName or "")
        :gsub('[%c/\\:%*%?"<>|]', "")
        :gsub("%.%.+", ".")
        :gsub("^[%s%.]+", "")
        :gsub("[%s%.]+$", "")
    if configName == "" then return nil end
    return configName
end

local function getConfigPath(window, configName)
    local safeName = sanitizeConfigName(configName)
    if not safeName then return nil, "invalid config name" end
    return window.ConfigFolder .. "/" .. safeName .. ".json", safeName
end

local function hasConfigFileApis()
    return type(writefile) == "function"
        and type(readfile) == "function"
        and type(isfile) == "function"
end

local function ensureConfigFolder(folderName)
    if type(isfolder) == "function" and type(makefolder) == "function" and not isfolder(folderName) then
        makefolder(folderName)
    end
end

local function serializeControl(control)
    local value = control:Get()
    if control._type == "Keybind" then
        return {Type = control._type, Value = value and value.Name or nil}
    elseif control._type == "ColorPicker" then
        return {Type = control._type, Value = {value.R, value.G, value.B}}
    end
    return {Type = control._type, Value = value}
end

local function isFiniteNumber(value)
    return type(value) == "number" and value == value and value > -math.huge and value < math.huge
end

local function containsOption(options, value)
    for _, option in ipairs(options or {}) do
        if option == value then return true end
    end
    return false
end

local function isValidConfigValue(control, value)
    local controlType = control._type
    local options = control._options or {}
    if controlType == "Toggle" then
        return type(value) == "boolean"
    elseif controlType == "Slider" or controlType == "Stepper" then
        if not isFiniteNumber(value) then return false end
        local minimum = math.min(options.Min or 0, options.Max or 100)
        local maximum = math.max(options.Min or 0, options.Max or 100)
        return value >= minimum and value <= maximum
    elseif controlType == "Dropdown" then
        local choices = options.Options or {}
        if options.Multi then
            if type(value) ~= "table" then return false end
            for _, choice in ipairs(value) do
                if not containsOption(choices, choice) then return false end
            end
            return true
        end
        return value == nil or containsOption(choices, value)
    elseif controlType == "Input" then
        if type(value) ~= "string" then return false end
        local maxLength = tonumber(options.MaxLength)
        if maxLength and #value > maxLength then return false end
        return options.Numeric ~= true or value == "" or tonumber(value) ~= nil
    elseif controlType == "Keybind" then
        return value == nil or (type(value) == "string" and F(value) ~= nil)
    elseif controlType == "ColorPicker" then
        if type(value) ~= "table" or #value ~= 3 then return false end
        for _, component in ipairs(value) do
            if not isFiniteNumber(component) or component < 0 or component > 1 then
                return false
            end
        end
        return true
    elseif controlType == "Progress" then
        return isFiniteNumber(value) and value >= 0 and value <= 1
    end
    return true
end

local function validateConfigData(window, configData)
    if type(configData) ~= "table" then return nil, "config must be a JSON object" end

    local savedFlags
    if configData.SchemaVersion == nil then
        savedFlags = configData
    else
        if type(configData.SchemaVersion) ~= "number" then
            return nil, "config schema version must be a number"
        end
        if configData.SchemaVersion % 1 ~= 0 then
            return nil, "config schema version must be an integer"
        end
        if configData.SchemaVersion > configSchemaVersion then
            return nil, "config was created by a newer Nexora version"
        end
        if configData.SchemaVersion < 1 then
            return nil, "unsupported config schema version"
        end
        if type(configData.Flags) ~= "table" then
            return nil, "config Flags must be a JSON object"
        end
        savedFlags = configData.Flags
    end

    local validatedFlags = {}
    for flagName, savedControl in pairs(savedFlags) do
        if type(flagName) ~= "string" then
            return nil, "config flag names must be strings"
        end
        local control = window.Flags[flagName]
        if control then
            if type(savedControl) ~= "table" then
                return nil, "invalid value for flag " .. tostring(flagName)
            end
            if savedControl.Type ~= control._type then
                return nil, "control type mismatch for flag " .. tostring(flagName)
            end
            if type(control.Set) ~= "function" then
                return nil, "flag cannot be loaded: " .. tostring(flagName)
            end
            if not isValidConfigValue(control, savedControl.Value) then
                return nil, "invalid value for flag " .. tostring(flagName)
            end
            validatedFlags[flagName] = savedControl
        end
    end

    return validatedFlags
end

local function applyConfigValue(control, savedControl, suppressCallbacks)
    local value = savedControl.Value
    if control._type == "Keybind" then
        control:Set(F(value), suppressCallbacks)
    elseif control._type == "ColorPicker" then
        control:Set(Color3.new(value[1], value[2], value[3]), suppressCallbacks)
    elseif value ~= nil then
        control:Set(value, suppressCallbacks)
    end
end

local function createConfigData(window, configName)
    local savedFlags = {}
    for flagName, control in pairs(window.Flags) do
        if control._type and type(control.Get) == "function" then
            savedFlags[flagName] = serializeControl(control)
        end
    end
    return {
        SchemaVersion = configSchemaVersion,
        Name = configName,
        SavedAt = os.time(),
        Flags = savedFlags
    }
end

function h:ValidateConfig(configJson)
    local decoded, configData
    if type(configJson) == "string" then
        decoded, configData = pcall(function() return httpService:JSONDecode(configJson) end)
        if not decoded then return false, "config is not valid JSON: " .. tostring(configData) end
    else
        configData = configJson
    end
    local validatedFlags, validationError = validateConfigData(self, configData)
    if not validatedFlags then return false, validationError end
    return true
end

function h:ExportConfig()
    local success, result = pcall(function()
        return httpService:JSONEncode(createConfigData(self, self.ConfigName))
    end)
    if not success then return nil, tostring(result) end
    return result
end

function h:ImportConfig(configJson, suppressCallbacks)
    if type(configJson) ~= "string" then return false, "config must be a JSON string" end
    local decoded, configData = pcall(function() return httpService:JSONDecode(configJson) end)
    if not decoded then return false, "config is not valid JSON: " .. tostring(configData) end
    local validatedFlags, validationError = validateConfigData(self, configData)
    if not validatedFlags then return false, validationError end

    local previousValues = {}
    for flagName in pairs(validatedFlags) do
        previousValues[flagName] = serializeControl(self.Flags[flagName])
    end

    self._applyingConfig = true
    local failures = {}
    for flagName, savedControl in pairs(validatedFlags) do
        local success, applyError = pcall(applyConfigValue, self.Flags[flagName], savedControl, suppressCallbacks == true)
        if not success then
            table.insert(failures, tostring(flagName) .. ": " .. tostring(applyError))
        end
    end
    if #failures > 0 then
        local rollbackFailures = {}
        for flagName, savedControl in pairs(previousValues) do
            local success, rollbackError = pcall(applyConfigValue, self.Flags[flagName], savedControl, true)
            if not success then
                table.insert(rollbackFailures, tostring(flagName) .. ": " .. tostring(rollbackError))
            end
        end
        self._applyingConfig = false
        if #rollbackFailures > 0 then
            self._configBaselineSet = true
            self._configDirty = true
            self:_updateConfigStatus()
            table.insert(failures, "rollback failed: " .. table.concat(rollbackFailures, "; "))
        end
        return false, "could not apply config values: " .. table.concat(failures, "; ")
    end
    self._applyingConfig = false

    self._configBaselineSet = true
    self._configHasSavedProfile = false
    self._configDirty = true
    self:_updateConfigStatus()
    return true
end

function h:_buildSettings()
    local settingsTab = self:Tab{
        Name = "Settings",
        Desc = "Profile import and export",
        Icon = "settings",
        _BuiltInSettings = true,
    }
    self.SettingsTab = settingsTab

    settingsTab:Section("Profiles")
    if self.ConfigurationSavingEnabled and hasConfigFileApis() then
        settingsTab:ConfigManager()
    elseif self.ConfigurationSavingEnabled then
        settingsTab:Label{
            Name = "File profiles unavailable",
            Text = "This environment does not provide the required file APIs."
        }
    else
        settingsTab:Label{
            Name = "File profiles disabled",
            Text = "Enable ConfigurationSaving to use local file profiles."
        }
    end

    settingsTab:Section("JSON import and export")
    local jsonCard, jsonStroke = G(settingsTab, "Frame", 112, {})
    L(jsonCard, jsonStroke)
    local jsonEditor = c("TextBox", {
        Position = UDim2.fromOffset(8, 8),
        Size = UDim2.new(1, -16, 1, -16),
        BackgroundColor3 = a.Surface,
        BackgroundTransparency = 0.12,
        BorderSizePixel = 0,
        ClearTextOnFocus = false,
        MultiLine = true,
        Text = "",
        PlaceholderText = "Paste profile JSON here. Export fills this box.",
        PlaceholderColor3 = a.Muted,
        TextColor3 = a.Text,
        TextSize = 12,
        FontFace = j.Regular,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        TextWrapped = true,
        Parent = jsonCard
    })
    g(jsonEditor, UDim.new(0, 6))
    o(jsonEditor, 8, 8, 7, 7)

    settingsTab:Button{
        Name = "Export JSON",
        Desc = "Create JSON for the current flagged controls",
        Icon = "upload",
        Callback = function()
            local configJson, exportError = self:ExportConfig()
            if not configJson then
                self:Notify{Title = "Export failed", Content = tostring(exportError), Type = "Error"}
                return
            end
            jsonEditor.Text = configJson
            jsonEditor:CaptureFocus()
            self:Notify{
                Title = "Profile exported",
                Content = "Copy the JSON from the text box.",
                Type = "Success"
            }
        end
    }

    local function importJson()
        local success, importError = self:ImportConfig(jsonEditor.Text)
        if success then
            if self._configManager then self._configManager:Refresh() end
            self:Notify{Title = "Profile imported", Content = "The JSON values were applied.", Type = "Success"}
        else
            self:Notify{Title = "Import failed", Content = tostring(importError), Type = "Error"}
        end
    end

    settingsTab:Button{
        Name = "Import JSON",
        Desc = "Validate and apply JSON from the text box",
        Icon = "download",
        Callback = function()
            if self:IsConfigDirty() then
                self:Confirm{
                    Title = "Replace unsaved changes?",
                    Content = "Importing this profile will replace the current flagged values.",
                    Icon = "download",
                    ConfirmText = "Import",
                    Callback = importJson
                }
            else
                importJson()
            end
        end
    }
end

function h:SaveConfig(configName)
    if not hasConfigFileApis() then return false, "file API unavailable" end
    local filePath, safeName = getConfigPath(self, configName or self.ConfigName)
    if not filePath then return false, safeName end
    local success, saveError = pcall(function()
        ensureConfigFolder(self.ConfigFolder)
        writefile(filePath, httpService:JSONEncode(createConfigData(self, safeName)))
    end)
    if not success then return false, tostring(saveError) end
    self.ConfigName = safeName
    self._autoSaveReady = true
    self._configBaselineSet = true
    self._configHasSavedProfile = true
    self._configDirty = false
    self:_updateConfigStatus()
    return true
end

function h:LoadConfig(configName, suppressCallbacks)
    if not hasConfigFileApis() then return false, "file API unavailable" end
    local filePath, safeName = getConfigPath(self, configName or self.ConfigName)
    if not filePath then return false, safeName end
    local fileExists, exists = pcall(isfile, filePath)
    if not fileExists then return false, tostring(exists) end
    if not exists then return false, "no config named " .. safeName end

    local readSuccess, configJson = pcall(readfile, filePath)
    if not readSuccess then return false, tostring(configJson) end
    local importSuccess, importError = self:ImportConfig(configJson, suppressCallbacks == true)
    if not importSuccess then return false, importError end

    self.ConfigName = safeName
    self._autoSaveReady = true
    self._configBaselineSet = true
    self._configHasSavedProfile = true
    self._configDirty = false
    self:_updateConfigStatus()
    return true
end

function h:DeleteConfig(configName)
    if not hasConfigFileApis() or type(delfile) ~= "function" then
        return false, "file API unavailable"
    end
    local filePath, safeName = getConfigPath(self, configName)
    if not filePath then return false, safeName end
    local fileExists, exists = pcall(isfile, filePath)
    if not fileExists then return false, tostring(exists) end
    if not exists then return false, "no config named " .. safeName end
    local success, deleteError = pcall(delfile, filePath)
    if not success then return false, tostring(deleteError) end
    if safeName == self.ConfigName then
        self._configHasSavedProfile = false
        self:_updateConfigStatus()
    end
    return true
end

function h:ListConfigs()
    local configNames = {}
    if type(listfiles) ~= "function" or type(isfolder) ~= "function" then
        return configNames
    end
    local success, files = pcall(function()
        if not isfolder(self.ConfigFolder) then return {} end
        return listfiles(self.ConfigFolder)
    end)
    if not success then
        warn("[Nexora] could not list configs: " .. tostring(files))
        return configNames
    end
    for _, filePath in ipairs(files) do
        local configName = filePath:match("([^/\\]+)%.json$")
        if configName then table.insert(configNames, configName) end
    end
    table.sort(configNames)
    return configNames
end

function h:IsConfigDirty()
    return self._configDirty == true
end

function h:_markConfigDirty()
    if self._applyingConfig or not self._configBaselineSet then return end
    self._configDirty = true
    self:_updateConfigStatus()
end

function h:_updateConfigStatus()
    if self._configStatusLabel then
        if self._configDirty then
            self._configStatusLabel:Set("Unsaved changes")
        elseif self._configHasSavedProfile then
            self._configStatusLabel:Set("Saved: " .. self.ConfigName)
        else
            self._configStatusLabel:Set("No saved profile")
        end
    end
end

function h:SetAutoSave(enabled)
    self._autoSaveEnabled = enabled == true
end

function h:_autoSave()
    if not self._autoSaveEnabled or self._destroyed or self._applyingConfig or not self._autoSaveReady then return end
    if self._autoSavePending then return end
    self._autoSavePending = true
    task.delay(.5, function()
        self._autoSavePending = false
        if not self._destroyed then
            local success, saveError = self:SaveConfig(self.ConfigName)
            if not success then warn("[Nexora] config autosave failed: " .. tostring(saveError)) end
        end
    end)
end

local function aJ(e, g, h)
    local b = c("Frame", {AnchorPoint = Vector2.new(.5, .5), Position = UDim2.new(.5, 0, .5, -10), Size = UDim2.fromOffset(200, 70), BackgroundTransparency = 1, Parent = e})
    local d = c("ImageLabel", {
        AnchorPoint = Vector2.new(.5, 0),
        Position = UDim2.new(.5, 0, 0, 0),
        Size = UDim2.fromOffset(26, 26),
        BackgroundTransparency = 1,
        ImageColor3 = a.Muted,
        ImageTransparency = .15,
        ScaleType = Enum.ScaleType.Fit,
        Parent = b
    })
    u(d, g)
    local i = f{Position = UDim2.fromOffset(0, 36), Size = UDim2.new(1, 0, 0, 16), Text = h, TextSize = 13, FontFace = j.Regular, TextColor3 = a.Muted, TextXAlignment = Enum.TextXAlignment.Center, Parent = b}
    return b, i, d
end

local function aK(e, h, d, j)
    local b = c("Frame", {
        Size = UDim2.new(.5, -4, 0, 62),
        BackgroundColor3 = a.Surface2,
        BackgroundTransparency = uiTransparency,
        BorderSizePixel = 0,
        LayoutOrder = h,
        Parent = e
    })
    g(b)
    i(b)
    b:SetAttribute("NoDrag", true)
    if d then A(b, d, a.Muted, UDim2.new(0, 14, 0, 21)) end
    f{Position = UDim2.fromOffset(d and 36 or 14, 12), Size = UDim2.new(1, -(d and 50 or 28), 0, 16), Text = j, TextSize = 12, TextColor3 = a.Muted, Parent = b}
    return f{Position = UDim2.fromOffset(14, 34), Size = UDim2.new(1, -28, 0, 18), Text = "…", TextSize = 15, Parent = b}
end

local am = setmetatable({}, {__mode = "k"})

local function an(c)
    local d = {}
    local function a(a, c)
        local b = am[a]
        if b == nil then
            b = a[c]
            am[a] = b
        end
        table.insert(d, {a, c, b})
    end
    local function e(b)
        for c, b in ipairs(b:GetChildren()) do
            if b:IsA"TextLabel" or b:IsA"TextButton" or b:IsA"TextBox" then
                a(b, "TextTransparency")
            elseif b:IsA"ImageLabel" or b:IsA"ImageButton" then
                a(b, "ImageTransparency")
            elseif b:IsA"UIStroke" then
                a(b, "Transparency")
            elseif b:IsA"Frame" then
                a(b, "BackgroundTransparency")
            end
            e(b)
        end
    end
    if c:IsA"Frame" then a(c, "BackgroundTransparency") end
    e(c)
    for c, a in ipairs(d) do
        a[1][a[2]] = 1
        b(a[1], {[a[2]] = a[3]}, .28)
    end
end

local function aL(a, c)
    c = c or 0
    a.GroupTransparency = 1
    a.Position = UDim2.fromOffset(0, c + 14)
    a.Visible = true
    b(a, {GroupTransparency = 0, Position = UDim2.fromOffset(0, c)}, .32, Enum.EasingStyle.Quint)
end

function h:_buildHome(d)
    local e, n, p, w = "Frame", "UIListLayout", "NoDrag", "Executor"
    local m = self:Tab{Name = d.Name or "Home", Desc = d.Desc, Icon = d.Icon or "house"}
    local q = m.List
    local x = d.Pages or d.Tabs
    local r = {}
    local s
    if type(x) == "table" and #x > 0 then
        s = c(e, {Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, LayoutOrder = 1, Parent = q})
        c(n, {FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6), Parent = s})
    end
    local y = d.Greeting
    if y == nil then
        local a = tonumber(os.date"%H") or 12
        local b = a < 12 and "morning" or (a < 18 and "afternoon" or "evening")
        y = "Good " .. b .. "."
    end
    local backgroundAsset
    local backgroundConfigUrl = "https://raw.githubusercontent.com/kielsvu/Nexora/refs/heads/main/Config/GameBackgrounds.lua"
    local backgroundConfig = {}

    if not isStudio then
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
    end

    local placeId = game.PlaceId
    local gameId = game.GameId
    local gameBackgrounds = type(backgroundConfig.Games) == "table" and backgroundConfig.Games or {}
    local backgroundUrl
    if isStudio then
        backgroundUrl = d.BackgroundUrl
    else
        backgroundUrl = gameBackgrounds[placeId]
            or gameBackgrounds[gameId]
            or backgroundConfig.Default
            or d.BackgroundUrl
            or "https://raw.githubusercontent.com/kielsvu/utilities/refs/heads/main/assets/Baseplate.png"
    end

    local backgroundPath = "Nexora Hub/assets/GameBackground_" .. tostring(placeId) .. ".png"
    local canUseFiles = type(writefile) == "function"
        and type(isfile) == "function"
        and type(getcustomasset) == "function"

    if canUseFiles then
        local folderOk = pcall(function()
            if type(isfolder) == "function" and type(makefolder) == "function" then
                if not isfolder("Nexora Hub") then makefolder("Nexora Hub") end
                if not isfolder("Nexora Hub/assets") then makefolder("Nexora Hub/assets") end
            elseif type(makefolder) == "function" then
                pcall(makefolder, "Nexora Hub")
                pcall(makefolder, "Nexora Hub/assets")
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
    elseif not isStudio then
        warn("[Nexora] game background cache needs writefile, isfile and getcustomasset")
    end

    if not isStudio and not backgroundAsset and (type(backgroundUrl) ~= "string" or backgroundUrl == "") then
        warn("[Nexora] add a game image to Config/GameBackgrounds.lua or set Home.BackgroundUrl")
    end

    local h = c(e, {
        Size = UDim2.new(1, 0, 0, 112),
        BackgroundColor3 = a.Surface2,
        BackgroundTransparency = uiTransparency,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        LayoutOrder = 2,
        Parent = q
    })
    h:SetAttribute(p, true)
    g(h, UDim.new(0, 12))
    i(h)

    local backgroundImage = c("ImageLabel", {
        Name = "GameBackground",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Image = backgroundAsset or "",
        ScaleType = Enum.ScaleType.Crop,
        ImageTransparency = 0.08,
        ZIndex = 1,
        Parent = h
    })
    backgroundImage:SetAttribute("NexoraNoTheme", true)
    g(backgroundImage, UDim.new(0, 12))

    local backgroundShade = c(e, {
        Name = "BackgroundShade",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.fromRGB(8, 11, 16),
        BackgroundTransparency = backgroundAsset and 0.76 or (isStudio and 0.9 or 0.12),
        BorderSizePixel = 0,
        ZIndex = 3,
        Parent = h
    })
    backgroundShade:SetAttribute("NexoraNoTheme", true)

    local z = c("ImageLabel", {
        Position = UDim2.fromOffset(18, 27),
        Size = UDim2.fromOffset(58, 58),
        BackgroundColor3 = a.Surface,
        BorderSizePixel = 0,
        Image = "",
        ScaleType = Enum.ScaleType.Crop,
        ZIndex = 4,
        Parent = h
    })
    z:SetAttribute("NexoraNoTheme", true)
    g(z, UDim.new(1, 0))
    i(z)
    local profileFallback = f{
        Size = UDim2.fromScale(1, 1),
        Text = string.upper(string.sub(localPlayer.Name, 1, 1)),
        TextColor3 = a.Accent,
        TextSize = 24,
        FontFace = j.Bold,
        TextXAlignment = Enum.TextXAlignment.Center,
        ZIndex = 5,
        Parent = z
    }
    if type(d.ProfileImage) == "string" and d.ProfileImage ~= "" then
        z.Image = d.ProfileImage
        profileFallback.Visible = false
    else
        task.spawn(function()
            local success, image = pcall(function()
                return playersService:GetUserThumbnailAsync(localPlayer.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
            end)
            if success and image then
                z.Image = image
                profileFallback.Visible = false
            end
        end)
    end

    c(e, {
        Name = "OnlineIndicator",
        AnchorPoint = Vector2.new(1, 1),
        Position = UDim2.fromOffset(80, 82),
        Size = UDim2.fromOffset(15, 15),
        BackgroundColor3 = Color3.fromRGB(67, 218, 112),
        BorderSizePixel = 0,
        ZIndex = 6,
        Parent = h
    })
    local online = h:FindFirstChild("OnlineIndicator")
    if online then
        g(online, UDim.new(1, 0))
        i(online)
    end

    f{
        Position = UDim2.fromOffset(92, 34),
        Size = UDim2.new(1, -145, 0, 16),
        Text = y,
        TextSize = 13,
        FontFace = j.Regular,
        TextColor3 = Color3.fromRGB(218, 224, 232),
        ZIndex = 5,
        Parent = h
    }

    local username = localPlayer.Name

    local usernameLabel = f{
        Position = UDim2.fromOffset(92, 50),
        Size = UDim2.new(1, -110, 0, 30),
        Text = username,
        TextSize = 20,
        Font = Enum.Font.FredokaOne,
        TextColor3 = Color3.fromRGB(255, 255, 255),
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 5,
        Parent = h
    }

    local gameNameLabel = f{
        AnchorPoint = Vector2.new(1, 1),
        Position = UDim2.new(1, -18, 1, -12),
        Size = UDim2.new(0, 220, 0, 16),
        Text = "Loading game...",
        TextSize = 11,
        Font = Enum.Font.Arimo,
        TextColor3 = Color3.fromRGB(218, 224, 232),
        TextTruncate = Enum.TextTruncate.AtEnd,
        TextXAlignment = Enum.TextXAlignment.Right,
        ZIndex = 5,
        Parent = h
    }

    if isStudio then
        gameNameLabel.Text = "Roblox Studio"
    else
        task.spawn(function()
            local gameName = ay()
            if gameNameLabel and gameNameLabel.Parent then
                gameNameLabel.Text = gameName
            end
        end)
    end

    local t = c(e, {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 3, Parent = q})
    c(n, {SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8), Parent = t})
    local performanceRow = c(e, {
        Size = UDim2.new(1, 0, 0, 76),
        BackgroundTransparency = 1,
        LayoutOrder = 2,
        Parent = t
    })
    local C = c(e, {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 3, Parent = t})
    c("UIGridLayout", {CellSize = UDim2.new(.5, -4, 0, 62), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = C})
    local N = d.Stats or {"FPS", "Ping", w, "Game", "Region", "Time"}
    local D = {}
    for b, a in ipairs(N) do D[a] = true end
    local E = 0

    local function createPerformancePanel(parent, label, iconName, suffix, order)
        local panel = c("Frame", {
            Size = UDim2.new(.5, 0, 1, 0),
            Position = UDim2.new(order == 1 and 0 or .5, 0, 0, 0),
            BackgroundTransparency = 1,
            LayoutOrder = order,
            Parent = parent
        })

        A(panel, iconName, a.Muted, UDim2.new(0, 12, 0, 12))
        f{
            Position = UDim2.fromOffset(32, 7),
            Size = UDim2.new(0, 70, 0, 16),
            Text = label,
            TextSize = 12,
            TextColor3 = a.Muted,
            Parent = panel
        }

        local valueLabel = f{
            Position = UDim2.fromOffset(12, 31),
            Size = UDim2.new(0, 58, 0, 24),
            Text = "…",
            TextSize = 18,
            FontFace = j.Bold,
            Parent = panel
        }

        local graph = c("Frame", {
            Position = UDim2.new(0, 76, 0, 25),
            Size = UDim2.new(1, -88, 0, 34),
            BackgroundTransparency = 1,
            ClipsDescendants = true,
            Parent = panel
        })
        local sampleCount = 32
        local spikeBars, samples = {}, {}
        for index = 1, sampleCount do
            local spikeBar = c("Frame", {
                AnchorPoint = Vector2.new(.5, .5),
                Position = UDim2.new((index - .5) / sampleCount, 0, .5, 0),
                Size = UDim2.new(1 / sampleCount, -1, 0, 0),
                BackgroundColor3 = a.Muted,
                BackgroundTransparency = .24,
                BorderSizePixel = 0,
                Visible = false,
                Parent = graph
            })
            g(spikeBar, UDim.new(1, 0))
            spikeBars[index] = spikeBar
        end
        c("Frame", {
            AnchorPoint = Vector2.new(0, .5),
            Position = UDim2.new(0, 0, .5, 0),
            Size = UDim2.new(1, 0, 0, 1),
            BackgroundColor3 = a.Stroke,
            BorderSizePixel = 0,
            ZIndex = 2,
            Parent = graph
        })

        local metricObject = {}
        function metricObject:Set(rawValue)
            local value = math.max(0, math.floor(tonumber(rawValue) or 0))
            valueLabel.Text = tostring(value) .. " " .. suffix
            table.insert(samples, value)
            if #samples > sampleCount then table.remove(samples, 1) end

            local emptySamples = sampleCount - #samples
            local graphHeight = graph.AbsoluteSize.Y
            local maximumSpikeHeight = math.max(graphHeight / 2 - 3, 0)
            for index, spikeBar in ipairs(spikeBars) do
                local sample = samples[index - emptySamples]
                if sample ~= nil and maximumSpikeHeight > 0 then
                    local performanceScore
                    if label == "FPS" then
                        performanceScore = math.clamp((sample - 60) / 60, -1, 1)
                    else
                        performanceScore = math.clamp((50 - sample) / 50, -1, 1)
                    end

                    local spikeHeight = math.abs(performanceScore) * maximumSpikeHeight
                    spikeBar.Visible = spikeHeight > 0
                    if spikeBar.Visible then
                        local verticalPosition = .5
                            + (performanceScore > 0 and -1 or 1) * spikeHeight / (graphHeight * 2)
                        b(spikeBar, {
                            Position = UDim2.new((index - .5) / sampleCount, 0, verticalPosition, 0),
                            Size = UDim2.new(1 / sampleCount, -1, 0, spikeHeight),
                            BackgroundColor3 = performanceScore >= 0 and a.Success or a.Error,
                            BackgroundTransparency = index == sampleCount and .05 or .24
                        }, .16, Enum.EasingStyle.Quint)
                    end
                else
                    spikeBar.Visible = false
                end
            end
        end
        return metricObject
    end

    local performanceCard = c("Frame", {
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundColor3 = a.Surface2,
        BackgroundTransparency = uiTransparency,
        BorderSizePixel = 0,
        Parent = performanceRow
    })
    g(performanceCard)
    i(performanceCard)
    performanceCard:SetAttribute("NoDrag", true)

    local performanceDivider = c("Frame", {
        AnchorPoint = Vector2.new(.5, .5),
        Position = UDim2.new(.5, 0, .5, 0),
        Size = UDim2.new(0, 1, 0, 42),
        BackgroundColor3 = a.Stroke,
        BorderSizePixel = 0,
        Parent = performanceCard
    })

    local function k(a, b, c)
        if not D[a] then return nil end
        E += 1
        return aK(C, E, b, c)
    end

    local F = D.FPS and createPerformancePanel(performanceCard, "FPS", "activity", "fps", 1) or nil
    local G = D.Ping and createPerformancePanel(performanceCard, "Ping", "wifi", "ms", 2) or nil
    if not F and not G then
        performanceRow.Visible = false
        performanceRow.Size = UDim2.new(1, 0, 0, 0)
    elseif not F then
        performanceDivider.Visible = false
    elseif not G then
        performanceDivider.Visible = false
    end
    local H = k(w, "terminal", w)
    local A = k("Game", "gamepad-2", "Game")
    local B = k("Region", "globe", "Server region")
    local K = k("Time", "clock", "Time of day")
    local L = k("Players", "users", "Players")
    local M = k("Uptime", "timer", "Session")
    if H then H.Text = ax() end
    if A then
        A.Text = "Loading"
        task.spawn(function() A.Text = ay() end)
    end
    if B then
        B.Text = "Loading"
        aA(function(a) B.Text = a end)
    end
    local v = 0
    local O = os.clock()
    self:_listen("Render", function() v += 1 end)
    task.spawn(function()
        while not self._destroyed and m.List.Parent and m._page.Parent do
            if not self.Open or self.CurrentTab ~= m then
                v = 0
                task.wait(1)
                continue
            end
            if F then F:Set(v) end
            v = 0
            if G then
                local a, b = pcall(function() return math.floor(localPlayer:GetNetworkPing() * 1e3) end)
                G:Set(a and b or 0)
            end
            if K then K.Text = os.date(d.TimeFormat or "%H:%M") end
            if L then L.Text = #playersService:GetPlayers() .. " / " .. playersService.MaxPlayers end
            if M then
                local a = math.floor(os.clock() - O)
                M.Text = string.format("%d:%02d", math.floor(a / 60), a % 60)
            end
            task.wait(1)
        end
    end)
    table.insert(r, {Title = d.SectionName or "Details", Icon = d.TabIcon or "layout-grid", Frame = t})
    if s then
        for h, b in ipairs(x) do
            local d = c(e, {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Visible = false, LayoutOrder = 3, Parent = q})
            c(n, {SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8), Parent = d})
            if type(b.Content) == "string" then
                local h = c(e, {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = a.Surface2, BackgroundTransparency = uiTransparency, BorderSizePixel = 0, LayoutOrder = 1, Parent = d})
                h:SetAttribute(p, true)
                g(h)
                i(h)
                o(h, 14, 14, 12, 14)
                f{Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = b.Content, TextSize = 13, FontFace = j.Regular, TextColor3 = a.Muted, TextWrapped = true, TextTruncate = Enum.TextTruncate.None, TextYAlignment = Enum.TextYAlignment.Top, Parent = h}
            end
            if type(b.Entries) == "table" then
                for m, b in ipairs(b.Entries) do
                    local h = c(e, {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = a.Surface2, BackgroundTransparency = uiTransparency, BorderSizePixel = 0, LayoutOrder = m, Parent = d})
                    h:SetAttribute(p, true)
                    g(h)
                    i(h)
                    o(h, 14, 14, 12, 14)
                    c(n, {SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4), Parent = h})
                    local l = c(e, {Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, LayoutOrder = 1, Parent = h})
                    f{Size = UDim2.new(1, -70, 1, 0), Text = b.Title or b.Version or "Update", TextSize = 14, Parent = l}
                    if b.Date or b.Tag then
                        local d = c(e, {AnchorPoint = Vector2.new(1, .5), Position = UDim2.new(1, 0, .5, 0), Size = UDim2.fromOffset(0, 20), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = a.Surface, BorderSizePixel = 0, Parent = l})
                        g(d, UDim.new(0, 5))
                        i(d)
                        o(d, 8, 8)
                        f{Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Text = b.Tag or b.Date, TextSize = 11, TextColor3 = a.Muted, TextTruncate = Enum.TextTruncate.None, Parent = d}
                    end
                    local k = b.Content or b.Body
                    if type(b.Changes) == "table" then k = "• " .. table.concat(b.Changes, "\n• ") end
                    if k then
                        f{Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = k, TextSize = 13, FontFace = j.Regular, TextColor3 = a.Muted, TextWrapped = true, TextTruncate = Enum.TextTruncate.None, TextYAlignment = Enum.TextYAlignment.Top, LayoutOrder = 2, Parent = h}
                    end
                end
            end
            if type(b.Build) == "function" then
                l(b.Build, d)
                for b, a in ipairs(d:GetChildren()) do
                    if a:IsA"GuiObject" then a:SetAttribute(p, true) end
                end
            end
            table.insert(r, {Title = b.Name or b.Title or "Page", Icon = b.Icon, Frame = d})
        end
    end
    local d = {}
    local function k(c, e)
        local f = self._homeIndex ~= c
        self._homeIndex = c
        h.Visible = c == 1
        if c == 1 and f and not e then an(h) end
        for i, k in ipairs(r) do
            local g = i == c
            local j = k.Frame
            j.Visible = g
            if g and f and not e then
                for b, a in ipairs(j:GetChildren()) do
                    if a:IsA"GuiObject" then an(a) end
                end
            end
            local h = d[i]
            if h then
                b(h.Frame, {BackgroundTransparency = g and 0 or 1}, .15)
                b(h.Stroke, {Transparency = g and 0 or 1}, .15)
                b(h.Label, {TextColor3 = g and a.Text or a.Muted}, .15)
                if h.Icon then b(h.Icon, {ImageColor3 = g and a.Accent or a.Muted}, .15) end
            end
        end
    end
    for h, l in ipairs(r) do
        local e = c("TextButton", {
            Size = UDim2.fromOffset(0, 32),
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundColor3 = a.Surface2,
            BackgroundTransparency = 1,
            Text = "",
            AutoButtonColor = false,
            LayoutOrder = h,
            Parent = s
        })
        g(e, UDim.new(0, 7))
        local m = i(e, a.Stroke, 1)
        o(e, 12, 12)
        local j
        if l.Icon then
            j = c("ImageLabel", {
                AnchorPoint = Vector2.new(0, .5),
                Position = UDim2.new(0, 0, .5, 0),
                Size = UDim2.fromOffset(14, 14),
                BackgroundTransparency = 1,
                ImageColor3 = a.Muted,
                ScaleType = Enum.ScaleType.Fit,
                Parent = e
            })
            u(j, l.Icon)
        end
        local n = f{Position = UDim2.fromOffset(j and 20 or 0, 0), Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Text = l.Title, TextSize = 13, TextColor3 = a.Muted, TextTruncate = Enum.TextTruncate.None, Parent = e}
        d[h] = {Frame = e, Stroke = m, Label = n, Icon = j}
        e.MouseEnter:Connect(function()
            if self._homeIndex ~= h then
                b(e, {BackgroundTransparency = .4}, .12)
                b(m, {Transparency = .5}, .12)
            end
        end)
        e.MouseLeave:Connect(function()
            if self._homeIndex ~= h then
                b(e, {BackgroundTransparency = 1}, .2)
                b(m, {Transparency = 1}, .2)
            end
        end)
        e.MouseButton1Click:Connect(function() k(h) end)
    end
    k(1)
    m._order = 10
    self.Home = m
    return m
end

function h:Tab(e, v)
    e = n(e, {Title = "Name", Description = "Desc"})
    if v ~= nil and e.Icon == nil then e.Icon = v end
    local d = setmetatable({
        Name = e.Name or "Tab",
        Description = e.Desc,
        Window = self,
        _order = 0,
        _isSettings = e._BuiltInSettings == true,
        _searchVisible = true,
    }, k)
    local h = c("TextButton", {
        Size = UDim2.new(1, 0, 0, 38),
        BackgroundColor3 = a.Surface2,
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
        LayoutOrder = #self.Tabs + 1,
        Parent = self.TabList
    })
    g(h)
    local r = i(h, a.Stroke, 1)
    d._button = h
    local s = e.Icon ~= nil
    if s then
        local b = c("ImageLabel", {
            AnchorPoint = Vector2.new(0, .5),
            Position = UDim2.new(0, 12, .5, 0),
            Size = UDim2.fromOffset(16, 16),
            BackgroundTransparency = 1,
            ImageColor3 = a.Muted,
            ScaleType = Enum.ScaleType.Fit,
            Parent = h
        })
        u(b, e.Icon)
        d._icon = b
    end
    d._label = f{Position = UDim2.fromOffset(s and 36 or 14, 0), Size = UDim2.new(1, -(s and 44 or 22), 1, 0), Text = d.Name, TextColor3 = a.Muted, Parent = h}
    local p = c("Frame", {Name = d.Name, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, Parent = self.Content})
    d._page = p
    f{Position = UDim2.fromOffset(24, 20), Size = UDim2.new(1, -72, 0, 24), Text = d.Name, TextSize = 22, Parent = p}
    if e.Desc then
        f{Position = UDim2.fromOffset(24, 44), Size = UDim2.new(1, -72, 0, 16), Text = e.Desc, TextSize = 13, FontFace = j.Regular, TextColor3 = a.Muted, Parent = p}
    end
    local w = e.Desc and 70 or 58
    local l = c("ScrollingFrame", {
        Position = UDim2.fromOffset(0, w),
        Size = UDim2.new(1, 0, 1, -w),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 2,
        ScrollBarImageColor3 = a.Accent,
        ScrollBarImageTransparency = .5,
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.new(),
        Parent = p
    })
    o(l, 24, 24, 2, 24)
    if m then l:SetAttribute("NoDrag", true) end
    c("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8), Parent = l})
    d.List = l
    local t, q = aJ(p, e.Icon or "layout-grid", e.EmptyText or "Nothing here yet"), 0
    l.ChildAdded:Connect(function(a)
        if a:IsA"GuiObject" then
            q += 1
            t.Visible = false
        end
    end)
    l.ChildRemoved:Connect(function(a)
        if a:IsA"GuiObject" then
            q = math.max(q - 1, 0)
            t.Visible = q <= 0
        end
    end)
    t.Visible = true
    h.MouseEnter:Connect(function()
        if self.CurrentTab ~= d then
            b(h, {BackgroundTransparency = .4}, .12)
            b(r, {Transparency = .5}, .12)
        end
    end)
    h.MouseLeave:Connect(function()
        if self.CurrentTab ~= d then
            b(h, {BackgroundTransparency = 1}, .2)
            b(r, {Transparency = 1}, .2)
        end
    end)
    h.MouseButton1Click:Connect(function() self:SelectTab(d) end)
    d._stroke = r
    if not self._introDone then h.Visible = false end
    table.insert(self.Tabs, d)
    if self.SettingsTab and not d._isSettings then
        local settingsIndex
        for index, tab in ipairs(self.Tabs) do
            if tab == self.SettingsTab then
                settingsIndex = index
                break
            end
        end
        if settingsIndex and settingsIndex < #self.Tabs then
            table.remove(self.Tabs, settingsIndex)
            table.insert(self.Tabs, self.SettingsTab)
        end
        for index, tab in ipairs(self.Tabs) do
            tab._button.LayoutOrder = index
        end
    end
    if not self.CurrentTab and (not d._isSettings or #self.Tabs == 1) then
        task.defer(function()
            if not self.CurrentTab and (not d._isSettings or #self.Tabs == 1) then
                self:SelectTab(d)
            end
        end)
    end
    self:_applySearch(self._searchQuery)
    return d
end

h.CreateTab = h.Tab

function h:Dialog(h)
    local s, t = "TextButton", "TextTransparency"
    h = n(h, {Text = "Content", Message = "Content"})
    if self._dialog then
        local previousDialog = self._dialog
        previousDialog.Close()
        if self._quickSettingsDialog == previousDialog then
            self._quickSettingsDialog = nil
        end
    end
    local d = 18
    local dialogWidth = math.max(300, tonumber(h.Width) or 300)
    local q = c(s, {
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.new(0, 0, 0),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 40,
        Parent = self.Body
    })
    local e = c(s, {
        AnchorPoint = Vector2.new(.5, .5),
        Position = UDim2.new(.5, 0, .5, 10),
        Size = UDim2.fromOffset(dialogWidth, 120),
        BackgroundColor3 = a.Background,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 41,
        Parent = q
    })
    g(e, UDim.new(0, 10))
    local v = i(e, a.Stroke, 1)
    local w = c("UIScale", {Scale = .94, Parent = e})
    local m, u = {}, 0
    if h.Icon then
        local c, b = A(e, h.Icon, a.Accent, UDim2.new(0, d, 0, d + 9))
        b.ImageTransparency = 1
        c.ZIndex = 42
        b.ZIndex = 42
        table.insert(m, {b, "ImageTransparency", 0})
        u = 24
    end
    local y = f{Position = UDim2.fromOffset(d + u, d), Size = UDim2.new(1, -(d * 2 + u), 0, 18), Text = h.Title or "Are you sure?", TextSize = 15, TextTransparency = 1, ZIndex = 42, Parent = e}
    table.insert(m, {y, t, 0})
    local textHeight, customHeight = 0, math.max(0, tonumber(h.ContentHeight) or 0)
    local contentFrame, buttonRow
    local function updateDialogLayout()
        local contentHeight = textHeight
        if contentFrame then
            contentFrame.Position = UDim2.fromOffset(d, d + 24 + textHeight + 8)
            contentFrame.Size = UDim2.new(1, -d * 2, 0, customHeight)
            contentHeight += customHeight + 8
        end
        if buttonRow then
            buttonRow.Position = UDim2.fromOffset(d, d + 24 + contentHeight + 12)
        end
        e.Size = UDim2.fromOffset(dialogWidth, d + 24 + contentHeight + 12 + 34 + d)
    end
    if h.Content then
        local contentLabel = f{Position = UDim2.fromOffset(d, d + 24), Size = UDim2.new(1, -d * 2, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = h.Content, TextSize = 13, FontFace = j.Regular, TextColor3 = a.Muted, TextWrapped = true, TextTransparency = 1, TextTruncate = Enum.TextTruncate.None, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 42, Parent = e}
        table.insert(m, {contentLabel, t, 0})
        textHeight = math.max(contentLabel.TextBounds.Y, 16) + 6
        contentLabel:GetPropertyChangedSignal"TextBounds":Connect(function()
            local nextHeight = math.max(contentLabel.TextBounds.Y, 16) + 6
            if nextHeight ~= textHeight then
                textHeight = nextHeight
                updateDialogLayout()
            end
        end)
    end
    if type(h.ContentBuilder) == "function" then
        contentFrame = c("ScrollingFrame", {
            Name = "DialogContent",
            Position = UDim2.fromOffset(d, d + 24 + textHeight + 8),
            Size = UDim2.new(1, -d * 2, 0, customHeight),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            CanvasSize = UDim2.new(),
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            ScrollBarThickness = 2,
            ScrollBarImageColor3 = a.Accent,
            ZIndex = 42,
            Parent = e
        })
        h.ContentBuilder(contentFrame)
    end
    buttonRow = c("Frame", {Name = "ButtonRow", Position = UDim2.fromOffset(d, d + 24 + textHeight + (contentFrame and customHeight + 8 or 0) + 12), Size = UDim2.new(1, -d * 2, 0, 34), BackgroundTransparency = 1, ZIndex = 42, Parent = e})
    c("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8), Parent = buttonRow})
    updateDialogLayout()
    local k, r = {}, false
    function k.Close()
        if r then return end
        r = true
        if self._dialog == k then self._dialog = nil end
        b(q, {BackgroundTransparency = 1}, .18)
        b(e, {BackgroundTransparency = 1, Position = UDim2.new(.5, 0, .5, 8)}, .18, Enum.EasingStyle.Quint)
        b(w, {Scale = .96}, .18, Enum.EasingStyle.Quint)
        b(v, {Transparency = 1}, .12)
        for c, a in ipairs(m) do b(a[1], {[a[2]] = 1}, .12) end
        task.delay(.2, function() q:Destroy() end)
    end
    k._titleLabel = y
    for q, j in ipairs(h.Buttons or {}) do
        local e = j.Variant == "Primary"
        local d = c(s, {
            Size = UDim2.fromOffset(0, 34),
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundColor3 = e and a.Accent or a.Surface2,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Text = "",
            AutoButtonColor = false,
            ClipsDescendants = true,
            LayoutOrder = q,
            ZIndex = 43,
            Parent = buttonRow
        })
        g(d, UDim.new(0, 7))
        local h = i(d, e and a.Accent or a.Stroke, 1)
        o(d, 14, 14)
        local u = f{Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Text = j.Title or j.Name or "OK", TextSize = 13, TextColor3 = e and a.AccentDark or a.Text, TextXAlignment = Enum.TextXAlignment.Center, TextTransparency = 1, ZIndex = 44, Parent = d}
        local n = e and .12 or 0
        local p = e and .4 or 0
        table.insert(m, {d, "BackgroundTransparency", n})
        table.insert(m, {h, "Transparency", p})
        table.insert(m, {u, t, 0})
        d.MouseEnter:Connect(function()
            if r then return end
            if e then
                b(d, {BackgroundTransparency = 0}, .12)
                b(h, {Transparency = 0}, .12)
            else
                b(h, {Color = a.StrokeHover}, .12)
            end
        end)
        d.MouseLeave:Connect(function()
            if r then return end
            if e then
                b(d, {BackgroundTransparency = n}, .2)
                b(h, {Transparency = p}, .2)
            else
                b(h, {Color = a.Stroke}, .2)
            end
        end)
        d.MouseButton1Click:Connect(function()
            k.Close()
            l(j.Callback)
        end)
    end
    function k.Cancel()
        if r then return end
        k.Close()
        l(h.OnCancel)
    end
    k.Dismissable = h.CloseOnBackdrop ~= false
    if k.Dismissable then q.MouseButton1Click:Connect(k.Cancel) end
    self._dialog = k
    b(q, {BackgroundTransparency = .45}, .25)
    b(e, {BackgroundTransparency = 0, Position = UDim2.fromScale(.5, .5)}, .3, Enum.EasingStyle.Quint)
    b(v, {Transparency = 0}, .25)
    b(w, {Scale = 1}, .4, Enum.EasingStyle.Back)
    for c, a in ipairs(m) do b(a[1], {[a[2]] = a[3]}, .25) end
    return k
end

function h:Confirm(a)
    a = n(a, {Text = "Content", Message = "Content"})
    return self:Dialog{
        Title = a.Title or "Are you sure?",
        Content = a.Content,
        Icon = a.Icon,
        OnCancel = a.OnCancel,
        Buttons = {
            {Title = a.CancelText or "Cancel", Callback = a.OnCancel},
            {Title = a.ConfirmText or "Confirm", Variant = "Primary", Callback = a.Callback}
        }
    }
end

function h:_listen(e, c, a)
    local b = self._inputListeners[e]
    table.insert(b, c)
    local function d()
        for a, d in ipairs(b) do
            if d == c then
                table.remove(b, a)
                break
            end
        end
    end
    if a then
        a._listeners = a._listeners or {}
        table.insert(a._listeners, d)
    end
    return d
end

function h:_indicatorY(a)
    local b = self.TabList
    local c = self.Scale.Scale
    return (a._button.AbsolutePosition.Y - b.AbsolutePosition.Y + a._button.AbsoluteSize.Y / 2) / c + b.Position.Y.Offset
end

function h:_placeIndicator(d)
    local a = self.Indicator
    local c = self:_indicatorY(d)
    if not a.Visible then
        a.Visible = true
        a.Position = UDim2.fromOffset(6, c)
        a.Size = UDim2.fromOffset(3, 0)
    end
    b(a, {Position = UDim2.fromOffset(6, c), Size = UDim2.fromOffset(3, 18)}, .35, Enum.EasingStyle.Back)
end

local function hasNoTranslateAncestor(instance, root)
    while instance and instance ~= root do
        if instance:GetAttribute("NexoraNoTranslate") then return true end
        instance = instance.Parent
    end
    return false
end

local function getLanguageFallback(window, language, source)
    local configured = window._offlineTranslations
    if type(configured) == "table" then
        local languageMap = configured[language]
        if type(languageMap) == "table" and type(languageMap[source]) == "string" then
            return languageMap[source]
        elseif type(configured[source]) == "string" then
            return configured[source]
        end
    end
    local languageMap = getOfflineTranslationMap(configured, language)
    return languageMap and languageMap[source]
end

function h:_collectLanguageStrings()
    local strings, seen = {}, {}
    for _, instance in ipairs(self.Gui:GetDescendants()) do
        local isTextObject = instance:IsA("TextLabel")
            or instance:IsA("TextButton")
            or instance:IsA("TextBox")
        if isTextObject and not hasNoTranslateAncestor(instance, self.Gui) then
            local properties = instance:IsA("TextBox") and {"Text", "PlaceholderText"} or {"Text"}
            for _, property in ipairs(properties) do
                local record = self._translationRecords[instance]
                local propertyRecord = record and record[property]
                local currentText = instance[property]
                local sourceText = propertyRecord and currentText == propertyRecord.Translated
                    and propertyRecord.Source or currentText
                if sourceText ~= "" and not seen[sourceText] then
                    seen[sourceText] = true
                    table.insert(strings, sourceText)
                end
            end
        end
    end
    return strings
end

function h:_watchLanguageText(instance, record, properties)
    if record._watching then return end
    record._watching = true
    for _, property in ipairs(properties) do
        table.insert(self._connections, instance:GetPropertyChangedSignal(property):Connect(function()
            local propertyRecord = record[property]
            if propertyRecord and instance[property] == propertyRecord.Translated then return end
            if self.Language == self._sourceLanguage or self._translationRefreshQueued then return end
            self._translationRefreshQueued = true
            task.defer(function()
                self._translationRefreshQueued = false
                if not self._destroyed and self.Gui.Parent then
                    self:_refreshLanguageTranslations()
                end
            end)
        end))
    end
end

function h:_applyLanguageTranslations(language)
    local cache = self._translationCache[language] or {}
    local isSourceLanguage = language == self._sourceLanguage
    for _, instance in ipairs(self.Gui:GetDescendants()) do
        local isTextObject = instance:IsA("TextLabel")
            or instance:IsA("TextButton")
            or instance:IsA("TextBox")
        if isTextObject and not hasNoTranslateAncestor(instance, self.Gui) then
            local record = self._translationRecords[instance]
            if not record then
                record = {}
                self._translationRecords[instance] = record
            end
            local properties = instance:IsA("TextBox") and {"Text", "PlaceholderText"} or {"Text"}
            self:_watchLanguageText(instance, record, properties)
            for _, property in ipairs(properties) do
                local currentText = instance[property]
                local propertyRecord = record[property]
                local sourceText = propertyRecord and currentText == propertyRecord.Translated
                    and propertyRecord.Source or currentText
                local translatedText = isSourceLanguage and sourceText
                    or cache[sourceText]
                    or getLanguageFallback(self, language, sourceText)
                    or sourceText
                record[property] = {Source = sourceText, Translated = translatedText}
                if translatedText ~= currentText then
                    instance[property] = translatedText
                end
            end
        end
    end
end

function h:_refreshLanguageTranslations()
    local language = self.Language
    self:_applyLanguageTranslations(language)
    if language == self._sourceLanguage or type(self._translationProvider) ~= "function" then
        return
    end

    local cache = self._translationCache[language]
    if not cache then
        cache = {}
        self._translationCache[language] = cache
    end
    local inFlight = self._translationInFlight[language]
    if not inFlight then
        inFlight = {}
        self._translationInFlight[language] = inFlight
    end
    local missing = {}
    for _, sourceText in ipairs(self:_collectLanguageStrings()) do
        if cache[sourceText] == nil and not inFlight[sourceText] then
            table.insert(missing, sourceText)
            inFlight[sourceText] = true
        end
    end
    if #missing == 0 then return end

    task.spawn(function()
        local success, translations = pcall(self._translationProvider, missing, language, self)
        for _, sourceText in ipairs(missing) do
            inFlight[sourceText] = nil
        end
        if self._destroyed then
            return
        end
        if not success or type(translations) ~= "table" then
            warn("[Nexora] translation API failed for " .. language .. "; using offline translations: " .. tostring(translations))
            return
        end

        local translatedCount = 0
        for index, sourceText in ipairs(missing) do
            local translatedText = translations[sourceText]
            if translatedText == nil then translatedText = translations[index] end
            if type(translatedText) == "string" then
                cache[sourceText] = translatedText
                translatedCount += 1
            end
        end
        if translatedCount == 0 and #missing > 0 then
            warn("[Nexora] translation API returned no usable translations for " .. language .. "; using offline translations")
            return
        end
        if self.Language == language then
            self:_applyLanguageTranslations(language)
        end
    end)
end

function h:SetLanguage(language, refreshOnly)
    if not refreshOnly then
        if type(language) ~= "string" or not table.find(self.LanguageOptions, language) then
            warn("[Nexora] unsupported language: " .. tostring(language))
            return false
        end
        self.Language = language
        l(self._languageChangedCallback, language, self)
    end

    self:_refreshLanguageTranslations()
    local fallback = getOfflineTranslationMap(self._offlineTranslations, self.Language)
    if self._quickSettingsThemeControl then
        self._quickSettingsThemeControl:SetTitle(fallback.Theme or "Theme")
    end
    if self._quickSettingsLanguageControl then
        self._quickSettingsLanguageControl:SetTitle(fallback.Language or "Language")
    end
    return true
end

function h:SelectTab(c)
    if type(c) == "string" then
        for b, a in ipairs(self.Tabs) do
            if a.Name == c then
                c = a
                break
            end
        end
    end
    if type(c) ~= "table" then return end
    if self._quickSettingsDialog then
        self._quickSettingsDialog.Close()
        self._quickSettingsDialog = nil
    end
    if self.CurrentTab == c then return end
    local d = self.CurrentTab
    self.CurrentTab = c
    self:_settleTransition()
    local f = (self._transitionGeneration or 0) + 1
    self._transitionGeneration = f
    if d then
        b(d._button, {BackgroundTransparency = 1}, .2)
        b(d._stroke, {Transparency = 1}, .2)
        b(d._label, {TextColor3 = a.Muted}, .2)
        if d._icon then b(d._icon, {ImageColor3 = a.Muted}, .2) end
        local c = self._outLayer
        d._page.Parent = c
        self._outPage = d._page
        c.GroupTransparency = 0
        c.Position = UDim2.fromOffset(0, 0)
        c.Visible = true
        b(c, {GroupTransparency = 1, Position = UDim2.fromOffset(0, -10)}, .18)
        task.delay(.18, function()
            if self._transitionGeneration == f then self:_settleOut() end
        end)
    end
    b(c._button, {BackgroundTransparency = 0}, .2)
    b(c._stroke, {Transparency = 0}, .2)
    b(c._label, {TextColor3 = a.Text}, .2)
    if c._icon then b(c._icon, {ImageColor3 = a.Accent}, .2) end
    self:_placeIndicator(c)
    local e = c._page
    e.Position = UDim2.fromOffset(0, 0)
    e.Visible = true
    e.Parent = self._inLayer
    self._inPage = e
    aL(self._inLayer)
    task.delay(.32, function()
        if self._transitionGeneration == f then self:_settleIn() end
    end)
end

function h:_settleOut()
    local a = self._outPage
    if a then
        a.Parent = self.Content
        a.Visible = false
        self._outPage = nil
    end
    self._outLayer.Visible = false
end

function h:_settleIn()
    local a = self._inPage
    if a then
        a.Parent = self.Content
        a.Position = UDim2.fromOffset(0, 0)
        self._inPage = nil
    end
    self._inLayer.Visible = false
end

function h:_settleTransition()
    self:_settleOut()
    self:_settleIn()
end

function h:Toggle(a)
    if not self._introDone then return end
    if a == nil then a = not self.Open end
    if a == self.Open then return end
    self.Open = a
    if a then
        self.Root.Visible = true
        b(self.Scale, {Scale = self._fitScale or 1}, .4, Enum.EasingStyle.Back)
        b(self.Body, {GroupTransparency = 0}, .25)
        b(self.BodyStroke, {Transparency = 0}, .25)
        b(self.Shadow, {ImageTransparency = .6}, .3)
    else
        if self._quickSettingsDialog then
            self._quickSettingsDialog.Close()
            self._quickSettingsDialog = nil
        end
        b(self.Scale, {Scale = (self._fitScale or 1) * .94}, .2, Enum.EasingStyle.Quint)
        b(self.Body, {GroupTransparency = 1}, .16)
        b(self.BodyStroke, {Transparency = 1}, .12)
        b(self.Shadow, {ImageTransparency = 1}, .16)
        task.delay(.2, function()
            if not self.Open then self.Root.Visible = false end
        end)
    end
end

function h:SetKeepOnScreen(a)
    self.KeepOnScreen = a ~= false
    if self.KeepOnScreen then self:_clampToScreen() end
end

function h:SetKeybind(a)
    a = F(a)
    if not a then return end
    self.Keybind = a
    self._keyChipLabel.Text = W(a)
end

function h:SetTitle(a) self._titleLabel.Text = tostring(a) end
function h:SetSubtitle(a) self._subtitleLabel.Text = tostring(a) end
function h:SetIcon(a) u(self._logo, a) end

function h:Notify(d)
    local h = "Frame"
    d = n(d, {Text = "Content", Message = "Content", Image = "Icon"})
    local u = d.Duration or 4
    local t = aB[d.Type]
    local r = t and a[t] or a.Accent
    local C = t and d.Type ~= "Info" and r or a.Text
    self._notifyOrder += 1
    local k = c(h, {Size = UDim2.new(1, 0, 0, 0), BackgroundTransparency = 1, LayoutOrder = self._notifyOrder, Parent = self.NotifyHolder})
    local s = c(h, {Position = UDim2.fromOffset(320, 0), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = k})
    local w = c("ImageLabel", {
        Position = UDim2.fromOffset(-20, -20),
        Size = UDim2.new(1, 40, 1, 40),
        BackgroundTransparency = 1,
        Image = v.Shadow,
        ImageColor3 = Color3.new(0, 0, 0),
        ImageTransparency = 1,
        ScaleType = Enum.ScaleType.Slice,
        SliceCenter = Rect.new(49, 49, 450, 450),
        ZIndex = 0,
        Parent = s
    })
    local e = c("CanvasGroup", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = a.Background, BorderSizePixel = 0, GroupTransparency = 1, Parent = s})
    g(e, UDim.new(0, 10))
    local D = i(e, a.Stroke)
    T(e)
    z(e, UDim2.fromOffset(260, 120), UDim2.new(1, -10, 0, -10), .86, 90)
    local l = c(h, {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = e})
    o(l, 16, 16, 14, 24)
    local m = 0
    local E = c(h, {Position = UDim2.fromOffset(0, 14), Size = UDim2.new(0, 2, 1, -28), BackgroundColor3 = r, BorderSizePixel = 0, Parent = e})
    g(E, UDim.new(1, 0))
    if d.Icon then
        A(l, d.Icon, r, UDim2.new(0, 0, 0, 8))
        m = 24
    end
    f{Position = UDim2.fromOffset(m, 0), Size = UDim2.new(1, -28 - m, 0, 16), Text = d.Title or "Notification", TextSize = 14, TextColor3 = C, Parent = l}
    local p = c("TextButton", {
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, 6, 0, -5),
        Size = UDim2.fromOffset(24, 24),
        BackgroundTransparency = 1,
        Text = "×",
        TextColor3 = a.Muted,
        TextSize = 22,
        FontFace = j.Bold,
        AutoButtonColor = false,
        Parent = l
    })
    p.MouseEnter:Connect(function() b(p, {TextColor3 = a.Text}, .15) end)
    p.MouseLeave:Connect(function() b(p, {TextColor3 = a.Muted}, .2) end)
    if d.Content then
        f{Position = UDim2.fromOffset(m, 21), Size = UDim2.new(1, -m, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = d.Content, TextSize = 13, FontFace = j.Regular, TextColor3 = a.Muted, TextWrapped = true, TextTruncate = Enum.TextTruncate.None, TextYAlignment = Enum.TextYAlignment.Top, Parent = l}
    end
    local x = c(h, {AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 16, 1, -8), Size = UDim2.new(1, -32, 0, 3), BackgroundColor3 = a.Surface3, BorderSizePixel = 0, Parent = e})
    g(x, UDim.new(1, 0))
    local y = c(h, {Size = UDim2.fromScale(1, 1), BackgroundColor3 = r, BorderSizePixel = 0, Parent = x})
    g(y, UDim.new(1, 0))
    task.defer(function()
        if k.Parent then b(k, {Size = UDim2.new(1, 0, 0, e.AbsoluteSize.Y)}, .3, Enum.EasingStyle.Quint) end
    end)
    b(s, {Position = UDim2.fromOffset(0, 0)}, .5, Enum.EasingStyle.Back)
    b(e, {GroupTransparency = 0}, .3)
    b(w, {ImageTransparency = .6}, .4)
    b(y, {Size = UDim2.fromScale(0, 1)}, u, Enum.EasingStyle.Linear)
    local B = false
    local function q()
        if B then return end
        B = true
        for a, b in ipairs(self._toasts) do
            if b == q then table.remove(self._toasts, a); break end
        end
        b(s, {Position = UDim2.fromOffset(320, 0)}, .3, Enum.EasingStyle.Quint)
        b(e, {GroupTransparency = 1}, .2)
        b(D, {Transparency = 1}, .15)
        b(w, {ImageTransparency = 1}, .2)
        task.delay(.22, function()
            k.ClipsDescendants = true
            b(k, {Size = UDim2.new(1, 0, 0, -4)}, .22, Enum.EasingStyle.Quint)
            task.delay(.24, function() k:Destroy() end)
        end)
    end
    task.delay(u, q)
    p.MouseButton1Click:Connect(q)
    table.insert(self._toasts, q)
    while #self._toasts > self.MaxNotifications do
        local a = table.remove(self._toasts, 1)
        a()
    end
    return {Dismiss = q}
end

function h:Destroy()
    if self._destroyed then return end
    self._destroyed = true
    for a, b in ipairs(e.Windows) do
        if b == self then
            table.remove(e.Windows, a)
            break
        end
    end
    for b, a in ipairs(self._connections) do a:Disconnect() end
    self._connections = {}
    for a, b in pairs(self.Flags) do
        if e.Flags[a] == b then e.Flags[a] = nil end
    end
    self.Flags = {}
    b(self.Scale, {Scale = .9}, .2)
    b(self.Body, {GroupTransparency = 1}, .2)
    b(self.BodyStroke, {Transparency = 1}, .12)
    b(self.Shadow, {ImageTransparency = 1}, .2)
    task.delay(.22, function() self.Gui:Destroy() end)
end

return e
