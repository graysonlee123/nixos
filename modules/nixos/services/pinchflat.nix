{config, ...}: {
  services.pinchflat = {
    enable = true;
    port = 8945;
    selfhosted = true;
    extraConfig = {
      TZ = config.time.timeZone;
      # Default 2 per queue. Upstream: set to 1 if YouTube IP-limits you. See docs/pinchflat.md
      YT_DLP_WORKER_CONCURRENCY = "1";
    };
  };

  nixpkgs.config.permittedInsecurePackages = [
    # TODO: Remove after this gets patched
    "pinchflat-2025.9.26"
  ];
}
