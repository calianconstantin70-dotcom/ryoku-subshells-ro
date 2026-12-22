import QtQuick
import Quickshell
import Quickshell.Io

// Colector comun usor de telemetrie pentru barele native Ryoku RO (coretemp, AppleSMC, Radeon 580X, SSD 4TB, Hyprland)
Item {
    id: telemetry
    visible: false

    property int intervalMs: 2500
    property bool active: true

    property int cpuTempC: 0
    property int fanRpm: 0
    property int gpuTempC: 0
    property int gpuBusyPct: 0
    property int vramUsedMb: 0
    property int vramTotalMb: 8192
    property string ssdInfo: "--"
    property int activeWorkspace: 1
    property var occupiedWorkspaces: ({})
    property string activeWindowTitle: "Desktop Ryoku"
    property string clockText: Qt.formatDateTime(new Date(), "HH:mm")
    property string dateText: ""
    property bool gameModeActive: false

    function formatRoDate(d) {
        const days = ["Dum", "Lun", "Mar", "Mie", "Joi", "Vin", "Sâm"];
        const months = ["Ian", "Feb", "Mar", "Apr", "Mai", "Iun", "Iul", "Aug", "Sep", "Oct", "Nov", "Dec"];
        return days[d.getDay()] + " " + String(d.getDate()).padStart(2, "0") + " " + months[d.getMonth()];
    }

    function refreshAll() {
        const now = new Date();
        clockText = Qt.formatDateTime(now, "HH:mm");
        dateText = formatRoDate(now);
        if (!hwProc.running) hwProc.running = true;
        if (!wmProc.running) wmProc.running = true;
    }

    Component.onCompleted: refreshAll()

    Timer {
        interval: Math.max(1000, telemetry.intervalMs)
        running: telemetry.active
        repeat: true
        triggeredOnStart: true
        onTriggered: telemetry.refreshAll()
    }

    Process {
        id: hwProc
        command: [
            "bash", "-c",
            "cpu_t=0; for h in /sys/class/hwmon/hwmon*; do n=$(cat \"$h/name\" 2>/dev/null); if [[ $n == coretemp || $n == k10temp || $n == zenpower ]]; then t=$(cat \"$h/temp1_input\" 2>/dev/null || echo 0); (( t > 1000 )) && cpu_t=$((t/1000)); break; fi; done; " +
            "fan=0; for h in /sys/class/hwmon/hwmon*; do [[ $(cat \"$h/name\" 2>/dev/null) == applesmc ]] && fan=$(cat \"$h/fan1_input\" 2>/dev/null || echo 0); done; " +
            "gpu_t=0; gpu_b=0; vu=0; vt=8192; for h in /sys/class/hwmon/hwmon*; do if [[ $(cat \"$h/name\" 2>/dev/null) == amdgpu ]]; then t=$(cat \"$h/temp1_input\" 2>/dev/null || echo 0); (( t > 1000 )) && gpu_t=$((t/1000)); d=\"$h/device\"; gpu_b=$(cat \"$d/gpu_busy_percent\" 2>/dev/null || echo 0); vu=$(( $(cat \"$d/mem_info_vram_used\" 2>/dev/null || echo 0) / 1048576 )); vt=$(( $(cat \"$d/mem_info_vram_total\" 2>/dev/null || echo 8589934592) / 1048576 )); break; fi; done; " +
            "ssd=$(df -BG --output=avail / 2>/dev/null | tail -n1 | tr -d ' '); " +
            "gm=0; [[ $(cat ~/.config/ryoku/performance.json 2>/dev/null) == *\"performance\"* || $(cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor 2>/dev/null) == performance ]] && gm=1; " +
            "printf '%s|%s|%s|%s|%s|%s|%s|%s' \"$cpu_t\" \"$fan\" \"$gpu_t\" \"$gpu_b\" \"$vu\" \"$vt\" \"$ssd\" \"$gm\""
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = String(this.text || "").trim().split("|");
                if (p.length >= 8) {
                    telemetry.cpuTempC = parseInt(p[0], 10) || 0;
                    telemetry.fanRpm = parseInt(p[1], 10) || 0;
                    telemetry.gpuTempC = parseInt(p[2], 10) || 0;
                    telemetry.gpuBusyPct = parseInt(p[3], 10) || 0;
                    telemetry.vramUsedMb = parseInt(p[4], 10) || 0;
                    telemetry.vramTotalMb = parseInt(p[5], 10) || 8192;
                    telemetry.ssdInfo = p[6] || "--";
                    telemetry.gameModeActive = p[7] === "1";
                }
            }
        }
    }

    Process {
        id: wmProc
        command: [
            "bash", "-c",
            "aw=$(hyprctl activeworkspace -j 2>/dev/null | jq -r '.id // 1' 2>/dev/null || echo 1); " +
            "occ=$(hyprctl workspaces -j 2>/dev/null | jq -r '[.[] | select(.windows>0) | .id] | join(\",\")' 2>/dev/null || echo 1); " +
            "tit=$(hyprctl activewindow -j 2>/dev/null | jq -r '.title // .class // \"Desktop Ryoku\"' 2>/dev/null | tr '\\n|' '  ' | cut -c1-48); " +
            "printf '%s|%s|%s' \"$aw\" \"$occ\" \"${tit:-Desktop Ryoku}\""
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = String(this.text || "").trim().split("|");
                if (p.length >= 3) {
                    telemetry.activeWorkspace = parseInt(p[0], 10) || 1;
                    const map = {};
                    const parts = (p[1] || "").split(",");
                    for (let i = 0; i < parts.length; ++i) {
                        const n = parseInt(parts[i], 10);
                        if (n > 0) map[n] = true;
                    }
                    telemetry.occupiedWorkspaces = map;
                    telemetry.activeWindowTitle = p[2] || "Desktop Ryoku";
                }
            }
        }
    }

    function switchWorkspace(ws) {
        Quickshell.execDetached(["hyprctl", "dispatch", "workspace", String(ws)]);
        telemetry.activeWorkspace = ws;
    }

    function runCmd(cmd) {
        Quickshell.execDetached(["bash", "-lc", cmd]);
    }
}
