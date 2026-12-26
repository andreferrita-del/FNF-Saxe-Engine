
package backend;

import hscript.Parser;
import hscript.Interp;
import haxe.ds.StringMap;
import haxe.io.Path;
import sys.io.File;
import sys.FileSystem;

import flixel.system.FlxAssets.FlxShader;
import flixel.FlxCamera;

class ModScript
{
    public var interp:Interp;
    public var path:String;
    public var loaded:Bool = false;

    private var importedTypes:StringMap<Dynamic>;
    private var shaderCache:StringMap<ModShader>;
    private var shaderDirectory:String;

    public function new()
    {
        interp = new Interp();

        importedTypes = new StringMap<Dynamic>();
        shaderCache = new StringMap<ModShader>();
        shaderDirectory = null;
    }

    public function load(file:String, api:Dynamic):Bool
    {
        path = file;
        loaded = false;

        try
        {
            // Clean up previous shaders.
            destroyShaders();

            interp = new Interp();

            importedTypes = new StringMap<Dynamic>();
            shaderCache = new StringMap<ModShader>();

            shaderDirectory = null;

            var source:String = File.getContent(file);

            interp.variables.set("Saxe", api);
            interp.variables.set("game", api);

            interp.variables.set(
                "PlayState",
                Type.resolveClass("PlayState")
            );

            // Register shader loading.
            interp.variables.set(
                "loadShader",
                function(name:String):Dynamic
                {
                    return loadShader(name);
                }
            );

            // Automatically load every .frag shader.
            loadAllShaders();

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
                "Error loading script " + file +
                ": " + Std.string(e)
            );

            loaded = false;
            return false;
        }
    }

    /**
     * Finds the mod's data/shaders directory.
     */
    private function findShaderDirectory():String
    {
        #if sys
        var directory = Path.directory(path);

        while (directory != null && directory != "")
        {
            var candidate = Path.join([
                directory,
                "data",
                "shaders"
            ]);

            if (
                FileSystem.exists(candidate) &&
                FileSystem.isDirectory(candidate)
            )
            {
                return candidate;
            }

            var parent = Path.directory(directory);

            if (parent == directory)
                break;

            directory = parent;
        }
        #end

        return null;
    }

    /**
     * Automatically loads all .frag files.
     */
    public function loadAllShaders():Void
    {
        #if sys
        try
        {
            shaderDirectory = findShaderDirectory();

            if (shaderDirectory == null)
                return;

            var files = FileSystem.readDirectory(shaderDirectory);

            var loadedCount = 0;

            for (file in files)
            {
                if (!StringTools.endsWith(file.toLowerCase(), ".frag"))
                    continue;

                var shaderName = file.substr(0, file.length - 5);

                var shader = loadShader(shaderName);

                if (shader != null)
                    loadedCount++;
            }

            trace(
                "[Saxe Mods] Loaded " +
                loadedCount +
                " shaders from " +
                shaderDirectory
            );
        }
        catch (e:Dynamic)
        {
            ModManager.addError(
                "Error automatically loading shaders: " +
                Std.string(e)
            );
        }
        #end
    }

    /**
     * Loads a shader by filename.
     * Returns the cached shader if already loaded.
     */
    public function loadShader(name:String):ModShader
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

        // Return cached shader.
        if (shaderCache.exists(name))
            return shaderCache.get(name);

        #if sys
        try
        {
            if (shaderDirectory == null)
                shaderDirectory = findShaderDirectory();

            if (shaderDirectory == null)
            {
                ModManager.addError(
                    "Shader directory not found for: " + name
                );
                return null;
            }

            var shaderPath = Path.join([
                shaderDirectory,
                name + ".frag"
            ]);

            if (
                !FileSystem.exists(shaderPath) ||
                FileSystem.isDirectory(shaderPath)
            )
            {
                ModManager.addError(
                    "Shader not found: " + name
                );
                return null;
            }

            var fragmentSource = File.getContent(shaderPath);

            var shader = new ModShader(fragmentSource);

            shaderCache.set(name, shader);

            trace("[Saxe Mods] Shader loaded: " + name);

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

    private function destroyShaders():Void
    {
        if (shaderCache == null)
            return;

        for (shader in shaderCache)
        {
            if (shader != null)
                shader.destroy();
        }

        shaderCache = new StringMap<ModShader>();
    }

    public function destroy():Void
    {
        loaded = false;

        destroyShaders();

        if (importedTypes != null)
            importedTypes = new StringMap<Dynamic>();

        interp = null;
        path = null;
        shaderDirectory = null;
    }
}

/**
 * Shader implementation.
 * Kept inside ModScript.hx.
 */
class ModShader
{
    public var shader:FlxShader;

    public function new(fragmentSource:String)
    {
        shader = new FlxShader();
        shader.glFragmentSource = fragmentSource;
    }

    public function applyToCamera(camera:FlxCamera):Void
    {
        if (camera == null || shader == null)
            return;

        camera.flashSprite.shader = shader;
    }

    public function removeFromCamera(camera:FlxCamera):Void
    {
        if (camera == null)
            return;

        camera.flashSprite.shader = null;
    }

    public function setFloat(name:String, value:Float):Void
    {
        if (shader == null || shader.data == null)
            return;

        var parameter = Reflect.field(shader.data, name);

        if (parameter != null)
            Reflect.setField(parameter, "value", [value]);
    }

    public function setFloatArray(
        name:String,
        values:Array<Float>
    ):Void
    {
        if (shader == null || shader.data == null)
            return;

        var parameter = Reflect.field(shader.data, name);

        if (parameter != null)
            Reflect.setField(parameter, "value", values);
    }

    public function destroy():Void
    {
        shader = null;
    }
}
