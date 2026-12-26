
package backend;

import hscript.Parser;
import hscript.Interp;
import haxe.ds.StringMap;
import haxe.io.Path;
import sys.io.File;
import sys.FileSystem;
import flixel.addons.display.FlxRuntimeShader;

class ModScript
{
    public var interp:Interp;
    public var path:String;
    public var loaded:Bool = false;

    private var importedTypes:StringMap<Dynamic>;
    private var shaderCache:StringMap<FlxRuntimeShader>;

    public function new()
    {
        interp = new Interp();
        importedTypes = new StringMap<Dynamic>();
        shaderCache = new StringMap<FlxRuntimeShader>();
    }

    public function load(file:String, api:Dynamic):Bool
    {
        path = file;
        loaded = false;

        try
        {
            interp = new Interp();
            importedTypes = new StringMap<Dynamic>();
            shaderCache = new StringMap<FlxRuntimeShader>();

            var source:String = File.getContent(file);

            interp.variables.set("Saxe", api);
            interp.variables.set("game", api);

            interp.variables.set(
                "PlayState",
                Type.resolveClass("PlayState")
            );

            interp.variables.set(
                "loadShader",
                function(name:String):Dynamic
                {
                    return loadShader(name);
                }
            );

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

    public function loadShader(name:String):FlxRuntimeShader
    {
        if (name == null || name == "")
            return null;

        var validName = ~/^[A-Za-z0-9_-]+$/;

        if (!validName.match(name))
        {
            ModManager.addError(
                "Invalid shader name: " + name
            );
            return null;
        }

        if (shaderCache.exists(name))
            return shaderCache.get(name);

        #if sys
        try
        {
            var currentDirectory = Path.directory(path);
            var shaderPath:String = null;

            while (currentDirectory != null && currentDirectory != "")
            {
                var candidate = Path.join([
                    currentDirectory,
                    "data",
                    "shaders",
                    name + ".frag"
                ]);

                if (FileSystem.exists(candidate))
                {
                    shaderPath = candidate;
                    break;
                }

                var parent = Path.directory(currentDirectory);

                if (parent == currentDirectory)
                    break;

                currentDirectory = parent;
            }

            if (shaderPath == null)
            {
                ModManager.addError(
                    "Shader not found: " + name
                );
                return null;
            }

            var fragmentSource = File.getContent(shaderPath);

            var shader = new FlxRuntimeShader(null, fragmentSource);

            shaderCache.set(name, shader);

            return shader;
        }
        catch (e:Dynamic)
        {
            ModManager.addError(
                "Error loading shader " + name +
                ": " + Std.string(e)
            );

            return null;
        }
        #else
        ModManager.addError(
            "External shaders are unavailable on this platform."
        );
        return null;
        #end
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

    public function call(name:String, args:Array<Dynamic> = null):Void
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

        if (shaderCache != null)
            shaderCache = new StringMap<FlxRuntimeShader>();

        interp = null;
        path = null;
    }
}
