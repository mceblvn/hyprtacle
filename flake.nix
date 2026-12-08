{
  description = "KWin-compatible screenshot service for Hyprland";

  inputs.nixpkgs.url = "nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs, ... }:
    let
      lib = nixpkgs.lib;
      systems = builtins.filter (system: (lib.systems.elaborate system).isLinux) (
        builtins.attrNames nixpkgs.legacyPackages
      );
      forEachSystem = f: lib.genAttrs systems (system: f system nixpkgs.legacyPackages.${system});
    in
    {
      packages = forEachSystem (
        system: pkgs: {
          default = pkgs.stdenv.mkDerivation {
            pname = "hyprtacle";
            version = "0.1.0";
            src = ./.;

            nativeBuildInputs = with pkgs; [
              cmake
              ninja
              qt6.wrapQtAppsHook
            ];
            buildInputs = with pkgs; [ qt6.qtbase ];

            cmakeFlags = [ "-DBUILD_TESTING=OFF" ]; # testing requires live Hyprland session
            qtWrapperArgs = [ "--prefix PATH : ${pkgs.lib.makeBinPath [ pkgs.grim ]}" ];

            meta.mainProgram = "hyprtacled";
          };
        }
      );

      homeModules.default =
        {
          config,
          lib,
          pkgs,
          ...
        }:
        let
          system = pkgs.stdenv.hostPlatform.system;
          cfg = config.services.hyprtacle;
          hyprlandCfg = config.wayland.windowManager.hyprland;
        in
        {
          options.services.hyprtacle = {
            enable = lib.mkEnableOption "Hyprtacle daemon";

            package = lib.mkOption {
              type = lib.types.package;
              default = self.packages.${system}.default;
              description = "Hyprtacle package";
            };

            hyprlandPackage = lib.mkOption {
              type = lib.types.package;
              default =
                if hyprlandCfg.enable && hyprlandCfg.package != null then hyprlandCfg.package else pkgs.hyprland;
              defaultText = lib.literalExpression "pkgs.hyprland";
              description = "Hyprland package that provides hyprctl.";
            };

            sessionTarget = lib.mkOption {
              type = lib.types.str;
              default = "hyprland-session.target";
              example = "graphical-session.target";
              description = "The systemd user target for the Hyprland session.";
            };

            manualCursorHide = {
              enable = lib.mkOption {
                type = lib.types.bool;
                default = false;
                example = true;
                description = "Manually make cursor invisible via Hyprland for screenshots without cursor.";
              };
              delay = lib.mkOption {
                type = lib.types.ints.positive;
                default = 400;
                example = 500;
                description = "How long to wait for the cursor to disappear.";
              };
            };
          };

          config = lib.mkIf cfg.enable {
            home.packages = [ cfg.package ];

            systemd.user.services.hyprtacled = {
              Unit = {
                Description = "KWin-compatible screenshot service for Hyprland";
                PartOf = [ cfg.sessionTarget ];
              };

              Service = {
                Environment = "PATH=${lib.makeBinPath [ cfg.hyprlandPackage ]}";
                ExecStart =
                  "${lib.getExe cfg.package}"
                  + lib.optionalString cfg.manualCursorHide.enable " --manual-cursor-hide --manual-cursor-hide-delay ${toString cfg.manualCursorHide.delay}";
                Restart = "on-failure";
              };

              Install.WantedBy = [ cfg.sessionTarget ];
            };
          };
        };
    };
}
