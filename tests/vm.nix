{ pkgs }:
let
  packages = import ../nix/packages.nix { inherit pkgs; };
in pkgs.testers.runNixOSTest {
  name = "strata-hyprland";
  nodes.machine = { pkgs, ... }: {
    users.users.tester = { isNormalUser = true; uid = 1000; extraGroups = [ "video" "input" ]; };
    services.getty.autologinUser = "tester";
    hardware.graphics.enable = true;
    fonts.packages = [ pkgs.dejavu_fonts ];
    environment.systemPackages = [ pkgs.hyprland pkgs.foot pkgs.jq packages.strata ];
    environment.etc."strata-test/hypr/hyprland.lua".text = ''
      hl.config({ cursor = { no_hardware_cursors = true }, general = { gaps_out = 8 } })
      dofile("${../core/workspaces.lua}")(hl, { grid = true })
      dofile("${../layouts/rice.lua}")(hl, "${../layouts/layout.lua}", "dwindle")
      dofile("${../engine}/provider.lua")(hl, "${../engine}")
    '';
    virtualisation = {
      qemu.options = [ "-vga none" "-device virtio-gpu-pci" ];
      memorySize = 3072;
      cores = 2;
    };
  };
  testScript = ''
    import json, shlex
    start_all()
    machine.wait_for_unit("multi-user.target")
    machine.wait_until_tty_matches("1", "tester\\@machine")
    machine.send_chars("env XDG_CONFIG_HOME=/etc/strata-test LIBGL_ALWAYS_SOFTWARE=1 Hyprland > /tmp/hypr.log 2>&1\n")
    machine.wait_until_succeeds("ls /run/user/1000/hypr/*/.socket2.sock", timeout=180)
    sig = machine.succeed("ls /run/user/1000/hypr").strip()
    def cmd(s):
        return "su - tester -c " + shlex.quote(f"XDG_RUNTIME_DIR=/run/user/1000 HYPRLAND_INSTANCE_SIGNATURE={sig} " + s)
    def run(s):
        return machine.succeed(cmd(s))
    def wait(s):
        try:
            machine.wait_until_succeeds(cmd(s), timeout=90)
        except Exception:
            print(machine.execute("tail -100 /tmp/hypr.log")[1])
            print(machine.execute(cmd("hyprctl clients -j"))[1])
            print(machine.execute(cmd("hyprctl workspaces -j"))[1])
            print(machine.execute(cmd("hyprctl layouts -j"))[1])
            print(machine.execute(cmd("hyprctl configerrors"))[1])
            print(machine.execute(cmd("hyprctl rollinglog"))[1][-16000:])
            raise
    def dispatch(s):
        run("hyprctl dispatch " + shlex.quote(s))
    def check(query, expression):
        wait("hyprctl " + query + " -j | jq -e " + shlex.quote(expression))
    def active(primary, special):
        check("monitors", f'any(.[]; .focused and .activeWorkspace.name == "{primary}" and .specialWorkspace.name == "{special}")')
    with subtest("real compositor loads core"):
        check("monitors", "length >= 1")
        assert not run("hyprctl configerrors").strip()
        bindings = json.loads(run("hyprctl binds -j"))
        assert any(b.get("key","").upper()=="V" for b in bindings)
    with subtest("seed real clients into independent contexts"):
        dispatch('hl.dsp.focus({ workspace = 1 })')
        dispatch('hl.dsp.exec_cmd("foot --app-id=primary-a")')
        dispatch('hl.dsp.exec_cmd("foot --app-id=primary-b")')
        dispatch('hl.dsp.exec_cmd("foot --app-id=overlay-music", { workspace = "special:music silent" })')
        dispatch('hl.dsp.exec_cmd("foot --app-id=overlay-notes", { workspace = "special:notes silent" })')
        check("clients", 'length == 4')
        check("clients", '([.[] | select(.workspace.name == "1" and (.floating|not))] | length)==2')
    with subtest("overlay toggle and replacement preserve membership"):
        active("1","")
        run("layer-toggle music")
        active("1","special:music")
        run("layer-toggle music")
        active("1","")
        run("layer-toggle notes")
        active("1","special:notes")
        run("layer-cycle next")
        # Empty terminal may not be materialized; use direct toggle for seeded overlays.
        dispatch('hl.dsp.focus({ workspace = "special:music" })')
        active("1","special:music")
        check("clients", '([.[] | select(.workspace.name == "1")] | length)==2')
        run("layer-toggle music")
        active("1","")
    with subtest("floating is reversible"):
        dispatch('hl.dsp.window.float({ action = "toggle" })')
        check("activewindow", ".floating == true")
        dispatch('hl.dsp.window.float({ action = "toggle" })')
        check("activewindow", ".floating == false")
    with subtest("grid apply and reset on real windows"):
        run("hypr-layout '1 2'")
        check("workspaces", 'any(.[]; .name=="1" and .tiledLayout=="lua:rice")')
        check("clients", '([.[] | select(.workspace.name=="1") | .size[0]] | max) > 1.5 * ([.[] | select(.workspace.name=="1") | .size[0]] | min)')
        run("hypr-layout reset")
        check("workspaces", 'any(.[]; .name=="1" and .tiledLayout=="dwindle")')
    with subtest("primary switching preserves window membership"):
        dispatch('hl.dsp.focus({ workspace = 2 })')
        active("2","")
        dispatch('hl.dsp.focus({ workspace = 1 })')
        active("1","")
        check("clients", '([.[] | select(.workspace.name=="1")] | length)==2')
    def apply_semantic(key):
        spec = {"version":1,"root":{"kind":"row","children":[{"kind":"slot","id":"focus","size":"50%"},{"kind":"auto","size":"1fr"}]}}
        payload = json.dumps(spec, separators=(",",":")).encode().hex()
        result = run("hyprctl -r eval " + shlex.quote('_G.strata_apply_spec_hex("' + key + '","' + payload + '")'))
        assert result.strip() == "ok", result
    with subtest("experimental provider reserves an empty slot"):
        # Semantic layouts share the proven Lua provider registration.
        dispatch('hl.dsp.focus({ workspace = 3 })')
        dispatch('hl.dsp.exec_cmd("foot --app-id=slot-a")')
        dispatch('hl.dsp.exec_cmd("foot --app-id=slot-b")')
        check("clients", '([.[] | select(.workspace.name=="3")] | length)==2')
        apply_semantic("primary:3")
        check("workspaces", 'any(.[]; .name=="3" and .tiledLayout=="lua:rice")')
        check("clients", '([.[] | select(.workspace.name=="3") | .at[0]] | max) - ([.[] | select(.workspace.name=="3") | .at[0]] | min) < 8')
        check("clients", '([.[] | select(.workspace.name=="3") | .at[1]] | max) - ([.[] | select(.workspace.name=="3") | .at[1]] | min) > 50')
    with subtest("preview IPC is non-mutating"):
        before = json.loads(run("hyprctl clients -j"))
        selected = next(w["stableId"] for w in before if w["workspace"]["name"]=="3")
        raw = run("strata-interact rpc begin " + shlex.quote(selected))
        print("begin IPC:", repr(raw))
        session = json.loads(raw)
        assert session["workspace"] == "primary:3"
        token = session["token"]
        raw = run("strata-interact rpc preview " + shlex.quote(token) + " focus replace")
        print("preview IPC:", repr(raw))
        projected = json.loads(raw)
        assert projected["windows"][session["window"]]["x"] < session["windows"][session["window"]]["x"]
        after = json.loads(run("hyprctl clients -j"))
        assert {w["stableId"]:w["at"] for w in before} == {w["stableId"]:w["at"] for w in after}
        assert run("strata-interact rpc cancel " + shlex.quote(token)).strip() == "ok"
    with subtest("drop IPC commits projected geometry"):
        session = json.loads(run("strata-interact rpc begin " + shlex.quote(selected)))
        token = session["token"]
        projected = json.loads(run("strata-interact rpc preview " + shlex.quote(token) + " focus replace"))
        committed = json.loads(run("strata-interact rpc drop " + shlex.quote(token)))
        assert committed["windows"] == projected["windows"]
        check("clients", '([.[] | select(.workspace.name=="3") | .at[0]] | max) - ([.[] | select(.workspace.name=="3") | .at[0]] | min) > 50')
        other = next(w["stableId"] for w in json.loads(run("hyprctl clients -j")) if w["workspace"]["name"]=="3" and w["stableId"]!=selected)
        session = json.loads(run("strata-interact rpc begin " + shlex.quote(other)))
        token = session["token"]
        projected = json.loads(run("strata-interact rpc preview " + shlex.quote(token) + " focus share"))
        committed = json.loads(run("strata-interact rpc drop " + shlex.quote(token)))
        assert committed["windows"] == projected["windows"]
        check("clients", '([.[] | select(.workspace.name=="3") | .at[0]] | max) - ([.[] | select(.workspace.name=="3") | .at[0]] | min) < 8')
        dispatch('hl.dsp.layout("undo")')
        check("clients", '([.[] | select(.workspace.name=="3") | .at[0]] | max) - ([.[] | select(.workspace.name=="3") | .at[0]] | min) > 50')
    with subtest("native overlay maps without adding tiled clients and Escape cancels"):
        assert "introspection available" in run("strata-overlay --check-imports")
        before = json.loads(run("hyprctl clients -j"))
        # Launch from compositor so WAYLAND_DISPLAY is inherited.
        dispatch('hl.dsp.exec_cmd("strata-overlay >/tmp/strata-overlay.log 2>&1")')
        try:
            check("layers", '[.. | objects | select(.namespace? == "strata-preview")] | length == 1')
            machine.screenshot("strata-overlay")
            during = json.loads(run("hyprctl clients -j"))
            assert {w["stableId"]:w["at"] for w in before} == {w["stableId"]:w["at"] for w in during}
            machine.send_key("esc")
            check("layers", '[.. | objects | select(.namespace? == "strata-preview")] | length == 0')
            after = json.loads(run("hyprctl clients -j"))
            assert {w["stableId"]:w["at"] for w in before} == {w["stableId"]:w["at"] for w in after}
        except Exception:
            print(machine.execute("cat /tmp/strata-overlay.log")[1])
            raise
    with subtest("native overlay commits a pointer-selected slot in share mode"):
        # Re-establish empty focus slot; seed one occupant using the verified RPC.
        apply_semantic("primary:3")
        session = json.loads(run("strata-interact rpc begin " + shlex.quote(selected)))
        token = session["token"]
        run("strata-interact rpc preview " + shlex.quote(token) + " focus replace")
        run("strata-interact rpc drop " + shlex.quote(token))
        # Focus the other window by its application class, then capture its identity.
        others = [w for w in json.loads(run("hyprctl clients -j")) if w["workspace"]["name"]=="3" and w["stableId"]!=selected]
        assert len(others)==1
        other_class = others[0]["class"]
        run("hyprctl dispatch " + shlex.quote('hl.dsp.focus({ window = "class:' + other_class + '" })'))
        check("activewindow", '.class == ' + json.dumps(other_class))
        session = json.loads(run("strata-interact rpc begin"))
        assert session["window"]==others[0]["stableId"]
        box = session["slots"]["focus"]
        run("strata-interact rpc cancel " + shlex.quote(session["token"]))
        # Position the real compositor cursor before launching the modal surface.
        x, y = int(box["x"]+box["w"]/2), int(box["y"]+box["h"]/2)
        dispatch(f"hl.dsp.cursor.move({{ x = {x}, y = {y} }})")
        check("cursorpos", f".x == {x} and .y == {y}")
        dispatch('hl.dsp.exec_cmd("strata-overlay >/tmp/strata-overlay.log 2>&1")')
        try:
            check("layers", '[.. | objects | select(.namespace? == "strata-preview")] | length == 1')
            machine.send_key("tab")
            machine.screenshot("strata-share-preview")
            machine.send_monitor_command("mouse_button 1")
            machine.send_monitor_command("mouse_button 0")
            check("layers", '[.. | objects | select(.namespace? == "strata-preview")] | length == 0')
            check("clients", '([.[] | select(.workspace.name=="3") | .at[0]] | max) - ([.[] | select(.workspace.name=="3") | .at[0]] | min) < 8')
            check("clients", '([.[] | select(.workspace.name=="3") | .at[1]] | max) - ([.[] | select(.workspace.name=="3") | .at[1]] | min) > 50')
            check("clients", '([.[] | select(.workspace.name=="3")] | length)==2')
        except Exception:
            print(machine.execute("cat /tmp/strata-overlay.log")[1])
            raise
    with subtest("divider transaction preserves occupancy and undo restores constraints"):
        session = json.loads(run("strata-interact rpc begin " + shlex.quote(selected)))
        token = session["token"]
        before = session["windows"]
        d = session["dividers"]["root_d1"]
        preview = json.loads(run("strata-interact rpc resize_preview " + shlex.quote(token) + " root_d1 80"))
        assert abs(preview["dividers"]["root_d1"]["position"] - d["position"] - 80) < 0.001
        assert set(preview["windows"]) == set(before)
        assert all(abs(preview["windows"][k]["w"] - before[k]["w"] - 80) < 0.001 for k in before)
        committed = json.loads(run("strata-interact rpc resize_commit " + shlex.quote(token)))
        assert committed == preview
        expected = preview["windows"][selected]["w"]
        check("clients", 'all(.[] | select(.workspace.name=="3"); (.size[0] > ' + str(expected-32) + ' and .size[0] <= ' + str(expected+2) + '))')
        dispatch('hl.dsp.layout("undo")')
        restored = json.loads(run("strata-interact rpc begin " + shlex.quote(selected)))
        assert restored["windows"] == before
        assert restored["dividers"]["root_d1"] == d
        run("strata-interact rpc cancel " + shlex.quote(restored["token"]))
    with subtest("experimental provider keeps secondary state separate"):
        dispatch('hl.dsp.focus({ workspace = 1 })')
        run("layer-toggle music")
        active("1","special:music")
        apply_semantic("secondary:music")
        check("workspaces", 'any(.[]; .name=="special:music" and .tiledLayout=="lua:rice")')
        check("clients", '([.[] | select(.workspace.name=="special:music")] | length)==1')
        run("layer-toggle music")
        active("1","")
        check("clients", '([.[] | select(.workspace.name=="1")] | length)==2')
    with subtest("runtime activation via provider IPC"):
        dispatch('hl.dsp.focus({ workspace = 4 })')
        dispatch('hl.dsp.exec_cmd("foot --app-id=runtime-slot")')
        check("clients", '([.[] | select(.workspace.name=="4")] | length)==1')
        spec = {"version":1,"root":{"kind":"row","children":[{"kind":"slot","id":"focus","size":"50%"},{"kind":"auto","size":"1fr"}]}}
        payload = json.dumps(spec, separators=(",",":")).encode().hex()
        result = run("hyprctl -r eval " + shlex.quote('_G.strata_apply_spec_hex("primary:4","' + payload + '")'))
        assert result.strip() == "ok", result
        check("workspaces", 'any(.[]; .name=="4" and .tiledLayout=="lua:rice")')
    machine.screenshot("strata-final")
  '';
}
