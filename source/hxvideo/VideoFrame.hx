package hxvideo;

import haxe.io.Bytes;

class VideoFrame
{
    public var width(default, null):Int;
    public var height(default, null):Int;
    public var stride(default, null):Int;
    public var pixels(default, null):Bytes;
    public var timestamp(default, null):Float;
    public var sequence(default, null):Int;
    public var format(default, null):VideoFrameFormat;

    public function new(
        width:Int,
        height:Int,
        pixels:Bytes,
        timestamp:Float,
        sequence:Int = 0,
        ?stride:Int
    )
    {
        if (width <= 0 || height <= 0)
            throw "HxVideo: Invalid frame dimensions.";

        if (pixels == null)
            throw "HxVideo: Frame pixels cannot be null.";

        var actualStride = stride == null ? width * 4 : stride;

        if (actualStride < width * 4)
            throw "HxVideo: Invalid RGBA stride.";

        if (pixels.length < actualStride * height)
            throw "HxVideo: Pixel buffer is too small.";

        this.width = width;
        this.height = height;
        this.stride = actualStride;
        this.pixels = pixels;
        this.timestamp = timestamp;
        this.sequence = sequence;
        this.format = RGBA8888;
    }

    public function dispose():Void
    {
        // Managed by Haxe garbage collection.
    }
}
