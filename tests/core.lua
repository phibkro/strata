local install = assert(loadfile(arg[1]))()
local function mock()
    local bindings, config = {}, {}
    local function action(name)
        return function(value) return {name=name,value=value} end
    end
    local hl = {
        bind=function(key, a) assert(not bindings[key], "duplicate binding "..key); bindings[key]=a end,
        config=function(c) config[#config+1]=c end,
        dsp={focus=action("focus"), exec_cmd=action("exec"), layout=action("layout"),
             workspace={toggle_special=action("special")},
             window={move=action("move"), float=action("float"), drag=action("drag"), resize=action("resize")}}
    }
    return hl, bindings, config
end
local hl,b,c=mock()
install(hl)
assert(b["SUPER + CTRL + 9"].value.workspace == 9)
local names={"music","comms","notes","terminal","system","files"}
for i,name in ipairs(names) do
    assert(b["SUPER + "..i].value == name)
    assert(b["SUPER + SHIFT + "..i].value.workspace == "special:"..name)
    assert(b["SUPER + SHIFT + "..i].value.silent)
end
assert(b["SUPER + V"].name=="float")
assert(b["SUPER + R"].value=="tile-ratio")
assert(not b["SUPER + RETURN"])
assert(#c==1)
hl,b,c=mock()
install(hl,{primary_count=0,tags={},layout=false,mouse=false,resize=false,floating_bind=false})
assert(next(b)==nil and #c==0)
hl,b=mock()
install(hl,{primary_count=2,tags={"custom"},mod="ALT",resize_bind="ALT + X",grid=true})
assert(b["ALT + CTRL + 2"] and not b["ALT + CTRL + 3"])
assert(b["ALT + 1"].value=="custom" and b["ALT + X"].name=="exec")
assert(b["ALT + SHIFT + R"].value=="hypr-layout-menu")
for _, opts in ipairs({{primary_count=10},{primary_count=-1},{tags={"a","a"}},{tags={'a"b'}}}) do
    hl=mock()
    assert(not pcall(install,hl,opts))
end
print("workspace binding integration passed")
