local model=dofile("engine/model.lua")
local geometry=dofile("engine/geometry.lua")
local api=dofile("engine/divider.lua").new(model,geometry)
local spec=model.normalize({version=1,root={kind="row",gap=10,children={
    {kind="slot",id="a",size="1fr",min=100},
    {kind="slot",id="b",size="1fr",min=100},
    {kind="auto",size="1fr"}}}})
local state={workspace="primary:1",revision=4,area={x=-100,y=0,w=1020,h=600},
    windows={"a","b","c"},occupancy={a={"a"},b={"b"}}}
local original=geometry.plan(spec.root,state.area,state.occupancy,state.windows)
local edit=api.preview(spec,state,"root_d1",50)
assert(math.abs(edit.geometry.windows.a.w-original.windows.a.w-50)<1e-6)
assert(math.abs(edit.geometry.windows.b.w-original.windows.b.w+50)<1e-6)
assert(math.abs(edit.geometry.windows.c.x-original.windows.c.x)<1e-6)
assert(spec.root.children[1].size=="1fr")
assert(not pcall(api.preview,spec,state,"root_d1",-300))
assert(not pcall(api.preview,spec,state,"missing",0))
assert(not pcall(api.preview,spec,state,"root_d1",0/0))
local resized={x=0,y=0,w=2020,h=600}
local scaled=geometry.plan(edit.spec.root,resized,state.occupancy,state.windows)
assert(math.abs(scaled.windows.a.w-2*edit.geometry.windows.a.w)<1e-5)
print("constraint divider preview checks passed")
