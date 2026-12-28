
package backend;

import hscript.SScript;

#if sys
import sys.FileSystem;
import sys.io.File;
#end

class ModHScript
{
    public var path:String = "";
    public var loaded:Bool = false;
    public var api:Dynamic;

    public var interpreter:SScript;

    public function new()
    {
    }

    // ============================================================
    // LOAD
    // ============================================================

    public function load(file:String, gameAPI:Dynamic):Bool
    {
        destroy();

        #if sys
        try
        {
            if (!FileSystem.exists(file) || FileSystem.isDirectory(file))
                throw "HScript file not found: " + file;

            path = file;
            api = gameAPI;

            interpreter = new SScript();

            // Saxe API
            interpreter.set("Saxe", gameAPI);
            interpreter.set("game", gameAPI);
            interpreter.set("PlayState", gameAPI);

            // Script path
            interpreter.set("scriptPath", file);

            // Execute source
            var source = File.getContent(file);
            interpreter.doString(source);

            loaded = true;

            trace("[SaxeHScript] Loaded: " + file);
            return true;
        }
        catch (e:Dynamic)
        {
            report("Load error (" + file + "): " + Std.string(e));
            destroy();
            return false;
        }
        #else
        report("Filesystem is unavailable on this target.");
        return false;
        #end
    }

    // ============================================================
    // CALLBACK
    // ============================================================

    public function call(
        name:String,
        args:Array<Dynamic> = null
    ):Dynamic
    {
        if (!loaded || interpreter == null || name == null || name == "")
            return null;

        try
        {
            var result = interpreter.call(
                name,
                args == null ? [] : args
            );

            if (result == null)
                return null;

            if (result.exceptions != null && result.exceptions.length > 0)
            {
                for (error in result.exceptions)
                {
                    if (error != null)
                        report(
                            "Callback " + name + ": " +
                            Std.string(error)
                        );
                }
            }

            return result.returnValue;
        }
        catch (e:Dynamic)
        {
            report(
                "Callback " + name + ": " +
                Std.string(e)
            );
        }

        return null;
    }

    // ============================================================
    // DESTROY
    // ============================================================

    public function destroy():Void
    {
        loaded = false;

        // SScript 25.0.0 does not require calling a
        // destroy method to discard an interpreter.
        interpreter = null;
        api = null;
        path = "";
    }

    // ============================================================
    // ERROR
    // ============================================================

    function report(message:String):Void
    {
        trace("[SaxeHScript] ERROR: " + message);
        ModManager.addError("[HScript] " + message);
    }
}
