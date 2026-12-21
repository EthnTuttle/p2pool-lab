{
  description = "A local testnet5 P2Poolv2 lab with rbitcoin, BDK and a web dashboard";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/1fbe61b5b2777efca71359c92e61e1a638760997";
    rbitcoin-src = {
      url = "github:rbitcoin-org/rbitcoin/9de2ab1509bf7dd53b3833e6b7c4becbe8f671ba";
      flake = false;
    };
    p2pool-src = {
      url = "github:p2poolv2/p2poolv2/66c0c0f95dda987fb0a1e6f91c90dc4070f5aeb5";
      flake = false;
    };
    bdk-src = {
      url = "github:bitcoindevkit/bdk-cli/0e7a6873094a3c8191c107bfc1ddb52a72f8635b";
      flake = false;
    };
  };

  outputs =
    inputs@{ self, nixpkgs, ... }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      eachSystem = nixpkgs.lib.genAttrs systems;
      packagesFor =
        system:
        import ./nix/packages.nix {
          pkgs = import nixpkgs { inherit system; };
          inherit inputs;
        };
    in
    {
      packages = eachSystem packagesFor;
      apps = eachSystem (system: {
        default = {
          type = "app";
          program = "${self.packages.${system}.default}/bin/p2pool-lab";
          meta.description = "Start a local Bitcoin testnet5 mining lab";
        };
      });
      checks = eachSystem (
        system:
        let
          pkgs = import nixpkgs { inherit system; };
          evaluation = nixpkgs.lib.nixosSystem {
            inherit system;
            modules = [
              self.nixosModules.default
              {
                system.stateVersion = "26.11";
                services.p2pool-lab.enable = true;
              }
            ];
          };
        in
        {
          dashboard = self.packages.${system}.dashboard;
          bdk = self.packages.${system}.bdk;
          nixos-module =
            assert evaluation.config.systemd.services.p2pool-lab-dashboard.serviceConfig.User == "p2pool-lab";
            assert nixpkgs.lib.hasInfix "--config"
              evaluation.config.systemd.services.p2pool-lab-init.serviceConfig.ExecStart;
            pkgs.runCommand "p2pool-lab-module-evaluation" { } "touch $out";
        }
      );
      devShells = eachSystem (
        system:
        let
          pkgs = import nixpkgs { inherit system; };
        in
        {
          default = pkgs.mkShell {
            packages = [
              (packagesFor system).python-env
              pkgs.ruff
              pkgs.nixfmt
              pkgs.git
              pkgs.gitleaks
            ];
          };
        }
      );
      formatter = eachSystem (system: (import nixpkgs { inherit system; }).nixfmt);
      nixosModules.default = import ./nix/module.nix self;
    };
}
