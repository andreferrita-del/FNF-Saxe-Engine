
package backend;

import haxe.Json;

#if sys
import sys.FileSystem;
import sys.io.File;
#end

typedef SaxeModInfo =
{
    var id:String;
    var name:String;
    var description:String;
    var version:String;
    var author:String;
    var path:String;
}

class ModManager
{
    public static var mods:Array<SaxeModInfo> = [];

    public static var modsDirectory:String = "";

    public static var initialized:Bool = false;

    public static function initialize():Void
    {
        if (initialized)
            return;

        initialized = true;

        #if android
        var external = Sys.getEnv("EXTERNAL_STORAGE");

        if (external == null || external == "")
            external = "/storage/emulated/0";

        modsDirectory = external + "/SaxeMods";
        #else
        modsDirectory = Sys.getCwd() + "SaxeMods";
        #end

        #if sys
        if (!FileSystem.exists(modsDirectory))
            FileSystem.createDirectory(modsDirectory);

        loadMods();
        #end

        trace("Saxe Mods: " + mods.length + " mods loaded.");
    }

    public static function loadMods():Void
    {
        mods = [];

        #if sys
        if (!FileSystem.exists(modsDirectory))
            return;

        var folders = FileSystem.readDirectory(modsDirectory);

        folders.sort(Reflect.compare);

        for (folder in folders)
        {
            var modPath = modsDirectory + "/" + folder;
            var configPath = modPath + "/mod.json";

            if (!FileSystem.isDirectory(modPath))
                continue;

            if (!FileSystem.exists(configPath))
                continue;

            try
            {
                var config:Dynamic = Json.parse(
                    File.getContent(configPath)
                );

                if (config == null)
                    continue;

                if (Reflect.field(config, "enabled") == false)
                    continue;

                var mod:SaxeModInfo = {
                    id: getString(config, "id", folder),
                    name: getString(config, "name", folder),
                    description: getString(config, "description", ""),
                    version: getString(config, "version", "1.0.0"),
                    author: getString(config, "author", "Unknown"),
                    path: modPath
                };

                mods.push(mod);

                trace("Saxe Mods: Loaded " + mod.name);
            }
            catch (e:Dynamic)
            {
                trace("Saxe Mods: Failed to load " + folder + ": " + e);
            }
        }
        #end
    }

    static function getString(
        data:Dynamic,
        field:String,
        fallback:String
    ):String
    {
        var value = Reflect.field(data, field);

        if (value == null)
            return fallback;

        return Std.string(value);
    }

    public static function getMods():Array<SaxeModInfo>
    {
        return mods.copy();
    }

    public static function reload():Void
    {
        initialized = false;
        initialize();
    }
}
