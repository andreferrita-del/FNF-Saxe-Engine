
package backend;

import haxe.Json;

#if android
import android.content.Context as AndroidContext;
import android.content.Intent as AndroidIntent;
import android.net.Uri as AndroidUri;
import android.os.Environment as AndroidEnvironment;
import android.provider.Settings as AndroidSettings;
import android.os.Build.VERSION as AndroidVersion;
import android.os.Build.VERSION_CODES as AndroidVersionCode;
#end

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

    #if android
    static var permissionRequestSent:Bool = false;
    #end

    // =====================================================
    // STORAGE PERMISSION
    // =====================================================

    #if android

    public static function hasStoragePermission():Bool
    {
        if (AndroidVersion.SDK_INT < 30)
            return true;

        return AndroidEnvironment.isExternalStorageManager();
    }

    public static function requestStoragePermission():Void
    {
        if (permissionRequestSent)
            return;

        if (hasStoragePermission())
            return;

        permissionRequestSent = true;

        try
        {
            var intent = new AndroidIntent(
                AndroidSettings.ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION
            );

            intent.setData(
                AndroidUri.parse("package:" + AndroidContext.getPackageName())
            );

            AndroidContext.getContext().startActivity(intent);
        }
        catch (e:Dynamic)
        {
            addError(
                "Cannot open storage settings: " + Std.string(e)
            );

            permissionRequestSent = false;
        }
    }

    #end

    // =====================================================
    // INITIALIZE
    // =====================================================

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

        if (!hasStoragePermission())
        {
            trace("Saxe: Storage permission required.");

            requestStoragePermission();

            return;
        }

        permissionRequestSent = false;

        #else

        modsDirectory = Sys.getCwd() + "/SaxeMods";

        #end

        trace("========== SAXE MOD MANAGER ==========");
        trace("Directory: " + modsDirectory);

        try
        {
            if (!FileSystem.exists(modsDirectory))
                FileSystem.createDirectory(modsDirectory);

            if (!FileSystem.isDirectory(modsDirectory))
            {
                addError("SaxeMods is not a directory.");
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

        for (error in errors)
            trace("MOD ERROR: " + error);

        trace("=======================================");

        #else

        addError("This target does not support sys filesystem access.");

        #end

        initialized = true;
    }

    // =====================================================
    // CHECK PERMISSION
    // Call this in update()
    // =====================================================

    public static function checkPermission():Void
    {
        #if android

        if (initialized)
            return;

        if (hasStoragePermission())
        {
            trace("Saxe: Storage permission granted!");

            permissionRequestSent = false;

            initialize();
        }

        #end
    }

    // =====================================================
    // LOAD MODS
    // =====================================================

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

                    var config:Dynamic =
                        Json.parse(File.getContent(configPath));

                    if (config == null)
                    {
                        addError(folder + ": invalid mod.json.");
                        continue;
                    }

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
                    addError(folder + ": " + Std.string(e));
                }
            }
        }
        catch (e:Dynamic)
        {
            addError("Cannot read mods directory: " + Std.string(e));
        }

        #end
    }

    // =====================================================
    // HELPERS
    // =====================================================

    static function getString(
        data:Dynamic,
        field:String,
        fallback:String
    ):String
    {
        var value = Reflect.field(data, field);

        return value == null ? fallback : Std.string(value);
    }

    public static function addError(message:String):Void
    {
        errors.push(message);
        trace("SAXE MOD ERROR: " + message);
    }

    // =====================================================
    // GETTERS
    // =====================================================

    public static function getMods():Array<SaxeModInfo>
    {
        return mods.copy();
    }

    public static function getErrors():Array<String>
    {
        return errors.copy();
    }

    // =====================================================
    // REPORT
    // =====================================================

    public static function getReport():String
    {
        var report = "Mods loaded: " + mods.length;
        report += "\nDirectory: " + modsDirectory;

        #if android
        report += "\nStorage permission: "
            + (hasStoragePermission() ? "Granted" : "Not granted");
        #end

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

    // =====================================================
    // RELOAD
    // =====================================================

    public static function reload():Void
    {
        initialized = false;

        #if android
        permissionRequestSent = false;
        #end

        initialize();
    }
}
