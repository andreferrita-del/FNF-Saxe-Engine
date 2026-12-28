
package hxvideo.flixel;

import flixel.FlxSprite;

import lime.media.VideoSource;
import lime.media.VideoFrame;
import lime.media.VideoFrameFormat;

import openfl.display.BitmapData;
import openfl.geom.Rectangle;
import openfl.utils.ByteArray;
import openfl.utils.Endian;

class LimeVideoSprite extends FlxSprite
{
    private var video:Null<VideoSource>;
    private var videoFrame:VideoFrame;
    private var bitmap:Null<BitmapData>;
    private var videoPixels:ByteArray;

    private var disposed:Bool = false;
    private var loaded:Bool = false;

    public var onComplete:Void->Void;
    public var onError:String->Void;
    public var onReady:Void->Void;

    public var position(get, set):Float;
    public var duration(get, never):Float;
    public var volume(get, set):Float;
    public var playing(get, never):Bool;
    public var isLoaded(get, never):Bool;

    public function new(?x:Float = 0, ?y:Float = 0)
    {
        super(x, y);

        videoFrame = new VideoFrame();

        videoPixels = new ByteArray();
        videoPixels.endian = Endian.BIG_ENDIAN;

        antialiasing = true;
        visible = false;
        active = true;
    }

    public function open(path:String, autoPlay:Bool = true):Bool
    {
        if (disposed || path == null || path.length == 0)
            return false;

        close();

        if (!VideoSource.isSupported)
        {
            reportError("Lime VideoSource não é suportado nesta plataforma.");
            return false;
        }

        videoFrame = new VideoFrame();

        try
        {
            video = new VideoSource();

            if (!video.open(path, VideoFrameFormat.ARGB))
            {
                close();
                reportError("Não foi possível abrir: " + path);
                return false;
            }

            if (video.source == null)
            {
                close();
                reportError("O Lime não conseguiu carregar o vídeo.");
                return false;
            }

            video.onReady.add(function():Void
            {
                if (disposed || video == null)
                    return;

                loaded = true;

                if (onReady != null)
                    onReady();
            });

            video.onComplete.add(function():Void
            {
                if (!disposed && onComplete != null)
                    onComplete();
            });

            video.onError.add(function(message:String):Void
            {
                reportError(message);
            });

            visible = true;

            if (autoPlay)
                video.play();

            return true;
        }
        catch (error:Dynamic)
        {
            close();
            reportError(Std.string(error));
            return false;
        }
    }

    override public function update(elapsed:Float):Void
    {
        super.update(elapsed);

        if (disposed || video == null)
            return;

        if (!video.readFrame(videoFrame))
            return;

        uploadFrame();
    }

    private function uploadFrame():Void
    {
        if (videoFrame == null || videoFrame.data == null)
            return;

        var width:Int = videoFrame.width;
        var height:Int = videoFrame.height;

        if (width <= 0 || height <= 0)
            return;

        if (videoFrame.format != VideoFrameFormat.ARGB)
        {
            reportError("Formato de frame inesperado: esperado ARGB.");
            return;
        }

        var requiredBytes:Int = width * height * 4;

        if (videoFrame.length < requiredBytes)
        {
            reportError("Frame incompleto recebido do Lime.");
            return;
        }

        if (bitmap == null ||
            bitmap.width != width ||
            bitmap.height != height)
        {
            if (bitmap != null)
                bitmap.dispose();

            var newBitmap = new BitmapData(
                width,
                height,
                true,
                0x00000000
            );

            bitmap = newBitmap;

            loadGraphic(
                newBitmap,
                false,
                0,
                0,
                true
            );

            updateHitbox();
        }

        videoPixels.length = 0;
        videoPixels.position = 0;

        for (i in 0...requiredBytes)
        {
            videoPixels.writeByte(videoFrame.data[i]);
        }

        videoPixels.position = 0;

        bitmap.lock();

        try
        {
            bitmap.setPixels(
                new Rectangle(0, 0, width, height),
                videoPixels
            );
        }
        catch (error:Dynamic)
        {
            bitmap.unlock();
            reportError("Erro ao atualizar BitmapData: " + Std.string(error));
            return;
        }

        bitmap.unlock();
    }

    public function play():Void
    {
        if (!disposed && video != null)
            video.play();
    }

    public function pause():Void
    {
        if (!disposed && video != null)
            video.pause();
    }

    public function stop():Void
    {
        if (!disposed && video != null)
            video.stop();
    }

    public function seek(seconds:Float):Bool
    {
        if (disposed || video == null || seconds < 0)
            return false;

        video.currentTime = Std.int(seconds * 1000);
        return true;
    }

    public function close():Void
    {
        if (video != null)
        {
            video.dispose();
            video = null;
        }

        loaded = false;
        visible = false;

        videoFrame = new VideoFrame();

        if (videoPixels != null)
        {
            videoPixels.length = 0;
            videoPixels.position = 0;
        }
    }

    private function reportError(message:String):Void
    {
        trace("[LimeVideoSprite] " + message);

        if (onError != null)
            onError(message);
    }

    private function get_position():Float
    {
        if (video == null)
            return 0;

        return video.currentTime / 1000;
    }

    private function set_position(value:Float):Float
    {
        if (video != null && value >= 0)
            video.currentTime = Std.int(value * 1000);

        return value;
    }

    private function get_duration():Float
    {
        if (video == null)
            return 0;

        return video.length / 1000;
    }

    private function get_volume():Float
    {
        if (video == null)
            return 0;

        return video.gain;
    }

    private function set_volume(value:Float):Float
    {
        var result:Float = Math.max(0, Math.min(1, value));

        if (video != null)
            video.gain = result;

        return result;
    }

    private function get_playing():Bool
    {
        return video != null && video.playing;
    }

    private function get_isLoaded():Bool
    {
        return loaded;
    }

    override public function destroy():Void
    {
        if (disposed)
            return;

        close();

        if (bitmap != null)
        {
            bitmap.dispose();
            bitmap = null;
        }

        videoPixels = null;
        videoFrame = null;
        disposed = true;

        super.destroy();
    }
}
