--[[
    OBSCURA UI  —  v1.0.0
    A dense, dark, keybind-heavy interface library for Roblox.

    Architecturally inspired by Obsidian / Linoria (deividcomsono/Obsidian):
    same hardened parenting + registry/theme model, same Toggles/Options
    global tables, same element vocabulary — but a different skin, a
    different layout engine (AutomaticSize instead of manual reflow),
    collapsible groupboxes, live resizing, built-in config manager and a
    different popup system.

    Usage:
        local Library = loadstring(game:HttpGet("..."))()
        local Window  = Library:CreateWindow({ Title = "Crypt", TitleAccent = "Havoc" })

    Returns: Library
]]

--// Services ////////////////////////////////////////////////////////////////

local cloneref = cloneref or function(o) return o end

local Players           = cloneref(game:GetService("Players"))
local UserInputService   = cloneref(game:GetService("UserInputService"))
local TweenService       = cloneref(game:GetService("TweenService"))
local RunService         = cloneref(game:GetService("RunService"))
local TextService        = cloneref(game:GetService("TextService"))
local HttpService        = cloneref(game:GetService("HttpService"))
local CoreGui            = cloneref(game:GetService("CoreGui"))
local Teams              = cloneref(game:GetService("Teams"))
local GuiService         = cloneref(game:GetService("GuiService"))
local InsertService      = cloneref(game:GetService("InsertService"))

local LocalPlayer = Players.LocalPlayer

--// Hardened environment shims /////////////////////////////////////////////

local getgenv       = getgenv       or function() return _G end
local gethui        = gethui
local protectgui    = (syn and syn.protect_gui) or (secure_call and nil) or protect_gui or protectgui
local setfpscap     = setfpscap

local hasFS = (typeof(writefile) == "function")
    and (typeof(readfile) == "function")
    and (typeof(isfolder) == "function")
    and (typeof(makefolder) == "function")
    and (typeof(listfiles) == "function")

--// Library /////////////////////////////////////////////////////////////////

local Library = {
    Name    = "Obscura",
    Version = "1.0.0",

    -- public state tables (mirrors Obsidian's API surface)
    Toggles = {},
    Options = {},

    -- internals
    Registry       = {},
    RegistryMap    = {},
    TextObjects    = {},
    Signals        = {},
    UnloadHooks    = {},
    KeyPickers     = {},
    DependencyBoxes = {},
    OpenedFrames   = {},
    Notifications  = {},
    Tabs           = {},

    Unloaded   = false,
    Toggled    = true,
    CanDrag    = true,
    Scale      = 1,
    FontSize   = 12,

    -- One motion scale for the whole library, so nothing feels out of step.
    Motion = {
        Press = 0.06,   -- instant feedback under the cursor
        Hover = 0.10,
        State = 0.14,   -- a control changing value
        Panel = 0.20,   -- something appearing or leaving
    },
    MinSize    = Vector2.new(470, 340),
    CornerRadius = 4,
    WindowRadius = 6,
    ToggleKeybind = Enum.KeyCode.RightShift,
    NotifySide = "Right",
    IgnoreIndexes = {},

    ActivePopup = nil,
    MouseOverFrames = 0,
}

Library.__index = Library

--// Colour schemes //////////////////////////////////////////////////////////

Library.Themes = {
    ["Crypt Default"] = {
        Background = Color3.fromRGB(9, 10, 14),
        Surface    = Color3.fromRGB(15, 17, 22),
        Raised     = Color3.fromRGB(21, 24, 31),
        Hover      = Color3.fromRGB(28, 32, 41),
        Outline    = Color3.fromRGB(37, 42, 53),
        Accent     = Color3.fromRGB(0, 162, 255),
        AccentDark = Color3.fromRGB(0, 94, 150),
        Text       = Color3.fromRGB(226, 232, 240),
        SubText    = Color3.fromRGB(132, 142, 158),
        Dim        = Color3.fromRGB(86, 93, 106),
        Risky      = Color3.fromRGB(255, 84, 84),
        Good       = Color3.fromRGB(86, 214, 126),
    },
    ["Ember"] = {
        Background = Color3.fromRGB(14, 10, 9),
        Surface    = Color3.fromRGB(22, 16, 14),
        Raised     = Color3.fromRGB(31, 23, 20),
        Hover      = Color3.fromRGB(42, 31, 26),
        Outline    = Color3.fromRGB(58, 42, 35),
        Accent     = Color3.fromRGB(255, 122, 41),
        AccentDark = Color3.fromRGB(142, 63, 16),
        Text       = Color3.fromRGB(240, 232, 226),
        SubText    = Color3.fromRGB(160, 140, 130),
        Dim        = Color3.fromRGB(104, 90, 82),
        Risky      = Color3.fromRGB(255, 84, 84),
        Good       = Color3.fromRGB(86, 214, 126),
    },
    ["Viridian"] = {
        Background = Color3.fromRGB(8, 13, 11),
        Surface    = Color3.fromRGB(13, 20, 17),
        Raised     = Color3.fromRGB(19, 28, 24),
        Hover      = Color3.fromRGB(26, 38, 32),
        Outline    = Color3.fromRGB(36, 52, 44),
        Accent     = Color3.fromRGB(46, 220, 140),
        AccentDark = Color3.fromRGB(21, 118, 74),
        Text       = Color3.fromRGB(226, 240, 232),
        SubText    = Color3.fromRGB(128, 158, 142),
        Dim        = Color3.fromRGB(82, 104, 94),
        Risky      = Color3.fromRGB(255, 84, 84),
        Good       = Color3.fromRGB(86, 214, 126),
    },
    ["Amethyst"] = {
        Background = Color3.fromRGB(12, 10, 17),
        Surface    = Color3.fromRGB(19, 16, 27),
        Raised     = Color3.fromRGB(26, 22, 37),
        Hover      = Color3.fromRGB(36, 30, 50),
        Outline    = Color3.fromRGB(50, 42, 69),
        Accent     = Color3.fromRGB(167, 108, 255),
        AccentDark = Color3.fromRGB(92, 52, 155),
        Text       = Color3.fromRGB(232, 228, 243),
        SubText    = Color3.fromRGB(146, 138, 170),
        Dim        = Color3.fromRGB(96, 90, 116),
        Risky      = Color3.fromRGB(255, 84, 84),
        Good       = Color3.fromRGB(86, 214, 126),
    },
    ["Monochrome"] = {
        Background = Color3.fromRGB(10, 10, 10),
        Surface    = Color3.fromRGB(17, 17, 17),
        Raised     = Color3.fromRGB(24, 24, 24),
        Hover      = Color3.fromRGB(34, 34, 34),
        Outline    = Color3.fromRGB(48, 48, 48),
        Accent     = Color3.fromRGB(225, 225, 225),
        AccentDark = Color3.fromRGB(120, 120, 120),
        Text       = Color3.fromRGB(235, 235, 235),
        SubText    = Color3.fromRGB(140, 140, 140),
        Dim        = Color3.fromRGB(90, 90, 90),
        Risky      = Color3.fromRGB(230, 90, 90),
        Good       = Color3.fromRGB(150, 220, 150),
    },
}

Library.ThemeName = "Crypt Default"
Library.Scheme = table.clone(Library.Themes["Crypt Default"])

--// Fonts //////////////////////////////////////////////////////////////////

local function Family(path, weight)
    local ok, face = pcall(function()
        return Font.new(path, weight or Enum.FontWeight.Regular, Enum.FontStyle.Normal)
    end)
    return ok and face or nil
end

-- Name -> Font. Everything here ships with the client, so nothing downloads.
-- Note: Enum.Font.Code IS the Inconsolata family, which is why only one of
-- them is listed.
Library.Fonts = {
    ["Builder Sans"]     = Family("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Medium),
    ["Roboto Mono"]      = Font.fromEnum(Enum.Font.RobotoMono),
    ["Roboto Condensed"] = Font.fromEnum(Enum.Font.RobotoCondensed),
    ["Source Sans"]      = Font.fromEnum(Enum.Font.SourceSansSemibold),
    ["Gotham"]           = Font.fromEnum(Enum.Font.GothamMedium),
    ["Montserrat"]       = Family("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Medium),
    ["Titillium"]        = Family("rbxasset://fonts/families/TitilliumWeb.json"),
    ["Ubuntu"]           = Font.fromEnum(Enum.Font.Ubuntu),
    ["Oswald"]           = Font.fromEnum(Enum.Font.Oswald),
    ["Michroma"]         = Font.fromEnum(Enum.Font.Michroma),
    ["Arcade"]           = Font.fromEnum(Enum.Font.Arcade),
    ["Code"]             = Font.fromEnum(Enum.Font.Code),
}

-- Display order for the Settings dropdown.
Library.FontOrder = {
    "Builder Sans", "Roboto Mono", "Roboto Condensed", "Source Sans",
    "Gotham", "Montserrat", "Titillium", "Ubuntu",
    "Oswald", "Michroma", "Arcade", "Code",
}

-- Per-font rendering notes. A bitmap-derived face only resolves cleanly on
-- the grid it was drawn for; off-grid sizes smear its 1px stems into what
-- looks like a strike-through. Marking a font Pixel pins every label in the
-- UI to one size instead of scaling each element off it.
Library.FontMeta = {}

-- Callbacks fired after the active font changes, so dependent controls (the
-- UI scale slider, for one) can react.
Library.FontChanged = {}

Library.FontName = "Builder Sans"
Library.FontFace = Library.Fonts["Builder Sans"] or Font.fromEnum(Enum.Font.GothamMedium)

--// Primitives //////////////////////////////////////////////////////////////

local function New(class, props, children)
    local inst = Instance.new(class)
    local parent = nil
    if props then
        parent = props.Parent
        props.Parent = nil
        for k, v in pairs(props) do
            inst[k] = v
        end
    end
    if children then
        for _, child in ipairs(children) do
            child.Parent = inst
        end
    end
    if parent then
        inst.Parent = parent
    end
    return inst
end

local function Tween(obj, props, dur, style, dir)
    local info = TweenInfo.new(dur or 0.12, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out)
    local t = TweenService:Create(obj, info, props)
    t:Play()
    return t
end

local function Round(n, places)
    local mult = 10 ^ (places or 0)
    return math.floor(n * mult + 0.5) / mult
end

-- GetMouseLocation() is in physical screen space. In a ScreenGui with
-- IgnoreGuiInset = true, AbsolutePosition is reported relative to the
-- inset-adjusted origin instead, so it reads ~58px short of where the element
-- is actually drawn. Everything that mixes the two has to add the inset back.
local function GuiInset()
    local ok, top = pcall(function() return GuiService:GetGuiInset() end)
    return (ok and top) or Vector2.new(0, 0)
end

local function GetMousePos()
    local pos = UserInputService:GetMouseLocation()
    return Vector2.new(pos.X, pos.Y)
end

-- Where a GuiObject actually is on screen, in the same space as the mouse.
local function ScreenPos(frame)
    return frame.AbsolutePosition + GuiInset()
end

-- Converts a screen-space point into a Position offset for our ScreenGui.
local function ToOffset(point)
    return point / math.max(Library.Scale, 0.01)
end

local function IsMouseOver(frame)
    if not frame or not frame.Parent then return false end
    local m = GetMousePos()
    local p, s = ScreenPos(frame), frame.AbsoluteSize
    return m.X >= p.X and m.X <= p.X + s.X and m.Y >= p.Y and m.Y <= p.Y + s.Y
end

-- 0-1 position of the mouse inside a frame, clamped.
local function MouseAlpha(frame)
    local m = GetMousePos()
    local p, s = ScreenPos(frame), frame.AbsoluteSize
    return math.clamp((m.X - p.X) / math.max(s.X, 1), 0, 1),
           math.clamp((m.Y - p.Y) / math.max(s.Y, 1), 0, 1)
end

Library.IsMouseOver = function(_, frame) return IsMouseOver(frame) end

function Library:Connect(signal, fn)
    local conn = signal:Connect(fn)
    table.insert(Library.Signals, conn)
    return conn
end

function Library:OnUnload(fn)
    table.insert(Library.UnloadHooks, fn)
end

function Library:SafeCall(fn, ...)
    if typeof(fn) ~= "function" then return end
    local ok, err = pcall(fn, ...)
    if not ok then
        warn(("[%s] callback error: %s"):format(Library.Name, tostring(err)))
    end
end

--// Registry / theming //////////////////////////////////////////////////////

function Library:AddToRegistry(instance, properties)
    local data = { Instance = instance, Properties = properties }
    table.insert(Library.Registry, data)
    Library.RegistryMap[instance] = data
    return data
end

function Library:RemoveFromRegistry(instance)
    local data = Library.RegistryMap[instance]
    if not data then return end
    for i = #Library.Registry, 1, -1 do
        if Library.Registry[i] == data then
            table.remove(Library.Registry, i)
        end
    end
    Library.RegistryMap[instance] = nil
end

function Library:UpdateColors()
    for i = #Library.Registry, 1, -1 do
        local data = Library.Registry[i]
        if not data.Instance or not data.Instance.Parent then
            -- keep it; destroyed instances are pruned on unload
        end
        for prop, key in pairs(data.Properties) do
            local ok = pcall(function()
                if typeof(key) == "function" then
                    data.Instance[prop] = key()
                else
                    data.Instance[prop] = Library.Scheme[key]
                end
            end)
            if not ok then
                table.remove(Library.Registry, i)
                break
            end
        end
    end
end

function Library:SetTheme(name)
    local theme = Library.Themes[name]
    if not theme then return false end
    Library.ThemeName = name
    for k, v in pairs(theme) do
        Library.Scheme[k] = v
    end
    Library:UpdateColors()
    return true
end

function Library:SetAccent(color)
    Library.Scheme.Accent = color
    local h, s, v = color:ToHSV()
    Library.Scheme.AccentDark = Color3.fromHSV(h, s, math.max(v * 0.55, 0.08))
    Library:UpdateColors()
end

-- Accepts: a Font, an Enum.Font, a name from Library.Fonts,
-- an "rbxasset://fonts/families/*.json" path, or a raw font asset id.
function Library:ResolveFont(font)
    if typeof(font) == "Font" then return font end
    if typeof(font) == "EnumItem" and font.EnumType == Enum.Font then
        local ok, face = pcall(Font.fromEnum, font)
        return ok and face or nil
    end
    if typeof(font) == "number" then
        return Family("rbxassetid://" .. tostring(font))
    end
    if typeof(font) == "string" then
        if Library.Fonts[font] then return Library.Fonts[font] end
        if font:match("^rbx") then return Family(font) end
        if tonumber(font) then return Family("rbxassetid://" .. font) end
    end
    return nil
end

-- Registers a custom font under a name so it shows up in the Settings dropdown.
-- meta = { Pixel = true, Sizes = { 12, 16 } } for bitmap-derived faces.
function Library:AddFont(name, font, meta)
    local face = Library:ResolveFont(font)
    if not face then return false end
    if not Library.Fonts[name] then table.insert(Library.FontOrder, name) end
    Library.Fonts[name] = face
    if meta then Library.FontMeta[name] = meta end
    return true
end

-- The size a label should actually render at, given its offset from the base.
function Library:ResolveTextSize(delta)
    local meta = Library.FontMeta[Library.FontName]
    if meta and meta.Pixel then
        -- one size for everything: hierarchy comes from colour instead
        return Library.FontSize
    end
    return math.max(Library.FontSize + (delta or 0), Library.MinTextSize)
end

-- Nearest size the active face was actually drawn at.
function Library:SnapFontSize(size)
    local meta = Library.FontMeta[Library.FontName]
    if not (meta and meta.Pixel and meta.Sizes) then return size end

    local best, bestDist = size, math.huge
    for _, allowed in ipairs(meta.Sizes) do
        local dist = math.abs(allowed - size)
        if dist < bestDist then best, bestDist = allowed, dist end
    end
    return best
end

function Library:SetFont(font)
    local face = Library:ResolveFont(font)
    if not face then return false end

    -- Prefer the name the caller used; several Enum.Font values share a family
    -- (Code and Inconsolata are the same one), so equality alone is ambiguous.
    if typeof(font) == "string" and Library.Fonts[font] then
        Library.FontName = font
    else
        for _, name in ipairs(Library.FontOrder) do
            if Library.Fonts[name] == face then Library.FontName = name break end
        end
    end

    Library.FontFace = face
    -- switching between a pixel face and a scalable one changes how every
    -- label resolves its size, so re-apply both together
    Library.FontSize = Library:SnapFontSize(Library.FontSize)

    for i = #Library.TextObjects, 1, -1 do
        local obj = Library.TextObjects[i]
        local ok = pcall(function()
            obj.FontFace = face
            obj.TextSize = Library:ResolveTextSize(obj:GetAttribute("SizeDelta") or 0)
        end)
        if not ok then table.remove(Library.TextObjects, i) end
    end

    if Library.RefreshKeybindWidth then Library.RefreshKeybindWidth() end
    -- a pixel face forces 1:1; leaving one frees scaling again
    if Library:ScaleLocked() then Library:SetScale(1) end
    for _, fn in ipairs(Library.FontChanged) do Library:SafeCall(fn, Library.FontName) end
    return true
end

-- Relative sizes are clamped at the bottom: the default face is a pixel font
-- and anything under 10px stops resolving into readable glyphs.
Library.MinTextSize = 10

function Library:SetFontSize(size)
    Library.FontSize = Library:SnapFontSize(math.clamp(math.floor(size), 8, 24))
    for i = #Library.TextObjects, 1, -1 do
        local obj = Library.TextObjects[i]
        local ok = pcall(function()
            obj.TextSize = Library:ResolveTextSize(obj:GetAttribute("SizeDelta") or 0)
        end)
        if not ok then table.remove(Library.TextObjects, i) end
    end
    if Library.RefreshKeybindWidth then Library.RefreshKeybindWidth() end
    return Library.FontSize
end

--// Google Fonts ///////////////////////////////////////////////////////////
--
-- Roblox will not read a raw .ttf off disk, but it will read a font-family
-- JSON that points at one through getcustomasset(). So: pull the TTF from
-- Google, write it into the executor's workspace, write a manifest beside it,
-- and hand that manifest to Font.new().

local function HttpRequest(options)
    local fn = (syn and syn.request)
        or (http and http.request)
        or http_request
        or request
    if typeof(fn) ~= "function" then return nil, "executor exposes no request()" end
    local ok, res = pcall(fn, options)
    if not ok then return nil, tostring(res) end
    if typeof(res) ~= "table" then return nil, "malformed response" end
    return res
end

function Library:GetFontFolder()
    local root = Library.ConfigFolder or "Obscura"
    local folder = root .. "/fonts"
    if hasFS then
        pcall(function()
            if not isfolder(root) then makefolder(root) end
            if not isfolder(folder) then makefolder(folder) end
        end)
    end
    return folder
end

-- Library:LoadGoogleFont("Inter", { Weight = 500 }) -> Font | nil, reason
function Library:LoadGoogleFont(family, options)
    options = options or {}
    local weight = tonumber(options.Weight) or 400
    local label  = options.Name or family

    if not hasFS then return nil, "executor has no file functions" end
    if typeof(getcustomasset) ~= "function" then
        return nil, "executor has no getcustomasset()"
    end

    local folder   = Library:GetFontFolder()
    local slug     = family:gsub("[^%w]", "") .. "-" .. tostring(weight)
    local ttfPath  = ("%s/%s.ttf"):format(folder, slug)
    local jsonPath = ("%s/%s.json"):format(folder, slug)

    local function Build()
        local ok, face = pcall(function()
            return Font.new(getcustomasset(jsonPath), Enum.FontWeight.Regular, Enum.FontStyle.Normal)
        end)
        if not ok or not face then return nil, "Font.new rejected the manifest" end
        Library:AddFont(label, face)
        return face
    end

    -- already downloaded in an earlier session
    if typeof(isfile) == "function" and isfile(jsonPath) and isfile(ttfPath) then
        local cached = Build()
        if cached then return cached end
    end

    -- 1. the CSS. An ancient User-Agent makes Google serve TrueType instead of
    --    woff2, which is the only format Roblox can consume. The truetype URL
    --    is a /l/font?kit=... endpoint, not a path ending in .ttf.
    -- Google picks the font format from the User-Agent: modern browsers get
    -- woff2, IE gets EOT, and no UA (or an old Safari) gets plain TrueType,
    -- which is the only thing Roblox can read. Walk the agents until the bytes
    -- that come back actually are a TTF/OTF. Google also emits a bare
    -- `src: url(...)` with no format() hint and no file extension, so the URL
    -- itself tells us nothing.
    local AGENTS = {
        "",
        "Mozilla/5.0 (Macintosh; U; Intel Mac OS X 10_6_8; en-us) AppleWebKit/533.21.1 (KHTML, like Gecko) Version/5.0.5 Safari/533.21.1",
        "Mozilla/5.0 (Linux; U; Android 4.0.3; en-us; Galaxy Nexus Build/IML74K) AppleWebKit/534.30 (KHTML, like Gecko) Version/4.0 Mobile Safari/534.30",
    }

    local encoded = family:gsub(" ", "+")
    local SHEETS = {
        ("https://fonts.googleapis.com/css2?family=%s:wght@%d&display=swap"):format(encoded, weight),
        ("https://fonts.googleapis.com/css?family=%s:%d"):format(encoded, weight),
        ("https://fonts.googleapis.com/css?family=%s"):format(encoded),
    }

    local function LooksLikeFont(bytes)
        local magic = bytes:sub(1, 4)
        return magic == "\0\1\0\0" or magic == "true" or magic == "ttcf" or magic == "OTTO"
    end

    local data, lastErr
    for _, agent in ipairs(AGENTS) do
        for _, sheet in ipairs(SHEETS) do
            local headers = {}
            if agent ~= "" then headers["User-Agent"] = agent end

            local res = HttpRequest({ Url = sheet, Method = "GET", Headers = headers })
            if not res or tonumber(res.StatusCode) ~= 200 then
                lastErr = ("stylesheet returned %s"):format(res and tostring(res.StatusCode) or "nothing")
            else
                local body = tostring(res.Body or "")
                local fontUrl = body:match("src:%s*url%((https?://[^%)]+)%)")
                    or body:match("url%((https?://[^%)]+)%)")
                if not fontUrl then
                    lastErr = "no font URL in the stylesheet"
                else
                    local fres = HttpRequest({ Url = fontUrl, Method = "GET" })
                    local bytes = fres and tostring(fres.Body or "") or ""
                    if #bytes == 0 then
                        lastErr = "the font download came back empty"
                    elseif LooksLikeFont(bytes) then
                        data = bytes
                        break
                    else
                        local magic = bytes:sub(1, 4)
                        lastErr = ("Google served %s, not TTF/OTF"):format(
                            magic == "wOFF" and "WOFF"
                            or magic == "wOF2" and "WOFF2"
                            or magic:sub(1, 2) == "\1\0" and "EOT"
                            or "an unreadable format")
                    end
                end
            end
        end
        if data then break end
    end

    if not data then
        return nil, lastErr or ("could not fetch %q from Google"):format(family)
    end

    if not pcall(writefile, ttfPath, data) then
        return nil, "could not write the font file"
    end

    -- 3. the manifest. The face is always declared as Regular/400 so the
    --    Font.new() lookup matches whatever weight was actually downloaded.
    local manifest = {
        name = label,
        faces = { {
            name = "Regular",
            weight = 400,
            style = "normal",
            assetId = getcustomasset(ttfPath),
        } },
    }

    local okEncode, encoded = pcall(function() return HttpService:JSONEncode(manifest) end)
    if not okEncode then return nil, "could not encode the manifest" end
    if not pcall(writefile, jsonPath, encoded) then
        return nil, "could not write the manifest"
    end

    return Build()
end

-- Same pipeline as the Google loader, but for a font file you host yourself.
-- Library:LoadFontFromURL("https://.../ProggyClean.ttf", "ProggyClean")
function Library:LoadFontFromURL(url, name, meta)
    name = name or url:match("([^/]+)%.%w+$") or "CustomFont"

    if not hasFS then return nil, "executor has no file functions" end
    if typeof(getcustomasset) ~= "function" then
        return nil, "executor has no getcustomasset()"
    end

    local folder   = Library:GetFontFolder()
    local slug     = name:gsub("[^%w]", "")
    local fontPath = ("%s/%s.ttf"):format(folder, slug)
    local jsonPath = ("%s/%s.json"):format(folder, slug)

    local function Build()
        local ok, face = pcall(function()
            return Font.new(getcustomasset(jsonPath), Enum.FontWeight.Regular, Enum.FontStyle.Normal)
        end)
        if not ok or not face then return nil, "Font.new rejected the manifest" end
        Library:AddFont(name, face, meta)
        return face
    end

    if typeof(isfile) == "function" and isfile(jsonPath) and isfile(fontPath) then
        local cached = Build()
        if cached then return cached end
    end

    local res = HttpRequest({ Url = url, Method = "GET" })
    local bytes = res and tostring(res.Body or "") or ""
    if #bytes == 0 then return nil, "download returned nothing" end

    local magic = bytes:sub(1, 4)
    if not (magic == "\0\1\0\0" or magic == "true" or magic == "ttcf" or magic == "OTTO") then
        return nil, "that URL is not a TTF/OTF"
    end
    if not pcall(writefile, fontPath, bytes) then
        return nil, "could not write the font file"
    end

    local manifest = {
        name = name,
        faces = { {
            name = "Regular",
            weight = 400,
            style = "normal",
            assetId = getcustomasset(fontPath),
        } },
    }
    local okEncode, encoded = pcall(function() return HttpService:JSONEncode(manifest) end)
    if not okEncode then return nil, "could not encode the manifest" end
    if not pcall(writefile, jsonPath, encoded) then
        return nil, "could not write the manifest"
    end

    return Build()
end

-- Re-registers every Google font downloaded in a previous session.
function Library:LoadCachedFonts()
    if not hasFS or typeof(getcustomasset) ~= "function" then return 0 end

    local folder = Library:GetFontFolder()
    local ok, files = pcall(listfiles, folder)
    if not ok then return 0 end

    local count = 0
    for _, file in ipairs(files) do
        local base = tostring(file):gsub("\\", "/"):match("([^/]+)%.json$")
        if base then
            local rel = ("%s/%s.json"):format(folder, base)
            local okRead, raw = pcall(readfile, rel)
            if okRead then
                local okJson, data = pcall(function() return HttpService:JSONDecode(raw) end)
                if okJson and type(data) == "table" and data.name and not Library.Fonts[data.name] then
                    local okFont, face = pcall(function()
                        return Font.new(getcustomasset(rel), Enum.FontWeight.Regular, Enum.FontStyle.Normal)
                    end)
                    if okFont and face then
                        Library:AddFont(data.name, face)
                        count += 1
                    end
                end
            end
        end
    end
    return count
end

local function RegisterText(obj)
    pcall(function()
        local delta = (obj.TextSize or Library.FontSize) - Library.FontSize
        obj:SetAttribute("SizeDelta", delta)
        obj.FontFace = Library.FontFace
        obj.TextSize = Library:ResolveTextSize(delta)
    end)
    table.insert(Library.TextObjects, obj)
    return obj
end

--// GUI root ////////////////////////////////////////////////////////////////

local function RandomName()
    local chars = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ"
    local out = {}
    for _ = 1, 16 do
        local i = math.random(1, #chars)
        out[#out + 1] = chars:sub(i, i)
    end
    return table.concat(out)
end

local function ResolveParent()
    if typeof(gethui) == "function" then
        local ok, res = pcall(gethui)
        if ok and typeof(res) == "Instance" then return res end
    end
    local ok = pcall(function() return CoreGui:GetFullName() end)
    if ok then
        local okc, container = pcall(function()
            return CoreGui:FindFirstChild("RobloxGui") and CoreGui or CoreGui
        end)
        if okc and container then return container end
    end
    return LocalPlayer and LocalPlayer:FindFirstChildOfClass("PlayerGui")
end

local ScreenGui = New("ScreenGui", {
    Name = RandomName(),
    DisplayOrder = 2 ^ 31 - 1,
    IgnoreGuiInset = true,
    ResetOnSpawn = false,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})

if typeof(protectgui) == "function" then
    pcall(protectgui, ScreenGui)
end
pcall(function() ScreenGui.Parent = ResolveParent() end)
if not ScreenGui.Parent then
    ScreenGui.Parent = LocalPlayer:WaitForChild("PlayerGui")
end

Library.ScreenGui = ScreenGui

local GlobalScale = New("UIScale", { Scale = 1, Parent = ScreenGui })

-- A pixel face is only sharp at 1:1. Scaling resamples the whole interface,
-- which is exactly the smearing the size grid exists to avoid, so scaling is
-- refused while such a font is active and allowed for everything else.
function Library:ScaleLocked()
    local meta = Library.FontMeta[Library.FontName]
    return (meta and meta.Pixel) == true
end

function Library:SetScale(n)
    if Library:ScaleLocked() then
        Library.Scale = 1
        GlobalScale.Scale = 1
        return 1
    end
    Library.Scale = math.clamp(n, 0.5, 2)
    GlobalScale.Scale = Library.Scale
    return Library.Scale
end

--// Image resolution ///////////////////////////////////////////////////////
--
-- ImageLabel.Image accepts image asset ids, but NOT decal ids - those simply
-- never finish loading. When an id will not resolve, pull the rendered
-- thumbnail from Roblox's CDN, cache it on disk, and serve it through
-- getcustomasset(). Results are memoised, so this costs one round trip ever.

Library.ImageCache = {}

function Library:ResolveImage(assetId, size)
    size = size or "420x420"
    local direct = "rbxassetid://" .. tostring(assetId)
    local key = ("%s@%s"):format(tostring(assetId), size)
    if Library.ImageCache[key] then return Library.ImageCache[key] end

    local root   = Library.ConfigFolder or "Obscura"
    local folder = root .. "/images"
    local path   = ("%s/%s-%s.png"):format(folder, tostring(assetId), size)
    local canCache = hasFS and typeof(getcustomasset) == "function"

    -- written during an earlier session
    if canCache and typeof(isfile) == "function" and isfile(path) then
        local ok, uri = pcall(getcustomasset, path)
        if ok and uri then
            Library.ImageCache[key] = uri
            return uri
        end
    end

    -- plain image assets resolve on their own; decals do not
    local probe = New("ImageLabel", {
        Parent = ScreenGui,
        Image = direct,
        Visible = false,
        Size = UDim2.fromOffset(1, 1),
    })
    local deadline = os.clock() + 2
    while os.clock() < deadline and not probe.IsLoaded do task.wait(0.05) end
    local resolved = probe.IsLoaded
    probe:Destroy()

    if resolved then
        Library.ImageCache[key] = direct
        return direct
    end
    if not canCache then return direct end

    pcall(function()
        if not isfolder(root) then makefolder(root) end
        if not isfolder(folder) then makefolder(folder) end
    end)

    local meta = HttpRequest({
        Url = ("https://thumbnails.roblox.com/v1/assets?assetIds=%s&size=%s&format=Png&isCircular=false")
            :format(tostring(assetId), size),
        Method = "GET",
    })
    if not meta or tonumber(meta.StatusCode) ~= 200 then return direct end

    local imageUrl = tostring(meta.Body or ""):match('"imageUrl"%s*:%s*"([^"]+)"')
    if not imageUrl then return direct end
    imageUrl = imageUrl:gsub("\\/", "/")

    local png = HttpRequest({ Url = imageUrl, Method = "GET" })
    local bytes = png and tostring(png.Body or "") or ""
    if #bytes < 8 or bytes:sub(2, 4) ~= "PNG" then return direct end
    if not pcall(writefile, path, bytes) then return direct end

    local ok, uri = pcall(getcustomasset, path)
    if not ok or not uri then return direct end

    Library.ImageCache[key] = uri
    return uri
end

--// Model assets ///////////////////////////////////////////////////////////
--
-- Pulls a model or part out of an asset id so it can be parked in a
-- ViewportFrame. game:GetObjects is the reliable route under an executor;
-- InsertService is the fallback, and a caller-supplied builder is the last
-- resort. Loaded assets are cached and handed out as clones.

Library.ModelCache = {}

function Library:LoadModelAsset(assetId, fallback)
    local key = tostring(assetId)
    local cached = Library.ModelCache[key]
    if cached then return cached:Clone() end

    local result

    local ok, objects = pcall(function()
        return game:GetObjects("rbxassetid://" .. key)
    end)
    if ok and typeof(objects) == "table" and objects[1] then
        result = objects[1]
    end

    if not result then
        local ok2, loaded = pcall(function()
            return InsertService:LoadAsset(tonumber(key))
        end)
        if ok2 and loaded then
            result = loaded:FindFirstChildWhichIsA("Model")
                or loaded:FindFirstChildWhichIsA("BasePart")
                or loaded
        end
    end

    if not result and typeof(fallback) == "function" then
        local ok3, built = pcall(fallback)
        if ok3 then result = built end
    end
    if not result then return nil end

    -- callers always get a Model back, whatever the asset actually was
    if not result:IsA("Model") then
        local holder = Instance.new("Model")
        holder.Name = result.Name
        result.Parent = holder
        result = holder
    end

    Library.ModelCache[key] = result
    return result:Clone()
end

--// Shared builders /////////////////////////////////////////////////////////

local function Stroke(parent, colorKey, thickness, transparency)
    local s = New("UIStroke", {
        Parent = parent,
        Color = Library.Scheme[colorKey or "Outline"],
        Thickness = thickness or 1,
        Transparency = transparency or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    })
    Library:AddToRegistry(s, { Color = colorKey or "Outline" })
    return s
end

-- CanvasGroup lets a whole panel fade as one object instead of tweening every
-- descendant. Falls back to a plain Frame on clients that lack it.
local function NewPanel(props)
    local ok, inst = pcall(function() return New("CanvasGroup", props) end)
    if ok and inst then return inst end
    return New("Frame", props)
end

-- Fades a panel together with its outline and its aura. GroupTransparency
-- does not reach a CanvasGroup's UIStroke and the aura is a separate object,
-- so without this both hang on screen after the panel itself has gone.
local FadeToken = setmetatable({}, { __mode = "k" })

local function FadePanel(obj, show, duration)
    duration = duration or 0.12
    local isGroup = obj:IsA("CanvasGroup")
    local stroke = obj:FindFirstChildOfClass("UIStroke")
    local aura = Library.PanelAura[obj]
    local auraFades = aura and aura:IsA("CanvasGroup")

    -- Every call invalidates the one before it. Without this, hiding and then
    -- showing again quickly lets the hide's delayed cleanup land after the
    -- show and leave the panel invisible for good.
    local token = (FadeToken[obj] or 0) + 1
    FadeToken[obj] = token

    if show then
        obj.Visible = true
        if isGroup then
            obj.GroupTransparency = 1
            Tween(obj, { GroupTransparency = 0 }, duration)
        end
        if stroke then
            stroke.Transparency = 1
            Tween(stroke, { Transparency = 0 }, duration)
        end
        if auraFades then
            aura.GroupTransparency = 1
            Tween(aura, { GroupTransparency = 0 }, duration)
        end
        return
    end

    if not isGroup then
        obj.Visible = false
        return
    end

    Tween(obj, { GroupTransparency = 1 }, duration)
    if stroke then Tween(stroke, { Transparency = 1 }, duration * 0.7) end
    if auraFades then Tween(aura, { GroupTransparency = 1 }, duration * 0.6) end

    task.delay(duration + 0.02, function()
        if FadeToken[obj] ~= token then return end
        if obj.GroupTransparency >= 0.99 then obj.Visible = false end
    end)
end

-- Surfaces are lit from above. A gradient that multiplies the fill plus a
-- one-pixel highlight along the top edge is what stops a dark panel reading
-- as a flat rectangle, and it costs two instances.
-- `listed` must be true for any panel that owns a UIListLayout: the layout
-- claims every visible child, so a highlight frame gets dragged to x=0 and
-- pokes a square out past the rounded corner. Those panels get the gradient
-- only, which carries the same light with no extra instance.
local function Elevate(frame, strength, listed)
    strength = strength or 1
    local bottom = math.floor(255 - 26 * strength)
    local lip = math.floor(255 - 6 * strength)

    New("UIGradient", {
        Parent = frame,
        Rotation = 90,
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0.00, Color3.fromRGB(255, 255, 255)),
            ColorSequenceKeypoint.new(0.04, Color3.fromRGB(lip, lip, lip)),
            ColorSequenceKeypoint.new(1.00, Color3.fromRGB(bottom, bottom, bottom)),
        }),
    })

    if listed then return nil end

    local highlight = New("Frame", {
        Parent = frame,
        Name = "TopLight",
        BackgroundColor3 = Color3.new(1, 1, 1),
        BackgroundTransparency = 1 - 0.055 * strength,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 5, 0, 0),
        Size = UDim2.new(1, -10, 0, 1),
        ZIndex = 50,
    })
    return highlight
end

-- A stack of rounded frames fading outwards. Roblox has no box-shadow, and
-- this reads softer than a single hard stroke.
local function Shadow(parent, radius, layers, spread, pad)
    layers = layers or 6
    spread = spread or 3
    pad = pad or 0

    local holder = New("Frame", {
        Parent = parent,
        Name = "Shadow",
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        ZIndex = 0,
    })

    for i = layers, 1, -1 do
        local grow = i * spread
        New("Frame", {
            Parent = holder,
            BackgroundColor3 = Color3.new(0, 0, 0),
            BackgroundTransparency = 0.82 + (i / layers) * 0.16,
            BorderSizePixel = 0,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(0.5, 0, 0.5, math.floor(grow * 0.35)),
            Size = UDim2.new(1, 2 * (grow - pad), 1, 2 * (grow - pad)),
            ZIndex = 0,
        }, { New("UICorner", { CornerRadius = UDim.new(0, (radius or 6) + grow) }) })
    end
    return holder
end

-- The accent halo from the reference build: the same stacked trick as the
-- shadow, but tight, accent coloured and registered so it follows the theme.
-- `pad` is how much bigger the containing root is than the panel. Layer sizes
-- are expressed relative to that root so they land exactly panel+2*grow,
-- which keeps every ring inside the root. A root that clips (a CanvasGroup
-- always does) would otherwise slice the halo off square at the panel edge.
local function Glow(parent, radius, layers, spread, intensity, pad)
    layers = layers or 5
    spread = spread or 2
    intensity = intensity or 1
    pad = pad or 0

    local holder = New("Frame", {
        Parent = parent,
        Name = "Glow",
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        ZIndex = 1,
    })

    -- Neon, not a soft band: an almost solid core right against the edge and
    -- a steep falloff, with the inner rings bled toward white the way a lit
    -- tube blows out at its centre.
    for i = layers, 1, -1 do
        local grow = i * spread
        local falloff = (1 - (i - 1) / layers) ^ 2.3
        local hot = 0.5 * falloff

        local layer = New("Frame", {
            Parent = holder,
            BackgroundColor3 = Library.Scheme.Accent:Lerp(Color3.new(1, 1, 1), hot),
            BackgroundTransparency = math.clamp(1 - 0.94 * intensity * falloff, 0, 1),
            BorderSizePixel = 0,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.new(1, 2 * (grow - pad), 1, 2 * (grow - pad)),
            ZIndex = 1,
        }, { New("UICorner", { CornerRadius = UDim.new(0, (radius or 6) + grow) }) })

        Library:AddToRegistry(layer, {
            BackgroundColor3 = function()
                return Library.Scheme.Accent:Lerp(Color3.new(1, 1, 1), hot)
            end,
        })
    end
    return holder
end

-- A shadow placed INSIDE a panel is larger than the panel, so on anything
-- with AutomaticSize it feeds its own size back in and the panel runs away.
-- This hangs the shadow beside the panel instead and keeps the two in step.
-- Panels that fade need their aura to fade with them, so it is looked up here
-- rather than being left to pop off a frame late.
Library.PanelAura = setmetatable({}, { __mode = "k" })

local function AttachAura(panel, opts)
    opts = opts or {}
    local radius, layers, spread = opts.Radius or 4, opts.Layers or 4, opts.Spread or 2
    -- room for the outermost ring plus the shadow's downward bias
    local pad = layers * spread + 4

    local props = {
        Parent = panel.Parent,
        Name = "AuraFor_" .. tostring(panel.Name),
        BackgroundTransparency = 1,
        Visible = panel.Visible,
        AnchorPoint = Vector2.new(0.5, 0.5),
        ZIndex = math.max((panel.ZIndex or 1) - 1, 0),
    }
    -- a CanvasGroup only where the aura actually has to fade; popups just
    -- blink on and off, and compositing one per popup is wasted work
    local root = opts.Fadeable and NewPanel(props) or New("Frame", props)

    if opts.Glow then
        Glow(root, radius, layers, spread, opts.Intensity, pad)
    else
        Shadow(root, radius, layers, spread, pad)
    end

    -- Centred on the panel and larger than it, worked out from the panel's
    -- real on-screen rect so it holds for any AnchorPoint the panel uses.
    local function Sync()
        local scale = math.max(Library.Scale, 0.01)
        local centre = ScreenPos(panel) + panel.AbsoluteSize / 2
        root.Position = UDim2.fromOffset(centre.X / scale, centre.Y / scale)
        root.Size = UDim2.fromOffset(
            panel.AbsoluteSize.X / scale + pad * 2,
            panel.AbsoluteSize.Y / scale + pad * 2
        )
        root.Visible = panel.Visible
    end

    Library:Connect(panel:GetPropertyChangedSignal("AbsoluteSize"), Sync)
    Library:Connect(panel:GetPropertyChangedSignal("Position"), Sync)
    Library:Connect(panel:GetPropertyChangedSignal("Visible"), Sync)
    Sync()

    Library.PanelAura[panel] = root
    return root
end

local function AttachShadow(panel, radius, layers, spread)
    return AttachAura(panel, { Radius = radius, Layers = layers, Spread = spread })
end

local function Corner(parent, radius)
    return New("UICorner", { Parent = parent, CornerRadius = UDim.new(0, radius or Library.CornerRadius) })
end

local function Pad(parent, l, r, t, b)
    return New("UIPadding", {
        Parent = parent,
        PaddingLeft   = UDim.new(0, l or 0),
        PaddingRight  = UDim.new(0, r or 0),
        PaddingTop    = UDim.new(0, t or 0),
        PaddingBottom = UDim.new(0, b or 0),
    })
end

local function List(parent, padding, dir, align)
    return New("UIListLayout", {
        Parent = parent,
        Padding = UDim.new(0, padding or 0),
        FillDirection = dir or Enum.FillDirection.Vertical,
        SortOrder = Enum.SortOrder.LayoutOrder,
        HorizontalAlignment = align or Enum.HorizontalAlignment.Left,
    })
end

local function Label(props)
    props.TextSize = props.TextSize or Library.FontSize
    props.BackgroundTransparency = props.BackgroundTransparency or 1
    props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
    props.TextYAlignment = props.TextYAlignment or Enum.TextYAlignment.Center
    local colorKey = props.ColorKey or "Text"
    props.ColorKey = nil
    props.TextColor3 = props.TextColor3 or Library.Scheme[colorKey]
    local l = New("TextLabel", props)
    Library:AddToRegistry(l, { TextColor3 = colorKey })
    RegisterText(l)
    return l
end

--// Drag / resize ///////////////////////////////////////////////////////////

function Library:MakeDraggable(target, handle, onMove)
    handle = handle or target
    local dragging, dragStart, startPos = false, nil, nil

    Library:Connect(handle.InputBegan, function(input)
        if Library.Unloaded then return end
        if input.UserInputType ~= Enum.UserInputType.MouseButton1
            and input.UserInputType ~= Enum.UserInputType.Touch then return end
        if not Library.CanDrag then return end
        dragging = true
        dragStart = input.Position
        startPos = target.Position
        local conn
        conn = input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
                conn:Disconnect()
            end
        end)
    end)

    Library:Connect(UserInputService.InputChanged, function(input)
        if not dragging then return end
        if input.UserInputType ~= Enum.UserInputType.MouseMovement
            and input.UserInputType ~= Enum.UserInputType.Touch then return end
        local delta = input.Position - dragStart
        target.Position = UDim2.new(
            startPos.X.Scale, startPos.X.Offset + delta.X,
            startPos.Y.Scale, startPos.Y.Offset + delta.Y
        )
        if onMove then onMove() end
    end)
