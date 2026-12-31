
package backend;

import haxe.Json;
import flixel.FlxG;

#if android
import lime.system.JNI;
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
    var enabled:Bool;
}

class ModManager
{
    public static var mods:Array<SaxeModInfo> = [];
    public static var allMods:Array<SaxeModInfo> = [];
    public static var errors:Array<String> = [];

    public static var modsDirectory:String = "";
    public static var initialized:Bool = false;

    #if android
    static var permissionRequestSent:Bool = false;
    #end

    #if android

    static inline var EXTENSION_CLASS:String =
        "org/haxe/extension/Extension";

    static inline var ACTIVITY_FIELD:String =
        "mainActivity";

    static function getActivity():Dynamic
    {
        var field = JNI.createStaticField(
            EXTENSION_CLASS,
            ACTIVITY_FIELD,
            "Landroid/app/Activity;"
        );

        return field.get();
    }

    static function getAndroidVersion():Int
    {
        var field = JNI.createStaticField(
            "android/os/Build$VERSION",
            "SDK_INT",
            "I"
        );

        return cast field.get();
    }

    public static function hasStoragePermission():Bool
    {
        try
        {
            if (getAndroidVersion() < 30)
                return true;

            var method = JNI.createStaticMethod(
                "android/os/Environment",
                "isExternalStorageManager",
                "()Z"
            );

            return JNI.callStatic(method, []) == true;
        }
        catch (e:Dynamic)
        {
            addError(
                "Storage permission check failed: "
                + Std.string(e)
            );

            return false;
        }
    }

    public static function requestStoragePermission():Void
    {
        if (permissionRequestSent)
            return;

        if (hasStoragePermission())
            return;

        permissionRequestSent = true;

        JNI.postUICallback(function()
        {
            try
            {
                var activity = getActivity();

                if (activity == null)
                {
                    addError("Android Activity is null.");
                    permissionRequestSent = false;
                    return;
                }

                var getPackageName = JNI.createMemberMethod(
                    "android/content/Context",
                    "getPackageName",
                    "()Ljava/lang/String;"
                );

                var packageName:String = cast JNI.callMember(
                    getPackageName,
                    activity,
                    []
                );

                var intentConstructor = JNI.createStaticMethod(
                    "android/content/Intent",
                    "<init>",
                    "(Ljava/lang/String;)V"
                );

                var intent = intentConstructor(
                    "android.settings.MANAGE_APP_ALL_FILES_ACCESS_PERMISSION"
                );

                var uriParse = JNI.createStaticMethod(
                    "android/net/Uri",
                    "parse",
                    "(Ljava/lang/String;)Landroid/net/Uri;"
                );

                var uri = JNI.callStatic(
                    uriParse,
                    ["package:" + packageName]
                );

                var setData = JNI.createMemberMethod(
                    "android/content/Intent",
                    "setData",
                    "(Landroid/net/Uri;)Landroid/content/Intent;"
                );

                JNI.callMember(
                    setData,
                    intent,
                    [uri]
                );

                var startActivity = JNI.createMemberMethod(
                    "android/app/Activity",
                    "startActivity",
                    "(Landroid/content/Intent;)V"
                );

                JNI.callMember(
                    startActivity,
                    activity,
                    [intent]
                );

                trace("Saxe: Opened storage settings.");
            }
            catch (e:Dynamic)
            {
                addError(
                    "Cannot open storage settings: "
                    + Std.string(e)
                );

                permissionRequestSent = false;
            }
        });
    }

    #end

    public static function initialize():Void
    {
        if (initialized)
            return;

        mods = [];
        allMods = [];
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
            addError(
                "Directory error: " + Std.string(e)
            );
        }

        #else

        addError("Filesystem is not available on this target.");

        #end

        initialized = true;

        trace("========== SAXE MOD MANAGER ==========");
        trace("Directory: " + modsDirectory);
        trace("Loaded mods: " + mods.length);
        trace("All mods: " + allMods.length);

        for (error in errors)
            trace("MOD ERROR: " + error);

