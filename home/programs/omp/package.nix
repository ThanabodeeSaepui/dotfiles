{
  lib,
  stdenv,
  src,
  autoPatchelfHook,
  makeWrapper,
  patchelf,
  bun,
  fixDtVerdef ? "${./fix-dt-verdef.ts}",
}:
stdenv.mkDerivation (finalAttrs: {
  pname = "omp";
  version = "latest";

  # Prebuilt upstream release binary (Bun-compiled single executable), supplied
  # by the `omp` flake input (releases/latest/download/omp-linux-x64).
  inherit src;

  dontUnpack = true;
  dontConfigure = true;
  dontBuild = true;
  dontStrip = true;

  nativeBuildInputs = [
    autoPatchelfHook
    makeWrapper
    patchelf
    bun
  ];
  buildInputs = [ stdenv.cc.cc.lib ];

  installPhase = ''
    runHook preInstall
    install -Dm755 "$src" "$out/bin/omp"
    runHook postInstall
  '';

  # Same Linux fixup as upstream nix/package.nix:
  # - preload libstdc++ so runtime-downloaded addons (onnxruntime-node etc.)
  #   dlopen'd by the main process resolve it on NixOS.
  # - expose libstdc++/libgcc_s to inference worker subprocesses via
  #   OMP_NATIVE_LIBRARY_PATH.
  postFixup = ''
    patchelf --add-needed libstdc++.so.6 "$out/bin/omp"
    wrapProgram "$out/bin/omp" \
      --set-default OMP_NATIVE_LIBRARY_PATH "${lib.makeLibraryPath [ stdenv.cc.cc.lib ]}"
  '';

  # patchelf grows .dynamic and leaves DT_VERDEF stale, which makes Bun-compiled
  # executables SIGSEGV in the loader (upstream issue #9881). Must run after
  # autoPatchelfHook's fixup pass; wrapProgram moved the ELF to .omp-wrapped.
  preInstallCheck = ''
    bun ${fixDtVerdef} "$out/bin/.omp-wrapped"
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    smokeOutput="$(HOME="$TMPDIR" "$out/bin/omp" --smoke-test)"
    grep -q "smoke-test: ok" <<<"$smokeOutput"
    runHook postInstallCheck
  '';

  meta = {
    description = "Terminal-based coding agent with multi-model support";
    homepage = "https://omp.sh";
    changelog = "https://github.com/can1357/oh-my-pi/releases";
    license = lib.licenses.mit;
    mainProgram = "omp";
    platforms = [ "x86_64-linux" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
})
