--------------------------------------------------------------------------------
-- NPC Sonar -- flat widget kit
--
-- Every widget is a BackdropTemplate frame with a 1px border painted from a
-- plain white texture, so colours are all in one palette below and nothing
-- depends on Blizzard's panel art. Shared by UI.lua and MarkButton.lua.
--------------------------------------------------------------------------------

local _, ns = ...

local S = {}
ns.Style = S

local WHITE = "Interface\\Buttons\\WHITE8x8"

S.C = {
    bg          = { 0.055, 0.06, 0.075, 0.96 },
    header      = { 0.08, 0.085, 0.105, 1 },
    panel       = { 0.10, 0.105, 0.13, 1 },
    hover       = { 0.15, 0.16, 0.20, 1 },
    border      = { 0.20, 0.21, 0.26, 1 },
    accent      = { 0.25, 0.70, 0.95, 1 },
    accentHover = { 0.38, 0.79, 1.00, 1 },
    text        = { 0.93, 0.94, 0.96, 1 },
    muted       = { 0.55, 0.57, 0.63, 1 },
    good        = { 0.32, 0.85, 0.48, 1 },
}
local C = S.C

function S.Backdrop(f, bg, border)
    f:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    f:SetBackdropColor(unpack(bg))
    f:SetBackdropBorderColor(unpack(border or C.border))
end

function S.Font(parent, size, color, flags)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs:SetFont(STANDARD_TEXT_FONT, size, flags or "")
    fs:SetTextColor(unpack(color or C.text))
    return fs
end

-- Small upper-case section caption.
function S.Caption(parent, text)
    local fs = S.Font(parent, 10, C.muted)
    fs:SetText(text:upper())
    return fs
end

--------------------------------------------------------------------------------
-- Buttons. kind = "primary" (accent fill) or "secondary" (panel fill).
-- `template` mixes in another template (e.g. SecureActionButtonTemplate).

local function PaintButton(b)
    local enabled = b:IsEnabled()
    local primary = b.kind == "primary"
    local bg
    if not enabled then
        bg = C.panel
    elseif primary then
        bg = b.hovered and C.accentHover or C.accent
    else
        bg = b.hovered and C.hover or C.panel
    end
    b:SetBackdropColor(unpack(bg))
    b:SetBackdropBorderColor(unpack((primary and enabled) and bg or (b.hovered and enabled) and C.accent or C.border))
    if not enabled then
        b.label:SetTextColor(unpack(C.muted))
    elseif primary then
        b.label:SetTextColor(0.03, 0.06, 0.09, 1)
    else
        b.label:SetTextColor(unpack(C.text))
    end
end

function S.Button(parent, text, width, height, kind, name, template)
    local tpl = template and (template .. ", BackdropTemplate") or "BackdropTemplate"
    local b = CreateFrame("Button", name, parent, tpl)
    b:SetSize(width, height or 26)
    b.kind = kind or "secondary"
    S.Backdrop(b, C.panel)
    b.label = S.Font(b, 12, C.text)
    b.label:SetPoint("CENTER")
    b.label:SetText(text)
    b:HookScript("OnEnter", function(self) self.hovered = true; PaintButton(self) end)
    b:HookScript("OnLeave", function(self) self.hovered = false; PaintButton(self) end)
    b:HookScript("OnEnable", PaintButton)
    b:HookScript("OnDisable", PaintButton)
    b.Paint = PaintButton
    function b:SetLabel(t) self.label:SetText(t) end
    PaintButton(b)
    return b
end

--------------------------------------------------------------------------------
-- Toggle: a small box that fills with the accent colour, plus its label. The
-- whole row is the hit area.

