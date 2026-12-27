
package hxvideo.flixel;

import flixel.FlxSprite;
import flixel.graphics.FlxGraphic;
import openfl.display.BitmapData;
import openfl.geom.Rectangle;
import openfl.utils.ByteArray;

import hxvideo.Video;
import hxvideo.VideoFrame;

class FlxVideoSprite extends FlxSprite
{
    public var video(default, null):Video;

    private var bitmap:BitmapData;
    private var videoGraphic:FlxGraphic;
    private var lastSequence:Int = -1;

    public function new(
        x:Float = 0,
        y:Float = 0,
        ?video:Video
    )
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

    public function detach():Void
    {
        video = null;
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
        if (frame == null)
            return;

        if (frame.sequence == lastSequence)
        {
            frame.dispose();
            return;
        }

        if (frame.width <= 0
            || frame.height <= 0
            || frame.stride < frame.width * 4)
        {
            frame.dispose();
            return;
        }

        var requiredBytes = frame.stride * frame.height;

        if (frame.pixels == null
            || frame.pixels.length < requiredBytes)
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

            videoGraphic = FlxGraphic.fromBitmapData(
                bitmap,
                false,
                null,
                false
            );

            if (videoGraphic != null)
                loadGraphic(videoGraphic);
        }

        if (bitmap == null)
        {
            frame.dispose();
            return;
        }

        var argb = new ByteArray();

        // BitmapData.setPixels expects ARGB byte order.
        // The Java backend must provide ARGB bytes.
        argb.writeBytes(
            frame.pixels,
            0,
            frame.width * frame.height * 4
        );

        argb.position = 0;

        bitmap.setPixels(
            new Rectangle(
                0,
                0,
                frame.width,
                frame.height
            ),
            argb
        );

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

        videoGraphic = null;
    }

    override public function destroy():Void
    {
        detach();
        disposeBitmap();

        super.destroy();
    }
}
