{
  writeShellApplication,
  age,
  coreutils,
  git,
  gnupg,
}:
writeShellApplication {
  name = "generate-user-keys";
  meta.description = "Generate and encrypt an Age keypair for a user";
  runtimeInputs = [
    age
    coreutils
    git
    gnupg
  ];
  text = builtins.readFile ./generate-user-keys.sh;
}
