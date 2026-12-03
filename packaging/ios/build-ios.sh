#!/bin/bash
# OpenXWA for iPhone and iPad (arm64): builds an unsigned .ipa on macOS.
#
#   ./packaging/ios/build-ios.sh
#
# Output: build/artifacts/OpenXWA-iOS-unsigned.ipa. Sign and install it with
# a sideloading tool (SideStore, AltStore, Sideloadly, LiveContainer). The
# game data goes in Files > On My iPhone > OpenXWA > xwa (the contents of a
# GOG or Steam X-Wing Alliance install). No game data is included.
#
# Cross-compiling needs some tools that run on the build Mac itself:
#   1. host (macOS): SDL3, SDL_shadercross (HLSL -> MSL) and Aeron's host-only
#      tools (aeron_fsr3_shadergen, AERON_HOST_TOOLS_ONLY);
#   2. device (iOS arm64): SDL3 (shared, embedded in the app) and zstd (static);
#   3. OpenXWA for iOS, with the host tools, then the .app laid out by hand:
#      the executable, Frameworks/, shaders/ and resources/ (SDL's base path is
#      the bundle on iOS) and Info.plist.
# Left out for now: tools and the mod importer (XWA_BUILD_TOOLS=OFF; import
# mods with a desktop build and copy the mod over) and VR. Cutscene video uses
# FFmpeg, built here static for the device (OpenXWA always enables it).
set -euo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo_root="$(cd "${script_dir}/../.." && pwd)"
dependency_dir="${repo_root}/aeron/packaging/dependencies"
sdl_version="$(cat "${dependency_dir}/sdl/version")"
zstd_version="$(cat "${dependency_dir}/zstd/version")"
ffmpeg_version="$(cat "${dependency_dir}/ffmpeg/version")"
shadercross_commit="$(cat "${dependency_dir}/shadercross/version")"
ios_target="${XWA_IOS_DEPLOYMENT_TARGET:-17.0}"
bundle_identifier="${XWA_IOS_BUNDLE_IDENTIFIER:-org.openxwa.openxwa.ios}"
application_version="${XWA_VERSION:-0.0.0-dev}"
build_number="${XWA_IOS_BUILD_NUMBER:-1}"
work_root="${XWA_IOS_BUILD_ROOT:-${repo_root}/build/cache/ios}"
artifact_dir="${repo_root}/build/artifacts"
source_root="${work_root}/sources"
host_prefix="${work_root}/host"
device_prefix="${work_root}/device"
build_root="${work_root}/build"
jobs="$(sysctl -n hw.ncpu)"
host_sdk="$(xcrun --sdk macosx --show-sdk-path)"
ios_sdk="$(xcrun --sdk iphoneos --show-sdk-path)"

device_cmake=(
    -G Ninja
    -DCMAKE_BUILD_TYPE=Release
    -DCMAKE_SYSTEM_NAME=iOS
    -DCMAKE_OSX_ARCHITECTURES=arm64
    "-DCMAKE_OSX_DEPLOYMENT_TARGET=${ios_target}"
    "-DCMAKE_OSX_SYSROOT=${ios_sdk}"
    -DCMAKE_MACOSX_BUNDLE=OFF
    # CMake's own checks build arm64 too (on an Intel host they would
    # otherwise build x86_64 against the iOS SDK and fail)
    "-DCMAKE_TRY_COMPILE_PLATFORM_VARIABLES=CMAKE_OSX_ARCHITECTURES;CMAKE_OSX_DEPLOYMENT_TARGET;CMAKE_OSX_SYSROOT"
)
host_cmake=(
    -G Ninja
    -DCMAKE_BUILD_TYPE=Release
    "-DCMAKE_OSX_ARCHITECTURES=$(uname -m)"
    "-DCMAKE_OSX_SYSROOT=${host_sdk}"
)

clone_tag() {
    [[ -d "$3/.git" ]] || git clone --branch "$2" --depth 1 "$1" "$3"
}

