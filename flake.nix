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

            cmakeFlags = [ "-DBUILD_TESTING=OFF" ];
            enableParallelBuilding = true;
            postInstall = ''
              mkdir -p "$out/share/bok"
              cp -R "${self}/tech" "$out/share/bok/tech"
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
            export BOK_TECH="${self.packages.${system}.default}/share/bok/tech"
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
