-- Strata: portable Hyprland Lua workspace bindings.
-- Load once from your existing hyprland.lua.
return function(hl, opts)
    opts = opts or {}
    local mod = opts.mod or "SUPER"
    local primary = opts.primary_mod or (mod .. " + CTRL")
    local secondary = opts.secondary_mod or mod
    local tags = opts.tags or {"music","comms","notes","terminal","system","files"}
    local count = opts.primary_count or 9
    assert(count >= 0 and count <= 9 and count % 1 == 0)
    assert(#tags <= 9)
    local seen = {}
    for _, name in ipairs(tags) do
        assert(type(name) == "string" and name:match("^[%w_-]+$") and not seen[name], "invalid or duplicate overlay name")
        seen[name] = true
    end
    for i = 1, count do
        hl.bind(primary .. " + " .. i, hl.dsp.focus({ workspace = i }))
        hl.bind(primary .. " + SHIFT + " .. i, hl.dsp.window.move({ workspace = i }))
    end
    for i, name in ipairs(tags) do
        hl.bind(secondary .. " + " .. i, hl.dsp.workspace.toggle_special(name))
        hl.bind(secondary .. " + SHIFT + " .. i, hl.dsp.window.move({ workspace = "special:" .. name, silent = true }))
    end
    local function optional(key, default, action)
        local binding = opts[key]
        if binding == nil then binding = default end
        if binding ~= false then hl.bind(binding, action) end
    end
    optional("floating_bind", mod .. " + V", hl.dsp.window.float({ action = "toggle" }))
    if opts.resize ~= false then
        optional("resize_bind", mod .. " + R", hl.dsp.exec_cmd(opts.resize_command or "tile-ratio"))
    end
    if opts.grid == true then
        optional("grid_bind", mod .. " + SHIFT + R", hl.dsp.exec_cmd(opts.grid_command or "hypr-layout-menu"))
    end
    if opts.layout ~= false then
        hl.config({ general = { layout = opts.native_layout or "dwindle" }, dwindle = { preserve_split = true } })
        optional("split_bind", mod .. " + S", hl.dsp.layout("togglesplit"))
    end
    if opts.mouse ~= false then
        if opts.drag_bind ~= false then hl.bind(opts.drag_bind or (mod .. " + mouse:272"), hl.dsp.window.drag(), { mouse = true }) end
        if opts.mouse_resize_bind ~= false then hl.bind(opts.mouse_resize_bind or (mod .. " + mouse:273"), hl.dsp.window.resize(), { mouse = true }) end
    end
end
