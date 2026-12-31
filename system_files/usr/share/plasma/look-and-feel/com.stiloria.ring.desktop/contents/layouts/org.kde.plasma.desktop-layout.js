// Stiloria Ring's desktop: Stiloria's floating panel along the bottom, the
// near-black Stiloria Void wallpaper, and the ring, on the first screen only.
var panel = new Panel;
panel.location = "bottom";
panel.height = 2 * Math.ceil(gridUnit * 2.6 / 2);
panel.floating = true;

var kickoff = panel.addWidget("org.kde.plasma.kickoff");
kickoff.currentConfigGroup = ["Shortcuts"];
kickoff.writeConfig("global", "Alt+F1");

var tasks = panel.addWidget("org.kde.plasma.icontasks");
tasks.currentConfigGroup = ["General"];
tasks.writeConfig("launchers", [
    "applications:org.kde.dolphin.desktop",
    "applications:com.stiloria.desktop",
    "applications:steam.desktop",
    "applications:com.discordapp.Discord.desktop",
    "applications:org.mozilla.firefox.desktop",
    "applications:io.github.kolunmi.Bazaar.desktop",
    "applications:org.kde.konsole.desktop",
]);

panel.addWidget("org.kde.plasma.marginsseparator");
panel.addWidget("org.kde.plasma.systemtray");
panel.addWidget("org.kde.plasma.digitalclock");

var desktopsArray = desktopsForActivity(currentActivity());
for (var i = 0; i < desktopsArray.length; i++) {
    var desktop = desktopsArray[i];
    desktop.wallpaperPlugin = "org.kde.image";
    desktop.currentConfigGroup = ["Wallpaper", "org.kde.image", "General"];
    desktop.writeConfig("Image", "/usr/share/wallpapers/Stiloria-Void/");
    if (i === 0 && knownWidgetTypes.indexOf("com.stiloria.ring") >= 0) {
        // Its place on a 1920 x 1080 screen, scaled to this one and kept on
        // the desktop's 16 px grid. stiloria-look places it the same way.
        var screen = screenGeometry(desktop.screen);
        var scale = Math.min(screen.width / 1920, screen.height / 1080);
        var grid = function (length) { return 16 * Math.round(length / 16); };
        desktop.addWidget("com.stiloria.ring", grid((screen.width - 1280 * scale) / 2), grid(screen.height * 0.18),
            grid(1280 * scale), grid(576 * scale));
    }
}
