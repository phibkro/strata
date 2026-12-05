-- Pure transitions over a workspace's runtime state, never saved layout intent.
local M={}
local function copy(s)
    local out={workspace=s.workspace,revision=s.revision,windows={},occupancy={},slots={}}
    for i,id in ipairs(s.windows) do out.windows[i]=id end
    for slot,ids in pairs(s.occupancy) do
        out.occupancy[slot]={}
        for i,id in ipairs(ids) do out.occupancy[slot][i]=id end
    end
    for slot,b in pairs(s.slots) do
        out.slots[slot]={x=b.x,y=b.y,w=b.w,h=b.h}
    end
    if s.area then out.area={x=s.area.x,y=s.area.y,w=s.area.w,h=s.area.h} end
    return out
end
function M.sync(state,windows,area)
    local next=copy(state)
    local available={}
    next.windows={}
    for i,id in ipairs(windows) do
        assert(type(id)=="string" and not available[id],"invalid window set")
        available[id]=true
        next.windows[i]=id
    end
    table.sort(next.windows)
    local changed=#next.windows~=#state.windows
    for i,id in ipairs(next.windows) do if id~=state.windows[i] then changed=true end end
    for _,ids in pairs(next.occupancy) do
        for i=#ids,1,-1 do
            if not available[ids[i]] then table.remove(ids,i); changed=true end
        end
    end
    if not state.area then changed=true end
    for _,key in ipairs({"x","y","w","h"}) do
        if not state.area or state.area[key]~=area[key] then changed=true end
    end
    next.area={x=area.x,y=area.y,w=area.w,h=area.h}
    if changed then next.revision=next.revision+1; next.slots={} end
    return next
end
function M.clear(state)
    local next=copy(state)
    next.occupancy={}
    next.revision=next.revision+1
    return next
end
return M
