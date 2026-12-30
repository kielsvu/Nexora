local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nexora = require(ReplicatedStorage:WaitForChild("Nexora"))

local studioTheme = {
    Name = "Studio Preview",
    Background = Color3.fromRGB(20, 16, 20),
    Surface = Color3.fromRGB(24, 19, 24),
    Surface2 = Color3.fromRGB(28, 22, 28),
    Surface3 = Color3.fromRGB(42, 36, 43),
    Stroke = Color3.fromRGB(40, 32, 41),
    StrokeHover = Color3.fromRGB(88, 70, 90),
    Accent = Color3.fromRGB(235, 199, 246),
    AccentDark = Color3.fromRGB(24, 18, 26),
    Text = Color3.fromRGB(233, 229, 234),
    Muted = Color3.fromRGB(138, 127, 139),
    Glow = Color3.fromRGB(226, 218, 230),
    Warning = Color3.fromRGB(240, 176, 108),
    Success = Color3.fromRGB(150, 220, 170),
    Error = Color3.fromRGB(240, 120, 120),
}

local studioRoseTheme = table.clone(studioTheme)
studioRoseTheme.Name = "Studio Rose"
studioRoseTheme.Background = Color3.fromRGB(22, 14, 18)
studioRoseTheme.Surface = Color3.fromRGB(28, 17, 23)
studioRoseTheme.Surface2 = Color3.fromRGB(36, 20, 29)
studioRoseTheme.Surface3 = Color3.fromRGB(52, 31, 41)
studioRoseTheme.Stroke = Color3.fromRGB(50, 29, 38)
studioRoseTheme.StrokeHover = Color3.fromRGB(110, 63, 82)
studioRoseTheme.Accent = Color3.fromRGB(255, 154, 190)
studioRoseTheme.AccentDark = Color3.fromRGB(38, 13, 24)

Nexora:AddTheme("Studio Preview", studioTheme)
Nexora:AddTheme("Studio Rose", studioRoseTheme)

local window = Nexora:Window({
    Title = "Nexora Studio Preview",
    Subtitle = "Real Nexora controls in Roblox Studio",
    Theme = studioTheme,
    Home = {
        Name = "Home",
        Greeting = "Glass UI preview",
        BackgroundUrl = "",
        ProfileImage = "",
        Stats = {"FPS", "Ping"},
    },
    Loading = false,
    OpenButton = false,
    ConfigurationSaving = {Enabled = false},
    OfflineTranslations = {
        Spanish = {
            ["Nexora Studio Preview"] = "Vista previa de Nexora Studio",
            ["Real Nexora controls in Roblox Studio"] = "Controles reales de Nexora en Roblox Studio",
            Controls = "Controles",
            Dialogs = "Diálogos",
            ["Preview the library's interactive controls"] = "Vista previa de los controles interactivos",
            ["Preview dialogs and theme notifications"] = "Vista previa de diálogos y notificaciones de temas",
            ["Studio preview"] = "Vista previa de Studio",
            ["Glass UI preview"] = "Vista previa de la interfaz",
            Status = "Estado",
            Ready = "Listo",
            ["Show notification"] = "Mostrar notificación",
            ["Preview a local Nexora notification"] = "Vista previa de una notificación local de Nexora",
            ["Example toggle"] = "Interruptor de ejemplo",
            ["Example slider"] = "Control deslizante de ejemplo",
            ["Example dropdown"] = "Menú desplegable de ejemplo",
            ["Example input"] = "Entrada de ejemplo",
            ["Example keybind"] = "Atajo de teclado de ejemplo",
            ["Example color"] = "Color de ejemplo",
            ["Example stepper"] = "Incrementador de ejemplo",
            ["Example progress"] = "Progreso de ejemplo",
            ["Show confirmation"] = "Mostrar confirmación",
            ["Reset progress"] = "Restablecer progreso",
            ["The confirmation dialog is rendered by Nexora."] = "Nexora muestra este cuadro de confirmación.",
            ["Looks good"] = "Aceptar",
        },
    },
})

local controlsTab = window:Tab({
    Name = "Controls",
    Desc = "Preview the library's interactive controls",
})

controlsTab:Paragraph({
    Name = "Studio preview",
    Content = "This LocalScript previews Nexora's real controls and built-in Settings tab. Use the gear to change themes or languages, and the Settings tab to test JSON profile import and export.",
})

local statusLabel = controlsTab:Label({
    Name = "Status",
    Text = "Ready",
})

controlsTab:Button({
    Name = "Show notification",
    Desc = "Preview a local Nexora notification",
    Callback = function()
        window:Notify({
            Title = "Studio preview",
            Content = "The notification UI is working.",
            Type = "Success",
        })
    end,
})

controlsTab:Toggle({
    Name = "Example toggle",
    Flag = "studioExampleToggle",
    Default = true,
    Callback = function(value)
        statusLabel:Set("Toggle: " .. tostring(value))
    end,
})

controlsTab:Slider({
    Name = "Example slider",
    Flag = "studioExampleSlider",
    Min = 0,
    Max = 100,
    Increment = 1,
    Default = 42,
    Callback = function(value)
        statusLabel:Set("Slider: " .. tostring(value))
    end,
})

controlsTab:Dropdown({
    Name = "Example dropdown",
    Flag = "studioExampleDropdown",
    Options = {"Alpha", "Beta", "Gamma", "Delta"},
    Default = "Alpha",
    SearchAfter = 3,
    Callback = function(value)
        statusLabel:Set("Dropdown: " .. tostring(value))
    end,
})

controlsTab:Input({
    Name = "Example input",
    Flag = "studioExampleInput",
    Placeholder = "Type something",
    Callback = function(value)
        statusLabel:Set("Input: " .. value)
    end,
})

controlsTab:Keybind({
    Name = "Example keybind",
    Flag = "studioExampleKeybind",
    Default = Enum.KeyCode.K,
    Callback = function(value)
        statusLabel:Set("Keybind: " .. tostring(value))
    end,
})

controlsTab:ColorPicker({
    Name = "Example color",
    Flag = "studioExampleColor",
    Default = Color3.fromRGB(235, 199, 246),
    Callback = function(value)
        statusLabel:Set("Color: #" .. value:ToHex())
    end,
})

controlsTab:Stepper({
    Name = "Example stepper",
    Flag = "studioExampleStepper",
    Min = 0,
    Max = 10,
    Step = 1,
    Default = 3,
    Callback = function(value)
        statusLabel:Set("Stepper: " .. tostring(value))
    end,
})

local progress = controlsTab:Progress({
    Name = "Example progress",
    Default = 0.65,
})

local dialogsTab = window:Tab({
    Name = "Dialogs",
    Desc = "Preview dialogs and theme notifications",
})

dialogsTab:Button({
    Name = "Show confirmation",
    Callback = function()
        window:Confirm({
            Title = "Studio confirmation",
            Content = "The confirmation dialog is rendered by Nexora.",
            ConfirmText = "Looks good",
            Callback = function()
                progress:Set(1)
                statusLabel:Set("Dialog confirmed")
            end,
        })
    end,
})

dialogsTab:Button({
    Name = "Reset progress",
    Callback = function()
        progress:Set(0.65)
    end,
})

script.Destroying:Connect(function()
    window:Destroy()
end)
