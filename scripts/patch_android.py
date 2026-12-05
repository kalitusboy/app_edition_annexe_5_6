import pathlib
import re
import shutil

KOTLIN = "1.9.22"
root = pathlib.Path("android")

def edit(path, fn):
    p = root / path
    if not p.exists(): return False
    s = p.read_text(encoding="utf-8")
    n = fn(s)
    if n != s:
        p.write_text(n, encoding="utf-8")
        print("patched", p)
    return True

# 1) Kotlin & AGP
def kotlin_settings(s): return re.sub(r'(org\.jetbrains\.kotlin\.android"\s+version\s+")[\d.]+(")', r"\g<1>%s\g<2>" % KOTLIN, s)
def kotlin_legacy(s): return re.sub(r"(ext\.kotlin_version\s*=\s*')[\d.]+(')", r"\g<1>%s\g<2>" % KOTLIN, s)

AGP = "8.6.0"
GRADLE = "8.7"

def agp_settings(s): return re.sub(r'(com\.android\.application"\s+version\s+")[\d.]+(")', r"\g<1>%s\g<2>" % AGP, s)
def agp_legacy(s): return re.sub(r"(com\.android\.tools\.build:gradle:)[\d.]+", r"\g<1>%s" % AGP, s)

edit("settings.gradle", agp_settings)
edit("build.gradle", agp_legacy)
edit("gradle/wrapper/gradle-wrapper.properties", lambda s: re.sub(r"gradle-[\d.]+-(all|bin)\.zip", r"gradle-%s-all.zip" % GRADLE, s))

edit("settings.gradle", kotlin_settings)
edit("settings.gradle.kts", lambda s: re.sub(r'(org\.jetbrains\.kotlin\.android"\)?\s*version\s*"?)[\d.]+', r"\g<1>%s" % KOTLIN, s))
edit("build.gradle", kotlin_legacy)

# 2) Désucrage, compileSdk et NDK
def build_gradle_patch(s):
    if "coreLibraryDesugaringEnabled" not in s:
        s = re.sub(r"(compileOptions\s*\{)", r"\1\n        coreLibraryDesugaringEnabled true", s, count=1)
    
    if "desugar_jdk_libs" not in s:
        dep = "\ndependencies {\n    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.0.4'\n}\n"
        if re.search(r"^dependencies\s*\{", s, re.M):
            s = re.sub(r"^(dependencies\s*\{)", r"\1\n    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.0.4'", s, count=1, flags=re.M)
        else:
            s += dep
            
    # compileSdk 35
    s = re.sub(r"compileSdkVersion\s+flutter\.compileSdkVersion", "compileSdkVersion 35", s)
    s = re.sub(r"compileSdk\s*=?\s*flutter\.compileSdkVersion", "compileSdk = 35", s)
    
    # Force NDK Version (استبدال القيمة الافتراضية أو إضافتها)
    if "ndkVersion" in s:
        # إذا كانت القيمة الحالية هي flutter.ndkVersion أو أي شيء آخر، استبدلها
        s = re.sub(r'ndkVersion\s*=\s*["\'].*?["\']', 'ndkVersion = "26.1.10909125"', s)
        s = re.sub(r'ndkVersion\s+flutter\.ndkVersion', 'ndkVersion "26.1.10909125"', s)
    else:
        s = re.sub(r"(android\s*\{)", r'\1\n    ndkVersion = "26.1.10909125"', s, count=1)

    # Désactive lintVital
    if "checkReleaseBuilds" not in s:
        s = re.sub(r"(android\s*\{)", r"\1\n    lint {\n        checkReleaseBuilds false\n        abortOnError false\n    }", s, count=1)
    return s

edit("app/build.gradle", build_gradle_patch)
edit("app/build.gradle.kts", build_gradle_patch)

# 3) Manifeste (Permissions) & Label
def manifest_patch(s):
    if 'android:label="' not in s:
        s = re.sub(r"<application", '<application\n        android:label="Habitat Rural"', s, count=1)
    else:
        s = re.sub(r'android:label="[^"]*"', 'android:label="Habitat Rural"', s, count=1)
    return s

edit("app/src/main/AndroidManifest.xml", manifest_patch)

# 4) Icônes Android
icons = pathlib.Path("assets/android_icons")
if icons.exists():
    for d in icons.iterdir():
        src = d / "ic_launcher.png"
        if src.exists():
            dst = root / "app/src/main/res" / d.name
            dst.mkdir(parents=True, exist_ok=True)
            shutil.copy(src, dst / "ic_launcher.png")
            print("icon", dst)
