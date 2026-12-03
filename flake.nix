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
        "aarch64-linux"
      ];

      forAllSystems = lib.genAttrs supportedSystems;
    in
    {
      packages = forAllSystems (system:
        let
          pkgs = import nixpkgs { inherit system; };
        in

        let
          # Define kernel version, download path and Alpine configs to use
          version = "7.3.7";

          # Handy placeholder line to use when rev-ing hashes
          # sha256 = "sha256-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=";
          src = pkgs.fetchurl {
            url = "https://cdn.kernel.org/pub/linux/kernel/v7.x/linux-${version}.tar.xz";
            sha256 = "sha256-xMu5DBL5DVnkkyC5qwtee33gwV3Vbt5bwMgboWsw5Z0=";
          };

          # https://github.com/alpinelinux/aports/blob/master/main/linux-lts/virt.x86_64.config
          kernelConfig = pkgs.fetchurl {
            url = "https://raw.githubusercontent.com/alpinelinux/aports/c500af849df189c105f94973015f8f11270a7e75/main/linux-lts/virt.x86_64.config";
            sha256 = "sha256-BCYTUSdPhMSS0O773LEtba9e0Uj8p7krqbs/ILE3J+A=";
          };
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

                # Patch shebangs in config scripts so they run under Nix
                patchShebangs scripts/config

                # Import and configure Alpine's linux-virt config based on our arch
                cp -fv ${kernelConfig} .config
                make olddefconfig

                # Disable kernel modules for reproducibility's sake
                scripts/config --disable MODULES
                make olddefconfig

                # Disable a bunch of other flags that might impact reproducibility
                scripts/config --disable DEBUG_INFO
                scripts/config --disable GCC_PLUGINS
                scripts/config --disable IKCONFIG
                scripts/config --disable IKHEADERS
                scripts/config --disable LOCALVERSION_AUTO
                scripts/config --disable STACK_VALIDATION
                scripts/config --disable SYSTEM_REVOCATION_KEYS
                scripts/config --disable SYSTEM_TRUSTED_KEYS
                make olddefconfig

                # Enable PPPoE support which is not part of the linux-virt
                # config by default
                scripts/config --enable PPPOE

                # Enable/configure some aesthetic tweaks
                scripts/config --enable LOGO
                scripts/config --set-str DEFAULT_HOSTNAME "pinewall"
                scripts/config --set-str LOCALVERSION "-pinewall"
                make olddefconfig

                # Run make olddefconfig again just to make sure
                # See: https://github.com/NixOS/nixpkgs/blob/09eb77e94fa25202af8f3e81ddc7353d9970ac1b/pkgs/os-specific/linux/kernel/generate-config.pl#L128-L132
                make olddefconfig

                runHook postConfigure
              '';

              # Build kernel
              buildPhase = ''
                runHook preBuild

                make \
                -j$NIX_BUILD_CORES \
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
