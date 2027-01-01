
package backend;

import flixel.FlxSprite;
import flixel.graphics.FlxGraphic;
import openfl.display.BitmapData;

#if sys
import sys.FileSystem;
import sys.io.File;
#end
    
typedef NoteAtlasFiles =
{
    var png:String;
    var xml:String;
    var modPath:Null<String>;
    var isMod:Bool;
}
    
using StringTools;

class ModAssetOverride
{
        
    /**
     * Only these assets are allowed to be overridden.
     * All other game assets remain untouched.
     */
    static final ALLOWED_ASSETS:Array<String> = [
        "images/note_assets.png",
        "images/note_assets.xml",
        "images/menu-ui/menuBG",
        "images/menu-ui/menuDesat"
    ];

    
/**
 * Resolves the note atlas for one specific mod.
 *
 * Both PNG and XML must exist in the same mod directory.
 * If either file is missing, the original game atlas is used.
 * This method never searches another mod.
 */
public static function resolveNoteAtlas(
    modPath:Null<String>
):NoteAtlasFiles
{
    var original:NoteAtlasFiles = {
        png: "assets/images/NOTE_assets.png",
        xml: "assets/images/NOTE_assets.xml",
        modPath: null,
        isMod: false
    };

    if (modPath == null || modPath == "")
        return original;

    #if sys
    try
    {
        var pngPath = modPath + "/images/NOTE_assets.png";
        var xmlPath = modPath + "/images/NOTE_assets.xml";

        var hasPng = FileSystem.exists(pngPath)
            && !FileSystem.isDirectory(pngPath);

        var hasXml = FileSystem.exists(xmlPath)
            && !FileSystem.isDirectory(xmlPath);

        if (hasPng && hasXml)
        {
            return {
                png: pngPath,
                xml: xmlPath,
                modPath: modPath,
                isMod: true
            };
        }

        if (hasPng != hasXml)
        {
            ModManager.addError(
                "Incomplete NOTE_assets atlas in mod: "
                + modPath
                + ". Both NOTE_assets.png and NOTE_assets.xml are required. "
                + "Using original game atlas."
            );
        }
    }
    catch (e:Dynamic)
    {
        ModManager.addError(
            "Failed to resolve note atlas for mod "
            + modPath + ": " + Std.string(e)
        );
    }
    #end

    return original;
}


    /**
     * Checks whether an asset can be overridden.
     */
    static function isAllowed(assetPath:String):Bool
    {
        var path = normalize(assetPath).toLowerCase();

        return ALLOWED_ASSETS.indexOf(path) != -1;
    }

    /**
     * Searches for an asset replacement in enabled mods.
     *
     * Returns null when no replacement is found.
     */
    public static function resolve(assetPath:String):Null<String>
    {
        if (assetPath == null || assetPath.length == 0)
            return null;

        var relativePath = normalize(assetPath);

        // Prevent mods from replacing unrelated game assets.
        if (!isAllowed(relativePath))
            return null;

        #if sys
        for (mod in ModManager.mods)
        {
            if (mod == null || !mod.enabled || mod.path == null)
                continue;

            var candidate = mod.path + "/" + relativePath;

            try
            {
                if (FileSystem.exists(candidate)
                    && !FileSystem.isDirectory(candidate))
                {
                    return candidate;
                }
            }
            catch (e:Dynamic)
            {
                ModManager.addError(
                    "Failed to check mod asset: "
                    + candidate + "\n" + Std.string(e)
                );
            }
        }
        #end

        return null;
    }

    /**
     * Checks whether an asset replacement exists.
     */
    public static function exists(assetPath:String):Bool
    {
        return resolve(assetPath) != null;
    }

    /**
     * Returns the replacement path or the original asset path.
     */
    public static function resolveOrOriginal(assetPath:String):String
    {
        var replacement = resolve(assetPath);

        return replacement != null ? replacement : assetPath;
    }

    /**
     * Reads a text file from a mod replacement.
     */
    public static function getText(assetPath:String):Null<String>
    {
        var replacement = resolve(assetPath);

        if (replacement == null)
            return null;

        #if sys
        try
        {
            return File.getContent(replacement);
        }
        catch (e:Dynamic)
        {
            ModManager.addError(
                "Failed to read mod asset: "
                + replacement + "\n" + Std.string(e)
            );
        }
        #end

        return null;
    }

    /**
     * Loads a local image replacement into a FlxSprite.
     *
     * Returns true if a replacement was loaded.
     * Returns false if the original asset should be loaded instead.
     */
    public static function loadGraphic(
        sprite:FlxSprite,
        assetPath:String
    ):Bool
    {
        if (sprite == null)
            return false;

        var replacement = resolve(assetPath);

        if (replacement == null)
            return false;

        #if sys
        try
        {
            var bitmap = BitmapData.fromFile(replacement);

            if (bitmap == null)
                return false;

            var graphic = FlxGraphic.fromBitmapData(
                bitmap,
                false,
                replacement
            );

            if (graphic == null)
                return false;

            sprite.loadGraphic(graphic);
            return true;
        }
        catch (e:Dynamic)
        {
            ModManager.addError(
                "Failed to load mod image: "
                + replacement + "\n" + Std.string(e)
            );
        }
        #end

        return false;
    }

    /**
     * Lists PNG files inside a mod image directory.
     * This does not replace any original game assets.
     */
    public static function listImages(directory:String):Array<String>
    {
        var result:Array<String> = [];

        #if sys
        var relativeDirectory = normalize(directory);

        // Only allow directories inside the images folder.
        if (relativeDirectory != "images"
            && !relativeDirectory.startsWith("images/"))
        {
            return result;
        }

        for (mod in ModManager.mods)
        {
            if (mod == null || !mod.enabled || mod.path == null)
                continue;

            var folder = mod.path + "/" + relativeDirectory;

            if (!FileSystem.exists(folder)
                || !FileSystem.isDirectory(folder))
            {
                continue;
            }

            try
            {
                for (file in FileSystem.readDirectory(folder))
                {
                    var fullPath = folder + "/" + file;

                    if (!FileSystem.isDirectory(fullPath)
                        && file.toLowerCase().endsWith(".png"))
                    {
                        if (result.indexOf(file) == -1)
                            result.push(file);
                    }
                }
            }
            catch (e:Dynamic)
            {
                ModManager.addError(
                    "Failed to list mod images: "
                    + folder + "\n" + Std.string(e)
                );
            }
        }
        #end

        return result;
    }

    /**
     * Normalizes asset paths.
     *
     * assets/images/example.png -> images/example.png
     * images/example.png        -> images/example.png
     * \images\example.png       -> images/example.png
     */
    public static function normalize(path:String):String
    {
        if (path == null)
            return "";

        var result = StringTools.replace(path, "\\", "/");

        while (result.startsWith("/"))
            result = result.substr(1);

        if (result.startsWith("assets/"))
            result = result.substr("assets/".length);

        // Prevent paths from escaping the mod directory.
        var parts = result.split("/");

        for (part in parts)
        {
            if (part == "..")
                return "";
        }

        return result;
    }

    /**
     * Reserved for future graphic cache management.
     */
    public static function reset():Void
    {
    }
}
