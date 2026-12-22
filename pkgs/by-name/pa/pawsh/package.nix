{
  lib,
  rustPackages_1_100,
  fetchFromGitHub,
  pkg-config,
  makeBinaryWrapper,
  fontconfig,
  freetype,
  libGL,
  libxcb,
  libxkbcommon,
  vulkan-loader,
  wayland,
  addDriverRunpath,
  nix-update-script,
}:

let
  inherit (rustPackages_1_100) rustPlatform;
in
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "pawsh";
  version = "0.2.0";

  strictDeps = true;
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "laolarou726";
    repo = "Pawsh";
    tag = "v${finalAttrs.version}";
    hash = "sha256-a4/B0o0zWACRoZ2LEAblqUfBMwWIyvnd0a+m/fs6cL4=";
  };

  cargoHash = "sha256-liuBpcbo1DYJ9fhR5ardLJVCrW0IpRT98hOOPnRRnQI=";

  postFixup = ''
    wrapProgram $out/bin/pawsh \
      --suffix VK_ADD_DRIVER_FILES : "${addDriverRunpath.driverLink}/share/vulkan/icd.d" \
      --suffix LD_LIBRARY_PATH : "${
        lib.makeLibraryPath [
          libGL
          libxcb
          libxkbcommon
          vulkan-loader
          wayland
        ]
      }"
  '';

  passthru = {
    updateScript = nix-update-script { };
  };

  postInstall = ''
    install -Dm644 assets/icons/linux/pawsh.desktop \
      "$out/share/applications/pawsh.desktop"
    install -Dm644 assets/icons/linux/hicolor/scalable/apps/pawsh.svg \
      "$out/share/icons/hicolor/scalable/apps/pawsh.svg"
    for size in 16x16 24x24 32x32 48x48 64x64 128x128 256x256 512x512; do
      install -Dm644 "assets/icons/linux/hicolor/$size/apps/pawsh.png" \
        "$out/share/icons/hicolor/$size/apps/pawsh.png"
    done
    install -Dm644 LICENSE "$out/share/licenses/pawsh/LICENSE"
  '';

  nativeBuildInputs = [
    pkg-config
    makeBinaryWrapper
  ];

  buildInputs = [
    fontconfig
    freetype
    libGL
    libxcb
    libxkbcommon
    vulkan-loader
    wayland
  ];

  checkFlags = [
    # These updater tests need network access, which the build sandbox blocks.
    "--skip=updater::github::tests::fetch_"
    "--skip=updater::platform::tests::download_and_verify_asset"
    "--skip=updater::tests::update_manager_end_to_end"
    # PTY tests spawn `/bin/sh`, which does not exist in the build sandbox.
    "--skip=pty::tests::local_pty_"
    "--skip=worker::tests::worker_streams_pty_output_updates_snapshot_and_gates_visibility"
    # Environment-sensitive stress benchmarks/tests on a headless build machine.
    "--skip=contention_writer_vs_120hz_reader_and_input"
    "--skip=e2e_4pane_concurrent_pty_flood_responsiveness"
    "--skip=e2e_pty_flood_bounded_memory_and_pacing"
  ];

  meta = {
    description = "Cross-platform GPU terminal emulator and pure-Rust SSH client";
    homepage = "https://github.com/laolarou726/Pawsh";
    changelog = "https://github.com/laolarou726/Pawsh/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ yueyinqiu ];
    # Upstream supports Darwin and Windows as well, but I have no way to test
    # those platforms, and the Darwin/Windows packaging is nontrivial.
    platforms = lib.platforms.linux;
    mainProgram = "pawsh";
  };
})
