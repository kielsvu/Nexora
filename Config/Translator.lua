local H = game:GetService"HttpService"
local Localization = game:GetService"LocalizationService"
local translations = {} -- [language][source] = translated string, or false while pending/failed
local warned = false

local function languageCode(language)
    if language == false then return nil end
    if type(language) ~= "string" or language == "auto" then language = Localization.RobloxLocaleId end
    language = language:lower()
    local code = language:match"^%a+"
    if not code or code == "en" then return nil end
    if code == "zh" then return language == "zh-tw" and "zh-TW" or "zh-CN" end
    return code
end

-- shortcut: unofficial free Google endpoint, one request per new string; switch to a keyed API or built-in tables if it rate limits
local function fetchTranslation(text, code)
    local url = "https://translate.googleapis.com/translate_a/single?client=gtx&sl=en&dt=t&tl="
        .. code .. "&q=" .. H:UrlEncode(text)
    local data = H:JSONDecode(game:HttpGet(url))
    local parts = {}
    for _, part in ipairs(data[1]) do table.insert(parts, part[1]) end
    return table.concat(parts)
end

local function translateProperty(object, property, code)
    local cache = translations[code] or {}
    translations[code] = cache
    local source, shown
    local function apply()
        local text = object[property]
        if text == shown or object:GetAttribute"NexoraNoTranslate" then return end
        source, shown = text, nil
        if not text:find"%a" and not text:find"[\128-\255]" then return end
        if cache[text] == nil then
            cache[text] = false
            local ok, result = pcall(fetchTranslation, text, code)
            if ok and result ~= "" then
                cache[text] = result
            elseif not warned then
                warned = true
                warn("[Nexora] translation failed: " .. tostring(result))
            end
        end
        -- another label may be fetching the same string
        local waited = 0
        while cache[text] == false and waited < 5 do waited += task.wait(.1) end
        if cache[text] and source == text and object[property] == text then
            shown = cache[text]
            object[property] = shown
        end
    end
    object:GetPropertyChangedSignal(property):Connect(apply)
    task.defer(apply) -- deferred so NexoraNoTranslate can be set after creation
end

return function(gui, language)
    local code = languageCode(language)
    if not code then return end
    gui.DescendantAdded:Connect(function(object)
        if object:IsA"TextLabel" or object:IsA"TextButton" then
            translateProperty(object, "Text", code)
        elseif object:IsA"TextBox" then
            translateProperty(object, "PlaceholderText", code) -- never the typed text
        end
    end)
end
