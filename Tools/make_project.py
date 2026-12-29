#!/usr/bin/env python3
"""Regenerates PersianKeyboard.xcodeproj and the two Info.plist files."""
import hashlib, os, plistlib
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); os.chdir(root)
uid = lambda s: hashlib.md5(s.encode()).hexdigest()[:24].upper()
FONTS = ['Vazirmatn-Regular.ttf', 'Vazirmatn-Medium.ttf', 'Vazirmatn-Bold.ttf']
common = {'CFBundleDevelopmentRegion': 'fa', 'CFBundleExecutable': '$(EXECUTABLE_NAME)', 'CFBundleIdentifier': '$(PRODUCT_BUNDLE_IDENTIFIER)',
          'CFBundleInfoDictionaryVersion': '6.0', 'CFBundleName': '$(PRODUCT_NAME)', 'CFBundleDisplayName': 'کیبورد فارسی',
          'CFBundlePackageType': '$(PRODUCT_BUNDLE_PACKAGE_TYPE)', 'CFBundleShortVersionString': '$(MARKETING_VERSION)',
          'CFBundleVersion': '$(CURRENT_PROJECT_VERSION)', 'UIAppFonts': FONTS}
app = dict(common, LSRequiresIPhoneOS=True, UILaunchScreen={}, ITSAppUsesNonExemptEncryption=False,
           UIApplicationSceneManifest={'UIApplicationSupportsMultipleScenes': False},
           UISupportedInterfaceOrientations=['UIInterfaceOrientationPortrait', 'UIInterfaceOrientationLandscapeLeft', 'UIInterfaceOrientationLandscapeRight'])
app['UISupportedInterfaceOrientations~ipad'] = app['UISupportedInterfaceOrientations'] + ['UIInterfaceOrientationPortraitUpsideDown']
ext = dict(common, NSExtension={'NSExtensionPointIdentifier': 'com.apple.keyboard-service',
           'NSExtensionPrincipalClass': '$(PRODUCT_MODULE_NAME).KeyboardViewController',
           'NSExtensionAttributes': {'IsASCIICapable': True, 'PrefersRightToLeft': True, 'PrimaryLanguage': 'fa', 'RequestsOpenAccess': False}})
plistlib.dump(app, open('App/Info.plist', 'wb')); plistlib.dump(ext, open('Keyboard/Info.plist', 'wb'))

objs = {}
def add(tag, isa, **kw): objs[uid(tag)] = dict(isa=isa, **kw); return uid(tag)
TYPES = {'.swift': 'sourcecode.swift', '.plist': 'text.plist.xml', '.xcassets': 'folder.assetcatalog', '.ttf': 'file', '.bin': 'file', '.md': 'net.daringfireball.markdown', '.xcprivacy': 'text.xml'}
def ref(folder, f):
    return add(f'ref/{folder}/{f}', 'PBXFileReference', lastKnownFileType=TYPES[os.path.splitext(f)[1]], path=f, sourceTree='<group>')
def build(t, r, **kw): return add(f'build/{t}/{r}', 'PBXBuildFile', fileRef=r, **kw)
files = lambda d: sorted(f for f in os.listdir(d) if os.path.splitext(f)[1] in TYPES)
R = {d: {f: ref(d, f) for f in files(d)} for d in ('App', 'Keyboard', 'Fonts')}
prod = {'App': add('prod/app', 'PBXFileReference', explicitFileType='wrapper.application', includeInIndex='0', path='PersianKeyboard.app', sourceTree='BUILT_PRODUCTS_DIR'),
        'Keyboard': add('prod/ext', 'PBXFileReference', explicitFileType='wrapper.app-extension', includeInIndex='0', path='FarsiKeys.appex', sourceTree='BUILT_PRODUCTS_DIR')}
groups = [add('g/' + d, 'PBXGroup', children=list(R[d].values()), path=d, sourceTree='<group>') for d in R]
products = add('g/products', 'PBXGroup', children=list(prod.values()), name='Products', sourceTree='<group>')
main = add('g/main', 'PBXGroup', children=[ref('', 'README.md')] + groups + [products], sourceTree='<group>')
def configs(name, base, extra=lambda c: {}):
    ids = [add(f'cfg/{name}/{c}', 'XCBuildConfiguration', name=c, buildSettings={**base, **extra(c)}) for c in ('Debug', 'Release')]
    return add(f'cfgs/{name}', 'XCConfigurationList', buildConfigurations=ids, defaultConfigurationIsVisible='0', defaultConfigurationName='Release')
