#!/usr/bin/env python3
"""Portable data/project checks plus Python reference checks; not a Swift build."""
import datetime as dt
import hashlib
import json
import math
import plistlib
import re
import xml.etree.ElementTree as ET
from pathlib import Path
from zoneinfo import ZoneInfo

ROOT = Path(__file__).resolve().parents[1]
land = ROOT / 'Resources/land.json'
polys = json.loads(land.read_text())
assert len(polys) == 127
assert sum(len(ring) for p in polys for ring in p) == 5143
for p in polys:
    for ring in p:
        assert len(ring) >= 4 and ring[0] == ring[-1]
        assert all(-180 <= x <= 180 and -90 <= y <= 90 for x, y in ring)
assert hashlib.sha256(land.read_bytes()).hexdigest() == '324b05a5fc286bb5a584defb0f52cdd76c80047960bb3d0b04ac00252e439ab8'
print('PASS Natural Earth polygons, bounds, closed rings, SHA-256')

# Minimal OpenStep property-list parser sufficient for the generated project.
source = (ROOT/'NightWorld.xcodeproj/project.pbxproj').read_text().split('\n',1)[1]
parts = re.findall(r'"(?:[^"\\]|\\.)*"|[{}();=,]|[A-Za-z0-9_.$/<>-]+', source)
index = 0
def take(expected=None):
    global index
    v = parts[index]; index += 1
    if expected is not None: assert v == expected, (v, expected)
    return v
def value():
    v = take()
    if v == '{':
        result = {}
        while parts[index] != '}':
            key = take(); take('=')
            assert key not in result
            result[key] = value(); take(';')
        take('}'); return result
    if v == '(':
        result = []
        while parts[index] != ')':
            result.append(value()); take(',')
        take(')'); return result
    return json.loads(v) if v.startswith('"') else v
project = value()
assert index == len(parts)
objects = project['objects']
root = objects[project['rootObject']]
assert root['isa'] == 'PBXProject'
assert len(root['targets']) == 2
targets = {objects[t]['name']: objects[t] for t in root['targets']}
assert set(targets) == {'NightWorld','NightWorldWidgets'}
assert targets['NightWorldWidgets']['productType'] == 'com.apple.product-type.app-extension'
assert targets['NightWorld']['productType'] == 'com.apple.product-type.application'
for o in objects.values():
    for field in ['fileRef','productReference','buildConfigurationList','target','targetProxy',
                  'mainGroup','productRefGroup','containerPortal','remoteGlobalIDString']:
        if field in o: assert o[field] in objects
    for field in ['files','children','targets','buildConfigurations','buildPhases','dependencies']:
        if field in o: assert all(i in objects for i in o[field])
    if o['isa'] == 'PBXFileReference' and o['sourceTree'] == '<group>':
        assert (ROOT/o['path']).exists(), o['path']
def paths_in(t, phase):
    return {objects[objects[f]['fileRef']]['path']
            for ph in t['buildPhases'] if objects[ph]['isa'] == phase
            for f in objects[ph]['files']}
for t in targets.values():
    assert 'Resources/land.json' in paths_in(t,'PBXResourcesBuildPhase')
    assert {'Core/City.swift','Core/SolarPosition.swift','Shared/WorldMapView.swift'} <= paths_in(t,'PBXSourcesBuildPhase')
assert paths_in(targets['NightWorld'],'PBXCopyFilesBuildPhase') == {'NightWorldWidgets.appex'}
assert len(targets['NightWorld']['dependencies']) == 1
assert 'Core/DisplayPreferences.swift' in paths_in(targets['NightWorld'], 'PBXSourcesBuildPhase')
def settings_for(obj):
    return {objects[k]['name']: objects[k]['buildSettings']
            for k in objects[obj['buildConfigurationList']]['buildConfigurations']}
project_settings = settings_for(root)
app_settings = settings_for(targets['NightWorld'])
widget_settings = settings_for(targets['NightWorldWidgets'])
for mode in ('Debug', 'Release'):
    base = project_settings[mode]['NIGHTWORLD_BUNDLE_ID']
    assert base == 'org.nightworld.local'
    app_id = app_settings[mode]['PRODUCT_BUNDLE_IDENTIFIER'].replace('$(NIGHTWORLD_BUNDLE_ID)',base)
    widget_id = widget_settings[mode]['PRODUCT_BUNDLE_IDENTIFIER'].replace('$(NIGHTWORLD_BUNDLE_ID)',base)
    assert widget_id == app_id + '.widget'
    for setting in (app_settings[mode], widget_settings[mode]):
        assert setting['MARKETING_VERSION'] == '0.2.0'
        assert setting['CURRENT_PROJECT_VERSION'] == '2'
