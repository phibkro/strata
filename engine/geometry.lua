-- Pure recursive layout planner. Geometry is logical, independent of compositor.
local M = {}
local function finite(x) return type(x)=="number" and x==x and math.abs(x)<math.huge end
local function number(x) assert(finite(x) and x>=0, "invalid size"); return x end
local function size(s, extent)
    if type(s)=="number" then return number(s),0 end
    assert(type(s)=="string", "invalid track")
    local n,u=s:match("^(%d+%.?%d*)(%a+)$")
    if not n then n=s:match("^(%d+%.?%d*)%%$"); u="%" end
    n=number(tonumber(n))
    if u=="px" then return n,0 end
    if u=="%" then return extent*n/100,0 end
    if u=="fr" then assert(n>0,"zero fraction"); return 0,n end
    error("unknown unit")
end
-- Bounded tracks: fixed bases are hard by default; fractional tracks
-- distribute remaining room by weighted water filling with hard bounds.
function M.tracks(spec,extent,gap)
    number(extent); number(gap)
    assert(#spec>0 and #spec<=64,"track count")
    local room=extent-gap*(#spec-1)
    assert(room>=0,"gaps exceed extent")
    local out,weights,limits={}, {}, {}
    local used=0
    for i,s in ipairs(spec) do
        local track=type(s)=="table" and s or {size=s}
        local v,w=size(track.size,room)
        local function bound(b,default)
            if b==nil then return default end
            local n,f=size(b,room)
            assert(f==0,"fractional bound")
            return n
        end
        local lo=bound(track.min,0)
        local hi=bound(track.max,math.huge)
        assert(lo<=hi,"inconsistent bounds")
        if w==0 then
            assert(v>=lo and v<=hi,"fixed track violates bounds")
            out[i]=v
        else
            out[i]=lo
        end
        weights[i]=w
        limits[i]=hi
        used=used+out[i]
    end
    assert(used<=room+1e-7,"infeasible minimum sizes")
    local rest=math.max(0,room-used)
    -- Allocate only incremental free space above minima. A saturated
    -- track is removed from the next distribution pass.
    for _=1,#spec+1 do
        if rest<=1e-7 then break end
        local total=0
        for i,w in ipairs(weights) do
            if out[i]<limits[i] then total=total+w end
        end
        if total==0 then break end
        local allocated=0
        for i,w in ipairs(weights) do
            if w>0 and out[i]<limits[i] then
                local delta=math.min(rest*w/total,limits[i]-out[i])
                out[i]=out[i]+delta
                allocated=allocated+delta
            end
        end
        if allocated<=1e-9 then break end
        rest=math.max(0,rest-allocated)
    end
    return out
end
local function box(x,y,w,h) return {x=x,y=y,w=w,h=h} end
local function split(area,axis,spec,gap)
    local horizontal=axis=="row"
    local lengths=M.tracks(spec,horizontal and area.w or area.h,gap)
    local offset=0; local result={}
    for i,length in ipairs(lengths) do
        result[i]=horizontal and box(area.x+offset,area.y,length,area.h)
            or box(area.x,area.y+offset,area.w,length)
        offset=offset+length+gap
    end
    return result
end
function M.plan(tree,area,occupancy,windows)
    assert(finite(area.x) and finite(area.y),"invalid origin")
    number(area.w); number(area.h)
    assert(type(tree)=="table","missing tree")
    local slots,placements,seen,available,claimed={}, {}, {}, {}, {}
    local dividers={}
    assert(#windows<=256,"window limit")
    for _,id in ipairs(windows) do assert(type(id)=="string" and not available[id],"duplicate window"); available[id]=true end
    local residual=false; local nodes=0
    local function scan(node,depth)
        nodes=nodes+1; assert(depth<=16 and nodes<=256,"tree limit")
        if node.kind=="slot" then
            assert(type(node.id)=="string" and node.id:match("^[%w_-]+$") and not seen[node.id],"duplicate or invalid slot")
            seen[node.id]=true
            for _,id in ipairs(occupancy[node.id] or {}) do
                if available[id] then assert(not claimed[id],"duplicate assignment"); claimed[id]=true end
            end
        elseif node.kind=="auto" then
            assert(not residual,"only one residual region supported"); residual=true
        elseif node.kind=="row" or node.kind=="column" then
            assert(type(node.children)=="table" and #node.children>0,"empty container")
            for _,child in ipairs(node.children) do scan(child,depth+1) end
        else error("unknown node kind") end
    end
    scan(tree,1)
    for id in pairs(occupancy) do assert(seen[id],"unknown slot") end
    local remaining={}
    for _,id in ipairs(windows) do if not claimed[id] then remaining[#remaining+1]=id end end
    assert(residual or #remaining==0,"unassigned windows")
    local function place(ids,a,axis,gap)
        if #ids==0 then return end
        local specs={}
        for i=1,#ids do specs[i]="1fr" end
        local boxes=split(a,axis,specs,gap)
        for i,id in ipairs(ids) do
            assert(boxes[i].w>0 and boxes[i].h>0,"zero window extent")
            placements[id]=boxes[i]
        end
    end
    local function visit(node,a,path)
        local gap=node.gap or 0
        if node.kind=="slot" then
            slots[node.id]=a
            local ids={}
            for _,id in ipairs(occupancy[node.id] or {}) do if available[id] then ids[#ids+1]=id end end
            place(ids,a,node.axis or "column",gap)
        elseif node.kind=="auto" then place(remaining,a,node.axis or "column",gap)
        else
            local tracks={}
            for i,child in ipairs(node.children) do tracks[i]={size=child.size or "1fr",min=child.min,max=child.max} end
            local boxes=split(a,node.kind,tracks,gap)
            for i,child in ipairs(node.children) do
                visit(child,boxes[i],path.."_"..i)
                if i<#boxes then
                    local left,right=boxes[i],boxes[i+1]
                    local horizontal=node.kind=="row"
                    local id=path.."_d"..i
                    dividers[id]={path=path,index=i,axis=node.kind,
                        position=horizontal and (left.x+left.w+gap/2) or (left.y+left.h+gap/2),
                        start=horizontal and left.y or left.x,extent=horizontal and left.h or left.w,
                        left=horizontal and left.w or left.h,right=horizontal and right.w or right.h,
                        span=horizontal and a.w or a.h,gap=gap,count=#boxes}
                end
            end
        end
    end
    visit(tree,area,"root")
    return {slots=slots,windows=placements,dividers=dividers}
end
return M