proj_cfg = configs('project', dict(SDKROOT='iphoneos', IPHONEOS_DEPLOYMENT_TARGET='16.0', SWIFT_VERSION='5.0', TARGETED_DEVICE_FAMILY='1,2', CODE_SIGN_STYLE='Automatic',
    MARKETING_VERSION='1.1', CURRENT_PROJECT_VERSION='2', CLANG_ENABLE_MODULES='YES', ALWAYS_SEARCH_USER_PATHS='NO', ENABLE_USER_SCRIPT_SANDBOXING='YES',
    # Optimised even in Debug: the word engine runs on every key press.
    SWIFT_OPTIMIZATION_LEVEL='-O'),
    lambda c: dict(ONLY_ACTIVE_ARCH='YES', DEBUG_INFORMATION_FORMAT='dwarf', ENABLE_TESTABILITY='YES') if c == 'Debug'
    else dict(SWIFT_COMPILATION_MODE='wholemodule', DEBUG_INFORMATION_FORMAT='dwarf-with-dsym', VALIDATE_PRODUCT='YES'))
PROJECT = uid('project')
def target(d, name, ptype, bundle, phases=(), deps=(), **settings):
    res = [f for f in R[d] if f.endswith(('.xcassets', '.bin', '.xcprivacy'))]
    p = [add(f'src/{d}', 'PBXSourcesBuildPhase', buildActionMask='2147483647', files=[build(d, R[d][f]) for f in R[d] if f.endswith('.swift')], runOnlyForDeploymentPostprocessing='0'),
         add(f'frm/{d}', 'PBXFrameworksBuildPhase', buildActionMask='2147483647', files=[], runOnlyForDeploymentPostprocessing='0'),
         add(f'res/{d}', 'PBXResourcesBuildPhase', buildActionMask='2147483647', files=[build(d, R[d][f]) for f in res] + [build(d, R['Fonts'][f]) for f in FONTS], runOnlyForDeploymentPostprocessing='0')]
    base = dict(PRODUCT_NAME='$(TARGET_NAME)', PRODUCT_BUNDLE_IDENTIFIER=bundle, INFOPLIST_FILE=f'{d}/Info.plist', GENERATE_INFOPLIST_FILE='NO', **settings)
    return add(f'target/{d}', 'PBXNativeTarget', buildConfigurationList=configs(d, base), buildPhases=p + list(phases), buildRules=[], dependencies=list(deps),
               name=name, productName=name, productReference=prod[d], productType=ptype)
BUNDLE = 'com.einikarimkandi.persiankeyboard'
ext_t = target('Keyboard', 'FarsiKeys', 'com.apple.product-type.app-extension', BUNDLE + '.keys', SKIP_INSTALL='YES', APPLICATION_EXTENSION_API_ONLY='YES',
               LD_RUNPATH_SEARCH_PATHS=['$(inherited)', '@executable_path/Frameworks', '@executable_path/../../Frameworks'])
proxy = add('proxy', 'PBXContainerItemProxy', containerPortal=PROJECT, proxyType='1', remoteGlobalIDString=ext_t, remoteInfo='FarsiKeys')
dep = add('dep', 'PBXTargetDependency', target=ext_t, targetProxy=proxy)
embed = add('embed', 'PBXCopyFilesBuildPhase', buildActionMask='2147483647', dstPath='', dstSubfolderSpec='13', name='Embed Foundation Extensions',
            files=[build('embed', prod['Keyboard'], settings={'ATTRIBUTES': ['RemoveHeadersOnCopy']})], runOnlyForDeploymentPostprocessing='0')
app_t = target('App', 'PersianKeyboard', 'com.apple.product-type.application', BUNDLE, [embed], [dep], ASSETCATALOG_COMPILER_APPICON_NAME='AppIcon',
               ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME='AccentColor', LD_RUNPATH_SEARCH_PATHS=['$(inherited)', '@executable_path/Frameworks'])
objs[PROJECT] = dict(isa='PBXProject', attributes=dict(BuildIndependentTargetsInParallel='1', LastUpgradeCheck='1600'), buildConfigurationList=proj_cfg,
                     compatibilityVersion='Xcode 14.0', developmentRegion='fa', hasScannedForEncodings='0', knownRegions=['fa', 'en', 'Base'], mainGroup=main,
                     productRefGroup=products, projectDirPath='', projectRoot='', targets=[app_t, ext_t])
def q(v, ind=2):
    t = '\t' * ind
    if isinstance(v, dict): return '{\n' + ''.join(f'{t}\t{q(k)} = {q(x, ind + 1)};\n' for k, x in v.items()) + t + '}'
    if isinstance(v, (list, tuple)): return '(\n' + ''.join(f'{t}\t{q(x, ind + 1)},\n' for x in v) + t + ')'
    v = str(v)
    return v if v and all(c.isascii() and (c.isalnum() or c in '_./') for c in v) else '"' + v.replace('\\', '\\\\').replace('"', '\\"') + '"'
os.makedirs('PersianKeyboard.xcodeproj', exist_ok=True)
open('PersianKeyboard.xcodeproj/project.pbxproj', 'w', encoding='utf8').write('// !$*UTF8*$!\n' + q(dict(archiveVersion='1', classes={}, objectVersion='56', objects=objs, rootObject=PROJECT), 0) + '\n')
