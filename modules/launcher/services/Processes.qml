pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia
import Caelestia.Config
import Caelestia.I18n

Singleton {
    id: root

    property list<var> processes: []
    property bool loading: false

    function formatRss(kb: int): string {
        if (!kb || kb <= 0)
            return "0 KB";
        if (kb < 1024)
            return `${kb} KB`;
        const mb = kb / 1024;
        if (mb < 1024)
            return `${mb.toFixed(1)} MB`;
        return `${(mb / 1024).toFixed(2)} GB`;
    }

    function reload(): void {
        if (psProc.running)
            return;
        loading = true;
        psProc.running = true;
    }

    function query(search: string): var {
        const prefix = `${GlobalConfig.launcher.actionPrefix}kill `;
        const term = search.startsWith(prefix) ? search.slice(prefix.length).trim().toLowerCase() : "";
        const list = term ? processes.filter(p => p.name.toLowerCase().includes(term) || String(p.pid).includes(term)) : processes;
        return list.slice(0, 40);
    }

    function killProcess(item: var, force: bool): void {
        if (!item || !item.pid)
            return;

        const args = force ? ["kill", "-9", String(item.pid)] : ["kill", String(item.pid)];
        const proc = killProcComponent.createObject(root, {
            targetPid: item.pid,
            targetName: item.name,
            killArgs: args
        });
        if (proc)
            proc.running = true;
    }

    Process {
        id: psProc

        command: ["ps", "-eo", "pid=,comm=,rss=,pcpu=", "--sort=-rss"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.loading = false;
                const lines = text.trim().split("\n");
                const parsed = [];
                for (let i = 0; i < lines.length; ++i) {
                    const line = lines[i].trim();
                    if (!line)
                        continue;
                    const parts = line.split(/\s+/);
                    if (parts.length < 4)
                        continue;
                    const pid = parseInt(parts[0], 10);
                    const cpu = parts[parts.length - 1];
                    const rssKb = parseInt(parts[parts.length - 2], 10) || 0;
                    const name = parts.slice(1, parts.length - 2).join(" ");
                    if (!pid || !name)
                        continue;
                    parsed.push({
                        pid: pid,
                        name: name,
                        rssKb: rssKb,
                        rssText: root.formatRss(rssKb),
                        cpu: cpu
                    });
                }
                root.processes = parsed;
            }
        }
    }

    Component {
        id: killProcComponent

        Process {
            id: kproc

            required property int targetPid
            required property string targetName
            required property list<string> killArgs

            command: killArgs
            onExited: exitCode => {
                if (exitCode === 0) {
                    Toaster.toast(
                        Tr.tr("Process terminated"),
                        Tr.tr("%1 (PID %2)").arg(kproc.targetName).arg(kproc.targetPid),
                        "cancel",
                        Toast.Success
                    );
                } else {
                    Toaster.toast(
                        Tr.tr("Failed to kill process"),
                        Tr.tr("Could not stop %1 (PID %2)").arg(kproc.targetName).arg(kproc.targetPid),
                        "error",
                        Toast.Error
                    );
                }
                root.reload();
                kproc.destroy();
            }
        }
    }
}
