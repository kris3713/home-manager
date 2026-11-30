{
  config,
  pkgs,
  ...
}: let
  inherit (config.home) homeDirectory;

  userDataDir = "${homeDirectory}/.local/share";
in {
  systemd.user = {
    startServices = false;
    services = {
      llama-swap = {
        Unit = {
          Description = "llama-swap service";
          Wants = "network-online.target";
          After = "network-online.target";
        };
        Service = {
          Type = "simple";
          Restart = "always";
          ExecStart = ''
            /home/linuxbrew/.linuxbrew/bin/llama-swap \
              -config '${homeDirectory}/llama-swap/config.yaml' \
              -watch-config --listen 0.0.0.0:1234
          '';
        };
        Install.WantedBy = ["default.target"];
      };
      backrest = {
        Unit = {
          Description = "backrest service";
          Wants = "network-online.target";
          After = "network-online.target";
        };
        Service = {
          Type = "simple";
          Restart = "always";
          ExecStart = "${pkgs.backrest}/bin/backrest-tray";
        };
        Install.WantedBy = ["default.target"];
      };
    };
  };
  services.podman = {
    settings = {
      containers.runtime = "crun";
      storage = {
        graphroot = "${userDataDir}/containers/storage";
        runroot = "\${XDG_RUNTIME_DIR}/containers";
      };
    };
    enable = true;
    containers.jellyfin = {
      autoStart = true;
      autoUpdate = "registry";
      image = "docker.io/jellyfin/jellyfin:latest";
      description = "Podman jellyfin container service";
      extraPodmanArgs = [
        "--pull=always"
        "--gpus=all"
      ];
      environment.PODMAN_SYSTEMD_UNIT = "%n";
      labels = {
        "io.containers.autoupdate" = "registry";
        PODMAN_SYSTEMD_UNIT = "%n";
      };
      network = "host";
      volumes = [
        "${homeDirectory}/.jellyfin:/config:rw"
        "${homeDirectory}/.jellyfin/cache:/cache:rw"
        "${homeDirectory}/Videos:/media/Videos:rw"
      ];
    };
  };
}