# --- 1. host tools -----------------------------------------------------------
build_host_tools() {
    "${dependency_dir}/build-sdl.sh" --source "${source_root}/SDL-host" --build "${build_root}/sdl-host" \
        "${host_prefix}" "${host_cmake[@]}" -DSDL_HIDAPI_LIBUSB=OFF

    local sc="${source_root}/SDL_shadercross"
    if [[ ! -d "${sc}/.git" ]]; then
        git clone https://github.com/libsdl-org/SDL_shadercross.git "${sc}"
        git -C "${sc}" checkout "${shadercross_commit}"
        "${dependency_dir}/apply-patches.sh" "${dependency_dir}/shadercross" "${sc}"
        git -C "${sc}" submodule update --init --recursive
    fi
    if [[ ! -x "${build_root}/shadercross/shadercross" ]]; then
        cmake -S "${sc}" -B "${build_root}/shadercross" "${host_cmake[@]}" \
            "-DCMAKE_PREFIX_PATH=${host_prefix}" -DLLVM_APPEND_VC_REV=OFF \
            -DSDLSHADERCROSS_CLI=ON -DSDLSHADERCROSS_DXC=ON -DSDLSHADERCROSS_INSTALL=OFF \
            -DSDLSHADERCROSS_SHARED=ON -DSDLSHADERCROSS_SPIRVCROSS_SHARED=ON \
            -DSDLSHADERCROSS_STATIC=OFF -DSDLSHADERCROSS_VENDORED=ON
        cmake --build "${build_root}/shadercross" --parallel "${jobs}"
    fi

    clone_tag https://github.com/facebook/zstd.git "v${zstd_version}" "${source_root}/zstd-${zstd_version}"
    cmake -S "${source_root}/zstd-${zstd_version}/build/cmake" -B "${build_root}/zstd-host" "${host_cmake[@]}" \
        "-DCMAKE_INSTALL_PREFIX=${host_prefix}" -DZSTD_BUILD_PROGRAMS=OFF -DZSTD_BUILD_SHARED=OFF \
        -DZSTD_BUILD_STATIC=ON -DZSTD_BUILD_TESTS=OFF
    cmake --build "${build_root}/zstd-host" --parallel "${jobs}"
    cmake --install "${build_root}/zstd-host"

    if [[ ! -x "${host_prefix}/bin/aeron_fsr3_shadergen" ]]; then
        cmake -S "${repo_root}/aeron" -B "${build_root}/aeron-host-tools" "${host_cmake[@]}" \
            "-DCMAKE_PREFIX_PATH=${host_prefix}" "-DCMAKE_INSTALL_PREFIX=${host_prefix}" \
            "-DAERON_SHADERCROSS_EXECUTABLE=${build_root}/shadercross/shadercross" \
            -DAERON_HOST_TOOLS_ONLY=ON -DAERON_XR=OFF -DAERON_ENABLE_VIDEO=OFF
        cmake --build "${build_root}/aeron-host-tools" --parallel "${jobs}"
        cmake --install "${build_root}/aeron-host-tools"
    fi
    # The installed tool loads the host SDL3 through @rpath, which install
    # leaves empty
    install_name_tool -add_rpath "${host_prefix}/lib" "${host_prefix}/bin/aeron_fsr3_shadergen" 2>/dev/null || true
}

# --- 2. device libraries -----------------------------------------------------
build_device_libraries() {
    "${dependency_dir}/build-sdl.sh" --source "${source_root}/SDL-device" --build "${build_root}/sdl-device" \
        "${device_prefix}" "${device_cmake[@]}" -DSDL_SHARED=ON -DSDL_STATIC=OFF -DSDL_TEST_LIBRARY=OFF

    cmake -S "${source_root}/zstd-${zstd_version}/build/cmake" -B "${build_root}/zstd-device" "${device_cmake[@]}" \
        "-DCMAKE_INSTALL_PREFIX=${device_prefix}" -DZSTD_BUILD_PROGRAMS=OFF -DZSTD_BUILD_SHARED=OFF \
        -DZSTD_BUILD_STATIC=ON -DZSTD_BUILD_TESTS=OFF
    cmake --build "${build_root}/zstd-device" --parallel "${jobs}"
    cmake --install "${build_root}/zstd-device"
}

