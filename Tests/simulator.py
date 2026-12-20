import json,subprocess,time
def command(*args):
    return subprocess.check_output(['xcrun','simctl',*args],text=True).strip()
devices=json.loads(command('list','devices','available','-j'))['devices']
phones=[d for key,rows in devices.items() if 'iOS' in key for d in rows if d['name'].startswith('iPhone')]
assert phones
for index,phone in enumerate([next((d for d in phones if 'SE (' in d['name']),next(d for d in phones if 'Max' not in d['name'])),next(d for d in phones if 'Pro Max' in d['name'])]):
    uid=phone['udid']
    print(phone['name'],flush=True)
    command('bootstatus',uid,'-b')
    try:
        command('install',uid,'sim/Build/Products/Debug-iphonesimulator/ScienceAcademy.app')
        for n in range(2):
            command('launch',uid,'org.scienceacademy.privateapp')
            time.sleep(6)
            command('io',uid,'screenshot',f'phone{index}-{n}.png')
            command('terminate',uid,'org.scienceacademy.privateapp')
    finally:
        command('shutdown',uid)