print('PASS v0.2 profile source membership, shared bundle ID and matching version/build numbers')
scheme = ET.parse(ROOT/'NightWorld.xcodeproj/xcshareddata/xcschemes/NightWorld.xcscheme')
assert all(e.attrib['BlueprintIdentifier'] in root['targets'] for e in scheme.iter('BuildableReference'))
with (ROOT/'Widgets/Info.plist').open('rb') as f:
    assert plistlib.load(f)['NSExtension']['NSExtensionPointIdentifier'] == 'com.apple.widgetkit-extension'
assets = ROOT/'App/Assets.xcassets/AppIcon.appiconset'
meta = json.loads((assets/'Contents.json').read_text())
png = (assets/meta['images'][0]['filename']).read_bytes()
assert png[:8] == b'\x89PNG\r\n\x1a\n' and int.from_bytes(png[16:20],'big') == 1024 and int.from_bytes(png[20:24],'big') == 1024
print('PASS OpenStep structure, target membership, extension embedding, scheme, plist, icon')

# Independent Python evaluation of the documented NOAA-style equations:
def position(date):
    t = (date.timestamp()/86400 + 2440587.5 - 2451545)/36525
    l = (280.46646+t*(36000.76983+.0003032*t))%360
    m = math.radians((357.52911+t*(35999.05029-.0001537*t))%360)
    e = .016708634-t*(.000042037+.0000001267*t)
    c = math.sin(m)*(1.914602-t*(.004817+.000014*t))+math.sin(2*m)*(.019993-.000101*t)+math.sin(3*m)*.000289
    omega = math.radians(125.04-1934.136*t)
    lam = math.radians(l+c-.00569-.00478*math.sin(omega))
    eps=math.radians(23+(26+(21.448-t*(46.815+t*(.00059-t*.001813)))/60)/60+.00256*math.cos(omega))
    y=math.tan(eps/2)**2; lr=math.radians(l)
    eq=4*math.degrees(y*math.sin(2*lr)-2*e*math.sin(m)+4*e*y*math.sin(m)*math.cos(2*lr)-.5*y*y*math.sin(4*lr)-1.25*e*e*math.sin(2*m))
    dec=math.degrees(math.asin(math.sin(eps)*math.sin(lam)))
    lon=(180-((date.timestamp()%86400)/60+eq)/4+180)%360-180
    return dec,lon
def d(s): return dt.datetime.fromisoformat(s.replace('Z','+00:00'))
for stamp,expected in [('2025-03-20T09:01:00Z',0),('2025-06-21T02:42:00Z',23.44),('2025-12-21T15:03:00Z',-23.44)]:
    dec, lon=position(d(stamp))
    assert abs(dec-expected)<.1,(stamp,dec)
    print(f'PASS reference {stamp}: declination {dec:.4f}°, subsolar longitude {lon:.4f}°')
assert abs(position(d('2025-03-20T12:00:00Z'))[1]-1.85)<.25
city = d('2025-07-15T16:30:00Z')
assert city.astimezone(ZoneInfo('Australia/Brisbane')).strftime('%H:%M') == '02:30'
assert city.astimezone(ZoneInfo('Europe/London')).strftime('%H:%M') == '17:30'
print('PASS Python reference subsolar longitude and DST sanity checks')

def interval(dec, center, latitude, threshold):
    p, delta = map(math.radians, (latitude, dec))
    a, b = math.sin(p)*math.sin(delta), math.cos(p)*math.cos(delta)
    target = math.sin(math.radians(threshold))
    if abs(b)<1e-12: return [(-180,180)] if a>=target else []
    x=(target-a)/b
    if x<=-1: return [(-180,180)]
    if x>=1: return []
    width=math.degrees(math.acos(x))
    return [(max(-180,center-width+offset),min(180,center+width+offset))
        for offset in (-360,0,360)
        if max(-180,center-width+offset)<min(180,center+width+offset)]
assert interval(23.44,175,0,0) == [(-180,-95),(85,180)]
assert interval(23.44,175,85,0) == [(-180,180)]
assert interval(23.44,175,-85,0) == []
for dec in (-23.44,0,23.44):
    for lat in range(-90,91,5):
        for threshold in (-6,0):
            ranges=interval(dec,-165,lat,threshold)
            p,delta=map(math.radians,(lat,dec))
            for lon in range(-179,180,7):
                dot=math.sin(p)*math.sin(delta)+math.cos(p)*math.cos(delta)*math.cos(math.radians(lon+165))
                alt=math.degrees(math.asin(max(-1,min(1,dot))))
                if abs(alt-threshold)>1e-4:
                    assert any(a<=lon<=b for a,b in ranges)==(alt>=threshold)
print('PASS Python interval reference: antimeridian, polar day/night, latitude/longitude sample grid')
print('NOTE: Swift compilation, XCTest, iOS device and WidgetKit runtime remain unverified.')
