{ inputs, ... }:
{
  flake-file.inputs = {
    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
  };

  imports = [
    inputs.treefmt-nix.flakeModule
  ];

  perSystem =
    { config, ... }:
    {
      formatter = config.treefmt.build.wrapper;

      treefmt = {
        inherit (config.flake-root) projectRootFile;
        enableDefaultExcludes = true;

        settings = {
          on-unmatched = "warn";
          global.excludes = [
            "generated/**"
            "secrets/**"
            "hosts/*/facter.json"
            "*.editorconfig"
            "*.envrc"
            "*.gitconfig"
            "*.gitignore"
            "*CODEOWNERS"
            "*LICENSE"
            "*flake.lock"
            "*.svg"
            "*.png"
            "*.gif"
            "*.ico"
            "*.jpg"
            "*.webp"
            "*.conf"
            "*.age"
            "*.pub"
            "*.asc"
            "*.org"
            "*.zsh"
            "*.kdl"
            "*.txt"
            "*.tmpl"
            "*.jwe"
            "*.xml"
            "*.dds"
            "*.diff"
            "*.patch"
            "*.bin"
            "*.pem"
            # Underscore-prefixed files/dirs are ignored by import-tree
            "**/_*/**"
            "**/_*"
          ]
          # Exclude generated files from the files.files flake-parts module
          ++ config.files.paths;

          formatter = {
            ruff-check.priority = 1;
            ruff-format.priority = 2;
            shellcheck.options = [
              "--shell=bash"
              "--check-sourced"
            ];
          };
        };

        programs = {
          actionlint.enable = true;
          fish_indent.enable = true;
          nixfmt.enable = true;
          shellcheck.enable = true;
          taplo.enable = true;

          nixf-diagnose = {
            enable = true;
            ignore = [
              "sema-unused-def-lambda-witharg-formal"
              "sema-unused-def-lambda-noarg-formal"
              "sema-primop-overridden"
              "sema-unused-def-let"
            ];
          };

          prettier = {
            enable = true;
            # Leave YAML to yamlfmt so the two formatters do not fight over .sops.yaml
            excludes = [
              "*.yaml"
              "*.yml"
            ];
            settings = {
              arrowParens = "always";
              bracketSameLine = false;
              bracketSpacing = true;
              editorconfig = true;
              embeddedLanguageFormatting = "auto";
              endOfLine = "lf";
              htmlWhitespaceSensitivity = "css";
              insertPragma = false;
              jsxSingleQuote = true;
              printWidth = 80;
              proseWrap = "always";
              quoteProps = "consistent";
              requirePragma = false;
              semi = true;
              singleAttributePerLine = true;
              singleQuote = false;
              tabWidth = 2;
              trailingComma = "all";
              useTabs = false;
              vueIndentScriptAndStyle = false;
            };
          };

          stylua = {
            enable = true;
            settings = {
              indent_type = "Spaces";
              indent_width = 2;
              column_width = 100;
            };
          };

          ruff = {
            check = true;
            format = true;
          };

          yamlfmt = {
            enable = true;
            settings.formatter.retain_line_breaks = true;
          };
        };
      };
    };
}
