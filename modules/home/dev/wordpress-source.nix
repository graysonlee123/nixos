{pkgs, ...}: let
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
in {
  home.file."src/wordpress".source = wpSrc;
  home.file."src/woocommerce".source = wcSrc;
}
