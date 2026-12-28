
package backend;

import hscript.SScript;

#if sys
import sys.FileSystem;
import sys.io.File;
#end

using StringTools;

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
            if (!FileSystem.exists(file))
            {
                report("File not found: " + file);
                return false;
            }

            if (FileSystem.isDirectory(file))
            {
                report("Path is a directory: " + file);
                return false;
            }

            if (!file.toLowerCase().endsWith(".hx"))
            {
                report("Invalid HScript extension: " + file);
                return false;
            }

            path = file;
            api = gameAPI;

            interpreter = new SScript();

            // API aliases shared with the Lua system.
            interpreter.set("game", gameAPI);
            interpreter.set("Saxe", gameAPI);
            interpreter.set("PlayState", gameAPI);

            // Execute external HScript.
            var source = File.getContent(file);

            interpreter.doString(source);

            // Check parsing/runtime errors.
            if (interpreter.parsingException != null)
            {
                report(
                    "Script error: " +
                    Std.string(interpreter.parsingException)
                );

                destroy();
                return false;
            }

            loaded = true;

            trace("[SaxeHScript] Loaded: " + file);

            return true;
        }
        catch (e:Dynamic)
        {
            report(
                "Cannot load " + file + ": " +
                Std.string(e)
            );

            destroy();
            return false;
        }
        #else
        report("HScript requires filesystem support.");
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
        if (!loaded || interpreter == null)
            return null;

        try
        {
            var result = interpreter.call(
                name,
                args == null ? [] : args
            );

            if (result != null)
            {
                var exceptions = Reflect.field(
                    result,
                    "exceptions"
                );

                if (
                    exceptions != null &&
                    Std.isOfType(exceptions, Array)
                )
                {
                    var errors:Array<Dynamic> = cast exceptions;

                    if (errors.length > 0 && errors[0] != null)
                    {
                        report(
                            name + ": " +
                            Std.string(errors[0])
                        );
                    }
                }

                return Reflect.field(result, "returnValue");
            }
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

        if (interpreter != null)
        {
            try
            {
                interpreter.destroy();
            }
            catch (e:Dynamic)
            {
                report(
                    "Destroy error: " + Std.string(e)
                );
            }
        }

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

        ModManager.addError(
            "[HScript] " + message
        );
    }
}
