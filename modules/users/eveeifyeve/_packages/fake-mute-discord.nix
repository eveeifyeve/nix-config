{
  lib,
  fetchFromGitHub,
  lld,
  rustPlatform,
  wasmTools,
}:
let
  # Matches the sunbird-sdk git dependency pinned in Cargo.lock.
  sunbird = fetchFromGitHub {
    owner = "sunbird-tools";
    repo = "sunbird";
    rev = "f215d3acb6178fdba9d79081217a8113791be3b1";
    hash = "sha256-sSJaYneNw5avxnPGzn9Zb/t1vK6rxKGqxAEq8YhhrBc=";
  };
in
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "fake-mute-discord";
  version = "1.0.0";

  src = fetchFromGitHub {
    owner = "sysfab";
    repo = "fake-mute";
    rev = "v${finalAttrs.version}";
    hash = "sha256-fjugkGmwE4+N0hHmJDQdJ262Z2r412MZaIj0vAYzSok=";
  };

  cargoHash = "sha256-KnD3T9broPWu0lYH8kkyprldqpopsdl519dhC3LIFmI=";

  nativeBuildInputs = [
    lld
    wasmTools
  ];
  RUSTFLAGS = "-C linker=${lld}/bin/wasm-ld";

  postPatch = ''
    # The vendored sunbird-sdk-macros crate reads ../../wit from the workspace root.
    cp -r ${sunbird}/wit "$cargoDepsCopy/wit"
  '';

  installPhase = ''
    runHook preInstall
    mkdir -p "$out"
    wasm-tools component new target/wasm32-unknown-unknown/release/fake_mute.wasm \
      -o "$out/fake-mute.wasm"
    runHook postInstall
  '';

  doCheck = false;

  meta = {
    description = "Sunbird plugin adding fake mute and fake deafen buttons in Discord";
    homepage = "https://github.com/sysfab/fake-mute";
    license = lib.licenses.unfree; # No license found upstream.
    maintainers = with lib.maintainers; [ eveeifyeve ];
  };
})
