
package backend;

import haxe.Http;
import flixel.FlxG;
import lime.app.Application;
import substates.UpdatePromptSubState;

class UpdateChecker
{
    public static inline var CHANGELOG_URL:String =
        "https://raw.githubusercontent.com/andreferrita-del/FNF-Saxe-Engine/main/changelog.md";

    public static inline var RELEASES_URL:String =
        "https://github.com/andreferrita-del/FNF-Saxe-Engine/releases";

    public static var checking:Bool = false;
    public static var alreadyPrompted:Bool = false;

    public static var currentVersion(get, never):String;

    static function get_currentVersion():String
    {
        var version = Application.current.meta.get("version");

        if (version == null)
            return "";

        return Std.string(version);
    }

    static function parseVersion(version:String):Array<Int>
    {
        version = StringTools.trim(version);

        if (StringTools.startsWith(version, "v"))
            version = version.substr(1);

        var parts = version.split(".");
        var result:Array<Int> = [];

        for (part in parts)
        {
            var number = Std.parseInt(part);

            if (number == null)
                return [];

            result.push(number);
        }

        return result;
    }

    static function isNewerVersion(latest:String, current:String):Bool
    {
        var latestParts = parseVersion(latest);
        var currentParts = parseVersion(current);

        if (latestParts.length == 0 || currentParts.length == 0)
            return false;

        var length = Std.int(Math.max(
            latestParts.length,
            currentParts.length
        ));

        for (i in 0...length)
        {
            var latestNumber =
                i < latestParts.length ? latestParts[i] : 0;

            var currentNumber =
                i < currentParts.length ? currentParts[i] : 0;

            if (latestNumber > currentNumber)
                return true;

            if (latestNumber < currentNumber)
                return false;
        }

        return false;
    }

    public static function check():Void
    {
        if (checking || alreadyPrompted)
            return;

        checking = true;

        var http = new Http(CHANGELOG_URL);
        http.setHeader("User-Agent", "Saxe-Engine");

        http.onData = function(data:String)
        {
            checking = false;

            var lines = data.split("\n");

            if (lines.length == 0)
                return;

            var firstLine = StringTools.trim(lines[0]);

            if (!StringTools.startsWith(firstLine, "Version:"))
                return;

            var latestVersion = StringTools.trim(
                firstLine.substr("Version:".length)
            );

            var installedVersion = currentVersion;

            if (
                latestVersion != ""
                && installedVersion != ""
                && isNewerVersion(latestVersion, installedVersion)
            )
            {
                alreadyPrompted = true;

                FlxG.state.openSubState(
                    new UpdatePromptSubState(
                        latestVersion,
                        installedVersion,
                        RELEASES_URL,
                        data
                    )
                );
            }
        };

        http.onError = function(error:String)
        {
            checking = false;
            trace("Update checker error: " + error);
        };

        http.request();
    }
}
