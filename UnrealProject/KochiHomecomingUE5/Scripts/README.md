# Project scripts

- `ValidateProject.py` checks the Unreal project descriptor, required C++ source files, input mappings, selected world/objective alignments, and truthful build-status metadata. It is a structure check, not a substitute for UnrealBuildTool.
- `Start-KochiHomecoming.ps1` is the Windows PC bootstrap. It detects the local hardware, checks the UE 5.8 and Visual Studio C++ installations, runs the Python validator when available, builds the Editor target, and opens the project in a 1280×720 window.
- `BuildAndroid.ps1` packages Android arm64 after the matching Android SDK, NDK, and JDK are configured in the installed engine.

Run the Windows bootstrap from the repository root with `START_KOCHI_PC.bat`. Read `PC_DEVELOPMENT_SETUP.md` before the first build.
