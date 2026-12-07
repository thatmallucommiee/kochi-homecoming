# Kochi: Homecoming — PC development setup

This branch is based on `ue5-rebuild` and adds a Windows starter script. It does not replace the existing project or modify the story.

## Project location

Open the native Unreal project at:

`UnrealProject/KochiHomecomingUE5/KochiHomecomingUE5.uproject`

The project descriptor targets Unreal Engine **5.8**. Install that engine version through the Epic Games Launcher before running the starter.

## One-click startup

1. Download the **pc-dev-bootstrap** branch as a ZIP from GitHub and extract the complete folder.
2. Install Unreal Engine 5.8 through the Epic Games Launcher.
3. Install Visual Studio 2022 Community with **Desktop development with C++** and a Windows 10/11 SDK.
4. Double-click `START_KOCHI_PC.bat` in the extracted repository root.
5. The script checks the machine, validates the project descriptor, locates Unreal Engine 5.8, compiles the Editor target, and opens the project at 1280×720 using DirectX 11 by default.

Optional PowerShell switches:

- `-EngineRoot "D:\Epic Games\UE_5.8"` — specify a non-standard engine installation.
- `-SkipBuild` — skip compilation when the Editor target has already been built.
- `-NoLaunch` — run checks/build without opening the editor.
- `-UseDX12` — use DirectX 12 instead of the default DirectX 11 launch flag.

The starter does not install Unreal Engine or Visual Studio automatically. Epic account login, engine licensing, and the Visual Studio installer require the PC owner.

## Low-spec hardware profile

The known development machine has:

- Intel Core i3-9100 (4 cores / 4 threads)
- 12 GB RAM
- Intel UHD Graphics 630 integrated GPU
- Windows 11 64-bit

This is a constrained machine for Unreal Engine 5. The current prototype's renderer settings avoid Lumen, virtual shadow maps, and Nanite dependencies, but the editor and C++ shader/build pipeline may still be slow or unstable. Epic's published UE5 recommendations list 32 GB RAM and 8 GB or more graphics memory; the machine is below those recommended specs. This setup is intended for source compilation, small blockout iteration, and basic editor playtests—not high-quality rendering or a large open-world production workload.

For the first session:

- Close browsers, launchers, and unrelated applications before the first build.
- Keep the editor window at 1280×720.
- Set Editor scalability to Low.
- Use the existing primitive blockout assets; do not import large texture or Nanite-heavy asset packs yet.
- Avoid running Android packaging until the Windows Editor build and playtest are stable.
- Keep the Windows page file system-managed; do not disable it.

## Android packaging is a later gate

An Android APK is **not** included or verified by this branch. After the Windows project opens and runs, configure the matching Android toolchain through Unreal Engine's Turnkey setup. Use Epic's version-matched Android documentation:

- [Android Support for Unreal Engine 5.8](https://dev.epicgames.com/documentation/unreal-engine/android-support-for-unreal-engine?application_version=5.8)
- [Automated Android SDK, NDK, and JDK Setup](https://dev.epicgames.com/documentation/unreal-engine/automated-android-sdk-ndk-and-jdk-setup-in-unreal-engine?application_version=5.8)
- [Unreal Engine hardware and software specifications](https://dev.epicgames.com/documentation/en-us/unreal-engine/hardware-and-software-specifications-for-unreal-engine)

## Verification status

The repository's Python validator checks project structure and selected source references. It is not a C++ compiler. A successful local Build.bat run is required to verify the Editor target. A separate Android BuildCookRun and an actual device test are required before claiming an APK works.
