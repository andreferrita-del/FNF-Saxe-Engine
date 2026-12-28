
package backend;

import flixel.FlxG;
import flixel.FlxState;

import hxvideo.flixel.LimeVideoSprite;

import haxe.io.Path;

#if sys
import sys.FileSystem;
#end

using StringTools;

class ModVideo
{
    public static var sprite:LimeVideoSprite = null;
    public static var cameraName:String = "game";

    static var owner:FlxState = null;
    static var savedMusic:Dynamic = null;
    static var resumeMusicOnFinish:Bool = false;

    public static function play(
        game:Dynamic,
        scriptPath:String,
        file:String,
        camera:String = "game"
    ):Bool
    {
        #if !sys
        trace("[ModVideo] Filesystem unavailable.");
        return false;
        #else

        if (game == null || scriptPath == null || file == null)
            return false;

        var gameState:FlxState = cast game;

        if (gameState == null)
            return false;

        var root = findModRoot(scriptPath);

        if (root == null)
        {
            trace("[ModVideo] Mod root not found.");
            return false;
        }

        var path = resolveVideoPath(root, file);

        if (path == null ||
            !FileSystem.exists(path) ||
            FileSystem.isDirectory(path))
        {
            trace("[ModVideo] Video not found: " + file);
            return false;
        }

        stop();

        var videoSprite = new LimeVideoSprite(0, 0);

        videoSprite.antialiasing = true;
        videoSprite.scrollFactor.set(0, 0);

        videoSprite.onError = function(message:String):Void
        {
            trace("[ModVideo] Video error: " + message);

            if (sprite == videoSprite)
                stop();
        };

        videoSprite.onComplete = function():Void
        {
            if (sprite == videoSprite)
                stop();
        };

        videoSprite.onReady = function():Void
        {
            trace("[ModVideo] Video ready: " + path);
        };

        if (!videoSprite.open(path, false))
        {
            videoSprite.destroy();
            trace("[ModVideo] Failed to open: " + path);
            return false;
        }

        sprite = videoSprite;
        owner = gameState;

        setCamera(camera);
        applyCamera(videoSprite);

        owner.add(videoSprite);

        var music = FlxG.sound.music;

        savedMusic = music;
        resumeMusicOnFinish = music != null && music.playing;

        if (resumeMusicOnFinish)
            music.pause();

        videoSprite.play();

        trace("[ModVideo] Playing: " + path);

        return true;
        #end
    }

    public static function update():Void
    {
        if (sprite == null)
            return;

        if (sprite.isLoaded && !sprite.playing)
        {
            // O vídeo pode estar pausado intencionalmente.
            return;
        }
    }

    public static function pause():Void
    {
        if (sprite != null)
            sprite.pause();
    }

    public static function resume():Void
    {
        if (sprite != null)
            sprite.play();
    }

    public static function stop():Void
    {
        var oldSprite = sprite;
        var oldOwner = owner;

        sprite = null;
        owner = null;

        if (oldOwner != null && oldSprite != null)
            oldOwner.remove(oldSprite, true);

        if (oldSprite != null)
        {
            oldSprite.close();
            oldSprite.destroy();
        }

        restoreMusic();
    }

    public static function setVolume(value:Float):Void
    {
        if (sprite != null)
            sprite.volume = Math.max(0, Math.min(1, value));
    }

    public static function getVolume():Float
    {
        return sprite == null ? 0 : sprite.volume;
    }

    public static function setPosition(milliseconds:Float):Void
    {
        if (sprite != null)
            sprite.seek(Math.max(0, milliseconds) / 1000);
    }

    public static function getPosition():Float
    {
        return sprite == null ? 0 : sprite.position * 1000;
    }

    public static function getDuration():Float
    {
        return sprite == null ? 0 : sprite.duration * 1000;
    }

    public static function isPlaying():Bool
    {
        return sprite != null && sprite.playing;
    }

    public static function isPaused():Bool
    {
        return sprite != null && sprite.isLoaded && !sprite.playing;
    }

    public static function isLoaded():Bool
    {
        return sprite != null && sprite.isLoaded;
    }

    public static function getCamera():String
    {
        return cameraName;
    }

    public static function setCamera(name:String):Void
    {
        if (name == null || name.length == 0)
            name = "game";

        switch (name.toLowerCase())
        {
            case "hud", "camhud":
                cameraName = "hud";

            case "other", "camother":
                cameraName = "other";

            default:
                cameraName = "game";
        }

        if (sprite != null)
            applyCamera(sprite);
    }

    static function applyCamera(target:LimeVideoSprite):Void
    {
        if (target == null)
            return;

        var cameras = FlxG.cameras.list;

        switch (cameraName)
        {
            case "hud":
                target.cameras = [
                    cameras.length > 1 ? cameras[1] : FlxG.camera
                ];

            case "other":
                target.cameras = [
                    cameras.length > 2 ? cameras[2] : FlxG.camera
                ];

            default:
                target.cameras = [FlxG.camera];
        }
    }

    static function restoreMusic():Void
    {
        if (resumeMusicOnFinish && savedMusic != null)
        {
            if (FlxG.sound.music == savedMusic)
                savedMusic.resume();
        }

        savedMusic = null;
        resumeMusicOnFinish = false;
    }

    #if sys

    static function findModRoot(scriptPath:String):Null<String>
    {
        if (scriptPath == null || scriptPath.length == 0)
            return null;

        var directory:String;

        try
        {
            directory = Path.directory(
                FileSystem.fullPath(scriptPath)
            );
        }
        catch (e:Dynamic)
        {
            return null;
        }

        while (directory != null && directory.length > 0)
        {
            if (FileSystem.exists(
                Path.join([directory, "mod.json"])
            ))
                return directory;

            var parent = Path.directory(directory);

            if (parent == directory)
                break;

            directory = parent;
        }

        return null;
    }

    static function resolveVideoPath(
        root:String,
        file:String
    ):Null<String>
    {
        if (file == null || file.length == 0)
            return null;

        var clean = file.split("\\").join("/");

        while (StringTools.startsWith(clean, "/"))
            clean = clean.substr(1);

        if (StringTools.startsWith(clean, "videos/"))
            clean = clean.substr(7);

        var normalized = Path.normalize(clean);

        if (normalized == ".." ||
            StringTools.startsWith(normalized, "../") ||
            Path.isAbsolute(normalized))
            return null;

        var videoRoot = FileSystem.fullPath(
            Path.join([root, "videos"])
        );

        var result = FileSystem.fullPath(
            Path.join([videoRoot, normalized])
        );

        var prefix = videoRoot;

        if (!StringTools.endsWith(prefix, "/"))
            prefix += "/";

        if (result != videoRoot &&
            !StringTools.startsWith(result, prefix))
            return null;

        return result;
    }

    #end
}
