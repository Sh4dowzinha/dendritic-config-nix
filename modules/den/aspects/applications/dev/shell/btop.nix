{
  den.aspects.applications.dev.shell.btop = {
    homeManager = _: {
      programs.btop = {
        enable = true;

        settings = {
          theme_background = false;
          vim_keys = true;
          shown_boxes = builtins.concatStringsSep " " [
            "cpu"
            "mem"
            "net"
            "proc"
            "gpu0"
          ];
          update_ms = 1000;
          cpu_single_graph = true;
          proc_per_core = true;
          proc_info_smaps = true;
          proc_filter_kernel = true;
          swap_disk = false;
          only_physical = false;
          gpu_mirror_graph = false;
          io_mode = true;
        };
      };
    };
  };
}
