local root=arg[1]
local model=dofile(root.."/model.lua")
local json=dofile(root.."/json.lua")
local source=io.read(65537)
print(model.serialize(json.decode(source)))
