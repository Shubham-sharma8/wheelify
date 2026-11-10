#!/usr/bin/env python3
import hashlib
import os
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
XCODEPROJ = ROOT / "Wheelify.xcodeproj"
SCHEMES_DIR = XCODEPROJ / "xcshareddata" / "xcschemes"


def pbx_id(seed: str) -> str:
    return hashlib.sha1(seed.encode("utf-8")).hexdigest()[:24].upper()


SOURCE_GROUPS = [
    ("App", ["main.swift", "AppDelegate.swift"]),
    ("Core", ["AppSettings.swift", "HotKey.swift", "Keychain.swift", "MouseTrigger.swift", "SelfTests.swift"]),
    ("Ring", ["RingGeometry.swift", "RingItem.swift", "RingModel.swift", "RingPanel.swift", "RingShapes.swift", "RingView.swift"]),
    ("Panels", ["FloatingPanel.swift", "Toast.swift"]),
    ("Services", ["Assistant.swift", "Calculator.swift", "ClipboardStore.swift", "ClockService.swift", "DataStores.swift", "Services.swift", "SystemServices.swift", "Units.swift"]),
    ("Tools", ["AskAndVoiceViews.swift", "CalculatorAndUnitsViews.swift", "ClipboardAndNotesViews.swift", "ClockAndProductivityViews.swift", "Toolbox.swift"]),
    ("Settings", ["SettingsView.swift"]),
    ("UI", ["Glass.swift"]),
]


