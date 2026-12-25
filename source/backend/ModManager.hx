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
    
public static function initialize():Void
{
    if (initialized)
        return;

    #if android
    var external = Sys.getEnv("EXTERNAL_STORAGE");

    if (external == null || external == "")
        external = "/storage/emulated/0";

    modsDirectory = external + "/SaxeMods";
    #else
    modsDirectory = Sys.getCwd() + "/SaxeMods";
    #end

    trace("========== MOD MANAGER DEBUG ==========");
    trace("Mods directory: " + modsDirectory);

    #if sys
    try
    {
        trace("Directory exists: " + FileSystem.exists(modsDirectory));

        if (!FileSystem.exists(modsDirectory))
        {
            trace("Creating SaxeMods directory...");
            FileSystem.createDirectory(modsDirectory);
        }

        trace("Directory exists after check: " + FileSystem.exists(modsDirectory));

        if (FileSystem.exists(modsDirectory))
        {
            var folders = FileSystem.readDirectory(modsDirectory);

            trace("Entries found: " + folders.length);

            for (folder in folders)
                trace("Found: " + folder);
        }

        loadMods();

        trace("Mods successfully loaded: " + mods.length);
    }
    catch (e:Dynamic)
    {
        trace("MOD MANAGER ERROR: " + e);
    }
    #else
    trace("SYS TARGET NOT ENABLED!");
    #end

    initialized = true;

    trace("=======================================");
}

    public static function loadMods():Void
    {
        mods = [];

        #if sys
        try
        {
            if (
                modsDirectory == ""
                || !FileSystem.exists(modsDirectory)
                || !FileSystem.isDirectory(modsDirectory)
            )
                return;

            var folders:Array<String> =
                FileSystem.readDirectory(modsDirectory);

            folders.sort(Reflect.compare);

            for (folder in folders)
            {
                try
                {
                    var modPath:String =
                        modsDirectory + "/" + folder;

                    var configPath:String =
                        modPath + "/mod.json";

                    if (!FileSystem.isDirectory(modPath))
                        continue;

                    if (!FileSystem.exists(configPath))
                        continue;

                    if (FileSystem.isDirectory(configPath))
                        continue;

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

                    trace("Saxe Mods: Loaded " + mod.name);
                }
                catch (e:Dynamic)
                {
                    trace(
                        "Saxe Mods: Failed to load "
                        + folder + ": " + e
                    );
                }
            }
        }
        catch (e:Dynamic)
        {
            trace("Saxe Mods: Cannot read mods directory: " + e);
        }
        #end
    }

    static function getString(
        data:Dynamic,
        field:String,
        fallback:String
    ):String
    {
        try
        {
            var value:Dynamic = Reflect.field(data, field);

            if (value == null)
                return fallback;

            return Std.string(value);
        }
        catch (e:Dynamic)
        {
            return fallback;
        }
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
