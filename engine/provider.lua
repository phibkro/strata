-- Opt-in Hyprland backend for a reserved slot + residual auto layout.
return function(hl, root, options)
    options=options or {}
    local geometry=dofile(root.."/geometry.lua")
    local drag=dofile(root.."/drag.lua")
    local model=dofile(root.."/model.lua")
    local json=dofile(root.."/json.lua")
    local reducer=dofile(root.."/reducer.lua")
    local interaction=dofile(root.."/interaction.lua").new(drag,geometry)
    local divider=dofile(root.."/divider.lua").new(model,geometry)
    local states,history={},{}
    local sessions={}
    local serial=0
    local drop_results={}
    local default_tree={kind="row",gap=0,children={
        {kind="slot",id="focus",size="50%",axis="column"},
        {kind="auto",axis="column",size="1fr"},
    }}
    local supplied=options.spec
    if options.spec_path then
        assert(not supplied and not options.tree,"choose one specification source")
        local f=assert(io.open(options.spec_path,"rb"))
        local bytes=f:read(65537)
        f:close()
        supplied=json.decode(bytes)
    end
    local spec=model.normalize(supplied or {version=1,root=options.tree or default_tree})
    local specs={}
    local function workspace_key(ws)
        local name=tostring(ws.name)
        if ws.special then return model.workspace("secondary",name:gsub("^special:","")) end
        return model.workspace("primary",name)
    end
    local function identity(target)
        local w=target.window
        if not w then return nil end
        local id=w.stable_id
        if id==nil or tostring(id)=="" or tostring(id)=="0" then id=w.address end
        if id==nil then return nil end
        return tostring(id)
    end
    local function state(ctx)
        local first=ctx.targets[1]
        local w=first and first.window
        local ws=w and w.workspace
        if not ws then return nil end
        local key=workspace_key(ws)
        local s=states[key]
        if not s then s=model.instance(key); states[key]=s end
        local ids,by={},{}
        for _,t in ipairs(ctx.targets) do
            local id=identity(t)
            if not id or by[id] then return nil end
            ids[#ids+1]=id; by[id]=t
        end
        s=reducer.sync(s,ids,ctx.area)
        states[key]=s
        return s,by
    end
    local function active_context()
        local monitor=assert(hl.get_active_monitor(),"no monitor")
        local ws=assert(hl.get_active_special_workspace(monitor) or hl.get_active_workspace(monitor),"no workspace")
        local key=workspace_key(ws)
        assert(specs[key],"no semantic template active")
        return key,assert(states[key],"no tiled layout available")
    end
    local function plan(ctx,s)
        return geometry.plan((specs[s.workspace] or spec).root,ctx.area,s.occupancy,s.windows)
    end
    local function fallback(ctx)
        local n=#ctx.targets
        for i,t in ipairs(ctx.targets) do
            t:place({x=ctx.area.x+ctx.area.w*(i-1)/n,y=ctx.area.y,w=ctx.area.w/n,h=ctx.area.h})
        end
    end
    local function place(by,p)
        for id,b in pairs(p.windows) do by[id]:place(b) end
    end
    local methods={
        recalculate=function(ctx)
            if #ctx.targets==0 then return end
            local s,by=state(ctx)
            if not s then fallback(ctx); return end
            local ok,p=pcall(plan,ctx,s)
            if not ok then fallback(ctx); return end
            s.slots=p.slots
            place(by,p)
        end,
        layout_msg=function(ctx,msg)
            local s,by=state(ctx)
            if not s then return "strata: missing window identity" end
            local command,slot,mode=msg:match("^(%S+)%s*(%S*)%s*(%S*)$")
            local current_spec=specs[s.workspace] or spec
            local tree=current_spec.root
            local candidate=current_spec
            local ok,next,projected=pcall(function()
                if command=="drop" then
                    local session=assert(sessions[slot],"unknown session")
                    assert(session.preview and session.workspace==s.workspace,"no valid preview")
                    return interaction.drop(s,session,tree,session.preview.token.slot,session.preview.token.mode)
                end
                if command=="resize" then
                    local session=assert(sessions[slot],"unknown session")
                    assert(session.workspace==s.workspace and session.revision==s.revision,"stale resize")
                    local edit=assert(session.resize,"no valid resize preview")
                    local validated=divider.preview(current_spec,s,edit.id,edit.delta)
                    candidate=validated.spec
                    local next=reducer.sync(s,s.windows,s.area)
                    next.revision=s.revision+1
                    return next,validated.geometry
                end
                if command=="undo" then
                    local previous=assert(history[s.workspace],"nothing to undo")
                    candidate=previous.spec
                    return interaction.undo(s,previous.state,candidate.root)
                end
                if command=="clear" then
                    local cleared=reducer.clear(s)
                    return cleared,plan(ctx,cleared)
                end
                assert(command=="assign","use assign SLOT replace|share, clear or undo")
                local focused=hl.get_active_window()
                local active
                for _,t in ipairs(ctx.targets) do
                    if focused and t.window and tostring(t.window.stable_id)==tostring(focused.stable_id) then
                        active=identity(t); break
                    end
                end
                assert(active,"no active target")
                s.slots=plan(ctx,s).slots
                return interaction.drop(s,interaction.begin(s,active),tree,slot,mode=="" and "replace" or mode)
            end)
            if not ok then
                if command=="drop" or command=="resize" then drop_results[slot]={error=tostring(next)} end
                return tostring(next)
            end
            next.slots=projected.slots
            place(by,projected)
            history[s.workspace]=command~="undo" and {state=s,spec=current_spec} or nil
            specs[s.workspace]=candidate
            states[s.workspace]=next
            if command=="drop" or command=="resize" then
                sessions[slot]=nil
                drop_results[slot]={geometry=projected}
            end
            return true
        end,
    }
    local function encode(v)
        if type(v)=="string" then
            assert(not v:find('[%z\1-\31"\\]'),"unsupported IPC string")
            return '"'..v..'"'
        end
        if type(v)=="number" then return string.format("%.17g",v) end
        local parts={}
        for k,x in pairs(v) do
            parts[#parts+1]=encode(tostring(k))..":"..encode(x)
        end
        table.sort(parts)
        return "{"..table.concat(parts,",").."}"
    end
    _G.strata_interaction_begin=function(requested)
        local key,s=active_context()
        local id=requested
        if not id then
            local focused=assert(hl.get_active_window(),"no focused window")
            id=assert(identity({window=focused}),"no window identity")
        end
        local session=interaction.begin(s,id)
        serial=serial+1
        local token=tostring(serial)
        sessions={}
        sessions[token]=session
        return encode({token=token,workspace=key,window=id,area={x=s.area.x,y=s.area.y,w=s.area.w,h=s.area.h},slots=s.slots,
            windows=geometry.plan(specs[key].root,s.area,s.occupancy,s.windows).windows,
            dividers=geometry.plan(specs[key].root,s.area,s.occupancy,s.windows).dividers})
    end
    _G.strata_interaction_preview=function(token,slot,mode)
        local session=assert(sessions[token],"unknown session")
        session.preview=nil
        session.resize=nil
        local key,s=active_context()
        assert(key==session.workspace,"workspace changed")
        local preview=interaction.preview(s,session,specs[key].root,slot,mode)
        session.preview=preview
        return encode({slot=slot,mode=mode,windows=preview.geometry.windows,slots=preview.geometry.slots})
    end
    _G.strata_interaction_drop=function(token)
        local session=assert(sessions[token],"unknown session")
        local key,s=active_context()
        assert(session.workspace==key and session.revision==s.revision,"stale interaction")
        assert(session.preview,"no valid preview")
        drop_results[token]=nil
        hl.dispatch(hl.dsp.layout("drop "..token))
        local result=drop_results[token]
        drop_results[token]=nil
        assert(result,"layout did not acknowledge drop")
        assert(not result.error,result.error)
        return encode(result.geometry)
    end
    _G.strata_resize_preview=function(token,id,delta)
        local session=assert(sessions[token],"unknown session")
        session.resize=nil
        session.preview=nil
        local key,s=active_context()
        assert(key==session.workspace and s.revision==session.revision,"stale resize")
        assert(type(delta)=="string" and delta:match("^%-?%d+$"),"expected integer logical pixels")
        delta=tonumber(delta)
        local edit=divider.preview(specs[key],s,id,delta)
        session.resize={id=id,delta=delta}
        return encode(edit.geometry)
    end
    _G.strata_resize_commit=function(token)
        local session=assert(sessions[token],"unknown session")
        local key,s=active_context()
        assert(key==session.workspace and s.revision==session.revision,"stale resize")
        assert(session.resize,"no valid resize preview")
        drop_results[token]=nil
        hl.dispatch(hl.dsp.layout("resize "..token))
        local result=drop_results[token]
        drop_results[token]=nil
        assert(result,"layout did not acknowledge resize")
        assert(not result.error,result.error)
        return encode(result.geometry)
    end
    _G.strata_interaction_cancel=function(token)
        sessions[token]=nil
        return "ok"
    end
    -- hyprctl eval acknowledges execution, not Lua return values.
    -- Replies are written to a caller-created private runtime directory.
    _G.strata_interaction_rpc=function(request,operation,a,b,c)
        assert(type(request)=="string" and request:match("^[a-f0-9]+$") and #request==32,"invalid request")
        local runtime=assert(os.getenv("XDG_RUNTIME_DIR"),"no runtime directory")
        local path=runtime.."/strata-rpc-"..request.."/reply"
        local methods_by_name={begin=_G.strata_interaction_begin,preview=_G.strata_interaction_preview,drop=_G.strata_interaction_drop,resize_preview=_G.strata_resize_preview,resize_commit=_G.strata_resize_commit,cancel=_G.strata_interaction_cancel}
        local ok,result=pcall(function()
            return assert(methods_by_name[operation],"unknown operation")(a,b,c)
        end)
        local f=assert(io.open(path,"w"))
        f:write(ok and "ok\n" or "error\n",tostring(result))
        f:close()
    end
    _G.strata_apply_spec_hex=function(expected,encoded)
        assert(type(encoded)=="string" and #encoded<=131072 and #encoded%2==0 and not encoded:find("[^0-9a-fA-F]"),"invalid hex")
        local monitor=assert(hl.get_active_monitor(),"no active monitor")
        local ws=assert(hl.get_active_special_workspace(monitor) or hl.get_active_workspace(monitor),"no workspace")
        local key=workspace_key(ws)
        assert(expected==key,"workspace changed")
        local candidate=model.normalize(json.decode((encoded:gsub("..",function(pair)
            return string.char(tonumber(pair,16))
        end))))
        local selector=ws.config_name
        if type(selector)~="string" or selector=="" then
            selector=ws.special and ("special:"..tostring(ws.name):gsub("^special:",""))
                or (ws.id>0 and tostring(ws.id) or "name:"..tostring(ws.name))
        end
        local old=specs[key]
        local old_state=states[key]
        specs[key]=candidate
        if old_state then states[key]=reducer.clear(old_state) end
        local ok,err=pcall(hl.workspace_rule,{workspace=selector,layout="lua:rice"})
        if not ok then specs[key]=old; states[key]=old_state; error(err) end
        history[key]=nil
        sessions={}
        return "ok"
    end
    if not _G.strata_rice_registered then hl.layout.register("rice",methods) end
    _G.strata_semantic_methods=methods
    _G.strata_semantic_selected=function(ws) return specs[workspace_key(ws)]~=nil end
    _G.strata_semantic_reset=function(ws) specs[workspace_key(ws)]=nil; states[workspace_key(ws)]=nil; history[workspace_key(ws)]=nil; sessions={} end
    hl.on("workspace.removed",function(ws)
        states[workspace_key(ws)]=nil
        history[workspace_key(ws)]=nil
        sessions={}
    end)
end
