{ lib, ... }:
let
  inherit (lib) mkOption types;

  extraIdentityType = types.submodule {
    options = {
      email = mkOption {
        type = types.nonEmptyStr;
        example = "work";
        description = "Key in user.identity.emails (e.g. 'work') or a literal email address.";
      };

      fullName = mkOption {
        type = types.nullOr types.str;
        default = null;
        description = "Display name for this identity (defaults to user.identity.displayName).";
      };

      githubUser = mkOption {
        type = types.nullOr types.str;
        default = null;
        description = "GitHub username for this identity.";
      };

      signingKey = mkOption {
        type = types.nullOr types.str;
        default = null;
        description = "Signing key override for this identity.";
      };

      signByDefault = mkOption {
        type = types.nullOr types.bool;
        default = null;
        description = "Override commit/tag signing for this identity (null inherits global setting).";
      };

      signingFormat = mkOption {
        type = types.nullOr (
          types.enum [
            "openpgp"
            "ssh"
          ]
        );
        default = null;
        description = "Override gpg.format for this identity (null inherits global format).";
      };

      conditions = mkOption {
        type = types.listOf types.str;
        default = [ ];
        example = [
          "gitdir:~/Projects/work/"
          "hasconfig:remote.*.url:git@github-work:**"
        ];
        description = "Git includeIf condition patterns.";
      };
    };
  };
in
{
  den.aspects.applications.dev.git = {
    settings = {
      signing = {
        method = mkOption {
          type = types.enum [
            "none"
            "ssh"
            "openpgp"
          ];
          default = "none";
          description = "Git commit signing method.";
        };
      };

      extraIdentities = mkOption {
        type = types.listOf extraIdentityType;
        default = [ ];
        description = "Additional conditional Git identities.";
      };
    };

    homeManager =
      {
        lib,
        user,
        ...
      }:
      let
        gitCfg = user.settings.applications.dev.git or { };
        githubUser = user.settings.applications.dev.git.github.username or "";
        signingMethod = gitCfg.signing.method or "none";
        extraIdentities = gitCfg.extraIdentities or [ ];

        userEmails = user.identity.emails or { };
        resolveEmail = value: if value != null && userEmails ? ${value} then userEmails.${value} else value;

        userEmail =
          if (user.identity.email or null) != null && user.identity.email != "" then
            user.identity.email
          else
            "${user.name}@users.noreply.github.com";

        userFullName =
          if (user.identity.displayName or "") != "" then user.identity.displayName else user.name;

        globalSigningKeyObj = lib.findFirst (k: k.tag == "global-signing" || k.tag == "signing") null (
          user.identity.sshKeys or [ ]
        );
        signingKey = if globalSigningKeyObj != null then globalSigningKeyObj.key else null;

        invalidEmailRefs = lib.filter (
          id: !(userEmails ? ${id.email}) && !(lib.hasInfix "@" id.email)
        ) extraIdentities;

        makeGitContents =
          {
            userName,
            userEmail,
            githubUser ? null,
            signingKey ? null,
            signByDefault ? null,
            signingFormat ? null,
          }:
          {
            user = {
              name = userName;
              email = userEmail;
            }
            // lib.optionalAttrs (signingKey != null && signingKey != "") {
              signingkey = signingKey;
            };
          }
          // lib.optionalAttrs (githubUser != null && githubUser != "") {
            github.user = githubUser;
          }
          // lib.optionalAttrs (signByDefault != null) {
            commit.gpgsign = signByDefault;
            tag.gpgsign = signByDefault;
          }
          // lib.optionalAttrs (signingFormat != null) {
            gpg.format = signingFormat;
          };

        defaultIdentity = {
          email = userEmail;
          fullName = userFullName;
          inherit githubUser;
          signingKey =
            if signingMethod == "ssh" then
              signingKey
            else if signingMethod == "openpgp" then
              user.identity.gpgKey or null
            else
              null;
          signByDefault = null;
          signingFormat = null;
          conditions = lib.optional (
            githubUser != ""
          ) "hasconfig:remote.*.url:git@github.com:${githubUser}/**";
        };

        allIdentities = [ defaultIdentity ] ++ extraIdentities;
      in
      {
        assertions = [
          {
            assertion = (signingMethod == "ssh") -> (signingKey != null);
            message = "Git signing method is set to 'ssh', but no SSH key with tag 'global-signing' or 'signing' was found in user.identity.sshKeys.";
          }
          {
            assertion = invalidEmailRefs == [ ];
            message =
              "applications.dev.git.extraIdentities: unknown identity.emails key(s) "
              + "${lib.concatMapStringsSep ", " (id: "'${id.email}'") invalidEmailRefs} "
              + "(available: ${lib.concatStringsSep ", " (builtins.attrNames userEmails)}). "
              + "Use a key from identity.emails or a literal email address containing '@'.";
          }
        ];

        programs.git = {
          enable = true;
          lfs.enable = true;
          signing = {
            signByDefault = signingMethod != "none";
          }
          // lib.optionalAttrs (signingMethod == "openpgp") (
            {
              format = "openpgp";
            }
            // lib.optionalAttrs ((user.identity.gpgKey or null) != null) {
              key = user.identity.gpgKey;
            }
          )
          // lib.optionalAttrs (signingMethod == "ssh") {
            format = "ssh";
            key = signingKey;
          };

          settings = {
            user.name = userFullName;
            user.email = userEmail;
            pull.rebase = true;
            init.defaultBranch = "main";
            push.autoSetupRemote = true;
            merge.conflictstyle = "diff3";
            "url \"git@github.com:\"".pushInsteadOf = "https://github.com/";
            core.autocrlf = "input";
            http.postBuffer = "524288000";
          };

          ignores = [
            ".direnv"
            "result"
            "result-*"
            "#*"
            ".git-bak*"
            "*~"
            "*.swp"
            ".DS_Store"
            "/.helix"
            ".flake"
            ".pkgs"
            ".aider*"
            "!.aider.conf.yml"
            "!.aiderignore"
            ".worktrees"
            ".pre-commit-config.yaml"
            ".claude"
          ];

          includes = lib.pipe allIdentities [
            (builtins.filter (v: v != null))
            (map (
              {
                email,
                fullName ? null,
                githubUser ? null,
                signingKey ? null,
                signByDefault ? null,
                signingFormat ? null,
                conditions ? [ ],
              }:
              let
                contents = makeGitContents {
                  inherit
                    githubUser
                    signingKey
                    signByDefault
                    signingFormat
                    ;
                  userName = if fullName != null && fullName != "" then fullName else userFullName;
                  userEmail = resolveEmail email;
                };
              in
              map (condition: {
                inherit condition contents;
              }) conditions
            ))
            lib.flatten
          ];
        };
      };
  };
}
