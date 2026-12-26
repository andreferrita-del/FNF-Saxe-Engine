package backend;

import hscript.Parser;
import hscript.Interp;
import sys.io.File;

using StringTools;

class ModScript
{
    public var interp:Interp;
    public var path:String;
    public var loaded:Bool = false;

    public function new()
    {
        interp = new Interp();
    }

    public function load(file:String, api:Dynamic):Bool
    {
        path = file;
        loaded = false;

        try
        {
            var source:String = File.getContent(file);

            interp.variables.set("Saxe", api);

            source = processImports(source);

            var parser = new Parser();
            var program = parser.parseString(source);

            interp.execute(program);

            loaded = true;
            return true;
        }
        catch (e:Dynamic)
        {
            ModManager.addError(
                "Error loading script " + file + ": " + Std.string(e)
            );

            return false;
        }
    }

    private function processImports(source:String):String
    {
        var lines:Array<String> = source.split("\n");
        var output:Array<String> = [];

        var importRegex =
            ~/^import\s+([A-Za-z0-9_.]+)(?:\s+as\s+([A-Za-z0-9_]+))?;?$/;

        var wildcardRegex =
            ~/^import\s+([A-Za-z0-9_.]+)\.\*;?$/;

        for (line in lines)
        {
            var trimmed = StringTools.trim(line);

            // Wildcard import:
            // import flixel.*;
            if (wildcardRegex.match(trimmed))
            {
                var packageName = wildcardRegex.matched(1);

                var packageClasses =
                    ModClassRegistry.resolvePackage(packageName);

                for (classPath in packageClasses)
                {
                    var resolved = ModClassRegistry.resolve(classPath);

                    if (resolved == null)
                        continue;

                    var parts = classPath.split(".");
                    var alias = parts[parts.length - 1];

                    interp.variables.set(alias, resolved);
                }

                continue;
            }

            // Normal import:
            // import flixel.FlxG;
            // import flixel.FlxG as Game;
            if (importRegex.match(trimmed))
            {
                var classPath = importRegex.matched(1);
                var alias = importRegex.matched(2);

                if (alias == null || alias == "")
                {
                    var parts = classPath.split(".");
                    alias = parts[parts.length - 1];
                }

                var resolved = ModClassRegistry.resolve(classPath);

                if (resolved == null)
                {
                    throw "Unable to resolve import: " + classPath;
                }

                interp.variables.set(alias, resolved);

                continue;
            }

            output.push(line);
        }

        return output.join("\n");
    }

    public function call(
        name:String,
        args:Array<Dynamic> = null
    ):Void
    {
        if (!loaded)
            return;

        try
        {
            var callback = interp.variables.get(name);

            if (callback != null && Reflect.isFunction(callback))
            {
                Reflect.callMethod(
                    null,
                    callback,
                    args == null ? [] : args
                );
            }
        }
        catch (e:Dynamic)
        {
            ModManager.addError(
                "Error in callback " + name +
                " (" + path + "): " + Std.string(e)
            );
        }
    }

    public function destroy():Void
    {
        loaded = false;
        interp = null;
        path = null;
    }
}