function S.Toggle(parent, text, onChange)
    local row = CreateFrame("Button", nil, parent)
    row:SetHeight(18)

    local box = CreateFrame("Frame", nil, row, "BackdropTemplate")
    box:SetSize(16, 16)
    box:SetPoint("LEFT")
    S.Backdrop(box, C.panel)

    local fill = box:CreateTexture(nil, "ARTWORK")
    fill:SetPoint("TOPLEFT", 3, -3)
    fill:SetPoint("BOTTOMRIGHT", -3, 3)
    fill:SetColorTexture(unpack(C.accent))

    local label = S.Font(row, 12, C.text)
    label:SetPoint("LEFT", box, "RIGHT", 8, 0)
    label:SetText(text)
    row:SetWidth(16 + 8 + label:GetStringWidth() + 4)

    function row:SetText(t)
        label:SetText(t)
        self:SetWidth(16 + 8 + label:GetStringWidth() + 4)
    end
    function row:SetChecked(on)
        self.checked = on and true or false
        fill:SetShown(self.checked)
        box:SetBackdropBorderColor(unpack(self.checked and C.accent or C.border))
    end
    row:SetScript("OnClick", function(self)
        self:SetChecked(not self.checked)
        onChange(self.checked)
    end)
    row:SetScript("OnEnter", function() label:SetTextColor(1, 1, 1, 1) end)
    row:SetScript("OnLeave", function() label:SetTextColor(unpack(C.text)) end)
    row:SetChecked(false)
    return row
end

--------------------------------------------------------------------------------
-- Text input with a placeholder and an accent border while focused.

function S.Input(parent, width, height, placeholder)
    local e = CreateFrame("EditBox", nil, parent, "BackdropTemplate")
    e:SetSize(width, height or 26)
    e:SetAutoFocus(false)
    e:SetFont(STANDARD_TEXT_FONT, 12, "")
    e:SetTextColor(unpack(C.text))
    e:SetTextInsets(8, 8, 0, 0)
    S.Backdrop(e, C.panel)

    local hint = S.Font(e, 12, C.muted)
    hint:SetPoint("LEFT", 8, 0)
    hint:SetText(placeholder or "")

    local function Update(self)
        hint:SetShown(self:GetText() == "" and not self:HasFocus())
    end
    e:HookScript("OnEditFocusGained", function(self)
        self:SetBackdropBorderColor(unpack(C.accent)); Update(self)
    end)
    e:HookScript("OnEditFocusLost", function(self)
        self:SetBackdropBorderColor(unpack(C.border)); Update(self)
    end)
    e:HookScript("OnTextChanged", Update)
    e:SetScript("OnEscapePressed", e.ClearFocus)
    return e
end

--------------------------------------------------------------------------------
-- Hover tooltip for any widget. Hooked, so the widget's own OnEnter/OnLeave
-- scripts keep working.

function S.Tooltip(widget, text)
    widget:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(text)
        GameTooltip:Show()
    end)
    widget:HookScript("OnLeave", GameTooltip_Hide)
end

--------------------------------------------------------------------------------
-- Stepper: < value > in one row, `width` wide. onStep(delta) gets -1 or 1;
-- the caller changes the setting and sets row.label. The value box takes the
-- tooltip, if one is given.

function S.Stepper(parent, width, onStep, tooltip)
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(width, 26)
    local less = S.Button(row, "<", 28, 26)
    less:SetPoint("LEFT")
    local more = S.Button(row, ">", 28, 26)
    more:SetPoint("RIGHT")
    local box = CreateFrame("Frame", nil, row, "BackdropTemplate")
    box:SetPoint("TOPLEFT", less, "TOPRIGHT", 4, 0)
    box:SetPoint("BOTTOMRIGHT", more, "BOTTOMLEFT", -4, 0)
    S.Backdrop(box, C.panel)
    row.label = S.Font(box, 12, C.text)
    row.label:SetPoint("CENTER")
    if tooltip then
        box:EnableMouse(true)
        S.Tooltip(box, tooltip)
    end
    less:SetScript("OnClick", function() onStep(-1) end)
    more:SetScript("OnClick", function() onStep(1) end)
    row.less, row.more = less, more
    return row
