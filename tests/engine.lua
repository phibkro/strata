local g=dofile("engine/geometry.lua")
local d=dofile("engine/drag.lua")
local tree={kind="row",gap=10,children={{kind="slot",id="focus",size="50%"},{kind="auto",size="1fr"}}}
local area={x=-20,y=0,w=1010,h=600}
local ids={"a","b","c"}
local state={revision=1,windows=ids,occupancy={focus={"a"}}}
local p=g.plan(tree,area,state.occupancy,ids)
state.slots=p.slots
assert(p.windows.a.w==500 and p.windows.b.w==500 and p.windows.c.h==300)
assert(d.hit(p.slots,0,10)=="focus")
local share=d.preview(state,"b","focus","share")
assert(#state.occupancy.focus==1 and #share.occupancy.focus==2)
local result=g.plan(tree,area,share.occupancy,ids)
assert(result.windows.a.h==300 and result.windows.b.h==300)
local replace=d.preview(state,"b","focus","replace")
assert(#replace.occupancy.focus==1 and replace.occupancy.focus[1]=="b")
assert(g.plan(tree,area,replace.occupancy,ids).windows.a.x==490)
local committed=d.commit(state,share)
assert(not pcall(d.commit,committed,replace))
assert(not pcall(g.tracks,{"800px","800px"},1000,0))
math.randomseed(42)
for i=1,2000 do
    local width=math.random(100,4000)
    local sizes=g.tracks({"25%","2fr","1fr"},width,0)
    assert(math.abs(sizes[1]-width/4)<1e-7)
    assert(math.abs(sizes[1]+sizes[2]+sizes[3]-width)<1e-7)
    assert(math.abs(sizes[2]-2*sizes[3])<1e-7)
end
print("recursive geometry and drop transaction checks passed")
