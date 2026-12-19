# CabbirdAppearanceToolsReborn

把 Cabbird（《蓝色星原：旅谣》Windows x64 插件平台，Unity 2022.3 IL2CPP，C ABI v1）
**v1.5.0 内置外观工具插件 AppearanceTools** 移植为可在 **Cabbird v1.6.0** 宿主加载的
独立第三方插件工程。

- **新插件 ID**：`com.community.appearance-tools`
- **插件版本**：`1.6.0`（移植版首个发布，对齐目标宿主 v1.6.0；与原插件自身 `1.0.0` 版本号无关）
- **目标宿主**：Cabbird v1.6.0（Windows x64）
- **许可**：AGPL-3.0-only（保留原作者署名 `Cabbird / CarolBicsi`，见 `LICENSE` / `NOTICE`）
- **构建产物**：`plugin.dll` + `manifest.json` + `locales/` + `profile/`

> ⚠️ **状态说明（务必先读）**：本工程在 Linux 云主机上完成源码移植与构建工程搭建，
> 该环境没有 MSVC，也没有 `x86_64-w64-mingw32-g++`，因此**未在 Linux 产出 `plugin.dll`**。
> 插件面向 Windows x64，**唯一可靠的编译验证路径是 Windows 10/11 + Visual Studio 2022
> （或 2026）+ CMake 3.22+**。源码与 SDK 头的静态核对结论见 [第 12 节](#12-linux-构建状态与已做核对)。

---

## 目录

1. [功能清单](#1-功能清单)
2. [与 v1.6.0 的兼容性说明（重要）](#2-与-v160-的兼容性说明重要)
3. [目录结构](#3-目录结构)
4. [Windows 构建](#4-windows-构建)
5. [安装到 v1.6.0 宿主](#5-安装到-v160-宿主)
6. [真机验证清单](#6-真机验证清单)
7. [故障排查](#7-故障排查)
8. [禁用与回退](#8-禁用与回退)
9. [许可与署名](#9-许可与署名)
10. [合规与风险提示](#10-合规与风险提示)
11. [二次开发与维护](#11-二次开发与维护)
12. [Linux 构建状态与已做核对](#12-linux-构建状态与已做核对)

---

## 1. 功能清单

移植自 v1.5.0 `plugins/AppearanceTools/`，业务逻辑源码**原样保留**（仅改 ID/版本/显示名与构建工程）。
功能均为**本地客户端外观/皮肤/角色试用**类，不修改服务器数据：

- **主角衣柜（Wardrobe）**：本地外观/服装切换与还原（`Restore wardrobe`）。
- **角色皮肤（Hero skins）**：角色皮肤解锁/试用开关。
- **奇波皮肤（Pet skins）**：宠物（奇波）皮肤解锁/试用开关。
- **宿舍外观（Dorm）**：宿舍背景/服装外观切换（依赖 `profile/compatibility.profile.json` 的宿舍结构快照）。
- **试用全部角色（Trial heroes）**：本地角色试用开关，以及等级/突破/星级/品阶/满级/满调律等本地参数（配置 schema `appearance-settings-v1`，11 个开关/数值键）。
- **本地记录文件**：默认 `skins.cfg`，支持导出（Save）/导入（Load）记录、清空本地记录（Clear）。
- **快捷键**：还原衣柜、刷新角色、清空记录、导出记录、导入记录（通过宿主 `cabbird.input` 与 `FeatureHotkeys` 绑定，可在插件设置中改键）。
- **多语言界面**：`locales/zh-CN.json`、`locales/zh-TW.json`，跟随宿主语言。
- **窗口**：通过 `cabbird.window` 注册独立窗口（默认打开，尺寸/位置由宿主持久化）。

> 上述功能是否在当前游戏版本真正生效，取决于游戏 IL2CPP 结构与 profile 快照，
> 见 [第 2.3 节](#23-没有解决什么运行时风险必须真机验证)。

---

## 2. 与 v1.6.0 的兼容性说明（重要）

### 2.1 为什么必须换 ID

v1.6.0 已删除该插件源码，并在宿主加载策略层把旧 ID **精确拉黑**。
`src/plugin/plugin_load_policy.cpp` 原文：

```cpp
if (id == "cabbird.dorm-outfit" || id == "cabbird.appearance-tools") {
    return "plugin has been retired by this host: " + std::string(id);
}
```

`docs/user-guide/built-in-plugins.md`（v1.6.0）说明：新宿主拒绝所有版本的
`cabbird.appearance-tools`，不再构建或发布该包；**限制由宿主同时检查包 manifest 和 DLL
描述符，包版本与 DLL 版本必须一致，适用于首次加载与热重载；仅修改 manifest 版本或插件目录名
不会让旧 DLL 获准加载。**

因此本工程：

1. 选用不在黑名单的新 ID **`com.community.appearance-tools`**（反向域名格式，与官方插件源
   示例 `com.example.my-plugin` 同风格；已全仓 grep 确认 v1.6.0 的 `src/`、`include/`、
   `docs/`、`examples/`、`pluginmaster.json` 中除 `plugin_load_policy.cpp` 与退休说明文档外，
   没有其它按该 ID 或 ID 前缀/命名空间的校验）。
2. **重新编译生成 `plugin.dll`**，而不是只改文件。

### 2.2 本工程做了哪些适配

| 项 | 处理 |
|---|---|
| 插件 ID | `plugin.cpp` 末尾 `CabbirdPluginEntryV1` 描述符与 `plugin/manifest.json` 均改为 `com.community.appearance-tools` |
| 插件版本 | 两处均改为 `1.6.0`，且**逐字一致**（宿主按 semver 规范化后做字符串精确比较，不一致会报 `plugin version mismatch between manifest and DLL descriptor`） |
| 显示名 | 描述符与 manifest 的 `name` 改为 `Appearance Tools (Reborn)`（仅展示用，不参与校验） |
| 窗口 ID | 保留 `appearance-tools`（`spec.id` 是宿主窗口标识，不是插件 ID；黑名单不查它，保留可延续原窗口布局） |
| SDK 头核对 | 已 `diff -rq` 比对 v1.5.0 与 v1.6.0 的 `include/`：本插件实际 include 的 `cabbird/sdk/...` 头**全部相同**；插件使用的 13 个服务 ID（`cabbird.core/ui/window/localization/unity.il2cpp/unity.method-hook/game-lifecycle/config/scheduler/storage/profile/json/input`）在 v1.6.0 全部存在；manifest 声明的 9 个 capability（`ui`、`ui-window`、`unity-il2cpp`、`interop-hook`、`configuration`、`scheduler`、`storage`、`json`、`input`）均为 v1.6.0 已知能力，**无需增删** |
| `plugin_support` 头 | 独立 SDK 包**不安装** `include/cabbird/plugin_support/`（官方文档明确：内建插件的 JSON 配置与 Azur 实体辅助头不属于独立 SDK 安装内容）。本工程把插件唯一依赖的 `feature_hotkeys.hpp` 及其闭包 `spatial.hpp`、`entity_position.hpp` 原样 vendor 到 `third_party/include/cabbird/plugin_support/`（v1.6.0 中这三个文件与 v1.5.0 相同，同为 AGPL-3.0-only），并加入 include 路径 |
| nlohmann/json | 插件 4 个翻译单元 `#include <nlohmann/json.hpp>`；独立工程用 `find_package(nlohmann_json 3.11.3 CONFIG)`，失败回退 `FetchContent` 固定版本 v3.11.3（SHA256 与主仓库 `cmake/CabbirdDependencies.cmake` 一致） |
| 构建工程 | 新增独立 `CMakeLists.txt`（`find_package(CabbirdSDK CONFIG REQUIRED)` + `cabbird_add_plugin`，Windows x64、C++20、`UNICODE/_UNICODE/WIN32_LEAN_AND_MEAN/NOMINMAX`、MSVC `/utf-8`）、`CMakePresets.json`、`build.cmd` |
| 打包/源索引 | `packaging/package.ps1`（生成 ZIP 与本地安装目录）、`packaging/pluginmaster.json`（第三方插件源索引模板） |
| 许可 | 复制 v1.6.0 仓库 `LICENSE`（AGPL-3.0-only 全文），新增 `NOTICE` 记录来源、署名与修改点 |

### 2.3 没有解决什么（运行时风险，必须真机验证）

- **换 ID 只能绕过宿主的“加载策略”，不能保证游戏当前版本的结构仍然有效。**
  插件的 `world*.cpp` 与 `profile/compatibility.profile.json` 依赖游戏 IL2CPP 的类名、方法名、
  字段、偏移与宿舍结构快照；游戏更新（例如 2026-12-17 前后的维护更新）后这些可能变化。
- `profile/compatibility.profile.json` 是 v1.5.0 时期的兼容快照（`contract: appearance-dorm-v1`，
  含 `dormSceneAck` 等布局数值，`symbols` 为空数组），**无法在 Linux 实测**，需在 Windows 真机
  按「诊断」页与运行日志验证绑定级别与降级情况。
- 服务返回 `UNAVAILABLE` 是宿主设计内的降级（服务未发布/未就绪），不是崩溃；插件对可选服务
  做了降级处理，但核心 IL2CPP 服务缺失时功能会不可用。
- 本工程**没有也不可能**在 Linux 验证 DLL 导出、MSVC 编译、Windows API（`Windows.h`、
  `GetTickCount64`）与宿主 ABI 调用；这些以 Windows 真机构建/运行结果为准。

---

## 3. 目录结构

```
CabbirdAppearanceToolsReborn/
├── README.md                     # 本文件（中文安装/构建/排障/合规说明）
├── LICENSE                       # AGPL-3.0-only 全文（取自 Cabbird 仓库）
├── NOTICE                        # 来源、原作者署名、修改点与第三方组件说明
├── CMakeLists.txt                # 独立插件工程（find_package(CabbirdSDK) + cabbird_add_plugin）
├── CMakePresets.json             # windows-vs2022 / windows-vs2026 预设
├── build.cmd                     # Windows 一键配置+构建（可选 package 打包）
├── plugin/                       # 移植后的插件源码与包数据（= 插件包源目录）
│   ├── plugin.cpp                # 入口 CabbirdPluginEntryV1（新 ID/版本/显示名）
│   ├── runtime.cpp / runtime.hpp # IL2CPP 封装、Hook、配置与记录
│   ├── world.cpp / world.hpp     # 世界/角色/皮肤等业务逻辑（约 2200 行，原样保留）
│   ├── world_dorm.cpp / .hpp     # 宿舍外观（约 1500 行，原样保留）
│   ├── world_wardrobe.cpp / .hpp # 主角衣柜（约 750 行，原样保留）
│   ├── appearance_unlock_policy.hpp
│   ├── manifest.json             # 包清单（新 ID/版本，与 DLL 描述符一致）
│   ├── locales/zh-CN.json
│   ├── locales/zh-TW.json
│   └── profile/compatibility.profile.json
├── third_party/include/
│   └── cabbird/plugin_support/   # vendor 的独立 SDK 未安装的助手头（3 个）
│       ├── feature_hotkeys.hpp
│       ├── spatial.hpp
│       └── entity_position.hpp
├── packaging/
│   ├── package.ps1               # 构建后打包：dist/*.zip、dist/AppearanceToolsReborn/、dist/pluginmaster.json
│   └── pluginmaster.json         # 第三方插件源索引模板（字段基底；CI 由 manifest 自动覆盖生成 dist 版）
├── .github/workflows/plugin.yml  # GitHub Actions：windows-2022 构建 + tag Release 发布 ZIP/源索引
├── docs/
│   └── 第三方插件源发布与安装.md  # Actions 自动构建发布、源 URL 安装、raw 源与本地自托管完整步骤
└── dist/                         # 构建/打包产物输出目录（构建后生成）
```

> `plugin/` 目录就是 `cabbird_add_plugin` 的 `MANIFEST` 所在目录；`SyncPluginPackage.cmake`
> 会把其同级的 `locales/`、`profile/`（以及可选 `assets/`）递归同步到包目录，最终包布局为
> `plugin.dll + manifest.json + locales/ + profile/`。

---

## 4. Windows 构建

### 4.1 前置要求

- **Windows 10/11 x64**（Cabbird 宿主仅 Windows x64）。
- **Visual Studio 2022**（安装「使用 C++ 的桌面开发」工作负载，含 MSVC 与 Windows SDK）；
  或 Visual Studio 2026（需 CMake 4.1+ 才能识别 `Visual Studio 18 2026` 生成器）。
- **CMake 3.22+**（`cmake --version` 确认；VS 自带 CMake 也可，`build.cmd` 会自动探测）。
- **Cabbird SDK**（见 4.2）。
- 首次配置需要联网下载 nlohmann/json 3.11.3（或预先安装/指定，见 4.5）。

### 4.2 获取 Cabbird SDK（三选一）

独立 SDK 包提供 `Cabbird::sdk` 接口目标、`cabbird_add_plugin` CMake 助手、冻结 ABI 快照与
示例；**不包含** `plugin_support/` 头（本工程已 vendor）。

1. **从 v1.6.0 源码构建并暂存 SDK（最稳妥，版本严格对齐）**
   克隆 `https://github.com/CabbirdAP/Cabbird`，切到 `v1.6.0` 标签，在仓库根运行：
   ```bat
   build.cmd package
   ```
   完成后 SDK 组件暂存到 `.build\windows-vs2022\package\sdk\`（VS2026 为
   `.build\windows-vs2026\package\sdk\`）。该前缀下应有
   `lib\cmake\CabbirdSDK\CabbirdSDKConfig.cmake`、`include\cabbird\sdk\`、
   `share\cabbird\abi\cabbird-sdk-v1-windows-x64.json`。

2. **GitHub Release 资产**
   打开 `https://github.com/CabbirdAP/Cabbird/releases`，在 v1.6.0（或更新）Release 中下载
   SDK 归档（资产名以 Release 页面实际列出为准，通常为 `Cabbird-sdk-*.zip` 之类），解压到
   任意目录，使 `<前缀>\lib\cmake\CabbirdSDK\CabbirdSDKConfig.cmake` 存在。

3. **CabbirdPluginTemplate 模板仓库**
   `https://github.com/CabbirdAP/CabbirdPluginTemplate`（官方独立插件模板，含公开 SDK 消费、
   中文本地化、宿主管理窗口与 GitHub Actions 打包发布）。可「Use this template」后把本工程的
   `plugin/`、`third_party/` 与 `CMakeLists.txt` 合并进去；其 SDK 获取方式以模板 README 为准。

### 4.3 一键构建

在本工程根目录（`CabbirdAppearanceToolsReborn\`）打开 **x64 Native Tools Command Prompt for VS 2022**
或普通 `cmd` / PowerShell：

```bat
rem 自动探测 VS/CMake，默认 windows-vs2022 预设，构建 RelWithDebInfo
build.cmd

rem 构建并在成功后运行 packaging\package.ps1 生成 dist\ 下的 ZIP 与本地安装目录
build.cmd package

rem 显式指定 SDK 前缀（含 lib\cmake\CabbirdSDK）
build.cmd package "C:\sdk\CabbirdSDK"

rem 或用环境变量指定 SDK 前缀
set CABBIRD_SDK_ROOT=C:\sdk\CabbirdSDK
build.cmd package

rem 强制使用 VS2026 预设（需 CMake 4.1+）
build.cmd vs2026 package
```

`build.cmd` 等价于：

```bat
cmake --preset windows-vs2022 -DCabbirdSDK_DIR=<SDK前缀>\lib\cmake\CabbirdSDK
cmake --build --preset windows-vs2022-relwithdebinfo --parallel
```

也可以手动配置（不用预设）：

```bat
cmake -S . -B build -G "Visual Studio 17 2022" -A x64 ^
      -DCabbirdSDK_DIR=C:/sdk/CabbirdSDK/lib/cmake/CabbirdSDK
cmake --build build --config RelWithDebInfo --parallel
```

### 4.4 构建产物

- **插件包目录**：`.build\windows-vs2022\packages\AppearanceToolsReborn\`
  内含 `plugin.dll`、`manifest.json`、`locales\`、`profile\`（由 `cabbird_add_plugin` 的
  包数据目标自动同步）。
- **打包产物**（`build.cmd package` 或 `powershell -File packaging\package.ps1`）：
  - `dist\com.community.appearance-tools-1.6.0.zip`（ZIP 根直接是 `manifest.json`/`plugin.dll`/
    `locales/`/`profile/`，供第三方插件源安装）；
  - `dist\AppearanceToolsReborn\`（可直接复制到 `Cabbird\plugins\` 的本地安装目录）；
  - `dist\pluginmaster.json`（第三方插件源索引，由 `packaging/pluginmaster.json` 模板与
    `plugin/manifest.json` 自动生成；传 `-Repository OWNER/REPOSITORY` 或在 GitHub Actions 中
    由 `GITHUB_REPOSITORY` 注入真实下载 URL，详见 `docs/第三方插件源发布与安装.md`）。
- **离线校验**（可选）：若 SDK/Tools 组件提供 `cabbird-plugin.exe`，可运行
  `cabbird-plugin validate .build\windows-vs2022\packages\AppearanceToolsReborn`
  （不加载 DLL、不连接游戏；会按宿主服务权限规则检查 manifest 与能力声明）。

### 4.5 依赖与离线说明

- **nlohmann/json 3.11.3**：默认 `find_package` 失败后由 `FetchContent` 从
  `https://github.com/nlohmann/json/releases/download/v3.11.3/json.tar.xz` 下载（SHA256
  `d6c65aca6b1ed68e7a182f4757257b107ae403032760ed6ef121c9d55e81757d`）。
  离线环境可：
  - 预装 nlohmann_json 并通过 `-Dnlohmann_json_DIR=<前缀>/lib/cmake/nlohmann_json` 指定；或
  - 预先把 `json.tar.xz` 放到本地，用 `FETCHCONTENT_SOURCE_DIR_NLOHMANN_JSON` 指向解压目录。
- **SDK 路径**：`-DCabbirdSDK_DIR` 优先；其次 `CABBIRD_SDK_ROOT` 环境变量；最后走 CMake
  默认搜索路径与 `CMAKE_PREFIX_PATH`。
- 构建配置仅支持 Windows x64（`CMakeLists.txt` 有平台守卫，非 Windows x64 会直接 FATAL_ERROR）。

---

## 5. 安装到 v1.6.0 宿主

### 5.1 方式 A：本地插件目录（推荐先这样验证）

1. 找到 Cabbird 运行根目录：与 `CabbirdLauncher.exe` 同级的 `Cabbird\` 目录
   （运行包布局见 `docs/user-guide/installation.md`：`Cabbird\plugins\<插件目录>\{plugin.dll,manifest.json,...}`）。
2. 把 `dist\AppearanceToolsReborn\` **整个文件夹**复制到 `Cabbird\plugins\` 下，例如：
   ```
   Cabbird\plugins\AppearanceToolsReborn\
       plugin.dll
       manifest.json
       locales\zh-CN.json
       locales\zh-TW.json
       profile\compatibility.profile.json
   ```
   目录名可任意（宿主扫描插件根下任意目录名的 `manifest.json`），但建议保持 `AppearanceToolsReborn`。
3. 启动 `CabbirdLauncher.exe`，在插件管理/启用界面启用 `Appearance Tools (Reborn)`
   （启用状态记录在 `Cabbird\config\plugin-enablement.json`；升级覆盖 `Cabbird\` 时注意备份该文件）。
4. 插件窗口默认 `default_open=1`，应自动出现；若未出现，在插件窗口列表中手动打开，或用绑定的
   快捷键。首次加载请观察日志（见 5.3）。

> 注意：**不要**把 v1.5.0 旧版 `cabbird.appearance-tools` 的 DLL 直接拷进 v1.6.0——
> 旧 ID 会被 `plugin_load_policy.cpp` 拒绝（`plugin has been retired by this host`），
> 且 manifest 与 DLL 描述符版本不一致也会被拒载。

### 5.2 方式 B：第三方插件源（ZIP + pluginmaster.json）

适用于想通过宿主「插件 → 第三方插件」界面安装/更新的场景。

> **推荐做法（无需本地装 VS）**：直接用本工程自带的 `.github/workflows/plugin.yml`，
> 推送到 GitHub 并打 `v1.6.0` tag，Actions 会在 Windows 云端自动构建、打包并把
> ZIP 与 `pluginmaster.json` 发布到 Release；随后在宿主粘贴
> `https://github.com/OWNER/REPOSITORY/releases/latest/download/pluginmaster.json` 即可安装。
> 完整步骤（含 raw main 源、本地自托管、FAQ）见
> [docs/第三方插件源发布与安装.md](docs/第三方插件源发布与安装.md)。

1. **发布 ZIP**：把 `dist\com.community.appearance-tools-1.6.0.zip` 上传到固定版本 HTTPS 地址，
   例如 GitHub Releases：
   `https://github.com/OWNER/REPOSITORY/releases/download/v1.6.0/com.community.appearance-tools-1.6.0.zip`
   （ZIP 根目录必须直接包含 `manifest.json`、`plugin.dll` 与 `locales/`、`profile/`，
   **不能再套一层插件目录**；`packaging/package.ps1` 已按此布局打包）。
2. **填写源索引**：编辑 `packaging/pluginmaster.json`，把 `OWNER/REPOSITORY` 与下载 URL
   替换为真实地址。`InternalName`（`com.community.appearance-tools`）、`Version`（`1.6.0`）、
   `ApiMajor`（`1`）、`Games`（`["ap"]`）必须与包内 `manifest.json` 完全一致。
3. **托管索引**：把 `pluginmaster.json` 放到返回 JSON 数组的 HTTPS 直链，例如：
   - GitHub Releases 稳定链接：`https://github.com/OWNER/REPOSITORY/releases/latest/download/pluginmaster.json`
     （目录链接稳定，目录内 ZIP 链接仍指向固定版本）；或
   - 任意静态托管 / raw 直链（**不能**用 GitHub 仓库首页）。
4. **宿主侧操作**：打开 `插件 → 第三方插件`，确认**总开关**与该源的**源开关**已打开，
   填入/刷新源 URL 后刷新目录，找到 `Appearance Tools (Reborn)` 并安装。
5. 源尚未收录插件时列表为空属正常；出现 `第三方插件服务尚未就绪` / `提供者不可用` 是宿主侧
   仓储服务未发布，不是链接写错（见 `docs/user-guide/troubleshooting.md` §5）。

### 5.3 验证安装与日志

- **诊断页**：`设置 → 高级 → 开发者模式` 打开 `诊断 → 开发者`，查看「包 / 依赖 / 已发布服务」
  与服务图；`诊断 → 概览 → 游戏运行时与 Profile`、`诊断 → 开发者 → Unity 兼容性` 查看
  Profile 绑定级别与 IL2CPP 兼容情况。
- **运行日志**：
  - `Cabbird\logs\cabbird-runtime.jsonl`（运行时结构化日志，`core_main.cpp` 中
    `log_directory = runtime_root / "logs"`）；
  - 同目录/根目录下还可能有 `Cabbird\cabbird-runtime.log`、`cabbird-platform.log`、
    `cabbird-pipe-error.log`（以真机实际文件为准）。
- **命令行诊断**（可选）：`cabbird-cli.exe --pid <游戏PID> plugins/status` 与
  `cabbird-cli.exe --pid <PID> profile`（见 `docs/user-guide/troubleshooting.md` §6）。

---

## 6. 真机验证清单

在 Windows 真机（当前游戏版本）按顺序确认：

1. **加载阶段**：插件出现在插件列表，无 `plugin has been retired`、
   `plugin identity mismatch`、`plugin version mismatch`、能力审计（`UnknownCapability`）等拒绝日志；
   `on_load` 返回 OK（必需服务缺失会中止加载，本插件声明的服务均为 v1.6.0 已知服务）。
2. **窗口与界面**：`Appearance Tools (Reborn)` 窗口正常渲染，`zh-CN`/`zh-TW` 文案正确；
   窗口位置/尺寸可被宿主持久化。
3. **功能开关**：11 个配置项（`unlockWardrobe`、`unlockHeroSkins`、`unlockPetSkins`、
   `unlockDormSkins`、`unlockAllHeroes`、`heroLevel`、`heroRank`、`heroStar`、`heroGrade`、
   `heroMaxLevel`、`heroMaxTuning`）可切换并持久化到 `skins.cfg`；导出/导入/清空记录可用。
4. **热键**：5 个动作（还原衣柜/刷新角色/清空记录/导出/导入）可绑定并触发。
5. **游戏内效果**：衣柜、角色皮肤、奇波皮肤、宿舍外观、试用角色在**当前游戏版本**实际生效；
   若某功能无效果或报 `error.feature` / `error.operation`，优先怀疑 IL2CPP 结构或 profile 失效
   （见第 7 节），不要据此在 Linux 侧推断。
6. **Profile 兼容**：`诊断 → 概览 → 游戏运行时与 Profile` 中 `appearance-dorm-v1` 绑定级别
   正常；若降级/未绑定，按 `docs/api-reference/compatibility-profiles.md` 与主仓库
   `tools/check_plugin_profiles.ps1` 的流程更新 `profile/compatibility.profile.json` 后重新构建。
7. **热重载**（可选）：替换 `plugin.dll` 后宿主热重载应通过（manifest 与 DLL 版本仍需一致；
   版本号变更时两处同步修改并重新编译）。

---

## 7. 故障排查

| 现象 / 日志关键字 | 可能原因 | 处理 |
|---|---|---|
| `plugin has been retired by this host: com.community.appearance-tools` | DLL 仍是旧 ID（未重编译），或加载的是旧目录 | 确认 `plugin.cpp` 描述符与 `manifest.json` 均为新 ID；重新 `build.cmd`；删除旧 `Cabbird\plugins\cabbird.appearance-tools` 目录 |
| `plugin identity mismatch: manifest=... descriptor=...` | manifest 的 id 与 DLL 描述符 id 不一致 | 两处改成完全相同的 `com.community.appearance-tools`，重新编译 |
| `plugin version mismatch between manifest and DLL descriptor` | manifest 版本与描述符版本字符串不一致（宿主按 semver 规范化后精确比较） | 两处版本逐字一致（当前均为 `1.6.0`），重新编译；不要只改 manifest |
| 插件列表里看不到 / 不出现 | 目录布局错误（ZIP 套了一层目录）、未启用、第三方源总开关/源开关未开、源 URL 非 JSON 直链 | 按 5.1/5.2 检查目录与开关；用 `cabbird-plugin validate` 校验包；看诊断页「包/依赖/已发布服务」 |
| `UnknownCapability` / 能力审计拒绝 | manifest 声明了宿主不认识的 capability | 本工程已核对 9 个 capability 均为 v1.6.0 已知；若自行增删，对照 `docs/developer-guide/plugin-development.md` 与宿主能力策略 |
| 服务 `UNAVAILABLE` / `提供者不可用` | 服务未发布或未就绪（设计内降级） | 看诊断页服务图；确认宿主版本与插件声明的 `minVersion`；核心 IL2CPP 服务缺失时功能不可用属预期 |
| 窗口不出现 | 窗口未注册成功、被最小化/关闭、`default_open` 未生效 | 插件窗口列表手动打开；检查 `cabbird-runtime.jsonl` 中 `register_window` 错误；重启宿主 |
| 开关可点但游戏内无效果 / `error.feature` / `error.operation` | 游戏更新后 IL2CPP 类名/方法/字段/偏移变化，或 profile 快照失效 | 真机诊断页与日志定位；更新 `profile/compatibility.profile.json` 与 `world*.cpp` 适配后重新构建；本工程不保证跨游戏版本有效 |
| 宿舍外观不生效 | `appearance-dorm-v1` profile 未绑定/布局数值过期 | 查看 Profile 绑定级别；按兼容资料文档更新 profile；必要时在 Windows 真机用宿主诊断工具重新采集 |
| 第三方源列表为空 | URL 不是返回 JSON 数组的 HTTPS 直链、源开关关闭、缓存失败 | 用浏览器直接打开 URL 确认是 JSON 数组；检查 `插件 → 第三方插件` 总开关/源开关；刷新目录 |
| 启动器提示「第三方插件已暂停」 | 启动器恢复面板暂停了全部第三方插件 | 在启动器「恢复」面板解除暂停（`docs/user-guide/troubleshooting.md` §7） |
| 加载后宿主崩溃/异常 | DLL 与宿主 ABI/运行时不匹配、编译工具链不一致 | 确认用 VS2022/2026 x64 + C++20 构建、SDK 版本为 v1.6.0；保留日志并在 Windows 真机复现；回退删除插件目录（第 8 节） |

---

## 8. 禁用与回退

- **临时禁用**：在宿主插件管理界面关闭 `Appearance Tools (Reborn)`；启用状态保存在
  `Cabbird\config\plugin-enablement.json`。
- **彻底移除（本地安装）**：删除 `Cabbird\plugins\AppearanceToolsReborn\` 整个目录
  （或你复制时使用的目录名），重启 `CabbirdLauncher.exe`。
- **移除第三方源安装**：在 `插件 → 第三方插件` 中卸载该插件；如需停止源更新，在源管理中关闭
  或删除 `packaging/pluginmaster.json` 对应的源条目（宿主源配置在
  `Cabbird\config\plugin-repositories.json`）。
- **恢复旧版外观工具**：v1.6.0 宿主**不会**加载 `cabbird.appearance-tools`（黑名单），因此不能把
  v1.5.0 旧 DLL 直接拷入 v1.6.0。若必须使用旧版，请整体恢复 **v1.5.0 宿主运行包**
  （含其内置 `AppearanceTools` 插件），并先备份 `Cabbird\config\` 下的启用/源配置。
- **升级宿主前备份**：`Cabbird\config\plugin-enablement.json`、
  `Cabbird\config\plugin-repositories.json` 与本插件目录；升级覆盖 `Cabbird\` 时注意保留。
- **记录文件**：插件本地记录默认 `skins.cfg`（位于插件/宿主数据目录，具体路径以运行日志为准），
  卸载前可用插件内「导出记录」备份。

---

## 9. 许可与署名

- 本衍生件整体按 **AGPL-3.0-only** 发布（见 `LICENSE`，全文取自 Cabbird 仓库）。
- 原始插件：**Cabbird / CarolBicsi**，来源 Cabbird 仓库 tag `v1.5.0` 的
  `plugins/AppearanceTools/`（`plugin.cpp`、`runtime.*`、`world*.cpp`、
  `appearance_unlock_policy.hpp`、`manifest.json`、`locales/`、`profile/`）。
- 衍生件必须保留 AGPL-3.0-only 许可、原作者署名与 `LICENSE`/`NOTICE`；若通过网络提供服务
  （如托管插件源），需按 AGPL 第 13 条向使用者提供对应源码。
- 随工程 vendor 的 `third_party/include/cabbird/plugin_support/` 三个头文件来自 Cabbird
  v1.6.0 `include/`，同为 AGPL-3.0-only。
- 构建时获取的 **nlohmann/json 3.11.3** 为 MIT License；Cabbird SDK 头与 CMake 助手为
  AGPL-3.0-only，由用户自行获取的 SDK 包提供。

---

## 10. 合规与风险提示

- 本工程仅用于**个人研究与本地客户端外观/皮肤/角色试用**类插件的移植与构建；插件源码注释
  表明其为本地渲染/原生 intent，不修改服务器数据。
- **不得**用于反作弊绕过、注入检测规避、联机作弊、付费破解或任何破坏游戏公平性/服务端的行为；
  **不修改游戏官方文件**，不分发游戏资源或付费内容。
- 请遵守《蓝色星原：旅谣》的用户协议与相关法律法规；外观/试用类功能可能随游戏更新失效，
  也可能被游戏运营方判定为违规。**使用本插件的一切风险由使用者自行承担**，作者与移植者
  不提供任何担保，也不对游戏账号封禁、数据损失或其他后果负责。
- 本工程与 Cabbird 官方、游戏运营方无隶属关系；`Cabbird` 名称与商标归其各自权利人所有。

---

## 11. 二次开发与维护

- **改 ID / 版本时三处必须同步**：
  1. `plugin/plugin.cpp` 末尾 `CabbirdPluginEntryV1` 描述符的 `StringView("...")` id 与 version；
  2. `plugin/manifest.json` 的 `id` 与 `version`；
  3. `packaging/pluginmaster.json` 的 `InternalName` 与 `Version`（发布源索引时）。
  版本字符串必须逐字一致（宿主按 semver 规范化后比较）。
- **改源码后**：`build.cmd package` 重新构建并打包；用 `cabbird-plugin validate` 离线校验；
  替换 `Cabbird\plugins\<目录>\` 中的 `plugin.dll`（或走热重载）。
- **游戏结构适配**：`world*.cpp` 与 `profile/compatibility.profile.json` 是主要维护面；
  兼容资料见 v1.6.0 仓库 `docs/api-reference/compatibility-profiles.md`，
  可用主仓库 `tools/check_plugin_profiles.ps1` 校验 profile 后再构建。
- **SDK 升级**：若未来目标宿主升级到更新的 v1.x，先 `diff -rq` 新旧 `include/` 与
  `abi/cabbird-sdk-v1-windows-x64.json`，核对本插件使用的服务 ID/结构体/函数签名；
  ABI 主版本仍为 1 时通常只需重新编译，若出现 breaking change 再按新头适配。
- **插件源发布**：本工程已自带 `.github/workflows/plugin.yml`（Windows 云端构建 + tag Release
  发布 ZIP/`pluginmaster.json`），操作步骤见 [docs/第三方插件源发布与安装.md](docs/第三方插件源发布与安装.md)；
  宿主侧源格式另可参考 v1.6.0 `docs/developer-guide/plugin-development.md`「发布到插件源」与
  `CabbirdPluginTemplate` 仓库的 GitHub Actions 流程。

---

## 12. Linux 构建状态与已做核对

**当前环境**：Linux 云主机（git/cmake/g++/gcc 可用；无 MSVC；`x86_64-w64-mingw32-g++` 不存在）。

**已完成的静态/源码核对（不依赖 Windows 编译）**：

- 全仓 grep 确认 v1.6.0 中旧 ID `cabbird.appearance-tools` 仅出现在
  `src/plugin/plugin_load_policy.cpp`（黑名单）与 `docs/user-guide/built-in-plugins.md`（退休说明）；
  未发现按 ID 前缀/命名空间的其它校验；反向域名 ID（`com.community.*`）符合官方插件源示例格式。
- `diff -rq /tmp/cb/v150/include /tmp/cb/v160/include`：本插件实际包含的 `cabbird/sdk/...`
  头文件无差异；插件使用的 13 个服务 ID 与 9 个 capability 在 v1.6.0 全部存在且被能力策略识别。
- 宿主一致性校验代码已核对：`plugin_manager.cpp`（manifest id/version vs DLL 描述符，
  `plugin identity mismatch` / `plugin version mismatch between manifest and DLL descriptor`）与
  `plugin_host.cpp`（黑名单 + 重复 ID + `on_load`）。
- `plugin/manifest.json` 为合法 JSON，`id`/`version` 已与 `plugin.cpp` 描述符对齐；
  `packaging/pluginmaster.json` 字段与 v1.6.0 `pluginmaster.json` 格式一致。
- include 闭包核对：插件仅依赖标准库、`nlohmann/json.hpp`、`cabbird/sdk/*` 与
  `cabbird/plugin_support/feature_hotkeys.hpp`（及其闭包 `spatial.hpp`/`entity_position.hpp`），
  后三者已 vendor。

**未能在 Linux 验证（必须 Windows 真机/真工具链完成）**：

- MSVC 编译与链接、`plugin.dll` 导出符号 `CabbirdPluginEntryV1`、Windows API（`Windows.h`、
  `GetTickCount64`）与 SDK 头的实际编译；
- 宿主加载、manifest/DLL 一致性校验、能力审计与热重载；
- 游戏 IL2CPP 类名/方法/字段/偏移与 `profile/compatibility.profile.json` 的运行时有效性；
- 窗口渲染、热键、记录文件与全部游戏内功能效果。

若后续在 Linux 安装了 mingw-w64 交叉工具链，可尝试
`x86_64-w64-mingw32-cmake` 配置交叉编译；但 SDK 头面向 Windows 目标且可能依赖 MSVC 特性，
**交叉编译不保证成功**，即使产出 DLL 也仍需在 Windows 真机完成上述运行时验证。
