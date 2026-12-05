local layout=dofile(arg[1])
local seed=tonumber(os.getenv("STRATA_SEED")) or 4172026
math.randomseed(seed)
print("geometry property seed: "..seed)
local function near(a,b)
    assert(math.abs(a-b)<1e-6, string.format("%s != %s",a,b))
end
local function geometry(g, a)
    local boxes=layout.boxes(g,a)
    local total=0
    assert(#boxes==#g.areas)
    for i,b in ipairs(boxes) do
        assert(b.w>0 and b.h>0)
        assert(b.x>=a.x-1e-7 and b.y>=a.y-1e-7)
        assert(b.x+b.w<=a.x+a.w+1e-7 and b.y+b.h<=a.y+a.h+1e-7)
        total=total+b.w*b.h
        for j=i+1,#boxes do
            local d=boxes[j]
            local w=math.min(b.x+b.w,d.x+d.w)-math.max(b.x,d.x)
            local h=math.min(b.y+b.h,d.y+d.h)-math.max(b.y,d.y)
            assert(w<1e-7 or h<1e-7,"overlap")
        end
    end
    near(total,a.w*a.h)
    return boxes
end
for trial=1,1500 do
    local n=math.random(1,64)
    local weights,scaled={},{}
    for i=1,n do
        weights[i]=math.random(1,100)
        scaled[i]=weights[i]*3
    end
    local g=assert(layout.parse(table.concat(weights," ")))
    local h=assert(layout.parse(table.concat(scaled," ")))
    local a={x=math.random(-1000,1000),y=math.random(-1000,1000),w=math.random(100,4000),h=math.random(100,2000)}
    local b=geometry(g,a)
    local c=geometry(h,a)
    assert(layout.validate_arity(g,n))
    assert(not layout.validate_arity(g,n+1))
    for i=1,n do near(b[i].x,c[i].x); near(b[i].w,c[i].w) end
    local k=math.random(1,64)
    local expanded={}
    for i=1,k do expanded[i]="2" end
    local repeated=assert(layout.parse("repeat(2,"..k..")"))
    assert(table.concat(repeated.columns," ")==table.concat(expanded," "))
end
-- Rectangular partitions generated as independently weighted row strips.
for trial=1,400 do
    local rows,cols=math.random(2,8),math.random(1,8)
    local expr, rw,cw={}, {}, {}
    for i=1,rows do
        local cells={}
        for j=1,cols do cells[j]="r"..i end
        expr[i]=table.concat(cells," ")
        rw[i]=math.random(1,20)
    end
    for j=1,cols do cw[j]=math.random(1,20) end
    geometry(assert(layout.parse(table.concat(expr,";"),{rows=table.concat(rw," "),columns=table.concat(cw," ")})),{x=-50,y=12,w=1234,h=567})
end
print("1900 generated geometry cases passed")
