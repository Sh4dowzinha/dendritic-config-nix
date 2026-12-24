{ inputs, ... }:
{
  imports = [
    inputs.files.flakeModules.default
    inputs.flake-parts.flakeModules.modules
  ];

  perSystem =
    { config, ... }:
    {
      devshells.default.packages = [ config.files.writer.drv ];
      devshells.default.commands = [
        {
          package = config.files.writer.drv;
          help = "Generate files";
        }
      ];
      apps.write-files = {
        type = "app";
        program = "${config.files.writer.drv}/bin/write-files";
        meta.description = "Write generated repository files";
      };
    };
}