# FFmpeg (static, decoders only: no programs, network, devices or filters)
build_device_ffmpeg() {
    [[ -f "${device_prefix}/lib/pkgconfig/libswscale.pc" ]] && return 0
    local src="${source_root}/ffmpeg-${ffmpeg_version}"
    clone_tag https://github.com/FFmpeg/FFmpeg.git "n${ffmpeg_version}" "${src}"
    local cc flags
    cc="$(xcrun --sdk iphoneos -f clang)"
    flags="-arch arm64 -miphoneos-version-min=${ios_target}"
    rm -rf "${build_root}/ffmpeg-device"
    mkdir -p "${build_root}/ffmpeg-device"
    (
        cd "${build_root}/ffmpeg-device"
        "${src}/configure" --prefix="${device_prefix}" \
            --enable-cross-compile --target-os=darwin --arch=aarch64 \
            --cc="${cc}" --sysroot="${ios_sdk}" \
            --extra-cflags="${flags}" --extra-ldflags="${flags}" \
            --enable-static --disable-shared --enable-pic \
            --disable-programs --disable-doc --disable-debug --disable-network \
            --disable-avdevice --disable-avfilter \
            --disable-videotoolbox --disable-audiotoolbox --disable-securetransport \
            --disable-iconv --disable-zlib --disable-bzlib --disable-lzma \
            --disable-sdl2 --disable-xlib --disable-libxcb || { tail -40 ffbuild/config.log; exit 1; }
        make -j"${jobs}"
        make install
    )
}

# --- 3. OpenXWA --------------------------------------------------------------
build_openxwa() {
    # Aeron turns SDL text input on for good, which on iOS holds the
    # on-screen keyboard up: aeron-ios.patch leaves it off there
    if git -C "${repo_root}/aeron" apply --check "${script_dir}/aeron-ios.patch" 2>/dev/null; then
        git -C "${repo_root}/aeron" apply "${script_dir}/aeron-ios.patch"
    fi
    git -C "${repo_root}/aeron" apply --reverse --check "${script_dir}/aeron-ios.patch"
    # pkg-config finds only the device FFmpeg
    export PKG_CONFIG_LIBDIR="${device_prefix}/lib/pkgconfig"
    export PKG_CONFIG_PATH=""
    # CMake leaves CMAKE_SYSTEM_PROCESSOR empty for iOS; Aeron's imgbake
    # (configured even without the tools) needs it
    cmake -S "${repo_root}" -B "${build_root}/xwa" "${device_cmake[@]}" -DCMAKE_SYSTEM_PROCESSOR=arm64 \
        "-DCMAKE_C_FLAGS=-isystem ${script_dir}/include" "-DCMAKE_CXX_FLAGS=-isystem ${script_dir}/include" \
        "-DCMAKE_PREFIX_PATH=${device_prefix}" \
        "-DCMAKE_FIND_ROOT_PATH=${device_prefix}" \
        "-DSDL3_DIR=${device_prefix}/lib/cmake/SDL3" \
        "-Dzstd_DIR=${device_prefix}/lib/cmake/zstd" \
        "-DAERON_SHADERCROSS_EXECUTABLE=${build_root}/shadercross/shadercross" \
        "-DAERON_FSR3_SHADERGEN_EXECUTABLE=${host_prefix}/bin/aeron_fsr3_shadergen" \
        -DAERON_SHADER_FORMATS=MSL -DAERON_XR=OFF \
        -DXWA_BUILD_TOOLS=OFF -DXWA_ENABLE_DEBUG_UI=OFF \
        "-DXWA_VERSION=${application_version}"
    # -k 0: report every compile error in one run
    cmake --build "${build_root}/xwa" --target xwa --parallel "${jobs}" -- -k 0
}