def generate_pbxproj() -> str:
    file_refs = []
    build_files = []
    app_sources_build_ids = []
    app_resources_build_ids = []
    test_sources_build_ids = []
    subgroup_defs = []
    source_group_child_ids = []

    for group_name, files in SOURCE_GROUPS:
        group_id = pbx_id(f"group.Sources.Wheelify.{group_name}")
        source_group_child_ids.append((group_id, group_name))
        child_refs = []
        for fname in files:
            fref_id = pbx_id(f"fileref.Sources.{group_name}.{fname}")
            bfile_id = pbx_id(f"buildfile.Sources.{group_name}.{fname}")
            file_refs.append(
                f'\t\t{fref_id} /* {fname} */ = {{isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = {fname}; sourceTree = "<group>"; }};'
            )
            build_files.append(
                f'\t\t{bfile_id} /* {fname} in Sources */ = {{isa = PBXBuildFile; fileRef = {fref_id} /* {fname} */; }};'
            )
            app_sources_build_ids.append((bfile_id, fname))
            child_refs.append((fref_id, fname))

        children_str = "\n".join(f"\t\t\t\t{cid} /* {cname} */," for cid, cname in child_refs)
        subgroup_defs.append(
            f"""\t\t{group_id} /* {group_name} */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
{children_str}
\t\t\t);
\t\t\tpath = {group_name};
\t\t\tsourceTree = "<group>";
\t\t}};"""
        )

    # Resources
    xcassets_ref = pbx_id("fileref.Resources.Assets.xcassets")
    xcassets_build = pbx_id("buildfile.Resources.Assets.xcassets")
    icns_ref = pbx_id("fileref.Resources.AppIcon.icns")
    icns_build = pbx_id("buildfile.Resources.AppIcon.icns")
    plist_ref = pbx_id("fileref.Resources.Info.plist")
    entitlements_ref = pbx_id("fileref.Resources.Wheelify.entitlements")

    file_refs.extend([
        f'\t\t{xcassets_ref} /* Assets.xcassets */ = {{isa = PBXFileReference; lastKnownFileType = folder.assetcatalog; path = Assets.xcassets; sourceTree = "<group>"; }};',
        f'\t\t{icns_ref} /* AppIcon.icns */ = {{isa = PBXFileReference; lastKnownFileType = image.icns; path = AppIcon.icns; sourceTree = "<group>"; }};',
        f'\t\t{plist_ref} /* Info.plist */ = {{isa = PBXFileReference; lastKnownFileType = text.plist.xml; path = Info.plist; sourceTree = "<group>"; }};',
        f'\t\t{entitlements_ref} /* Wheelify.entitlements */ = {{isa = PBXFileReference; lastKnownFileType = text.plist.entitlements; path = Wheelify.entitlements; sourceTree = "<group>"; }};',
    ])
    build_files.extend([
        f'\t\t{xcassets_build} /* Assets.xcassets in Resources */ = {{isa = PBXBuildFile; fileRef = {xcassets_ref} /* Assets.xcassets */; }};',
        f'\t\t{icns_build} /* AppIcon.icns in Resources */ = {{isa = PBXBuildFile; fileRef = {icns_ref} /* AppIcon.icns */; }};',
    ])
    app_resources_build_ids.extend([
        (xcassets_build, "Assets.xcassets"),
        (icns_build, "AppIcon.icns"),
    ])

    # Tests
    test_file_ref = pbx_id("fileref.Tests.WheelifyTests.swift")
    test_build_file = pbx_id("buildfile.Tests.WheelifyTests.swift")
    file_refs.append(
        f'\t\t{test_file_ref} /* WheelifyTests.swift */ = {{isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = WheelifyTests.swift; sourceTree = "<group>"; }};'
    )
    build_files.append(
        f'\t\t{test_build_file} /* WheelifyTests.swift in Sources */ = {{isa = PBXBuildFile; fileRef = {test_file_ref} /* WheelifyTests.swift */; }};'
    )
    test_sources_build_ids.append((test_build_file, "WheelifyTests.swift"))

    # Product references
    app_product_ref = pbx_id("product.Wheelify.app")
    test_product_ref = pbx_id("product.WheelifyTests.xctest")
    file_refs.extend([
        f'\t\t{app_product_ref} /* Wheelify.app */ = {{isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = Wheelify.app; sourceTree = BUILT_PRODUCTS_DIR; }};',
        f'\t\t{test_product_ref} /* WheelifyTests.xctest */ = {{isa = PBXFileReference; explicitFileType = wrapper.cfbundle; includeInIndex = 0; path = WheelifyTests.xctest; sourceTree = BUILT_PRODUCTS_DIR; }};',
    ])

    # Top-level IDs
    project_id = pbx_id("project.Wheelify")
    main_group_id = pbx_id("group.main")
    sources_root_id = pbx_id("group.Sources")
    wheelify_src_group_id = pbx_id("group.Sources.Wheelify")
    resources_group_id = pbx_id("group.Resources")
    tests_root_id = pbx_id("group.Tests")
    tests_sub_id = pbx_id("group.Tests.WheelifyTests")
    products_group_id = pbx_id("group.Products")

    app_target_id = pbx_id("target.Wheelify")
    test_target_id = pbx_id("target.WheelifyTests")
    target_dep_id = pbx_id("targetdep.WheelifyTests")
    container_proxy_id = pbx_id("proxy.WheelifyTests")

    app_sources_phase = pbx_id("phase.app.sources")
    app_frameworks_phase = pbx_id("phase.app.frameworks")
    app_resources_phase = pbx_id("phase.app.resources")

    test_sources_phase = pbx_id("phase.test.sources")
    test_frameworks_phase = pbx_id("phase.test.frameworks")
    test_resources_phase = pbx_id("phase.test.resources")

    proj_cfg_list = pbx_id("cfglist.project")
    app_cfg_list = pbx_id("cfglist.app")
    test_cfg_list = pbx_id("cfglist.test")

    proj_debug_cfg = pbx_id("cfg.project.debug")
    proj_release_cfg = pbx_id("cfg.project.release")
    app_debug_cfg = pbx_id("cfg.app.debug")
    app_release_cfg = pbx_id("cfg.app.release")
    test_debug_cfg = pbx_id("cfg.test.debug")
    test_release_cfg = pbx_id("cfg.test.release")

    build_files_block = "\n".join(build_files)
    file_refs_block = "\n".join(file_refs)
    subgroups_block = "\n".join(subgroup_defs)
    src_children_block = "\n".join(f"\t\t\t\t{gid} /* {gname} */," for gid, gname in source_group_child_ids)
    app_sources_files_block = "\n".join(f"\t\t\t\t{bid} /* {bname} in Sources */," for bid, bname in app_sources_build_ids)
    app_resources_files_block = "\n".join(f"\t\t\t\t{bid} /* {bname} in Resources */," for bid, bname in app_resources_build_ids)
    test_sources_files_block = "\n".join(f"\t\t\t\t{bid} /* {bname} in Sources */," for bid, bname in test_sources_build_ids)

    return f"""// !$*UTF8*$!
{{
\tarchiveVersion = 1;
\tclasses = {{
\t}};
\tobjectVersion = 56;
\tobjects = {{

/* Begin PBXBuildFile section */
{build_files_block}
/* End PBXBuildFile section */

/* Begin PBXContainerItemProxy section */
\t\t{container_proxy_id} /* PBXContainerItemProxy */ = {{
\t\t\tisa = PBXContainerItemProxy;
\t\t\tcontainerPortal = {project_id} /* Project object */;
\t\t\tproxyType = 1;
\t\t\tremoteGlobalIDString = {app_target_id};
\t\t\tremoteInfo = Wheelify;
\t\t}};
/* End PBXContainerItemProxy section */

/* Begin PBXFileReference section */
{file_refs_block}
/* End PBXFileReference section */

/* Begin PBXFrameworksBuildPhase section */
\t\t{app_frameworks_phase} /* Frameworks */ = {{
\t\t\tisa = PBXFrameworksBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};
\t\t{test_frameworks_phase} /* Frameworks */ = {{
\t\t\tisa = PBXFrameworksBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};
/* End PBXFrameworksBuildPhase section */

/* Begin PBXGroup section */
\t\t{main_group_id} = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{sources_root_id} /* Sources */,
\t\t\t\t{resources_group_id} /* Resources */,
\t\t\t\t{tests_root_id} /* Tests */,
\t\t\t\t{products_group_id} /* Products */,
\t\t\t);
\t\t\tsourceTree = "<group>";
\t\t}};
\t\t{sources_root_id} /* Sources */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{wheelify_src_group_id} /* Wheelify */,
\t\t\t);
\t\t\tpath = Sources;
\t\t\tsourceTree = "<group>";
\t\t}};
\t\t{wheelify_src_group_id} /* Wheelify */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
{src_children_block}
\t\t\t);
\t\t\tpath = Wheelify;
\t\t\tsourceTree = "<group>";
\t\t}};
{subgroups_block}
\t\t{resources_group_id} /* Resources */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{xcassets_ref} /* Assets.xcassets */,
\t\t\t\t{icns_ref} /* AppIcon.icns */,
\t\t\t\t{plist_ref} /* Info.plist */,
\t\t\t\t{entitlements_ref} /* Wheelify.entitlements */,
\t\t\t);
\t\t\tpath = Resources;
\t\t\tsourceTree = "<group>";
\t\t}};
\t\t{tests_root_id} /* Tests */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{tests_sub_id} /* WheelifyTests */,
\t\t\t);
\t\t\tpath = Tests;
\t\t\tsourceTree = "<group>";
\t\t}};
\t\t{tests_sub_id} /* WheelifyTests */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{test_file_ref} /* WheelifyTests.swift */,
\t\t\t);
\t\t\tpath = WheelifyTests;
\t\t\tsourceTree = "<group>";
\t\t}};
\t\t{products_group_id} /* Products */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{app_product_ref} /* Wheelify.app */,
\t\t\t\t{test_product_ref} /* WheelifyTests.xctest */,
\t\t\t);
\t\t\tname = Products;
\t\t\tsourceTree = "<group>";
\t\t}};
/* End PBXGroup section */

/* Begin PBXNativeTarget section */
\t\t{app_target_id} /* Wheelify */ = {{
\t\t\tisa = PBXNativeTarget;
\t\t\tbuildConfigurationList = {app_cfg_list} /* Build configuration list for PBXNativeTarget "Wheelify" */;
\t\t\tbuildPhases = (
\t\t\t\t{app_sources_phase} /* Sources */,
\t\t\t\t{app_frameworks_phase} /* Frameworks */,
\t\t\t\t{app_resources_phase} /* Resources */,
\t\t\t);
\t\t\tbuildRules = (
\t\t\t);
\t\t\tdependencies = (
\t\t\t);
\t\t\tname = Wheelify;
\t\t\tproductName = Wheelify;
\t\t\tproductReference = {app_product_ref} /* Wheelify.app */;
\t\t\tproductType = "com.apple.product-type.application";
\t\t}};
\t\t{test_target_id} /* WheelifyTests */ = {{
\t\t\tisa = PBXNativeTarget;
\t\t\tbuildConfigurationList = {test_cfg_list} /* Build configuration list for PBXNativeTarget "WheelifyTests" */;
\t\t\tbuildPhases = (
\t\t\t\t{test_sources_phase} /* Sources */,
\t\t\t\t{test_frameworks_phase} /* Frameworks */,
\t\t\t\t{test_resources_phase} /* Resources */,
\t\t\t);
\t\t\tbuildRules = (
\t\t\t);
\t\t\tdependencies = (
\t\t\t\t{target_dep_id} /* PBXTargetDependency */,
\t\t\t);
\t\t\tname = WheelifyTests;
\t\t\tproductName = WheelifyTests;
\t\t\tproductReference = {test_product_ref} /* WheelifyTests.xctest */;
\t\t\tproductType = "com.apple.product-type.bundle.unit-test";
\t\t}};
/* End PBXNativeTarget section */

/* Begin PBXProject section */
\t\t{project_id} /* Project object */ = {{
\t\t\tisa = PBXProject;
\t\t\tattributes = {{
\t\t\t\tBuildIndependentTargetsInParallel = 1;
\t\t\t\tLastSwiftUpdateCheck = 1540;
\t\t\t\tLastUpgradeCheck = 1540;
\t\t\t\tTargetAttributes = {{
\t\t\t\t\t{app_target_id} = {{
\t\t\t\t\t\tCreatedOnToolsVersion = 15.4;
\t\t\t\t\t}};
\t\t\t\t\t{test_target_id} = {{
\t\t\t\t\t\tCreatedOnToolsVersion = 15.4;
\t\t\t\t\t\tTestTargetID = {app_target_id};
\t\t\t\t\t}};
\t\t\t\t}};
\t\t\t}};
\t\t\tbuildConfigurationList = {proj_cfg_list} /* Build configuration list for PBXProject "Wheelify" */;
\t\t\tcompatibilityVersion = "Xcode 14.0";
\t\t\tdevelopmentRegion = en;
\t\t\thasScannedForEncodings = 0;
\t\t\tknownRegions = (
\t\t\t\ten,
\t\t\t\tBase,
\t\t\t);
\t\t\tmainGroup = {main_group_id};
\t\t\tproductRefGroup = {products_group_id} /* Products */;
\t\t\tprojectDirPath = "";
\t\t\tprojectRoot = "";
\t\t\ttargets = (
\t\t\t\t{app_target_id} /* Wheelify */,
\t\t\t\t{test_target_id} /* WheelifyTests */,
\t\t\t);
\t\t}};
/* End PBXProject section */

/* Begin PBXResourcesBuildPhase section */
\t\t{app_resources_phase} /* Resources */ = {{
\t\t\tisa = PBXResourcesBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
{app_resources_files_block}
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};
\t\t{test_resources_phase} /* Resources */ = {{
\t\t\tisa = PBXResourcesBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};
/* End PBXResourcesBuildPhase section */

/* Begin PBXSourcesBuildPhase section */
\t\t{app_sources_phase} /* Sources */ = {{
\t\t\tisa = PBXSourcesBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
{app_sources_files_block}
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};
\t\t{test_sources_phase} /* Sources */ = {{
\t\t\tisa = PBXSourcesBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
{test_sources_files_block}
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};
/* End PBXSourcesBuildPhase section */

/* Begin PBXTargetDependency section */
\t\t{target_dep_id} /* PBXTargetDependency */ = {{
\t\t\tisa = PBXTargetDependency;
\t\t\ttarget = {app_target_id} /* Wheelify */;
\t\t\ttargetProxy = {container_proxy_id} /* PBXContainerItemProxy */;
\t\t}};
/* End PBXTargetDependency section */

/* Begin XCBuildConfiguration section */
\t\t{proj_debug_cfg} /* Debug */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
\t\t\t\tALWAYS_SEARCH_USER_PATHS = NO;
\t\t\t\tCLANG_ENABLE_MODULES = YES;
\t\t\t\tCLANG_ENABLE_OBJC_ARC = YES;
\t\t\t\tCOPY_PHASE_STRIP = NO;
\t\t\t\tDEBUG_INFORMATION_FORMAT = dwarf;
\t\t\t\tENABLE_STRICT_OBJC_MSGSEND = YES;
\t\t\t\tENABLE_TESTABILITY = YES;
\t\t\t\tGCC_DYNAMIC_NO_PIC = NO;
\t\t\t\tGCC_OPTIMIZATION_LEVEL = 0;
\t\t\t\tMACOSX_DEPLOYMENT_TARGET = 14.0;
\t\t\t\tMTL_ENABLE_DEBUG_INFO = INCLUDE_SOURCE;
\t\t\t\tONLY_ACTIVE_ARCH = YES;
\t\t\t\tSDKROOT = macosx;
\t\t\t\tSWIFT_ACTIVE_COMPILATION_CONDITIONS = DEBUG;
\t\t\t\tSWIFT_OPTIMIZATION_LEVEL = "-Onone";
\t\t\t\tSWIFT_VERSION = 5.0;
\t\t\t}};
\t\t\tname = Debug;
\t\t}};
\t\t{proj_release_cfg} /* Release */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
\t\t\t\tALWAYS_SEARCH_USER_PATHS = NO;
\t\t\t\tCLANG_ENABLE_MODULES = YES;
\t\t\t\tCLANG_ENABLE_OBJC_ARC = YES;
\t\t\t\tCOPY_PHASE_STRIP = NO;
\t\t\t\tDEBUG_INFORMATION_FORMAT = "dwarf-with-dsym";
\t\t\t\tENABLE_NS_ASSERTIONS = NO;
\t\t\t\tENABLE_STRICT_OBJC_MSGSEND = YES;
\t\t\t\tMACOSX_DEPLOYMENT_TARGET = 14.0;
\t\t\t\tMTL_ENABLE_DEBUG_INFO = NO;
\t\t\t\tSDKROOT = macosx;
\t\t\t\tSWIFT_COMPILATION_MODE = wholemodule;
\t\t\t\tSWIFT_OPTIMIZATION_LEVEL = "-O";
\t\t\t\tSWIFT_VERSION = 5.0;
\t\t\t}};
\t\t\tname = Release;
\t\t}};
\t\t{app_debug_cfg} /* Debug */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
\t\t\t\tASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;
\t\t\t\tASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor;
\t\t\t\tCODE_SIGN_ENTITLEMENTS = Resources/Wheelify.entitlements;
\t\t\t\tCODE_SIGN_IDENTITY = "-";
\t\t\t\tCODE_SIGN_STYLE = Automatic;
\t\t\t\tCOMBINE_HIDPI_IMAGES = YES;
\t\t\t\tCURRENT_PROJECT_VERSION = 20;
\t\t\t\tENABLE_HARDENED_RUNTIME = YES;
\t\t\t\tGENERATE_INFOPLIST_FILE = NO;
\t\t\t\tINFOPLIST_FILE = Resources/Info.plist;
\t\t\t\tLD_RUNPATH_SEARCH_PATHS = (
\t\t\t\t\t"$(inherited)",
\t\t\t\t\t"@executable_path/../Frameworks",
\t\t\t\t);
\t\t\t\tMARKETING_VERSION = 2.0.0;
\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = app.wheelify.Wheelify;
\t\t\t\tPRODUCT_NAME = "$(TARGET_NAME)";
\t\t\t\tSWIFT_EMIT_LOC_STRINGS = YES;
\t\t\t}};
\t\t\tname = Debug;
\t\t}};
\t\t{app_release_cfg} /* Release */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
\t\t\t\tASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;
\t\t\t\tASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor;
\t\t\t\tCODE_SIGN_ENTITLEMENTS = Resources/Wheelify.entitlements;
\t\t\t\tCODE_SIGN_IDENTITY = "-";
\t\t\t\tCODE_SIGN_STYLE = Automatic;
\t\t\t\tCOMBINE_HIDPI_IMAGES = YES;
\t\t\t\tCURRENT_PROJECT_VERSION = 20;
\t\t\t\tENABLE_HARDENED_RUNTIME = YES;
\t\t\t\tGENERATE_INFOPLIST_FILE = NO;
\t\t\t\tINFOPLIST_FILE = Resources/Info.plist;
\t\t\t\tLD_RUNPATH_SEARCH_PATHS = (
\t\t\t\t\t"$(inherited)",
\t\t\t\t\t"@executable_path/../Frameworks",
\t\t\t\t);
\t\t\t\tMARKETING_VERSION = 2.0.0;
\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = app.wheelify.Wheelify;
\t\t\t\tPRODUCT_NAME = "$(TARGET_NAME)";
\t\t\t\tSWIFT_EMIT_LOC_STRINGS = YES;
\t\t\t}};
\t\t\tname = Release;
\t\t}};
\t\t{test_debug_cfg} /* Debug */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
\t\t\t\tBUNDLE_LOADER = "$(TEST_HOST)";
\t\t\t\tCODE_SIGN_STYLE = Automatic;
\t\t\t\tCURRENT_PROJECT_VERSION = 1;
\t\t\t\tGENERATE_INFOPLIST_FILE = YES;
\t\t\t\tMARKETING_VERSION = 1.0;
\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = app.wheelify.WheelifyTests;
\t\t\t\tPRODUCT_NAME = "$(TARGET_NAME)";
\t\t\t\tTEST_HOST = "$(BUILT_PRODUCTS_DIR)/Wheelify.app/Contents/MacOS/Wheelify";
\t\t\t}};
\t\t\tname = Debug;
\t\t}};
\t\t{test_release_cfg} /* Release */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
\t\t\t\tBUNDLE_LOADER = "$(TEST_HOST)";
\t\t\t\tCODE_SIGN_STYLE = Automatic;
\t\t\t\tCURRENT_PROJECT_VERSION = 1;
\t\t\t\tGENERATE_INFOPLIST_FILE = YES;
\t\t\t\tMARKETING_VERSION = 1.0;
\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = app.wheelify.WheelifyTests;
\t\t\t\tPRODUCT_NAME = "$(TARGET_NAME)";
\t\t\t\tTEST_HOST = "$(BUILT_PRODUCTS_DIR)/Wheelify.app/Contents/MacOS/Wheelify";
\t\t\t}};
\t\t\tname = Release;
\t\t}};
/* End XCBuildConfiguration section */

/* Begin XCConfigurationList section */
\t\t{proj_cfg_list} /* Build configuration list for PBXProject "Wheelify" */ = {{
\t\t\tisa = XCConfigurationList;
\t\t\tbuildConfigurations = (
\t\t\t\t{proj_debug_cfg} /* Debug */,
\t\t\t\t{proj_release_cfg} /* Release */,
\t\t\t);
\t\t\tdefaultConfigurationIsVisible = 0;
\t\t\tdefaultConfigurationName = Release;
\t\t}};
\t\t{app_cfg_list} /* Build configuration list for PBXNativeTarget "Wheelify" */ = {{
\t\t\tisa = XCConfigurationList;
\t\t\tbuildConfigurations = (
\t\t\t\t{app_debug_cfg} /* Debug */,
\t\t\t\t{app_release_cfg} /* Release */,
\t\t\t);
\t\t\tdefaultConfigurationIsVisible = 0;
\t\t\tdefaultConfigurationName = Release;
\t\t}};
\t\t{test_cfg_list} /* Build configuration list for PBXNativeTarget "WheelifyTests" */ = {{
\t\t\tisa = XCConfigurationList;
\t\t\tbuildConfigurations = (
\t\t\t\t{test_debug_cfg} /* Debug */,
\t\t\t\t{test_release_cfg} /* Release */,
\t\t\t);
\t\t\tdefaultConfigurationIsVisible = 0;
\t\t\tdefaultConfigurationName = Release;
\t\t}};
/* End XCConfigurationList section */
\t}};
\trootObject = {project_id} /* Project object */;
}}
"""


