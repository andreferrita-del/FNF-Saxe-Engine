package hxvideo;

class Video
{
    private var backend:Null<VideoBackend>;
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
        return !destroyed
            && backend != null
            && path != null
            && path.length > 0
            && backend.open(path);
    }

    public function play():Bool
    {
        return !destroyed && backend != null && backend.play();
    }

    public function pause():Void
    {
        if (!destroyed && backend != null)
            backend.pause();
    }

    public function stop():Void
    {
        if (!destroyed && backend != null)
            backend.stop();
    }

    public function seek(position:Float):Bool
    {
        if (destroyed || backend == null || position < 0)
            return false;

        return backend.seek(position);
    }

    public function update():Void
    {
        if (!destroyed && backend != null)
            backend.update();
    }

    public function readFrame():Null<VideoFrame>
    {
        if (destroyed || backend == null)
            return null;

        return backend.readFrame();
    }

    public function destroy():Void
    {
        if (destroyed)
            return;

        destroyed = true;

        if (backend != null)
        {
            backend.dispose();
            backend = null;
        }
    }

    private function get_status():VideoStatus
    {
        return destroyed || backend == null
            ? Stopped
            : backend.getStatus();
    }

    private function get_position():Float
    {
        return destroyed || backend == null
            ? 0
            : backend.getPosition();
    }

    private function get_duration():Float
    {
        return destroyed || backend == null
            ? 0
            : backend.getDuration();
    }

    private function get_info():Null<VideoInfo>
    {
        return destroyed || backend == null
            ? null
            : backend.getInfo();
    }

    private function get_volume():Float
    {
        return destroyed || backend == null
            ? 0
            : backend.getVolume();
    }

    private function set_volume(value:Float):Float
    {
        if (destroyed || backend == null)
            return 0;

        value = Math.max(0, Math.min(1, value));
        backend.setVolume(value);

        return value;
    }
}
