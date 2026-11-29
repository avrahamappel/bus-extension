{
  description = ''A Firefox extension to enhance the "Where's my bus" page of https://tstg.mybusplanner.ca'';

  inputs = {
    nixpkgs.url = "nixpkgs/nixpkgs-unstable";
  };

  outputs = { self, nixpkgs, ... }:

    let
      inherit (nixpkgs) lib;

      systems = [
        "x86_64-linux"
        "aarch64-darwin"
      ];

      perSystem = f: lib.genAttrs systems (system: f {
        inherit system;
        pkgs = import nixpkgs {
          inherit system;
        };
      });

    in

    {
      packages = perSystem ({ pkgs, ... }: rec {
        bus-extension = (pkgs.callPackage ./. {
          inherit wasm-bindgen-cli;
        }) {
          version = builtins.concatStringsSep "-" [
            (builtins.substring 0 4 self.lastModifiedDate)
            (builtins.substring 4 2 self.lastModifiedDate)
            (builtins.substring 6 2 self.lastModifiedDate)
            (self.shortRev or self.dirtyShortRev)
          ];
        };

        wasm-bindgen-cli = pkgs.callPackage ./wasm-bindgen-cli.nix { };

        default = bus-extension;
      });

      devShells = perSystem ({ pkgs, system, ... }: {
        default = pkgs.mkShell {
          packages = self.packages.${system}.default.nativeBuildInputs ++ (with pkgs; [
            bacon
            clippy
            rust-analyzer
            rustfmt
            zip
          ]);
        };
      });

      apps = perSystem ({ pkgs, ... }: {
        update-wasm-bindgen = {
          type = "app";
          program = pkgs.writeShellScriptBin "update-wasm-bindgen" ''
            ${pkgs.lib.getExe pkgs.nix-update} \
              --flake \
              --version=skip \
              --override-filename wasm-bindgen-cli.nix \
              wasm-bindgen-cli
          '';
        };
      });
    };
}