end

--------------------------------------------------------------------------------
-- Colour swatch: a small box in the colour, plus its label; a click opens the
-- game's colour picker. get() returns the colour as "RRGGBB" (ns.HexColor),
-- set(hex) saves one. While the picker is open every change is set at once, so
-- effects follow live; Cancel sets the colour it had before.
--
-- The picker's API changed in Retail 10.2.5 (SetupColorPickerAndShow with an
-- info table); clients from before that take fields on ColorPickerFrame and
-- ShowUIPanel. Both are handled, so it works on every client the .toc lists.

-- The swatch the picker is open for, or nil. The picker doesn't block the
-- window, so the setting a swatch writes can change under it (another kind
-- chosen on the Objects tab, a Reset); S.CloseColorPicker then cuts it off,
-- and its callbacks check they are still the current ones before writing.
local openFor

function S.CloseColorPicker()
    if not openFor then return end
    openFor = nil
    if ColorPickerFrame then ColorPickerFrame:Hide() end
end

local function OpenPicker(hex, onPick)
    local c = ns.HexColor(hex) or ns.PING_COLOR
    local picker = ColorPickerFrame
    local mine = {}
    openFor = mine
    local function Picked()
        if openFor ~= mine then return end
        local r, g, b = picker:GetColorRGB()
        onPick(ns.ToHex(r, g, b))
    end
    local function Cancelled()
        if openFor ~= mine then return end
        openFor = nil
        onPick(hex)
    end
    if picker.SetupColorPickerAndShow then
        picker:SetupColorPickerAndShow({
            r = c[1], g = c[2], b = c[3], hasOpacity = false,
            swatchFunc = Picked, cancelFunc = Cancelled,
        })
    else
        picker:Hide()  -- a picker open for someone else would get our colour
        picker.hasOpacity, picker.opacityFunc = false, nil
        picker.previousValues = { r = c[1], g = c[2], b = c[3] }
        picker.func, picker.cancelFunc = Picked, Cancelled
        picker:SetColorRGB(c[1], c[2], c[3])
        ShowUIPanel(picker)
    end
    -- Both share the DIALOG strata with our window; keep the picker in front.
    if picker.Raise then picker:Raise() end
end

function S.ColorSwatch(parent, text, get, set)
    local row = CreateFrame("Button", nil, parent)
    row:SetHeight(18)

    local box = CreateFrame("Frame", nil, row, "BackdropTemplate")
    box:SetSize(16, 16)
    box:SetPoint("LEFT")
    S.Backdrop(box, C.panel)
    local fill = box:CreateTexture(nil, "ARTWORK")
    fill:SetPoint("TOPLEFT", 2, -2)
    fill:SetPoint("BOTTOMRIGHT", -2, 2)
    fill:SetColorTexture(1, 1, 1)

    local label = S.Font(row, 12, C.text)
    label:SetPoint("LEFT", box, "RIGHT", 8, 0)
    label:SetText(text)
    row:SetWidth(16 + 8 + label:GetStringWidth() + 4)
    row.label = label

    function row:Refresh()
        local c = ns.HexColor(get()) or ns.PING_COLOR
        fill:SetVertexColor(c[1], c[2], c[3])
        local on = self:IsEnabled()
        fill:SetAlpha(on and 1 or 0.35)
        label:SetTextColor(unpack(on and C.text or C.muted))
    end
    row:SetScript("OnClick", function(self)
        if not ColorPickerFrame then return end
        OpenPicker(get(), function(hex)
            set(hex)
            self:Refresh()
        end)
    end)
    row:SetScript("OnEnter", function(self)
        if self:IsEnabled() then box:SetBackdropBorderColor(unpack(C.accent)) end
    end)
    row:SetScript("OnLeave", function() box:SetBackdropBorderColor(unpack(C.border)) end)
    return row
end
