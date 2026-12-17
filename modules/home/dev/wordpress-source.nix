{
  config,
  lib,
  pkgs,
  ...
}: let
  wpSrc = let
    version = "7.1.3";
  in
    pkgs.fetchzip {
      url = "https://wordpress.org/wordpress-${version}.tar.gz";
      hash = "sha256-7jj+sDJv5ekfeP7AJ/XUG7n+cBPYcPqoH+UTt9hePS0=";
    };
  wcSrc = let
    version = "11.3.2";
  in
    pkgs.fetchzip {
      url = "https://downloads.wordpress.org/plugin/woocommerce.${version}.zip";
      hash = "sha256-RVXZTW3HAGE5SSt5QAVCERa1z4J/oC41PiF96KgH3Vo=";
    };

  mkDirOption = name:
    lib.mkOption {
      description = "Path (relative to home) where ${name} source is linked.";
      type = lib.types.str;
      readOnly = true;
    };
  cfg = config.wordpressSource;
in {
  # Exposed so other modules (e.g. claude-code skills) can reference these
  # paths without reading `home.file`, which would cause infinite recursion.
  options.wordpressSource = {
    wordpressDir = mkDirOption "WordPress core";
    woocommerceDir = mkDirOption "WooCommerce";
  };

  config = {
    wordpressSource = {
      wordpressDir = "src/wordpress";
      woocommerceDir = "src/woocommerce";
    };

    home.file.${cfg.wordpressDir}.source = wpSrc;
    home.file.${cfg.woocommerceDir}.source = wcSrc;
  };
}
