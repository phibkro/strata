# Interaction model

Let P be an ordered set of primary workspaces and S an ordered set of secondary workspaces. The visible scene on a monitor consists of one primary workspace and at most one secondary workspace above it.

Primary selection is an activity context switch. Secondary selection invokes an auxiliary context. Invoking the same secondary dismisses it. Selecting another secondary replaces it. Neither operation transfers windows between workspace containers.

Each workspace independently maintains tiled and floating windows. Floating windows do not occupy layout space. Window transfer is a separate explicit operation.

The original homelab configuration also dismisses an active secondary when a primary workspace changes. This is an optional transition policy, implemented by the layer utilities, rather than a dependence between workspace memberships.

Hyprland special workspaces are the reference implementation; multiple simultaneous secondary overlays are not assumed. Multi-monitor interactions and focus restoration require live validation.
