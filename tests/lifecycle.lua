local model=dofile("engine/model.lua")
local json=dofile("engine/json.lua")
local reducer=dofile("engine/reducer.lua")
local drag=dofile("engine/drag.lua")
local geometry=dofile("engine/geometry.lua")
local spec={version=1,root={kind="row",gap=1e-6,children={
    {kind="slot",id="focus",size="50%"},{kind="auto",size="1fr"}
}}}
local serialized=model.serialize(spec)
assert(model.serialize(json.decode(serialized))==serialized)
local numeric={version=1,root={kind="slot",id="a",size=1e-10}}
assert(model.serialize(json.decode(model.serialize(numeric)))==model.serialize(numeric))
for _,bad in ipairs({'{"a":1,"a":2}','{"a":01}','{"a":1,}','[]x','{"a":1e999}','{"a":true}','{"a":"\\u0061"}'}) do
    assert(not pcall(json.decode,bad),bad)
end
assert(not pcall(json.decode,string.rep("[",100)..string.rep("]",100)))
local area={x=0,y=0,w=1000,h=600}
local state=reducer.sync(model.instance("primary:1"),{"a","b"},area)
state.slots=geometry.plan(spec.root,area,state.occupancy,state.windows).slots
local preview=drag.preview(state,"a","focus","replace")
local resized=reducer.sync(state,{"a","b"},{x=0,y=0,w=900,h=600})
assert(not pcall(drag.commit,resized,preview))
assert(not pcall(drag.commit,model.instance("secondary:1"),preview))
local committed=drag.commit(state,preview)
assert(#committed.occupancy.focus==1 and not state.occupancy.focus)
local closed=reducer.sync(committed,{"b"},area)
assert(#closed.occupancy.focus==0 and #committed.occupancy.focus==1)
assert(reducer.sync(closed,{"b"},area).revision==closed.revision)
-- Randomized sequences: churn, resizing and assignments; plan remains valid.
math.randomseed(742)
local live={}
state=model.instance("primary:2")
for step=1,1500 do
    local id=tostring(math.random(1,12))
    if live[id] then live[id]=nil else live[id]=true end
    local ids={}
    for w in pairs(live) do ids[#ids+1]=w end
    area={x=0,y=0,w=math.random(600,2000),h=600}
    state=reducer.sync(state,ids,area)
    local plan=geometry.plan(spec.root,area,state.occupancy,state.windows)
    state.slots=plan.slots
    if #ids>0 and step%3==0 then
        local candidate=drag.preview(state,ids[1],"focus",step%2==0 and "replace" or "share")
        state=drag.commit(state,candidate)
        state=reducer.sync(state,ids,area)
        plan=geometry.plan(spec.root,area,state.occupancy,state.windows)
    end
    local count=0
    for w,b in pairs(plan.windows) do
        assert(live[w] and b.w>0 and b.h>0)
        count=count+1
    end
    assert(count==#ids)
    assert(model.serialize(spec)==serialized)
end
print("serialization and reactive state sequences passed")
