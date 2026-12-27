
package backend;

import flixel.FlxG;
import flixel.FlxState;

import hxvideo.Video;
import hxvideo.VideoBackend;
import hxvideo.VideoBackendFactory;
import hxvideo.VideoStatus;
import hxvideo.flixel.FlxVideoSprite;

import haxe.io.Path;

#if sys
import sys.FileSystem;
#end

class ModVideo
{
    public static var current:Video = null;
    public static var sprite:FlxVideoSprite = null;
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

        if (path == null || !FileSystem.exists(path)
            || FileSystem.isDirectory(path))
        {
            trace("[ModVideo] Video not found: " + file);
            return false;
        }

        stop();

        var backend:VideoBackend = VideoBackendFactory.create();

        if (backend == null)
        {
            trace("[ModVideo] Video backend unavailable.");
            return false;
        }

        var video = new Video(backend);

        if (!video.open(path))
        {
            video.destroy();
            trace("[ModVideo] Failed to open: " + path);
            return false;
        }

        current = video;
        owner = gameState;

        setCamera(camera);

        // Create the sprite using only the inherited x/y arguments.
        // Attach the video separately to avoid constructor ambiguity.
        sprite = new FlxVideoSprite(0, 0);
        sprite.attach(video);

        sprite.antialiasing = true;
        sprite.scrollFactor.set(0, 0);

        applyCamera(sprite);

        owner.add(sprite);

        if (!video.play())
        {
            trace("[ModVideo] Playback failed.");
            stop();
            return false;
        }

        // Pause music only after video playback starts successfully.
        var music = FlxG.sound.music;

        savedMusic = music;
        resumeMusicOnFinish = music != null && music.playing;

        if (resumeMusicOnFinish)
            music.pause();

        trace("[ModVideo] Playing: " + path);

        return true;
        #end
    }

    public static function update():Void
    {
        if (current == null)
            return;

        current.update();

        switch (current.status)
        {
            case Completed, Stopped:
                stop();

            case Error(message):
                trace("[ModVideo] " + message);
                stop();

            default:
        }
    }

    public static function pause():Void
    {
        if (current != null)
            current.pause();
    }

    public static function resume():Void
    {
        if (current != null)
            current.play();
    }

    public static function stop():Void
    {
        var oldVideo = current;
        var oldSprite = sprite;
        var oldOwner = owner;

        current = null;
        sprite = null;
        owner = null;

        if (oldOwner != null && oldSprite != null)
            oldOwner.remove(oldSprite, true);

        if (oldSprite != null)
            oldSprite.destroy();

        if (oldVideo != null)
            oldVideo.destroy();

        restoreMusic();
    }

    public static function setVolume(value:Float):Void
    {
        if (current != null)
            current.volume = Math.max(0, Math.min(1, value));
    }

    public static function getVolume():Float
    {
        return current == null ? 0 : current.volume;
    }

    public static function setPosition(milliseconds:Float):Void
    {
        if (current != null)
            current.seek(Math.max(0, milliseconds));
    }

    public static function getPosition():Float
    {
        return current == null ? 0 : current.position;
    }

    public static function getDuration():Float
    {
        return current == null ? 0 : current.duration;
    }

    public static function isPlaying():Bool
    {
        return current != null && current.status == Playing;
    }

    public static function isPaused():Bool
    {
        return current != null && current.status == Paused;
    }

    public static function isLoaded():Bool
    {
        return current != null;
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

    static function applyCamera(target:FlxVideoSprite):Void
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

        if (normalized == ".."
            || StringTools.startsWith(normalized, "../")
            || Path.isAbsolute(normalized))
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

        if (result != videoRoot
            && !StringTools.startsWith(result, prefix))
            return null;

        return result;
    }

    #end
}
