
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
        #end

        return assetPath;
    }

    public static function exists(assetPath:String):Bool
    {
        #if sys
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
        #end

        return Assets.exists(assetPath);
    }

    public static function getText(assetPath:String):String
    {
        #if sys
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

        var prefix:String = assetDirectory;

        if (!StringTools.endsWith(prefix, "/"))
            prefix += "/";

        var normalizedExtension:String =
            StringTools.toLowerCase(extension);

        // Original engine assets.
        var assets:Array<String> = Assets.list();

        for (asset in assets)
        {
            var normalized:String =
                StringTools.replace(asset, "\\", "/");

            if (
                StringTools.startsWith(normalized, prefix)
                && StringTools.endsWith(
                    StringTools.toLowerCase(normalized),
                    normalizedExtension
                )
            )
            {
                if (!result.contains(normalized))
                    result.push(normalized);
            }
        }

        // External mod assets.
        #if sys

        if (!ModManager.initialized)
            ModManager.initialize();

        var relative:String = toModPath(assetDirectory);

        if (relative != "")
        {
            for (mod in ModManager.mods)
            {
                var directory:String =
                    mod.path + "/" + relative;

                if (!FileSystem.exists(directory))
                    continue;

                if (!FileSystem.isDirectory(directory))
                    continue;

                for (file in FileSystem.readDirectory(directory))
                {
                    if (
                        !StringTools.endsWith(
                            StringTools.toLowerCase(file),
                            normalizedExtension
                        )
                    )
                        continue;

                    var logicalPath:String = prefix + file;

                    if (!result.contains(logicalPath))
                        result.push(logicalPath);
                }
            }
        }

        #end

        result.sort(Reflect.compare);

        return result;
    }
}