package_app() {
    local stage="${work_root}/ipa"
    local app="${stage}/Payload/OpenXWA.app"
    local exe
    exe="$(find "${build_root}/xwa" -maxdepth 2 -type f -perm -111 \( -name xwa -o -name OpenXWA \) | head -1)"
    [[ -n "${exe}" ]] || { echo "build-ios.sh: no xwa executable" >&2; exit 1; }
    rm -rf "${stage}"
    mkdir -p "${app}/Frameworks"
    cp "${exe}" "${app}/OpenXWA"
    # "game_resources" (main.c): a top-level "resources" folder makes codesign
    # treat the app as a macOS bundle
    cp -R "$(dirname "${exe}")/resources" "${app}/game_resources"
    if [[ -d "${build_root}/xwa/shaders" ]]; then
        cp -R "${build_root}/xwa/shaders" "${app}/shaders"
    else
        cp -R "$(dirname "${exe}")/shaders" "${app}/shaders"
    fi
    cp -L "${device_prefix}"/lib/libSDL3*.dylib "${app}/Frameworks/" 2>/dev/null || true
    # One real file per dylib name the executable asks for
    for lib in $(otool -L "${app}/OpenXWA" | awk '/@rpath\//{print $1}' | sed 's#@rpath/##'); do
        [[ -f "${app}/Frameworks/${lib}" ]] || cp -L "${device_prefix}/lib/${lib}" "${app}/Frameworks/${lib}"
    done
    install_name_tool -add_rpath @executable_path/Frameworks "${app}/OpenXWA" 2>/dev/null || true
    # iPhone home-screen icons (CFBundleIcons in Info.plist)
    sips -z 120 120 "${repo_root}/packaging/icons/openxwa-icon.png" --out "${app}/AppIcon60x60@2x.png" >/dev/null
    sips -z 180 180 "${repo_root}/packaging/icons/openxwa-icon.png" --out "${app}/AppIcon60x60@3x.png" >/dev/null
    sips -z 152 152 "${repo_root}/packaging/icons/openxwa-icon.png" --out "${app}/AppIcon76x76@2x~ipad.png" >/dev/null
    sed -e "s/@BUNDLE_ID@/${bundle_identifier}/" -e "s/@VERSION@/${application_version}/" \
        -e "s/@BUILD@/${build_number}/" -e "s/@MIN_OS@/${ios_target}/" \
        "${script_dir}/Info.plist.in" > "${app}/Info.plist"
    plutil -lint "${app}/Info.plist"
    # Only the program and its dylibs stay executable, so codesign doesn't
    # take bundle data for code
    find "${app}" -type f ! -path "${app}/OpenXWA" ! -name "*.dylib" -exec chmod a-x {} +
    xattr -cr "${app}"
    for lib in "${app}"/Frameworks/*.dylib; do
        codesign --force --sign - --timestamp=none "${lib}"
    done
    if ! codesign --force --sign - --timestamp=none "${app}"; then
        # Show what codesign objected to, then try once without the icon
        ls -la@ "${app}" | head -20
        file "${app}/OpenXWA"
        rm -f "${app}"/AppIcon*.png
        /usr/libexec/PlistBuddy -c "Delete :CFBundleIcons" -c "Delete :CFBundleIcons~ipad" "${app}/Info.plist" || true
        codesign --force --sign - --timestamp=none -vvvv "${app}"
    fi
    mkdir -p "${artifact_dir}"
    rm -f "${artifact_dir}/OpenXWA-iOS-unsigned.ipa"
    (cd "${stage}" && zip -qry "${artifact_dir}/OpenXWA-iOS-unsigned.ipa" Payload)
    ls -la "${artifact_dir}/OpenXWA-iOS-unsigned.ipa"
    otool -L "${app}/OpenXWA" | head -20
}

mkdir -p "${source_root}" "${build_root}"
build_host_tools
build_device_libraries
build_device_ffmpeg
build_openxwa
package_app
