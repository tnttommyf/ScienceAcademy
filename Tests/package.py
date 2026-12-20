"""Verify device Mach-O, resources, identity and ZIP integrity before distribution."""
from pathlib import Path
import io, json, plistlib, struct, sys, zipfile, hashlib
app="Payload/ScienceAcademy.app/"
def check(data):
    with zipfile.ZipFile(io.BytesIO(data)) as z:
        assert z.testzip() is None
        assert len(z.namelist()) == len(set(z.namelist()))
        assert all((name == "Payload/" or name.startswith(app)) and ".." not in name.split("/") and "/PlugIns/" not in name and not name.endswith(".swift") for name in z.namelist())
        p=plistlib.loads(z.read(app+"Info.plist"))
        assert p["CFBundleIdentifier"]=="org.scienceacademy.privateapp"
        assert p["CFBundlePackageType"]=="APPL" and "iPhoneOS" in p["CFBundleSupportedPlatforms"]
        assert p["CFBundleExecutable"]=="ScienceAcademy"
        exe=app+p["CFBundleExecutable"]
        assert z.getinfo(exe).external_attr >> 16 & 0o111
        binary=z.read(exe)
        magic,cpu,sub,kind,num=struct.unpack_from("<5I",binary)
        assert magic==0xfeedfacf and cpu==0x100000c and kind==2
        offset=32
        platforms=[]
        for i in range(num):
            typ,length=struct.unpack_from("<II",binary,offset)
            if typ==0x32: platforms.append(struct.unpack_from("<I",binary,offset+8)[0])
            assert length>=8
            offset+=length
        assert platforms==[2] and offset<len(binary)
        assert z.read(app+"atlas.png").startswith(b"\x89PNG")
        assert len(json.loads(z.read(app+"elements.json"))["Table"]["Row"])==118
        print(p['CFBundleIdentifier'],p['CFBundleShortVersionString'],p['MinimumOSVersion'],len(binary),'bytes arm64 iOS',hashlib.sha256(data).hexdigest())
ipa=Path(sys.argv[1]).read_bytes()
check(ipa)
with zipfile.ZipFile(sys.argv[2],"w",zipfile.ZIP_STORED) as out: out.writestr("ScienceAcademy.ipa",ipa)
with zipfile.ZipFile(sys.argv[2]) as out:
    assert out.namelist()==["ScienceAcademy.ipa"] and out.testzip() is None
    check(out.read("ScienceAcademy.ipa"))
