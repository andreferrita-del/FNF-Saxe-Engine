
package backend;

import haxe.Json;
import lime.app.Application;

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

        mods = [];

        #if sys
        try
        {
            var app = Application.current;

            var documentsPath = app.window.application.meta;

            #if android
            modsDirectory = lime.system.System.applicationStorageDirectory + "/SaxeMods";
            #else
            modsDirectory = Sys.getCwd() + "/SaxeMods";
            #end

            trace("========== SAXE MODS ==========");
            trace("Mods directory: " + modsDirectory);

            if (!FileSystem.exists(modsDirectory))
            {
                FileSystem.createDirectory(modsDirectory);
                trace("SaxeMods directory created.");
            }

            loadMods();

            trace("Mods loaded: " + mods.length);
            trace("===============================");
        }
        catch (e:Dynamic)
        {
            trace("ModManager error: " + e);
        }
        #end

        initialized = true;
    }

    public static function loadMods():Void
    {
        mods = [];

        #if sys
        try
        {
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
                {
                    trace("Mod ignored (mod.json missing): " + folder);
                    continue;
                }

                try
                {
                    var config:Dynamic = Json.parse(
                        File.getContent(configPath)
                    );

                    if (config == null)
                        continue;

                    if (Reflect.field(config, "enabled") == false)
                        continue;

                    var mod:SaxeModInfo =
                    {
                        id: getString(config, "id", folder),
                        name: getString(config, "name", folder),
                        description: getString(config, "description", ""),
                        version: getString(config, "version", "1.0.0"),
                        author: getString(config, "author", "Unknown"),
                        path: modPath
                    };

                    mods.push(mod);

                    trace("Loaded mod: " + mod.name);
                    trace("ID: " + mod.id);
                }
                catch (e:Dynamic)
                {
                    trace("Failed to load mod " + folder + ": " + e);
                }
            }
        }
        catch (e:Dynamic)
        {
            trace("Failed to read mods directory: " + e);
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
