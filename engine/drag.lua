-- Preview is pure; commit uses an explicit revision token.
local M={}
local function copy(occupancy)
    local out={}
    for slot,ids in pairs(occupancy) do
        out[slot]={}
        for i,id in ipairs(ids) do out[slot][i]=id end
    end
    return out
end
function M.hit(slots,x,y)
    for id,b in pairs(slots) do
        if x>=b.x and x<b.x+b.w and y>=b.y and y<b.y+b.h then return id end
    end
end
function M.preview(state,window,slot,mode)
    assert(state.slots[slot],"unknown slot")
    assert(mode=="replace" or mode=="share","unknown drop mode")
    local exists=false
    for _,id in ipairs(state.windows) do if id==window then exists=true end end
    assert(exists,"unknown window")
    local next=copy(state.occupancy)
    local source
    for key,ids in pairs(next) do
        for i=#ids,1,-1 do if ids[i]==window then source=key; table.remove(ids,i) end end
    end
    local dest=next[slot] or {}
    if mode=="replace" and source~=slot then
        -- Displaced occupants become residual, never closed or floated.
        dest={}
    end
    dest[#dest+1]=window
    next[slot]=dest
    return {workspace=state.workspace,revision=state.revision,occupancy=next,window=window,slot=slot,mode=mode}
end
function M.commit(state,preview)
    assert(state.workspace==preview.workspace,"wrong workspace")
    assert(state.revision==preview.revision,"stale preview")
    local verified=M.preview(state,preview.window,preview.slot,preview.mode)
    return {workspace=state.workspace,revision=state.revision+1,occupancy=copy(verified.occupancy),windows=state.windows,slots=state.slots,area=state.area}
end
return M
