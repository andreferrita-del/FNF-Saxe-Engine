
package backend;

import flixel.FlxSprite;
import flixel.graphics.FlxGraphic;
import openfl.display.BitmapData;
import openfl.utils.Assets;

#if sys
import sys.FileSystem;
import sys.io.File;
#end

using StringTools;
class ModAssetOverride
{
    /**
     * Resolve an asset path using enabled mods.
     *
     * Example:
     * assets/images/menu-ui/menuBG.png
     *
     * Searches:
     * SaxeMods/modName/images/menu-ui/menuBG.png
     */
    public static function resolve(assetPath:String):Null<String>
    {
        if (assetPath == null || assetPath.length == 0)
            return null;

        var relativePath = normalize(assetPath);

        #if sys
        for (mod in ModManager.mods)
        {
            if (mod == null || !mod.enabled)
                continue;

            var candidate = mod.path + "/" + relativePath;

            if (FileSystem.exists(candidate) && !FileSystem.isDirectory(candidate))
                return candidate;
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
                "Failed to read mod asset: " + replacement + "\n" + Std.string(e)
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
                "Failed to load mod image: " + replacement + "\n" + Std.string(e)
            );
        }
        #end

        return false;
    }

    /**
     * Lists PNG files inside a mod image directory.
     */
    public static function listImages(directory:String):Array<String>
    {
        var result:Array<String> = [];

        #if sys
        var relativeDirectory = normalize(directory);

        for (mod in ModManager.mods)
        {
            if (mod == null || !mod.enabled)
                continue;

            var folder = mod.path + "/" + relativeDirectory;

            if (!FileSystem.exists(folder) || !FileSystem.isDirectory(folder))
                continue;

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
                    "Failed to list mod images: " + folder + "\n" + Std.string(e)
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

        while (StringTools.startsWith(result, "/"))
            result = result.substr(1);

        if (StringTools.startsWith(result, "assets/"))
            result = result.substr("assets/".length);

        return result;
    }

    /**
     * Clears cached graphics created by this class.
     *
     * This does not remove the original game's assets.
     */
    public static function reset():Void
    {
        // Reserved for future mod asset cache management.
    }
}