def generate_scheme() -> str:
    app_target_id = pbx_id("target.Wheelify")
    test_target_id = pbx_id("target.WheelifyTests")
    return f"""<?xml version="1.0" encoding="UTF-8"?>
<Scheme
   LastUpgradeVersion = "1540"
   version = "1.7">
   <BuildAction
      parallelizeBuildables = "YES"
      buildImplicitDependencies = "YES"
      buildArchitectures = "Automatic">
      <BuildActionEntries>
         <BuildActionEntry
            buildForTesting = "YES"
            buildForRunning = "YES"
            buildForProfiling = "YES"
            buildForArchiving = "YES"
            buildForAnalyzing = "YES">
            <BuildableReference
               BuildableIdentifier = "primary"
               BlueprintIdentifier = "{app_target_id}"
               BuildableName = "Wheelify.app"
               BlueprintName = "Wheelify"
               ReferencedContainer = "container:Wheelify.xcodeproj">
            </BuildableReference>
         </BuildActionEntry>
      </BuildActionEntries>
   </BuildAction>
   <TestAction
      buildConfiguration = "Debug"
      selectedDebuggerIdentifier = "Xcode.DebuggerFoundation.Debugger.LLDB"
      selectedLauncherIdentifier = "Xcode.DebuggerFoundation.Launcher.LLDB"
      shouldUseLaunchSchemeArgsEnv = "YES">
      <Testables>
         <TestableReference
            skipped = "NO"
            parallelizable = "YES">
            <BuildableReference
               BuildableIdentifier = "primary"
               BlueprintIdentifier = "{test_target_id}"
               BuildableName = "WheelifyTests.xctest"
               BlueprintName = "WheelifyTests"
               ReferencedContainer = "container:Wheelify.xcodeproj">
            </BuildableReference>
         </TestableReference>
      </Testables>
   </TestAction>
   <LaunchAction
      buildConfiguration = "Debug"
      selectedDebuggerIdentifier = "Xcode.DebuggerFoundation.Debugger.LLDB"
      selectedLauncherIdentifier = "Xcode.DebuggerFoundation.Launcher.LLDB"
      launchStyle = "0"
      useCustomWorkingDirectory = "NO"
      ignoresPersistentStateOnLaunch = "NO"
      debugDocumentVersioning = "YES"
      debugServiceExtension = "internal"
      allowLocationSimulation = "YES">
      <BuildableProductRunnable
         runnableDebuggingMode = "0">
         <BuildableReference
            BuildableIdentifier = "primary"
            BlueprintIdentifier = "{app_target_id}"
            BuildableName = "Wheelify.app"
            BlueprintName = "Wheelify"
            ReferencedContainer = "container:Wheelify.xcodeproj">
         </BuildableReference>
      </BuildableProductRunnable>
   </LaunchAction>
   <ProfileAction
      buildConfiguration = "Release"
      shouldUseLaunchSchemeArgsEnv = "YES"
      savedToolIdentifier = ""
      useCustomWorkingDirectory = "NO"
      debugDocumentVersioning = "YES">
      <BuildableProductRunnable
         runnableDebuggingMode = "0">
         <BuildableReference
            BuildableIdentifier = "primary"
            BlueprintIdentifier = "{app_target_id}"
            BuildableName = "Wheelify.app"
            BlueprintName = "Wheelify"
            ReferencedContainer = "container:Wheelify.xcodeproj">
         </BuildableReference>
      </BuildableProductRunnable>
   </ProfileAction>
   <AnalyzeAction
      buildConfiguration = "Debug">
   </AnalyzeAction>
   <ArchiveAction
      buildConfiguration = "Release"
      revealArchiveInOrganizer = "YES">
   </ArchiveAction>
</Scheme>
"""


def main() -> None:
    SCHEMES_DIR.mkdir(parents=True, exist_ok=True)
    pbx_path = XCODEPROJ / "project.pbxproj"
    scheme_path = SCHEMES_DIR / "Wheelify.xcscheme"
    pbx_path.write_text(generate_pbxproj(), encoding="utf-8")
    scheme_path.write_text(generate_scheme(), encoding="utf-8")
    print(f"✔ Generated {XCODEPROJ}")


if __name__ == "__main__":
    main()
