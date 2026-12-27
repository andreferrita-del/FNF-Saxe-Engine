package hxvideo;

class VideoFrameReader
{
    private var queue:VideoFrameQueue;

    public function new(maximumBufferedFrames:Int = 4)
    {
        queue = new VideoFrameQueue(maximumBufferedFrames);
    }

    public function submit(frame:VideoFrame):Void
    {
        queue.push(frame);
    }

    public function read():Null<VideoFrame>
    {
        return queue.pop();
    }

    public function peek():Null<VideoFrame>
    {
        return queue.peek();
    }

    public function getBufferedCount():Int
    {
        return queue.length;
    }

    public function clear():Void
    {
        queue.clear();
    }

    public function dispose():Void
    {
        queue.dispose();
    }
}
