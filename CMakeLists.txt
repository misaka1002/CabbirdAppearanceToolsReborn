# CabbirdAppearanceToolsReborn
# 独立第三方插件工程：把 Cabbird v1.5.0 内置 AppearanceTools 移植到 v1.6.0 宿主。
#
# 目标平台：Windows x64（Cabbird 宿主为 Windows x64 / Unity 2022.3 IL2CPP）。
# 依赖：
#   1. CabbirdSDK（CONFIG 包，提供 Cabbird::sdk 与 cabbird_add_plugin）
#      获取方式见 README.md「Windows 构建」。配置时传：
#        -DCabbirdSDK_DIR=C:/path/to/CabbirdSDK/lib/cmake/CabbirdSDK
#      或设置环境变量 CABBIRD_SDK_ROOT 指向 SDK 安装前缀。
#   2. nlohmann/json 3.11.3（插件源码 #include <nlohmann/json.hpp>）。
#      若系统/SDK 已提供则直接使用；否则首次配置时从 GitHub 下载（需联网），
#      离线环境请预先 find_package 或用 -Dnlohmann_json_DIR=... 指定。
#
# 构建（VS2022 开发者命令提示符，或直接运行 build.cmd）：
#   cmake -S . -B build -G "Visual Studio 17 2022" -A x64 ^
#         -DCabbirdSDK_DIR=C:/path/to/CabbirdSDK/lib/cmake/CabbirdSDK
#   cmake --build build --config RelWithDebInfo --parallel
# 产物：build/packages/AppearanceToolsReborn/plugin.dll（同目录含 manifest.json/locales/profile）

cmake_minimum_required(VERSION 3.22)
project(CabbirdAppearanceToolsReborn LANGUAGES CXX)

# --- 平台守卫：本插件只面向 Windows x64 宿主 ---
if(NOT WIN32 OR NOT CMAKE_SIZEOF_VOID_P EQUAL 8)
    message(FATAL_ERROR
        "This plugin targets Windows x64 only (Cabbird host). "
        "Configure with the Visual Studio 2022/2026 x64 generator.")
endif()

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

# --- 定位 Cabbird SDK 包 ---
if(NOT CabbirdSDK_DIR AND DEFINED ENV{CABBIRD_SDK_ROOT})
    set(CabbirdSDK_DIR "$ENV{CABBIRD_SDK_ROOT}/lib/cmake/CabbirdSDK"
        CACHE PATH "CabbirdSDK CMake package directory")
endif()
find_package(CabbirdSDK CONFIG REQUIRED)

# --- nlohmann/json（与 Cabbird 主仓库固定版本一致：3.11.3） ---
find_package(nlohmann_json 3.11.3 CONFIG QUIET)
if(NOT nlohmann_json_FOUND)
    include(FetchContent)
    set(JSON_BuildTests OFF CACHE INTERNAL "")
    set(JSON_Install OFF CACHE INTERNAL "")
    set(JSON_MultipleHeaders OFF CACHE INTERNAL "")
    FetchContent_Declare(
        nlohmann_json
        URL https://github.com/nlohmann/json/releases/download/v3.11.3/json.tar.xz
        URL_HASH SHA256=d6c65aca6b1ed68e7a182f4757257b107ae403032760ed6ef121c9d55e81757d
        DOWNLOAD_EXTRACT_TIMESTAMP TRUE
    )
    FetchContent_MakeAvailable(nlohmann_json)
endif()

# --- 插件目标 ---
set(PLUGIN_TARGET AppearanceToolsReborn)
set(PLUGIN_PACKAGE_NAME AppearanceToolsReborn)

cabbird_add_plugin(${PLUGIN_TARGET}
    SOURCES
        plugin/plugin.cpp
        plugin/runtime.cpp
        plugin/world.cpp
        plugin/world_dorm.cpp
        plugin/world_wardrobe.cpp
    MANIFEST plugin/manifest.json
    PACKAGE_NAME ${PLUGIN_PACKAGE_NAME}
    OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/packages/${PLUGIN_PACKAGE_NAME}")

# 插件源码使用 nlohmann/json（与 v1.5.0 内置构建一致）。
target_link_libraries(${PLUGIN_TARGET} PRIVATE nlohmann_json::nlohmann_json)

# 独立 SDK 包只安装 cabbird/sdk/ 公共头；插件使用的 cabbird/plugin_support/
# 助手头（feature_hotkeys.hpp 及其依赖 spatial.hpp / entity_position.hpp）
# 不属于 SDK 安装内容，已随工程 vendored 到 third_party/include/。
target_include_directories(${PLUGIN_TARGET} PRIVATE
    "${CMAKE_CURRENT_SOURCE_DIR}/third_party/include")

# 与上游内置插件一致：源码为 UTF-8（含中文注释/字符串），MSVC 需 /utf-8。
if(MSVC)
    target_compile_options(${PLUGIN_TARGET} PRIVATE /utf-8)
endif()

# 与官方示例一致的 Windows 目标宏。
target_compile_definitions(${PLUGIN_TARGET} PRIVATE
    UNICODE _UNICODE WIN32_LEAN_AND_MEAN NOMINMAX)

# 可选：构建后用宿主自带的 cabbird-plugin 工具离线校验包（不加载 DLL、不连游戏）。
# 若 cabbird-plugin.exe 在 PATH 或 CABBIRD_PLUGIN_TOOL 中，可手动执行：
#   cabbird-plugin validate "${CMAKE_BINARY_DIR}/packages/${PLUGIN_PACKAGE_NAME}"
