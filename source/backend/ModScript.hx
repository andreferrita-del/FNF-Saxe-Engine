
package backend;

import hscript.Parser;
import hscript.Interp;
import haxe.ds.StringMap;
import sys.io.File;

class ModScript
{
    public var interp:Interp;
    public var path:String;
    public var loaded:Bool = false;

    private var importedTypes:StringMap<Dynamic>;

    public function new()
    {
        interp = new Interp();
        importedTypes = new StringMap<Dynamic>();
    }

    public function load(file:String, api:Dynamic):Bool
    {
        path = file;
        loaded = false;

        try
        {
            interp = new Interp();
            importedTypes = new StringMap<Dynamic>();

            // Register compiled classes and native Haxe types.
            ModClassRegistry.registerAll(interp);

            var source:String = File.getContent(file);

            // Expose the Saxe Engine API.
            interp.variables.set("Saxe", api);
            interp.variables.set("game", api);

            // Expose the PlayState class.
            interp.variables.set(
                "PlayState",
                Type.resolveClass("PlayState")
            );

            // Process Haxe-style imports.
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

            loaded = false;
            return false;
        }
    }

    private function processImports(source:String):String
    {
        var lines:Array<String> = source.split("\n");
        var output:Array<String> = [];

        var importRegex = ~/^import\s+([A-Za-z0-9_.*]+)(?:\s+as\s+([A-Za-z0-9_]+))?;?\s*$/;

        for (line in lines)
        {
            var trimmed = StringTools.trim(line);

            if (importRegex.match(trimmed))
            {
                var classPath = importRegex.matched(1);
                var alias = importRegex.matched(2);

                if (classPath == null || classPath == "")
                    continue;

                if (StringTools.endsWith(classPath, ".*"))
                {
                    ModManager.addError(
                        "Wildcard imports are not supported: " + classPath
                    );
                    continue;
                }

                if (alias == null || alias == "")
                {
                    var parts = classPath.split(".");
                    alias = parts[parts.length - 1];
                }

                var resolved = ModClassRegistry.resolve(classPath);

                if (resolved == null)
                {
                    throw "Unable to resolve compiled type: " + classPath;
                }

                importedTypes.set(alias, resolved);
                interp.variables.set(alias, resolved);
            }
            else
            {
                output.push(line);
            }
        }

        return output.join("\n");
    }

    public function call(
        name:String,
        args:Array<Dynamic> = null
    ):Void
    {
        if (!loaded || interp == null)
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

        if (importedTypes != null)
            importedTypes = new StringMap<Dynamic>();

        interp = null;
        path = null;
    }
}
