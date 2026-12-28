local HttpService = game:GetService("HttpService")
local Translator = {}
Translator.__index = Translator

local Languages = {
    English = "en",
    Filipino = "fil",
    Indonesian = "id",
    Spanish = "es",
    French = "fr",
    German = "de",
    Japanese = "ja",
    Korean = "ko",
    Vietnamese = "vi",
    Thai = "th",
    Russian = "ru",
    Portuguese = "pt",
    Turkish = "tr",
    Hindi = "hi",
    ["Chinese Simplified"] = "zh-cn",
    ["Chinese Traditional"] = "zh-tw",
    Arabic = "ar",
    Italian = "it",
    Polish = "pl",
    Dutch = "nl",
    Ukrainian = "uk",
    Malay = "ms",
    Bengali = "bn",
    Urdu = "ur",
    Persian = "fa",
    Romanian = "ro",
    Czech = "cs",
    Greek = "el",
    Swedish = "sv",
    Hungarian = "hu",
    Danish = "da",
    Finnish = "fi",
    Norwegian = "no",
    Hebrew = "he",
    Slovak = "sk",
    Bulgarian = "bg",
    Croatian = "hr",
    Serbian = "sr",
    Lithuanian = "lt",
    Latvian = "lv",
    Slovenian = "sl",
}

local Endpoint = "https://translate.googleapis.com/translate_a/single?client=gtx&sl=auto&tl=%s&dt=t&q=%s"

Translator.Languages = Languages
Translator.Current = "en"
Translator.Cache = {}
Translator.Originals = setmetatable({}, { __mode = "k" })
Translator.Queue = {}
Translator.Working = false
Translator.RequestDelay = 0.15

local function getLanguageCode(language)
    if type(language) ~= "string" then return nil end
    if Languages[language] then return Languages[language] end
    local lower = string.lower(language)
    for name, code in pairs(Languages) do
        if string.lower(name) == lower then return code end
    end
    for _, code in pairs(Languages) do
        if code == lower then return code end
    end
end

local function requestTranslation(text, target)
    local url = string.format(Endpoint, target, HttpService:UrlEncode(text))
    local ok, response = pcall(function()
        return game:HttpGet(url)
    end)
    if not ok then
        return nil, "HTTP request failed: " .. tostring(response)
    end

    local decodedOk, data = pcall(function()
        return HttpService:JSONDecode(response)
    end)
    if not decodedOk or type(data) ~= "table" or type(data[1]) ~= "table" then
        return nil, "Invalid Google Translate response"
    end

    local parts = {}
    for _, segment in ipairs(data[1]) do
        if type(segment) == "table" and type(segment[1]) == "string" then
            parts[#parts + 1] = segment[1]
        end
    end

    if #parts == 0 then
        return nil, "No translated text returned"
    end

    return table.concat(parts)
end

function Translator:SetLanguage(language)
    local code = getLanguageCode(language)
    if not code then
        return false, "Unsupported language: " .. tostring(language)
    end
    self.Current = code
    return true
end

function Translator:GetLanguage()
    return self.Current
end

function Translator:Translate(text, language)
    text = tostring(text or "")
    if text == "" or text:match("^%s+$") then return text end

    local target = getLanguageCode(language) or self.Current
    if target == "en" then return text end

    local key = target .. "\0" .. text
    if self.Cache[key] then return self.Cache[key] end

    local translated, err = requestTranslation(text, target)
    if not translated then
        warn("[Nexora Translator] " .. tostring(err))
        return text
    end

    self.Cache[key] = translated
    return translated
end

function Translator:Apply(root, language)
    if not root then return false, "A GUI root is required" end
    local target = getLanguageCode(language) or self.Current
    if target == "en" then
        return self:Restore(root)
    end

    local elements = {}
    local function collect(object)
        if object:IsA("TextLabel") or object:IsA("TextButton") or object:IsA("TextBox") then
            elements[#elements + 1] = object
        end
    end

    collect(root)
    for _, object in ipairs(root:GetDescendants()) do
        collect(object)
    end

    task.spawn(function()
        for _, object in ipairs(elements) do
            if object.Parent then
                if self.Originals[object] == nil then
                    self.Originals[object] = {
                        Text = object.Text,
                        PlaceholderText = object:IsA("TextBox") and object.PlaceholderText or nil,
                    }
                end

                local original = self.Originals[object]
                if original.Text and original.Text ~= "" then
                    object.Text = self:Translate(original.Text, target)
                end
                if object:IsA("TextBox") and original.PlaceholderText and original.PlaceholderText ~= "" then
                    object.PlaceholderText = self:Translate(original.PlaceholderText, target)
                end
                task.wait(self.RequestDelay)
            end
        end
    end)

    return true
end

function Translator:Restore(root)
    if not root then return false, "A GUI root is required" end

    local function restore(object)
        local original = self.Originals[object]
        if original then
            object.Text = original.Text
            if object:IsA("TextBox") and original.PlaceholderText then
                object.PlaceholderText = original.PlaceholderText
            end
        end
    end

    restore(root)
    for _, object in ipairs(root:GetDescendants()) do
        restore(object)
    end
    return true
end

function Translator:GetLanguages()
    local names = {}
    for name in pairs(Languages) do
        names[#names + 1] = name
    end
    table.sort(names)
    return names
end

return setmetatable(Translator, Translator)
