
package backend;

import openfl.utils.Assets;

#if sys
import sys.FileSystem;
import sys.io.File;
#end

class ModPaths
{
    public static function normalize(assetPath:String):String
    {
        if (assetPath == null || assetPath == "")
            return "";

        var path = StringTools.replace(assetPath, "\\", "/");

        while (StringTools.startsWith(path, "/"))
            path = path.substr(1);

        if (StringTools.startsWith(path, "assets/"))
            path = path.substr(7);

        for (part in path.split("/"))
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
            var relative = normalize(assetPath);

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
            var relative = normalize(assetPath);

            if (relative != "")
            {
                if (!ModManager.initialized)
                    ModManager.initialize();

                for (mod in ModManager.mods)
                {
                    var path = mod.path + "/" + relative;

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
            var relative = normalize(assetPath);

            if (relative != "")
            {
                if (!ModManager.initialized)
                    ModManager.initialize();

                for (mod in ModManager.mods)
                {
                    var path = mod.path + "/" + relative;

                    if (FileSystem.exists(path) && !FileSystem.isDirectory(path))
                        return File.getContent(path);
                }
            }
        }
        catch (e:Dynamic)
        {
            trace("ModPaths.getText error: " + e);
        }
        #end

        if (Assets.exists(assetPath))
            return Assets.getText(assetPath);

        throw "Saxe: Asset not found: " + assetPath;
    }

    public static function listFiles(assetDirectory:String, extension:String = ".json"):Array<String>
    {
        var result:Array<String> = [];
        var prefix = assetDirectory;

        if (!StringTools.endsWith(prefix, "/"))
            prefix += "/";

        var ext = extension.toLowerCase();

        try
        {
            for (asset in Assets.list())
            {
                var normalized = StringTools.replace(asset, "\\", "/");

                if (StringTools.startsWith(normalized, prefix)
                    && StringTools.endsWith(normalized.toLowerCase(), ext)
                    && !result.contains(normalized))
                {
                    result.push(normalized);
                }
            }
        }
        catch (e:Dynamic)
        {
            trace("ModPaths.listFiles assets error: " + e);
        }

        #if sys
        try
        {
            if (!ModManager.initialized)
                ModManager.initialize();

            var relative = normalize(assetDirectory);

            if (relative != "")
            {
                for (mod in ModManager.mods)
                {
                    var directory = mod.path + "/" + relative;

                    if (!FileSystem.exists(directory) || !FileSystem.isDirectory(directory))
                        continue;

                    for (file in FileSystem.readDirectory(directory))
                    {
                        if (!StringTools.endsWith(file.toLowerCase(), ext))
                            continue;

                        var fullPath = directory + "/" + file;

                        if (FileSystem.isDirectory(fullPath))
                            continue;

                        var logicalPath = prefix + file;

                        if (!result.contains(logicalPath))
                            result.push(logicalPath);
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
