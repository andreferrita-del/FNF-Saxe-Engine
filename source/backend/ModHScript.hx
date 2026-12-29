package backend;

import hscript.Parser;
import hscript.Interp;
import hscript.Expr;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.FlxCamera;
import flixel.graphics.frames.FlxAtlasFrames;
import flixel.addons.effects.FlxTrail;
import openfl.display.BitmapData;
import openfl.media.Sound;
import openfl.filters.ShaderFilter;

#if (FLX_DRAW_QUADS && !flash)
import flixel.addons.display.FlxRuntimeShader;
#end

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

    var modSounds:Array<Dynamic> = [];
    var modTrails:Array<FlxTrail> = [];

    #if (FLX_DRAW_QUADS && !flash)
    var modShaders:Array<FlxRuntimeShader> = [];
    var appliedShaders:Array<Dynamic> = [];
    #end

    public function new()
    {
    }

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

            interpreter.variables.set("Math", Math);
            interpreter.variables.set("Std", Std);
            interpreter.variables.set("Type", Type);
            interpreter.variables.set("Reflect", Reflect);
            interpreter.variables.set("StringTools", StringTools);

            interpreter.variables.set("Saxe", gameAPI);
            interpreter.variables.set("game", gameAPI);
            interpreter.variables.set("PlayState", gameAPI);

            interpreter.variables.set("scriptPath", file);

            interpreter.variables.set("getModImage", getModImage);
            interpreter.variables.set("getModSound", getModSound);

            interpreter.variables.set("playModSound", playModSound);
            interpreter.variables.set("stopModSound", stopModSounds);

            interpreter.variables.set("loadModSparrow", loadModSparrow);
            interpreter.variables.set("createModSprite", createModSprite);

            interpreter.variables.set("createTrail", createTrail);
            interpreter.variables.set("destroyTrail", destroyTrail);
            interpreter.variables.set("destroyAllTrails", destroyAllTrails);

            registerShaderAPI();

            var source:String = File.getContent(file);
            source = resolveImports(source);

            var expression:Expr = parser.parseString(source);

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
    // MOD ROOT
    // ============================================================

    function getModRoot():String
    {
        if (path == null || path == "")
            return "";

        var normalized = path.split("\\").join("/");
        var marker = "/data/scripts/";
        var index = normalized.lastIndexOf(marker);

        if (index >= 0)
            return normalized.substr(0, index);

        marker = "data/scripts/";
        index = normalized.indexOf(marker);

        if (index >= 0)
        {
            var root = normalized.substr(0, index);

            while (root.endsWith("/"))
                root = root.substr(0, root.length - 1);

            return root;
        }

        return "";
    }

    // ============================================================
    // PATH VALIDATION
    // ============================================================

    function isSafeRelativePath(name:String):Bool
    {
        if (name == null || name == "")
            return false;

        var normalized = name.split("\\").join("/");

        if (normalized.startsWith("/") || normalized.indexOf(":") >= 0)
            return false;

        var parts = normalized.split("/");

        for (part in parts)
        {
            if (part == ".." || part == "")
                return false;
        }

        return true;
    }

    // ============================================================
    // FILE SEARCH
    // ============================================================

    #if sys
    function findModFile(
        folder:String,
        name:String,
        extensions:Array<String>
    ):String
    {
        var root = getModRoot();

        if (
            root == "" ||
            !isSafeRelativePath(name) ||
            !isSafeRelativePath(folder)
        )
        {
            return "";
        }

        var relative = name.split("\\").join("/");
        var hasExtension = false;

        for (extension in extensions)
        {
            if (relative.toLowerCase().endsWith(extension.toLowerCase()))
            {
                hasExtension = true;
                break;
            }
        }

        var candidates:Array<String> = [];

        if (hasExtension)
        {
            candidates.push(root + "/" + folder + "/" + relative);
        }
        else
        {
            for (extension in extensions)
                candidates.push(root + "/" + folder + "/" + relative + extension);
        }

        for (candidate in candidates)
        {
            try
            {
                if (
                    FileSystem.exists(candidate) &&
                    !FileSystem.isDirectory(candidate)
                )
                {
                    return candidate;
                }
            }
            catch (e:Dynamic)
            {
                trace("[SaxeMods] Cannot inspect resource: " + candidate);
            }
        }

        return "";
    }
    #end

    // ============================================================
    // IMAGES
    // ============================================================

    public function getModImage(name:String):String
    {
        #if sys
        return findModFile("images", name, [".png", ".jpg", ".jpeg"]);
        #else
        return "";
        #end
    }

    // ============================================================
    // SOUNDS
    // ============================================================

    public function getModSound(name:String):String
    {
        #if sys
        return findModFile("sounds", name, [".ogg", ".mp3", ".wav"]);
        #else
        return "";
        #end
    }

    public function playModSound(
        name:String,
        volume:Float = 1,
        looped:Bool = false
    ):Dynamic
    {
        #if sys
        try
        {
            var soundPath = getModSound(name);

            if (soundPath == "")
            {
                trace("[SaxeMods] Sound not found: " + name);
                return null;
            }

            var sound = Sound.fromFile(soundPath);

            if (sound == null)
                return null;

            if (Math.isNaN(volume))
                volume = 1;

            volume = Math.max(0, Math.min(1, volume));

            var playingSound = FlxG.sound.play(
                sound,
                volume,
                looped
            );

            if (playingSound != null)
                modSounds.push(playingSound);

            return playingSound;
        }
        catch (e:Dynamic)
        {
            report("Sound error (" + name + "): " + Std.string(e));
        }
        #end

        return null;
    }

    public function stopModSounds():Void
    {
        for (sound in modSounds)
        {
            if (sound == null)
                continue;

            try
            {
                sound.stop();
            }
            catch (e:Dynamic)
            {
                trace("[SaxeMods] Could not stop mod sound: " + Std.string(e));
            }
        }

        modSounds = [];
    }

    // ============================================================
    // SPARROW
    // ============================================================

    public function loadModSparrow(
        sprite:FlxSprite,
        name:String
    ):Bool
    {
        #if sys
        try
        {
            if (sprite == null)
                return false;

            var imagePath = findModFile("images", name, [".png"]);

            if (imagePath == "")
                return false;

            var xmlName = name;

            if (xmlName.toLowerCase().endsWith(".png"))
                xmlName = xmlName.substr(0, xmlName.length - 4);

            var xmlPath = findModFile("images", xmlName, [".xml"]);

            if (xmlPath == "")
                return false;

            var bitmap = BitmapData.fromFile(imagePath);

            if (bitmap == null)
                return false;

            var xmlContent = File.getContent(xmlPath);

            if (xmlContent == null || xmlContent == "")
                return false;

            var frames = FlxAtlasFrames.fromSparrow(
                bitmap,
                xmlContent
            );

            if (frames == null)
                return false;

            sprite.frames = frames;

            trace("[SaxeMods] Loaded Sparrow: " + name);
            return true;
        }
        catch (e:Dynamic)
        {
            report("Spritesheet error (" + name + "): " + Std.string(e));
        }
        #end

        return false;
    }

    public function createModSprite(
        x:Float,
        y:Float,
        name:String
    ):FlxSprite
    {
        var sprite = new FlxSprite(x, y);

        if (!loadModSparrow(sprite, name))
        {
            sprite.destroy();
            return null;
        }

        return sprite;
    }

    // ============================================================
    // TRAILS
    // ============================================================

    public function createTrail(
        target:FlxSprite,
        length:Int = 4,
        delay:Int = 24,
        alpha:Float = 0.3,
        diff:Float = 0.069
    ):FlxTrail
    {
        if (target == null)
            return null;

        var trail = new FlxTrail(
            target,
            null,
            length,
            delay,
            alpha,
            diff
        );

        if (api != null)
            api.add(trail);

        modTrails.push(trail);

        return trail;
    }

    public function destroyTrail(trail:FlxTrail):Void
    {
        if (trail == null)
            return;

        if (api != null)
            api.remove(trail);

        trail.destroy();
        modTrails.remove(trail);
    }

    public function destroyAllTrails():Void
    {
        for (trail in modTrails.copy())
        {
            if (trail == null)
                continue;

            if (api != null)
                api.remove(trail);

            trail.destroy();
        }

        modTrails = [];
    }

    // ============================================================
    // SHADERS
    // ============================================================

    function registerShaderAPI():Void
    {
        #if (FLX_DRAW_QUADS && !flash)

        interpreter.variables.set("loadModShader", loadModShader);
        interpreter.variables.set("applyModShader", applyModShader);
        interpreter.variables.set("removeModShader", removeModShader);
        interpreter.variables.set("removeAllModShaders", removeAllModShaders);

        interpreter.variables.set("setShaderFloat", setShaderFloat);
        interpreter.variables.set("getShaderFloat", getShaderFloat);

        interpreter.variables.set("setShaderFloatArray", setShaderFloatArray);
        interpreter.variables.set("getShaderFloatArray", getShaderFloatArray);

        interpreter.variables.set("setShaderInt", setShaderInt);
        interpreter.variables.set("getShaderInt", getShaderInt);

        interpreter.variables.set("setShaderIntArray", setShaderIntArray);
        interpreter.variables.set("getShaderIntArray", getShaderIntArray);

        interpreter.variables.set("setShaderBool", setShaderBool);
        interpreter.variables.set("getShaderBool", getShaderBool);

        interpreter.variables.set("setShaderBoolArray", setShaderBoolArray);
        interpreter.variables.set("getShaderBoolArray", getShaderBoolArray);

        interpreter.variables.set("setShaderSampler2D", setShaderSampler2D);
        interpreter.variables.set("getShaderSampler2D", getShaderSampler2D);

        #end
    }

    #if (FLX_DRAW_QUADS && !flash)

    public function loadModShader(
    public function loadModShader(
    name:String,
    ?vertexName:String
):FlxRuntimeShader
{
    #if sys
    try
    {
        var fragmentPath = findModFile(
            "data/shaders",
            name,
            [".frag"]
        );

        trace("[SaxeShaders] Searching: " + name);
        trace("[SaxeShaders] Path: " + fragmentPath);

        if (fragmentPath == "")
        {
            trace("[SaxeShaders] ERROR: Fragment not found!");
            return null;
        }

        var fragmentSource = File.getContent(fragmentPath);

        if (fragmentSource == null || fragmentSource == "")
        {
            trace("[SaxeShaders] ERROR: Empty fragment source!");
            return null;
        }

        var vertexSource:String = null;

        if (vertexName != null && vertexName != "")
        {
            var vertexPath = findModFile(
                "data/shaders",
                vertexName,
                [".vert"]
            );

            if (vertexPath == "")
            {
                trace("[SaxeShaders] ERROR: Vertex not found!");
                return null;
            }

            vertexSource = File.getContent(vertexPath);
        }

        var shader = new FlxRuntimeShader(
            fragmentSource,
            vertexSource
        );

        if (shader == null)
        {
            trace("[SaxeShaders] ERROR: Shader creation failed!");
            return null;
        }

        modShaders.push(shader);

        trace("[SaxeShaders] Shader created successfully: " + name);

        return shader;
    }
    catch (e:Dynamic)
    {
        trace("[SaxeShaders] LOAD ERROR: " + Std.string(e));
    }
    #else
    trace("[SaxeShaders] Filesystem unavailable.");
    #end

    return null;
}

    public function applyModShader(
    target:Dynamic,
    shader:FlxRuntimeShader
):Bool
{
    if (target == null)
    {
        trace("[SaxeShaders] ERROR: Target is null!");
        return false;
    }

    if (shader == null)
    {
        trace("[SaxeShaders] ERROR: Shader is null!");
        return false;
    }

    try
    {
        if (Std.isOfType(target, FlxSprite))
        {
            var sprite:FlxSprite = cast target;

            removeModShader(target);

            appliedShaders.push({
                target: target,
                previous: sprite.shader,
                shader: shader,
                camera: false
            });

            sprite.shader = shader;

            trace("[SaxeShaders] Applied to sprite!");
            return true;
        }

        if (Std.isOfType(target, FlxCamera))
        {
            var camera:FlxCamera = cast target;

            removeModShader(target);

            var previousFilters = camera.filters == null
                ? []
                : camera.filters.copy();

            var filters = previousFilters.copy();
            filters.push(new ShaderFilter(shader));

            appliedShaders.push({
                target: target,
                previous: previousFilters,
                shader: shader,
                camera: true
            });

            camera.filters = filters;

            trace("[SaxeShaders] Applied to camera!");
            trace("[SaxeShaders] Filter count: " + camera.filters.length);

            return true;
        }

        trace("[SaxeShaders] ERROR: Unsupported target!");
    }
    catch (e:Dynamic)
    {
        trace("[SaxeShaders] APPLY ERROR: " + Std.string(e));
    }

    return false;
}

    public function removeModShader(target:Dynamic):Void
    {
        if (target == null)
            return;

        for (entry in appliedShaders.copy())
        {
            if (entry == null || entry.target != target)
                continue;

            try
            {
                if (entry.camera)
                {
                    var camera:FlxCamera = cast target;
                    camera.filters = entry.previous;
                }
                else
                {
                    var sprite:FlxSprite = cast target;
                    sprite.shader = entry.previous;
                }
            }
            catch (e:Dynamic)
            {
                trace("[SaxeShaders] Could not restore shader: " + Std.string(e));
            }

            appliedShaders.remove(entry);
        }
    }

    public function removeAllModShaders():Void
    {
        for (entry in appliedShaders.copy())
        {
            if (entry != null)
                removeModShader(entry.target);
        }

        appliedShaders = [];
        modShaders = [];
    }

    public function setShaderFloat(
        shader:FlxRuntimeShader,
        name:String,
        value:Float
    ):Void
    {
        if (shader != null)
            shader.setFloat(name, value);
    }

    public function getShaderFloat(
        shader:FlxRuntimeShader,
        name:String
    ):Null<Float>
    {
        if (shader == null)
            return null;

        return shader.getFloat(name);
    }

    public function setShaderFloatArray(
        shader:FlxRuntimeShader,
        name:String,
        value:Array<Float>
    ):Void
    {
        if (shader != null)
            shader.setFloatArray(name, value);
    }

    public function getShaderFloatArray(
        shader:FlxRuntimeShader,
        name:String
    ):Array<Float>
    {
        if (shader == null)
            return null;

        return shader.getFloatArray(name);
    }

    public function setShaderInt(
        shader:FlxRuntimeShader,
        name:String,
        value:Int
    ):Void
    {
        if (shader != null)
            shader.setInt(name, value);
    }

    public function getShaderInt(
        shader:FlxRuntimeShader,
        name:String
    ):Null<Int>
    {
        if (shader == null)
            return null;

        return shader.getInt(name);
    }

    public function setShaderIntArray(
        shader:FlxRuntimeShader,
        name:String,
        value:Array<Int>
    ):Void
    {
        if (shader != null)
            shader.setIntArray(name, value);
    }

    public function getShaderIntArray(
        shader:FlxRuntimeShader,
        name:String
    ):Array<Int>
    {
        if (shader == null)
            return null;

        return shader.getIntArray(name);
    }

    public function setShaderBool(
        shader:FlxRuntimeShader,
        name:String,
        value:Bool
    ):Void
    {
        if (shader != null)
            shader.setBool(name, value);
    }

    public function getShaderBool(
        shader:FlxRuntimeShader,
        name:String
    ):Null<Bool>
    {
        if (shader == null)
            return null;

        return shader.getBool(name);
    }

    public function setShaderBoolArray(
        shader:FlxRuntimeShader,
        name:String,
        value:Array<Bool>
    ):Void
    {
        if (shader != null)
            shader.setBoolArray(name, value);
    }

    public function getShaderBoolArray(
        shader:FlxRuntimeShader,
        name:String
    ):Array<Bool>
    {
        if (shader == null)
            return null;

        return shader.getBoolArray(name);
    }

    public function setShaderSampler2D(
        shader:FlxRuntimeShader,
        name:String,
        value:BitmapData
    ):Void
    {
        if (shader != null)
            shader.setSampler2D(name, value);
    }

    public function getShaderSampler2D(
        shader:FlxRuntimeShader,
        name:String
    ):BitmapData
    {
        if (shader == null)
            return null;

        return shader.getSampler2D(name);
    }

    #end

    // ============================================================
    // IMPORTS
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

    function resolveImport(line:String):Void
    {
        var declaration = line.substr(7).trim();

        if (StringTools.endsWith(declaration, ";"))
            declaration = declaration.substr(0, declaration.length - 1).trim();

        var alias:String = null;
        var aliasParts = declaration.split(" as ");

        if (aliasParts.length == 2)
        {
            declaration = aliasParts[0].trim();
            alias = aliasParts[1].trim();
        }

        if (declaration == "" || declaration.indexOf("*") != -1)
            throw "Unsupported import: " + line;

        var classType = Type.resolveClass(declaration);

        if (classType != null)
        {
            var name = alias != null
                ? alias
                : declaration.split(".").pop();

            interpreter.variables.set(name, classType);
            return;
        }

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
    // CALLBACKS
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
            report("Callback " + name + ": " + Std.string(e));
        }

        return null;
    }

    // ============================================================
    // DESTROY
    // ============================================================

    public function destroy():Void
    {
        stopModSounds();
        destroyAllTrails();

        #if (FLX_DRAW_QUADS && !flash)
        removeAllModShaders();
        #end

        loaded = false;

        interpreter = null;
        parser = null;

        api = null;
        path = "";
    }

    // ============================================================
    // ERROR REPORT
    // ============================================================

    function report(message:String):Void
    {
        trace("[SaxeHScript] ERROR: " + message);

        // Keep the error local to this script.
        // ModManager.addError may trigger a state transition.
    }
}
