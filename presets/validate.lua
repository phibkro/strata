local layout = dofile(arg[1])
local grid, err = layout.parse(arg[2], {
    columns = arg[3] ~= "" and arg[3] or nil,
    rows = arg[4] ~= "" and arg[4] or nil,
})
if not grid then
    io.stderr:write(err .. "\n")
    os.exit(1)
end