end

function Library:MakeResizable(target, grip, minSize, onResize)
    local resizing, startPos, startSize = false, nil, nil

    Library:Connect(grip.InputBegan, function(input)
        if input.UserInputType ~= Enum.UserInputType.MouseButton1
            and input.UserInputType ~= Enum.UserInputType.Touch then return end
        resizing = true
        startPos = input.Position
        startSize = target.AbsoluteSize
        local conn
        conn = input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                resizing = false
                conn:Disconnect()
            end
        end)
    end)

    Library:Connect(UserInputService.InputChanged, function(input)
        if not resizing then return end
        if input.UserInputType ~= Enum.UserInputType.MouseMovement
            and input.UserInputType ~= Enum.UserInputType.Touch then return end
        local delta = input.Position - startPos
        local scale = Library.Scale
        target.Size = UDim2.fromOffset(
            math.max(minSize.X, startSize.X / scale + delta.X / scale),
            math.max(minSize.Y, startSize.Y / scale + delta.Y / scale)
        )
        if onResize then onResize() end
    end)
end

--// Tooltips ////////////////////////////////////////////////////////////////

local Tooltip = New("Frame", {
    Name = "Tooltip",
    Parent = ScreenGui,
    BackgroundColor3 = Library.Scheme.Raised,
    BorderSizePixel = 0,
    Visible = false,
    ZIndex = 9000,
    AutomaticSize = Enum.AutomaticSize.XY,
    Size = UDim2.fromOffset(0, 0),
})
Library:AddToRegistry(Tooltip, { BackgroundColor3 = "Raised" })
Corner(Tooltip, 3)
Stroke(Tooltip, "Outline")
Pad(Tooltip, 7, 7, 4, 4)

local TooltipLabel = Label({
    Parent = Tooltip,
    Size = UDim2.fromOffset(0, 0),
    AutomaticSize = Enum.AutomaticSize.XY,
    Text = "",
    ZIndex = 9001,
    ColorKey = "SubText",
})

function Library:AddTooltip(text, hoverObject)
    if not text or text == "" then return end
    local shown = false
    Library:Connect(hoverObject.MouseEnter, function()
        if Library.Unloaded then return end
        shown = true
        TooltipLabel.Text = text
        Tooltip.Visible = true
    end)
    Library:Connect(hoverObject.MouseLeave, function()
        shown = false
        Tooltip.Visible = false
    end)
    Library:Connect(hoverObject.Destroying, function()
        if shown then Tooltip.Visible = false end
    end)
end

Library:Connect(RunService.RenderStepped, function()
    if Tooltip.Visible then
        local m = GetMousePos()
        Tooltip.Position = UDim2.fromOffset(m.X / Library.Scale + 14, m.Y / Library.Scale + 16)
    end
end)

--// Notifications ///////////////////////////////////////////////////////////

local NotifyHolder = New("Frame", {
    Name = "Notifications",
    Parent = ScreenGui,
    BackgroundTransparency = 1,
    AnchorPoint = Vector2.new(1, 0),
    Position = UDim2.new(1, -14, 0, 120),
    Size = UDim2.fromOffset(290, 600),
    ZIndex = 8000,
})
local NotifyList = List(NotifyHolder, 6, Enum.FillDirection.Vertical, Enum.HorizontalAlignment.Right)
NotifyList.VerticalAlignment = Enum.VerticalAlignment.Top

function Library:SetNotifySide(side)
    Library.NotifySide = side
    if side == "Left" then
        NotifyHolder.AnchorPoint = Vector2.new(0, 0)
        NotifyHolder.Position = UDim2.new(0, 14, 0, 120)
        NotifyList.HorizontalAlignment = Enum.HorizontalAlignment.Left
    else
        NotifyHolder.AnchorPoint = Vector2.new(1, 0)
        NotifyHolder.Position = UDim2.new(1, -14, 0, 120)
        NotifyList.HorizontalAlignment = Enum.HorizontalAlignment.Right
    end
end

function Library:Notify(a, b, c)
    local title, desc, duration

    if typeof(a) == "table" then
        title    = a.Title or a.title
        desc     = a.Description or a.Text or a.description
        duration = a.Time or a.Duration or 5
    else
        title    = (typeof(b) == "string") and a or nil
        desc     = (typeof(b) == "string") and b or a
        duration = (typeof(b) == "number") and b or c or 5
    end

    local frame = New("Frame", {
        Parent = NotifyHolder,
        BackgroundColor3 = Library.Scheme.Surface,
        BorderSizePixel = 0,
        Size = UDim2.new(0, 290, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        ZIndex = 8001,
        ClipsDescendants = true,
    })
    Library:AddToRegistry(frame, { BackgroundColor3 = "Surface" })
    Corner(frame, 3)
    Stroke(frame, "Outline")
    Elevate(frame, 1.3)

    local bar = New("Frame", {
        Parent = frame,
        BackgroundColor3 = Library.Scheme.Accent,
        BorderSizePixel = 0,
        Size = UDim2.new(0, 2, 1, 0),
        ZIndex = 8003,
    })
    Library:AddToRegistry(bar, { BackgroundColor3 = "Accent" })

    local body = New("Frame", {
        Parent = frame,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        ZIndex = 8002,
    })
    List(body, 2)
    Pad(body, 10, 10, 8, 8)

    if title then
        Label({
            Parent = body,
            Size = UDim2.new(1, 0, 0, 14),
            Text = title,
            TextSize = Library.FontSize,
            ZIndex = 8002,
            ColorKey = "Text",
        })
    end

    Label({
        Parent = body,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Text = tostring(desc or ""),
        TextWrapped = true,
        TextYAlignment = Enum.TextYAlignment.Top,
        ZIndex = 8002,
        ColorKey = title and "SubText" or "Text",
    })

    local progress = New("Frame", {
        Parent = frame,
        BackgroundColor3 = Library.Scheme.Accent,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0, 1),
        Position = UDim2.new(0, 0, 1, 0),
        Size = UDim2.new(1, 0, 0, 1),
        ZIndex = 8004,
    })
    Library:AddToRegistry(progress, { BackgroundColor3 = "Accent" })

    frame.BackgroundTransparency = 1
    Tween(frame, { BackgroundTransparency = 0 }, 0.15)

    if duration and duration > 0 then
        Tween(progress, { Size = UDim2.new(0, 0, 0, 1) }, duration, Enum.EasingStyle.Linear)
        task.delay(duration, function()
            if not frame or not frame.Parent then return end
            Tween(frame, { BackgroundTransparency = 1 }, 0.2)
            task.wait(0.2)
            pcall(function() frame:Destroy() end)
        end)
    end

    return frame
end

--// Watermark ///////////////////////////////////////////////////////////////

local Watermark = NewPanel({
    Name = "Watermark",
    Parent = ScreenGui,
    BackgroundColor3 = Library.Scheme.Surface,
    BorderSizePixel = 0,
    AnchorPoint = Vector2.new(0.5, 0),
    Position = UDim2.new(0.5, 0, 0, 10),
    Size = UDim2.fromOffset(0, 22),
    AutomaticSize = Enum.AutomaticSize.X,
    Visible = false,
    ZIndex = 7000,
})
Library:AddToRegistry(Watermark, { BackgroundColor3 = "Surface" })
Corner(Watermark, 3)
Stroke(Watermark, "Outline")
Elevate(Watermark, 1.3)
AttachAura(Watermark, { Radius = 3, Layers = 4, Spread = 1.5, Glow = true, Intensity = 0.85, Fadeable = true })
Pad(Watermark, 10, 10, 0, 0)

local WatermarkAccentBar = New("Frame", {
    Parent = Watermark,
    BackgroundColor3 = Library.Scheme.Accent,
    BorderSizePixel = 0,
    AnchorPoint = Vector2.new(0, 1),
    Position = UDim2.new(0, 0, 1, 0),
    Size = UDim2.new(1, 0, 0, 1),
    ZIndex = 7002,
})
Library:AddToRegistry(WatermarkAccentBar, { BackgroundColor3 = "Accent" })

local WatermarkLabel = Label({
    Parent = Watermark,
    Size = UDim2.new(0, 0, 1, 0),
    AutomaticSize = Enum.AutomaticSize.X,
    Text = "Obscura",
    RichText = true,
    ZIndex = 7001,
})

Library:MakeDraggable(Watermark, Watermark)
Library.Watermark = Watermark

-- The watermark and the keybind list are chrome, and each one has two inputs:
-- the user's own switch, and whether "hide interface" is allowed to take it
-- along. The second defaults to off, so both readouts stay on screen once the
-- window is gone, which is the only reason to run a watermark at all.
Library.WatermarkEnabled    = Watermark.Visible
Library.HideWatermarkWithUI = false

function Library:SetWatermark(text)
    WatermarkLabel.Text = text
    Library:SetWatermarkVisibility(true)
end

function Library:SetWatermarkVisibility(state)
    Library.WatermarkEnabled = state and true or false
    if Library.RefreshChrome then Library:RefreshChrome() end
end

do
    local lastTick, frames, fps = os.clock(), 0, 0
    Library.WatermarkFormatter = nil

    Library:Connect(RunService.RenderStepped, function()
        frames += 1
        if os.clock() - lastTick >= 1 then
            fps = frames
            frames = 0
            lastTick = os.clock()
            Library.FPS = fps
            if Watermark.Visible and typeof(Library.WatermarkFormatter) == "function" then
                local ok, text = pcall(Library.WatermarkFormatter, fps)
                if ok and typeof(text) == "string" then
                    WatermarkLabel.Text = text
                end
            end
        end
    end)
end

