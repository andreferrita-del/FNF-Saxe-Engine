
package backend;

#if sys
import sys.FileSystem;
#end

class ModScriptManager
{
    public static var scripts:Array<ModScript> = [];

    public static var currentSong:String = "";

    public static function loadSongScripts(
        song:String,
        api:Dynamic
    ):Void
    {
        unloadScripts();

        currentSong = song;

        #if sys

        for (mod in ModManager.getMods())
        {
            var directory = mod.path
                + "/data/scripts/" + song;

            if (!FileSystem.exists(directory))
                continue;

            if (!FileSystem.isDirectory(directory))
                continue;

            var files = FileSystem.readDirectory(directory);

            files.sort(Reflect.compare);

            for (file in files)
            {
                var fullPath = directory + "/" + file;

                if (FileSystem.isDirectory(fullPath))
                    continue;

                if (!StringTools.endsWith(
                    file.toLowerCase(), ".hx"
                ))
                    continue;

                var script = new ModScript();

                if (script.load(fullPath, api))
                    scripts.push(script);
            }
        }

        #end

        trace(
            "[Saxe] Loaded " + scripts.length
            + " scripts for " + song
        );

        call("onCreate");
    }

    public static function call(
        name:String,
        args:Array<Dynamic> = null
    ):Void
    {
        for (script in scripts.copy())
            script.call(name, args);
    }

    public static function update(elapsed:Float):Void
    {
        call("onUpdate", [elapsed]);
    }

    public static function unloadScripts():Void
    {
        call("onDestroy");

        scripts = [];
        currentSong = "";
    }
}
