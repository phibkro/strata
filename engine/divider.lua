-- Edit adjacent tracks without changing the remaining siblings.
-- First slice uses hard percentages of the parent's available track space.
-- Every candidate is normalized and solved before being returned.
local M={}
function M.new(model,geometry)
    local api={}
    function api.preview(spec,state,id,delta)
        assert(type(delta)=="number" and delta==delta and math.abs(delta)<math.huge,"invalid divider delta")
        local before=geometry.plan(spec.root,state.area,state.occupancy,state.windows)
        local d=assert(before.dividers[id],"unknown divider")
        local room=d.span-d.gap*(d.count-1)
        assert(room>0 and d.left+delta>0 and d.right-delta>0,"divider out of range")
        local candidate=model.normalize(spec)
        local parent=candidate.root
        for index in d.path:gmatch("_(%d+)") do parent=parent.children[tonumber(index)] end
        -- Freeze sibling proportions at the currently solved geometry. This preserves
        -- their visible positions while making the resulting template scale with its area.
        local widths={}
        for i=1,d.count-1 do
            local info=before.dividers[d.path.."_d"..i]
            widths[i]=info.left
            widths[i+1]=info.right
        end
        widths[d.index]=widths[d.index]+delta
        widths[d.index+1]=widths[d.index+1]-delta
        for i,child in ipairs(parent.children) do
            child.size=string.format("%.12f%%",widths[i]/room*100)
        end
        candidate=model.normalize(candidate)
        local projected=geometry.plan(candidate.root,state.area,state.occupancy,state.windows)
        return {workspace=state.workspace,revision=state.revision,spec=candidate,geometry=projected}
    end
    return api
end
return M
