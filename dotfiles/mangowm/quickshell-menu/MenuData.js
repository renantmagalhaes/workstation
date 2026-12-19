.pragma library

// Menu tree for the MangoWM right-click context menu (quickshell-menu).
// Each leaf's `command` is executed as `bash -c "<command>"`.

var streamingMenu = [
    { label: "Strem.IO", icon: "stremio", command: "flatpak run com.stremio.Stremio" },
    { label: "Plex", icon: "plex", command: "flatpak run tv.plex.PlexDesktop" }
];

var wmMenu = [
    {
        label: "Restart QuickShell Bar",
        icon: "xfce4-systray",
        command: `pkill -f "quickshell.*quickshell-bar"; quickshell -n -p "$HOME/.dotfiles/mangowm/quickshell-bar" &`
    },
    {
        label: "Reload MangoWM",
        icon: "preferences-desktop",
        command: `mmsg dispatch reload_config && notify-send -i preferences-desktop "MangoWM" "Successfully reloaded MangoWM"`
    }
];

var extraMenu = [
    {
        label: "Mouse Battery Level",
        icon: "input-mouse",
        command: `"$HOME/.dotfiles/mangowm/scripts/mouse-battery.sh"`
    },
    {
        label: "INZONE Buds Battery Level",
        icon: "audio-headphones",
        command: `"$HOME/.dotfiles/mangowm/scripts/inzone-battery-notify.sh"`
    }
];

var menu = [
    {
        label: "Applications",
        icon: "applications-all",
        command: `"$HOME/.dotfiles/mangowm/scripts/toggle_launcher.sh"`
    },
    { label: "Terminal", icon: "Terminal", command: "kitty" },
    { label: "File Explorer", icon: "folder", command: "nautilus" },
    { label: "Browser", icon: "vivaldi", command: "/usr/bin/vivaldi" },
    { label: "Browser (Incognito)", icon: "abrowser", command: "/usr/bin/vivaldi --incognito" },
    { label: "Streaming", icon: "camera-video", submenu: streamingMenu },
    { label: "WM Options", icon: "xfce4-systray", submenu: wmMenu },
    { label: "Extra Options", icon: "list-add", submenu: extraMenu },
    {
        label: "Find Window Class",
        icon: "window_list",
        command: `class=$(mmsg get focusing-client | jq -r '.appid // empty'); if [ -n "$class" ]; then echo -n "$class" | wl-copy; notify-send -i window_list "Find Window Class" "Window class $class copied to clipboard"; else notify-send -i window_list "Find Window Class" "No focused window found"; fi`
    },
    {
        label: "Find Window Class (Click)",
        icon: "window_list",
        command: `"$HOME/.dotfiles/mangowm/scripts/get-window-class-by-click.py"`
    },
    { label: "Change Wallpaper", icon: "nitrogen", command: "waypaper" },
    { label: "Appearance", icon: "mtpaint", command: "lxappearance" },
    {
        label: "Randomize Wallpaper",
        icon: "phototonic",
        command: `awww img "$(find "$HOME/Pictures/wallpapers" -type f \\( -name "*.jpg" -o -name "*.png" -o -name "*.jpeg" \\) | shuf -n 1)"`
    },
    {
        label: "Kill Process",
        icon: "process-stop",
        command: `"$HOME/.dotfiles/mangowm/scripts/kill-process.sh"`
    },
    { label: "Lock", icon: "system-lock-screen", command: `"$HOME/.dotfiles/mangowm/scripts/lock.sh"` },
    { label: "Logout", icon: "system-log-out", command: `loginctl kill-session "$XDG_SESSION_ID"` },
    { label: "Shutdown", icon: "system-shutdown", command: "systemctl poweroff" }
];
