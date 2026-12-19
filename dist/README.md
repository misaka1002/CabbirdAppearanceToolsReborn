# dist/

本目录由 Windows 构建后的 `packaging/package.ps1`（或 `build.cmd package`）填充：

- `AppearanceToolsReborn/`：可直接复制到 `Cabbird\plugins\` 的本地安装目录
  （`plugin.dll` + `manifest.json` + `locales/` + `profile/`）。
- `com.community.appearance-tools-1.6.0.zip`：第三方插件源 ZIP（根目录直接含
  `manifest.json`、`plugin.dll`、`locales/`、`profile/`）。

Linux 云主机没有 MSVC / mingw，未在此目录产出 `plugin.dll`；
请在 Windows x64 + VS2022/2026 + CMake 3.22+ 下按根目录 `README.md` 第 4 节构建。
