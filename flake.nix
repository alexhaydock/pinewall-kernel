{
  description = "Pinewall Kernel";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/26.11";
  };

  outputs = { self, nixpkgs }:
    let
      lib = nixpkgs.lib;

      supportedSystems = [
        "x86_64-linux"
      ];

      forAllSystems = lib.genAttrs supportedSystems;
    in
    {
      packages = forAllSystems (system:
        let
          pkgs = import nixpkgs { inherit system; };

          # Define kernel version
          version = "7.4-rc7";

          # Calculate kernel download URL and hash
          src = pkgs.fetchurl {
            url =
              if builtins.match ".*rc.*" version != null then
                "https://git.kernel.org/torvalds/t/linux-${version}.tar.gz"
              else
                "https://cdn.kernel.org/pub/linux/kernel/v7.x/linux-${version}.tar.xz";

          # Handy placeholder line to use when rev-ing hashes
          # sha256 = "sha256-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=";
            sha256 = "sha256-zS3PCwnih9gtQAiX24IIgvh+ejtIJNjqWFE+DUGg8OQ=";
          };

          kernelConfig = ./.config;
        in
        {
          pinewall-kernel =
            pkgs.stdenv.mkDerivation rec {
              pname = "pinewall-kernel";
              inherit version src;

              # KBuild reproducibility
              # (SOURCE_DATE_EPOCH not needed as Nix handles this itself based on the newest
              # file found when the source tarball gets unpacked)
              KBUILD_ABS_SRCTREE = "0";
              KBUILD_BUILD_HOST = "pinewall";
              KBUILD_BUILD_TIMESTAMP = "1970-01-01 00:00:00 UTC";
              KBUILD_BUILD_USER = "builder";
              KBUILD_BUILD_VERSION = "1";

              # Pin locale for reproducibility
              LANG = "C";
              LC_ALL = "C";
              TZ = "UTC";

              # Try and make any compression processes
              # more deterministic than they might be
              # by default
              GZIP = "-n";
              XZ_DEFAULTS = "--threads=1 --no-adjust";

              nativeBuildInputs = with pkgs; [
                bc
                bison
                flex
                perl
                openssl
                elfutils
                xz
              ];

              configurePhase = ''
                runHook preConfigure

                # Import config into build environment
                cp -fv ${kernelConfig} .config

                # Run make olddefconfig just to make sure
                # See: https://github.com/NixOS/nixpkgs/blob/09eb77e94fa25202af8f3e81ddc7353d9970ac1b/pkgs/os-specific/linux/kernel/generate-config.pl#L128-L132
                make olddefconfig

                runHook postConfigure
              '';

              # Build kernel
              buildPhase = ''
                runHook preBuild

                make \
                -j$NIX_BUILD_CORES \
                ARCH=x86 \
                V=0 \
                bzImage

                runHook postBuild
              '';

              # Copy built artefacts into output directory
              installPhase = ''
                runHook preInstall

                mkdir -p $out
                cp -fv arch/x86/boot/bzImage $out/vmlinux
                cp -fv .config $out/config

                runHook postInstall
              '';

              dontStrip = true;

              meta = {
                description = "Pinewall Kernel";
                homepage = "https://github.com/alexhaydock/pinewall-kernel";
                platforms = lib.platforms.linux;
              };
            };

          default = self.packages.${system}.pinewall-kernel;
        }
      );
    };
}
