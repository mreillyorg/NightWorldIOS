#!/usr/bin/env python3
"""Regenerate the checked-in Xcode project using Python's standard library."""
from pathlib import Path
import hashlib, json
ROOT = Path(__file__).resolve().parents[1]
objects = {}

class Ref(str): pass
def oid(name): return Ref(hashlib.sha256(name.encode()).hexdigest()[:24].upper())
def add(key, isa, **fields):
    k = oid(key)
    assert k not in objects
    objects[k] = dict(isa=isa, **fields)
    return k

def encode(x, depth=0):
    if isinstance(x, Ref): return x
    if isinstance(x, str): return json.dumps(x, ensure_ascii=False)
    if isinstance(x, int): return str(x)
    if isinstance(x, dict):
        return '{\n'+''.join('\t'*(depth+1)+str(k)+' = '+encode(v,depth+1)+';\n' for k,v in x.items())+'\t'*depth+'}'
    if isinstance(x, list):
        return '(\n'+''.join('\t'*(depth+1)+encode(v,depth+1)+',\n' for v in x)+'\t'*depth+')'
    raise TypeError(x)

def file(path, kind):
    return add('file:'+path,'PBXFileReference',lastKnownFileType=kind,path=path,sourceTree='<group>')
app = file('App/NightWorldApp.swift','sourcecode.swift')
widget = file('Widgets/NightWorldWidget.swift','sourcecode.swift')
mapview = file('Shared/WorldMapView.swift','sourcecode.swift')
solar = file('Core/SolarPosition.swift','sourcecode.swift')
city = file('Core/City.swift','sourcecode.swift')
city_details = file('Core/CityDetails.swift','sourcecode.swift')
preferences = file('Core/DisplayPreferences.swift','sourcecode.swift')
widget_preferences = file('Core/WidgetPreferences.swift','sourcecode.swift')
land = file('Resources/land.json','text.json')
icon = file('App/Assets.xcassets','folder.assetcatalog')
plist = file('Widgets/Info.plist','text.plist.xml')
package = file('Package.swift','sourcecode.swift')
tests = file('Tests/NightWorldCoreTests/CoreTests.swift','sourcecode.swift')
readme = file('README.md','net.daringfireball.markdown')
attribution = file('Resources/ATTRIBUTION.md','net.daringfireball.markdown')
base_config = file('Config/Build.xcconfig','text.xcconfig')
example_config = file('Config/Signing.example.xcconfig','text.xcconfig')

def product(name, kind):
    return add('product:'+name,'PBXFileReference',explicitFileType=kind,includeInIndex=0,path=name,sourceTree='BUILT_PRODUCTS_DIR')
app_product = product('NightWorld.app','wrapper.application')
widget_product = product('NightWorldWidgets.appex','wrapper.app-extension')
products = add('products','PBXGroup',children=[app_product,widget_product],name='Products',sourceTree='<group>')
main = add('main','PBXGroup',children=[app,widget,mapview,solar,city,city_details,preferences,widget_preferences,land,icon,plist,package,tests,readme,attribution,base_config,example_config,products],sourceTree='<group>')

def phase(target, label, isa, refs):
    files = [add(target+label+str(r),'PBXBuildFile',fileRef=r) for r in refs]
    return add(target+label,isa,buildActionMask=2147483647,files=files,runOnlyForDeploymentPostprocessing=0)

app_sources = phase('app','sources','PBXSourcesBuildPhase',[app,mapview,solar,city,city_details,preferences,widget_preferences])
app_res = phase('app','resources','PBXResourcesBuildPhase',[land,icon])
app_frameworks = phase('app','frameworks','PBXFrameworksBuildPhase',[])
widget_sources = phase('widget','sources','PBXSourcesBuildPhase',[widget,mapview,solar,city,city_details,widget_preferences])
widget_res = phase('widget','resources','PBXResourcesBuildPhase',[land])
widget_frameworks = phase('widget','frameworks','PBXFrameworksBuildPhase',[])
embed_file = add('embed-file','PBXBuildFile',fileRef=widget_product,settings={'ATTRIBUTES':['RemoveHeadersOnCopy']})
embed = add('embed','PBXCopyFilesBuildPhase',buildActionMask=2147483647,dstPath='',dstSubfolderSpec=13,files=[embed_file],name='Embed App Extensions',runOnlyForDeploymentPostprocessing=0)
proxy = add('proxy','PBXContainerItemProxy',containerPortal=oid('project'),proxyType=1,remoteGlobalIDString=oid('widget-target'),remoteInfo='NightWorldWidgets')
dep = add('dependency','PBXTargetDependency',target=oid('widget-target'),targetProxy=proxy)

def configs(name, common):
    refs=[]
    for mode in ['Debug','Release']:
        settings = dict(common)
        if name == 'project':
            settings.update(SWIFT_OPTIMIZATION_LEVEL='-Onone' if mode=='Debug' else '-O',
                            DEBUG_INFORMATION_FORMAT='dwarf' if mode=='Debug' else 'dwarf-with-dsym')
            if mode=='Debug': settings.update(SWIFT_ACTIVE_COMPILATION_CONDITIONS='DEBUG',ENABLE_TESTABILITY='YES')
        extra = {'baseConfigurationReference': base_config} if name == 'project' else {}
        refs.append(add(name+mode,'XCBuildConfiguration',buildSettings=settings,name=mode,**extra))
    return add(name+'configs','XCConfigurationList',buildConfigurations=refs,defaultConfigurationIsVisible=0,defaultConfigurationName='Release')

