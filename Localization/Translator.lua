local HttpService = game:GetService("HttpService")
local Translator = {}
Translator.__index = Translator

local ROOT = "https://raw.githubusercontent.com/kielsvu/Nexora/refs/heads/main/Localization/"
local Endpoint = "https://translate.googleapis.com/translate_a/single?client=gtx&sl=auto&tl=%s&dt=t&q=%s"

local function fetchModule(path)
    local ok, result = pcall(function()
        local source = game:HttpGet(ROOT .. path)
        local chunk, compileError = loadstring(source)
        assert(type(chunk) == "function", compileError or "module compile failed")
        return chunk()
    end)
    if ok and type(result) == "table" then return result end
    warn("[Nexora Translator] Could not load " .. path .. ": " .. tostring(result))
    return {}
end

local Languages = fetchModule("Languages.lua")
local Dictionaries = {}
local DictionaryFiles = {
    English = "Translations/English.lua",
    Filipino = "Translations/Filipino.lua",
    Japanese = "Translations/Japanese.lua",
    Korean = "Translations/Korean.lua",
    ["Chinese Simplified"] = "Translations/Chinese.lua",
    ["Chinese Traditional"] = "Translations/Chinese.lua",
}

for name, path in pairs(DictionaryFiles) do
    Dictionaries[name] = fetchModule(path)
end

local function languageName(value)
    if type(value) ~= "string" then return "English" end
    if Languages[value] then return value end
    local lowered = string.lower(value)
    for name, info in pairs(Languages) do
        if string.lower(name) == lowered then return name end
        if type(info) == "table" and string.lower(info.Code) == lowered then return name end
    end
    return "English"
end

local function encode(text)
    return HttpService:UrlEncode(text)
end

local function googleTranslate(text, target)
    local info = Languages[target]
    if not info or info.Code == "en" then return text end

    local url = string.format(Endpoint, info.Code, encode(text))
    local requestFn = (syn and syn.request) or http_request or request
    local response

    if type(requestFn) == "function" then
        local ok, result = pcall(requestFn, {
            Url = url,
            Method = "GET",
            Headers = { ["Accept"] = "application/json" }
        })
        if not ok then return nil, tostring(result) end
        response = result
        if type(response) ~= "table" then return nil, "Unexpected HTTP response" end
        local status = response.StatusCode or response.Status or 0
        if status == 429 then return nil, "Google rate limit (429)" end
        if status < 200 or status >= 300 then
            return nil, "Google HTTP status " .. tostring(status)
        end
        response = response.Body
    else
        local ok, result = pcall(function() return game:HttpGet(url) end)
        if not ok then return nil, tostring(result) end
        response = result
    end

    local ok, data = pcall(function() return HttpService:JSONDecode(response) end)
    if not ok or type(data) ~= "table" or type(data[1]) ~= "table" then
        return nil, "Invalid Google response"
    end

    local parts = {}
    for _, segment in ipairs(data[1]) do
        if type(segment) == "table" and type(segment[1]) == "string" then
            parts[#parts + 1] = segment[1]
        end
    end
    if #parts == 0 then return nil, "Empty translation" end
    return table.concat(parts)
end

function Translator.new(options)
    options = options or {}
    return setmetatable({
        Language = languageName(options.Language or "English"),
        Cache = {},
        Originals = setmetatable({}, { __mode = "k" }),
        Connections = setmetatable({}, { __mode = "k" }),
        Queue = {},
        Busy = false,
        RequestDelay = options.RequestDelay or 1.0,
        CooldownUntil = 0,
        MaxQueue = options.MaxQueue or 250,
        Dictionaries = Dictionaries,
    }, Translator)
end

function Translator:GetLanguages()
    local result = {}
    for name in pairs(Languages) do result[#result + 1] = name end
    table.sort(result)
    return result
end

function Translator:GetLanguage()
    return self.Language
end

function Translator:SetLanguage(language)
    local selected = languageName(language)
    if not Languages[selected] then return false, "Unknown language" end
    self.Language = selected
    return true
end

function Translator:Translate(text, language)
    text = tostring(text or "")
    if text == "" then return text end

    local selected = languageName(language or self.Language)
    if selected == "English" then return text end

    local dictionary = self.Dictionaries[selected] or {}
    if dictionary[text] then return dictionary[text] end

    local code = Languages[selected].Code
    local key = code .. "\0" .. text
    if self.Cache[key] then return self.Cache[key] end

    if os.clock() < self.CooldownUntil then return text end
    local translated, err = googleTranslate(text, selected)
    if not translated then
        if tostring(err):find("429", 1, true) then
            self.CooldownUntil = os.clock() + 60
        end
        warn("[Nexora Translator] " .. tostring(err))
        return text
    end

    self.Cache[key] = translated
    return translated
end

function Translator:_remember(object)
    if self.Originals[object] then return end
    if object:IsA("TextLabel") or object:IsA("TextButton") or object:IsA("TextBox") then
        self.Originals[object] = {
            Text = object.Text,
            PlaceholderText = object:IsA("TextBox") and object.PlaceholderText or nil,
        }
    end
end

function Translator:_translateObject(object)
    if not object.Parent or object:GetAttribute("NexoraNoTranslate") then return end
    self:_remember(object)
    local original = self.Originals[object]
    if not original then return end

    if original.Text and original.Text ~= "" then
        object.Text = self:Translate(original.Text)
    end
    if object:IsA("TextBox") and original.PlaceholderText and original.PlaceholderText ~= "" then
        object.PlaceholderText = self:Translate(original.PlaceholderText)
    end
end

function Translator:_startQueue()
    if self.Busy then return end
    self.Busy = true
    task.spawn(function()
        while #self.Queue > 0 do
            local object = table.remove(self.Queue, 1)
            if object and object.Parent then
                self:_translateObject(object)
                task.wait(self.RequestDelay)
            end
        end
        self.Busy = false
    end)
end

function Translator:_enqueue(object)
    if #self.Queue >= self.MaxQueue then return end
    self:_remember(object)
    self.Queue[#self.Queue + 1] = object
    self:_startQueue()
end

function Translator:Apply(root)
    if not root then return false, "GUI root required" end
    local function add(object)
        if object:IsA("TextLabel") or object:IsA("TextButton") or object:IsA("TextBox") then
            self:_enqueue(object)
        end
    end

    add(root)
    for _, object in ipairs(root:GetDescendants()) do add(object) end

    if not self.Connections[root] then
        self.Connections[root] = root.DescendantAdded:Connect(function(object)
            add(object)
        end)
    end
    return true
end

function Translator:Restore(root)
    if not root then return false end
    local function restore(object)
        local original = self.Originals[object]
        if original then
            object.Text = original.Text
            if object:IsA("TextBox") and original.PlaceholderText ~= nil then
                object.PlaceholderText = original.PlaceholderText
            end
        end
    end
    restore(root)
    for _, object in ipairs(root:GetDescendants()) do restore(object) end
    return true
end

function Translator:Destroy()
    for _, connection in pairs(self.Connections) do
        pcall(function() connection:Disconnect() end)
    end
    self.Connections = setmetatable({}, { __mode = "k" })
    self.Queue = {}
end

return Translator
