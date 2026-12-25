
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
        var path = assetPath.replace("\\", "/");

        while (path.startsWith("/"))
            path = path.substr(1);

        if (path.startsWith("assets/"))
            path = path.substr("assets/".length);

        var parts = path.split("/");

        for (part in parts)
        {
            if (part == "..")
                return "";
        }

        return path;
    }

    public static function resolve(assetPath:String):String
    {
        #if sys
        var relative = toModPath(assetPath);

        if (relative == "")
            return assetPath;

        if (!ModManager.initialized)
            ModManager.initialize();

        for (mod in ModManager.mods)
        {
            var path = mod.path + "/" + relative;

            if (FileSystem.exists(path))
                return path;
        }
        #end

        return assetPath;
    }

    public static function exists(assetPath:String):Bool
    {
        #if sys
        var relative = toModPath(assetPath);

        if (relative != "")
        {
            for (mod in ModManager.mods)
            {
                var path = mod.path + "/" + relative;

                if (FileSystem.exists(path))
                    return true;
            }
        }
        #end

        return Assets.exists(assetPath);
    }

    public static function getText(assetPath:String):String
    {
        #if sys
        var relative = toModPath(assetPath);

        if (relative != "")
        {
            for (mod in ModManager.mods)
            {
                var path = mod.path + "/" + relative;

                if (FileSystem.exists(path) && !FileSystem.isDirectory(path))
                    return File.getContent(path);
            }
        }
        #end

        if (Assets.exists(assetPath))
            return Assets.getText(assetPath);

        throw "Saxe: Asset not found: " + assetPath;
    }

    public static function listFiles(
        assetDirectory:String,
        extension:String = ".json"
    ):Array<String>
    {
        var result:Array<String> = [];
        var prefix = assetDirectory;

        if (!prefix.endsWith("/"))
            prefix += "/";

        // Original engine assets.
        for (asset in Assets.list())
        {
            var normalized = asset.replace("\\", "/");

            if (
                normalized.startsWith(prefix) &&
                normalized.toLowerCase().endsWith(extension.toLowerCase())
            )
            {
                if (!result.contains(normalized))
                    result.push(normalized);
            }
        }

        // External mod assets.
        #if sys
        var relative = toModPath(assetDirectory);

        for (mod in ModManager.mods)
        {
            var directory = mod.path + "/" + relative;

            if (!FileSystem.exists(directory))
                continue;

            if (!FileSystem.isDirectory(directory))
                continue;

            for (file in FileSystem.readDirectory(directory))
            {
                if (!file.toLowerCase().endsWith(extension.toLowerCase()))
                    continue;

                var logicalPath = prefix + file;

                if (!result.contains(logicalPath))
                    result.push(logicalPath);
            }
        }
        #end

        result.sort(Reflect.compare);

        return result;
    }
}
