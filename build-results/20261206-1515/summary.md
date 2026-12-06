# Résultat du build complet x86_64_virt — 2026-12-06 15:15 CET

```
/home/ohos/ohos-logs/build.log:[Sun Dec  6 12:31:55 CET 2026] waiting for SYNC_DONE
/home/ohos/ohos-logs/build.log:[Sun Dec  6 13:25:56 CET 2026] build start
/home/ohos/ohos-logs/build.log:[Sun Dec  6 13:26:20 CET 2026] BUILD_EXIT=0
/home/ohos/ohos-logs/build.log:[Sun Dec  6 13:41:57 CET 2026] 03-build waiting for SYNC_DONE
/home/ohos/ohos-logs/build.log:[Sun Dec  6 13:46:43 CET 2026] build start
/home/ohos/ohos-logs/build.log:[Sun Dec  6 15:14:09 CET 2026] BUILD_EXIT=1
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
[OHOS INFO] [LOAD] loader args:['platforms_config_file="/home/ohos/ohos/out/preloader/x86_64_virt/platforms.build"', 'subsystem_config_file="/home/ohos/ohos/out/preloader/x86_64_virt/subsystem_config.json"', 'example_subsystem_file=""', 'exclusion_modules_config_file="/home/ohos/ohos/out/preloader/x86_64_virt/exclusion_modules.json"', 'source_root_dir="/home/ohos/ohos/"', 'gn_root_out_dir="out/x86_64_virt"', 'build_platform_name=phone', 'build_xts=False', 'load_test_config=True', 'target_os=ohos', 'target_cpu=x86_64', 'os_level=standard', "ignore_api_check=['xts', 'common', 'testfwk']", 'scalable_build=False', 'skip_partlist_check=False', 'enable_scan_optimization=False']
[OHOS INFO] [LOAD] Checking parts config...
[OHOS INFO] [LOAD] generated subsystem build config to '/home/ohos/ohos/out/x86_64_virt/build_configs/subsystem_info/subsystem_build_config.json'
[OHOS INFO] [LOAD] generated src subsystem info to '/home/ohos/ohos/out/x86_64_virt/build_configs/subsystem_info/src_subsystem_info.json'
[OHOS INFO] [LOAD] generated no src subsystem info to '/home/ohos/ohos/out/x86_64_virt/build_configs/subsystem_info/no_src_subsystem_info.json'
[OHOS INFO] [LOAD] generate target platform parts to '/home/ohos/ohos/out/x86_64_virt/build_configs/target_platforms_parts.json'
[OHOS INFO] [LOAD] generated system capabilities to '/home/ohos/ohos/out/x86_64_virt/build_configs/phone_system_capabilities.json'
[OHOS INFO] [LOAD] generated platforms parts by src to '/home/ohos/ohos/out/x86_64_virt/build_configs/platforms_parts_by_src.json'
[OHOS INFO] [LOAD] generate required parts targets to '/home/ohos/ohos/out/x86_64_virt/build_configs/required_parts_targets.json'
[OHOS INFO] [LOAD] generate build targets list file to '/home/ohos/ohos/out/x86_64_virt/build_configs/required_parts_targets_list.json'
[OHOS INFO] [LOAD] generated parts src flag to '/home/ohos/ohos/out/x86_64_virt/build_configs/subsystem_info/parts_src_flag.json'
[OHOS INFO] [LOAD] generate auto install part to '/home/ohos/ohos/out/x86_64_virt/build_configs/auto_install_parts.json'
[OHOS INFO] [LOAD] generate platforms list to '/home/ohos/ohos/out/x86_64_virt/build_configs/platforms_list.gni'
[OHOS INFO] [LOAD] generate part different info to '/home/ohos/ohos/out/x86_64_virt/build_configs/parts_different_info.json'
[OHOS INFO] [LOAD] generate infos for testfwk to '/home/ohos/ohos/out/x86_64_virt/build_configs/infos_for_testfwk.json'
[OHOS INFO] [LOAD] Checking all product features...

[91m[OHOS ERROR][0m [LOAD] Traceback (most recent call last):
[91m[OHOS ERROR][0m [LOAD]   File "/home/ohos/ohos/build/hb/containers/status.py", line 47, in wrapper
[91m[OHOS ERROR][0m [LOAD]     return func(*args, **kwargs)
[91m[OHOS ERROR][0m [LOAD]            ^^^^^^^^^^^^^^^^^^^^^
[91m[OHOS ERROR][0m [LOAD]   File "/home/ohos/ohos/build/hb/services/loader.py", line 269, in _check_product_part_feature
[91m[OHOS ERROR][0m [LOAD]     raise OHOSException(
[91m[OHOS ERROR][0m [LOAD] exceptions.ohos_exception.OHOSException: The product use a feature that is not supported by this part, part_name='drivers_peripheral_audio', feature='drivers_peripheral_audio_vendor_alsa_path'
[91m[OHOS ERROR][0m [LOAD] 

[91m[OHOS ERROR][0m [LOAD] Code:        2006
[91m[OHOS ERROR][0m [LOAD] 
[91m[OHOS ERROR][0m [LOAD] Reason:      The product use a feature that is not supported by this part, part_name='drivers_peripheral_audio', feature='drivers_peripheral_audio_vendor_alsa_path'
[91m[OHOS ERROR][0m [LOAD] 
[91m[OHOS ERROR][0m [LOAD] Error Type:  UNKNOWN ERROR TYPE
[91m[OHOS ERROR][0m [LOAD] 
[91m[OHOS ERROR][0m [LOAD] Description: NO DESCRIPTION
[91m[OHOS ERROR][0m [LOAD] 
[91m[OHOS ERROR][0m [LOAD] Solution:    Please remove the feature from the product configuration file, or consider using other supported features
[91m[OHOS ERROR][0m [LOAD] 
[31m=====build  error=====[0m
[Sun Dec  6 15:14:09 CET 2026] build.sh exit=1 but log contains build error
[Sun Dec  6 15:14:09 CET 2026] BUILD_EXIT=1
ls: cannot access 'out/*/packages/phone/images/': No such file or directory
```