        trace("======================================");
    }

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

    public static function loadMods():Void
    {
        mods = [];
        allMods = [];

        #if sys

        try
        {
            if (!FileSystem.exists(modsDirectory))
            {
                addError("Mods directory does not exist.");
                return;
            }

            var folders = FileSystem.readDirectory(
                modsDirectory
            );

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
                        addError(
                            folder + ": mod.json not found."
                        );
                        continue;
                    }

                    var config:Dynamic = Json.parse(
                        File.getContent(configPath)
                    );

                    if (config == null)
                    {
                        addError(
                            folder + ": invalid mod.json."
                        );
                        continue;
                    }

                    var enabled:Bool = true;
                    var enabledValue = Reflect.field(
                        config,
                        "enabled"
                    );

                    if (enabledValue != null)
                        enabled = enabledValue == true;

                    var mod:SaxeModInfo =
                    {
                        id: getString(config, "id", folder),
                        name: getString(config, "name", folder),
                        description: getString(config, "description", ""),
                        version: getString(config, "version", "1.0.0"),
                        author: getString(config, "author", "Unknown"),
                        path: modPath,
                        enabled: enabled
                    };

                    allMods.push(mod);

                    if (mod.enabled)
                        mods.push(mod);

                    trace("Found mod: " + mod.name);
                    trace("ID: " + mod.id);
                    trace("Enabled: " + mod.enabled);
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
            addError(
                "Cannot read mods directory: "
                + Std.string(e)
            );
        }

        #end
    }

    public static function getAllMods():Array<SaxeModInfo>
    {
        return allMods.copy();
    }

    public static function setModEnabled(
        modId:String,
        enabled:Bool
    ):Bool
    {
        #if sys

        for (mod in allMods)
        {
            if (mod.id != modId)
                continue;

            try
            {
                var configPath = mod.path + "/mod.json";

                if (!FileSystem.exists(configPath))
                    return false;

                var config:Dynamic = Json.parse(
                    File.getContent(configPath)
                );

                if (config == null)
                    return false;

                Reflect.setField(
                    config,
                    "enabled",
                    enabled
                );

                var output = Json.stringify(
                    config,
                    null,
                    "  "
                );

                File.saveContent(
                    configPath,
                    output + "\n"
                );

                mod.enabled = enabled;

                updateActiveMods();

                trace(
                    "Saxe: " + mod.id
                    + " enabled = " + enabled
                );

                return true;
            }
            catch (e:Dynamic)
            {
                addError(
                    "Cannot update mod "
                    + modId + ": " + Std.string(e)
                );

                return false;
            }
        }

        #end

        return false;
    }

    public static function disableBlueballed():Bool
    {
        if (!initialized)
            initialize();

        for (mod in allMods)
        {
            if (mod.id == "blueballed")
                return setModEnabled("blueballed", false);
        }

        return false;
    }

    static function updateActiveMods():Void
    {
        mods = [];

        for (mod in allMods)
        {
            if (mod.enabled)
                mods.push(mod);
        }
    }

    static function getString(
        data:Dynamic,
        field:String,
        fallback:String
    ):String
    {
        var value = Reflect.field(data, field);

        return value == null
            ? fallback
            : Std.string(value);
    }

    public static function addError(message:String):Void
    {
        errors.push(message);

        trace("SAXE MOD ERROR: " + message);

        #if lime
        try
        {
            var app = lime.app.Application.current;

            if (app != null && app.window != null)
            {
                app.window.alert(
                    message,
                    "Saxe Engine - Mod Error"
                );
            }

            FlxG.switchState(
                () -> new states.MainMenuState()
            );
        }
        catch (e:Dynamic)
        {
            trace(
                "Cannot show error alert: "
                + Std.string(e)
            );

            FlxG.switchState(
                () -> new states.MainMenuState()
            );
        }
        #end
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
        report += "\nAll mods: " + allMods.length;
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

    public static function reload():Void
    {
        initialized = false;

        #if android
        permissionRequestSent = false;
        #end

        initialize();
    }
}
