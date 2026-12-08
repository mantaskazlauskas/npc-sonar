--------------------------------------------------------------------------------
-- NPC Sonar -- more effects that draw attention to an NPC or a world object
--
-- Each style registers itself with ns.RegisterEffectStyle, and the Effects and
-- Objects tabs list whatever is registered. Effects.lua registers the sonar ripple the same
-- way. To add a style, add a Style{} block; to drop one, delete its block.
-- Removing this file from the .toc leaves the ripple.
--
-- A style has build(fx), which makes its textures once, and draw(fx, t, R, a),
-- which places them every frame:
--   t  seconds since it started, already multiplied by the speed setting
--   R  px, the reach of the effect (as far as the ripple's rings spread)
--   a  the brightness setting
-- Positions are px from the owner's middle, y up. Speed and brightness are the
-- Effects tab's. Textures: assets/make_effects.py.
--------------------------------------------------------------------------------

local _, ns = ...

local MEDIA = "Interface\\AddOns\\NpcSonar\\Media\\"
local REACH = 1.2   -- R for a size of 1: half of the ripple's largest ring (2.4)
local sin, cos, pi = math.sin, math.cos, math.pi

local function Clamp(v) return math.max(0, math.min(1, v)) end
local function EaseOut(p) return 1 - (1 - p) ^ 3 end
-- 0 to 1 and back, once per `period` seconds.
local function Wave(t, period) return 0.5 - 0.5 * cos(t * 2 * pi / period) end

local FX = {}
FX.__index = FX

-- `solid` textures are drawn normally (they have a dark outline), the others
-- are added to the background as light.
function FX:Tex(file, solid, layer)
    local t = self.owner:CreateTexture(nil, "OVERLAY", nil, layer or 0)
    t:SetTexture(MEDIA .. file)
    t:SetBlendMode(solid and "BLEND" or "ADD")
    t:SetAlpha(0)
    self.textures[#self.textures + 1] = t
    return t
end

-- Centres `tex` on (x, y). Two anchors rather than one plus SetSize, which
-- draws displaced on nameplates: see docs/nameplate-effects.md.
function FX:Place(tex, x, y, w, h, alpha)
    tex:SetPoint("TOPLEFT", self.owner, "CENTER", x - w / 2, y + h / 2)
    tex:SetPoint("BOTTOMRIGHT", self.owner, "CENTER", x + w / 2, y - h / 2)
    tex:SetAlpha(Clamp(alpha))
end

-- Meant to be called on every tick: a playing effect carries on.
function FX:PlayAround(size, color)
    self.reach = size * REACH
    if color ~= self.color then
        self.color = color
        for _, t in ipairs(self.textures) do t:SetVertexColor(color[1], color[2], color[3]) end
    end
    if not self.playing then
        self.playing, self.t = true, 0
        self.driver:Show()
    end
end

function FX:Stop()
    if not self.playing then return end
    self.playing = false
    self.driver:Hide()
    for _, t in ipairs(self.textures) do t:SetAlpha(0) end
end

function FX:Update(elapsed)
    -- Effects.lua's settings; the fallbacks are for when it is removed.
    self.t = self.t + elapsed * (ns.db.rippleSpeed or 1)
    self.style.draw(self, self.t, self.reach, ns.db.rippleAlpha or 0.9)
end

local function Style(style)
    ns.RegisterEffectStyle({
        id = style.id,
        label = style.label,
        new = function(owner)
            local fx = setmetatable({ owner = owner, style = style, textures = {}, t = 0 }, FX)
            style.build(fx)
            fx.driver = ns.NewDriver(owner, fx)
            return fx
        end,
    })
end

--------------------------------------------------------------------------------

Style({
    id = "arrow", label = "Bouncing arrow",
    build = function(fx)
        fx.glow = fx:Tex("fx_glow")
        fx.arrow = fx:Tex("fx_arrow", true, 1)
    end,
    draw = function(fx, t, R, a)
        -- |sin| lands hard and hangs at the top, like something bouncing.
        local up = math.abs(sin(t * pi / 0.9))
        local w = R * 1.2
        fx:Place(fx.arrow, 0, R * (0.1 + 0.4 * up) + w / 2, w, w, a)
        -- The light under it flares as it lands.
        fx:Place(fx.glow, 0, 0, R * 1.5, R * 0.7, a * (0.75 - 0.5 * up))
    end,
})

Style({
    id = "chevrons", label = "Falling chevrons",
    build = function(fx)
        for i = 1, 3 do fx[i] = fx:Tex("fx_chevron", true, i) end
    end,
    draw = function(fx, t, R, a)
        for i = 1, 3 do
            local p = (t / 1.5 + i / 3) % 1
            local w = R * (1.1 - 0.35 * p)
            fx:Place(fx[i], 0, R * (1.5 - 1.2 * p), w, w, a * Clamp(p * 4) * Clamp((1 - p) * 4))
        end
    end,
})

Style({
    id = "scope", label = "Sniper scope",
    build = function(fx)
        fx.scope = fx:Tex("fx_scope", true)
        fx.dot = fx:Tex("fx_glow", false, 1)
    end,
    draw = function(fx, t, R, a)
        -- Swings in, wanders onto the object, holds with a blinking dot, then
        -- takes aim again.
        local p = t % 4
        local aim = EaseOut(Clamp(p / 0.9))
        local miss = (1 - aim) * R
        local w = R * 2.3 * (1 + 1.1 * (1 - aim)) * (1 + 0.02 * sin(t * 5))
        local x, y = miss * 0.8 * cos(t * 3), miss * 0.6 * sin(t * 4)
        fx.scope:SetRotation((1 - aim) * 0.9)
        fx:Place(fx.scope, x, y, w, w, a * Clamp(p * 4) * Clamp((4 - p) * 4))
        local locked = p > 0.9 and p < 3.75 and (p * 3) % 1 < 0.6
        fx:Place(fx.dot, 0, 0, R * 0.5, R * 0.5, locked and a or 0)
    end,
})

Style({
    id = "brackets", label = "Target lock",
    build = function(fx)
        -- One corner, mirrored for the other three.
        for i, c in ipairs({ { -1, 1 }, { 1, 1 }, { -1, -1 }, { 1, -1 } }) do
            local t = fx:Tex("fx_corner", true)
            local l, r, top, bottom = 0, 1, 0, 1
            if c[1] > 0 then l, r = 1, 0 end
            if c[2] < 0 then top, bottom = 1, 0 end
            t:SetTexCoord(l, r, top, bottom)
            fx[i] = { tex = t, x = c[1], y = c[2] }
        end
    end,
    draw = function(fx, t, R, a)
        -- Snaps shut, holds, and eases open again.
        local p = t % 1.8
        local open = p < 0.35 and 1 - EaseOut(p / 0.35) or p > 1.2 and Wave(p - 1.2, 1.2) or 0
        local d, w = R * (0.42 + 0.5 * open), R * 0.85
        for i = 1, 4 do
            local c = fx[i]
            fx:Place(c.tex, c.x * d, c.y * d, w, w, a * (1 - 0.4 * open))
        end
    end,
})

Style({
    id = "radar", label = "Radar sweep",
    build = function(fx)
        fx.ring = fx:Tex("ping_ring")
        fx.inner = fx:Tex("ping_ring")
        fx.sweep = fx:Tex("fx_sweep", false, 1)
        fx.blip = fx:Tex("fx_glow", false, 2)
    end,
    draw = function(fx, t, R, a)
        local turn = t / 2
        fx:Place(fx.ring, 0, 0, R * 2.2, R * 2.2, a * 0.4)
        fx:Place(fx.inner, 0, 0, R * 1.1, R * 1.1, a * 0.2)
        fx.sweep:SetRotation(-turn * 2 * pi)
        fx:Place(fx.sweep, 0, 0, R * 2, R * 2, a)
        -- The contact in the middle lights up as the sweep comes round.
        fx:Place(fx.blip, 0, 0, R * 0.6, R * 0.6, a * (1 - turn % 1))
    end,
})

Style({
    id = "beam", label = "Light beam",
    build = function(fx)
        fx.base = fx:Tex("fx_glow")
        fx.beam = fx:Tex("fx_beam", false, 1)
        for i = 1, 4 do fx[i] = fx:Tex("fx_glow", false, 2) end
    end,
    draw = function(fx, t, R, a)
        local pulse = Wave(t, 1.6)
        local h = R * 2.8
        fx:Place(fx.base, 0, 0, R * (1.9 + 0.3 * pulse), R * 0.8, a * 0.9)
        fx:Place(fx.beam, 0, h / 2 - R * 0.1, R * (0.95 + 0.25 * pulse), h, a * (0.7 + 0.3 * pulse))
        for i = 1, 4 do  -- motes rising in the light
            local p = (t / 2 + i / 4) % 1
            fx:Place(fx[i], R * 0.28 * sin(i * 2.4 + t), p * h * 0.8, R * 0.22, R * 0.22, a * sin(p * pi))
        end
    end,
})

Style({
    id = "sparkles", label = "Sparkles",
    build = function(fx)
        fx.glow = fx:Tex("fx_glow")
        for i = 1, 8 do fx[i] = { tex = fx:Tex("fx_star", false, 1), round = -1 } end
    end,
    draw = function(fx, t, R, a)
        fx:Place(fx.glow, 0, 0, R * 2, R * 2, a * 0.35)
        for i = 1, 8 do
            local s = fx[i]
            local p = t / 1.1 + i / 8
            if math.floor(p) ~= s.round then  -- burnt out: light up somewhere else
                s.round = math.floor(p)
                local angle, far = math.random() * 2 * pi, math.sqrt(math.random())
                s.x, s.y, s.size = cos(angle) * far, sin(angle) * far, 0.5 + 0.5 * math.random()
            end
            local shine = sin((p % 1) * pi)
            local w = R * 0.95 * s.size * (0.4 + 0.6 * shine)
            fx:Place(s.tex, s.x * R * 0.95, s.y * R * 0.95, w, w, a * shine)
        end
    end,
})

Style({
    id = "halo", label = "Pulsing glow",
    build = function(fx)
        fx.glow = fx:Tex("fx_glow")
        fx.core = fx:Tex("fx_glow")
    end,
    draw = function(fx, t, R, a)
        local pulse = Wave(t, 1.4)
        local w = R * (2.2 + 0.8 * pulse)
        fx:Place(fx.glow, 0, 0, w, w, a * (0.45 + 0.55 * pulse))
        fx:Place(fx.core, 0, 0, w * 0.5, w * 0.5, a * 0.6 * pulse)
    end,
})

local COMETS, TAIL = 3, 7
Style({
    id = "orbit", label = "Orbiting lights",
    build = function(fx)
        for i = 1, COMETS * TAIL do fx[i] = fx:Tex("fx_glow") end
    end,
    draw = function(fx, t, R, a)
        for c = 0, COMETS - 1 do
            for k = 0, TAIL - 1 do
                local angle = t * 2 * pi / 1.8 + c * 2 * pi / COMETS - k * 0.13
                -- A flattened circle reads as a ring lying around the object;
                -- lights on its far side are smaller and dimmer.
                local near = 0.5 - 0.5 * sin(angle)
                local fade = 1 - k / TAIL
                local w = R * 0.6 * (0.6 + 0.4 * near) * (0.4 + 0.6 * fade)
                fx:Place(fx[c * TAIL + k + 1], cos(angle) * R, sin(angle) * R * 0.42, w, w,
                    a * fade * (0.45 + 0.55 * near))
            end
        end
    end,
})
