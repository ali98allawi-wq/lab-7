#!/usr/bin/env python3
"""يبني ملف التحديث: tools/release.py <مجلد mazad-update> "ملاحظة 1" "ملاحظة 2"
كل ملفات .gd عدا boot.gd (يحتاج APK جديد)."""
import glob, hashlib, json, os, re, sys, zipfile
out, notes = sys.argv[1], sys.argv[2:]
root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
v = open(os.path.join(root, "version.gd")).read()
build = int(re.search(r"BUILD := (\d+)", v)[1]); name = re.search(r'NAME := "(.+?)"', v)[1]
apk = 1  # أقل APK يكدر يشغّل التحديث، نرفعه بس إذا التحديث يحتاج boot.gd جديد
for old in glob.glob(os.path.join(out, "patch-*.zip")): os.remove(old)
fn = f"patch-{build}.zip"; p = os.path.join(out, fn)
with zipfile.ZipFile(p, "w", zipfile.ZIP_DEFLATED) as z:
    for f in sorted(glob.glob(os.path.join(root, "*.gd"))):
        if os.path.basename(f) != "boot.gd": z.write(f, os.path.basename(f))
    z.write(os.path.join(root, "boot.img"), "boot.img")  # صورة شاشة الانتظار
    for q in ("logo.img", "city.img", "tiles.img", "map.img", "world.bin", "sdf.img", "far.img", "surf.img", "signs.img", "feast1.img", "feast2.img"): z.write(os.path.join(root, q), q)
    z.write(os.path.join(root, "steps.bin"), "steps.bin")  # خطوات مسجلة
data = open(p, "rb").read()
json.dump({"build": build, "name": name, "min_apk": apk, "file": fn, "size": len(data), "sha256": hashlib.sha256(data).hexdigest(), "notes": notes},
          open(os.path.join(out, "latest.json"), "w"), ensure_ascii=False, indent=1)
print(fn, len(data) // 1024, "KB")
