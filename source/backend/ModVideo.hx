
package backend;

import flixel.FlxG;
import flixel.FlxCamera;
import flixel.FlxState;
import flixel.util.FlxTimer;
import hxvlc.flixel.FlxVideoSprite;

import haxe.Int64;
import haxe.io.Path;

#if sys
import sys.FileSystem;
#end

class ModVideo
{
    public static var current:FlxVideoSprite = null;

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
        #if !cpp
        trace("[ModVideo] hxvlc requires the C++ target.");
        return false;
        #else
        if (game == null || scriptPath == null || file == null)
            return false;

        var state:FlxState = cast game;

        var modRoot = findModRoot(scriptPath);

        if (modRoot == null)
        {
            trace("[ModVideo] Unable to locate the mod directory.");
            return false;
        }

        var videoPath = resolveVideoPath(modRoot, file);

        if (videoPath == null || !FileSystem.exists(videoPath))
        {
            trace("[ModVideo] Video not found: " + file);
            return false;
        }

        stop();

        owner = state;

        var music = FlxG.sound.music;

        savedMusic = music;
        resumeMusicOnFinish = music != null && music.playing;

        if (resumeMusicOnFinish)
            music.pause();

        var video = new FlxVideoSprite(null, 0, 0);

        current = video;

        video.antialiasing = true;
        video.scrollFactor.set(0, 0);

        var camera = getCamera(game, cameraName);

        if (camera != null)
            video.cameras = [camera];

        video.bitmap.onVideoFormatSetup.add(function():Void
        {
            if (current != video || video.bitmap == null)
                return;

            var bitmapData = video.bitmap.bitmapData;

            if (bitmapData == null)
                return;

            var videoWidth = bitmapData.width;
            var videoHeight = bitmapData.height;

            if (videoWidth <= 0 || videoHeight <= 0)
                return;

            var scaleX = FlxG.width / videoWidth;
            var scaleY = FlxG.height / videoHeight;
            var scale = Math.min(scaleX, scaleY);

            video.setGraphicSize(
                Std.int(videoWidth * scale),
                Std.int(videoHeight * scale)
            );

            video.updateHitbox();
            video.screenCenter();
        });

        video.bitmap.onEndReached.add(function():Void
        {
            if (current == video)
                stop();
        });

        video.bitmap.onEncounteredError.add(function(error:String):Void
        {
            trace("[ModVideo] Playback error: " + error);

            if (current == video)
                stop();
        });

        state.add(video);

        if (!video.load(videoPath))
        {
            trace("[ModVideo] Failed to load: " + videoPath);
            stop();
            return false;
        }

        FlxTimer.wait(0.05, function():Void
        {
            if (current == video && video.exists)
                video.play();
        });

        trace("[ModVideo] Playing: " + videoPath);

        return true;
        #end
    }

    public static function pause():Void
    {
        if (current != null && current.bitmap != null)
            current.pause();
    }

    public static function resume():Void
    {
        if (current != null && current.bitmap != null)
            current.resume();
    }

    public static function stop():Void
    {
        var video = current;
        current = null;

        if (video != null)
        {
            if (owner != null)
                owner.remove(video, true);

            video.stop();
            video.destroy();
        }

        owner = null;

        restoreMusic();
    }

    public static function setCamera(cameraName:String):Void
    {
        if (current == null || owner == null)
            return;

        var camera = getCamera(owner, cameraName);

        if (camera != null)
            current.cameras = [camera];
    }

    public static function setVolume(value:Float):Void
    {
        if (current == null || current.bitmap == null)
            return;

        current.bitmap.volume = Math.max(0, Math.min(1, value));
    }

    public static function setPosition(milliseconds:Float):Void
    {
        if (current == null || current.bitmap == null)
            return;

        current.bitmap.time = Std.int(Math.max(0, milliseconds));
    }

    public static function getPosition():Float
{
    if (current == null || current.bitmap == null)
        return 0;

    var time:Int64 = current.bitmap.time;

    return Int64.getHigh(time) * 4294967296.0
        + (Int64.getLow(time) >>> 0);
}

    public static function isPlaying():Bool
    {
        return current != null
            && current.bitmap != null
            && current.bitmap.isPlaying;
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

    static function getCamera(game:Dynamic, cameraName:String):FlxCamera
    {
        var camera:Dynamic = null;

        switch (cameraName.toLowerCase())
        {
            case "hud", "camhud":
                camera = Reflect.field(game, "camHUD");

            case "other", "camother":
                camera = Reflect.field(game, "camOther");

            case "game", "camgame":
                camera = Reflect.field(game, "camGame");

            default:
                camera = Reflect.field(game, cameraName);
        }

        if (camera == null)
            camera = FlxG.camera;

        return cast camera;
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

        var result = Path.join([
            modRoot,
            "videos",
            normalized
        ]);

        return FileSystem.fullPath(result);
    }
    #end
}
