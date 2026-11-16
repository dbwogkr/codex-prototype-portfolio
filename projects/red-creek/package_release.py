"""Package only a compiled release with passing unit, resource and Minecraft GameTests."""
from pathlib import Path
import argparse
import hashlib
import json
import shutil
import xml.etree.ElementTree as ET
import zipfile

ROOT = Path(__file__).resolve().parent

def tests(path):
    root = ET.parse(path).getroot()
    cases = list(root.iter('testcase'))
    assert cases, f'No test cases in {path}'
    assert not list(root.iter('failure')) and not list(root.iter('error')), f'Failed tests in {path}'
    assert not list(root.iter('skipped')), f'Skipped tests in {path}'
    return [case.attrib.get('name','') for case in cases]

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--out',type=Path,default=ROOT/'release')
    out = parser.parse_args().out.resolve()
    jar = ROOT/'build/libs/redcreek-0.3.0-alpha.jar'
    unit = ROOT/'build/test-results/test/TEST-kr.redcreek.FrontierRulesTest.xml'
    runtime = ROOT/'build/gametest-results.xml'
    terrain_unit = ROOT/'build/test-results/test/TEST-kr.redcreek.WesternLayoutTest.xml'
    unit_cases, runtime_cases = tests(unit)+tests(terrain_unit), tests(runtime)
    resources = json.loads((ROOT/'build/resource-validation.json').read_text(encoding='utf-8'))
    with zipfile.ZipFile(jar) as z:
        assert z.testzip() is None
        assert 'kr/redcreek/RedCreek.class' in z.namelist()
        assert 'kr/redcreek/RedCreekClient.class' in z.namelist()
        assert not any('GameTests' in name or 'redcreek_tests' in name for name in z.namelist())
        meta = json.loads(z.read('fabric.mod.json'))
        assert meta['version'] == '0.3.0-alpha'
        # Ensure the delivered resources are exactly the resources tested in development.
        for file in (ROOT/'src/main/resources').rglob('*'):
            if file.is_file(): assert z.read(file.relative_to(ROOT/'src/main/resources').as_posix()) == file.read_bytes()
    out.mkdir(parents=True,exist_ok=True)
    shutil.copy2(jar,out/jar.name)
    shutil.copy2(ROOT/'README_KO.md',out/'README_KO.md')
    shutil.copy2(ROOT/'LICENSE',out/'LICENSE')
    shutil.copy2(ROOT/'build/WESTERN_MAP.png',out/'WESTERN_MAP.png')
    evidence = out/'validation'; evidence.mkdir(exist_ok=True)
    for file in (unit,terrain_unit,runtime,ROOT/'build/resource-validation.json'):
        shutil.copy2(file,evidence/file.name)
    report = {
        'version':'0.3.0-alpha','minecraft':'1.20.1','fabric_loader':'0.15.11','fabric_api':'0.92.2+1.20.1',
        'map_extent_blocks':{'x':[-1500,1700],'z':[-2200,400]},
        'java_class_target':17,'build_jdk':21,'compiled_main_and_client':True,
        'unit_tests_passed':unit_cases,'minecraft_headless_gametests_passed':runtime_cases,
        'resource_validation':resources,'release_jar_sha256':hashlib.sha256(jar.read_bytes()).hexdigest(),
        'client_visual_playthrough_tested':False,'full_campaign_runtime_playthrough_tested':False,
        'limitations':['No manual graphical client playthrough or long-session combat balance test.',
                       'No old-world terrain migration; use a fresh single-player world.',
                       'New regional buildings are exploration landmarks without new NPC stories. Rail is manual minecart track, not an automatic train.',
                       'Only one repeatable bounty and a two-deputy pursuit wave are implemented.',
                       'Persistent state is tested by NBT round-trip; full save-close-reopen playthrough remains manual.']}
    report['gametest_dimension_fixture'] = 'Vanilla 1.20.1 TestServer uses a test-only flat preset containing the exact production frontier dimension definition. Encounter chunks are explicitly kept ticking for headless mock connections.'
    (out/'VALIDATION.json').write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
    source = out/'source'; source.mkdir(exist_ok=True)
    for name in ['build.gradle','settings.gradle','gradle.properties','gradlew','gradlew.bat','.gitignore',
                 'generate_resources.py','validate_resources.py','package_release.py','render_map.py','README_KO.md','LICENSE']:
        shutil.copy2(ROOT/name,source/name)
    for name in ['src','gradle']:
        shutil.copytree(ROOT/name,source/name,dirs_exist_ok=True)
    (source/'legacy').mkdir(exist_ok=True)
    for name in ['build.py','validate.py','README_KO.md','LICENSE']:
        shutil.copy2(ROOT/'legacy'/name,source/'legacy'/name)
    members = sorted(p for p in out.rglob('*') if p.is_file() and p.name != 'SHA256SUMS.txt')
    sums = '\n'.join(hashlib.sha256(p.read_bytes()).hexdigest()+'  '+p.relative_to(out).as_posix() for p in members)+'\n'
    (out/'SHA256SUMS.txt').write_text(sums,encoding='utf-8')
    bundle = out.parent/(out.name+'.zip')
    with zipfile.ZipFile(bundle,'w',zipfile.ZIP_DEFLATED) as z:
        for p in sorted(out.rglob('*')):
            if p.is_file(): z.write(p,p.relative_to(out).as_posix())
    with zipfile.ZipFile(bundle) as z: assert z.testzip() is None
    print(f'Release: {out}\nBundle: {bundle}\nJAR SHA256: {report["release_jar_sha256"]}')

if __name__ == '__main__': main()
