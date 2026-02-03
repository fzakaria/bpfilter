{
  description = "bpfilter - eBPF-based packet filtering framework";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = { self, nixpkgs, flake-utils }:
    flake-utils.lib.eachSystem [ "x86_64-linux" "aarch64-linux" ] (system:
      let
        pkgs = import nixpkgs {
          inherit system;
          overlays = [
            (final: prev: {
              bpfilter = (final.callPackage ./derivation.nix {});
            })
          ];
        };

        # zerocallusedregs is invalid with -target bpf
        hardeningDisable = [ "zerocallusedregs" ];

        # Shared build inputs
        commonNativeBuildInputs = with pkgs; [
          cmake
          ninja
          pkg-config
          clang # for building codegen BPF progs
          bison
          flex
          git
        ];

        commonBuildInputs = with pkgs; [
          libbpf
          libnl
          libgit2
          elfutils
          openssl
          zlib
          zstd
          pcre2
          xxd
        ];

      in {
        packages.default = pkgs.bpfilter;
        packages.bpfilter = pkgs.bpfilter;

        devShells.default = pkgs.mkShell {
          name = "bpfilter-dev";

          inherit hardeningDisable;

          venvDir = ".venv";

          packages = commonNativeBuildInputs ++ commonBuildInputs ++ (with pkgs; [
            gnumake
            clang-tools  # clang-tidy, clang-format
            include-what-you-use
            gcc
            autoconf
            automake
            libtool

            # Testing
            cmocka
            gbenchmark

            # BPF tools
            bpftools

            # Networking tools (for e2e tests)
            iproute2
            iputils

            # Utilities
            gawk
            jq
            gnused
            procps
            lcov

            # Documentation
            # TODO: this (`make doc`) is still broken
            doxygen
            python3
            python3Packages.sphinx
            python3Packages.breathe
            python3Packages.furo
            python3Packages.venvShellHook
            glibcLocales
          ]);

          postVenvCreation = ''
            pip install linuxdoc python-dateutil gitpython scapy
          '';

          shellHook = ''
            # Set locale for sphinx-build
            export LOCALE_ARCHIVE="${pkgs.glibcLocales}/lib/locale/locale-archive"
            export LC_ALL=C.UTF-8

            # Add libbpf headers to include path for clang-tidy
            export CPATH="${pkgs.libbpf}/include''${CPATH:+:$CPATH}"

            echo "bpfilter development environment"
          '';
        };
      }
    );
}
