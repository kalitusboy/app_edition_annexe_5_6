import pathlib
import re
import shutil

KOTLIN = "1.9.22"
AGP = "8.6.0"
GRADLE = "8.7"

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

# 1) تحديث settings.gradle أو settings.gradle.kts
def patch_settings_gradle(s):
    s = re.sub(r'(id\s*["\']com\.android\.application["\']\s+version\s+["\'])[\d\.]+(["\'])', rf'\g<1>{AGP}\g<2>', s)
    s = re.sub(r'(id\s*["\']org\.jetbrains\.kotlin\.android["\']\s+version\s+["\'])[\d\.]+(["\'])', rf'\g<1>{KOTLIN}\g<2>', s)
    return s

def patch_settings_gradle_kts(s):
    s = re.sub(r'(id\s*\(\s*["\']com\.android\.application["\']\s*\)\s*version\s*["\'])[\d\.]+(["\'])', rf'\g<1>{AGP}\g<2>', s)
    s = re.sub(r'(id\s*\(\s*["\']org\.jetbrains\.kotlin\.android["\']\s*\)\s*version\s*["\'])[\d\.]+(["\'])', rf'\g<1>{KOTLIN}\g<2>', s)
    return s

edit("settings.gradle", patch_settings_gradle)
edit("settings.gradle.kts", patch_settings_gradle_kts)

# 2) تحديث build.gradle (القديم)
def patch_build_gradle(s):
    s = re.sub(r"(com\.android\.tools\.build:gradle:)[\d\.]+", rf"\g<1>{AGP}", s)
    s = re.sub(r"(ext\.kotlin_version\s*=\s*['\"])[\d\.]+(['\"])", rf"\g<1>{KOTLIN}\g<2>", s)
    return s
edit("build.gradle", patch_build_gradle)

# 3) تحديث Gradle Wrapper
def patch_gradle_wrapper(s):
    return re.sub(r"gradle-[\d\.]+-(all|bin)\.zip", f"gradle-{GRADLE}-all.zip", s)
edit("gradle/wrapper/gradle-wrapper.properties", patch_gradle_wrapper)

# 4) تحديث app/build.gradle (المكتبات والـ NDK)
def patch_app_build_gradle(s):
    if "coreLibraryDesugaringEnabled" not in s:
        s = re.sub(r"(compileOptions\s*\{)", r"\1\n        coreLibraryDesugaringEnabled true", s, count=1)
    
    if "desugar_jdk_libs" not in s:
        if re.search(r"^dependencies\s*\{", s, re.M):
            s = re.sub(r"^(dependencies\s*\{)", r"\1\n    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.0.4'", s, count=1, flags=re.M)
        else:
            s += "\ndependencies {\n    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.0.4'\n}\n"
            
    s = re.sub(r"compileSdkVersion\s+flutter\.compileSdkVersion", "compileSdkVersion 35", s)
    s = re.sub(r"compileSdk\s*=?\s*flutter\.compileSdkVersion", "compileSdk = 35", s)
    
    # إجبار NDK على الإصدار المطلوب
    if "ndkVersion" in s:
        s = re.sub(r'ndkVersion\s*=\s*["\'].*?["\']', 'ndkVersion = "26.1.10909125"', s)
        s = re.sub(r'ndkVersion\s+flutter\.ndkVersion', 'ndkVersion "26.1.10909125"', s)
        s = re.sub(r'ndkVersion\s*=\s*flutter\.ndkVersion', 'ndkVersion = "26.1.10909125"', s)
    else:
        s = re.sub(r"(android\s*\{)", r'\1\n    ndkVersion = "26.1.10909125"', s, count=1)

    if "checkReleaseBuilds" not in s:
        s = re.sub(r"(android\s*\{)", r"\1\n    lint {\n        checkReleaseBuilds false\n        abortOnError false\n    }", s, count=1)
    return s

edit("app/build.gradle", patch_app_build_gradle)
edit("app/build.gradle.kts", patch_app_build_gradle)

# 5) اسم التطبيق
def patch_manifest(s):
    return re.sub(r'android:label="[^"]*"', 'android:label="Habitat Rural"', s, count=1)
edit("app/src/main/AndroidManifest.xml", patch_manifest)

# 6) الأيقونات
icons = pathlib.Path("assets/android_icons")
if icons.exists():
    for d in icons.iterdir():
        src = d / "ic_launcher.png"
        if src.exists():
            dst = root / "app/src/main/res" / d.name
            dst.mkdir(parents=True, exist_ok=True)
            shutil.copy(src, dst / "ic_launcher.png")
            print("icon", dst)
