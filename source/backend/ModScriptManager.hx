
package backend;

#if sys
import sys.FileSystem;
#end

using StringTools;

class ModScriptManager
{
    public static var scripts:Array<ModScript> = [];
    public static var currentSong:String = "";
    public static var isLoaded:Bool = false;

    public static function loadSongScripts(
        song:String,
        api:Dynamic
    ):Void
    {
        unloadScripts();

        currentSong = song;

        #if sys

        if (!ModManager.initialized)
            ModManager.initialize();

        if (!ModManager.initialized)
        {
            trace("[SaxeLua] Mod manager is not initialized.");
            return;
        }

        for (mod in ModManager.getMods())
        {
            var directory = mod.path +
                "/data/scripts/" + song;

            if (!FileSystem.exists(directory))
                continue;

            if (!FileSystem.isDirectory(directory))
                continue;

            var files:Array<String> = [];

            collectScripts(directory, files);
            files.sort(Reflect.compare);

            for (file in files)
            {
                var script = new ModScript();

                if (script.load(file, api))
                {
                    scripts.push(script);

                    trace("[SaxeLua] Loaded script: " + file);
                }
                else
                {
                    script.destroy();
                }
            }
        }

        #end

        isLoaded = true;

        trace(
            "[SaxeLua] Loaded " + scripts.length +
            " scripts for " + song
        );

        call("onCreate");
    }

    #if sys

    static function collectScripts(
        directory:String,
        result:Array<String>
    ):Void
    {
        var entries:Array<String>;

        try
        {
            entries = FileSystem.readDirectory(directory);
        }
        catch (e:Dynamic)
        {
            ModManager.addError(
                "Cannot read script directory " +
                directory + ": " + Std.string(e)
            );

            return;
        }

        entries.sort(Reflect.compare);

        for (entry in entries)
        {
            var fullPath = directory + "/" + entry;

            try
            {
                if (FileSystem.isDirectory(fullPath))
                {
                    collectScripts(fullPath, result);
                    continue;
                }

                if (entry.toLowerCase().endsWith(".lua"))
                    result.push(fullPath);
            }
            catch (e:Dynamic)
            {
                ModManager.addError(
                    "Cannot inspect script " +
                    fullPath + ": " + Std.string(e)
                );
            }
        }
    }

    #end

    public static function call(
        name:String,
        args:Array<Dynamic> = null
    ):Void
    {
        if (!isLoaded && name != "onCreate")
            return;

        for (script in scripts.copy())
        {
            if (script != null)
                script.call(name, args);
        }
    }

    public static function update(elapsed:Float):Void
    {
        if (!isLoaded)
            return;

        call("onUpdate", [elapsed]);
    }

    public static function unloadScripts():Void
    {
        if (isLoaded)
            call("onDestroy");

        for (script in scripts)
        {
            if (script != null)
                script.destroy();
        }

        scripts = [];
        currentSong = "";
        isLoaded = false;
    }

    public static function getLoadedCount():Int
    {
        return scripts.length;
    }
}
