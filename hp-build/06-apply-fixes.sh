#!/bin/bash
# Idempotent fixes for OpenHarmony-v7.0-Release x86_64_virt builds (harmonyos-x64).
#  F1: /bin/sh must be bash (official OpenHarmony prerequisite). With dash,
#      third_party/musl/scripts/porting.sh (no shebang, uses `[ == ]`) silently
#      skips the cortex_m crtplus.c override -> SDK libc.so (ohos_clang_cortex_m)
#      fails: undefined symbol __aeabi_unwind_cpp_pr0 (from crtn.o/crtplus.c).
#  F2: vendor/ohemu/virt/virt_common*.json sets drivers_peripheral_audio_vendor_alsa_path
#      (ALSA vendor glue in //device/qemu/common/virt_full/audio_alsa) but the 7.0
#      drivers_peripheral_audio part does not declare it -> hb LOAD error 2006.
#      Backport from drivers_peripheral master: declare the feature and use it.
#  F3: host tools needed by product-build actions (third_party/libtiff/install.sh calls cmake:
#      'cmake: command not found' at [12200/117096] on 2026-12-06). Install any missing one.
#  F4: arkcompiler/taihe_ffi_gen (action //arkcompiler/taihe_ffi_gen:build_taihe) gets its version from
#      setuptools_scm (pyproject dynamic version + compiler/build.py get_version). The checkout sits on the
#      release tag 'OpenHarmony-v7.0-Release' -> 'v7.0-Release' -> packaging.InvalidVersion (2026-12-07 00:53).
#      Fix (no retag): scripts/build sets SETUPTOOLS_SCM_PRETEND_VERSION (default 7.0.0, override with
#      TAIHE_PRETEND_VERSION) for itself and its `uv build --wheel` child only.
#  F5: prebuilt OHOS clang 15.0.4 segfaulted once (exit 139, Sema template instantiation) on
#      ace_engine text_field_modifier.cpp at [12655/98247] (2026-12-07 04:33). Not reproducible:
#      same command and the crash reproducer compile fine 4/4 alone, no OOM in dmesg. Workaround:
#      ccache prefix_command -> ~/hp-build/clang-retry.sh retries a compile up to 2x only when the
#      compiler crashes (set in /etc/ccache.conf, read whatever CCACHE_DIR hb uses).
#  F6: crashes kept coming under load (clang SIGSEGV/SIGBUS in the nested LumeShaderCompiler /
#      SPIRV-Tools-opt cmake build, lld GPF, node reading a corrupted typescript.js that is intact on
#      disk) -> nested cmake compiles don't use ccache, so F5 never ran. 03-build.sh now exports
#      CMAKE_C/CXX_COMPILER_LAUNCHER=clang-retry.sh, runs ninja with -j$HP_JOBS (6) and retries
#      crashed passes. Here: patch LumeShaderCompiler/build.sh nested `ninja` to -j$NINJA_NESTED_JOBS
#      and drop its CMakeCache once so the launcher is picked up (CMake reads it on first configure).
#  F7: //base/update/updater/services/script:gen_yacc (generate_yacc.py) copies /usr/include/FlexLexer.h
#      -> needs libfl-dev (flex alone does not ship it). FileNotFoundError at [3105/84827] on 2026-12-07.
#  F9: the OHOS 7.0 linux-6.6 tree carries newer (post-6.6) amd.c / aqua_vanjaram.c / amd pmc.c that do
#      not compile on 6.6 (c->topo, X86_MATCH_VFM_STEPS, ZEN5/6, rdmsrq, amdgpu_reg_state.h,
#      linux/array_size.h). Official build hides this by disabling CPU_SUP_AMD; we enable AMD for real
#      PCs, so put back the upstream v6.6.101 versions of every file in hp-build/kernel-6.6.101-amd/
#      (amd.c, amd pmc.c, amdgpu aqua_vanjaram.c, gfx_v9_4_3.c, dc link_dp_cts.c; original -> *.ohos7).
set -eu
ROOT=${ROOT:-$HOME/ohos}
cd "$ROOT"

# ---- F1 ----
if [ "$(readlink -f /bin/sh)" != "/usr/bin/bash" ] && [ "$(readlink -f /bin/sh)" != "/bin/bash" ]; then
  echo "dash dash/sh boolean false" | sudo debconf-set-selections || true
  sudo DEBIAN_FRONTEND=noninteractive dpkg-reconfigure dash >/dev/null 2>&1 || true
  [ "$(readlink -f /bin/sh)" = "/usr/bin/bash" ] || sudo ln -sf bash /bin/sh
  echo "F1: /bin/sh -> $(readlink -f /bin/sh)"
  # outputs generated while /bin/sh was dash are suspect: ask 03-build to clean out/sdk once
  mkdir -p "$HOME/ohos-logs"; touch "$HOME/ohos-logs/.clean-sdk-once"
