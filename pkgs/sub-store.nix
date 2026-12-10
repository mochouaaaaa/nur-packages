{
  lib,
  stdenv,
  nodejs_24,
  pnpm_11,
  fetchPnpmDeps,
  pnpmConfigHook,
  makeWrapper,
  fetchFromGitHub,
}:

let
  nodejs = nodejs_24;
  pnpm = pnpm_11;
in
stdenv.mkDerivation (finalAttrs: {
  pname = "sub-store";
  version = "2.44.49";

  src = fetchFromGitHub {
    owner = "sub-store-org";
    repo = "Sub-Store";
    tag = finalAttrs.version;
    hash = "sha256-hv5JeFXJPpTxi1P+NOMliPFTHeUHCvcyH8L4apitjkE=";
  };

  # The whole pnpm project (package.json, lockfile, esbuild bundler) lives in
  # backend/; fetchFromGitHub extracts into a store dir named "source".
  sourceRoot = "${finalAttrs.src.name}/backend";

  # pnpm 11 requires integrity for the release tarball in the upstream lockfile.
  postPatch = ''
    tarball='https://github.com/Delusions6515/shoutrrr-ts/releases/download/v0.2.0/shoutrrr-ts-0.2.0.tgz'
    integrity='sha512-K/Cj26Dbg1epa163VfprhsP50aFmGTi71ocI9ch0uSZFdUr+P11bgLGdk88bX2w/w/nlwm8jZJ5dCugfYhqDUw=='
    substituteInPlace pnpm-lock.yaml \
      --replace-fail "resolution: {tarball: $tarball}" "resolution: {integrity: $integrity, tarball: $tarball}"
  '';

  nativeBuildInputs = [
    nodejs
    pnpm
    pnpmConfigHook
    makeWrapper
  ];

  pnpmDeps = fetchPnpmDeps {
    inherit (finalAttrs)
      pname
      version
      src
      sourceRoot
      postPatch
      ;
    inherit pnpm;
    fetcherVersion = 5;
    hash = "sha256-9gBAWaWimzRPuFSKifEaVQVj9B1I0IZzg6bi0eyg45g=";
  };

  buildPhase = ''
    runHook preBuild
    pnpm run bundle:esbuild
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    mkdir -p $out/lib/sub-store $out/bin
    cp dist/sub-store.bundle.js dist/runtime-manifest.json $out/lib/sub-store/
    cp dist/*.min.js dist/*.mjs $out/lib/sub-store/ 2>/dev/null || true
    makeWrapper ${lib.getExe nodejs} $out/bin/sub-store \
      --add-flags $out/lib/sub-store/sub-store.bundle.js
    runHook postInstall
  '';

  meta = {
    description = "Advanced subscription manager for QX, Loon, Surge, Stash, Egern and Shadowrocket";
    homepage = "https://github.com/sub-store-org/Sub-Store";
    changelog = "https://github.com/sub-store-org/Sub-Store/releases/tag/${finalAttrs.version}";
    license = lib.licenses.agpl3Only;
    mainProgram = "sub-store";
    platforms = lib.platforms.all;
  };
})
