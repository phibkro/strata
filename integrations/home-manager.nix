# Import this module into Home Manager. It only installs the core files;
# add the Lua or Hyprlang import to your existing compositor configuration.
{ ... }: {
  xdg.configFile."hypr/strata/core/workspaces.lua".source = ../core/workspaces.lua;
  xdg.configFile."hypr/strata/core/workspaces.conf".source = ../core/workspaces.conf;
}