-- Convenience: live "name | fps | ping | time" watermark like the reference HUD.
function Library:EnableLiveWatermark(prefix, extras)
    prefix = prefix or Library.Name
    Library:SetWatermarkVisibility(true)
    Library.WatermarkFormatter = function(fps)
        local ping = 0
        pcall(function()
            local stats = game:GetService("Stats")
            ping = math.floor(stats.Network.ServerStatsItem["Data Ping"]:GetValue())
        end)
        local parts = { prefix, ("%d fps"):format(fps), ("%d ms"):format(ping) }
        if typeof(extras) == "function" then
            local ok, add = pcall(extras)
            if ok and typeof(add) == "table" then
                for _, v in ipairs(add) do parts[#parts + 1] = tostring(v) end
            end
        end
        parts[#parts + 1] = os.date("%H:%M:%S")
        return table.concat(parts, "  |  ")
    end
end

--// Keybind list ////////////////////////////////////////////////////////////

local KeybindFrame = NewPanel({
    Name = "Keybinds",
    Parent = ScreenGui,
    BackgroundColor3 = Library.Scheme.Surface,
    BorderSizePixel = 0,
    AnchorPoint = Vector2.new(1, 0),
    Position = UDim2.new(1, -16, 0, 220),
    Size = UDim2.fromOffset(200, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    Visible = false,
    ZIndex = 7000,
})
Library:AddToRegistry(KeybindFrame, { BackgroundColor3 = "Surface" })
Corner(KeybindFrame, 3)
Stroke(KeybindFrame, "Outline")
Elevate(KeybindFrame, 1.3, true)
AttachAura(KeybindFrame, { Radius = 3, Layers = 4, Spread = 1.5, Glow = true, Intensity = 0.85, Fadeable = true })
List(KeybindFrame, 0)

local KeybindTitle = Label({
    Parent = KeybindFrame,
    Size = UDim2.new(1, 0, 0, 20),
    Text = "Keybinds",
    TextXAlignment = Enum.TextXAlignment.Center,
    ZIndex = 7001,
    LayoutOrder = 0,
})

local KeybindDivider = New("Frame", {
    Parent = KeybindFrame,
    BackgroundColor3 = Library.Scheme.Outline,
    BorderSizePixel = 0,
    Size = UDim2.new(1, 0, 0, 1),
    LayoutOrder = 1,
    ZIndex = 7001,
})
Library:AddToRegistry(KeybindDivider, { BackgroundColor3 = "Outline" })

local KeybindContainer = New("Frame", {
    Parent = KeybindFrame,
    BackgroundTransparency = 1,
    Size = UDim2.new(1, 0, 0, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    LayoutOrder = 2,
    ZIndex = 7001,
})
List(KeybindContainer, 1)
Pad(KeybindContainer, 8, 8, 7, 7)

Library:MakeDraggable(KeybindFrame, KeybindFrame)
Library.KeybindFrame = KeybindFrame

-- The panel sizes itself to its widest row rather than to a guessed number:
-- a different font, size or bind name changes that width, and a hardcoded
-- one just means something gets clipped again later.
local KeybindEntries = {}
local keybindWidthQueued = false

local function RefreshKeybindWidth()
    local scale = math.max(Library.Scale, 0.01)
    local widest = 140

    for i = #KeybindEntries, 1, -1 do
        local e = KeybindEntries[i]
        if not e.Entry.Parent then
            table.remove(KeybindEntries, i)
        elseif e.Entry.Visible then
            -- row metrics follow the font, or taller glyphs clip vertically
            local rowHeight = math.max(Library.FontSize + 4, 16)
            e.Entry.Size = UDim2.new(1, 0, 0, rowHeight)
            e.Chip.Size = UDim2.fromOffset(0, math.max(Library.FontSize + 1, 13))

            local previous = e.Name.TextTruncate
            e.Name.TextTruncate = Enum.TextTruncate.None
            local needed = (e.Name.TextBounds.X + e.Chip.AbsoluteSize.X) / scale
                + 7   -- accent bar inset
                + 10  -- gap between the name and the chip
                + 16  -- container padding
            e.Name.TextTruncate = previous
            widest = math.max(widest, needed)
        end
    end

    KeybindFrame.Size = UDim2.fromOffset(math.ceil(widest) + 2, 0)
end

local function QueueKeybindWidth()
    if keybindWidthQueued then return end
    keybindWidthQueued = true
    task.defer(function()
        keybindWidthQueued = false
        pcall(RefreshKeybindWidth)
    end)
end

local function RegisterKeybindEntry(entry, nameLabel, chip)
    table.insert(KeybindEntries, { Entry = entry, Name = nameLabel, Chip = chip })
    QueueKeybindWidth()
end

Library.RefreshKeybindWidth = QueueKeybindWidth

Library.KeybindsEnabled    = KeybindFrame.Visible
Library.HideKeybindsWithUI = false

-- One place decides what chrome is on screen, from all four flags. Anything
-- that changes one of them re-runs this, so flipping a switch while the
-- interface is already hidden cannot strand a panel in the wrong state, and
-- the last-applied cache keeps a no-op refresh from re-firing the fade.
local ChromeShown = { [Watermark] = Watermark.Visible, [KeybindFrame] = KeybindFrame.Visible }

local function ApplyChrome(panel, show)
    show = show and true or false
    if ChromeShown[panel] == show then return end
    ChromeShown[panel] = show
    FadePanel(panel, show)
end

-- Driving the chrome from a script and driving it from the Settings tab have
-- to agree, so a refresh writes the four flags back onto their switches
-- without re-firing their callbacks.
local function SyncChromeToggle(id, value)
    local t = Library.Toggles and Library.Toggles[id]
    value = value and true or false
    if t and t.Value ~= value then t:SetValue(value, true) end
end

function Library:RefreshChrome()
    local hidden = Library.UIVisible == false
    ApplyChrome(Watermark,
        Library.WatermarkEnabled and not (hidden and Library.HideWatermarkWithUI))
    ApplyChrome(KeybindFrame,
        Library.KeybindsEnabled and not (hidden and Library.HideKeybindsWithUI))
    SyncChromeToggle("ShowWatermark",       Library.WatermarkEnabled)
    SyncChromeToggle("ShowKeybinds",        Library.KeybindsEnabled)
    SyncChromeToggle("HideWatermarkWithUI", Library.HideWatermarkWithUI)
    SyncChromeToggle("HideKeybindsWithUI",  Library.HideKeybindsWithUI)
end

function Library:SetKeybindVisibility(state)
    Library.KeybindsEnabled = state and true or false
    Library:RefreshChrome()
end

function Library:SetHideWatermarkWithUI(state)
    Library.HideWatermarkWithUI = state and true or false
    Library:RefreshChrome()
end

function Library:SetHideKeybindsWithUI(state)
    Library.HideKeybindsWithUI = state and true or false
    Library:RefreshChrome()
end

function Library:SetKeybindTitle(text)
    KeybindTitle.Text = text
end

--// Hide the whole interface /////////////////////////////////////////////
--
-- Separate from Library:Toggle(), which only opens and closes the menu. This
-- pulls the window and notifications off screen and puts back what was
-- showing before. The watermark and the keybind list are left alone unless
-- HideWatermarkWithUI / HideKeybindsWithUI say otherwise.

Library.UIVisible = true
Library.HideKeybind = Enum.KeyCode.RightControl

function Library:SetUIVisible(state)
    state = state and true or false
    if Library.UIVisible == state then return end
    Library.UIVisible = state

    if not state then
        Library.HiddenState = { Window = Library.Toggled }
        if Library.Window and Library.Toggled then
            Library:Toggle(false)
        end
        NotifyHolder.Visible = false
    else
        local was = Library.HiddenState or {}
        if Library.Window and was.Window then
            Library:Toggle(true)
        end
        NotifyHolder.Visible = true
    end

    Library:RefreshChrome()
end

function Library:ToggleUI()
    Library:SetUIVisible(not Library.UIVisible)
end

--// Popup management ////////////////////////////////////////////////////////

local Popups = {}

local function ClosePopups(except)
    for popup in pairs(Popups) do
        if popup ~= except and popup.Visible then
            popup.Visible = false
            if popup:GetAttribute("OnClose") then end
        end
    end
end

local function RegisterPopup(frame)
    Popups[frame] = true
    return frame
end

-- Drops a popup under its anchor, flipping above when it would run off the
-- bottom and clamping horizontally. Works in screen space, then converts to a
-- Position offset once at the end.
local function PlacePopup(popup, anchor, align)
    local pos  = ScreenPos(anchor)
    local size = anchor.AbsoluteSize
    local menu = popup.AbsoluteSize
    local viewport = (workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize)
        or Vector2.new(1920, 1080)

    local y = pos.Y + size.Y + 3
    if y + menu.Y > viewport.Y and (pos.Y - menu.Y - 3) > 0 then
        y = pos.Y - menu.Y - 3
    end
    y = math.clamp(y, 2, math.max(viewport.Y - menu.Y - 2, 2))

    local x = (align == "right") and (pos.X + size.X - menu.X) or pos.X
    x = math.clamp(x, 2, math.max(viewport.X - menu.X - 2, 2))

    popup.Position = UDim2.fromOffset(ToOffset(x), ToOffset(y))
end

Library:Connect(UserInputService.InputBegan, function(input, processed)
    if input.UserInputType ~= Enum.UserInputType.MouseButton1
        and input.UserInputType ~= Enum.UserInputType.Touch then return end

    for popup in pairs(Popups) do
        if popup.Visible and popup.Parent then
            local anchor = popup:GetAttribute("AnchorRef")
            local overAnchor = false
            if anchor then
                local ref = ScreenGui:FindFirstChild(anchor, true)
                overAnchor = ref and IsMouseOver(ref) or false
            end
            if not IsMouseOver(popup) and not overAnchor then
                popup.Visible = false
            end
        end
    end
end)

function Library:MouseIsOverOpenedFrame()
    if Library.Unloaded then return false end
    if Library.Window and Library.Window.Holder.Visible and IsMouseOver(Library.Window.Holder) then
        return true
    end
    for popup in pairs(Popups) do
        if popup.Visible and IsMouseOver(popup) then return true end
    end
    return false
end

--// Key names ///////////////////////////////////////////////////////////////

local MouseNames = {
    [Enum.UserInputType.MouseButton1] = "MB1",
    [Enum.UserInputType.MouseButton2] = "MB2",
    [Enum.UserInputType.MouseButton3] = "MB3",
}

local ShortKeys = {
    LeftShift = "LSHIFT", RightShift = "RSHIFT",
    LeftControl = "LCTRL", RightControl = "RCTRL",
    LeftAlt = "LALT", RightAlt = "RALT",
    CapsLock = "CAPS", Backspace = "BACK",
    Return = "ENTER", Escape = "ESC",
    PageUp = "PGUP", PageDown = "PGDN",
    LeftBracket = "[", RightBracket = "]",
    Semicolon = ";", Quote = "'", Comma = ",",
    Period = ".", Slash = "/", BackSlash = "\\",
    Minus = "-", Equals = "=", Backquote = "`",
}

local function KeyName(key)
    if key == nil then return "NONE" end
    if typeof(key) == "EnumItem" then
        if key.EnumType == Enum.UserInputType then
            return MouseNames[key] or key.Name:upper()
        end
        return (ShortKeys[key.Name] or key.Name):upper()
    end
    return tostring(key):upper()
end

local function KeyFromString(str)
    if not str or str == "NONE" or str == "" then return nil end
    for _, item in ipairs(Enum.KeyCode:GetEnumItems()) do
        if item.Name == str then return item end
    end
    for _, item in ipairs(Enum.UserInputType:GetEnumItems()) do
        if item.Name == str then return item end
    end
    return nil
end

--// KeyPicker ///////////////////////////////////////////////////////////////

local KeyPickerModes = { "Always", "Toggle", "Hold" }

local function CreateKeyPicker(owner, idx, info)
    info = info or {}

    local picker = {
        Type = "KeyPicker",
        Idx = idx,
        Value = info.Default and (typeof(info.Default) == "string" and info.Default or KeyName(info.Default)) or "NONE",
        Mode = info.Mode or "Toggle",
        Text = info.Text or (typeof(owner) == "table" and owner.Text) or tostring(idx),
        SyncToggleState = info.SyncToggleState or false,
        NoUI = info.NoUI or false,
        Clicked = {},
        Changed = {},
        Toggled = false,
        Holding = false,
        Modes = info.Modes or KeyPickerModes,
    }

    local holder = owner.AddonHolder

    local button = New("TextButton", {
        Parent = holder,
        Name = "KeyPicker_" .. tostring(idx),
        BackgroundColor3 = Library.Scheme.Background,
        BackgroundTransparency = 0.35,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Size = UDim2.fromOffset(28, 0),
        AutomaticSize = Enum.AutomaticSize.XY,
        Text = "",
        ZIndex = (owner.ZIndex or 2) + 1,
        LayoutOrder = 2,
    })
    Library:AddToRegistry(button, { BackgroundColor3 = "Background" })
    Corner(button, 3)
    local buttonStroke = Stroke(button, "Outline")
    Pad(button, 4, 4, 1, 1)

    local display = Label({
        Parent = button,
        Size = UDim2.fromOffset(0, 0),
        AutomaticSize = Enum.AutomaticSize.XY,
        Text = picker.Value,
        TextSize = Library.FontSize - 2,
        TextXAlignment = Enum.TextXAlignment.Center,
        ColorKey = "Dim",
        ZIndex = (owner.ZIndex or 2) + 2,
    })

    -- mode popup
    local modeMenu = RegisterPopup(New("Frame", {
        Parent = ScreenGui,
        Name = "KeyMenu_" .. RandomName(),
        BackgroundColor3 = Library.Scheme.Surface,
        BorderSizePixel = 0,
        Size = UDim2.fromOffset(104, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Visible = false,
        ZIndex = 9500,
    }))
    Library:AddToRegistry(modeMenu, { BackgroundColor3 = "Surface" })
    Corner(modeMenu, 4)
    Stroke(modeMenu, "Outline")
    Elevate(modeMenu, 1.2, true)
    AttachShadow(modeMenu, 4, 4, 2)
    List(modeMenu, 0)
    Pad(modeMenu, 3, 3, 3, 3)

    local modeButtons = {}
    local function RefreshModes()
        for mode, btn in pairs(modeButtons) do
            btn.TextColor3 = (picker.Mode == mode) and Library.Scheme.Accent or Library.Scheme.SubText
        end
    end

    for i, mode in ipairs(picker.Modes) do
        local btn = New("TextButton", {
            Parent = modeMenu,
            BackgroundTransparency = 1,
            AutoButtonColor = false,
            Size = UDim2.new(1, 0, 0, 18),
            TextSize = Library.FontSize - 1,
            Text = mode,
            TextColor3 = Library.Scheme.SubText,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 9501,
            LayoutOrder = i,
        })
        RegisterText(btn)
        Pad(btn, 5, 5, 0, 0)
        modeButtons[mode] = btn

        Library:Connect(btn.MouseEnter, function() btn.BackgroundTransparency = 0.85 end)
        Library:Connect(btn.MouseLeave, function() btn.BackgroundTransparency = 1 end)
        Library:Connect(btn.MouseButton1Click, function()
            picker.Mode = mode
            picker.Toggled = false
            RefreshModes()
            picker:Update()
            modeMenu.Visible = false
            Library:SafeCall(info.OnModeChanged, mode)
        end)
    end

    local clearBtn = New("TextButton", {
        Parent = modeMenu,
        BackgroundTransparency = 1,
        AutoButtonColor = false,
        Size = UDim2.new(1, 0, 0, 18),
        TextSize = Library.FontSize - 1,
        Text = "Clear bind",
        TextColor3 = Library.Scheme.Risky,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 9501,
        LayoutOrder = 99,
    })
    RegisterText(clearBtn)
    Pad(clearBtn, 5, 5, 0, 0)
    Library:AddToRegistry(clearBtn, { TextColor3 = "Risky" })

    -- keybind list entry
    local listEntry, listKeyLabel, listNameLabel, listAccentBar, listKeyChip
    if not picker.NoUI then
        listEntry = New("Frame", {
            Parent = KeybindContainer,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 16),
            ZIndex = 7001,
            Visible = picker.Value ~= "NONE",
        })

        listAccentBar = New("Frame", {
            Parent = listEntry,
            BackgroundColor3 = Library.Scheme.Accent,
            BorderSizePixel = 0,
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 0, 0.5, 0),
            Size = UDim2.fromOffset(2, 10),
            Visible = false,
            ZIndex = 7002,
        })
        Library:AddToRegistry(listAccentBar, { BackgroundColor3 = "Accent" })
        Corner(listAccentBar, 1)

        listNameLabel = Label({
            Parent = listEntry,
            Position = UDim2.fromOffset(7, 0),
            Size = UDim2.new(1, -62, 1, 0),
            Text = picker.Text,
            TextSize = Library.FontSize - 2,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ColorKey = "SubText",
            ZIndex = 7002,
        })

        listKeyChip = New("Frame", {
            Parent = listEntry,
            BackgroundColor3 = Library.Scheme.Raised,
            BorderSizePixel = 0,
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, 0, 0.5, 0),
            Size = UDim2.fromOffset(0, 13),
            AutomaticSize = Enum.AutomaticSize.X,
            ZIndex = 7002,
        })
        Library:AddToRegistry(listKeyChip, { BackgroundColor3 = "Raised" })
        Corner(listKeyChip, 2)
        Pad(listKeyChip, 4, 4, 0, 0)

        listKeyLabel = Label({
            Parent = listKeyChip,
            Size = UDim2.fromOffset(0, 0),
            AutomaticSize = Enum.AutomaticSize.XY,
            Text = picker.Value,
            TextSize = Library.FontSize - 2,
            TextXAlignment = Enum.TextXAlignment.Center,
            ColorKey = "Dim",
            ZIndex = 7003,
        })

        picker.ListEntry = listEntry
        RegisterKeybindEntry(listEntry, listNameLabel, listKeyChip)
    end

    local function Repaint(instance, prop, key)
        instance[prop] = Library.Scheme[key]
        local entry = Library.RegistryMap[instance]
        if entry then entry.Properties[prop] = key end
    end

    function picker:Update()
        local bound  = self.Value ~= "NONE"
        local active = self:GetState()

        display.Text = bound and self.Value or "NONE"
        Repaint(display, "TextColor3", active and "Accent" or (bound and "Text" or "Dim"))
        Repaint(buttonStroke, "Color", active and "Accent" or "Outline")

        if listEntry then
            listEntry.Visible = bound or self.Mode == "Always"
            listNameLabel.Text = (self.Mode == "Toggle")
                and self.Text
                or ("%s  %s"):format(self.Text, self.Mode:lower())
            listKeyLabel.Text = self.Value
            listAccentBar.Visible = active
            Repaint(listKeyLabel, "TextColor3", active and "Accent" or "Dim")
            Repaint(listNameLabel, "TextColor3", active and "Text" or "SubText")
            QueueKeybindWidth()
        end
    end

    function picker:GetState()
        if self.Value == "NONE" and self.Mode ~= "Always" then return false end
        if self.Mode == "Always" then return true end
        if self.Mode == "Toggle" then return self.Toggled end
        return self.Holding
    end

    function picker:SetValue(data)
        if typeof(data) == "table" then
            self.Value = data[1] and tostring(data[1]):upper() or "NONE"
            self.Mode = data[2] or self.Mode
            self.RawKey = KeyFromString(data.Raw or "")
        elseif typeof(data) == "EnumItem" then
            self.RawKey = data
            self.Value = KeyName(data)
        elseif typeof(data) == "string" then
            local k = KeyFromString(data)
            self.RawKey = k
            self.Value = k and KeyName(k) or "NONE"
        end
        RefreshModes()
        self:Update()
        self:DoChanged()
    end

    function picker:SetText(text)
        self.Text = text
        if listNameLabel then listNameLabel.Text = text end
    end

    function picker:OnClick(fn)
        table.insert(self.Clicked, fn)
        return self
    end

    function picker:OnChanged(fn)
        table.insert(self.Changed, fn)
        Library:SafeCall(fn, self:GetState())
        return self
    end

    function picker:DoChanged()
        for _, fn in ipairs(self.Changed) do
            Library:SafeCall(fn, self:GetState())
        end
        Library:SafeCall(info.Callback, self:GetState())
    end

    function picker:DoClick()
        for _, fn in ipairs(self.Clicked) do
            Library:SafeCall(fn, self:GetState())
        end
    end

    -- binding flow
    local binding = false

    Library:Connect(button.MouseButton1Click, function()
        if binding then return end
        binding = true
        display.Text = "..."
        Repaint(display, "TextColor3", "Accent")
    end)

    Library:Connect(button.MouseEnter, function()
        if not picker:GetState() then
            buttonStroke.Color = Library.Scheme.Accent
        end
    end)
    Library:Connect(button.MouseLeave, function()
        if not picker:GetState() then
            buttonStroke.Color = Library.Scheme.Outline
        end
    end)

    Library:Connect(button.MouseButton2Click, function()
        ClosePopups(modeMenu)
        PlacePopup(modeMenu, button, "right")
        modeMenu.Visible = not modeMenu.Visible
        RefreshModes()
    end)

    Library:Connect(UserInputService.InputBegan, function(input, processed)
        if Library.Unloaded then return end

        if binding then
            local key
            if input.UserInputType == Enum.UserInputType.Keyboard then
                if input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.Backspace then
                    binding = false
                    picker.RawKey = nil
                    picker.Value = "NONE"
                    picker:Update()
                    picker:DoChanged()
                    return
                end
                key = input.KeyCode
            elseif MouseNames[input.UserInputType] then
                key = input.UserInputType
            end
            if key then
                binding = false
                picker.RawKey = key
                picker.Value = KeyName(key)
                picker:Update()
                picker:DoChanged()
            end
            return
        end

        local match = false
        if picker.RawKey then
            if input.UserInputType == Enum.UserInputType.Keyboard then
                match = (input.KeyCode == picker.RawKey)
            else
                match = (input.UserInputType == picker.RawKey)
            end
        end
        if not match then return end
        if processed and input.UserInputType == Enum.UserInputType.Keyboard then return end

        if picker.Mode == "Toggle" then
            picker.Toggled = not picker.Toggled
            if picker.SyncToggleState and owner.SetValue then
                owner:SetValue(picker.Toggled)
            end
            picker:Update()
            picker:DoChanged()
        elseif picker.Mode == "Hold" then
            picker.Holding = true
            picker:Update()
            picker:DoChanged()
        end
        picker:DoClick()
    end)

    Library:Connect(UserInputService.InputEnded, function(input)
        if picker.Mode ~= "Hold" or not picker.RawKey then return end
        local match
        if input.UserInputType == Enum.UserInputType.Keyboard then
            match = (input.KeyCode == picker.RawKey)
        else
            match = (input.UserInputType == picker.RawKey)
        end
        if match then
            picker.Holding = false
            picker:Update()
            picker:DoChanged()
        end
    end)

    Library:Connect(clearBtn.MouseButton1Click, function()
        picker.RawKey = nil
        picker.Value = "NONE"
        picker.Toggled = false
        picker:Update()
        picker:DoChanged()
        modeMenu.Visible = false
    end)

    if info.Default then
        picker:SetValue(info.Default)
    end
    RefreshModes()
    picker:Update()

    if info.Tooltip then Library:AddTooltip(info.Tooltip, button) end

    picker.Instance = button
    Library.Options[idx] = picker
    table.insert(Library.KeyPickers, picker)

    if typeof(owner) == "table" then
        owner.KeyPicker = picker
    end

    return picker
end

--// ColorPicker /////////////////////////////////////////////////////////////

local function CreateColorPicker(owner, idx, info)
    info = info or {}

    local base = info.Default or Color3.fromRGB(255, 255, 255)
    local h, s, v = base:ToHSV()

    local picker = {
        Type = "ColorPicker",
        Idx = idx,
        Hue = h, Sat = s, Vib = v,
        Value = base,
        Transparency = info.Transparency,
        Title = info.Title or info.Text or tostring(idx),
        Changed = {},
    }

    local holder = owner.AddonHolder

    local swatch = New("TextButton", {
        Parent = holder,
        Name = "ColorPicker_" .. tostring(idx),
        BackgroundColor3 = base,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Size = UDim2.fromOffset(26, 14),
        Text = "",
        ZIndex = (owner.ZIndex or 2) + 1,
        LayoutOrder = 1,
    })
    Corner(swatch, 3)
    Stroke(swatch, "Outline")

    -- popup
    local menu = RegisterPopup(New("Frame", {
        Parent = ScreenGui,
        Name = "ColorMenu_" .. RandomName(),
        BackgroundColor3 = Library.Scheme.Surface,
        BorderSizePixel = 0,
        Size = UDim2.fromOffset(200, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Visible = false,
        ZIndex = 9600,
    }))
    Library:AddToRegistry(menu, { BackgroundColor3 = "Surface" })
    Corner(menu, 4)
    Stroke(menu, "Outline")
    Elevate(menu, 1.2, true)
    AttachShadow(menu, 4, 4, 2)
    List(menu, 7)
    Pad(menu, 8, 8, 8, 8)

    Label({
        Parent = menu,
        Size = UDim2.new(1, 0, 0, 14),
        Text = picker.Title,
        ZIndex = 9601,
        LayoutOrder = 0,
    })

    local pickRow = New("Frame", {
        Parent = menu,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 130),
        ZIndex = 9601,
        LayoutOrder = 1,
    })

    local satval = New("Frame", {
        Parent = pickRow,
        BackgroundColor3 = Color3.fromHSV(h, 1, 1),
        BorderSizePixel = 0,
        Size = UDim2.new(1, -26, 1, 0),
        ZIndex = 9602,
    })
    Corner(satval, 3)

    local whiteGrad = New("Frame", {
        Parent = satval,
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0,
        Size = UDim2.fromScale(1, 1),
        ZIndex = 9603,
    })
    Corner(whiteGrad, 3)
    New("UIGradient", {
        Parent = whiteGrad,
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0),
            NumberSequenceKeypoint.new(1, 1),
        }),
    })

    local blackGrad = New("Frame", {
        Parent = satval,
        BackgroundColor3 = Color3.new(0, 0, 0),
        BorderSizePixel = 0,
        Size = UDim2.fromScale(1, 1),
        ZIndex = 9604,
    })
    Corner(blackGrad, 3)
    New("UIGradient", {
        Parent = blackGrad,
        Rotation = 90,
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(1, 0),
        }),
    })

    local svCursor = New("Frame", {
        Parent = satval,
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Size = UDim2.fromOffset(8, 8),
        ZIndex = 9606,
    })
    Corner(svCursor, 4)
    New("UIStroke", { Parent = svCursor, Color = Color3.new(1, 1, 1), Thickness = 1.5 })

    local hueBar = New("Frame", {
        Parent = pickRow,
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, 0, 0, 0),
        Size = UDim2.new(0, 18, 1, 0),
        ZIndex = 9602,
    })
    Corner(hueBar, 3)
    New("UIGradient", {
        Parent = hueBar,
        Rotation = 90,
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0.00, Color3.fromRGB(255, 0, 0)),
            ColorSequenceKeypoint.new(0.17, Color3.fromRGB(255, 0, 255)),
            ColorSequenceKeypoint.new(0.33, Color3.fromRGB(0, 0, 255)),
            ColorSequenceKeypoint.new(0.50, Color3.fromRGB(0, 255, 255)),
            ColorSequenceKeypoint.new(0.67, Color3.fromRGB(0, 255, 0)),
            ColorSequenceKeypoint.new(0.83, Color3.fromRGB(255, 255, 0)),
            ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 0, 0)),
        }),
    })

    local hueCursor = New("Frame", {
        Parent = hueBar,
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0, 0),
        Size = UDim2.new(1, 4, 0, 3),
        ZIndex = 9605,
    })
    Corner(hueCursor, 2)

    -- transparency bar (optional)
    local alphaBar, alphaCursor
    if picker.Transparency then
        alphaBar = New("Frame", {
            Parent = menu,
            BackgroundColor3 = base,
            BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 0, 14),
            ZIndex = 9602,
            LayoutOrder = 2,
        })
        Corner(alphaBar, 3)
        New("UIGradient", {
            Parent = alphaBar,
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0),
                NumberSequenceKeypoint.new(1, 1),
            }),
        })
        alphaCursor = New("Frame", {
            Parent = alphaBar,
            BackgroundColor3 = Color3.new(1, 1, 1),
            BorderSizePixel = 0,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(0, 0, 0.5, 0),
            Size = UDim2.new(0, 3, 1, 4),
            ZIndex = 9605,
        })
        Corner(alphaCursor, 2)
    end

    local hexBox = New("TextBox", {
        Parent = menu,
        BackgroundColor3 = Library.Scheme.Raised,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 20),
        TextSize = Library.FontSize - 1,
        TextColor3 = Library.Scheme.Text,
        Text = "#FFFFFF",
        ClearTextOnFocus = false,
        ZIndex = 9602,
        LayoutOrder = 3,
    })
    RegisterText(hexBox)
    Library:AddToRegistry(hexBox, { BackgroundColor3 = "Raised", TextColor3 = "Text" })
    Corner(hexBox, 3)
    Stroke(hexBox, "Outline")

    function picker:Display()
        local col = Color3.fromHSV(self.Hue, self.Sat, self.Vib)
        self.Value = col
        satval.BackgroundColor3 = Color3.fromHSV(self.Hue, 1, 1)
        svCursor.Position = UDim2.fromScale(self.Sat, 1 - self.Vib)
        hueCursor.Position = UDim2.new(0.5, 0, self.Hue, 0)
        swatch.BackgroundColor3 = col
        hexBox.Text = "#" .. col:ToHex():upper()
        if alphaBar then
            alphaBar.BackgroundColor3 = col
            alphaCursor.Position = UDim2.new(1 - self.Transparency, 0, 0.5, 0)
            swatch.BackgroundTransparency = self.Transparency
        end
    end

    function picker:DoChanged()
        for _, fn in ipairs(self.Changed) do
            Library:SafeCall(fn, self.Value, self.Transparency)
        end
        Library:SafeCall(info.Callback, self.Value, self.Transparency)
    end

    function picker:OnChanged(fn)
        table.insert(self.Changed, fn)
        Library:SafeCall(fn, self.Value, self.Transparency)
        return self
    end

    function picker:SetValueRGB(col, transparency)
        local hh, ss, vv = col:ToHSV()
        self.Hue, self.Sat, self.Vib = hh, ss, vv
        if transparency then self.Transparency = transparency end
        self:Display()
        self:DoChanged()
    end

    function picker:SetValue(data)
        if typeof(data) == "Color3" then
            return self:SetValueRGB(data)
        end
        if typeof(data) == "table" then
            self.Hue = data[1] or self.Hue
            self.Sat = data[2] or self.Sat
            self.Vib = data[3] or self.Vib
            if data[4] and self.Transparency then self.Transparency = data[4] end
            self:Display()
            self:DoChanged()
        end
    end

    -- interaction
    local draggingSV, draggingHue, draggingAlpha = false, false, false

    Library:Connect(satval.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            draggingSV = true
        end
    end)
    Library:Connect(hueBar.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            draggingHue = true
        end
    end)
    if alphaBar then
        Library:Connect(alphaBar.InputBegan, function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1
                or input.UserInputType == Enum.UserInputType.Touch then
                draggingAlpha = true
            end
        end)
    end

    Library:Connect(UserInputService.InputEnded, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            draggingSV, draggingHue, draggingAlpha = false, false, false
        end
    end)

    Library:Connect(RunService.RenderStepped, function()
        if not menu.Visible then return end
        if draggingSV then
            local ax, ay = MouseAlpha(satval)
            picker.Sat, picker.Vib = ax, 1 - ay
            picker:Display()
            picker:DoChanged()
        elseif draggingHue then
            local _, ay = MouseAlpha(hueBar)
            picker.Hue = ay
            picker:Display()
            picker:DoChanged()
        elseif draggingAlpha and alphaBar then
            local ax = MouseAlpha(alphaBar)
            picker.Transparency = 1 - ax
            picker:Display()
            picker:DoChanged()
        end
    end)

    Library:Connect(hexBox.FocusLost, function()
        local text = hexBox.Text:gsub("#", "")
        local ok, col = pcall(Color3.fromHex, text)
        if ok and col then
            picker:SetValueRGB(col)
        else
            picker:Display()
        end
    end)

    Library:Connect(swatch.MouseButton1Click, function()
        ClosePopups(menu)
        PlacePopup(menu, swatch, "right")
        menu.Visible = not menu.Visible
    end)

    Library:Connect(RunService.RenderStepped, function()
        if menu.Visible then PlacePopup(menu, swatch, "right") end
    end)

    picker:Display()
    if info.Tooltip then Library:AddTooltip(info.Tooltip, swatch) end

    picker.Instance = swatch
    Library.Options[idx] = picker

    if typeof(owner) == "table" then
        owner.ColorPicker = picker
    end

    return picker
