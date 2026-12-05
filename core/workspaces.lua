-- Strata: portable Hyprland Lua workspace bindings.
-- Load once from your existing hyprland.lua.
return function(hl, opts)
    opts = opts or {}
    local mod = opts.mod or "SUPER"
    local primary = opts.primary_mod or (mod .. " + CTRL")
    local secondary = opts.secondary_mod or mod
    local tags = opts.tags or {"browser", "term", "music", "notes", "comms", "files"}
    local count = opts.primary_count or 9
    assert(count >= 1 and count <= 9 and count % 1 == 0)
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
    hl.bind(mod .. " + V", hl.dsp.window.float({ action = "toggle" }))
    if opts.layout ~= false then
        hl.config({ general = { layout = "dwindle" }, dwindle = { preserve_split = true } })
        hl.bind(mod .. " + S", hl.dsp.layout("togglesplit"))
    end
    if opts.mouse ~= false then
        hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
        hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })
    end
end
