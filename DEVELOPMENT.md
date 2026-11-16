# Developing KFExtZedChain

This directory is an independent Git repository. Commit and branch here when
changing this mod; its history is separate from the native server extension and
the other mods. The initial commit records the existing implemented version.
Repository: https://github.com/iammobius1/KFExtZedChain. No release tags have been assigned.

## Shared development tools

The current compiler and packaging helpers remain in the
companion `kf1-server-extension` checkout. That is a development-tool dependency,
not a runtime dependency on the native extension. The packaged mod can be
installed independently as described in README.md.

Keep this checkout at `<extension-checkout>/mods/KFExtZedChain`. Clone it into that directory and check out the commit recorded
in the companion's `mods/repositories.json`. The companion ignores this checkout;
cloning the companion alone will not populate these sources. These are separate
repositories, not Git submodules, so `git submodule update` does not fetch them.

Run these commands **from the companion extension repository root**, using an
owned KF1 SDK that matches its supported packages:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File tools/compile-script.ps1 -SdkDirectory PATH_TO_KF1_SDK -Package KFExtZedChain -SourceDirectory mods/KFExtZedChain
powershell.exe -NoProfile -ExecutionPolicy Bypass -File tools/package-mods.ps1 -Package KFExtZedChain
```

Compilation uses a disposable SDK copy and records its output in the companion's
`private/compiled-KFExtZedChain-path.txt`. Packaging produces
`build/mods/KFExtZedChain.zip`. Existing INIs on a server are not build inputs and should
be preserved when upgrading. Source, `.ucl` metadata and `.ini.example` defaults
belong in Git; generated binaries, installed INIs, logs and vendor assets do not.
The helper uses the Windows SDK compiler; the resulting UnrealScript package is
used by the Linux dedicated server as well.

## Editing and recording changes

```sh
git status
git switch -c descriptive-change-name
# Edit source and validate the changed behavior.
git add Classes README.md
git commit -m "Describe the resulting behavior"
```

Validate gameplay changes before deploying them.
Live servers must not be changed or restarted without explicit authorization.
After integrating a new mod commit, update its entry in the companion's
`mods/repositories.json`; that file is an integration baseline, not an automatic
checkout mechanism. Source control does not deploy packages to a server.

Licensing for these mods has not yet been selected. No license is assigned by
this repository split; the separate ModernAdmin project's license is not
implicitly applied here.
