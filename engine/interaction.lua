-- Pure drag session. A preview is never a mutable runtime state.
local M={}
function M.new(drag,geometry)
    local api={}
    function api.begin(state,window)
        local found=false
        for _,id in ipairs(state.windows) do if id==window then found=true end end
        assert(found,"unknown window")
        return {workspace=state.workspace,revision=state.revision,window=window}
    end
    local function current(state,session)
        assert(state.workspace==session.workspace and state.revision==session.revision,"stale interaction")
    end
    function api.preview(state,session,tree,slot,mode)
        current(state,session)
        local token=drag.preview(state,session.window,slot,mode)
        return {token=token,geometry=geometry.plan(tree,state.area,token.occupancy,state.windows)}
    end
    function api.hover(state,session,tree,x,y,mode)
        current(state,session)
        local slot=drag.hit(state.slots,x,y)
        if not slot then return nil end
        return api.preview(state,session,tree,slot,mode)
    end
    function api.drop(state,session,tree,slot,mode)
        local preview=api.preview(state,session,tree,slot,mode)
        local next=drag.commit(state,preview.token)
        next.slots=preview.geometry.slots
        return next,preview.geometry
    end
    function api.undo(state,previous,tree)
        assert(state.workspace==previous.workspace and state.revision==previous.revision+1,"stale undo")
        local next={workspace=state.workspace,revision=state.revision+1,windows=state.windows,
            occupancy=previous.occupancy,area=state.area,slots={}}
        local plan=geometry.plan(tree,state.area,next.occupancy,next.windows)
        next.slots=plan.slots
        return next,plan
    end
    return api
end
return M
