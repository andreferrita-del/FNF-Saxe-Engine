package hxvideo;

class Video
{
    private var backend:VideoBackend;
    private var destroyed:Bool = false;

    public var status(get, never):VideoStatus;
    public var position(get, never):Float;
    public var duration(get, never):Float;
    public var info(get, never):Null<VideoInfo>;
    public var volume(get, set):Float;

    public function new(backend:VideoBackend)
    {
        if (backend == null)
            throw "HxVideo: Backend cannot be null.";

        this.backend = backend;
    }

    public function open(path:String):Bool
    {
        if (destroyed || path == null || path.length == 0)
            return false;

        return backend.open(path);
    }

    public function play():Bool
    {
        return !destroyed && backend.play();
    }

    public function pause():Void
    {
        if (!destroyed)
            backend.pause();
    }

    public function stop():Void
    {
        if (!destroyed)
            backend.stop();
    }

    public function seek(position:Float):Bool
    {
        if (destroyed || position < 0)
            return false;

        return backend.seek(position);
    }

    public function update():Void
    {
        if (!destroyed)
            backend.update();
    }

    public function destroy():Void
    {
        if (destroyed)
            return;

        destroyed = true;
        backend.dispose();
        backend = null;
    }

    private function get_status():VideoStatus
    {
        return destroyed ? Stopped : backend.getStatus();
    }

    private function get_position():Float
    {
        return destroyed ? 0 : backend.getPosition();
    }

    private function get_duration():Float
    {
        return destroyed ? 0 : backend.getDuration();
    }

    private function get_info():Null<VideoInfo>
    {
        return destroyed ? null : backend.getInfo();
    }

    private function get_volume():Float
    {
        return destroyed ? 0 : backend.getVolume();
    }

    private function set_volume(value:Float):Float
    {
        if (destroyed)
            return 0;

        if (value < 0)
            value = 0;
        else if (value > 1)
            value = 1;

        backend.setVolume(value);
        return value;
    }
}
