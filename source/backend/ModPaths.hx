
package backend;

import openfl.utils.Assets;

#if sys
import sys.FileSystem;
import sys.io.File;
#end

class ModPaths
{
    static function toModPath(assetPath:String):String
    {
        if (assetPath == null || assetPath == "")
            return "";

        var path:String = StringTools.replace(
            assetPath,
            "\\",
            "/"
        );

        while (StringTools.startsWith(path, "/"))
            path = path.substr(1);

        if (StringTools.startsWith(path, "assets/"))
            path = path.substr(7);

        var parts:Array<String> = path.split("/");

        for (part in parts)
        {
            if (part == ".." || part == ".")
                return "";
        }

        return path;
    }

    public static function resolve(assetPath:String):String
    {
        #if sys
        try
        {
            var relative:String = toModPath(assetPath);

            if (relative == "")
                return assetPath;

            if (!ModManager.initialized)
                ModManager.initialize();

            for (mod in ModManager.mods)
            {
                var path:String = mod.path + "/" + relative;

                if (FileSystem.exists(path))
                    return path;
            }
        }
        catch (e:Dynamic)
        {
            trace("ModPaths.resolve error: " + e);
        }
        #end

        return assetPath;
    }

    public static function exists(assetPath:String):Bool
    {
        #if sys
        try
        {
            var relative:String = toModPath(assetPath);

            if (relative != "")
            {
                if (!ModManager.initialized)
                    ModManager.initialize();

                for (mod in ModManager.mods)
                {
                    var path:String = mod.path + "/" + relative;

                    if (FileSystem.exists(path))
                        return true;
                }
            }
        }
        catch (e:Dynamic)
        {
            trace("ModPaths.exists error: " + e);
        }
        #end

        try
        {
            return Assets.exists(assetPath);
        }
        catch (e:Dynamic)
        {
            return false;
        }
    }

    public static function getText(assetPath:String):String
    {
        #if sys
        try
        {
            var relative:String = toModPath(assetPath);

            if (relative != "")
            {
                if (!ModManager.initialized)
                    ModManager.initialize();

                for (mod in ModManager.mods)
                {
                    var path:String = mod.path + "/" + relative;

                    if (
                        FileSystem.exists(path)
                        && !FileSystem.isDirectory(path)
                    )
                    {
                        return File.getContent(path);
                    }
                }
            }
        }
        catch (e:Dynamic)
        {
            trace("ModPaths.getText mod error: " + e);
        }
        #end

        try
        {
            if (Assets.exists(assetPath))
                return Assets.getText(assetPath);
        }
        catch (e:Dynamic)
        {
            trace("ModPaths.getText asset error: " + e);
        }

        throw "Saxe: Asset not found: " + assetPath;
    }

    public static function listFiles(
        assetDirectory:String,
        extension:String = ".json"
    ):Array<String>
    {
        var result:Array<String> = [];

        var prefix:String = assetDirectory;

        if (!StringTools.endsWith(prefix, "/"))
            prefix += "/";

        var normalizedExtension:String =
            extension.toLowerCase();

        // Original engine assets.
        try
        {
            var assets:Array<String> = Assets.list();

            for (asset in assets)
            {
                var normalized:String =
                    StringTools.replace(asset, "\\", "/");

                if (
                    StringTools.startsWith(normalized, prefix)
                    && StringTools.endsWith(
                        normalized.toLowerCase(),
                        normalizedExtension
                    )
                )
                {
                    if (!result.contains(normalized))
                        result.push(normalized);
                }
            }
        }
        catch (e:Dynamic)
        {
            trace("ModPaths.listFiles assets error: " + e);
        }

        // External mod assets.
        #if sys
        try
        {
            if (!ModManager.initialized)
                ModManager.initialize();

            var relative:String = toModPath(assetDirectory);

            if (relative != "")
            {
                for (mod in ModManager.mods)
                {
                    try
                    {
                        var directory:String =
                            mod.path + "/" + relative;

                        if (!FileSystem.exists(directory))
                            continue;

                        if (!FileSystem.isDirectory(directory))
                            continue;

                        var files:Array<String> =
                            FileSystem.readDirectory(directory);

                        for (file in files)
                        {
                            if (
                                !StringTools.endsWith(
                                    file.toLowerCase(),
                                    normalizedExtension
                                )
                            )
                                continue;

                            var fullPath:String =
                                directory + "/" + file;

                            if (FileSystem.isDirectory(fullPath))
                                continue;

                            var logicalPath:String =
                                prefix + file;

                            if (!result.contains(logicalPath))
                                result.push(logicalPath);
                        }
                    }
                    catch (e:Dynamic)
                    {
                        trace(
                            "ModPaths: Cannot read mod directory: "
                            + e
                        );
                    }
                }
            }
        }
        catch (e:Dynamic)
        {
            trace("ModPaths.listFiles mods error: " + e);
        }
        #end

        result.sort(Reflect.compare);

        return result;
    }
}
