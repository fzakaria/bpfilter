{
  stdenv,
  lib,
  cmake,
  ninja,
  pkg-config,
  clang,
  bison,
  flex,
  git,
  libbpf,
  libnl,
  libgit2,
  elfutils,
  openssl,
  zlib,
  zstd,
  pcre2,
  xxd,
}: let
  fs = lib.fileset;
in
  stdenv.mkDerivation (finalAttrs: {
    pname = "bpfilter";
    version = "0.0.1";

    src = fs.toSource {
      root = ./.;
      fileset = fs.unions [
        ./src
        ./CMakeLists.txt
        ./tools/cmake
        # Figure out what tests run
        # ./tests
      ];
    };

    hardeningDisable = ["zerocallusedregs"];

    nativeBuildInputs = [
      cmake
      ninja
      pkg-config
      clang # for building codegen BPF progs
      bison
      flex
      git
    ];

    buildInputs = [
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

    cmakeFlags = [
      "-DDEFAULT_PROJECT_VERSION=${finalAttrs.version}"
      "-DNO_DOCS=1"
      "-DNO_TESTS=1"
      "-DNO_CHECKS=1"
      "-DNO_BENCHMARKS=1"
    ];

    outputs = ["out" "lib" "dev"];

    preFixup = ''
      substituteInPlace $out/lib/systemd/system/bpfilter.service \
        --replace-fail /usr/sbin/bpfilter $out/bin/bpfilter

      # workaround for https://github.com/NixOS/nixpkgs/issues/144170
      substituteInPlace $lib/lib/pkgconfig/bpfilter.pc --replace-fail \''${prefix}/ ""
    '';
  })
