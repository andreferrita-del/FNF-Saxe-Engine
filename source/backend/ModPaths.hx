package backend;

import openfl.utils.Assets;

#if sys
import sys.FileSystem;
import sys.io.File;
#end

typedef ModAssetSource =
{
    var content:String;
    var modPath:Null<String>;
    var isMod:Bool;
}

typedef ModPathFile =
{
    var assetPath:String;
    var fullPath:String;
    var modPath:Null<String>;
    var isMod:Bool;
}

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
                if (mod == null || !mod.enabled || mod.path == null)
                    continue;

                var path = mod.path + "/" + relative;

                if (FileSystem.exists(path) && !FileSystem.isDirectory(path))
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
                    if (mod == null || !mod.enabled || mod.path == null)
                        continue;

                    var path = mod.path + "/" + relative;

                    if (FileSystem.exists(path) && !FileSystem.isDirectory(path))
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
                    if (mod == null || !mod.enabled || mod.path == null)
                        continue;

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

    /**
     * Reads an asset and preserves the mod that supplied it.
     * Embedded game assets have modPath = null.
     */
    public static function getTextWithSource(assetPath:String):ModAssetSource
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
                    if (mod == null || !mod.enabled || mod.path == null)
                        continue;

                    var path = mod.path + "/" + relative;

                    if (FileSystem.exists(path) && !FileSystem.isDirectory(path))
                    {
                        return {
                            content: File.getContent(path),
                            modPath: mod.path,
                            isMod: true
                        };
                    }
                }
            }
        }
        catch (e:Dynamic)
        {
            trace("ModPaths.getTextWithSource error: " + e);
        }
        #end

        if (Assets.exists(assetPath))
        {
            return {
                content: Assets.getText(assetPath),
                modPath: null,
                isMod: false
            };
        }

        throw "Saxe: Asset not found: " + assetPath;
    }

    /**
     * Reads a file from one exact mod.
     * It never searches another mod.
     * If the file is absent, it falls back only to the embedded game asset.
     */
    public static function getTextFromMod(modPath:Null<String>, assetPath:String):String
    {
        if (modPath == null || modPath == "")
        {
            if (Assets.exists(assetPath))
                return Assets.getText(assetPath);

            throw "Saxe: Original asset not found: " + assetPath;
        }

        #if sys
        var relative = normalize(assetPath);

        if (relative == "")
            throw "Saxe: Invalid asset path: " + assetPath;

        var fullPath = modPath + "/" + relative;

        try
        {
            if (FileSystem.exists(fullPath) && !FileSystem.isDirectory(fullPath))
                return File.getContent(fullPath);
        }
        catch (e:Dynamic)
        {
            trace("ModPaths.getTextFromMod error: " + e);
        }
        #end

        if (Assets.exists(assetPath))
            return Assets.getText(assetPath);

        throw "Saxe: Asset not found in mod or game assets: " + assetPath;
    }

    /**
     * Lists files while preserving their individual source.
     * Files with identical logical names from different mods are retained.
     */
    public static function listFilesWithSource(
        assetDirectory:String,
        extension:String = ".json"
    ):Array<ModPathFile>
    {
        var result:Array<ModPathFile> = [];
        var prefix = assetDirectory;

        if (!StringTools.endsWith(prefix, "/"))
            prefix += "/";

        var relative = normalize(assetDirectory);
        var ext = extension.toLowerCase();

        // Original embedded assets.
        try
        {
            for (asset in Assets.list())
            {
                var normalized = StringTools.replace(asset, "\\", "/");

                if (!StringTools.startsWith(normalized, prefix))
                    continue;

                if (!StringTools.endsWith(normalized.toLowerCase(), ext))
                    continue;

                result.push({
                    assetPath: normalized,
                    fullPath: normalized,
                    modPath: null,
                    isMod: false
                });
            }
        }
        catch (e:Dynamic)
        {
            trace("ModPaths.listFilesWithSource assets error: " + e);
        }

        #if sys
        try
        {
            if (!ModManager.initialized)
                ModManager.initialize();

            if (relative != "")
            {
                for (mod in ModManager.mods)
                {
                    if (mod == null || !mod.enabled || mod.path == null)
                        continue;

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

                        result.push({
                            assetPath: prefix + file,
                            fullPath: fullPath,
                            modPath: mod.path,
                            isMod: true
                        });
                    }
                }
            }
        }
        catch (e:Dynamic)
        {
            trace("ModPaths.listFilesWithSource mods error: " + e);
        }
        #end

        result.sort(function(a:ModPathFile, b:ModPathFile):Int
        {
            var compare = Reflect.compare(a.assetPath, b.assetPath);

            if (compare != 0)
                return compare;

            return Reflect.compare(
                a.modPath == null ? "" : a.modPath,
                b.modPath == null ? "" : b.modPath
            );
        });

        return result;
    }

    public static function listFiles(
        assetDirectory:String,
        extension:String = ".json"
    ):Array<String>
    {
        var result:Array<String> = [];

        for (entry in listFilesWithSource(assetDirectory, extension))
        {
            if (!result.contains(entry.assetPath))
                result.push(entry.assetPath);
        }

        result.sort(Reflect.compare);
        return result;
    }
}
