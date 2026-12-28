
package backend;

import hscript.Parser;
import hscript.Interp;
import hscript.Expr;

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

    public var parser:Parser;
    public var interpreter:Interp;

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

            parser = new Parser();
            interpreter = new Interp();

            // Saxe API
            // Haxe standard classes
interpreter.variables.set("Math", Math);
interpreter.variables.set("Std", Std);
interpreter.variables.set("Type", Type);
interpreter.variables.set("Reflect", Reflect);
interpreter.variables.set("StringTools", StringTools);

// Saxe API
interpreter.variables.set("Saxe", gameAPI);
interpreter.variables.set("game", gameAPI);
interpreter.variables.set("PlayState", gameAPI);
    interpreter.variables.set("getModImage", getModImage);

// Script path
interpreter.variables.set("scriptPath", file);

            // Read source
            var source:String = File.getContent(file);

            // Resolve imports before parsing
            source = resolveImports(source);

            // Parse HScript
            var expression:Expr = parser.parseString(source);

            // Execute script
            interpreter.execute(expression);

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
    // IMPORT RESOLVER
    // ============================================================

    function resolveImports(source:String):String
    {
        var lines = source.split("\n");
        var output:Array<String> = [];

        for (line in lines)
        {
            var trimmed = line.trim();

            if (StringTools.startsWith(trimmed, "import "))
            {
                resolveImport(trimmed);
                output.push("");
            }
            else
            {
                output.push(line);
            }
        }

        return output.join("\n");
    }
    
    public function getModImage(name:String):String
{
    #if sys
    if (path == null || path == "")
        return "";

    var modPath = path;

    var imagesPath = modPath.split("/data/scripts/")[0]
        + "/images/" + name;

    if (sys.FileSystem.exists(imagesPath))
        return imagesPath;
    #end

    return "";
}

    function resolveImport(line:String):Void
    {
        // Remove import keyword
        var declaration = line.substr(7).trim();

        // Remove trailing semicolon
        if (StringTools.endsWith(declaration, ";"))
            declaration = declaration.substr(0, declaration.length - 1).trim();

        // Alias support:
        // import flixel.FlxG as Flx;
        var alias:String = null;
        var aliasParts = declaration.split(" as ");

        if (aliasParts.length == 2)
        {
            declaration = aliasParts[0].trim();
            alias = aliasParts[1].trim();
        }

        if (declaration == "" || declaration.indexOf("*") != -1)
            throw "Unsupported import: " + line;

        // Resolve compiled class
        var classType = Type.resolveClass(declaration);

        if (classType != null)
        {
            var name = alias != null
                ? alias
                : declaration.split(".").pop();

            interpreter.variables.set(name, classType);
            return;
        }

        // Resolve compiled enum
        var enumType = Type.resolveEnum(declaration);

        if (enumType != null)
        {
            var name = alias != null
                ? alias
                : declaration.split(".").pop();

            interpreter.variables.set(name, enumType);
            return;
        }

        throw "Could not resolve import: " + declaration;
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
            var callback = interpreter.variables.get(name);

            if (callback == null || !Reflect.isFunction(callback))
                return null;

            return Reflect.callMethod(
                null,
                callback,
                args == null ? [] : args
            );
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

        interpreter = null;
        parser = null;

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
