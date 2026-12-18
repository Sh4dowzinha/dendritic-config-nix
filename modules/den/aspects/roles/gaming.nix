{ den, ... }:
{
  den.aspects.roles.gaming = {
    includes = with den.aspects; [
      applications.gaming.common
      applications.gaming.steam
      applications.gaming.mangohud
      applications.gaming.umu-launcher
    ];
  };
}
