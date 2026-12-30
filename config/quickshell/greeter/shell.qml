// Login screen for greetd. Same look as the lock screen.
// Not used from here: install.sh copies it to /etc/quickshell-greeter with the shell files it needs
// (the greeter runs as the "greeter" user and can't read your home).
// F2 or the arrows next to the session name choose what to start: Hyprland or another installed desktop (GNOME).
// Outside greetd (preview) the fake password is "ok".
//@ pragma UseQApplication
//@ pragma Env QT_QUICK_BACKEND=software
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Greetd
import "bezel/modules/lock"

ShellRoot {
    id: root

    // same interface as modules/lock/Lock.qml, plus the user list
    property var users: []
    property int userIndex: 0
    readonly property string user: users[userIndex] ?? ""
    property string buffer: ""
    property bool busy: false
    property bool unlocking: false
    property int fails: 0
    property string message: ""
    readonly property bool preview: !Greetd.available

    // what to start after the login: { name, exec, desktop }, Hyprland first
    property var sessions: [{ name: "hyprland", exec: "start-hyprland", desktop: "Hyprland" }]
    property int sessionIndex: 0
    function cycleSession(d) { if (!busy) sessionIndex = (sessionIndex + d + sessions.length) % sessions.length; }
    Process {
        running: true
        command: ["sh", "-c", `cd /usr/share/wayland-sessions 2>/dev/null || exit 0
            for f in *.desktop; do
                case $f in hyprland*) continue ;; esac
                awk -F= -v f="\${f%.desktop}" '/^\\[/ { s = $0 } s == "[Desktop Entry]" && /^(Exec|DesktopNames)=/ { k = $1; sub(/^[^=]*=/, ""); v[k] = $0 }
                    END { if (v["Exec"]) print f "\\t" v["Exec"] "\\t" v["DesktopNames"] }' "$f"
            done`]
        stdout: StdioCollector {
            onStreamFinished: {
                const found = text.split("\n").filter(l => l).map(l => l.split("\t"))
                    .map(f => ({ name: f[0], exec: f[1], desktop: (f[2] || f[0]).replace(/;$/, "").replace(/;/g, ":") }));
                root.sessions = [root.sessions[0], ...found];
            }
        }
    }

    function cycleUser(d) { if (!busy) { userIndex = (userIndex + d + users.length) % users.length; buffer = ""; message = ""; } }
    function clear() { if (!busy) buffer = ""; }
    function submit() {
        if (busy || buffer === "" || user === "") return;
        busy = true; message = "";
        if (preview) fakeAuth.restart();
        else Greetd.createSession(user);
    }
    function fail(msg) {
        busy = false; buffer = ""; fails++;
        message = msg || "Wrong password";
    }
    function launch() {
        unlocking = true;
        // tells start.sh that the login went well (otherwise it falls back to the text login)
        Quickshell.execDetached(["touch", "/tmp/quickshell-greeter/launched"]);
        launchDelay.restart();
    }

    // real users: uid 1000-59999 with a login shell
    FileView {
        path: "/etc/passwd"
        onLoaded: {
            root.users = text().split("\n").map(l => l.split(":"))
                .filter(f => +f[2] >= 1000 && +f[2] < 60000 && !/nologin|false$/.test(f[6] ?? ""))
                .map(f => f[0]);
        }
    }

    Connections {
        target: Greetd
        enabled: !root.preview
        function onAuthMessage(message, error, responseRequired, echoResponse) {
            if (responseRequired) Greetd.respond(root.buffer);
            else if (error) root.message = message;
        }
        function onAuthFailure(message) { root.fail(message === "" ? "" : message.replace(/\.$/, "")); }
        function onError(error) { root.fail(error); Greetd.cancelSession(); }
        function onReadyToLaunch() { root.launch(); }
    }

    Timer { id: fakeAuth; interval: 600; onTriggered: root.buffer === "ok" ? root.launch() : root.fail("") }
    // let the fade finish, then start Hyprland (and the greeter exits)
    Timer {
        id: launchDelay; interval: 320
        onTriggered: root.preview ? Qt.quit() : root.start()
    }

    function start() {
        const s = sessions[sessionIndex];
        const env = sessionIndex === 0 ? [] : [`XDG_CURRENT_DESKTOP=${s.desktop}`, `XDG_SESSION_DESKTOP=${s.name}`, `DESKTOP_SESSION=${s.name}`, "XDG_SESSION_TYPE=wayland"];
        // greetd joins the list with spaces and runs it as `sh -c "exec …"`: only the plain command works here
        // (["sh", "-c", "exec x"] would become `exec sh -c exec x`, which ends at once: back to the login)
        Greetd.launch([s.exec], env, true);
    }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            required property var modelData
            screen: modelData
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            WlrLayershell.namespace: "quickshell-greeter"
            color: "#151923"
            LockView {
                anchors.fill: parent
                ctx: root
                greeter: true
                // updated by wallpaper.sh (in preview: the session one)
                background: root.preview ? Quickshell.env("HOME") + "/.cache/wallpaper/lock.jpg" : "/var/lib/quickshell-greeter/background.jpg"
            }
        }
    }
}
