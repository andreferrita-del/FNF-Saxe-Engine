
package backend;

import hscript.Parser;
import hscript.Interp;
import hscript.Expr;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.graphics.frames.FlxAtlasFrames;
import openfl.display.BitmapData;
import openfl.media.Sound;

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

    // Sons iniciados por este script.
    var modSounds:Array<Dynamic> = [];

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

            // Script path
            interpreter.variables.set("scriptPath", file);

            // Mod resource API
            interpreter.variables.set(
                "getModImage",
                function(name:String):String
                {
                    return getModImage(name);
                }
            );

            interpreter.variables.set(
                "getModSound",
                function(name:String):String
                {
                    return getModSound(name);
                }
            );

            interpreter.variables.set(
                "playModSound",
                function(name:String, ?volume:Float, ?looped:Bool):Dynamic
                {
                    return playModSound(
                        name,
                        volume == null ? 1 : volume,
                        looped == null ? false : looped
                    );
                }
            );

            interpreter.variables.set(
                "stopModSound",
                function():Void
                {
                    stopModSounds();
                }
            );

            interpreter.variables.set(
                "loadModSparrow",
                function(sprite:FlxSprite, name:String):Bool
                {
                    return loadModSparrow(sprite, name);
                }
            );

            interpreter.variables.set(
                "createModSprite",
                function(x:Float, y:Float, name:String):FlxSprite
                {
                    return createModSprite(x, y, name);
                }
            );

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

        // Support relative paths beginning with data/scripts/.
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
    // SAFE MOD PATH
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
    // RESOURCE PATH
    // ============================================================

    #if sys
    function findModFile(folder:String, name:String, extensions:Array<String>):String
    {
        var root = getModRoot();

        if (root == "" || !isSafeRelativePath(name))
            return "";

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
            {
                trace("[SaxeMods] Could not load sound: " + soundPath);
                return null;
            }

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
    // SPARROW SPRITESHEETS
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

            var imagePath = findModFile(
                "images",
                name,
                [".png"]
            );

            if (imagePath == "")
            {
                trace("[SaxeMods] Spritesheet PNG not found: " + name);
                return false;
            }

            var xmlName = name;

            if (xmlName.toLowerCase().endsWith(".png"))
                xmlName = xmlName.substr(0, xmlName.length - 4);

            var xmlPath = findModFile(
                "images",
                xmlName,
                [".xml"]
            );

            if (xmlPath == "")
            {
                trace("[SaxeMods] Spritesheet XML not found: " + xmlName);
                return false;
            }

            var bitmap = BitmapData.fromFile(imagePath);

            if (bitmap == null)
            {
                trace("[SaxeMods] Could not load spritesheet image: " + imagePath);
                return false;
            }

            var xmlContent = File.getContent(xmlPath);

            if (xmlContent == null || xmlContent == "")
            {
                trace("[SaxeMods] Spritesheet XML is empty: " + xmlPath);
                return false;
            }

            var frames = FlxAtlasFrames.fromSparrow(
                bitmap,
                xmlContent
            );

            if (frames == null)
            {
                trace("[SaxeMods] Could not parse Sparrow spritesheet: " + name);
                return false;
            }

            sprite.frames = frames;

            trace("[SaxeMods] Loaded Sparrow spritesheet: " + name);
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
        stopModSounds();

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