end

--// Elements ////////////////////////////////////////////////////////////////

local Elements = {}
Elements.__index = Elements

-- Every element claims the next slot so insertion order is always render order.
local function NextOrder(self)
    self._order = (self._order or 0) + 1
    return self._order
end

local function NewRow(self, height, order)
    local row = New("Frame", {
        Parent = self.Container,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, height or 16),
        LayoutOrder = order or NextOrder(self),
        ZIndex = 3,
    })
    return row
end

local function AddonHolder(row, zindex)
    local holder = New("Frame", {
        Parent = row,
        Name = "Addons",
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, 0, 0.5, 0),
        Size = UDim2.fromOffset(0, 0),
        AutomaticSize = Enum.AutomaticSize.XY,
        ZIndex = (zindex or 3) + 1,
    })
    local l = List(holder, 4, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Right)
    l.VerticalAlignment = Enum.VerticalAlignment.Center
    return holder
end

--------------------------------------------------------------------- Divider
function Elements:AddDivider()
    local row = NewRow(self, 7)
    local line = New("Frame", {
        Parent = row,
        BackgroundColor3 = Library.Scheme.Outline,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 0, 0.5, 0),
        Size = UDim2.new(1, 0, 0, 1),
        ZIndex = 3,
    })
    Library:AddToRegistry(line, { BackgroundColor3 = "Outline" })
    -- fades out at both ends instead of butting into the padding
    New("UIGradient", {
        Parent = line,
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0.00, 1),
            NumberSequenceKeypoint.new(0.14, 0),
            NumberSequenceKeypoint.new(0.86, 0),
            NumberSequenceKeypoint.new(1.00, 1),
        }),
    })
    return { Instance = row }
end

----------------------------------------------------------------------- Label
function Elements:AddLabel(a, b)
    local info = (typeof(a) == "table") and a or { Text = a, DoesWrap = b }
    local wrap = info.DoesWrap or false

    local row = New("Frame", {
        Parent = self.Container,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, wrap and 0 or 15),
        AutomaticSize = wrap and Enum.AutomaticSize.Y or Enum.AutomaticSize.None,
        LayoutOrder = NextOrder(self),
        ZIndex = 3,
    })

    local holder = AddonHolder(row, 3)

    local text = Label({
        Parent = row,
        Size = wrap and UDim2.new(1, 0, 0, 0) or UDim2.new(1, -4, 1, 0),
        AutomaticSize = wrap and Enum.AutomaticSize.Y or Enum.AutomaticSize.None,
        Text = info.Text or "",
        TextWrapped = wrap,
        TextYAlignment = wrap and Enum.TextYAlignment.Top or Enum.TextYAlignment.Center,
        RichText = info.RichText or false,
        ColorKey = info.Disabled and "Dim" or "Text",
        ZIndex = 3,
    })

    local obj = {
        Type = "Label",
        Instance = row,
        TextLabel = text,
        AddonHolder = holder,
        ZIndex = 3,
        Text = info.Text,
    }

    function obj:SetText(t)
        text.Text = t
        self.Text = t
    end
    function obj:SetVisible(state) row.Visible = state and true or false end

    function obj:AddKeyPicker(idx, kinfo)
        kinfo = kinfo or {}
        kinfo.Text = kinfo.Text or info.Text
        return CreateKeyPicker(self, idx, kinfo)
    end
    function obj:AddColorPicker(idx, cinfo)
        cinfo = cinfo or {}
        cinfo.Title = cinfo.Title or info.Text
        return CreateColorPicker(self, idx, cinfo)
    end

    if info.Tooltip then Library:AddTooltip(info.Tooltip, row) end
    return obj
end

------------------------------------------------------------------- Paragraph
function Elements:AddParagraph(a, b)
    local info = (typeof(a) == "table") and a or { Title = a, Content = b }

    local box = New("Frame", {
        Parent = self.Container,
        BackgroundColor3 = Library.Scheme.Raised,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        LayoutOrder = NextOrder(self),
        ZIndex = 3,
    })
    Library:AddToRegistry(box, { BackgroundColor3 = "Raised" })
    Corner(box, 3)
    Stroke(box, "Outline")

    -- The accent tick is deliberately kept OUT of the list layout. A child
    -- sized with Scale on the Y axis inside a UIListLayout feeds its own
    -- height back into the parent's AutomaticSize and the box runs away.
    local accentTick = New("Frame", {
        Parent = box,
        BackgroundColor3 = Library.Scheme.Accent,
        BorderSizePixel = 0,
        Size = UDim2.new(0, 2, 1, 0),
        ZIndex = 4,
    })
    Library:AddToRegistry(accentTick, { BackgroundColor3 = "Accent" })

    local inner = New("Frame", {
        Parent = box,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        ZIndex = 4,
    })
    List(inner, 2)
    Pad(inner, 9, 8, 6, 7)

    local title = Label({
        Parent = inner,
        Size = UDim2.new(1, 0, 0, 15),
        Text = info.Title or "",
        RichText = true,
        ZIndex = 5,
        LayoutOrder = 1,
        Visible = (info.Title ~= nil and info.Title ~= ""),
    })

    local content = Label({
        Parent = inner,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Text = info.Content or info.Text or "",
        TextWrapped = true,
        TextYAlignment = Enum.TextYAlignment.Top,
        RichText = true,
        ColorKey = "SubText",
        ZIndex = 5,
        LayoutOrder = 2,
    })

    local obj = { Type = "Paragraph", Instance = box }
    function obj:SetTitle(t) title.Text = t; title.Visible = (t ~= nil and t ~= "") end
    function obj:SetContent(t) content.Text = t end
    function obj:SetText(t) content.Text = t end
    function obj:SetVisible(state) box.Visible = state and true or false end

    if info.Tooltip then Library:AddTooltip(info.Tooltip, box) end
    return obj
end

---------------------------------------------------------------------- Button
function Elements:AddButton(a, b)
    local info = (typeof(a) == "table") and a or { Text = a, Func = b }

    local row = NewRow(self, 22)
    local layout = List(row, 4, Enum.FillDirection.Horizontal)

    local function MakeButton(binfo, parent)
        local btn = New("TextButton", {
            Parent = parent,
            BackgroundColor3 = Library.Scheme.Raised,
            BorderSizePixel = 0,
            AutoButtonColor = false,
            Size = UDim2.new(1, 0, 1, 0),
            TextSize = Library.FontSize,
            Text = binfo.Text or "Button",
            TextColor3 = binfo.Risky and Library.Scheme.Risky or Library.Scheme.Text,
            ZIndex = 4,
        })
        RegisterText(btn)
        Library:AddToRegistry(btn, {
            BackgroundColor3 = "Raised",
            TextColor3 = binfo.Risky and "Risky" or "Text",
        })
        Corner(btn, 3)
        local btnStroke = Stroke(btn, "Outline")

        local disabled = binfo.Disabled or false
        local clicks, lastClick = 0, 0

        local hovering = false

        Library:Connect(btn.MouseEnter, function()
            hovering = true
            if disabled then return end
            Tween(btn, { BackgroundColor3 = Library.Scheme.Hover }, Library.Motion.Hover)
            Tween(btnStroke, { Color = Library.Scheme.Dim }, Library.Motion.Hover)
        end)
        Library:Connect(btn.MouseLeave, function()
            hovering = false
            Tween(btn, { BackgroundColor3 = Library.Scheme.Raised }, Library.Motion.Hover)
            Tween(btnStroke, { Color = Library.Scheme.Outline }, Library.Motion.Hover)
            clicks = 0
            btn.Text = binfo.Text or "Button"
        end)
        -- a press should be felt, not just hovered
        Library:Connect(btn.MouseButton1Down, function()
            if disabled then return end
            Tween(btn, { BackgroundColor3 = Library.Scheme.Surface }, Library.Motion.Press)
        end)
        Library:Connect(btn.MouseButton1Up, function()
            if disabled then return end
            Tween(btn, {
                BackgroundColor3 = hovering and Library.Scheme.Hover or Library.Scheme.Raised,
            }, Library.Motion.Press)
        end)
        Library:Connect(btn.MouseButton1Click, function()
            if disabled then return end
            if binfo.DoubleClick then
                if os.clock() - lastClick > 1.2 then clicks = 0 end
                lastClick = os.clock()
                clicks += 1
                if clicks < 2 then
                    btn.Text = "Are you sure?"
                    return
                end
                clicks = 0
                btn.Text = binfo.Text or "Button"
            end
            Library:SafeCall(binfo.Func or binfo.Callback)
        end)

        if binfo.Tooltip then Library:AddTooltip(binfo.Tooltip, btn) end

        local o = { Instance = btn }
        function o:SetText(t) binfo.Text = t; btn.Text = t end
        function o:SetDisabled(state)
            disabled = state and true or false
            btn.TextColor3 = disabled and Library.Scheme.Dim or Library.Scheme.Text
            Library.RegistryMap[btn].Properties.TextColor3 = disabled and "Dim" or "Text"
        end
        return o
    end

    local sub = {}
    local first = MakeButton(info, row)
    table.insert(sub, first)

    local function Reflow()
        local n = #sub
        for _, o in ipairs(sub) do
            o.Instance.Size = UDim2.new(1 / n, -(4 * (n - 1)) / n, 1, 0)
        end
    end
    Reflow()

    local obj = { Type = "Button", Instance = row, Main = first }
    function obj:SetText(t) first:SetText(t) end
    function obj:SetDisabled(s) first:SetDisabled(s) end
    function obj:SetVisible(s) row.Visible = s and true or false end
    function obj:AddButton(binfo, bfunc)
        local bi = (typeof(binfo) == "table") and binfo or { Text = binfo, Func = bfunc }
        local o = MakeButton(bi, row)
        table.insert(sub, o)
        Reflow()
        return o
    end

    return obj
end

---------------------------------------------------------------------- Toggle
function Elements:AddToggle(idx, info)
    info = info or {}

    local row = NewRow(self, 16)
    local holder = AddonHolder(row, 3)

    -- Bleeds into the groupbox padding so the highlight reads as a full row
    -- rather than a floating strip around the text.
    local rowHover = New("Frame", {
        Parent = row,
        BackgroundColor3 = Library.Scheme.Hover,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Position = UDim2.fromOffset(-4, -2),
        Size = UDim2.new(1, 8, 1, 4),
        ZIndex = 1,
    })
    Library:AddToRegistry(rowHover, { BackgroundColor3 = "Hover" })
    Corner(rowHover, 3)

    local box = New("Frame", {
        Parent = row,
        BackgroundColor3 = Library.Scheme.Raised,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 0, 0.5, 0),
        Size = UDim2.fromOffset(13, 13),
        ZIndex = 4,
    })
    Library:AddToRegistry(box, { BackgroundColor3 = "Raised" })
    Corner(box, 3)
    local boxStroke = Stroke(box, "Outline")

    local fill = New("Frame", {
        Parent = box,
        BackgroundColor3 = Library.Scheme.Accent,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromScale(0, 0),
        ZIndex = 5,
    })
    Library:AddToRegistry(fill, { BackgroundColor3 = "Accent" })
    Corner(fill, 2)
    New("UIGradient", {
        Parent = fill,
        Rotation = 90,
        Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(216, 216, 222)),
    })

    -- An actual tick, drawn from two rotated bars. A filled square says
    -- "something is here"; a check says "this is on".
    local tick = New("Frame", {
        Parent = box,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        ZIndex = 6,
    })
    local tickScale = New("UIScale", { Parent = tick, Scale = 0 })

    local function TickArm(length, x, y, rotation)
        local arm = New("Frame", {
            Parent = tick,
            BackgroundColor3 = Library.Scheme.Background,
            BorderSizePixel = 0,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromOffset(x, y),
            Size = UDim2.fromOffset(length, 2),
            Rotation = rotation,
            ZIndex = 6,
        })
        Library:AddToRegistry(arm, { BackgroundColor3 = "Background" })
        Corner(arm, 1)
        return arm
    end

    TickArm(5, 4, 8, 45)    -- short stroke, down into the joint
    TickArm(9, 8, 6, -45)   -- long stroke, back up to the right

    local text = Label({
        Parent = row,
        Position = UDim2.fromOffset(19, 0),
        Size = UDim2.new(1, -19, 1, 0),
        Text = info.Text or tostring(idx),
        ColorKey = info.Risky and "Risky" or "Text",
        ZIndex = 4,
    })

    -- Sits BELOW the addon holder on purpose. Anything non-interactive above
    -- it still passes clicks through, but a key picker or colour swatch
    -- parked on this row must win, or clicking the swatch just flips the
    -- toggle instead of opening the picker.
    local hit = New("TextButton", {
        Parent = row,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 1, 0),
        Text = "",
        ZIndex = 2,
    })

    local toggle = {
        Type = "Toggle",
        Idx = idx,
        Value = info.Default or false,
        Disabled = info.Disabled or false,
        Changed = {},
        Instance = row,
        AddonHolder = holder,
        ZIndex = 4,
        Text = info.Text,
    }

    function toggle:Display()
        local on = self.Value and not self.Disabled
        Tween(fill, { Size = on and UDim2.fromScale(1, 1) or UDim2.fromScale(0, 0) }, 0.12)
        Tween(tickScale, { Scale = on and 1 or 0 }, on and 0.18 or 0.08,
            on and Enum.EasingStyle.Back or Enum.EasingStyle.Quad)
        Tween(boxStroke, { Color = on and Library.Scheme.Accent or Library.Scheme.Outline }, 0.12)
        Library.RegistryMap[boxStroke].Properties.Color = on and "Accent" or "Outline"

        local key = self.Disabled and "Dim" or (info.Risky and "Risky" or "Text")
        text.TextColor3 = Library.Scheme[key]
        Library.RegistryMap[text].Properties.TextColor3 = key
    end

    function toggle:DoChanged()
        for _, fn in ipairs(self.Changed) do
            Library:SafeCall(fn, self.Value)
        end
        Library:SafeCall(info.Callback, self.Value)
        Library:UpdateDependencyBoxes()
    end

    function toggle:SetValue(value, silent)
        if self.Disabled then return end
        self.Value = value and true or false
        self:Display()
        if not silent then self:DoChanged() end
    end

    function toggle:OnChanged(fn)
        table.insert(self.Changed, fn)
        Library:SafeCall(fn, self.Value)
        return self
    end

    function toggle:SetText(t)
        self.Text = t
        text.Text = t
    end

    function toggle:SetDisabled(state)
        self.Disabled = state and true or false
        self:Display()
    end

    function toggle:SetVisible(state) row.Visible = state and true or false end

    function toggle:AddKeyPicker(kidx, kinfo)
        kinfo = kinfo or {}
        kinfo.Text = kinfo.Text or info.Text
        return CreateKeyPicker(self, kidx, kinfo)
    end

    function toggle:AddColorPicker(cidx, cinfo)
        cinfo = cinfo or {}
        cinfo.Title = cinfo.Title or info.Text
        return CreateColorPicker(self, cidx, cinfo)
    end

    Library:Connect(hit.MouseButton1Click, function()
        if toggle.Disabled then return end
        toggle:SetValue(not toggle.Value)
    end)
    Library:Connect(hit.MouseEnter, function()
        if toggle.Disabled then return end
        Tween(box, { BackgroundColor3 = Library.Scheme.Hover }, Library.Motion.Hover)
        Tween(rowHover, { BackgroundTransparency = 0.82 }, Library.Motion.Hover)
    end)
    Library:Connect(hit.MouseLeave, function()
        Tween(box, { BackgroundColor3 = Library.Scheme.Raised }, Library.Motion.Hover)
        Tween(rowHover, { BackgroundTransparency = 1 }, Library.Motion.Hover)
    end)
    Library:Connect(hit.MouseButton1Down, function()
        if toggle.Disabled then return end
        Tween(rowHover, { BackgroundTransparency = 0.68 }, Library.Motion.Press)
    end)
    Library:Connect(hit.MouseButton1Up, function()
        Tween(rowHover, { BackgroundTransparency = 0.82 }, Library.Motion.Press)
    end)

    if info.Tooltip then Library:AddTooltip(info.Tooltip, row) end

    toggle:Display()
    Library.Toggles[idx] = toggle
    return toggle
end

---------------------------------------------------------------------- Slider
function Elements:AddSlider(idx, info)
    info = info or {}
    local min      = info.Min or 0
    local max      = info.Max or 100
    local rounding = info.Rounding or 0
    local suffix   = info.Suffix or ""
    local compact  = info.Compact or false

    local wrapper = New("Frame", {
        Parent = self.Container,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, compact and 14 or 29),
        LayoutOrder = NextOrder(self),
        ZIndex = 3,
    })

    local caption
    if not compact then
        caption = Label({
            Parent = wrapper,
            Size = UDim2.new(1, -36, 0, 14),
            Text = (info.Text or tostring(idx)) .. ": " .. tostring(info.Default or min) .. suffix,
            ZIndex = 4,
        })
    end

    local bar = New("Frame", {
        Parent = wrapper,
        BackgroundColor3 = Library.Scheme.Raised,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0, 1),
        Position = UDim2.new(0, 0, 1, 0),
        Size = UDim2.new(1, 0, 0, compact and 14 or 11),
        ZIndex = 4,
    })
    Library:AddToRegistry(bar, { BackgroundColor3 = "Raised" })
    Corner(bar, 3)
    local barStroke = Stroke(bar, "Outline")

    local fill = New("Frame", {
        Parent = bar,
        BackgroundColor3 = Library.Scheme.Accent,
        BorderSizePixel = 0,
        Size = UDim2.fromScale(0, 1),
        ZIndex = 5,
    })
    Library:AddToRegistry(fill, { BackgroundColor3 = "Accent" })
    Corner(fill, 3)
    -- brighter at the leading edge, so the bar has a direction
    New("UIGradient", {
        Parent = fill,
        Color = ColorSequence.new(Color3.fromRGB(186, 186, 192), Color3.fromRGB(255, 255, 255)),
    })

    local compactLabel
    if compact then
        compactLabel = Label({
            Parent = bar,
            Size = UDim2.new(1, 0, 1, 0),
            Text = "",
            TextXAlignment = Enum.TextXAlignment.Center,
            TextSize = Library.FontSize - 1,
            ZIndex = 6,
        })
    end

    -- +/- steppers
    local steppers = New("Frame", {
        Parent = wrapper,
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, 0, 0, 0),
        Size = UDim2.fromOffset(32, 14),
        Visible = not compact,
        ZIndex = 6,
    })
    local stepLayout = List(steppers, 2, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Right)
    stepLayout.VerticalAlignment = Enum.VerticalAlignment.Center

    local function Stepper(sign, order)
        local b = New("TextButton", {
            Parent = steppers,
            BackgroundTransparency = 1,
            AutoButtonColor = false,
            Size = UDim2.fromOffset(13, 13),
            TextSize = Library.FontSize,
            Text = sign,
            TextColor3 = Library.Scheme.Dim,
            LayoutOrder = order,
            ZIndex = 7,
        })
        RegisterText(b)
        Library:AddToRegistry(b, { TextColor3 = "Dim" })
        Library:Connect(b.MouseEnter, function() b.TextColor3 = Library.Scheme.Accent end)
        Library:Connect(b.MouseLeave, function() b.TextColor3 = Library.Scheme.Dim end)
        return b
    end

    local plusBtn  = Stepper("+", 1)
    local minusBtn = Stepper("-", 2)

    local slider = {
        Type = "Slider",
        Idx = idx,
        Value = info.Default or min,
        Min = min, Max = max,
        Rounding = rounding,
        Changed = {},
        Instance = wrapper,
        Text = info.Text,
    }

    function slider:Display()
        local alpha = (self.Max - self.Min) == 0 and 0 or (self.Value - self.Min) / (self.Max - self.Min)
        Tween(fill, { Size = UDim2.fromScale(math.clamp(alpha, 0, 1), 1) }, 0.06)
        local shown = tostring(Round(self.Value, self.Rounding))
        if caption then
            caption.Text = (info.Text or tostring(idx)) .. ": " .. shown .. suffix
                .. (info.HideMax and "" or "")
        end
        if compactLabel then
            compactLabel.Text = (info.Text and (info.Text .. ": ") or "") .. shown .. suffix
        end
    end

    function slider:DoChanged()
        for _, fn in ipairs(self.Changed) do
            Library:SafeCall(fn, self.Value)
        end
        Library:SafeCall(info.Callback, self.Value)
    end

    function slider:SetValue(value, silent)
        value = math.clamp(Round(tonumber(value) or self.Min, self.Rounding), self.Min, self.Max)
        self.Value = value
        self:Display()
        if not silent then self:DoChanged() end
    end

    function slider:SetMin(v) self.Min = v; self:SetValue(self.Value) end
    function slider:SetMax(v) self.Max = v; self:SetValue(self.Value) end
    function slider:SetVisible(s) wrapper.Visible = s and true or false end

    function slider:SetDisabled(state, reason)
        self.Disabled = state and true or false
        local key = self.Disabled and "Dim" or "Text"
        if caption then
            caption.TextColor3 = Library.Scheme[key]
            local entry = Library.RegistryMap[caption]
            if entry then entry.Properties.TextColor3 = key end
        end
        fill.BackgroundTransparency = self.Disabled and 0.65 or 0
        plusBtn.Visible = not self.Disabled
        minusBtn.Visible = not self.Disabled
        if reason ~= nil then self.DisabledReason = reason end
    end
    function slider:OnChanged(fn)
        table.insert(self.Changed, fn)
        Library:SafeCall(fn, self.Value)
        return self
    end

    local dragging = false
    local function UpdateFromMouse()
        if slider.Disabled then return end
        local alpha = MouseAlpha(bar)
        slider:SetValue(slider.Min + (slider.Max - slider.Min) * alpha)
    end

    local hoveringBar = false
    local function PaintBar()
        local lit = hoveringBar or dragging
        Tween(barStroke, {
            Color = lit and Library.Scheme.Accent or Library.Scheme.Outline,
        }, Library.Motion.Hover)
        Tween(bar, {
            BackgroundColor3 = lit and Library.Scheme.Hover or Library.Scheme.Raised,
        }, Library.Motion.Hover)
    end

    Library:Connect(bar.MouseEnter, function() hoveringBar = true; PaintBar() end)
    Library:Connect(bar.MouseLeave, function() hoveringBar = false; PaintBar() end)

    Library:Connect(bar.InputBegan, function(input)
        if slider.Disabled then return end
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            PaintBar()
            UpdateFromMouse()
        end
    end)
    Library:Connect(UserInputService.InputEnded, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            if dragging then
                dragging = false
                PaintBar()
            end
        end
    end)
    Library:Connect(RunService.RenderStepped, function()
        if dragging then UpdateFromMouse() end
    end)

    local step = info.Step or (rounding > 0 and (10 ^ -rounding) or 1)
    Library:Connect(plusBtn.MouseButton1Click,  function()
        if not slider.Disabled then slider:SetValue(slider.Value + step) end
    end)
    Library:Connect(minusBtn.MouseButton1Click, function()
        if not slider.Disabled then slider:SetValue(slider.Value - step) end
    end)

    if info.Tooltip then Library:AddTooltip(info.Tooltip, wrapper) end

    slider:Display()
    Library.Options[idx] = slider
    return slider
end

