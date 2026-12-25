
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

    public static var errors:Array<String> = [];

    public static var modsDirectory:String = "";

    public static var initialized:Bool = false;

    public static function initialize():Void
    {
        if (initialized)
            return;

        mods = [];
        errors = [];

        #if sys
        #if android
        var external = Sys.getEnv("EXTERNAL_STORAGE");

        if (external == null || external == "")
            external = "/storage/emulated/0";

        modsDirectory = external + "/SaxeMods";
        #else
        modsDirectory = Sys.getCwd() + "/SaxeMods";
        #end

        trace("========== SAXE MOD MANAGER ==========");
        trace("Directory: " + modsDirectory);

        try
        {
            if (!FileSystem.exists(modsDirectory))
            {
                trace("Creating mods directory...");

                FileSystem.createDirectory(modsDirectory);
            }

            if (!FileSystem.isDirectory(modsDirectory))
            {
                errors.push("SaxeMods is not a directory.");
            }
            else
            {
                loadMods();
            }
        }
        catch (e:Dynamic)
        {
            addError("Directory error: " + Std.string(e));
        }

        trace("Loaded mods: " + mods.length);
        trace("Errors: " + errors.length);

        for (error in errors)
            trace("MOD ERROR: " + error);

        trace("=======================================");
        #else
        errors.push("This target does not support sys filesystem access.");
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
            {
                addError("Mods directory does not exist.");
                return;
            }

            var folders = FileSystem.readDirectory(modsDirectory);

            folders.sort(Reflect.compare);

            trace("Entries found: " + folders.length);

            for (folder in folders)
            {
                var modPath = modsDirectory + "/" + folder;
                var configPath = modPath + "/mod.json";

                try
                {
                    if (!FileSystem.isDirectory(modPath))
                        continue;

                    if (!FileSystem.exists(configPath))
                    {
                        addError(folder + ": mod.json not found.");
                        continue;
                    }

                    var content = File.getContent(configPath);

                    var config:Dynamic = Json.parse(content);

                    if (config == null)
                    {
                        addError(folder + ": invalid mod.json.");
                        continue;
                    }

                    if (Reflect.field(config, "enabled") == false)
                    {
                        trace("Disabled mod: " + folder);
                        continue;
                    }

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

                    trace("Loaded: " + mod.name);
                    trace("ID: " + mod.id);
                    trace("Path: " + mod.path);
                }
                catch (e:Dynamic)
                {
                    addError(
                        folder + ": " + Std.string(e)
                    );
                }
            }
        }
        catch (e:Dynamic)
        {
            addError("Cannot read mods directory: " + Std.string(e));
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

    public static function addError(message:String):Void
    {
        errors.push(message);
        trace("SAXE MOD ERROR: " + message);
    }

    public static function getMods():Array<SaxeModInfo>
    {
        return mods.copy();
    }

    public static function getErrors():Array<String>
    {
        return errors.copy();
    }

    public static function getReport():String
    {
        var report = "Mods loaded: " + mods.length;

        report += "\nDirectory: " + modsDirectory;

        if (errors.length > 0)
        {
            report += "\n\nLoading errors:";

            for (error in errors)
                report += "\n- " + error;
        }
        else
        {
            report += "\n\nNo loading errors.";
        }

        return report;
    }

    public static function reload():Void
    {
        initialized = false;
        initialize();
    }
}
