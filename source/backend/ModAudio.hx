
package backend;

import flixel.FlxG;
import flixel.system.frontEnds.AssetFrontEnd.FlxAssetType;
import openfl.media.Sound;
import openfl.utils.Assets;

#if sys
import sys.FileSystem;
#end

class ModAudio
{
    public static var initialized:Bool = false;

    public static function install():Void
    {
        if (initialized)
            return;

        #if sys

        var assets = FlxG.assets;

        var originalGetAssetUnsafe = assets.getAssetUnsafe;
        var originalExists = assets.exists;
        var originalIsLocal = assets.isLocal;

        assets.getAssetUnsafe = function(
            id:String,
            type:FlxAssetType,
            useCache:Bool = true
        ):Null<Any>
        {
            if (type == FlxAssetType.SOUND)
            {
                var modFile = findModAudio(id);

                if (modFile != null)
                {
                    try
                    {
                        trace("[SAXE AUDIO] Loading mod audio: " + modFile);

                        var sound = Sound.fromFile(modFile);

                        if (sound != null)
                        {
                            if (useCache && Assets.cache.enabled)
                                Assets.cache.setSound(id, sound);

                            return sound;
                        }

                        trace("[SAXE AUDIO] Failed to decode mod audio.");
                    }
                    catch (e:Dynamic)
                    {
                        trace("[SAXE AUDIO ERROR] " + Std.string(e));
                    }
                }
            }

            return originalGetAssetUnsafe(id, type, useCache);
        };

        assets.exists = function(
            id:String,
            ?type:FlxAssetType
        ):Bool
        {
            if (type == FlxAssetType.SOUND)
            {
                if (findModAudio(id) != null)
                    return true;
            }

            return originalExists(id, type);
        };

        assets.isLocal = function(
            id:String,
            ?type:FlxAssetType,
            useCache:Bool = true
        ):Bool
        {
            if (type == FlxAssetType.SOUND)
            {
                if (findModAudio(id) != null)
                    return true;
            }

            return originalIsLocal(id, type, useCache);
        };

        trace("[SAXE AUDIO] External audio loader installed.");

        #else

        trace("[SAXE AUDIO] External filesystem unavailable.");

        #end

        initialized = true;
    }

    static function findModAudio(assetPath:String):Null<String>
    {
        #if sys

        if (assetPath == null || assetPath == "")
            return null;

        var resolved = ModPaths.resolve(assetPath);

        if (resolved == assetPath)
            return null;

        if (!FileSystem.exists(resolved))
            return null;

        if (FileSystem.isDirectory(resolved))
            return null;

        return resolved;

        #else

        return null;

        #end
    }
}
