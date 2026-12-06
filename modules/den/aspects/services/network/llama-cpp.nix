{ lib, ... }: {
  den.aspects.services.llama-cpp = {
    nixos = { config, pkgs, ... }: {

      environment.systemPackages = [
        config.services.llama-cpp.package
      ];

      services.llama-cpp = {
        enable = true;
        package = pkgs.llama-cpp-cuda;
        # Add `openFirewall = true;` here if you want to reach port 8080 from other LAN devices
        settings = {
          # Model router configuration
          models-dir = "/var/lib/llama-cpp/models";
          models-max = 1;

          # Inference configuration
          ctx-size = 16384;
          n-gpu-layers = 99;
          threads = 8;
          device = "CUDA0";
          flash-attn = "auto";
          cache-type-k = "q8_0";
          cache-type-v = "q8_0";
          parallel = 1;
          sleep-idle-seconds = 180;

          # Network configuration
          host = "0.0.0.0";
          port = 8080;
        };
      };

      systemd.services.llama-cpp = {
        wantedBy = lib.mkForce [ ];

        environment = {
          LLAMA_CACHE = "/var/cache/llama-cpp";
          XDG_CACHE_HOME = "/var/cache/llama-cpp";
          CUDA_CACHE_PATH = "/var/cache/llama-cpp/nv";
        };

        serviceConfig = {
          CacheDirectory = lib.mkDefault "llama-cpp";
          Restart = lib.mkDefault "on-failure";
          RestartSec = lib.mkDefault 5;
        };
      };

      systemd.tmpfiles.rules = [
        # Impermanence creates parent dirs as 0755; systemd DynamicUser requires 0700
        "d /var/lib/private 0700 root root -"
        "d /var/lib/private/llama-cpp/models 0755 root root -"
        "d /var/cache/private 0700 root root -"
      ];
    };

    persist.directories = [
      "/var/lib/private/llama-cpp"
    ];

    cache.directories = [
      "/var/cache/private/llama-cpp"
    ];
  };
}
