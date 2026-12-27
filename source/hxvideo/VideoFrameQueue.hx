package hxvideo;

class VideoFrameQueue
{
    private var frames:Array<VideoFrame> = [];
    private var maximum:Int;

    public var length(get, never):Int;

    public function new(maximum:Int = 4)
    {
        this.maximum = maximum < 1 ? 1 : maximum;
    }

    function get_length():Int
    {
        return frames.length;
    }

    public function push(frame:VideoFrame):Void
    {
        if (frame == null)
            return;

        while (frames.length >= maximum)
            frames.shift();

        frames.push(frame);
    }

    public function pop():Null<VideoFrame>
    {
        if (frames.length == 0)
            return null;

        return frames.shift();
    }

    public function peek():Null<VideoFrame>
    {
        return frames.length == 0 ? null : frames[0];
    }

    public function clear():Void
    {
        frames = [];
    }

    public function dispose():Void
    {
        clear();
    }
}
