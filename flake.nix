{
  description = "Windows76 development and laboratory tools";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/2786a2a72088ecf32aea5b3ec52099e6a7cff78f";

  outputs = { nixpkgs, ... }:
    let
      pkgs = nixpkgs.legacyPackages.x86_64-linux;
    in {
      devShells.x86_64-linux = {
        default = pkgs.mkShellNoCC {
          packages = [ pkgs.qemu pkgs.xorriso pkgs.binutils pkgs.jq pkgs.python3 ];
        };
        win32 = pkgs.pkgsCross.mingw-msvcrt-i686.mkShell { };
        win64 = pkgs.pkgsCross.mingw-msvcrt-x86_64.mkShell { };
      };
    };
}
