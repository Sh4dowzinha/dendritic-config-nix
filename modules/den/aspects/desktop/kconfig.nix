{
  den.aspects.desktop.kconfig = {
    homeManager =
      {
        config,
        lib,
        pkgs,
        kconfig-settings ? [ ],
        ...
      }:
      let
        resolveItem = x: if lib.isFunction x then x { inherit config lib pkgs; } else x;
        merged = lib.foldl' lib.recursiveUpdate { } (lib.flatten (map resolveItem kconfig-settings));

        kwriteconfig6 = lib.getExe' pkgs.kdePackages.kconfig "kwriteconfig6";

        resolveFile = file: if lib.hasPrefix "/" file then file else "${config.xdg.configHome}/${file}";

        # Walk arbitrarily nested group attrsets down to leaf key/value pairs
        collectEntries =
          groups: attrs:
          lib.concatLists (
            lib.mapAttrsToList (
              name: val:
              if builtins.isAttrs val && !(lib.isDerivation val) then
                collectEntries (groups ++ [ name ]) val
              else
                [
                  {
                    groups = if groups == [ ] then [ "<default>" ] else groups;
                    key = name;
                    value = val;
                  }
                ]
            ) attrs
          );

        mkCommand =
          file:
          {
            groups,
            key,
            value,
          }:
          let
            filePath = resolveFile file;
            groupArgs = lib.concatMapStringsSep " " (g: "--group ${lib.escapeShellArg g}") groups;
            baseArgs = "--file ${lib.escapeShellArg filePath} ${groupArgs} --key ${lib.escapeShellArg key}";
          in
          if value == null then
            "run ${kwriteconfig6} ${baseArgs} --delete"
          else if builtins.isBool value then
            "run ${kwriteconfig6} ${baseArgs} --type bool -- ${if value then "true" else "false"}"
          else
            let
              rawValue =
                if builtins.isList value then lib.concatStringsSep "," (map toString value) else toString value;
            in
            "run ${kwriteconfig6} ${baseArgs} -- ${lib.escapeShellArg rawValue}";

        mkdirCommands = lib.unique (
          map (file: ''run mkdir -p "$(dirname ${lib.escapeShellArg (resolveFile file)})"'') (
            builtins.attrNames merged
          )
        );

        commands = lib.concatLists (
          lib.mapAttrsToList (file: attrs: map (mkCommand file) (collectEntries [ ] attrs)) merged
        );
      in
      lib.optionalAttrs (commands != [ ]) {
        home.activation.denKconfig = lib.hm.dag.entryAfter [ "writeBoundary" ] (
          lib.concatStringsSep "\n" (mkdirCommands ++ commands)
        );
      };
  };
}
