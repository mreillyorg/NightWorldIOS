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
                  'mainGroup','productRefGroup','containerPortal','remoteGlobalIDString','baseConfigurationReference']:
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
assert 'Core/WidgetPreferences.swift' in paths_in(targets['NightWorldWidgets'], 'PBXSourcesBuildPhase')
def settings_for(obj):
    return {objects[k]['name']: objects[k] for k in objects[obj['buildConfigurationList']]['buildConfigurations']}
project_configs = settings_for(root)
app_configs = settings_for(targets['NightWorld'])
widget_configs = settings_for(targets['NightWorldWidgets'])
base_text = (ROOT/'Config/Build.xcconfig').read_text()
assert '#include? "Signing.xcconfig"' in base_text
defaults = dict(tuple(part.strip() for part in line.split('=', 1))
                for line in base_text.splitlines() if '=' in line and not line.startswith('//'))
assert defaults == {'CODE_SIGN_STYLE': 'Automatic', 'DEVELOPMENT_TEAM': '',
                    'NIGHTWORLD_BUNDLE_ID': 'org.nightworld.local', 'NIGHTWORLD_WIDGET_SUFFIX': '.widget'}
assert '/Config/Signing.xcconfig' in (ROOT/'.gitignore').read_text().splitlines()
assert (ROOT/'Config/Signing.example.xcconfig').is_file()
for mode in ('Debug', 'Release'):
    # Personal settings belong only to the optional local config, never inline.
    config_file = objects[project_configs[mode]['baseConfigurationReference']]
    assert config_file['path'] == 'Config/Build.xcconfig'
    for config in (project_configs[mode], app_configs[mode], widget_configs[mode]):
        assert not set(defaults).intersection(config['buildSettings'])
    for base, suffix in [(defaults['NIGHTWORLD_BUNDLE_ID'], defaults['NIGHTWORLD_WIDGET_SUFFIX']),
                         ('org.custom.nightworld', '.customwidget')]:
        def resolve(value):
            return value.replace('$(NIGHTWORLD_BUNDLE_ID)',base).replace('$(NIGHTWORLD_WIDGET_SUFFIX)',suffix)
        app_id = resolve(app_configs[mode]['buildSettings']['PRODUCT_BUNDLE_IDENTIFIER'])
        widget_id = resolve(widget_configs[mode]['buildSettings']['PRODUCT_BUNDLE_IDENTIFIER'])
        assert widget_id == app_id + suffix
    for config in (app_configs[mode], widget_configs[mode]):
        assert config['buildSettings']['MARKETING_VERSION'] == '0.4.1'
        assert config['buildSettings']['CURRENT_PROJECT_VERSION'] == '5'
widget_text = (ROOT/'Widgets/NightWorldWidget.swift').read_text()
assert '@main\nstruct NightWorldWidgets: WidgetBundle' in widget_text
for kind in ['NightWorld.WorldMap','NightWorld.Daylight','NightWorld.Clocks']:
    assert f'AppIntentConfiguration(kind: "{kind}"' in widget_text
for provider, intent in [('WorldProvider','WorldWidgetIntent'), ('DaylightProvider','DaylightWidgetIntent'),
                         ('ClockProvider','ClockWidgetIntent')]:
    assert f'struct {provider}: AppIntentTimelineProvider' in widget_text
    assert f'struct {intent}: WidgetConfigurationIntent' in widget_text
assert widget_text.count('@Environment(\\.widgetRenderingMode)') == 3
assert widget_text.count('@Parameter(title: "Colour", default: .automatic)') == 3
assert 'case automatic, red, white, amber, cyan' in widget_text
assert 'case full, high, medium, low, minimum' in widget_text
assert 'var fourthCity: WidgetCity' in widget_text
assert 'if renderingMode != .fullColor { return systemTint }' in widget_text
assert 'highContrast: true, transparentBackground: true' in widget_text
print('PASS v0.4.1 project structure, widget kinds/intents, rendering configuration, signing config and version')
# Verify the shared city catalogue and WidgetCity enum remain in sync.
city_text = (ROOT/'Core/City.swift').read_text()
city_records = re.findall(r'\.init\(id: "([^"]+)", name: "([^"]+)", latitude: (-?[\d.]+), longitude: (-?[\d.]+), zoneID: "([^"]+)"\)', city_text)
assert len(city_records) == 20
ids = [row[0] for row in city_records]
assert len(ids) == len(set(ids))
assert ids[:4] == ['brisbane', 'london', 'new-york', 'los-angeles']
for city_id, name, lat, lon, zone in city_records:
    assert -90 <= float(lat) <= 90 and -180 <= float(lon) <= 180
    ZoneInfo(zone)
city_enum = widget_text.split('enum WidgetCity: String, AppEnum {',1)[1].split('static var typeDisplayRepresentation',1)[0]
widget_ids = {}
for line in city_enum.splitlines():
    if line.strip().startswith('case '):
        for piece in line.strip()[5:].split(','):
            parts_enum = piece.strip().split('=',1)
            name = parts_enum[0].strip()
            widget_ids[name] = json.loads(parts_enum[1].strip()) if len(parts_enum)>1 else name
assert set(widget_ids.values()) == set(ids) | {'none'}
assert len(widget_ids) == len(ids) + 1
names = dict((row[0], row[1]) for row in city_records)
representations = widget_text.split('static var caseDisplayRepresentations: [WidgetCity: DisplayRepresentation] = [',1)[1].split(']',1)[0]
labels = dict(re.findall(r'\.(\w+): "([^"]+)"', representations))
assert set(labels) == set(widget_ids)
assert all(labels[key] == names[value] for key, value in widget_ids.items() if value != 'none')
expected = {
 'melbourne': ('Australia/Melbourne', '23:00', '22:00'),
 'athens': ('Europe/Athens', '14:00', '15:00'),
 'rome': ('Europe/Rome', '13:00', '14:00'),
 'paris': ('Europe/Paris', '13:00', '14:00'),
 'miami': ('America/New_York', '07:00', '08:00'),
 'denver': ('America/Denver', '05:00', '06:00'),
 'singapore': ('Asia/Singapore', '20:00', '20:00'),
 'chicago': ('America/Chicago', '06:00', '07:00'),
 'san-diego': ('America/Los_Angeles', '04:00', '05:00')
}
zones = {row[0]:row[4] for row in city_records}
for city_id, (zone, january, july) in expected.items():
    assert zones[city_id] == zone
    for month, clock in [(1,january),(7,july)]:
        utc = dt.datetime(2027,month,15,12,tzinfo=dt.timezone.utc)
        assert utc.astimezone(ZoneInfo(zone)).strftime('%H:%M') == clock
print('PASS 20 unique app/widget cities, consistent labels and IDs, correct reference winter/summer offsets')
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
