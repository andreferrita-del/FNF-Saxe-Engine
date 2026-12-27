package hxvideo;

#if android

import lime.system.JNI;
import haxe.Json;
import haxe.crypto.Base64;
import haxe.io.Bytes;

class AndroidVideoBackend implements VideoBackend
{
    static inline var JAVA_CLASS:String =
        "com/saxengine/hxvideo/HxVideoPlayer";

    static var mAvailable:Dynamic;
    static var mOpen:Dynamic;
    static var mPlay:Dynamic;
    static var mPause:Dynamic;
    static var mStop:Dynamic;
    static var mSeek:Dynamic;
    static var mSetVolume:Dynamic;
    static var mGetVolume:Dynamic;
    static var mGetPosition:Dynamic;
    static var mGetDuration:Dynamic;
    static var mGetStatus:Dynamic;
    static var mGetError:Dynamic;
    static var mGetInfo:Dynamic;
    static var mUpdateFrame:Dynamic;

    var disposed:Bool = false;
    var opened:Bool = false;
    var cachedFrame:Null<VideoFrame> = null;

    public function new()
    {
        initializeJNI();
    }

    public static function register():Void
    {
        VideoBackendFactory.register(
            function():VideoBackend {
                return new AndroidVideoBackend();
            }
        );
    }

    static function initializeJNI():Void
    {
        if (mAvailable != null)
            return;

        mAvailable = JNI.createStaticMethod(
            JAVA_CLASS,
            "isAvailable",
            "()Z"
        );

        mOpen = JNI.createStaticMethod(
            JAVA_CLASS,
            "open",
            "(Ljava/lang/String;)Z"
        );

        mPlay = JNI.createStaticMethod(
            JAVA_CLASS,
            "play",
            "()Z"
        );

        mPause = JNI.createStaticMethod(
            JAVA_CLASS,
            "pause",
            "()V"
        );

        mStop = JNI.createStaticMethod(
            JAVA_CLASS,
            "stop",
            "()V"
        );

        mSeek = JNI.createStaticMethod(
            JAVA_CLASS,
            "seek",
            "(D)Z"
        );

        mSetVolume = JNI.createStaticMethod(
            JAVA_CLASS,
            "setVolume",
            "(D)V"
        );

        mGetVolume = JNI.createStaticMethod(
            JAVA_CLASS,
            "getVolume",
            "()D"
        );

        mGetPosition = JNI.createStaticMethod(
            JAVA_CLASS,
            "getPosition",
            "()D"
        );

        mGetDuration = JNI.createStaticMethod(
            JAVA_CLASS,
            "getDuration",
            "()D"
        );

        mGetStatus = JNI.createStaticMethod(
            JAVA_CLASS,
            "getStatus",
            "()I"
        );

        mGetError = JNI.createStaticMethod(
            JAVA_CLASS,
            "getLastError",
            "()Ljava/lang/String;"
        );

        mGetInfo = JNI.createStaticMethod(
            JAVA_CLASS,
            "getInfo",
            "()Ljava/lang/String;"
        );

        mUpdateFrame = JNI.createStaticMethod(
            JAVA_CLASS,
            "updateFrame",
            "()Ljava/lang/String;"
        );
    }

    public function open(path:String):Bool
    {
        if (disposed || path == null || path.length == 0)
            return false;

        try
        {
            var available:Bool = JNI.callStatic(mAvailable, []);

            if (!available)
                return false;

            opened = JNI.callStatic(mOpen, [path]) == true;
            return opened;
        }
        catch (e:Dynamic)
        {
            trace("[HxVideo Android] Open error: " + e);
            opened = false;
            return false;
        }
    }

    public function play():Bool
    {
        if (!opened || disposed)
            return false;

        try
        {
            return JNI.callStatic(mPlay, []) == true;
        }
        catch (e:Dynamic)
        {
            trace("[HxVideo Android] Play error: " + e);
            return false;
        }
    }

    public function pause():Void
    {
        if (!opened || disposed)
            return;

        JNI.callStatic(mPause, []);
    }

    public function stop():Void
    {
        if (!opened || disposed)
            return;

        JNI.callStatic(mStop, []);

        opened = false;
        cachedFrame = null;
    }

    public function seek(position:Float):Bool
    {
        if (!opened || disposed)
            return false;

        return JNI.callStatic(
            mSeek,
            [Math.max(0, position)]
        ) == true;
    }

    public function setVolume(value:Float):Void
    {
        if (!opened || disposed)
            return;

        JNI.callStatic(
            mSetVolume,
            [Math.max(0, Math.min(1, value))]
        );
    }

    public function getVolume():Float
    {
        if (!opened || disposed)
            return 0;

        return cast JNI.callStatic(mGetVolume, []);
    }

    public function getPosition():Float
    {
        if (!opened || disposed)
            return 0;

        return cast JNI.callStatic(mGetPosition, []);
    }

    public function getDuration():Float
    {
        if (!opened || disposed)
            return 0;

        return cast JNI.callStatic(mGetDuration, []);
    }

    public function getStatus():VideoStatus
    {
        if (disposed)
            return Stopped;

        if (!opened)
            return Idle;

        var value:Int = cast JNI.callStatic(mGetStatus, []);

        return switch (value)
        {
            case 0: Idle;
            case 1: Loading;
            case 2: Ready;
            case 3: Playing;
            case 4: Paused;
            case 5: Stopped;
            case 6: Completed;
            case 7:
                var message:Dynamic = JNI.callStatic(mGetError, []);
                Error(message == null ? "Android decoder error." : Std.string(message));
            default:
                Error("Unknown Android video status: " + value);
        };
    }

    public function getInfo():Null<VideoInfo>
    {
        if (!opened || disposed)
            return null;

        try
        {
            var raw:Dynamic = JNI.callStatic(mGetInfo, []);

            if (raw == null)
                return null;

            return cast Json.parse(Std.string(raw));
        }
        catch (e:Dynamic)
        {
            trace("[HxVideo Android] Info error: " + e);
            return null;
        }
    }

    public function readFrame():Null<VideoFrame>
    {
        var frame = cachedFrame;
        cachedFrame = null;
        return frame;
    }

    public function update():Void
    {
        if (!opened || disposed)
            return;

        try
        {
            var raw:Dynamic = JNI.callStatic(mUpdateFrame, []);

            if (raw == null)
                return;

            var data = Std.string(raw);
            var parts = data.split("|");

            if (parts.length != 5)
            {
                trace("[HxVideo Android] Invalid frame response.");
                return;
            }

            var width = Std.parseInt(parts[0]);
            var height = Std.parseInt(parts[1]);
            var timestamp = Std.parseFloat(parts[2]);
            var sequence = Std.parseInt(parts[3]);

            if (width == null || height == null || sequence == null)
                return;

            var pixels:Bytes = Base64.decode(parts[4]);

            if (pixels.length < width * height * 4)
                return;

            if (cachedFrame != null)
                cachedFrame.dispose();

            cachedFrame = new VideoFrame(
                width,
                height,
                pixels,
                timestamp,
                sequence,
                width * 4
            );
        }
        catch (e:Dynamic)
        {
            trace("[HxVideo Android] Frame error: " + e);
        }
    }

    public function dispose():Void
    {
        if (disposed)
            return;

        if (opened)
            stop();

        if (cachedFrame != null)
        {
            cachedFrame.dispose();
            cachedFrame = null;
        }

        disposed = true;
        opened = false;
    }
}

#end
