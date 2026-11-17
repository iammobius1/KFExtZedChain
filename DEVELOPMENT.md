# Build KFExtZedChain

Use a Windows KF1 development install with the Killing Floor SDK and `System/UCC.exe`. The resulting package runs on Windows and Linux dedicated servers.

1. Copy this repository’s `Classes` directory to `<SDK>/KFExtZedChain/Classes`, alongside the SDK’s `System` directory. Use a clean package source directory for each build.
2. In `<SDK>/System`, copy `Default.ini` to `KFExtZedChainBuild.ini`. Under `[Editor.EditorEngine]`, add `EditPackages=KFExtZedChain` immediately after the last stock `EditPackages=` line. Keep the stock entries in their original order.
3. If rebuilding, move the previous `System/KFExtZedChain.u` outside the SDK first. UCC skips packages that already exist. From `<SDK>/System`, run this in PowerShell:

   ```powershell
   .\UCC.exe make ini=KFExtZedChainBuild.ini -nohomedir
   ```

4. Check for a successful exit and a new `System/KFExtZedChain.u`. Install that file alongside the repository’s `KFExtZedChain.ucl` using the [server instructions](README.md). The example INI is optional.

UCC emits seven class-name warnings for `Chain2` through `Chain8`. These are the numbered route settings classes.

To distribute a build, put the compiled `.u`, the `.ucl` and the example INI under `System/`. Include the matching source, build instructions and [license](LICENSE) with the archive. SDK and game files stay in the development install.