else
  echo "F1: /bin/sh already bash"
fi

# ---- F3 ----
declare -A PKG=([cmake]=cmake [ninja]=ninja-build [meson]=meson [libtool]=libtool-bin [makeinfo]=texinfo
  [nasm]=nasm [yasm]=yasm [msgfmt]=gettext [autopoint]=autopoint [help2man]=help2man [re2c]=re2c [swig]=swig
  [dtc]=device-tree-compiler [xxd]=xxd [mksquashfs]=squashfs-tools [xorriso]=xorriso [mcopy]=mtools
  [mkfs.vfat]=dosfstools [genext2fs]=genext2fs [autoreconf]=autoconf [automake]=automake [pkg-config]=pkg-config
  [gperf]=gperf [bison]=bison [flex]=flex [m4]=m4 [ruby]=ruby [javac]=default-jdk [perl]=perl [patch]=patch)
missing=""
for t in "${!PKG[@]}"; do command -v "$t" >/dev/null 2>&1 || missing="$missing ${PKG[$t]}"; done
# F7: host headers/files (not commands) needed by GN actions
declare -A FILEPKG=([/usr/include/FlexLexer.h]=libfl-dev)
for f in "${!FILEPKG[@]}"; do [ -e "$f" ] || missing="$missing ${FILEPKG[$f]}"; done
if [ -n "$missing" ]; then
  echo "F3/F7: installing missing host tools:$missing"
  sudo DEBIAN_FRONTEND=noninteractive apt-get update -q >/dev/null
  sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -q --no-install-recommends $missing
else
  echo "F3: host tools ok"
fi

# ---- F4 ----
T=arkcompiler/taihe_ffi_gen/scripts/build
if [ -f "$T" ] && ! grep -q 'harmonyos-x64 F4' "$T"; then
  python3 - "$T" <<'PY'
import sys
p = sys.argv[1]; s = open(p, encoding="utf-8").read()
anchor = "import os\n"
add = ('import os\n'
       '# harmonyos-x64 F4: release tag "OpenHarmony-v7.0-Release" is not PEP 440 -> setuptools_scm\n'
       '# InvalidVersion. Pretend a valid version for this build (wheel + _version.py stay consistent).\n'
       'os.environ.setdefault("SETUPTOOLS_SCM_PRETEND_VERSION", os.environ.get("TAIHE_PRETEND_VERSION", "7.0.0"))\n')
assert anchor in s, "scripts/build anchor not found"
s = s.replace(anchor, add, 1)
open(p, "w", encoding="utf-8").write(s)
PY
  echo "F4: taihe_ffi_gen scripts/build patched (SETUPTOOLS_SCM_PRETEND_VERSION)"
else
  echo "F4: taihe_ffi_gen ok"
fi

# ---- F5 ----
W=$HOME/hp-build/clang-retry.sh
if [ -x "$W" ]; then
  if ! grep -qs "^prefix_command = $W\$" /etc/ccache.conf; then
    sudo touch /etc/ccache.conf
    sudo sed -i '/^prefix_command *=/d' /etc/ccache.conf
    echo "prefix_command = $W" | sudo tee -a /etc/ccache.conf >/dev/null
    echo "F5: ccache prefix_command -> $W"
  else
    echo "F5: ccache retry wrapper ok"
  fi
else
  echo "F5: WARNING $W missing (copy hp-build/clang-retry.sh)"
fi

# ---- F6 ----
LB=foundation/graphic/graphic_3d/lume/LumeBinaryCompile/LumeShaderCompiler/build.sh
if [ -f "$LB" ] && ! grep -q 'harmonyos-x64 F6' "$LB"; then
  python3 - "$LB" <<'PY'
import sys
p = sys.argv[1]; s = open(p, encoding="utf-8").read()
old = "    ninja -C $PROJECT_DIR  -f build.ninja\n"
new = ("    # harmonyos-x64 F6: bounded nested parallelism (default 4)\n"
       "    ninja -j ${NINJA_NESTED_JOBS:-4} -C $PROJECT_DIR  -f build.ninja\n")
assert old in s, "LumeShaderCompiler/build.sh anchor not found"
open(p, "w", encoding="utf-8").write(s.replace(old, new, 1))
PY
  echo "F6: LumeShaderCompiler nested ninja -> -j\${NINJA_NESTED_JOBS:-4}"
