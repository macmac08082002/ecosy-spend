import time
from pathlib import Path
import paramiko

ADB = r"C:\Users\lehon\AppData\Local\Android\Sdk\platform-tools\adb.exe"
SERIAL = "a0470a5d0523"
APK = r"C:\ecosy-builds\ecosy_spend\build\app\outputs\flutter-apk\app-release.apk"
OUT_DIR = Path(r"C:\Users\Administrator\Documents\Agent_David\workspace\runtime\screenshots")
OUT_DIR.mkdir(parents=True, exist_ok=True)

c = paramiko.SSHClient()
c.set_missing_host_key_policy(paramiko.AutoAddPolicy())
c.connect(
    "100.85.83.50",
    port=22,
    username="lehon",
    key_filename=r"C:\Users\Administrator\.ssh\id_ed25519",
    timeout=15,
)

def run(cmd: str) -> tuple[int, str, str]:
    _, stdout, stderr = c.exec_command(cmd)
    out = stdout.read().decode("utf-8", errors="replace")
    err = stderr.read().decode("utf-8", errors="replace")
    code = stdout.channel.recv_exit_status()
    return code, out, err

sftp = c.open_sftp()

def snap(remote_name: str, local_name: str):
    run(f'"{ADB}" -s {SERIAL} shell screencap -p /sdcard/{remote_name} && "{ADB}" -s {SERIAL} pull /sdcard/{remote_name} C:\\Users\\lehon\\{remote_name}')
    local_path = OUT_DIR / local_name
    sftp.get(remote_name, str(local_path))
    print(f"Saved {local_path} ({local_path.stat().st_size} bytes)")

print("=== 1. Install fresh APK & clear app data so S1 Onboarding shows cleanly ===")
code, out, err = run(f'"{ADB}" -s {SERIAL} install -r "{APK}"')
print(f"install exit={code} {out.strip()}")
if code != 0:
    print(err)
    raise SystemExit(code)

run(f'"{ADB}" -s {SERIAL} shell input keyevent 224')
run(f'"{ADB}" -s {SERIAL} shell pm clear pro.ecosy.spend')
run(f'"{ADB}" -s {SERIAL} logcat -c')
run(f'"{ADB}" -s {SERIAL} shell monkey -p pro.ecosy.spend -c android.intent.category.LAUNCHER 1')
time.sleep(3.5)

# 1. S1 Onboarding screenshot (with fixed 2-row currency chips)
snap("ecosy_s1.png", "ecosy_spend_redmi_1.png")

# 2. Tap "Bắt đầu ghi chép" CTA (bottom bar center: x=540, y=2145 on 1080x2400)
run(f'"{ADB}" -s {SERIAL} shell input tap 540 2145')
time.sleep(2.0)
snap("ecosy_s2.png", "ecosy_spend_redmi_2_home.png")

# 3. Tap FAB '+' (bottom right above nav bar: x=940, y=1970 on 1080x2400)
run(f'"{ADB}" -s {SERIAL} shell input tap 940 1970')
time.sleep(1.5)
snap("ecosy_s3.png", "ecosy_spend_redmi_3_keypad.png")

# 4. Close S3 by tapping Android back key, then tap Bills tab (2nd of 4 tabs: x=405, y=2190)
run(f'"{ADB}" -s {SERIAL} shell input keyevent 4')
time.sleep(1.0)
run(f'"{ADB}" -s {SERIAL} shell input tap 405 2190')
time.sleep(1.2)
snap("ecosy_s4.png", "ecosy_spend_redmi_4_bills.png")

# Check logcat for any fatal errors after full walkthrough
_, log_err, _ = run(f'"{ADB}" -s {SERIAL} logcat -d -t 80 *:E')
_, pid_out, _ = run(f'"{ADB}" -s {SERIAL} shell pidof pro.ecosy.spend')
print(f"=== Post-walkthrough PID: {pid_out.strip()} ===")
print("=== Post-walkthrough logcat *:E ===")
print(log_err.strip() or "(0 error lines)")

sftp.close()
c.close()
