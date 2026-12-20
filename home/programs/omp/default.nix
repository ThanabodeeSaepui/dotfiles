{ pkgs, inputs, ... }:
{
  home.packages = [
    (pkgs.callPackage ./package.nix {
      src = inputs.omp;
    })
  ];
}
