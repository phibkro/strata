-- Versioned layout intent, independent of live window identities.
local M = {}
local function finite(v)
    return type(v) == "number" and v == v and math.abs(v) < math.huge
end
local function fields(t, allowed)
    assert(type(t) == "table", "expected object")
    for k in pairs(t) do assert(allowed[k], "unknown field: " .. tostring(k)) end
end
local function array(t)
    assert(type(t) == "table", "expected array")
    local n = #t
    for k in pairs(t) do
        assert(type(k) == "number" and k % 1 == 0 and k >= 1 and k <= n, "invalid array")
    end
    return n
end
local function dimension(v)
    if type(v) == "number" then
        assert(finite(v) and v >= 0, "invalid size")
        return v
    end
    assert(type(v) == "string", "invalid size")
    local n, u = v:match("^(%d+%.?%d*)(px)$")
    if not n then n, u = v:match("^(%d+%.?%d*)(fr)$") end
    if not n then n, u = v:match("^(%d+%.?%d*)(%%)$") end
    n = tonumber(n)
    assert(finite(n) and n >= 0 and (u ~= "fr" or n > 0), "invalid dimension")
    return v
end
function M.normalize(spec)
    fields(spec, {version=true,root=true})
    assert(spec.version == 1, "unsupported layout schema version")
    local ids, residual, count = {}, false, 0
    local function node(t, depth)
        count = count + 1
        assert(depth <= 16 and count <= 256, "layout complexity limit")
        assert(type(t) == "table", "expected node")
        local kind = t.kind
        local out = {kind=kind}
        if t.size ~= nil then out.size = dimension(t.size) end
        for _,key in ipairs({"min","max"}) do
            if t[key]~=nil then
                local v=dimension(t[key])
                assert(type(v)=="number" or not v:match("fr$"),"fractional bound")
                out[key]=v
            end
        end
        if t.gap ~= nil then
            assert(finite(t.gap) and t.gap >= 0, "invalid gap")
            out.gap = t.gap
        end
        if kind == "row" or kind == "column" then
            fields(t,{kind=true,size=true,min=true,max=true,gap=true,children=true})
            local n = array(t.children)
            assert(n >= 1 and n <= 64, "invalid child count")
            out.children = {}
            for i = 1,n do out.children[i] = node(t.children[i],depth+1) end
        elseif kind == "slot" or kind == "auto" then
            fields(t,{kind=true,size=true,min=true,max=true,gap=true,axis=true,id=kind=="slot"})
            assert(t.axis == nil or t.axis == "row" or t.axis == "column", "invalid axis")
            out.axis = t.axis or "column"
            if kind == "slot" then
                assert(type(t.id)=="string" and #t.id<=64 and t.id:match("^[%w_-]+$") and not ids[t.id],"invalid or duplicate slot")
                ids[t.id]=true
                out.id=t.id
            else
                assert(not residual,"multiple residual regions")
                residual=true
            end
        else error("unknown node kind") end
        return out
    end
    return {version=1,root=node(spec.root,1)}
end
-- Stable JSON representation of this deliberately small schema.
local function encode(v)
    if type(v)=="string" then
        -- Schema strings are restricted to identifiers, dimensions and enum values.
        assert(not v:find('[%z\1-\31"\\]'), "invalid schema string")
        return '"'..v..'"'
    elseif type(v)=="number" then
        assert(finite(v),"non-finite number")
        return string.format("%.17g",v)
    end
    local parts={}
    if #v>0 then
        for i,x in ipairs(v) do parts[i]=encode(x) end
        return "["..table.concat(parts,",").."]"
    end
    local keys={}
    for k in pairs(v) do keys[#keys+1]=k end
    table.sort(keys)
    for _,k in ipairs(keys) do parts[#parts+1]=encode(k)..":"..encode(v[k]) end
    return "{"..table.concat(parts,",").."}"
end
function M.serialize(spec) return encode(M.normalize(spec)) end
function M.workspace(kind,id)
    assert(kind=="primary" or kind=="secondary","invalid workspace kind")
    assert(type(id)=="string" and id~="" and #id<=128,"invalid workspace identity")
    return kind..":"..id
end
function M.instance(key)
    assert(type(key)=="string" and (key:match("^primary:.+") or key:match("^secondary:.+")),"invalid workspace")
    return {workspace=key,revision=0,windows={},occupancy={},slots={}}
end
return M