-------------------------------------------------------------------- Dropdown
function Elements:AddDropdown(idx, info)
    info = info or {}
    local multi      = info.Multi or false
    local searchable = info.Searchable or false
    local maxVisible = info.MaxVisibleDropdownItems or 9

    local wrapper = New("Frame", {
        Parent = self.Container,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, info.Text and 38 or 20),
        LayoutOrder = NextOrder(self),
        ZIndex = 3,
    })

    if info.Text then
        Label({
            Parent = wrapper,
            Size = UDim2.new(1, 0, 0, 14),
            Text = info.Text,
            ZIndex = 4,
        })
    end

    local display = New("TextButton", {
        Parent = wrapper,
        Name = "Dropdown_" .. tostring(idx),
        BackgroundColor3 = Library.Scheme.Raised,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        AnchorPoint = Vector2.new(0, 1),
        Position = UDim2.new(0, 0, 1, 0),
        Size = UDim2.new(1, 0, 0, 20),
        Text = "",
        ZIndex = 4,
    })
    Library:AddToRegistry(display, { BackgroundColor3 = "Raised" })
    Corner(display, 3)
    local displayStroke = Stroke(display, "Outline")

    local displayLabel = Label({
        Parent = display,
        Size = UDim2.new(1, -24, 1, 0),
        Position = UDim2.fromOffset(8, 0),
        Text = "---",
        TextXAlignment = Enum.TextXAlignment.Center,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 5,
    })

    local arrow = Label({
        Parent = display,
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -8, 0.5, 0),
        Size = UDim2.fromOffset(10, 14),
        Text = "+",
        TextXAlignment = Enum.TextXAlignment.Center,
        ColorKey = "Dim",
        ZIndex = 5,
    })

    -- popup list
    local menu = RegisterPopup(New("Frame", {
        Parent = ScreenGui,
        Name = "DropMenu_" .. RandomName(),
        BackgroundColor3 = Library.Scheme.Surface,
        BorderSizePixel = 0,
        Size = UDim2.fromOffset(160, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Visible = false,
        ZIndex = 9400,
        ClipsDescendants = false,
    }))
    menu:SetAttribute("AnchorRef", display.Name)
    Library:AddToRegistry(menu, { BackgroundColor3 = "Surface" })
    Corner(menu, 4)
    Stroke(menu, "Outline")
    Elevate(menu, 1.2, true)
    AttachShadow(menu, 4, 4, 2)
    List(menu, 0)
    Pad(menu, 3, 3, 3, 3)

    local searchBox
    if searchable then
        searchBox = New("TextBox", {
            Parent = menu,
            BackgroundColor3 = Library.Scheme.Raised,
            BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 0, 20),
            TextSize = Library.FontSize - 1,
            TextColor3 = Library.Scheme.Text,
            PlaceholderText = "Search...",
            PlaceholderColor3 = Library.Scheme.Dim,
            Text = "",
            ClearTextOnFocus = false,
            LayoutOrder = 0,
            ZIndex = 9402,
        })
        RegisterText(searchBox)
        Library:AddToRegistry(searchBox, { BackgroundColor3 = "Raised", TextColor3 = "Text" })
        Corner(searchBox, 3)
        Pad(searchBox, 6, 6, 0, 0)
    end

    local ITEM_H, ITEM_GAP = 18, 1

    local scroller = New("ScrollingFrame", {
        Parent = menu,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, ITEM_H),
        CanvasSize = UDim2.new(),
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = Library.Scheme.Dim,
        ScrollBarImageTransparency = 0.2,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        ElasticBehavior = Enum.ElasticBehavior.Never,
        ClipsDescendants = true,
        LayoutOrder = 1,
        ZIndex = 9401,
    })
    Library:AddToRegistry(scroller, { ScrollBarImageColor3 = "Dim" })
    local scrollList = List(scroller, ITEM_GAP)

    -- Height is computed from the visible item count: AutomaticSize would
    -- otherwise expand past the cap and the frame would never scroll.
    local function SyncScroller(buttons)
        local shown = 0
        for _, btn in ipairs(buttons) do
            if btn.Visible then shown += 1 end
        end
        local full = math.max(shown, 1) * ITEM_H + math.max(shown - 1, 0) * ITEM_GAP
        local cap  = maxVisible * ITEM_H + math.max(maxVisible - 1, 0) * ITEM_GAP
        local overflow = full > cap

        scroller.Size = UDim2.new(1, 0, 0, math.min(full, cap))
        scroller.CanvasSize = UDim2.fromOffset(0, full)
        scroller.ScrollingEnabled = overflow
        scroller.ScrollBarThickness = overflow and 3 or 0
    end

    local dropdown = {
        Type = "Dropdown",
        Idx = idx,
        Values = info.Values or {},
        Multi = multi,
        Value = multi and {} or nil,
        AllowNull = info.AllowNull or false,
        Changed = {},
        Instance = wrapper,
        Buttons = {},
        Text = info.Text,
    }

    local function RenderDisplay()
        if multi then
            local picked = {}
            for value, state in pairs(dropdown.Value or {}) do
                if state then table.insert(picked, tostring(value)) end
            end
            table.sort(picked)
            displayLabel.Text = (#picked > 0) and table.concat(picked, ", ") or "---"
        else
            displayLabel.Text = dropdown.Value ~= nil and tostring(dropdown.Value) or "---"
        end
    end

    local function IsSelected(value)
        if multi then return dropdown.Value and dropdown.Value[value] == true end
        return dropdown.Value == value
    end

    function dropdown:DoChanged()
        for _, fn in ipairs(self.Changed) do
            Library:SafeCall(fn, self.Value)
        end
        Library:SafeCall(info.Callback, self.Value)
        Library:UpdateDependencyBoxes()
    end

    function dropdown:OnChanged(fn)
        table.insert(self.Changed, fn)
        Library:SafeCall(fn, self.Value)
        return self
    end

    function dropdown:GetActiveValues()
        if not multi then return self.Value end
        local out = {}
        for value, state in pairs(self.Value or {}) do
            if state then table.insert(out, value) end
        end
        table.sort(out)
        return out
    end

    local function RefreshButtons()
        for _, btn in pairs(dropdown.Buttons) do
            local selected = IsSelected(btn:GetAttribute("DropValue"))
            btn.TextColor3 = selected and Library.Scheme.Accent or Library.Scheme.SubText
            btn.BackgroundTransparency = selected and 0.88 or 1
            local marker = btn:FindFirstChild("Marker")
            if marker then marker.Visible = selected end
        end
    end

    function dropdown:BuildList()
        for _, child in ipairs(scroller:GetChildren()) do
            if child:IsA("TextButton") then child:Destroy() end
        end
        table.clear(self.Buttons)

        for i, value in ipairs(self.Values) do
            local btn = New("TextButton", {
                Parent = scroller,
                BackgroundColor3 = Library.Scheme.Accent,
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                AutoButtonColor = false,
                Size = UDim2.new(1, 0, 0, ITEM_H),
                TextSize = Library.FontSize - 1,
                Text = tostring(value),
                TextColor3 = Library.Scheme.SubText,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
                LayoutOrder = i,
                ZIndex = 9402,
            })
            RegisterText(btn)
            btn:SetAttribute("DropValue", value)
            Corner(btn, 2)
            Pad(btn, 9, 6, 0, 0)
            table.insert(self.Buttons, btn)

            -- a tick against the chosen row, so selection survives at a glance
            local marker = New("Frame", {
                Parent = btn,
                Name = "Marker",
                BackgroundColor3 = Library.Scheme.Accent,
                BorderSizePixel = 0,
                AnchorPoint = Vector2.new(0, 0.5),
                Position = UDim2.new(0, -5, 0.5, 0),
                Size = UDim2.fromOffset(2, 10),
                Visible = false,
                ZIndex = 9403,
            })
            Library:AddToRegistry(marker, { BackgroundColor3 = "Accent" })
            Corner(marker, 1)

            Library:Connect(btn.MouseEnter, function()
                if not IsSelected(value) then
                    Tween(btn, { BackgroundTransparency = 0.93 }, Library.Motion.Hover)
                end
            end)
            Library:Connect(btn.MouseLeave, function()
                if not IsSelected(value) then
                    Tween(btn, { BackgroundTransparency = 1 }, Library.Motion.Hover)
                end
            end)
            Library:Connect(btn.MouseButton1Click, function()
                if multi then
                    self.Value = self.Value or {}
                    self.Value[value] = not self.Value[value] or nil
                    if self.Value[value] == nil then self.Value[value] = nil end
                else
                    if self.AllowNull and self.Value == value then
                        self.Value = nil
                    else
                        self.Value = value
                    end
                    menu.Visible = false
                end
                RenderDisplay()
                RefreshButtons()
                self:DoChanged()
            end)
        end

        SyncScroller(self.Buttons)
        RefreshButtons()
    end

    function dropdown:SetValues(values)
        self.Values = values or self.Values
        if multi then
            local clean = {}
            for _, v in ipairs(self.Values) do
                if self.Value and self.Value[v] then clean[v] = true end
            end
            self.Value = clean
        else
            local found = false
            for _, v in ipairs(self.Values) do
                if v == self.Value then found = true break end
            end
            if not found then self.Value = nil end
        end
        self:BuildList()
        RenderDisplay()
    end

    function dropdown:SetValue(value, silent)
        if multi then
            local clean = {}
            if typeof(value) == "table" then
                for k, v in pairs(value) do
                    if typeof(k) == "number" then clean[v] = true
                    elseif v then clean[k] = true end
                end
            end
            self.Value = clean
        else
            self.Value = value
        end
        RenderDisplay()
        RefreshButtons()
        if not silent then self:DoChanged() end
    end

    function dropdown:SetVisible(s) wrapper.Visible = s and true or false end

    local function Reposition()
        menu.Size = UDim2.fromOffset(ToOffset(display.AbsoluteSize.X), 0)
        PlacePopup(menu, display, "left")
    end

    Library:Connect(display.MouseButton1Click, function()
        ClosePopups(menu)
        Reposition()
        menu.Visible = not menu.Visible
        if menu.Visible and searchBox then searchBox.Text = "" end
    end)

    -- the plus turns into a cross on the way open rather than swapping glyph
    Library:Connect(menu:GetPropertyChangedSignal("Visible"), function()
        Tween(arrow, { Rotation = menu.Visible and 45 or 0 }, Library.Motion.State,
            Enum.EasingStyle.Back)
        Tween(displayStroke, {
            Color = menu.Visible and Library.Scheme.Accent or Library.Scheme.Outline,
        }, Library.Motion.Hover)
    end)

    local hoveringDisplay = false
    Library:Connect(display.MouseEnter, function()
        hoveringDisplay = true
        Tween(display, { BackgroundColor3 = Library.Scheme.Hover }, Library.Motion.Hover)
        if not menu.Visible then
            Tween(displayStroke, { Color = Library.Scheme.Dim }, Library.Motion.Hover)
        end
    end)
    Library:Connect(display.MouseLeave, function()
        hoveringDisplay = false
        Tween(display, { BackgroundColor3 = Library.Scheme.Raised }, Library.Motion.Hover)
        if not menu.Visible then
            Tween(displayStroke, { Color = Library.Scheme.Outline }, Library.Motion.Hover)
        end
    end)

    Library:Connect(RunService.RenderStepped, function()
        if menu.Visible then Reposition() end
    end)

    if searchBox then
        Library:Connect(searchBox:GetPropertyChangedSignal("Text"), function()
            local q = searchBox.Text:lower()
            for _, btn in ipairs(dropdown.Buttons) do
                btn.Visible = (q == "") or tostring(btn.Text):lower():find(q, 1, true) ~= nil
            end
            SyncScroller(dropdown.Buttons)
            scroller.CanvasPosition = Vector2.new(0, 0)
        end)
    end

    -- special auto-populating types
    if info.SpecialType == "Player" then
        local function refresh()
            local names = {}
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LocalPlayer or info.ExcludeLocalPlayer ~= true then
                    table.insert(names, plr.Name)
                end
            end
            table.sort(names)
            dropdown:SetValues(names)
        end
        Library:Connect(Players.PlayerAdded, refresh)
        Library:Connect(Players.PlayerRemoving, function() task.defer(refresh) end)
        refresh()
    elseif info.SpecialType == "Team" then
        local names = {}
        for _, team in ipairs(Teams:GetTeams()) do table.insert(names, team.Name) end
        dropdown:SetValues(names)
    else
        dropdown:BuildList()
    end

    if info.Default ~= nil then
        if multi then
            dropdown:SetValue(info.Default, true)
        elseif typeof(info.Default) == "number" then
            dropdown:SetValue(dropdown.Values[info.Default], true)
        else
            dropdown:SetValue(info.Default, true)
        end
    end
    RenderDisplay()
    RefreshButtons()

    if info.Tooltip then Library:AddTooltip(info.Tooltip, display) end

    Library.Options[idx] = dropdown
    return dropdown
end

----------------------------------------------------------------------- Input
function Elements:AddInput(idx, info)
    info = info or {}

    local wrapper = New("Frame", {
        Parent = self.Container,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, info.Text and 38 or 20),
        LayoutOrder = NextOrder(self),
        ZIndex = 3,
    })

    if info.Text then
        Label({
            Parent = wrapper,
            Size = UDim2.new(1, 0, 0, 14),
            Text = info.Text,
            ZIndex = 4,
        })
    end

    local holder = New("Frame", {
        Parent = wrapper,
        BackgroundColor3 = Library.Scheme.Raised,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0, 1),
        Position = UDim2.new(0, 0, 1, 0),
        Size = UDim2.new(1, 0, 0, 20),
        ZIndex = 4,
    })
    Library:AddToRegistry(holder, { BackgroundColor3 = "Raised" })
    Corner(holder, 3)
    local holderStroke = Stroke(holder, "Outline")

    local box = New("TextBox", {
        Parent = holder,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, -12, 1, 0),
        Position = UDim2.fromOffset(6, 0),
        TextSize = Library.FontSize - 1,
        TextColor3 = Library.Scheme.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        PlaceholderText = info.Placeholder or "",
        PlaceholderColor3 = Library.Scheme.Dim,
        Text = info.Default or "",
        ClearTextOnFocus = info.ClearTextOnFocus or false,
        ZIndex = 5,
    })
    RegisterText(box)
    Library:AddToRegistry(box, { TextColor3 = "Text", PlaceholderColor3 = "Dim" })

    local input = {
        Type = "Input",
        Idx = idx,
        Value = info.Default or "",
        Changed = {},
        Instance = wrapper,
        Text = info.Text,
    }

    function input:DoChanged()
        for _, fn in ipairs(self.Changed) do
            Library:SafeCall(fn, self.Value)
        end
        Library:SafeCall(info.Callback, self.Value)
    end

    function input:OnChanged(fn)
        table.insert(self.Changed, fn)
        Library:SafeCall(fn, self.Value)
        return self
    end

    function input:SetValue(text, silent)
        text = tostring(text)
        if info.MaxLength and #text > info.MaxLength then
            text = text:sub(1, info.MaxLength)
        end
        if info.Numeric then
            text = text:gsub("[^%d%.%-]", "")
        end
        self.Value = text
        box.Text = text
        if not silent then self:DoChanged() end
    end

    function input:SetVisible(s) wrapper.Visible = s and true or false end

    if info.Finished then
        Library:Connect(box.FocusLost, function(enter)
            if enter then input:SetValue(box.Text) else box.Text = input.Value end
        end)
    else
        Library:Connect(box:GetPropertyChangedSignal("Text"), function()
            input:SetValue(box.Text)
        end)
    end

    Library:Connect(box.FocusLost, function()
        if info.EmptyReset and box.Text == "" then
            input:SetValue(info.Default or "")
        end
    end)

    -- a field you are typing into should look like it
    Library:Connect(box.Focused, function()
        Tween(holderStroke, { Color = Library.Scheme.Accent }, Library.Motion.Hover)
        Tween(holder, { BackgroundColor3 = Library.Scheme.Hover }, Library.Motion.Hover)
    end)
    Library:Connect(box.FocusLost, function()
        Tween(holderStroke, { Color = Library.Scheme.Outline }, Library.Motion.State)
        Tween(holder, { BackgroundColor3 = Library.Scheme.Raised }, Library.Motion.State)
    end)
    Library:Connect(holder.MouseEnter, function()
        if not box:IsFocused() then
            Tween(holderStroke, { Color = Library.Scheme.Dim }, Library.Motion.Hover)
        end
    end)
    Library:Connect(holder.MouseLeave, function()
        if not box:IsFocused() then
            Tween(holderStroke, { Color = Library.Scheme.Outline }, Library.Motion.Hover)
        end
    end)

    if info.Tooltip then Library:AddTooltip(info.Tooltip, holder) end

    Library.Options[idx] = input
    return input
end

----------------------------------------------------------- ESP live preview
--
-- A self-contained preview of an ESP style. It reads nothing but a plain
-- settings table, so it works just as well with an ESP you wrote yourself:
-- pass your own table as info.Settings and the preview mirrors it live.
-- Missing keys fall back to the defaults below, so a partial table is fine.
--
-- The target is a real 3D model in a ViewportFrame. The box is derived by
-- projecting that model's bounding box through the viewport camera every
-- frame, exactly the way the live ESP projects a character through the game
-- camera. So the box stays upright and axis-aligned while its width breathes
-- as the model turns - rather than the whole rectangle being skewed, which is
-- what a flat 2D rotation looks like and why it reads so badly.
--
-- Everything it draws is a named LAYER. Built-ins can be switched off or
-- replaced outright, and you can add your own, so a preview can be made to
-- match whatever your ESP actually renders instead of only this one style.

local ESP_PREVIEW_DEFAULTS = {
    Enabled         = true,
    Box             = true,
    BoxType         = "Corner",     -- "Corner" | "Full"
    BoxOutline      = true,
    BoxThickness    = 1,
    Name            = true,
    Distance        = true,
    TextSize        = 13,
    Health          = true,
    HealthText      = false,
    HealthSide      = "Left",       -- "Left" | "Right" | "Bottom"
    Tracer          = false,
    TracerOrigin    = "Bottom",     -- "Bottom" | "Center" | "Top"
    TracerThickness = 1,
    Chams           = false,
    ChamsFill       = 0.6,
    EnemyColor      = Color3.fromRGB(255, 86, 86),
    HealthHigh      = Color3.fromRGB(86, 214, 126),
    HealthLow       = Color3.fromRGB(255, 86, 86),
}

Library.ESPPreviewDefaults = ESP_PREVIEW_DEFAULTS

local RIG_SKIN  = Color3.fromRGB(226, 211, 176)
local RIG_SHIRT = Color3.fromRGB(78, 93, 112)
local RIG_PANTS = Color3.fromRGB(46, 54, 66)

-- A blocky R6 stand-in. Deliberately simple: a tight silhouette makes the
-- projected box tight, which is the whole point of the animation.
local function BuildPreviewRig()
    local model = Instance.new("Model")
    model.Name = "PreviewRig"

    local function Part(name, size, offset, colour, tilt)
        local part = Instance.new("Part")
        part.Name = name
        part.Size = size
        part.CFrame = CFrame.new(offset) * (tilt or CFrame.identity)
        part.Anchored = true
        part.CanCollide = false
        part.CanQuery = false
        part.CastShadow = false
        part.Material = Enum.Material.SmoothPlastic
        part.Color = colour
        part.TopSurface = Enum.SurfaceType.Smooth
        part.BottomSurface = Enum.SurfaceType.Smooth
        part.Parent = model
        return part
    end

    -- a slight A-pose, so the silhouette still reads when it turns side-on
    local torso = Part("Torso", Vector3.new(2, 2, 1), Vector3.new(0, 0, 0), RIG_SHIRT)
    Part("Head",     Vector3.new(1.35, 1.35, 1.35), Vector3.new(0, 1.7, 0),   RIG_SKIN)
    Part("LeftArm",  Vector3.new(1, 2, 1), Vector3.new(-1.55, -0.1, 0), RIG_SKIN,
         CFrame.Angles(0, 0, math.rad(10)))
    Part("RightArm", Vector3.new(1, 2, 1), Vector3.new(1.55, -0.1, 0),  RIG_SKIN,
         CFrame.Angles(0, 0, math.rad(-10)))
    Part("LeftLeg",  Vector3.new(1, 2, 1), Vector3.new(-0.55, -2, 0),   RIG_PANTS,
         CFrame.Angles(0, 0, math.rad(3)))
    Part("RightLeg", Vector3.new(1, 2, 1), Vector3.new(0.55, -2, 0),    RIG_PANTS,
         CFrame.Angles(0, 0, math.rad(-3)))

    model.PrimaryPart = torso
    return model
end

-- Strips a clone of the local character down to something safe to park in a
-- ViewportFrame. Returns nil if anything about it refuses to cooperate.
local function CloneLocalCharacter()
    local character = LocalPlayer and LocalPlayer.Character
    if not character then return nil end

    local ok, clone = pcall(function()
        local previous = character.Archivable
        character.Archivable = true
        local copy = character:Clone()
        character.Archivable = previous
        return copy
    end)
    if not ok or not clone then return nil end

    for _, descendant in ipairs(clone:GetDescendants()) do
        if descendant:IsA("Humanoid") or descendant:IsA("BaseScript")
            or descendant:IsA("Sound") or descendant:IsA("ParticleEmitter") then
            pcall(function() descendant:Destroy() end)
        elseif descendant:IsA("BasePart") then
            descendant.Anchored = true
            descendant.CanCollide = false
            descendant.CastShadow = false
        end
    end

    if not clone.PrimaryPart then
        clone.PrimaryPart = clone:FindFirstChild("HumanoidRootPart")
            or clone:FindFirstChild("Torso")
            or clone:FindFirstChildWhichIsA("BasePart")
    end
    if not clone.PrimaryPart then
        clone:Destroy()
        return nil
    end
    return clone
end

-- The mesh and texture behind the Tung Tung asset, used if the asset itself
-- will not load.
local TUNG_ASSET = 138151705692565
local function BuildTungFallback()
    local part = Instance.new("Part")
    part.Name = "TungTung"
    part.Size = Vector3.new(1.89, 4.75, 1.95)
    part.Anchored = true
    part.CanCollide = false
    local mesh = Instance.new("SpecialMesh")
    mesh.MeshType = Enum.MeshType.FileMesh
    mesh.MeshId = "rbxassetid://82464974337955"
    mesh.TextureId = "rbxassetid://105445253181063"
    mesh.Parent = part
    return part
end

Library.PreviewTargets = {
    ["Dummy"]     = "Dummy",
    ["Tung Tung"] = TUNG_ASSET,
    ["My avatar"] = "Character",
}

-- Strips a model down, normalises it to a known height and recentres it so
-- that spinning it rotates about its own middle rather than orbiting.
local function PrepareRig(model, targetHeight)
    for _, descendant in ipairs(model:GetDescendants()) do
        if descendant:IsA("Humanoid") or descendant:IsA("BaseScript")
            or descendant:IsA("Sound") or descendant:IsA("ParticleEmitter")
            or descendant:IsA("Beam") or descendant:IsA("Trail")
            or descendant:IsA("Fire") or descendant:IsA("Smoke") then
            pcall(function() descendant:Destroy() end)
        elseif descendant:IsA("BasePart") then
            descendant.Anchored = true
            descendant.CanCollide = false
            descendant.CanQuery = false
            descendant.CastShadow = false
        end
    end

    local okSize, _, extents = pcall(function()
        local c, s = model:GetBoundingBox()
        return c, s
    end)
    if okSize and extents and extents.Y > 0.01 then
        pcall(function() model:ScaleTo((targetHeight or 5.6) / extents.Y) end)
    end

    local okBounds, centre = pcall(function()
        local c = model:GetBoundingBox()
        return c
    end)
    if okBounds and centre then
        model.PrimaryPart = nil
        model.WorldPivot = CFrame.new(centre.Position)
        model:PivotTo(CFrame.new())
    end
    return model
end

-- Projects a world point through a ViewportFrame camera into viewport pixels.
-- ViewportFrame cameras have no WorldToViewportPoint, so it is done by hand.
local function ProjectPoint(camera, viewportSize, world)
    local rel = camera.CFrame:PointToObjectSpace(world)
    if rel.Z > -0.05 then return nil end

    local tanHalf = math.tan(math.rad(camera.FieldOfView * 0.5))
    local aspect  = viewportSize.X / math.max(viewportSize.Y, 1)
    local sx = (rel.X / (-rel.Z * tanHalf * aspect)) * 0.5 + 0.5
    local sy = (-rel.Y / (-rel.Z * tanHalf)) * 0.5 + 0.5
    return Vector2.new(sx * viewportSize.X, sy * viewportSize.Y)
end