project_configs = configs('project',dict(SDKROOT='iphoneos',IPHONEOS_DEPLOYMENT_TARGET='17.0',SWIFT_VERSION='5.0',CLANG_ENABLE_MODULES='YES',SWIFT_EMIT_LOC_STRINGS='YES',SUPPORTED_PLATFORMS='iphoneos iphonesimulator',TARGETED_DEVICE_FAMILY='1'))
shared = dict(MARKETING_VERSION='0.5.0',CURRENT_PROJECT_VERSION='6',PRODUCT_NAME='$(TARGET_NAME)',ENABLE_PREVIEWS='YES')
app_configs = configs('app',dict(shared,PRODUCT_BUNDLE_IDENTIFIER='$(NIGHTWORLD_BUNDLE_ID)',
    GENERATE_INFOPLIST_FILE='YES',INFOPLIST_KEY_CFBundleDisplayName='NightWorld',
    INFOPLIST_KEY_LSRequiresIPhoneOS='YES',INFOPLIST_KEY_UIApplicationSceneManifest_Generation='YES',
    INFOPLIST_KEY_UILaunchScreen_Generation='YES',INFOPLIST_KEY_UISupportedInterfaceOrientations_iPhone='UIInterfaceOrientationPortrait UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight',
    ASSETCATALOG_COMPILER_APPICON_NAME='AppIcon',LD_RUNPATH_SEARCH_PATHS=['$(inherited)','@executable_path/Frameworks']))
widget_configs = configs('widget',dict(shared,PRODUCT_BUNDLE_IDENTIFIER='$(NIGHTWORLD_BUNDLE_ID)$(NIGHTWORLD_WIDGET_SUFFIX)',
    GENERATE_INFOPLIST_FILE='NO',INFOPLIST_FILE='Widgets/Info.plist',APPLICATION_EXTENSION_API_ONLY='YES',
    SKIP_INSTALL='YES',LD_RUNPATH_SEARCH_PATHS=['$(inherited)','@executable_path/Frameworks','@executable_path/../../Frameworks']))
app_target = add('app-target','PBXNativeTarget',buildConfigurationList=app_configs,buildPhases=[app_sources,app_frameworks,app_res,embed],buildRules=[],dependencies=[dep],name='NightWorld',productName='NightWorld',productReference=app_product,productType='com.apple.product-type.application')
widget_target = add('widget-target','PBXNativeTarget',buildConfigurationList=widget_configs,buildPhases=[widget_sources,widget_frameworks,widget_res],buildRules=[],dependencies=[],name='NightWorldWidgets',productName='NightWorldWidgets',productReference=widget_product,productType='com.apple.product-type.app-extension')
project = add('project','PBXProject',attributes={'LastSwiftUpdateCheck':1600,'LastUpgradeCheck':1600,'BuildIndependentTargetsInParallel':'YES'},buildConfigurationList=project_configs,compatibilityVersion='Xcode 14.0',developmentRegion='en',hasScannedForEncodings=0,knownRegions=['en','Base'],mainGroup=main,productRefGroup=products,projectDirPath='',projectRoot='',targets=[app_target,widget_target])
result = {'archiveVersion':1,'classes':{},'objectVersion':56,'objects':objects,'rootObject':project}
path=ROOT/'NightWorld.xcodeproj/project.pbxproj'
path.parent.mkdir(exist_ok=True)
path.write_text('// !$*UTF8*$!\n'+encode(result)+'\n')
scheme=path.parent/'xcshareddata/xcschemes/NightWorld.xcscheme'
scheme.parent.mkdir(parents=True,exist_ok=True)
scheme.write_text(f'''<?xml version="1.0" encoding="UTF-8"?>
<Scheme LastUpgradeVersion="1600" version="1.7">
  <BuildAction parallelizeBuildables="YES" buildImplicitDependencies="YES">
    <BuildActionEntries>
      <BuildActionEntry buildForTesting="YES" buildForRunning="YES" buildForProfiling="YES" buildForArchiving="YES" buildForAnalyzing="YES">
        <BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{app_target}" BuildableName="NightWorld.app" BlueprintName="NightWorld" ReferencedContainer="container:NightWorld.xcodeproj"/>
      </BuildActionEntry>
    </BuildActionEntries>
  </BuildAction>
  <TestAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.DebuggerFoundation.Launcher.LLDB" shouldUseLaunchSchemeArgsEnv="YES"/>
  <LaunchAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.DebuggerFoundation.Launcher.LLDB" launchStyle="0" useCustomWorkingDirectory="NO" ignoresPersistentStateOnLaunch="NO" debugDocumentVersioning="YES" debugServiceExtension="internal" allowLocationSimulation="YES">
    <BuildableProductRunnable runnableDebuggingMode="0">
      <BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{app_target}" BuildableName="NightWorld.app" BlueprintName="NightWorld" ReferencedContainer="container:NightWorld.xcodeproj"/>
    </BuildableProductRunnable>
  </LaunchAction>
  <ProfileAction buildConfiguration="Release" shouldUseLaunchSchemeArgsEnv="YES" savedToolIdentifier="" useCustomWorkingDirectory="NO" debugDocumentVersioning="YES">
    <BuildableProductRunnable runnableDebuggingMode="0">
      <BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{app_target}" BuildableName="NightWorld.app" BlueprintName="NightWorld" ReferencedContainer="container:NightWorld.xcodeproj"/>
    </BuildableProductRunnable>
  </ProfileAction>
  <AnalyzeAction buildConfiguration="Debug"/>
  <ArchiveAction buildConfiguration="Release" revealArchiveInOrganizer="YES"/>
</Scheme>
''')
print(f'Generated {len(objects)} Xcode project objects.')
