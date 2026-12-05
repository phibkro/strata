local layout=dofile(arg[1])
local seed=tonumber(os.getenv("STRATA_SEED")) or 8152026
math.randomseed(seed)
print("parser fuzz seed: "..seed)
local corpus={"1 2 1","repeat(1,64)","a b; a c","a a; a b","",string.rep("9",4097),"0","repeat(1,0)"}
local function check(s)
    local ok,g,err=pcall(layout.parse,s)
    assert(ok,"parser crashed: "..string.format("%q",s).." "..tostring(g))
    if g then
        assert(#g.areas>=1 and #g.areas<=64)
        assert(#g.columns>=1 and #g.columns<=64 and #g.rows>=1 and #g.rows<=64)
        for _,track in ipairs({g.columns,g.rows}) do
            for _,w in ipairs(track) do assert(w>0 and w<=1000000) end
        end
        for _,b in ipairs(layout.boxes(g,{x=0,y=0,w=1920,h=1080})) do
            assert(b.w>=0 and b.h>=0 and b.w<=1920.000001 and b.h<=1080.000001)
        end
    else assert(type(err)=="string" and #err>0) end
end
for _,s in ipairs(corpus) do check(s) end
for i=1,20000 do
    local s=corpus[math.random(#corpus)]
    for j=1,math.random(1,5) do
        local at=math.random(1,#s+1)
        local byte=string.char(math.random(0,255))
        if math.random(2)==1 then s=s:sub(1,at-1)..byte..s:sub(at)
        else s=s:sub(1,at-1)..s:sub(at+1) end
    end
    check(s)
end
print("20000 mutation-based parser fuzz cases passed")
