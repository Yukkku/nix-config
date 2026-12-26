{
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

    nixos-wsl = {
      url = "github:nix-community/NixOS-WSL";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    impermanence = {
      url = "github:nix-community/impermanence";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };

    nix-firefox-addons = {
      url = "github:osipog/nix-firefox-addons";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    yukkku-genicon = {
      url = "github:yukkku/yukkku-genicon";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    mypass = {
      url = "github:yukkku/mypass";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };
  outputs =
    {
      self,
      nixpkgs,
      home-manager,
      ...
    }@inputs:
    let
      eachSystem = nixpkgs.lib.genAttrs [
        "aarch64-darwin"
        "aarch64-linux"
        "i686-linux"
        "x86_64-linux"
      ];
    in
    {
      nixosConfigurations = rec {
        laptop = nixpkgs.lib.nixosSystem {
          specialArgs = { inherit inputs; };
          modules = [ ./os/laptop/configuration.nix ];
        };
        yukkku-laptop = laptop;

        sub-laptop = nixpkgs.lib.nixosSystem {
          specialArgs = { inherit inputs; };
          modules = [ ./os/sub-laptop/configuration.nix ];
        };
        yukkku-sub-laptop = sub-laptop;

        usb = nixpkgs.lib.nixosSystem {
          specialArgs = { inherit inputs; };
          modules = [ ./os/usb/configuration.nix ];
        };
        yukkku-usb = usb;

        lab-wsl = nixpkgs.lib.nixosSystem {
          system = "x86_64-linux";
          specialArgs = { inherit inputs; };
          modules = [ ./os/lab-wsl/configuration.nix ];
        };
        yukkku-lab-wsl = lab-wsl;
      };

      packages.x86_64-linux.usb-image = self.nixosConfigurations.usb.config.system.build.image;

      homeConfigurations = {
        yukkku-mini = home-manager.lib.homeManagerConfiguration {
          pkgs = import nixpkgs { system = "x86_64-linux"; };
          extraSpecialArgs = { inherit inputs; };
          modules = [ ./home/yukkku/mini.nix ];
        };
        yukkku-cli = home-manager.lib.homeManagerConfiguration {
          pkgs = import nixpkgs { system = "x86_64-linux"; };
          extraSpecialArgs = { inherit inputs; };
          modules = [ ./home/yukkku/cli.nix ];
        };
        yukkku-gui = home-manager.lib.homeManagerConfiguration {
          pkgs = import nixpkgs { system = "x86_64-linux"; };
          extraSpecialArgs = { inherit inputs; };
          modules = [ ./home/yukkku/gui.nix ];
        };
      };

      devShells = eachSystem (
        system:
        let
          pkgs = import nixpkgs { inherit system; };
        in
        {
          default = pkgs.mkShellNoCC {
            packages = with pkgs; [
              nixd
              nixfmt
            ];
          };
        }
      );
    };
}
