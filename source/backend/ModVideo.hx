package backend;

import flixel.FlxG;
import flixel.FlxState;

import hxvideo.Video;
import hxvideo.VideoBackend;
import hxvideo.VideoBackendFactory;
import hxvideo.VideoStatus;

import haxe.io.Path;

#if sys
import sys.FileSystem;
#end

class ModVideo
{
    public static var current:Video = null;

    static var owner:FlxState = null;
    static var savedMusic:Dynamic = null;
    static var resumeMusicOnFinish:Bool = false;

    public static function play(
        game:Dynamic,
        scriptPath:String,
        file:String,
        cameraName:String = "game"
    ):Bool
    {
        #if !sys
        trace("[ModVideo] Filesystem unavailable.");
        return false;
        #else
        if (game == null || scriptPath == null || file == null)
            return false;

        var modRoot = findModRoot(scriptPath);

        if (modRoot == null)
        {
            trace("[ModVideo] Mod directory not found.");
            return false;
        }

        var videoPath = resolveVideoPath(modRoot, file);

        if (videoPath == null || !FileSystem.exists(videoPath))
        {
            trace("[ModVideo] Video not found: " + file);
            return false;
        }

        stop();

        var backend = VideoBackendFactory.create();

        if (backend == null)
        {
            trace("[ModVideo] Native backend unavailable.");
            return false;
        }

        var video = new Video(backend);

        if (!video.open(videoPath))
        {
            video.destroy();
            trace("[ModVideo] Failed to open video.");
            return false;
        }

        var music = FlxG.sound.music;

        savedMusic = music;
        resumeMusicOnFinish = music != null && music.playing;

        if (resumeMusicOnFinish)
            music.pause();

        current = video;
        owner = cast game;

        if (!video.play())
        {
            stop();
            return false;
        }

        trace("[ModVideo] Playing: " + videoPath);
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
        var video = current;

        current = null;
        owner = null;

        if (video != null)
            video.destroy();

        restoreMusic();
    }

    public static function setVolume(value:Float):Void
    {
        if (current != null)
            current.volume = Math.max(0, Math.min(1, value));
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

        var directory = Path.directory(
            FileSystem.fullPath(scriptPath)
        );

        while (directory != null && directory.length > 0)
        {
            var manifest = Path.join([directory, "mod.json"]);

            if (FileSystem.exists(manifest))
                return directory;

            var parent = Path.directory(directory);

            if (parent == directory)
                break;

            directory = parent;
        }

        return null;
    }

    static function resolveVideoPath(
        modRoot:String,
        file:String
    ):Null<String>
    {
        var cleanFile = file.split("\\").join("/");

        while (StringTools.startsWith(cleanFile, "/"))
            cleanFile = cleanFile.substr(1);

        if (StringTools.startsWith(cleanFile, "videos/"))
            cleanFile = cleanFile.substr(7);

        var normalized = Path.normalize(cleanFile);

        if (normalized == ".."
            || StringTools.startsWith(normalized, "../")
            || Path.isAbsolute(normalized))
        {
            trace("[ModVideo] Invalid video path.");
            return null;
        }

        return FileSystem.fullPath(
            Path.join([modRoot, "videos", normalized])
        );
    }
    #end
}
