{ inputs, ... }:
{
  flake-file.inputs = {
    nvf = {
      # Pin to a specific commit rev (e.g. "github:notashelf/nvf/<rev>") until
      # the 26.11-compatible release branch is cut, so `nix flake update` won't
      # roll stable hosts forward with main.
      url = "github:notashelf/nvf/023d0142494ae6a62e6ae41e757fbc12be1271c9";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nvf-unstable = {
      url = "github:notashelf/nvf";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
  };

  den.aspects.applications.dev.editor.nvf = {
    homeManagerModules =
      { host, ... }:
      [
        (
          if host.channel == "nixos-unstable" then
            inputs.nvf-unstable.homeModules.default
          else
            inputs.nvf.homeModules.default
        )
      ];

    homeManager = _: {
      programs.nvf = {
        enable = true;
        settings.vim = {
          theme.enable = true;
          options = {
            tabstop = 2;
            shiftwidth = 2;
            softtabstop = 2;
            expandtab = false;
          };
          maps = {
            normal."<leader><Left>" = {
              silent = true;
              action = "<cmd>bprev<CR>";
            };
            normal."<leader><Right>" = {
              silent = true;
              action = "<cmd>bnext<CR>";
            };
            visual."<" = {
              action = "<gv";
              desc = "Unindent and reselect";
            };
            visual.">" = {
              action = ">gv";
              desc = "Indent and reselect";
            };
          };
          viAlias = true;
          vimAlias = true;
          preventJunkFiles = true;

          debugMode.enable = false;

          lsp = {
            enable = true;
            formatOnSave = true;
            lightbulb.enable = true;
            trouble.enable = true;
            lspSignature.enable = true;
          };

          debugger.nvim-dap = {
            enable = true;
            ui.enable = true;
          };

          languages = {
            enableFormat = true;
            enableTreesitter = true;
            enableExtraDiagnostics = true;
            nix = {
              enable = true;
              format = {
                enable = true;
                type = [ "nixfmt" ];
              };
              lsp = {
                enable = true;
                servers = [ "nixd" ];
              };
              treesitter.enable = true;
            };

            markdown.enable = true;
            bash.enable = true;
            python.enable = true;
            css.enable = true;

            rust.enable = false;
            assembly.enable = false;
            astro.enable = false;
            nu.enable = false;
            csharp.enable = false;
            julia.enable = false;
            vala.enable = false;
            scala.enable = false;
            r.enable = false;
            gleam.enable = false;
            dart.enable = false;
            ocaml.enable = false;
            elixir.enable = false;
            haskell.enable = false;
            ruby.enable = false;

            svelte.enable = false;
          };

          visuals = {
            nvim-web-devicons.enable = true;
            cinnamon-nvim.enable = true;
            fidget-nvim.enable = true;
            highlight-undo.enable = false;
            indent-blankline.enable = true;
            nvim-cursorline = {
              enable = true;
              setupOpts.line_timeout = 0;
            };
          };

          statusline.lualine = {
            enable = true;
            integrations.breadcrumbs = {
              nvim-navic.enable = true;
              navbuddy.enable = true;
            };
          };

          autopairs.nvim-autopairs.enable = true;
          autocomplete.nvim-cmp.enable = true;

          tabline.nvimBufferline.enable = true;
          treesitter.context.enable = true;

          binds = {
            whichKey.enable = true;
            cheatsheet.enable = true;
          };
          telescope.enable = true;

          git = {
            enable = true;
            gitsigns.enable = true;
            gitsigns.codeActions.enable = false;
          };

          minimap.minimap-vim.enable = false;
          dashboard.startify.enable = true;

          notify.nvim-notify.enable = true;
          utility = {
            diffview-nvim.enable = true;
            motion = {
              hop.enable = true;
              leap.enable = true;
              precognition.enable = true;
            };
          };

          notes.todo-comments.enable = true;
          comments.comment-nvim.enable = true;

          terminal.toggleterm = {
            enable = true;
            lazygit.enable = true;
          };

          ui = {
            borders.enable = true;
            noice.enable = true;
            colorizer.enable = true;
            illuminate.enable = true;
            modes-nvim.enable = false;
            fastaction.enable = true;
            smartcolumn = {
              enable = true;
              setupOpts.custom_colorcolumn = {
                nix = "110";
                ruby = "120";
                java = "130";
                go = [
                  "90"
                  "130"
                ];
              };
            };
          };

          assistant = {
            chatgpt.enable = false;
            copilot.enable = false;
          };

          session.nvim-session-manager.enable = false;
          gestures.gesture-nvim.enable = false;
          presence.neocord.enable = false;
        };
      };

      home.sessionVariables = {
        EDITOR = "nvim";
      };
    };
  };
}