function Elements:AddESPPreview(info)
    info = info or {}
    local H = info.Height or 212

    local preview = {
        Type          = "ESPPreview",
        Settings      = info.Settings,
        Health        = info.Health or 0.72,
        Animated      = info.Animated ~= false,
        Animation     = info.Animation or "Sweep",   -- "Sweep" | "Rotate" | "Static"
        AnimateHealth = info.AnimateHealth ~= false,
        TargetName    = info.DummyName or info.TargetName or "Dummy",
        Mode          = info.Mode or "Model",        -- "Model" | "Sprite"
        Layers        = {},
        LayerOrder    = {},
    }

    local function V(key)
        local settings = preview.Settings
        local value = settings and settings[key]
        if value == nil then return ESP_PREVIEW_DEFAULTS[key] end
        return value
    end

    local wrapper = New("Frame", {
        Parent = self.Container,
        BackgroundColor3 = Library.Scheme.Background,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, H),
        LayoutOrder = NextOrder(self),
        ClipsDescendants = true,
        ZIndex = 3,
    })
    Library:AddToRegistry(wrapper, { BackgroundColor3 = "Background" })
    Corner(wrapper, 3)
    Stroke(wrapper, "Outline")

    New("UIGradient", {
        Parent = wrapper,
        Rotation = 90,
        Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(138, 138, 138)),
    })

    Label({
        Parent = wrapper,
        Position = UDim2.fromOffset(7, 4),
        Size = UDim2.new(1, -14, 0, 12),
        Text = info.Caption or "Live preview",
        TextSize = Library.FontSize - 2,
        ColorKey = "Dim",
        ZIndex = 20,
    })

    local note = Label({
        Parent = wrapper,
        AnchorPoint = Vector2.new(0.5, 1),
        Position = UDim2.new(0.5, 0, 1, -5),
        Size = UDim2.new(1, -16, 0, 12),
        Text = "",
        TextSize = Library.FontSize - 2,
        TextXAlignment = Enum.TextXAlignment.Center,
        ColorKey = "Dim",
        ZIndex = 20,
    })

    preview.Instance = wrapper
    preview.Canvas = wrapper

    ------------------------------------------------------------ the target --
    local viewport = New("ViewportFrame", {
        Parent = wrapper,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        Ambient = Color3.fromRGB(118, 120, 130),
        LightColor = Color3.fromRGB(255, 252, 240),
        LightDirection = Vector3.new(-0.4, -1, -0.65),
        ZIndex = 5,
    })

    local rigCamera = New("Camera", {
        Parent = viewport,
        FieldOfView = 42,
        CFrame = CFrame.lookAt(Vector3.new(0, 0, 11.6), Vector3.new(0, 0, 0)),
    })
    viewport.CurrentCamera = rigCamera

    local rig, rigParts = nil, {}

    local function AdoptRig(model)
        if not model then return false end
        PrepareRig(model, info.RigHeight or 5.6)

        local old = rig
        rig = model
        rig.Parent = viewport
        preview.Rig = rig

        rigParts = {}
        for _, descendant in ipairs(rig:GetDescendants()) do
            if descendant:IsA("BasePart") then
                rigParts[descendant] = {
                    Color = descendant.Color,
                    Material = descendant.Material,
                    Texture = descendant:IsA("MeshPart") and descendant.TextureID or nil,
                }
            end
        end

        if old then pcall(function() old:Destroy() end) end
        return true
    end

    -- Accepts "Dummy", "Character", an asset id, a name from
    -- Library.PreviewTargets, or a Model you built yourself. Asset loads are
    -- asynchronous; the current rig stays on screen until the new one lands.
    function preview:SetRig(source)
        if typeof(source) == "Instance" then
            AdoptRig(source:Clone())
            return self
        end

        if typeof(source) == "string" and Library.PreviewTargets[source] ~= nil then
            source = Library.PreviewTargets[source]
        end

        if source == "Character" then
            AdoptRig(CloneLocalCharacter() or BuildPreviewRig())
            return self
        end

        local assetId = tonumber(source)
        if assetId then
            task.spawn(function()
                local loaded = Library:LoadModelAsset(
                    assetId,
                    assetId == TUNG_ASSET and BuildTungFallback or nil
                )
                if loaded then
                    AdoptRig(loaded)
                else
                    Library:Notify("Preview", ("Could not load asset %d."):format(assetId), 5)
                end
            end)
            return self
        end

        AdoptRig(BuildPreviewRig())
        return self
    end

    AdoptRig((info.UseLocalCharacter and CloneLocalCharacter()) or BuildPreviewRig())
    if info.Rig then preview:SetRig(info.Rig) end

    -- the flat sprite, kept for Mode = "Sprite"
    local sprite = New("ImageLabel", {
        Parent = wrapper,
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(120, 120),
        ScaleType = Enum.ScaleType.Fit,
        Image = "",
        Visible = false,
        ZIndex = 5,
    })

    function preview:SetImage(assetId)
        task.spawn(function()
            local uri = Library:ResolveImage(assetId)
            if sprite and sprite.Parent then sprite.Image = uri end
        end)
        return self
    end
    if info.Image then preview:SetImage(info.Image) end

    function preview:SetMode(mode)
        self.Mode = (mode == "Sprite") and "Sprite" or "Model"
        viewport.Visible = (self.Mode == "Model")
        sprite.Visible = (self.Mode == "Sprite")
        if self.Mode == "Sprite" and sprite.Image == "" then
            self:SetImage(info.Image or 7659924206)
        end
        return self
    end
    preview:SetMode(preview.Mode)

    --------------------------------------------------------------- layers --
    function preview:AddLayer(name, builder, options)
        options = options or {}
        if self.Layers[name] then self:RemoveLayer(name) end

        local holder = New("Frame", {
            Parent = wrapper,
            Name = "Layer_" .. tostring(name),
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            ZIndex = options.ZIndex or 10,
        })

        local ok, update = pcall(builder, holder, self)
        if not ok then
            warn(("[%s] ESP preview layer %q failed to build: %s")
                :format(Library.Name, tostring(name), tostring(update)))
            holder:Destroy()
            return nil
        end

        local layer = {
            Name = name,
            Holder = holder,
            Update = update,
            Enabled = options.Enabled ~= false,
            ZIndex = options.ZIndex or 10,
        }
        holder.Visible = layer.Enabled

        self.Layers[name] = layer
        table.insert(self.LayerOrder, name)
        return layer
    end

    function preview:RemoveLayer(name)
        local layer = self.Layers[name]
        if not layer then return false end
        pcall(function() layer.Holder:Destroy() end)
        self.Layers[name] = nil
        for i, entry in ipairs(self.LayerOrder) do
            if entry == name then table.remove(self.LayerOrder, i) break end
        end
        return true
    end

    function preview:SetLayerEnabled(name, state)
        local layer = self.Layers[name]
        if not layer then return false end
        layer.Enabled = state and true or false
        layer.Holder.Visible = layer.Enabled
        return true
    end

    function preview:GetLayer(name) return self.Layers[name] end

    --------------------------------------------------------- built-ins -----

    -- chams: recolours the rig itself, the way real chams do
    preview:AddLayer("Target", function(parent)
        return function(ctx)
            if preview.Mode == "Sprite" then
                sprite.Position = UDim2.fromOffset(ctx.X, ctx.Y)
                sprite.Size = UDim2.fromOffset(ctx.BoxH * 1.25, ctx.BoxH * 1.25)
                sprite.ImageColor3 = (ctx.Enabled and ctx.Get("Chams"))
                    and ctx.Color or Color3.new(1, 1, 1)
                return
            end

            local chams = ctx.Enabled and ctx.Get("Chams")
            for part, original in pairs(rigParts) do
                if not part.Parent then
                    rigParts[part] = nil
                elseif chams then
                    part.Color = ctx.Color
                    part.Material = Enum.Material.Neon
                    part.Transparency = math.clamp((ctx.Get("ChamsFill") or 0.6) * 0.35, 0, 0.6)
                    -- a texture would survive the recolour, so drop it
                    if original.Texture then part.TextureID = "" end
                else
                    part.Color = original.Color
                    part.Material = original.Material
                    part.Transparency = 0
                    if original.Texture then part.TextureID = original.Texture end
                end
            end
        end
    end, { ZIndex = 6 })

    preview:AddLayer("Tracer", function(parent)
        local line = New("Frame", {
            Parent = parent,
            BackgroundColor3 = Library.Scheme.Accent,
            BorderSizePixel = 0,
            AnchorPoint = Vector2.new(0, 0.5),
            Size = UDim2.fromOffset(0, 1),
            Visible = false,
            ZIndex = 7,
        })
        return function(ctx)
            line.Visible = ctx.Enabled and ctx.Get("Tracer")
            if not line.Visible then return end

            local mode = ctx.Get("TracerOrigin")
            local origin
            if mode == "Center" then
                origin = Vector2.new(ctx.Width * 0.5, ctx.Height * 0.5)
            elseif mode == "Top" then
                origin = Vector2.new(ctx.Width * 0.5, 0)
            else
                origin = Vector2.new(ctx.Width * 0.5, ctx.Height)
            end

            local delta = Vector2.new(ctx.X, ctx.BoxY + ctx.BoxH) - origin
            line.Position = UDim2.fromOffset(origin.X, origin.Y)
            line.Size = UDim2.fromOffset(delta.Magnitude, math.max(ctx.Get("TracerThickness") or 1, 1))
            line.Rotation = math.deg(math.atan2(delta.Y, delta.X))
            line.BackgroundColor3 = ctx.Color
        end
    end, { ZIndex = 7 })

    -- the box. Always upright: its width is what changes as the rig turns.
    preview:AddLayer("Box", function(parent)
        local holder = New("Frame", {
            Parent = parent,
            BackgroundTransparency = 1,
            ZIndex = 8,
        })

        local back = New("Frame", {
            Parent = holder, BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 8,
        })
        local backStroke = New("UIStroke", {
            Parent = back, Color = Color3.new(0, 0, 0), Thickness = 3,
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        })

        local front = New("Frame", {
            Parent = holder, BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 9,
        })
        local frontStroke = New("UIStroke", {
            Parent = front, Color = Library.Scheme.Accent, Thickness = 1,
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        })

        local bars, barStrokes = {}, {}
        for i = 1, 8 do
            bars[i] = New("Frame", {
                Parent = holder,
                BackgroundColor3 = Library.Scheme.Accent,
                BorderSizePixel = 0,
                Visible = false,
                ZIndex = 9,
            })
            barStrokes[i] = New("UIStroke", {
                Parent = bars[i], Color = Color3.new(0, 0, 0), Thickness = 1,
                ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
            })
        end

        return function(ctx)
            holder.Position = UDim2.fromOffset(ctx.BoxX, ctx.BoxY)
            holder.Size = UDim2.fromOffset(ctx.BoxW, ctx.BoxH)

            local show    = ctx.Enabled and ctx.Get("Box")
            local isFull  = ctx.Get("BoxType") == "Full"
            local outline = ctx.Get("BoxOutline")
            local thick   = ctx.Thickness

            back.Visible  = show and isFull and outline
            front.Visible = show and isFull
            backStroke.Thickness = thick + 2
            frontStroke.Thickness = thick
            frontStroke.Color = ctx.Color

            if show and not isFull then
                local bw, bh = ctx.BoxW, ctx.BoxH
                local lx = math.max(bw * 0.30, 4)
                local ly = math.max(bh * 0.18, 4)
                local spec = {
                    { 0, 0, lx, thick },                { 0, 0, thick, ly },
                    { bw - lx, 0, lx, thick },          { bw - thick, 0, thick, ly },
                    { 0, bh - thick, lx, thick },       { 0, bh - ly, thick, ly },
                    { bw - lx, bh - thick, lx, thick }, { bw - thick, bh - ly, thick, ly },
                }
                for i, s in ipairs(spec) do
                    bars[i].Visible = true
                    bars[i].Position = UDim2.fromOffset(s[1], s[2])
                    bars[i].Size = UDim2.fromOffset(s[3], s[4])
                    bars[i].BackgroundColor3 = ctx.Color
                    barStrokes[i].Enabled = outline and true or false
                end
            else
                for i = 1, 8 do bars[i].Visible = false end
            end
        end
    end, { ZIndex = 8 })

    preview:AddLayer("Health", function(parent)
        local bg = New("Frame", {
            Parent = parent,
            BackgroundColor3 = Color3.new(0, 0, 0),
            BorderSizePixel = 0,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Size = UDim2.fromOffset(4, 110),
            Visible = false,
            ZIndex = 9,
        })
        local bar = New("Frame", {
            Parent = bg,
            BackgroundColor3 = Library.Scheme.Good,
            BorderSizePixel = 0,
            AnchorPoint = Vector2.new(0.5, 1),
            Position = UDim2.fromScale(0.5, 1),
            Size = UDim2.new(0, 2, 0.72, 0),
            ZIndex = 10,
        })
        local text = Label({
            Parent = parent,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Size = UDim2.fromOffset(32, 12),
            Text = "100",
            TextSize = Library.FontSize - 2,
            TextXAlignment = Enum.TextXAlignment.Center,
            Visible = false,
            ZIndex = 10,
        })

        return function(ctx)
            local show = ctx.Enabled and ctx.Get("Health")
            bg.Visible = show
            text.Visible = show and ctx.Get("HealthText")
            if not show then return end

            local pct  = ctx.Health
            local side = ctx.Get("HealthSide")
            local col  = ctx.Get("HealthLow"):Lerp(ctx.Get("HealthHigh"), pct)
            local cy   = ctx.BoxY + ctx.BoxH / 2

            if side == "Bottom" then
                bg.Size = UDim2.fromOffset(ctx.BoxW + 2, 4)
                bg.Position = UDim2.fromOffset(ctx.X, ctx.BoxY + ctx.BoxH + 6)
                bar.AnchorPoint = Vector2.new(0, 0.5)
                bar.Position = UDim2.fromScale(0, 0.5)
                bar.Size = UDim2.new(pct, 0, 0, 2)
                text.Position = UDim2.fromOffset(ctx.X, ctx.BoxY + ctx.BoxH + 17)
            else
                local right = (side == "Right")
                local x = right and (ctx.BoxX + ctx.BoxW + 5) or (ctx.BoxX - 5)
                bg.Size = UDim2.fromOffset(4, ctx.BoxH + 2)
                bg.Position = UDim2.fromOffset(x, cy)
                bar.AnchorPoint = Vector2.new(0.5, 1)
                bar.Position = UDim2.fromScale(0.5, 1)
                bar.Size = UDim2.new(0, 2, pct, 0)
                text.Position = UDim2.fromOffset(
                    x + (right and 18 or -18),
                    cy + (ctx.BoxH / 2) * (1 - 2 * pct)
                )
            end

            bar.BackgroundColor3 = col
            text.Text = tostring(math.floor(pct * 100 + 0.5))
            text.TextColor3 = col
            text.TextSize = math.max(ctx.TextSize - 2, 6)
        end
    end, { ZIndex = 9 })

    preview:AddLayer("Text", function(parent)
        local nameLabel = Label({
            Parent = parent,
            AnchorPoint = Vector2.new(0.5, 1),
            Size = UDim2.fromOffset(190, 14),
            Text = preview.TargetName,
            TextXAlignment = Enum.TextXAlignment.Center,
            Visible = false,
            ZIndex = 10,
        })
        local distLabel = Label({
            Parent = parent,
            AnchorPoint = Vector2.new(0.5, 0),
            Size = UDim2.fromOffset(190, 14),
            Text = "42m",
            TextXAlignment = Enum.TextXAlignment.Center,
            Visible = false,
            ZIndex = 10,
        })

        return function(ctx)
            nameLabel.Visible = ctx.Enabled and ctx.Get("Name")
            nameLabel.Text = ctx.Preview.TargetName
            nameLabel.TextColor3 = ctx.Color
            nameLabel.TextSize = ctx.TextSize
            nameLabel.Position = UDim2.fromOffset(ctx.X, ctx.BoxY - 3)

            distLabel.Visible = ctx.Enabled and ctx.Get("Distance")
            distLabel.Text = ("%dm"):format(ctx.Distance)
            distLabel.TextColor3 = ctx.Color
            distLabel.TextSize = math.max(ctx.TextSize - 1, 6)
            distLabel.Position = UDim2.fromOffset(ctx.X, ctx.BoxY + ctx.BoxH + 3)
        end
    end, { ZIndex = 10 })

    --------------------------------------------------------------- refresh --
    local born = os.clock()

    function preview:Refresh()
        local scale = math.max(Library.Scale, 0.01)
        local size = Vector2.new(wrapper.AbsoluteSize.X / scale, H)
        if size.X <= 1 then return end

        local animated = self.Animated
        local mode = animated and self.Animation or "Static"
        local t = animated and (os.clock() - born) or 0

        -- move the rig in 3D; the projection below turns that into the box
        local yaw, offsetX, offsetZ
        if mode == "Sweep" then
            yaw     = t * 0.45
            offsetX = math.sin(t * 0.55) * 3.4
            offsetZ = math.sin(t * 0.5) * 3.2
        elseif mode == "Rotate" then
            yaw     = t * 1.15
            offsetX = 0
            offsetZ = 0
        else
            yaw, offsetX, offsetZ = 0.5, 0, 0
        end

        rig:PivotTo(CFrame.new(offsetX, 0, offsetZ) * CFrame.Angles(0, yaw, 0))

        -- project the rig's bounding box; min/max of the eight corners gives
        -- the upright screen rect, same as the live ESP does
        local okBounds, cf, bounds = pcall(function()
            local c, s = rig:GetBoundingBox()
            return c, s
        end)

        local minX, minY = math.huge, math.huge
        local maxX, maxY = -math.huge, -math.huge

        if okBounds and cf and bounds then
            local hx, hy, hz = bounds.X * 0.5, bounds.Y * 0.5, bounds.Z * 0.5
            for cx = -1, 1, 2 do
                for cy = -1, 1, 2 do
                    for cz = -1, 1, 2 do
                        local world = (cf * CFrame.new(hx * cx, hy * cy, hz * cz)).Position
                        local point = ProjectPoint(rigCamera, size, world)
                        if point then
                            minX = math.min(minX, point.X)
                            minY = math.min(minY, point.Y)
                            maxX = math.max(maxX, point.X)
                            maxY = math.max(maxY, point.Y)
                        end
                    end
                end
            end
        end

        if minX == math.huge then
            minX, minY, maxX, maxY = size.X * 0.4, H * 0.25, size.X * 0.6, H * 0.75
        end

        -- a little breathing room, the way real ESP boxes are padded
        local padX, padY = 3, 2
        local boxX = minX - padX
        local boxY = minY - padY
        local boxW = math.max((maxX - minX) + padX * 2, 6)
        local boxH = math.max((maxY - minY) + padY * 2, 6)

        local health = self.Health
        if animated and self.AnimateHealth then
            health = math.clamp(0.5 - 0.5 * math.cos(t * 0.75), 0.01, 1)
            self.DisplayHealth = health
        end

        local enabled = V("Enabled") ~= false
        note.Text = enabled and "" or "ESP disabled"

        local camDistance = (rigCamera.CFrame.Position - Vector3.new(offsetX, 0, offsetZ)).Magnitude

        local ctx = {
            Preview   = self,
            Settings  = self.Settings,
            Get       = V,
            Time      = t,
            Mode      = mode,
            Width     = size.X,
            Height    = H,
            X         = boxX + boxW / 2,
            Y         = boxY + boxH / 2,
            BoxX      = boxX,
            BoxY      = boxY,
            BoxW      = boxW,
            BoxH      = boxH,
            Rotation  = 0,                 -- the box never tilts; the rig turns
            Yaw       = yaw,               -- rig heading, radians
            Depth     = math.clamp((camDistance - 8.4) / 6.4, 0, 1),
            Distance  = math.floor(camDistance * 5.4),
            Health    = math.clamp(health, 0, 1),
            Color     = V("EnemyColor"),
            Enabled   = enabled,
            Thickness = math.max(V("BoxThickness") or 1, 1),
            Outline   = V("BoxOutline"),
            TextSize  = V("TextSize") or 13,
            Sprite    = boxH * 1.25,
        }
        self.Context = ctx

        for _, name in ipairs(self.LayerOrder) do
            local layer = self.Layers[name]
            if layer and layer.Enabled and layer.Update then
                local ok, err = pcall(layer.Update, ctx)
                if not ok then
                    warn(("[%s] ESP preview layer %q errored: %s")
                        :format(Library.Name, tostring(name), tostring(err)))
                    layer.Enabled = false
                    layer.Holder.Visible = false
                end
            end
        end
    end

    function preview:SetSettings(tbl)
        self.Settings = tbl
        self:Refresh()
        return self
    end

    function preview:SetAnimation(mode)
        self.Animation = mode or "Sweep"
        self.Animated = (self.Animation ~= "Static")
        born = os.clock()
        self:Refresh()
        return self
    end

    function preview:SetAnimated(state)
        self.Animated = state and true or false
        born = os.clock()
        self:Refresh()
        return self
    end

    function preview:SetAnimateHealth(state)
        self.AnimateHealth = state and true or false
        self:Refresh()
        return self
    end

    function preview:SetName(text)
        self.TargetName = text
        self:Refresh()
        return self
    end

    function preview:SetVisible(state) wrapper.Visible = state and true or false end

    local lastTick = 0
    Library:Connect(RunService.RenderStepped, function()
        if Library.Unloaded or not wrapper.Parent or not wrapper.Visible then return end
        if not preview.Animated and os.clock() - lastTick < 0.08 then return end
        lastTick = os.clock()
        pcall(preview.Refresh, preview)
    end)

    preview:Refresh()
    return preview
end

------------------------------------------------------------- Dependency box
function Elements:AddDependencyBox()
    local box = New("Frame", {
        Parent = self.Container,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Visible = false,
        LayoutOrder = NextOrder(self),
        ZIndex = 3,
    })
    List(box, 6)

    local obj = setmetatable({ Container = box, Dependencies = {} }, Elements)

    function obj:SetupDependencies(list, visibleOnly)
        self.Dependencies = list
        self.VisibleOnly = visibleOnly
        Library:UpdateDependencyBoxes()
        return self
    end

    function obj:Update()
        local ok = true
        for _, dep in ipairs(self.Dependencies or {}) do
            local element, expected = dep[1], dep[2]
            if not element then ok = false break end
            if element.Type == "Dropdown" then
                if element.Value ~= expected then ok = false break end
            elseif element.Value ~= expected then
                ok = false
                break
            end
        end
        box.Visible = ok
    end

    table.insert(Library.DependencyBoxes, obj)
    return obj
end

function Library:UpdateDependencyBoxes()
    for _, box in ipairs(Library.DependencyBoxes) do
        pcall(box.Update, box)
    end
end

--// Groupbox ///////////////////////////////////////////////////////////////

local function CreateGroupbox(parent, title, opts)
    opts = opts or {}

    local frame = New("Frame", {
        Parent = parent,
        Name = "Groupbox",
        BackgroundColor3 = Library.Scheme.Surface,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        ZIndex = 2,
    })
    Library:AddToRegistry(frame, { BackgroundColor3 = "Surface" })
    Corner(frame, Library.CornerRadius)
    Stroke(frame, "Outline")
    Elevate(frame, 1, true)
    List(frame, 0)

    local header = New("Frame", {
        Parent = frame,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 21),
        LayoutOrder = 0,
        ZIndex = 3,
    })

    local titleLabel = Label({
        Parent = header,
        Position = UDim2.fromOffset(8, 0),
        Size = UDim2.new(1, -30, 1, 0),
        Text = title or "Groupbox",
        ZIndex = 4,
    })

    local collapseBtn = New("TextButton", {
        Parent = header,
        BackgroundTransparency = 1,
        AutoButtonColor = false,
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -8, 0.5, 0),
        Size = UDim2.fromOffset(14, 14),
        TextSize = Library.FontSize + 1,
        Text = "-",
        TextColor3 = Library.Scheme.Dim,
        ZIndex = 4,
        Visible = opts.Collapsible ~= false,
    })
    RegisterText(collapseBtn)
    Library:AddToRegistry(collapseBtn, { TextColor3 = "Dim" })

    local headerLine = New("Frame", {
        Parent = header,
        BackgroundColor3 = Library.Scheme.Outline,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0, 1),
        Position = UDim2.new(0, 0, 1, 0),
        Size = UDim2.new(1, 0, 0, 1),
        ZIndex = 3,
    })
    Library:AddToRegistry(headerLine, { BackgroundColor3 = "Outline" })

    local container = NewPanel({
        Parent = frame,
        Name = "Container",
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        LayoutOrder = 1,
        ZIndex = 3,
    })
    List(container, 6)
    Pad(container, 8, 8, 8, 8)

    local canFadeBody = container:IsA("CanvasGroup")

    local groupbox = setmetatable({
        Container = container,
        Frame = frame,
        Title = titleLabel,
        Collapsed = false,
    }, Elements)

    function groupbox:SetTitle(t) titleLabel.Text = t end
    function groupbox:SetVisible(s) frame.Visible = s and true or false end
    function groupbox:Collapse(state)
        self.Collapsed = state
        collapseBtn.Text = state and "+" or "-"

        if not canFadeBody then
            container.Visible = not state
            return
        end

        if state then
            Tween(container, { GroupTransparency = 1 }, Library.Motion.Hover)
            task.delay(Library.Motion.Hover, function()
                if self.Collapsed then container.Visible = false end
            end)
        else
            container.Visible = true
            container.GroupTransparency = 1
            Tween(container, { GroupTransparency = 0 }, Library.Motion.State)
        end
    end
    function groupbox:Toggle() self:Collapse(not self.Collapsed) end

    Library:Connect(collapseBtn.MouseButton1Click, function() groupbox:Toggle() end)
    Library:Connect(collapseBtn.MouseEnter, function() collapseBtn.TextColor3 = Library.Scheme.Accent end)
    Library:Connect(collapseBtn.MouseLeave, function() collapseBtn.TextColor3 = Library.Scheme.Dim end)

    if opts.Default == false then groupbox:Collapse(true) end

    return groupbox
end

--// Tabbox /////////////////////////////////////////////////////////////////

local function CreateTabbox(parent)
    local frame = New("Frame", {
        Parent = parent,
        Name = "Tabbox",
        BackgroundColor3 = Library.Scheme.Surface,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        ZIndex = 2,
    })
    Library:AddToRegistry(frame, { BackgroundColor3 = "Surface" })
    Corner(frame, Library.CornerRadius)
    Stroke(frame, "Outline")
    Elevate(frame, 1, true)
    List(frame, 0)

    local bar = New("Frame", {
        Parent = frame,
        BackgroundColor3 = Library.Scheme.Background,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 21),
        LayoutOrder = 0,
        ZIndex = 3,
    })
    Library:AddToRegistry(bar, { BackgroundColor3 = "Background" })
    Corner(bar, Library.CornerRadius)
    local barFill = New("Frame", {
        Parent = bar,
        BackgroundColor3 = Library.Scheme.Background,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0, 1),
        Position = UDim2.new(0, 0, 1, 0),
        Size = UDim2.new(1, 0, 0, 6),
        ZIndex = 3,
    })
    Library:AddToRegistry(barFill, { BackgroundColor3 = "Background" })
    List(bar, 0, Enum.FillDirection.Horizontal)

    local line = New("Frame", {
        Parent = frame,
        BackgroundColor3 = Library.Scheme.Outline,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 1),
        LayoutOrder = 1,
        ZIndex = 4,
    })
    Library:AddToRegistry(line, { BackgroundColor3 = "Outline" })

    local tabbox = { Tabs = {}, Frame = frame }

    function tabbox:AddTab(name)
        local button = New("TextButton", {
            Parent = bar,
            BackgroundTransparency = 1,
            AutoButtonColor = false,
            Size = UDim2.new(0, 0, 1, 0),
            AutomaticSize = Enum.AutomaticSize.X,
            TextSize = Library.FontSize - 1,
            Text = name,
            TextColor3 = Library.Scheme.Dim,
            ZIndex = 4,
            LayoutOrder = #self.Tabs + 1,
        })
        RegisterText(button)
        Pad(button, 10, 10, 0, 0)

        local underline = New("Frame", {
            Parent = button,
            BackgroundColor3 = Library.Scheme.Accent,
            BorderSizePixel = 0,
            AnchorPoint = Vector2.new(0, 1),
            Position = UDim2.new(0, 0, 1, 0),
            Size = UDim2.new(1, 0, 0, 1),
            Visible = false,
            ZIndex = 5,
        })
        Library:AddToRegistry(underline, { BackgroundColor3 = "Accent" })

        local container = New("Frame", {
            Parent = frame,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            Visible = false,
            LayoutOrder = 2,
            ZIndex = 3,
        })
        List(container, 6)
        Pad(container, 8, 8, 8, 8)

        local tab = setmetatable({ Container = container, Button = button }, Elements)

        function tab:Select()
            for _, other in ipairs(tabbox.Tabs) do
                other.Container.Visible = false
                other.Button.TextColor3 = Library.Scheme.Dim
                other.Underline.Visible = false
            end
            container.Visible = true
            button.TextColor3 = Library.Scheme.Text
            underline.Visible = true
        end

        tab.Underline = underline
        table.insert(tabbox.Tabs, tab)

        Library:Connect(button.MouseButton1Click, function() tab:Select() end)

        if #tabbox.Tabs == 1 then tab:Select() end
        return tab
    end

    return tabbox
end

--// Tabs & Window //////////////////////////////////////////////////////////

