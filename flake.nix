{
  description = "A Nix-flake-based C/C++ development environment";

  inputs.nixpkgs.url = "https://flakehub.com/f/NixOS/nixpkgs/0"; # stable Nixpkgs
  inputs.self.submodules = true;

  outputs =
    { self, ... }@inputs:

    let
      supportedSystems = [
        "x86_64-linux"
        "aarch64-linux"
      ];

      forEachSupportedSystem =
        f:
        inputs.nixpkgs.lib.genAttrs supportedSystems (
          system:
          f {
            inherit system;
            pkgs = import inputs.nixpkgs { inherit system; };
          }
        );
    in
    {
      packages = forEachSupportedSystem (
        { pkgs, ... }:
        {
          default = pkgs.stdenv.mkDerivation {
            pname = "bok";
            version = builtins.replaceStrings [ "\n" ] [ "" ] (builtins.readFile ./VERSION);
            src = self;

            nativeBuildInputs = with pkgs; [ cmake ninja python3 autoPatchelfHook ];
            buildInputs = with pkgs; [
              python3
              graphviz
              opencl-clhpp
              opencl-headers
              qhull
              zlib
            ] ++ lib.optionals stdenv.hostPlatform.isLinux [ ocl-icd ];
            runtimeDependencies = [ pkgs.python3 ];

            dontConfigure = true;
            enableParallelBuilding = true;
            buildPhase = ''
              runHook preBuild
              make -j$NIX_BUILD_CORES lib
              runHook postBuild
            '';
            installPhase = ''
              runHook preInstall
              install -Dm755 bin/ckt/bok $out/bin/bok
              mkdir -p "$out/share/bok"
              cp -R tech "$out/share/bok/tech"
              cat > "$out/bin/bok-tech-init" <<'EOF'
              #!${pkgs.runtimeShell}
              set -eu
              export PATH="${pkgs.lib.makeBinPath [ pkgs.coreutils ]}:$PATH"

              if [ "$#" -gt 1 ]; then
                printf 'Usage: bok-tech-init [directory]\n' >&2
                exit 1
              fi

              target="''${1:-./tech}"
              if ! mkdir -- "$target"; then
                printf 'Could not create %s; choose a new directory in an existing parent.\n' "$target" >&2
                exit 1
              fi
              cp -R -- '@techDir@/.' "$target/"
              chmod -R u+rwX -- "$target"
              target=$(cd -- "$target" && pwd -P)
              printf 'Technology files copied to %s.\n' "$target"
              printf 'Set BOK_TECH in your shell before running Bok:\n  export BOK_TECH=%q\n' "$target"
              EOF
              substituteInPlace "$out/bin/bok-tech-init" --replace-fail '@techDir@' "$out/share/bok/tech"
              chmod +x "$out/bin/bok-tech-init"
              runHook postInstall
            '';
            meta = {
              description = "Programming language and compiler for digital circuits";
              homepage = "https://github.com/broccolimicro/bok";
              mainProgram = "bok";
              platforms = pkgs.lib.platforms.linux;
            };
          };
        }
      );

      checks = forEachSupportedSystem (
        { pkgs, system }:
        {
          smoke = pkgs.runCommand "bok-smoke-test" { } ''
            ${self.packages.${system}.default}/bin/bok --help | grep -q 'Usage: bok'
            ${self.packages.${system}.default}/bin/bok-tech-init "tech copy" > init-output
            test -f "tech copy/bok.py"
            test -f "tech copy/sky130/tech.py"
            test -w "tech copy/sky130/cells"
            grep -q 'export BOK_TECH=' init-output
            eval "$(tail -n 1 init-output)"
            test "$BOK_TECH" = "$PWD/tech copy"
            if ${self.packages.${system}.default}/bin/bok-tech-init "tech copy"; then
              echo 'bok-tech-init overwrote an existing directory' >&2
              exit 1
            fi
            ln -s "$BOK_TECH" tech
            export BOK_TECH="$PWD/tech"
            unset LD_LIBRARY_PATH
            export PYTHONDONTWRITEBYTECODE=1
            mkdir project
            cd project
            ${self.packages.${system}.default}/bin/bok mod init smoke
            ${self.packages.${system}.default}/bin/bok tech cells | tee tech-output
            grep -q 'Importing cells' tech-output
            touch $out
          '';
        }
      );

      devShells = forEachSupportedSystem (
        { pkgs, system }:
        {
          default =
            pkgs.mkShell.override
              {
                # Override stdenv in order to change compiler:
                # stdenv = pkgs.clangStdenv;
              }
              {
                inputsFrom = [ self.packages.${system}.default ];
                packages =
                  with pkgs;
                  [
                    clang-tools
                    codespell
                    cppcheck
                    doxygen
                    gtest
                    lcov
                    vcpkg
                    vcpkg-tool
                    python3
                    python3Packages.build
                    dpkg
                    self.formatter.${system}
                  ]
                  ++ lib.optionals stdenv.hostPlatform.isLinux [
                    gdb
                    clinfo
                    pocl
                  ];

                OCL_ICD_VENDORS = pkgs.lib.optionalString pkgs.stdenv.hostPlatform.isLinux "${pkgs.pocl}/etc/OpenCL/vendors";
                shellHook = ''
                  export LD_LIBRARY_PATH="${pkgs.lib.makeLibraryPath [ pkgs.python3 ]}''${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
                '';
              };
        }
      );

      formatter = forEachSupportedSystem ({ pkgs, ... }: pkgs.nixfmt-tree);
    };
}
