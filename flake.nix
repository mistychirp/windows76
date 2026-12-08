{
  description = "Windows76 development and laboratory tools";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/2786a2a72088ecf32aea5b3ec52099e6a7cff78f";

  outputs = { nixpkgs, ... }:
    let
      pkgs = nixpkgs.legacyPackages.x86_64-linux;
      # Pure Python wheel, imported directly from its hash-pinned store path.
      pefile = builtins.fetchurl {
        url = "https://files.pythonhosted.org/packages/54/16/12b82f791c7f50ddec566873d5bdd245baa1491bac11d15ffb98aecc8f8b/pefile-2024.8.26-py3-none-any.whl";
        sha256 = "76f8b485dcd3b1bb8166f1128d395fa3d87af26360c2358fb75b80019b957c6f";
      };
    in {
      devShells.x86_64-linux = {
        default = pkgs.mkShellNoCC {
          packages = [ pkgs.qemu pkgs.xorriso pkgs.binutils pkgs.jq pkgs.p7zip pkgs.python3 ];
          shellHook = ''
            export PYTHONPATH="${pefile}"
          '';
        };
        win32 = pkgs.pkgsCross.mingw-msvcrt-i686.mkShell { };
        win64 = pkgs.pkgsCross.mingw-msvcrt-x86_64.mkShell { };
      };
    };
}
