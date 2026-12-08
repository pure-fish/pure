with import <nixpkgs> {};

let
  # Pin Fishtape 4, nixpkgs only packages Fishtape 3 (`fishtape_3`)
  pinnedFishtape = fishPlugins.fishtape_3.overrideAttrs rec {
    version = "4.1.1";
    src = fetchFromGitHub {
      owner = "jorgebucaran";
      repo = "fishtape";
      tag = version;
      hash = "sha256-kkbAUDPC+PfqzzgLUEwazK70lBjda8XCh22WSg8Ip+Q=";
    };
  };

  checkScript = ''
    true
  '';

  localPure = (fishPlugins.pure.overrideAttrs (old: {
    src = builtins.fetchGit ./.;
    checkPlugins = [ pinnedFishtape ];
    buildInputs = (old.buildInputs or []) ++ [ curl ];

    # We override after the `buildFishPlugin` wrapper applied its logic,
    # so we need to manually run stuff around what we see in the original plugin attr value.
    checkPhase = ''
      export HOME=$(mktemp -d)  # fish wants a writable home
      export PATH=${curl}/bin:$PATH
      fish "${writeScript "pure-test" checkScript}"
    '';
  }));
in
# Leveraging https://nixos.org/manual/nixpkgs/stable/#sec-fish-wrapper,
# we build a `fish` containing our local `pure` plugin.
(wrapFish {
  pluginPkgs = [ localPure pinnedFishtape ];
  runtimeInputs = [ curl diffutils gnused ];
})