else
  echo "F6: LumeShaderCompiler build.sh ok"
fi
LC=out/x86_64_virt/gen/foundation/graphic/graphic_3d/lume/LumeBinaryCompile/LumeShaderCompiler
if [ -f "$LC/CMakeCache.txt" ] && ! grep -qs clang-retry "$LC/build.ninja"; then
  rm -rf "$LC/CMakeCache.txt" "$LC/CMakeFiles"
  echo "F6: LumeShaderCompiler CMake cache dropped (reconfigure with CMAKE_CXX_COMPILER_LAUNCHER)"
else
  echo "F6: LumeShaderCompiler CMake cache ok"
fi

# ---- F9 ----
F9SRC=${F9SRC:-$(cd "$(dirname "$0")" && pwd)/kernel-6.6.101-amd}
[ -d "$F9SRC" ] || F9SRC=$HOME/harmonyos-x64-publish/hp-build/kernel-6.6.101-amd
KSRC=kernel/linux/linux-6.6
if [ -d "$F9SRC" ] && [ -d "$KSRC" ]; then
  for f in $(cd "$F9SRC" && find . -name '*.[ch]' | sed 's#^\./##' | sort); do
    if ! cmp -s "$F9SRC/$f" "$KSRC/$f"; then
      [ -f "$KSRC/$f.ohos7" ] || cp "$KSRC/$f" "$KSRC/$f.ohos7"
      cp "$F9SRC/$f" "$KSRC/$f"
      echo "F9: $f -> upstream v6.6.101"
    fi
  done
  echo "F9: kernel AMD files ok"
else
  echo "F9: WARNING $F9SRC or $KSRC missing"
fi

# ---- F2 ----
A=drivers/peripheral/audio
python3 - "$A" <<'PY'
import sys, re, json, io
a = sys.argv[1]
feat = "drivers_peripheral_audio_vendor_alsa_path"
# bundle.json: add feature
p = f"{a}/bundle.json"; s = open(p, encoding="utf-8").read()
if feat not in s:
    s = s.replace('"drivers_peripheral_audio_feature_reclaim_memory"',
                  '"drivers_peripheral_audio_feature_reclaim_memory",\n            "%s"' % feat, 1)
    assert feat in s, "bundle.json anchor not found"
    json.loads(s)
    open(p, "w", encoding="utf-8").write(s); print("F2: bundle.json patched")
# audio.gni: declare arg
p = f"{a}/audio.gni"; s = open(p, encoding="utf-8").read()
if feat not in s:
    s = s.replace("  drivers_peripheral_audio_feature_reclaim_memory = false\n",
                  "  drivers_peripheral_audio_feature_reclaim_memory = false\n  %s = \"\"\n" % feat, 1)
    assert feat in s, "audio.gni anchor not found"
    open(p, "w", encoding="utf-8").write(s); print("F2: audio.gni patched")
# BUILD.gn: use vendor path for sources + include dir (as drivers_peripheral master)
p = f"{a}/hdi_service/supportlibs/BUILD.gn"; s = open(p, encoding="utf-8").read()
if feat not in s:
    n = 0
    for kind in ("capture", "render"):
        old = ('        sources += [ "//device/board/${product_company}/${device_name}/audio_alsa/vendor_%s.c" ]\n' % kind)
        new = ('        if (%s != "") {\n'
               '          sources += [ "${%s}/vendor_%s.c" ]\n'
               '        } else {\n'
               '          sources += [ "//device/board/${product_company}/${device_name}/audio_alsa/vendor_%s.c" ]\n'
               '        }\n') % (feat, feat, kind, kind)
        if old in s:
            s = s.replace(old, new, 1); n += 1
    old_inc = ('        include_dirs +=\n'
               '            [ "//device/board/${product_company}/${device_name}/audio_alsa" ]\n')
    new_inc = ('        if (%s != "") {\n'
               '          include_dirs += [ %s ]\n'
               '        } else {\n'
               '          include_dirs +=\n'
               '              [ "//device/board/${product_company}/${device_name}/audio_alsa" ]\n'
               '        }\n') % (feat, feat)
    m = s.count(old_inc); s = s.replace(old_inc, new_inc)
    assert n == 2 and m == 2, "BUILD.gn anchors not found (%d,%d)" % (n, m)
    open(p, "w", encoding="utf-8").write(s); print("F2: supportlibs/BUILD.gn patched")
print("F2: ok")
PY
