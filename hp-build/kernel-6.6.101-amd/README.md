# Upstream Linux v6.6.101 files (GPL-2.0, see SPDX headers)

Source: https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git tag v6.6.101.

The OpenHarmony-v7.0-Release `kernel/linux/linux-6.6` tree (6.6.101, commit 14c77f154) ships newer
versions of these files, taken from later kernels (they use `c->topo`, `per_cpu_llc_id`, `X86_MATCH_VFM_STEPS`,
ZEN5/ZEN6, `rdmsrq`, `amdgpu_reg_state.h`, `<linux/array_size.h>`). They do not compile against the
rest of the 6.6 tree. The official `x86_64_virt` build avoids them by forcing `CPU_SUP_AMD`/`HYGON` off.
harmonyos-x64 enables AMD for real PCs, so `hp-build/06-apply-fixes.sh` (F9) puts these upstream
6.6.101 versions back into the source tree (original kept as `*.ohos7`).

- arch/x86/kernel/cpu/amd.c
- drivers/gpu/drm/amd/amdgpu/aqua_vanjaram.c
- drivers/platform/x86/amd/pmc/pmc.c
- drivers/gpu/drm/amd/amdgpu/gfx_v9_4_3.c (newer one includes `gfx_v9_4_3_cleaner_shader.h`)
- drivers/gpu/drm/amd/display/dc/link/accessories/link_dp_cts.c (newer DC API)

Local change: `arch/x86/kernel/cpu/amd.c` has one extra line, `#include <linux/platform_data/x86/amd-fch.h>` after `<linux/topology.h>`. It is the pre-image of the official OHOS hunk in `device/qemu/common/virt_full/kernel/patch/x86_pfnmap_tracking.patch`, which rewrites it to `<linux/platform_data/gpio/gpio-amd-fch.h>` (present in 6.6). Without it the patch fails and `build_kernel.sh` (set -e) aborts.
