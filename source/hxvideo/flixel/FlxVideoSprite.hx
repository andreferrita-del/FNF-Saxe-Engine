package hxvideo.flixel;

import flixel.FlxSprite;
import flixel.graphics.FlxGraphic;
import openfl.display.BitmapData;

import hxvideo.Video;
import hxvideo.VideoFrame;

class FlxVideoSprite extends FlxSprite
{
    public var video(default, null):Video;

    private var bitmap:BitmapData;
    private var graphic:FlxGraphic;
    private var lastSequence:Int = -1;

    public function new(x:Float = 0, y:Float = 0, ?video:Video)
    {
        super(x, y);

        if (video != null)
            attach(video);
    }

    public function attach(value:Video):Void
    {
        video = value;
        lastSequence = -1;
    }

    override public function update(elapsed:Float):Void
    {
        super.update(elapsed);

        if (video == null)
            return;

        var frame = video.readFrame();

        if (frame != null)
            uploadFrame(frame);
    }

    private function uploadFrame(frame:VideoFrame):Void
    {
        if (frame.sequence == lastSequence)
        {
            frame.dispose();
            return;
        }

        if (bitmap == null
            || bitmap.width != frame.width
            || bitmap.height != frame.height)
        {
            disposeBitmap();

            bitmap = new BitmapData(
                frame.width,
                frame.height,
                true,
                0x00000000
            );

            graphic = FlxGraphic.fromBitmapData(
                bitmap,
                false,
                null,
                false
            );

            if (graphic != null)
                loadGraphic(graphic);
        }

        if (bitmap == null)
        {
            frame.dispose();
            return;
        }

        for (y in 0...frame.height)
        {
            var sourceOffset = y * frame.stride;

            for (x in 0...frame.width)
            {
                var offset = sourceOffset + x * 4;

                var r = frame.pixels.get(offset);
                var g = frame.pixels.get(offset + 1);
                var b = frame.pixels.get(offset + 2);
                var a = frame.pixels.get(offset + 3);

                var color:Int =
                    (a << 24)
                    | (r << 16)
                    | (g << 8)
                    | b;

                bitmap.setPixel32(x, y, color);
            }
        }

        lastSequence = frame.sequence;
        frame.dispose();
    }

    private function disposeBitmap():Void
    {
        if (bitmap != null)
        {
            bitmap.dispose();
            bitmap = null;
        }

        graphic = null;
    }

    override public function destroy():Void
    {
        disposeBitmap();
        video = null;

        super.destroy();
    }
}
