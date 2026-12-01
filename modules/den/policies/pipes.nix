# Cross-scope quirk routing policies.
{ den, ... }:
let
  inherit (den.lib.policy) pipe;
in
{
  # Expose user-scoped quirk emissions upward along the P edge to the host scope:
  # - resolved-users: user records consumed by host aspects (users, razer, wireshark, networkmanager, etc.)
  # - persistHome / cacheHome: user preservation entries consumed by core.preservation
  # - firewall: per-app firewall ports (e.g. localsend) consumed by core.network.firewall
  # - nix-ld-libraries: FHS library dependencies consumed by nix-ld
  # - stylix-nixos: per-aspect NixOS Stylix overrides consumed by desktop.style.stylix
  den.policies.expose-user-quirks =
    { user, ... }:
    assert user != null;
    [
      (pipe.from "resolved-users" [ pipe.expose ])
      (pipe.from "persistHome" [ pipe.expose ])
      (pipe.from "cacheHome" [ pipe.expose ])
      (pipe.from "firewall" [ pipe.expose ])
      (pipe.from "nix-ld-libraries" [ pipe.expose ])
      (pipe.from "stylix-nixos" [ pipe.expose ])
    ];

  den.schema.user.includes = [
    den.policies.expose-user-quirks
  ];
}
