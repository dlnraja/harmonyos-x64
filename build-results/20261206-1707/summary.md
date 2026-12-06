# Résultat du build complet x86_64_virt — 2026-12-06 17:07 CET

```
/home/ohos/ohos-logs/build.log:[Sun Dec  6 12:31:55 CET 2026] waiting for SYNC_DONE
/home/ohos/ohos-logs/build.log:[Sun Dec  6 13:25:56 CET 2026] build start
/home/ohos/ohos-logs/build.log:[Sun Dec  6 13:26:20 CET 2026] BUILD_EXIT=0
/home/ohos/ohos-logs/build.log:[Sun Dec  6 13:41:57 CET 2026] 03-build waiting for SYNC_DONE
/home/ohos/ohos-logs/build.log:[Sun Dec  6 13:46:43 CET 2026] build start
/home/ohos/ohos-logs/build.log:[Sun Dec  6 15:14:09 CET 2026] BUILD_EXIT=1
/home/ohos/ohos-logs/build.log:[Sun Dec  6 17:07:34 CET 2026] 03-build waiting for SYNC_DONE
/home/ohos/ohos-logs/sync.log:PREBUILTS_OK
/home/ohos/ohos-logs/sync.log:[Sun Dec  6 13:24:27 CET 2026] SYNC_DONE
/home/ohos/ohos-logs/sync.log:[Sun Dec  6 13:46:42 CET 2026] GROUP_SYNC_DONE
```

## Révision du manifeste
  <project name="device_qemu" path="device/qemu" revision="b017aee8e2dfc97e45aeb508facc1527c3d06f4b" upstream="refs/tags/OpenHarmony-v7.0-Release" dest-branch="refs/tags/OpenHarmony-v7.0-Release" groups="default,ohos:mini,ohos:small,ohos:standard,ohos:chipset"/>

## Images produites
```
ls: cannot access '/home/ohos/ohos/out/x86_64_virt/packages/phone/images/': No such file or directory
```

## Dernières lignes du journal de build
```
[91m[OHOS ERROR][0m [LOAD] Solution:    Please remove the feature from the product configuration file, or consider using other supported features
[91m[OHOS ERROR][0m [LOAD] 
[31m=====build  error=====[0m
[Sun Dec  6 15:14:09 CET 2026] build.sh exit=1 but log contains build error
[Sun Dec  6 15:14:09 CET 2026] BUILD_EXIT=1
ls: cannot access 'out/*/packages/phone/images/': No such file or directory
[Sun Dec  6 17:07:34 CET 2026] 03-build waiting for SYNC_DONE
--- device/qemu/common/virt_full/kernel/build_kernel.sh.orig	2026-12-06 13:25:56.636922036 +0100
+++ device/qemu/common/virt_full/kernel/build_kernel.sh	2026-12-06 17:07:34.407606197 +0100
@@ -69,11 +69,11 @@
     cp ${KERNEL_PATCH_PATH}/${KERNEL_CONFIG_NAME} ${KERNEL_BUILD_ROOT}/.config
 
     if [ -f arch/x86/Kconfig.cpu ]; then
-        sed -i '/^config CPU_SUP_AMD$/{n;s/default y/default n/;}' arch/x86/Kconfig.cpu
-        sed -i '/^config CPU_SUP_HYGON$/{n;s/default y/default n/;}' arch/x86/Kconfig.cpu
-        sed -i 's/^obj-\$(CONFIG_CPU_SUP_AMD)[[:space:]]\{1,\}+= amd\.o/# &/' arch/x86/kernel/cpu/Makefile
-        sed -i 's/^obj-\$(CONFIG_CPU_SUP_AMD)[[:space:]]\{1,\}+= core\.o lbr\.o/# &/' arch/x86/events/amd/Makefile
-        sed -i 's/^obj-\$(CONFIG_CPU_SUP_AMD)[[:space:]]\{1,\}+= iommu\.o/# &/' arch/x86/events/amd/Makefile
+true #pc#         sed -i '/^config CPU_SUP_AMD$/{n;s/default y/default n/;}' arch/x86/Kconfig.cpu
+true #pc#         sed -i '/^config CPU_SUP_HYGON$/{n;s/default y/default n/;}' arch/x86/Kconfig.cpu
+true #pc#         sed -i 's/^obj-\$(CONFIG_CPU_SUP_AMD)[[:space:]]\{1,\}+= amd\.o/# &/' arch/x86/kernel/cpu/Makefile
+true #pc#         sed -i 's/^obj-\$(CONFIG_CPU_SUP_AMD)[[:space:]]\{1,\}+= core\.o lbr\.o/# &/' arch/x86/events/amd/Makefile
+true #pc#         sed -i 's/^obj-\$(CONFIG_CPU_SUP_AMD)[[:space:]]\{1,\}+= iommu\.o/# &/' arch/x86/events/amd/Makefile
     fi
 
 #cp common_modules
@@ -149,8 +149,8 @@
     make ${MAKE_OPTIONS} olddefconfig
     if [ -f arch/x86/Kconfig.cpu ]; then
         scripts/config --file .config \
-            --disable CPU_SUP_HYGON \
-            --disable CPU_SUP_AMD
+            --enable CPU_SUP_HYGON \
+            --enable CPU_SUP_AMD --enable DRM_VGEM
     fi
     clean_hdf
     make ${MAKE_OPTIONS} -j$(nproc)
F1: /bin/sh already bash
F2: ok
[Sun Dec  6 17:07:34 CET 2026] cleaning out/sdk (generated with /bin/sh=dash)
```