function Library:CreateWindow(config)
    config = config or {}

    local title       = config.Title or "Obscura"
    local titleAccent = config.TitleAccent or config.Accent
    local footer      = config.Footer or config.SubTitle or config.Info
    local size        = config.Size or UDim2.fromOffset(600, 640)
    local resizable   = config.Resizable ~= false
    local autoShow    = config.AutoShow ~= false

    if config.ToggleKeybind then Library.ToggleKeybind = config.ToggleKeybind end
    if config.Font then Library:SetFont(config.Font) end
    if config.FontSize then Library:SetFontSize(config.FontSize) end
    if config.NotifySide then Library:SetNotifySide(config.NotifySide) end
    if config.Theme then Library:SetTheme(config.Theme) end

    local holder = NewPanel({
        Parent = ScreenGui,
        Name = "Window",
        BackgroundColor3 = Library.Scheme.Background,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = config.Position or UDim2.fromScale(0.5, 0.5),
        Size = size,
        ClipsDescendants = true,
        Visible = false,
        ZIndex = 1,
    })
    Library:AddToRegistry(holder, { BackgroundColor3 = "Background" })
    Corner(holder, Library.WindowRadius)

    local glow = New("UIStroke", {
        Parent = holder,
        Color = Library.Scheme.Accent,
        Thickness = 1,
        Transparency = 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    })
    Library:AddToRegistry(glow, { Color = "Accent" })

    -- No black drop shadow on the window: the reference build has none, and
    -- a dark halo is what was reading as a square block at the corners. Just
    -- a strong accent bloom, hung outside the window so nothing clips it.
    local shadowRoot = AttachAura(holder, {
        Radius = Library.WindowRadius,
        Layers = 5,
        Spread = 1.6,
        Glow = true,
        Intensity = 1,
        Fadeable = true,
    })
    shadowRoot.Name = "WindowGlow"

    ----------------------------------------------------------------- title bar
    local titleBar = New("Frame", {
        Parent = holder,
        Name = "TitleBar",
        BackgroundColor3 = Library.Scheme.Surface,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 26),
        ZIndex = 2,
    })
    Library:AddToRegistry(titleBar, { BackgroundColor3 = "Surface" })

    -- ClipsDescendants clips to the rectangle, not to the UICorner radius, so
    -- a solid title bar paints straight over the window's rounded top corners.
    -- Round the bar itself and square its bottom edge back off.
    Corner(titleBar, Library.WindowRadius)
    local titleFoot = New("Frame", {
        Parent = titleBar,
        BackgroundColor3 = Library.Scheme.Surface,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0, 1),
        Position = UDim2.new(0, 0, 1, 0),
        Size = UDim2.new(1, 0, 0, Library.WindowRadius),
        ZIndex = 1,
    })
    -- matched to the dark end of the bar's own gradient so there is no seam
    Library:AddToRegistry(titleFoot, {
        BackgroundColor3 = function()
            local c = Library.Scheme.Surface
            return Color3.new(c.R * 0.86, c.G * 0.86, c.B * 0.86)
        end,
    })

    Elevate(titleBar, 1.4)

    -- A hairline of accent across the very top of the window. Reads as a
    -- brand mark and ties the whole frame to the theme colour.
    local brandBar = New("Frame", {
        Parent = titleBar,
        BackgroundColor3 = Library.Scheme.Accent,
        BorderSizePixel = 0,
        -- held clear of the rounded corners; the gradient hides the inset
        Position = UDim2.fromOffset(Library.WindowRadius, 0),
        Size = UDim2.new(1, -Library.WindowRadius * 2, 0, 2),
        ZIndex = 60,
    })
    Library:AddToRegistry(brandBar, { BackgroundColor3 = "Accent" })
    New("UIGradient", {
        Parent = brandBar,
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0.00, 1),
            NumberSequenceKeypoint.new(0.18, 0.15),
            NumberSequenceKeypoint.new(0.50, 0),
            NumberSequenceKeypoint.new(0.82, 0.15),
            NumberSequenceKeypoint.new(1.00, 1),
        }),
    })

    -- Built fresh each time rather than baked once: the accent word and the
    -- footer carry hex colours inside the RichText, so a theme or accent
    -- change has to rewrite the string, not just recolour the label.
    local customTitle = nil
    local function ComposeTitle()
        if customTitle then return customTitle end
        local text = title
        if titleAccent then
            text = ("%s <font color=\"#%s\">%s</font>"):format(
                title, Library.Scheme.Accent:ToHex(), titleAccent
            )
        end
        if footer then
            text = text .. ("  <font color=\"#%s\">|  %s</font>"):format(
                Library.Scheme.SubText:ToHex(), footer
            )
        end
        return text
    end

    local titleLabel = Label({
        Parent = titleBar,
        Size = UDim2.new(1, -60, 1, 0),
        Position = UDim2.fromOffset(30, 0),
        Text = ComposeTitle(),
        RichText = true,
        TextXAlignment = Enum.TextXAlignment.Center,
        ZIndex = 3,
    })
    -- the registry re-evaluates function values on every repaint
    Library:AddToRegistry(titleLabel, { Text = ComposeTitle })

    local minimizeBtn = New("TextButton", {
        Parent = titleBar,
        BackgroundTransparency = 1,
        AutoButtonColor = false,
        Position = UDim2.fromOffset(6, 0),
        Size = UDim2.new(0, 20, 1, 0),
        TextSize = Library.FontSize + 2,
        Text = "-",
        TextColor3 = Library.Scheme.Dim,
        ZIndex = 3,
    })
    RegisterText(minimizeBtn)
    Library:AddToRegistry(minimizeBtn, { TextColor3 = "Dim" })

    local titleLine = New("Frame", {
        Parent = titleBar,
        BackgroundColor3 = Library.Scheme.Outline,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0, 1),
        Position = UDim2.new(0, 0, 1, 0),
        Size = UDim2.new(1, 0, 0, 1),
        ZIndex = 3,
    })
    Library:AddToRegistry(titleLine, { BackgroundColor3 = "Outline" })

    ------------------------------------------------------------------- tab bar
    local tabBar = New("ScrollingFrame", {
        Parent = holder,
        Name = "TabBar",
        BackgroundColor3 = Library.Scheme.Surface,
        BorderSizePixel = 0,
        Position = UDim2.fromOffset(0, 26),
        Size = UDim2.new(1, 0, 0, 24),
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.X,
        ScrollBarThickness = 0,
        ScrollingDirection = Enum.ScrollingDirection.X,
        ZIndex = 2,
    })
    Library:AddToRegistry(tabBar, { BackgroundColor3 = "Surface" })
    local tabBarList = List(tabBar, 0, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Center)

    -- Centred looks best until the tabs stop fitting, at which point centring
    -- clips the first and last one. A wide font or an eighth tab can tip it
    -- either way, so it is decided from the measured content width.
    local function ReflowTabs()
        local overflow = tabBarList.AbsoluteContentSize.X > tabBar.AbsoluteSize.X - 1
        tabBarList.HorizontalAlignment = overflow
            and Enum.HorizontalAlignment.Left
            or Enum.HorizontalAlignment.Center
    end
    Library:Connect(tabBarList:GetPropertyChangedSignal("AbsoluteContentSize"), ReflowTabs)
    Library:Connect(tabBar:GetPropertyChangedSignal("AbsoluteSize"), ReflowTabs)
    task.defer(ReflowTabs)

    local tabBarLine = New("Frame", {
        Parent = holder,
        BackgroundColor3 = Library.Scheme.Outline,
        BorderSizePixel = 0,
        Position = UDim2.fromOffset(0, 50),
        Size = UDim2.new(1, 0, 0, 1),
        ZIndex = 3,
    })
    Library:AddToRegistry(tabBarLine, { BackgroundColor3 = "Outline" })

    ------------------------------------------------------------------ content
    local content = New("Frame", {
        Parent = holder,
        Name = "Content",
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(0, 51),
        Size = UDim2.new(1, 0, 1, -51),
        ZIndex = 2,
    })

    ---------------------------------------------------------------- resize grip
    local grip
    if resizable then
        grip = New("TextButton", {
            Parent = holder,
            Name = "Grip",
            BackgroundTransparency = 1,
            AutoButtonColor = false,
            AnchorPoint = Vector2.new(1, 1),
            Position = UDim2.new(1, -4, 1, -4),
            Size = UDim2.fromOffset(14, 14),
            Text = "",
            ZIndex = 50,
        })
        for i = 1, 3 do
            local d = New("Frame", {
                Parent = grip,
                BackgroundColor3 = Library.Scheme.Dim,
                BorderSizePixel = 0,
                AnchorPoint = Vector2.new(1, 1),
                Position = UDim2.new(1, -(i - 1) * 4, 1, 0),
                Size = UDim2.fromOffset(2, 2 + (3 - i) * 4),
                ZIndex = 51,
            })
            Library:AddToRegistry(d, { BackgroundColor3 = "Dim" })
        end
    end

    ------------------------------------------------------------------- window
    local window = {
        Holder = holder,
        TitleBar = titleBar,
        TabBar = tabBar,
        Content = content,
        Tabs = {},
        ActiveTab = nil,
        Minimized = false,
    }

    Library.Window = window
    Library:MakeDraggable(holder, titleBar)

    if grip then
        Library:MakeResizable(holder, grip, Library.MinSize)
    end

    local savedSize = size
    function window:SetMinimized(state)
        self.Minimized = state
        if state then
            savedSize = holder.Size
            tabBar.Visible = false
            tabBarLine.Visible = false
            content.Visible = false
            if grip then grip.Visible = false end
            Tween(holder, { Size = UDim2.new(savedSize.X.Scale, savedSize.X.Offset, 0, 26) }, 0.18)
            minimizeBtn.Text = "+"
        else
            Tween(holder, { Size = savedSize }, 0.18)
            task.delay(0.18, function()
                tabBar.Visible = true
                tabBarLine.Visible = true
                content.Visible = true
                if grip then grip.Visible = true end
            end)
            minimizeBtn.Text = "-"
        end
    end

    Library:Connect(minimizeBtn.MouseButton1Click, function()
        window:SetMinimized(not window.Minimized)
    end)
    Library:Connect(minimizeBtn.MouseEnter, function() minimizeBtn.TextColor3 = Library.Scheme.Accent end)
    Library:Connect(minimizeBtn.MouseLeave, function() minimizeBtn.TextColor3 = Library.Scheme.Dim end)

    function window:SetTitle(newTitle)
        customTitle = newTitle
        titleLabel.Text = newTitle
    end

    -- Changes the accented word and keeps it following the accent colour.
    function window:SetTitleParts(base, accent, sub)
        customTitle = nil
        title = base or title
        titleAccent = accent ~= nil and accent or titleAccent
        footer = sub ~= nil and sub or footer
        titleLabel.Text = ComposeTitle()
    end

    ---------------------------------------------------------------- AddTab
    function window:AddTab(name, icon)
        local button = New("TextButton", {
            Parent = tabBar,
            BackgroundTransparency = 1,
            AutoButtonColor = false,
            -- full bar height, width from the label: the underline hangs off
            -- the bottom of this, so an auto height would float it
            Size = UDim2.new(0, 0, 1, 0),
            AutomaticSize = Enum.AutomaticSize.X,
            TextSize = Library.FontSize,
            Text = name,
            TextColor3 = Library.Scheme.Dim,
            ZIndex = 4,
            LayoutOrder = #self.Tabs + 1,
        })
        RegisterText(button)
        Pad(button, 11, 11, 0, 0)

        local underline = New("Frame", {
            Parent = button,
            BackgroundColor3 = Library.Scheme.Accent,
            BorderSizePixel = 0,
            AnchorPoint = Vector2.new(0.5, 1),
            Position = UDim2.new(0.5, 0, 1, 0),
            Size = UDim2.new(0, 0, 0, 2),
            ZIndex = 6,
        })
        Library:AddToRegistry(underline, { BackgroundColor3 = "Accent" })

        local page = New("Frame", {
            Parent = content,
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            Visible = false,
            ZIndex = 2,
        })

        -- MARGIN on the outside, GUTTER down the middle, and nothing else.
        -- There is deliberately no scrollbar: a vertical track can only sit
        -- on one side of a column, so it reads as a border that the opposite
        -- side does not have. A fade at the bottom says "more below" instead,
        -- and costs no horizontal space at all.
        local MARGIN, GUTTER = 8, 10

        local function Column(order, anchorRight)
            local xPos = anchorRight
                and UDim2.new(0.5, GUTTER / 2, 0, MARGIN)
                or UDim2.new(0, MARGIN, 0, MARGIN)
            local width = UDim2.new(0.5, -(MARGIN + GUTTER / 2), 1, -MARGIN * 2)

            local col = New("ScrollingFrame", {
                Parent = page,
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                Size = width,
                Position = xPos,
                CanvasSize = UDim2.new(),
                AutomaticCanvasSize = Enum.AutomaticSize.Y,
                ScrollBarThickness = 0,
                ScrollingDirection = Enum.ScrollingDirection.Y,
                ElasticBehavior = Enum.ElasticBehavior.Never,
                ZIndex = 2,
            })
            List(col, GUTTER)
            Pad(col, 0, 0, 0, MARGIN + 6)

            local fade = New("Frame", {
                Parent = page,
                BackgroundColor3 = Library.Scheme.Background,
                BorderSizePixel = 0,
                AnchorPoint = Vector2.new(0, 1),
                Position = UDim2.new(xPos.X.Scale, xPos.X.Offset, 1, -MARGIN),
                Size = UDim2.new(width.X.Scale, width.X.Offset, 0, 24),
                Visible = false,
                ZIndex = 6,
            })
            Library:AddToRegistry(fade, { BackgroundColor3 = "Background" })
            New("UIGradient", {
                Parent = fade,
                Rotation = 90,
                Transparency = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 1),
                    NumberSequenceKeypoint.new(1, 0.1),
                }),
            })

            local function UpdateFade()
                local canvas = col.AbsoluteCanvasSize.Y
                local window = col.AbsoluteWindowSize.Y
                local scrollable = canvas > window + 2
                local atBottom = col.CanvasPosition.Y >= canvas - window - 2
                fade.Visible = scrollable and not atBottom
            end

            Library:Connect(col:GetPropertyChangedSignal("CanvasPosition"), UpdateFade)
            Library:Connect(col:GetPropertyChangedSignal("AbsoluteCanvasSize"), UpdateFade)
            Library:Connect(col:GetPropertyChangedSignal("AbsoluteWindowSize"), UpdateFade)
            task.defer(UpdateFade)

            return col
        end

        local left  = Column(1, false)
        local right = Column(2, true)

        local tab = {
            Name = name,
            Button = button,
            Page = page,
            Left = left,
            Right = right,
            Underline = underline,
        }

        -- One place decides what the underline looks like. Hover, leave and
        -- select were each tweening Size independently, so an interrupted
        -- tween could strand a half-width bar under an inactive tab.
        local function PaintUnderline(target, mode)
            local bar = target.Underline
            if mode == "active" then
                bar.BackgroundTransparency = 0
                Tween(bar, { Size = UDim2.new(1, 6, 0, 2) }, Library.Motion.State)
            elseif mode == "hover" then
                bar.BackgroundTransparency = 0.55
                Tween(bar, { Size = UDim2.new(1, 6, 0, 2) }, Library.Motion.Hover)
            else
                bar.BackgroundTransparency = 0.55
                Tween(bar, { Size = UDim2.new(0, 0, 0, 2) }, Library.Motion.Hover)
            end
        end
        tab.PaintUnderline = PaintUnderline

        function tab:Select()
            for _, other in ipairs(window.Tabs) do
                other.Page.Visible = false
                other.Button.TextColor3 = Library.Scheme.Dim
                PaintUnderline(other, "idle")
            end
            page.Visible = true
            button.TextColor3 = Library.Scheme.Text
            PaintUnderline(tab, "active")
            window.ActiveTab = tab
        end

        function tab:AddLeftGroupbox(gname, opts)  return CreateGroupbox(left, gname, opts)  end
        function tab:AddRightGroupbox(gname, opts) return CreateGroupbox(right, gname, opts) end
        function tab:AddLeftTabbox()  return CreateTabbox(left)  end
        function tab:AddRightTabbox() return CreateTabbox(right) end

        Library:Connect(button.MouseButton1Click, function() tab:Select() end)
        -- hovering an inactive tab previews its underline at half strength
        Library:Connect(button.MouseEnter, function()
            if window.ActiveTab == tab then return end
            Tween(button, { TextColor3 = Library.Scheme.SubText }, Library.Motion.Hover)
            PaintUnderline(tab, "hover")
        end)
        Library:Connect(button.MouseLeave, function()
            if window.ActiveTab == tab then return end
            Tween(button, { TextColor3 = Library.Scheme.Dim }, Library.Motion.Hover)
            PaintUnderline(tab, "idle")
        end)

        table.insert(window.Tabs, tab)
        table.insert(Library.Tabs, tab)
        if #window.Tabs == 1 then tab:Select() end
        return tab
    end

    ----------------------------------------------------------------- visibility
    local canFade = holder:IsA("CanvasGroup")
    local restPosition = holder.Position
    local SLIDE = UDim2.fromOffset(0, 10)
    local animating = false

    function Library:Toggle(state)
        if state == nil then state = not Library.Toggled end
        Library.Toggled = state

        animating = true
        task.delay(0.2, function() animating = false end)

        -- GroupTransparency does not reach a CanvasGroup's UIStroke, which is
        -- why the outline used to hang around after the window had gone.
        local OPEN, SHUT = 0.14, 0.10

        if state then
            holder.Position = restPosition + SLIDE
            holder.Visible = true
            if canFade then holder.GroupTransparency = 1 end
            glow.Transparency = 1
            if shadowRoot:IsA("CanvasGroup") then shadowRoot.GroupTransparency = 1 end

            Tween(holder, { Position = restPosition }, OPEN, Enum.EasingStyle.Quart)
            if canFade then Tween(holder, { GroupTransparency = 0 }, OPEN) end
            Tween(glow, { Transparency = 0 }, OPEN)
            if shadowRoot:IsA("CanvasGroup") then
                Tween(shadowRoot, { GroupTransparency = 0 }, OPEN)
            end
        else
            restPosition = holder.Position
            ClosePopups(nil)

            Tween(holder, { Position = restPosition + SLIDE }, SHUT, Enum.EasingStyle.Quart)
            if canFade then Tween(holder, { GroupTransparency = 1 }, SHUT) end
            Tween(glow, { Transparency = 1 }, SHUT * 0.8)
            if shadowRoot:IsA("CanvasGroup") then
                Tween(shadowRoot, { GroupTransparency = 1 }, SHUT * 0.8)
            end

            task.delay(SHUT + 0.02, function()
                if not Library.Toggled then
                    holder.Visible = false
                    holder.Position = restPosition
                end
            end)
        end
    end

    -- dragging moves the window, so the animation has to start from wherever
    -- it was left rather than from where it was created
    Library:Connect(holder:GetPropertyChangedSignal("Position"), function()
        if animating then return end
        if Library.Toggled and holder.Visible then restPosition = holder.Position end
    end)

    Library:Connect(UserInputService.InputBegan, function(input, processed)
        if processed then return end
        if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
        if input.KeyCode == Library.ToggleKeybind and Library.UIVisible then
            Library:Toggle()
        end
    end)

    if autoShow then
        Library.Toggled = true
        holder.Visible = true
    else
        Library.Toggled = false
    end

    return window
end

--// Player ESP /////////////////////////////////////////////////////////////
--
-- Drawing-API based. Everything is driven off ESP.Settings, so you can bind
-- it to your own UI, or call Library:CreatePlayerESPTab(Window) for the
-- ready-made preset tab.

local ESP = {
    Running   = false,
    Supported = (typeof(Drawing) == "table" or typeof(Drawing) == "userdata"),
    Objects   = {},
    Highlights = {},
}

ESP.Settings = {
    Enabled      = false,
    TeamCheck    = false,
    VisibleCheck = false,
    MaxDistance  = 1000,
    -- Drawing renders above every ScreenGui, so ESP would otherwise scribble
    -- over the menu itself.
    HideWhenMenuOpen = true,

    Box          = true,
    BoxType      = "Corner",      -- "Corner" | "Full"
    BoxOutline   = true,
    BoxThickness = 1,

    Name         = true,
    Distance     = true,
    Health       = true,
    HealthText   = false,
    HealthSide   = "Left",        -- "Left" | "Right" | "Bottom"
    TextSize     = 13,
    TextOutline  = true,

    Tracer       = false,
    TracerOrigin = "Bottom",      -- "Bottom" | "Center" | "Top"
    TracerThickness = 1,

    Chams        = false,
    ChamsFill    = 0.6,

    EnemyColor   = Color3.fromRGB(255, 86, 86),
    AllyColor    = Color3.fromRGB(86, 170, 255),
    OccludedColor = Color3.fromRGB(150, 150, 150),
    HealthHigh   = Color3.fromRGB(86, 214, 126),
    HealthLow    = Color3.fromRGB(255, 86, 86),
}

local S = ESP.Settings

local function NewDrawing(class, props)
    if not ESP.Supported then return nil end
    local ok, obj = pcall(function() return Drawing.new(class) end)
    if not ok or not obj then return nil end
    for k, v in pairs(props or {}) do
        pcall(function() obj[k] = v end)
    end
    obj.Visible = false
    return obj
end

local function BuildObject()
    local o = {}

    o.BoxFull = NewDrawing("Square", { Thickness = 1, Filled = false, Transparency = 1 })
    o.BoxFullOutline = NewDrawing("Square", { Thickness = 3, Filled = false, Transparency = 1, Color = Color3.new(0, 0, 0) })

    o.Corners = {}
    o.CornerOutlines = {}
    for i = 1, 8 do
        o.Corners[i] = NewDrawing("Line", { Thickness = 1, Transparency = 1 })
        o.CornerOutlines[i] = NewDrawing("Line", { Thickness = 3, Transparency = 1, Color = Color3.new(0, 0, 0) })
    end

    o.Name = NewDrawing("Text", { Size = 13, Center = true, Outline = true, Transparency = 1 })
    o.Distance = NewDrawing("Text", { Size = 12, Center = true, Outline = true, Transparency = 1 })
    o.HealthText = NewDrawing("Text", { Size = 12, Center = false, Outline = true, Transparency = 1 })

    o.HealthBg = NewDrawing("Square", { Thickness = 1, Filled = true, Transparency = 1, Color = Color3.new(0, 0, 0) })
    o.HealthBar = NewDrawing("Square", { Thickness = 1, Filled = true, Transparency = 1 })

    o.Tracer = NewDrawing("Line", { Thickness = 1, Transparency = 1 })
    o.TracerOutline = NewDrawing("Line", { Thickness = 3, Transparency = 1, Color = Color3.new(0, 0, 0) })

    return o
end

local function ForEachDrawing(o, fn)
    for _, v in pairs(o) do
        if type(v) == "table" then
            for _, line in ipairs(v) do if line then fn(line) end end
        elseif v then
            fn(v)
        end
    end
end

local function HideObject(o)
    ForEachDrawing(o, function(d) d.Visible = false end)
end

local function DestroyObject(o)
    ForEachDrawing(o, function(d) pcall(function() d:Remove() end) end)
end

local function GetObject(player)
    local o = ESP.Objects[player]
    if not o then
        o = BuildObject()
        ESP.Objects[player] = o
    end
    return o
end

local function ClearPlayer(player)
    local o = ESP.Objects[player]
    if o then
        DestroyObject(o)
        ESP.Objects[player] = nil
    end
    local hl = ESP.Highlights[player]
    if hl then
        pcall(function() hl:Destroy() end)
        ESP.Highlights[player] = nil
    end
end

local function GetHighlight(player, character)
    local hl = ESP.Highlights[player]
    if hl and hl.Parent ~= character then
        pcall(function() hl:Destroy() end)
        hl = nil
    end
    if not hl then
        hl = New("Highlight", {
            Parent = character,
            FillTransparency = S.ChamsFill,
            OutlineTransparency = 0,
            DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
        })
        ESP.Highlights[player] = hl
    end
    return hl
end

-- Projects the character's bounding box into a screen rect.
local function ScreenRect(camera, character)
    local ok, cf, size = pcall(function()
        local c, s = character:GetBoundingBox()
        return c, s
    end)
    if not ok or not cf then return nil end

    local minX, minY = math.huge, math.huge
    local maxX, maxY = -math.huge, -math.huge
    local anyVisible = false

    local hx, hy, hz = size.X * 0.5, size.Y * 0.5, size.Z * 0.5
    for x = -1, 1, 2 do
        for y = -1, 1, 2 do
            for z = -1, 1, 2 do
                local world = (cf * CFrame.new(hx * x, hy * y, hz * z)).Position
                local point, onScreen = camera:WorldToViewportPoint(world)
                if point.Z > 0 then
                    minX = math.min(minX, point.X)
                    minY = math.min(minY, point.Y)
                    maxX = math.max(maxX, point.X)
                    maxY = math.max(maxY, point.Y)
                    anyVisible = anyVisible or onScreen
                end
            end
        end
    end

    if not anyVisible or minX == math.huge then return nil end
    return minX, minY, maxX - minX, maxY - minY
end

local function IsOccluded(camera, character, root)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    local filter = { character }
    if LocalPlayer and LocalPlayer.Character then
        table.insert(filter, LocalPlayer.Character)
    end
    params.FilterDescendantsInstances = filter

    local origin = camera.CFrame.Position
    local delta = root.Position - origin
    local hit = workspace:Raycast(origin, delta, params)
    return hit ~= nil
end

local function UpdatePlayer(camera, player)
    local o = GetObject(player)
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local root = character and character:FindFirstChild("HumanoidRootPart")

    if not (character and humanoid and root) or humanoid.Health <= 0 then
        HideObject(o)
        local hl = ESP.Highlights[player]
        if hl then hl.Enabled = false end
        return
    end

    if S.TeamCheck and LocalPlayer and player.Team == LocalPlayer.Team then
        HideObject(o)
        local hl = ESP.Highlights[player]
        if hl then hl.Enabled = false end
        return
    end

    local distance = (root.Position - camera.CFrame.Position).Magnitude
    if distance > S.MaxDistance then
        HideObject(o)
        local hl = ESP.Highlights[player]
        if hl then hl.Enabled = false end
        return
    end

    local x, y, w, h = ScreenRect(camera, character)
    if not x then
        HideObject(o)
        local hl = ESP.Highlights[player]
        if hl then hl.Enabled = false end
        return
    end

    local friendly = LocalPlayer and player.Team == LocalPlayer.Team and player.Team ~= nil
    local color = friendly and S.AllyColor or S.EnemyColor
    if S.VisibleCheck and IsOccluded(camera, character, root) then
        color = S.OccludedColor
    end

    HideObject(o)

    ------------------------------------------------------------------- box
    if S.Box then
        if S.BoxType == "Full" then
            if o.BoxFullOutline and S.BoxOutline then
                o.BoxFullOutline.Position = Vector2.new(x, y)
                o.BoxFullOutline.Size = Vector2.new(w, h)
                o.BoxFullOutline.Thickness = S.BoxThickness + 2
                o.BoxFullOutline.Visible = true
            end
            if o.BoxFull then
                o.BoxFull.Position = Vector2.new(x, y)
                o.BoxFull.Size = Vector2.new(w, h)
                o.BoxFull.Color = color
                o.BoxFull.Thickness = S.BoxThickness
                o.BoxFull.Visible = true
            end
        else
            local lenX = math.max(w * 0.28, 3)
            local lenY = math.max(h * 0.16, 3)
            local pts = {
                { Vector2.new(x, y),                 Vector2.new(x + lenX, y) },
                { Vector2.new(x, y),                 Vector2.new(x, y + lenY) },
                { Vector2.new(x + w, y),             Vector2.new(x + w - lenX, y) },
                { Vector2.new(x + w, y),             Vector2.new(x + w, y + lenY) },
                { Vector2.new(x, y + h),             Vector2.new(x + lenX, y + h) },
                { Vector2.new(x, y + h),             Vector2.new(x, y + h - lenY) },
                { Vector2.new(x + w, y + h),         Vector2.new(x + w - lenX, y + h) },
                { Vector2.new(x + w, y + h),         Vector2.new(x + w, y + h - lenY) },
            }
            for i, pair in ipairs(pts) do
                local outline = o.CornerOutlines[i]
                if outline and S.BoxOutline then
                    outline.From, outline.To = pair[1], pair[2]
                    outline.Thickness = S.BoxThickness + 2
                    outline.Visible = true
                end
                local line = o.Corners[i]
                if line then
                    line.From, line.To = pair[1], pair[2]
                    line.Color = color
                    line.Thickness = S.BoxThickness
                    line.Visible = true
                end
            end
        end
    end

    ---------------------------------------------------------------- health
    if S.Health then
        local pct  = math.clamp(humanoid.Health / math.max(humanoid.MaxHealth, 1), 0, 1)
        local col  = S.HealthLow:Lerp(S.HealthHigh, pct)
        local side = S.HealthSide or "Left"

        if side == "Bottom" then
            local barY = y + h + 4
            if o.HealthBg then
                o.HealthBg.Position = Vector2.new(x - 1, barY - 1)
                o.HealthBg.Size = Vector2.new(w + 2, 4)
                o.HealthBg.Visible = true
            end
            if o.HealthBar then
                o.HealthBar.Position = Vector2.new(x, barY)
                o.HealthBar.Size = Vector2.new(w * pct, 2)
                o.HealthBar.Color = col
                o.HealthBar.Visible = true
            end
            if o.HealthText and S.HealthText then
                o.HealthText.Text = tostring(math.floor(humanoid.Health))
                o.HealthText.Size = S.TextSize - 2
                o.HealthText.Outline = S.TextOutline
                o.HealthText.Color = col
                o.HealthText.Position = Vector2.new(x + w + 6, barY - 6)
                o.HealthText.Visible = true
            end
        else
            local barX = (side == "Right") and (x + w + 4) or (x - 6)
            if o.HealthBg then
                o.HealthBg.Position = Vector2.new(barX - 1, y - 1)
                o.HealthBg.Size = Vector2.new(4, h + 2)
                o.HealthBg.Visible = true
            end
            if o.HealthBar then
                o.HealthBar.Position = Vector2.new(barX, y + h * (1 - pct))
                o.HealthBar.Size = Vector2.new(2, h * pct)
                o.HealthBar.Color = col
                o.HealthBar.Visible = true
            end
            if o.HealthText and S.HealthText then
                o.HealthText.Text = tostring(math.floor(humanoid.Health))
                o.HealthText.Size = S.TextSize - 2
                o.HealthText.Outline = S.TextOutline
                o.HealthText.Color = col
                o.HealthText.Position = Vector2.new(
                    barX + ((side == "Right") and 8 or -16),
                    y + h * (1 - pct) - 6
                )
                o.HealthText.Visible = true
            end
        end
    end

    ------------------------------------------------------------------ text
    if S.Name and o.Name then
        o.Name.Text = player.DisplayName ~= player.Name
            and ("%s (%s)"):format(player.DisplayName, player.Name)
            or player.Name
        o.Name.Size = S.TextSize
        o.Name.Outline = S.TextOutline
        o.Name.Color = color
        o.Name.Position = Vector2.new(x + w * 0.5, y - S.TextSize - 2)
        o.Name.Visible = true
    end

    if S.Distance and o.Distance then
        o.Distance.Text = ("%dm"):format(math.floor(distance))
        o.Distance.Size = S.TextSize - 1
        o.Distance.Outline = S.TextOutline
        o.Distance.Color = color
        o.Distance.Position = Vector2.new(x + w * 0.5, y + h + 2)
        o.Distance.Visible = true
    end

    ---------------------------------------------------------------- tracer
    if S.Tracer then
        local viewport = camera.ViewportSize
        local origin
        if S.TracerOrigin == "Center" then
            origin = Vector2.new(viewport.X * 0.5, viewport.Y * 0.5)
        elseif S.TracerOrigin == "Top" then
            origin = Vector2.new(viewport.X * 0.5, 0)
        else
            origin = Vector2.new(viewport.X * 0.5, viewport.Y)
        end
        local target = Vector2.new(x + w * 0.5, y + h)

        if o.TracerOutline and S.BoxOutline then
            o.TracerOutline.From, o.TracerOutline.To = origin, target
            o.TracerOutline.Thickness = S.TracerThickness + 2
            o.TracerOutline.Visible = true
        end
        if o.Tracer then
            o.Tracer.From, o.Tracer.To = origin, target
            o.Tracer.Color = color
            o.Tracer.Thickness = S.TracerThickness
            o.Tracer.Visible = true
        end
    end

    ----------------------------------------------------------------- chams
    if S.Chams then
        local hl = GetHighlight(player, character)
        hl.Enabled = true
        hl.FillColor = color
        hl.OutlineColor = color
        hl.FillTransparency = S.ChamsFill
    else
        local hl = ESP.Highlights[player]
        if hl then hl.Enabled = false end
    end
