{
  lib,
  stdenvNoCC,
  fetchurl,
  ...
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "lmdg";
  version = "LTS";

  src = fetchurl {
    url = "https://github.com/amzxyz/RIME-LMDG/releases/download/${finalAttrs.version}/wanxiang-lts-zh-hans.gram";
    hash = "sha256-9SQpnjQneIPzYGjsLNA2uskdFmVsOfZieckUCKoKdCs=";
  };

  dontUnpack = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/share/rime-data
    cp $src $out/share/rime-data/wanxiang-lts-zh-hans.gram

    runHook postInstall
  '';

  passthru.updateScript = ./update.sh;

  meta = {
    description = "Rime dictionaries, tone-marked vocabulary, and language models from LMDG";
    homepage = "https://github.com/amzxyz/RIME-LMDG";
    changelog = "https://github.com/amzxyz/RIME-LMDG/releases/tag/${finalAttrs.version}";
    platforms = lib.platforms.all;
  };

})
