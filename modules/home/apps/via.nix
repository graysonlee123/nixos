# Via keyboard definitions for boards missing from the-via/keyboards.
# Via (usevia.app) keeps loaded definitions in browser site data, which can't
# be seeded from Nix; this only keeps the JSON at a stable path for
# Design tab -> Load Draft Definition. See docs/keyboards.md.
{
  xdg.dataFile."via" = {
    source = ../../../data/via;
    recursive = true;
  };
}
