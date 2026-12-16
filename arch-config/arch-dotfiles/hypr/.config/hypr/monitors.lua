-- See https://wiki.hypr.land/Configuring/Basics/Monitors/
-- List current monitors and supported resolutions with: hyprctl monitors all

-- Both ThinkPads have a 1920x1200 panel: 1.25 on the 14" one, native 1x on the
-- 16" E16 (ramtinj-lenovo-thinkpade16), whose larger panel needs no scaling.
-- Omarchy's "auto" would pick 1.5.
hl.env("GDK_SCALE", "1")

local hostname_file = io.open("/etc/hostname")
local hostname = hostname_file and hostname_file:read("*l") or ""
if hostname_file then hostname_file:close() end
local laptop_scale = hostname:find("thinkpade16", 1, true) and 1 or 1.25

-- Laptop panel sits centered below the BenQ: x = (2400 - 1920) / 2, y = 1350.
-- If the BenQ scale changes, recompute: BenQ logical size = 3840x2160 / scale.
hl.monitor({ output = "eDP-1", mode = "1920x1200@60.00100", position = "240x1350", scale = laptop_scale })

-- BenQ RD320UA 32" 4K: extended desktop above the laptop, native res.
-- Scale 1.6 gives a 2400x1350 logical workspace with crisp 4K rendering.
-- Note: Omarchy's scaling tool appends a DP-7 rule with position "auto",
-- which breaks this stacked layout; change scale here instead.
hl.monitor({ output = "desc:BNQ BenQ RD320UA 49R01047019", mode = "3840x2160@60", position = "0x0", scale = 1.6 })

-- Any other external display extends the desktop at its preferred mode.
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })
