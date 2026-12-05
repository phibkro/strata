-- Bounded JSON decoder for the restricted version-1 layout schema.
-- Accepts JSON objects, arrays, strings and numbers. Other JSON values are
-- not part of this schema. Does not evaluate source code.
local M = {}
function M.decode(source)
    assert(type(source) == "string" and #source <= 65536, "invalid JSON input size")
    local i, nodes = 1, 0
    local function space()
        while source:sub(i,i):match("[ \t\r\n]") do i = i + 1 end
    end
    local function take(c)
        space()
        assert(source:sub(i,i) == c, "expected " .. c .. " at " .. i)
        i = i + 1
    end
    local function string_value()
        take('"')
        local start = i
        while i <= #source do
            local c = source:sub(i,i)
            if c == '"' then
                local value = source:sub(start,i-1)
                i = i+1
                return value
            end
            -- Schema strings cannot contain escape sequences, even when valid
            -- in unrestricted JSON. Canonical serialization never emits them.
            assert(c ~= '\\' and c:byte() >= 32, "unsupported string escape")
            i = i+1
        end
        error("unterminated JSON string")
    end
    local function number_value()
        local start = i
        if source:sub(i,i) == "-" then i=i+1 end
        local function digits()
            local first=i
            while source:sub(i,i):match("%d") do i=i+1 end
            assert(i>first,"expected digit")
        end
        if source:sub(i,i) == "0" then i=i+1 else digits() end
        if source:sub(i,i) == "." then i=i+1; digits() end
        if source:sub(i,i):match("[eE]") then
            i=i+1
            if source:sub(i,i):match("[+-]") then i=i+1 end
            digits()
        end
        local value=tonumber(source:sub(start,i-1))
        assert(value and value==value and math.abs(value)<math.huge,"invalid number")
        return value
    end
    local function value(depth)
        nodes=nodes+1
        assert(depth<=40 and nodes<=4096,"JSON complexity limit")
        space()
        local c=source:sub(i,i)
        if c=='"' then return string_value() end
        if c=="{" then
            i=i+1
            local out={}
            space()
            if source:sub(i,i)=="}" then i=i+1; return out end
            while true do
                local key=string_value()
                assert(out[key]==nil,"duplicate JSON key")
                take(":")
                out[key]=value(depth+1)
                space()
                if source:sub(i,i)=="}" then i=i+1; return out end
                take(",")
            end
        elseif c=="[" then
            i=i+1
            local out={}
            space()
            if source:sub(i,i)=="]" then i=i+1; return out end
            while true do
                out[#out+1]=value(depth+1)
                space()
                if source:sub(i,i)=="]" then i=i+1; return out end
                take(",")
            end
        elseif c=="-" or c:match("%d") then
            return number_value()
        end
        error("unsupported JSON value at "..i)
    end
    local result=value(1)
    space()
    assert(i>#source,"trailing JSON input")
    return result
end
return M
