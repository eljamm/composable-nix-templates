{
  flake-inputs ? import (fetchTarball {
    url = "https://github.com/fricklerhandwerk/flake-inputs/tarball/4.1.0";
    sha256 = "1j57avx2mqjnhrsgq3xl7ih8v7bdhz1kj3min6364f486ys048bm";
  }),
  flakeSelf ? flake-inputs.import-flake { src = ./.; },
  inputs ? flakeSelf.inputs,
  system ? builtins.currentSystem,
  pkgs ? import inputs.nixpkgs {
    config = { };
    ## {{#if (eq template_name "rust")}}
    #! overlays = [ inputs.rust-overlay.overlays.default ];
    ## {{else}}
    #! overlays = [ ];
    ## {{/if}}
    inherit system;
  },
  lib ? import "${inputs.nixpkgs}/lib",
}:
let
  default = lib.makeScope pkgs.newScope (self: {
    inherit
      lib
      pkgs
      flake
      flakeSelf
      system
      inputs
      default # recurse scope
      ;

    # Custom library. Contains helper functions, builders, ...
    devLib = self.callPackage ./nix/lib.nix { };

    ## {{#unless (eq template_name "default")}}
    #! devPkgs = def."!{{template_name}}!".crates;
    ## {{/unless}}

    ## {{#if (eq template_name "rust")}}
    #! devPkgs = def."!{{template_name}}!".crates;
    ## {{else}}
    #! devPkgs = { };
    ## {{/if}}

    ## {{#unless (eq template_name "default")}}
    "!{{template_name}}!" = self.callPackage "!./nix/{{template_name}}.nix!" { };
    ## {{/unless}}

    formatter = self.callPackage ./nix/formatter.nix { };
    shells = self.callPackage ./nix/shells.nix { };

    overlays.default = final: prev: self.devPkgs;
  });

  flake = default.callPackage ./nix/flake { };

  # return final scope, with computed and non-recursive attributes
  finalScope = default.packages default;
in
finalScope