end

function ESP:Start()
    if self.Running then return end
    if not self.Supported then
        warn(("[%s] Drawing API unavailable - ESP disabled."):format(Library.Name))
        return
    end
    self.Running = true

    Library:Connect(Players.PlayerRemoving, ClearPlayer)

    Library:Connect(RunService.RenderStepped, function()
        if Library.Unloaded then return end
        local camera = workspace.CurrentCamera
        if not camera then return end

        if not S.Enabled or (S.HideWhenMenuOpen and Library.Toggled) then
            for _, o in pairs(ESP.Objects) do HideObject(o) end
            if not S.Enabled then
                for _, hl in pairs(ESP.Highlights) do hl.Enabled = false end
            end
            return
        end

        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LocalPlayer then
                local ok = pcall(UpdatePlayer, camera, player)
                if not ok then
                    local o = ESP.Objects[player]
                    if o then HideObject(o) end
                end
            end
        end
    end)

    Library:OnUnload(function()
        for player in pairs(ESP.Objects) do ClearPlayer(player) end
    end)
end

function ESP:Set(key, value)
    S[key] = value
end

Library.ESP = ESP

-- Builds the whole ESP tab and wires it to the module. Returns tab, ESP.
function Library:CreatePlayerESPTab(window, tabName)
    local tab = window:AddTab(tabName or "Players")
    ESP:Start()

    local previewBox = tab:AddLeftGroupbox("Preview")
    local preview = previewBox:AddESPPreview({
        Animation = "Rotate",
        DummyName = "Dummy",
        Caption   = "Live preview",
        Settings  = S,
    })
    ESP.Preview = preview

    local targetNames = {}
    for name in pairs(Library.PreviewTargets) do table.insert(targetNames, name) end
    table.sort(targetNames)
    table.insert(targetNames, "Sprite")

    previewBox:AddDropdown("ESPPreviewTarget", {
        Text = "Preview target",
        Values = targetNames,
        Default = "Dummy",
        Tooltip = "What the preview draws its box around.",
        Callback = function(value)
            if value == "Sprite" then
                preview:SetMode("Sprite")
            else
                preview:SetMode("Model")
                preview:SetRig(value)
            end
        end,
    })

    previewBox:AddDropdown("ESPPreviewAnimation", {
        Text = "Preview animation",
        Values = { "Sweep", "Rotate", "Static" },
        Default = "Rotate",
        Tooltip = "Sweep moves the target across the frame; Rotate pins it in place and spins the box around it.",
        Callback = function(v) preview:SetAnimation(v) end,
    })
    previewBox:AddToggle("ESPPreviewAnimateHealth", {
        Text = "Animate health",
        Default = true,
        Tooltip = "Drains and refills the bar so the number and the colour lerp are visible.",
        Callback = function(v) preview:SetAnimateHealth(v) end,
    })
    previewBox:AddSlider("ESPPreviewHealth", {
        Text = "Preview health",
        Default = 72, Min = 0, Max = 100, Suffix = "%",
        Tooltip = "Used when Animate health is off.",
        Callback = function(v) preview.Health = v / 100 end,
    })
    previewBox:AddDropdown("ESPHealthSide", {
        Text = "Health bar side",
        Values = { "Left", "Right", "Bottom" },
        Default = S.HealthSide or "Left",
        Callback = function(v) S.HealthSide = v end,
    })

    local main = tab:AddLeftGroupbox("Player ESP")

    main:AddToggle("ESPEnabled", {
        Text = "Enabled",
        Default = S.Enabled,
        Tooltip = "Master switch for every ESP element.",
        Callback = function(v) S.Enabled = v end,
    }):AddKeyPicker("ESPEnabledKey", { Text = "Player ESP", Mode = "Toggle" })

    main:AddToggle("ESPTeamCheck", {
        Text = "Team check",
        Default = S.TeamCheck,
        Tooltip = "Skip players on your own team entirely.",
        Callback = function(v) S.TeamCheck = v end,
    })

    main:AddToggle("ESPHideWhenMenuOpen", {
        Text = "Hide while menu is open",
        Default = S.HideWhenMenuOpen,
        Tooltip = "Drawings always render above the UI, so this keeps the menu readable.",
        Callback = function(v) S.HideWhenMenuOpen = v end,
    })

    main:AddToggle("ESPVisibleCheck", {
        Text = "Visibility check",
        Default = S.VisibleCheck,
        Tooltip = "Recolour players that are behind geometry. Costs one raycast per player per frame.",
        Callback = function(v) S.VisibleCheck = v end,
    })

    main:AddSlider("ESPMaxDistance", {
        Text = "Max distance",
        Default = S.MaxDistance, Min = 50, Max = 5000, Suffix = "m",
        Callback = function(v) S.MaxDistance = v end,
    })

    main:AddDivider()

    main:AddLabel("Enemy colour"):AddColorPicker("ESPEnemyColor", {
        Default = S.EnemyColor, Title = "Enemy",
        Callback = function(c) S.EnemyColor = c end,
    })
    main:AddLabel("Ally colour"):AddColorPicker("ESPAllyColor", {
        Default = S.AllyColor, Title = "Ally",
        Callback = function(c) S.AllyColor = c end,
    })
    main:AddLabel("Occluded colour"):AddColorPicker("ESPOccludedColor", {
        Default = S.OccludedColor, Title = "Occluded",
        Callback = function(c) S.OccludedColor = c end,
    })

    local boxes = tab:AddLeftGroupbox("Boxes")

    boxes:AddToggle("ESPBox", {
        Text = "Boxes", Default = S.Box,
        Callback = function(v) S.Box = v end,
    })
    boxes:AddDropdown("ESPBoxType", {
        Text = "Box style",
        Values = { "Corner", "Full" },
        Default = S.BoxType,
        Callback = function(v) S.BoxType = v end,
    })
    boxes:AddToggle("ESPBoxOutline", {
        Text = "Outlines", Default = S.BoxOutline,
        Tooltip = "Black backing stroke so boxes stay readable on bright maps.",
        Callback = function(v) S.BoxOutline = v end,
    })
    boxes:AddSlider("ESPBoxThickness", {
        Text = "Thickness", Default = S.BoxThickness, Min = 1, Max = 5,
        Callback = function(v) S.BoxThickness = v end,
    })

    local text = tab:AddRightGroupbox("Text")

    text:AddToggle("ESPName", {
        Text = "Names", Default = S.Name,
        Callback = function(v) S.Name = v end,
    })
    text:AddToggle("ESPDistance", {
        Text = "Distance", Default = S.Distance,
        Callback = function(v) S.Distance = v end,
    })
    text:AddToggle("ESPTextOutline", {
        Text = "Text outline", Default = S.TextOutline,
        Callback = function(v) S.TextOutline = v end,
    })
    text:AddSlider("ESPTextSize", {
        Text = "Text size", Default = S.TextSize, Min = 8, Max = 24,
        Callback = function(v) S.TextSize = v end,
    })

    local health = tab:AddRightGroupbox("Health")

    health:AddToggle("ESPHealth", {
        Text = "Health bar", Default = S.Health,
        Callback = function(v) S.Health = v end,
    })
    health:AddToggle("ESPHealthText", {
        Text = "Health number", Default = S.HealthText,
        Callback = function(v) S.HealthText = v end,
    })
    health:AddLabel("Full health"):AddColorPicker("ESPHealthHigh", {
        Default = S.HealthHigh, Title = "Full health",
        Callback = function(c) S.HealthHigh = c end,
    })
    health:AddLabel("Low health"):AddColorPicker("ESPHealthLow", {
        Default = S.HealthLow, Title = "Low health",
        Callback = function(c) S.HealthLow = c end,
    })

    local tracers = tab:AddRightGroupbox("Tracers & Chams")

    tracers:AddToggle("ESPTracer", {
        Text = "Tracers", Default = S.Tracer,
        Callback = function(v) S.Tracer = v end,
    })
    tracers:AddDropdown("ESPTracerOrigin", {
        Text = "Tracer origin",
        Values = { "Bottom", "Center", "Top" },
        Default = S.TracerOrigin,
        Callback = function(v) S.TracerOrigin = v end,
    })
    tracers:AddSlider("ESPTracerThickness", {
        Text = "Tracer thickness", Default = S.TracerThickness, Min = 1, Max = 5,
        Callback = function(v) S.TracerThickness = v end,
    })

    tracers:AddDivider()

    tracers:AddToggle("ESPChams", {
        Text = "Chams", Default = S.Chams,
        Tooltip = "Highlight-based through-wall fill.",
        Callback = function(v) S.Chams = v end,
    })
    tracers:AddSlider("ESPChamsFill", {
        Text = "Chams fill", Default = S.ChamsFill, Min = 0, Max = 1, Rounding = 2, Step = 0.05,
        Callback = function(v) S.ChamsFill = v end,
    })

    if not ESP.Supported then
        main:AddParagraph({
            Title = "Drawing API missing",
            Content = "This executor has no Drawing library, so ESP rendering is disabled. Chams still work.",
        })
    end

    return tab, ESP
end

--// Config manager /////////////////////////////////////////////////////////

Library.ConfigFolder = "Obscura"

function Library:SetIgnoreIndexes(list)
    for _, idx in ipairs(list) do
        Library.IgnoreIndexes[idx] = true
    end
end

function Library:SetConfigFolder(name)
    Library.ConfigFolder = name
    if hasFS then
        pcall(function()
            if not isfolder(name) then makefolder(name) end
            if not isfolder(name .. "/configs") then makefolder(name .. "/configs") end
        end)
    end
end

function Library:BuildConfig()
    local data = { Toggles = {}, Options = {} }

    for idx, toggle in pairs(Library.Toggles) do
        if not Library.IgnoreIndexes[idx] then
            data.Toggles[idx] = toggle.Value
        end
    end

    for idx, option in pairs(Library.Options) do
        if not Library.IgnoreIndexes[idx] then
            if option.Type == "ColorPicker" then
                data.Options[idx] = {
                    Type = "ColorPicker",
                    Hex = option.Value:ToHex(),
                    Transparency = option.Transparency,
                }
            elseif option.Type == "KeyPicker" then
                data.Options[idx] = {
                    Type = "KeyPicker",
                    Key = option.RawKey and option.RawKey.Name or "NONE",
                    Mode = option.Mode,
                }
            elseif option.Type == "Dropdown" then
                data.Options[idx] = { Type = "Dropdown", Value = option.Value }
            else
                data.Options[idx] = { Type = option.Type, Value = option.Value }
            end
        end
    end

    return data
end

function Library:ApplyConfig(data)
    if typeof(data) ~= "table" then return false, "bad data" end

    for idx, value in pairs(data.Toggles or {}) do
        local toggle = Library.Toggles[idx]
        if toggle then pcall(toggle.SetValue, toggle, value) end
    end

    for idx, saved in pairs(data.Options or {}) do
        local option = Library.Options[idx]
        if option and typeof(saved) == "table" then
            if saved.Type == "ColorPicker" and option.SetValueRGB then
                local ok, col = pcall(Color3.fromHex, saved.Hex)
                if ok then
                    option.Transparency = saved.Transparency or option.Transparency
                    pcall(option.SetValueRGB, option, col, saved.Transparency)
                end
            elseif saved.Type == "KeyPicker" and option.SetValue then
                option.Mode = saved.Mode or option.Mode
                pcall(option.SetValue, option, saved.Key)
            elseif option.SetValue then
                pcall(option.SetValue, option, saved.Value)
            end
        end
    end

    Library:UpdateDependencyBoxes()
    return true
end

function Library:SaveConfig(name)
    if not hasFS then return false, "no filesystem" end
    if not name or name == "" then return false, "no name" end
    Library:SetConfigFolder(Library.ConfigFolder)
    local ok, encoded = pcall(HttpService.JSONEncode, HttpService, Library:BuildConfig())
    if not ok then return false, "encode failed" end
    local path = ("%s/configs/%s.json"):format(Library.ConfigFolder, name)
    local wrote = pcall(writefile, path, encoded)
    return wrote, wrote and path or "write failed"
end

function Library:LoadConfig(name)
    if not hasFS then return false, "no filesystem" end
    local path = ("%s/configs/%s.json"):format(Library.ConfigFolder, name)
    if not isfile or not isfile(path) then return false, "no such config" end
    local ok, raw = pcall(readfile, path)
    if not ok then return false, "read failed" end
    local decoded, data = pcall(HttpService.JSONDecode, HttpService, raw)
    if not decoded then return false, "decode failed" end
    return Library:ApplyConfig(data)
end

function Library:DeleteConfig(name)
    if not hasFS or typeof(delfile) ~= "function" then return false, "unsupported" end
    local path = ("%s/configs/%s.json"):format(Library.ConfigFolder, name)
    return pcall(delfile, path)
end

function Library:ListConfigs()
    local out = {}
    if not hasFS then return out end
    Library:SetConfigFolder(Library.ConfigFolder)
    local ok, files = pcall(listfiles, Library.ConfigFolder .. "/configs")
    if not ok then return out end
    for _, file in ipairs(files) do
        local name = tostring(file):match("([^/\\]+)%.json$")
        if name then table.insert(out, name) end
    end
    table.sort(out)
    return out
end

-- Drops a ready-made "Settings" tab in, mirroring Obsidian's SaveManager + ThemeManager.
function Library:CreateSettingsTab(window, tabName)
    local tab = window:AddTab(tabName or "Settings")

    local cfgBox = tab:AddLeftGroupbox("Configuration")
    local nameInput = cfgBox:AddInput("ConfigName", {
        Text = "Config name",
        Placeholder = "my config",
        Default = "",
    })
    local listDrop = cfgBox:AddDropdown("ConfigList", {
        Text = "Saved configs",
        Values = Library:ListConfigs(),
        AllowNull = true,
    })

    cfgBox:AddDivider()

    cfgBox:AddButton("Create", function()
        local name = nameInput.Value
        if name == "" then
            return Library:Notify("Config", "Give it a name first.", 4)
        end
        local ok, info = Library:SaveConfig(name)
        Library:Notify("Config", ok and ("Saved " .. name) or ("Failed: " .. tostring(info)), 4)
        listDrop:SetValues(Library:ListConfigs())
    end):AddButton("Save", function()
        local name = listDrop.Value or nameInput.Value
        if not name or name == "" then
            return Library:Notify("Config", "Pick or name a config.", 4)
        end
        local ok = Library:SaveConfig(name)
        Library:Notify("Config", ok and ("Overwrote " .. name) or "Save failed.", 4)
    end)

    cfgBox:AddButton("Load", function()
        local name = listDrop.Value
        if not name then return Library:Notify("Config", "Pick a config.", 4) end
        local ok, err = Library:LoadConfig(name)
        Library:Notify("Config", ok and ("Loaded " .. name) or ("Failed: " .. tostring(err)), 4)
    end):AddButton({ Text = "Delete", Risky = true, DoubleClick = true, Func = function()
        local name = listDrop.Value
        if not name then return Library:Notify("Config", "Pick a config.", 4) end
        Library:DeleteConfig(name)
        listDrop:SetValues(Library:ListConfigs())
        Library:Notify("Config", "Deleted " .. name, 4)
    end })

    cfgBox:AddButton("Refresh list", function()
        listDrop:SetValues(Library:ListConfigs())
    end)

    local themeBox = tab:AddRightGroupbox("Interface")

    local themeNames = {}
    for name in pairs(Library.Themes) do table.insert(themeNames, name) end
    table.sort(themeNames)

    themeBox:AddDropdown("ThemePreset", {
        Text = "Theme preset",
        Values = themeNames,
        Default = Library.ThemeName,
        Callback = function(value)
            if value then Library:SetTheme(value) end
        end,
    })

    themeBox:AddLabel("Accent colour"):AddColorPicker("ThemeAccent", {
        Default = Library.Scheme.Accent,
        Title = "Accent",
        Callback = function(col) Library:SetAccent(col) end,
    })

    themeBox:AddDivider()

    Library:LoadCachedFonts()

    local fontDrop = themeBox:AddDropdown("UIFont", {
        Text = "Font",
        Values = Library.FontOrder,
        Default = Library.FontName,
        Searchable = true,
        Tooltip = "Register your own with Library:AddFont(name, assetId).",
        Callback = function(value)
            if value then Library:SetFont(value) end
        end,
    })

    themeBox:AddSlider("UIFontSize", {
        Text = "Font size",
        Default = Library.FontSize,
        Min = 10, Max = 16,
        Tooltip = "The default pixel face is sharpest at 12.",
        Callback = function(v)
            -- a pixel face snaps to its own grid; show the size it landed on
            local applied = Library:SetFontSize(v)
            if applied ~= v and Library.Options.UIFontSize then
                Library.Options.UIFontSize:SetValue(applied, true)
            end
        end,
    })

    ---------------------------------------------------------- Google fonts
    local googleName = themeBox:AddInput("GoogleFontName", {
        Text = "Google font",
        Placeholder = "Inter",
        Finished = true,
        Tooltip = "Downloads the TTF into the executor workspace and registers it.",
    })

    local googleWeight = themeBox:AddDropdown("GoogleFontWeight", {
        Text = "Weight",
        Values = { "300", "400", "500", "600", "700" },
        Default = "400",
    })

    themeBox:AddButton("Download font", function()
        local family = (googleName.Value or ""):gsub("^%s+", ""):gsub("%s+$", "")
        if family == "" then
            return Library:Notify("Fonts", "Type a family name first, e.g. Inter.", 4)
        end

        Library:Notify("Fonts", ("Fetching %s..."):format(family), 3)

        task.spawn(function()
            local face, err = Library:LoadGoogleFont(family, {
                Weight = tonumber(googleWeight.Value) or 400,
            })
            if not face then
                return Library:Notify("Fonts", ("Failed: %s"):format(tostring(err)), 6)
            end
            fontDrop:SetValues(Library.FontOrder)
            Library:SetFont(family)
            fontDrop:SetValue(family, true)
            Library:Notify("Fonts", ("Loaded %s."):format(family), 4)
        end)
    end):AddButton("Refresh fonts", function()
        local n = Library:LoadCachedFonts()
        fontDrop:SetValues(Library.FontOrder)
        Library:Notify("Fonts", ("%d cached font(s) registered."):format(n), 4)
    end)

    local scaleSlider = themeBox:AddSlider("UIScale", {
        Text = "UI scale",
        Default = 1,
        Min = 0.7, Max = 1.6,
        Rounding = 2,
        Step = 0.05,
        Tooltip = "Locked to 1 while a pixel font is active: scaling resamples it.",
        Callback = function(v) Library:SetScale(v) end,
    })

    -- pixel faces only stay sharp at 1:1, so the control is greyed out for
    -- them and live again for anything scalable
    local function SyncScaleLock()
        local locked = Library:ScaleLocked()
        scaleSlider:SetDisabled(locked)
        if locked and scaleSlider.Value ~= 1 then
            scaleSlider:SetValue(1, true)
        end
    end
    table.insert(Library.FontChanged, SyncScaleLock)
    SyncScaleLock()

    themeBox:AddDivider()

    themeBox:AddToggle("ShowWatermark", {
        Text = "Show watermark",
        Default = Library.WatermarkEnabled,
        Callback = function(v) Library:SetWatermarkVisibility(v) end,
    })

    themeBox:AddToggle("HideWatermarkWithUI", {
        Text = "Hide watermark with UI",
        Default = Library.HideWatermarkWithUI,
        Tooltip = "Off: the watermark stays on screen while the interface is hidden.",
        Callback = function(v) Library:SetHideWatermarkWithUI(v) end,
    })

    themeBox:AddToggle("ShowKeybinds", {
        Text = "Show keybind list",
        Default = Library.KeybindsEnabled,
        Callback = function(v) Library:SetKeybindVisibility(v) end,
    })

    themeBox:AddToggle("HideKeybindsWithUI", {
        Text = "Hide keybind list with UI",
        Default = Library.HideKeybindsWithUI,
        Tooltip = "Off: the keybind list stays on screen while the interface is hidden.",
        Callback = function(v) Library:SetHideKeybindsWithUI(v) end,
    })

    local menuPicker = themeBox:AddLabel("Menu keybind"):AddKeyPicker("MenuKeybind", {
        Default = Library.ToggleKeybind,
        Mode = "Always",
        Text = "Menu",
    })
    menuPicker:OnChanged(function()
        if menuPicker.RawKey then Library.ToggleKeybind = menuPicker.RawKey end
    end)

    local hidePicker = themeBox:AddLabel("Hide interface"):AddKeyPicker("HideUIKeybind", {
        Default = Library.HideKeybind,
        Mode = "Always",
        Text = "Hide UI",
        Tooltip = "Pulls the window off screen. The watermark and keybind list follow only if their own switches say so.",
    })
    hidePicker:OnClick(function()
        Library:ToggleUI()
    end)
    hidePicker:OnChanged(function()
        if hidePicker.RawKey then Library.HideKeybind = hidePicker.RawKey end
    end)

    themeBox:AddDivider()

    themeBox:AddButton({ Text = "Unload", Risky = true, DoubleClick = true, Func = function()
        Library:Unload()
    end })

    return tab
end

--// Unload /////////////////////////////////////////////////////////////////

function Library:Unload()
    if Library.Unloaded then return end
    Library.Unloaded = true

    for _, fn in ipairs(Library.UnloadHooks) do
        pcall(fn)
    end

    for _, conn in ipairs(Library.Signals) do
        pcall(function() conn:Disconnect() end)
    end

    table.clear(Library.Signals)
    table.clear(Library.Registry)
    table.clear(Library.RegistryMap)
    table.clear(Library.TextObjects)

    pcall(function() ScreenGui:Destroy() end)

    if typeof(getgenv) == "function" then
        local env = getgenv()
        if env.ObscuraLibrary == Library then env.ObscuraLibrary = nil end
    end
end

--// Default font ///////////////////////////////////////////////////////////
--
-- A hosted pixel face is the main font. Once it has been fetched it lives on
-- disk, so later injections pick it up with no network call and no flash of
-- the fallback; the very first run swaps it in as soon as it lands.

Library.DefaultFont = {
    Name = "ProggyClean",
    Url  = "https://github.com/zarabiamwgbp/fontsetc/raw/refs/heads/main/ProggyClean.ttf",
    -- the sizes this face lands cleanly on; anything between them smears
    Meta = { Pixel = true, Sizes = { 12, 16, 20, 24 } },
}

function Library:UseDefaultFont()
    local def = Library.DefaultFont
    if not (def and def.Url) then return false end

    local cached = false
    if hasFS and typeof(isfile) == "function" then
        local slug = def.Name:gsub("[^%w]", "")
        local jsonPath = ("%s/%s.json"):format(Library:GetFontFolder(), slug)
        cached = isfile(jsonPath)
    end

    if cached then
        local face = Library:LoadFontFromURL(def.Url, def.Name, def.Meta)
        if face then
            Library:SetFont(def.Name)
            return true
        end
    end

    task.spawn(function()
        local face = Library:LoadFontFromURL(def.Url, def.Name, def.Meta)
        if face and not Library.Unloaded then Library:SetFont(def.Name) end
    end)
    return true
end

pcall(function() Library:UseDefaultFont() end)

-- protect against double-injection
do
    local env = getgenv()
    if env.ObscuraLibrary and env.ObscuraLibrary ~= Library then
        pcall(function() env.ObscuraLibrary:Unload() end)
    end
    env.ObscuraLibrary = Library
end

--[[ ========================================================================
     QUICK REFERENCE

     local Library = loadstring(readfile("newui.lua"))()

     local Window = Library:CreateWindow({
         Title       = "Crypt",
         TitleAccent = "Havoc",
         Footer      = "1.1 | Inventory Viewer, Map ESP, More",
         Size        = UDim2.fromOffset(600, 640),
         Resizable   = true,
         ToggleKeybind = Enum.KeyCode.RightShift,
         Theme       = "Crypt Default",
     })

     local Tab = Window:AddTab("Combat")
     local Box = Tab:AddLeftGroupbox("Silent Aim")

     Box:AddToggle("SilentAim", { Text = "Silent Aim", Default = true })
        :AddKeyPicker("SilentAimKey", { Default = "F3", Mode = "Toggle", Text = "Silent Aim" })

     Box:AddSlider("HitChance", { Text = "Hit Chance", Default = 73, Min = 0, Max = 100, Suffix = "%" })
     Box:AddDropdown("PartSel", { Text = "Part Selection", Values = { "Head", "Torso" }, Default = 1 })
     Box:AddDropdown("Parts", { Text = "Parts", Values = { "Head", "Torso" }, Multi = true })
     Box:AddInput("Name", { Text = "Target name", Placeholder = "username" })
     Box:AddLabel("Tracer colour"):AddColorPicker("TracerCol", { Default = Color3.new(0, 0.6, 1) })
     Box:AddParagraph({ Title = "Note", Content = "Magic bullet penetrates terrain." })
     Box:AddButton({ Text = "Reset", DoubleClick = true, Func = function() end })
          :AddButton("Rejoin", function() end)
     Box:AddDivider()

     local Dep = Box:AddDependencyBox()
     Dep:AddToggle("SubOption", { Text = "Only when Silent Aim is on" })
     Dep:SetupDependencies({ { Library.Toggles.SilentAim, true } })

     Library:CreatePlayerESPTab(Window, "Player ESP")   -- full ESP preset
     Library:CreateSettingsTab(Window, "Settings")      -- configs / theme / font
     Library:EnableLiveWatermark("Crypt Havoc")
     Library:SetKeybindVisibility(true)
     Library:Notify({ Title = "Loaded", Description = "Obscura ready.", Time = 4 })

     Theme / font:
         Library:SetTheme("Ember")
         Library:SetAccent(Color3.fromRGB(255, 0, 128))
         Library:SetFont("Roboto Mono")          -- or Enum.Font / Font / asset id
         Library:AddFont("Pixel", "rbxassetid://12345678")
         Library:SetFontSize(14)
         Library:SetScale(1.25)

     ESP without the preset tab:
         Library.ESP:Start()
         Library.ESP.Settings.Enabled = true
         Library.ESP.Settings.BoxType = "Full"

     ESP preview, driven by your OWN esp's config table:
         local p = Box:AddESPPreview({ Settings = MyESP.Config, Image = 7659924206 })
         p:SetAnimation("Rotate")          -- target pinned, box spins
         p:SetRig("Tung Tung")             -- or "Dummy" / "My avatar" / asset id
         Library.PreviewTargets["Boss"] = 1234567890
         p:SetAnimateHealth(true)          -- bar drains and refills
         p:SetLayerEnabled("Tracer", false)
         p:AddLayer("MyBox", function(holder) ... return function(ctx) ... end end)
         -- layers: Target, Tracer, Box, Health, Text (see DOCS.md 13)

     Hiding everything (Right Ctrl by default):
         Library:ToggleUI()
         Library:SetUIVisible(false)
         Library.HideKeybind = Enum.KeyCode.RightAlt

     Access values:  Library.Toggles.SilentAim.Value, Library.Options.HitChance.Value
     Poll a bind:    Library.Options.SilentAimKey:GetState()

     Full documentation: DOCS.md
========================================================================= ]]

return Library
