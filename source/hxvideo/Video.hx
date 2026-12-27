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
        return !destroyed && path != null && path.length > 0
            && backend.open(path);
    }

    public function play():Bool
    {
        return !destroyed && backend.play();
    }

    public function pause():Void
    {
        if (!destroyed) backend.pause();
    }

    public function stop():Void
    {
        if (!destroyed) backend.stop();
    }

    public function seek(position:Float):Bool
    {
        return !destroyed && position >= 0 && backend.seek(position);
    }

    public function update():Void
    {
        if (!destroyed) backend.update();
    }

    public function destroy():Void
    {
        if (destroyed) return;

        destroyed = true;
        backend.dispose();
        backend = null;
    }

    function get_status():VideoStatus
    {
        return destroyed ? Stopped : backend.getStatus();
    }

    function get_position():Float
    {
        return destroyed ? 0 : backend.getPosition();
    }

    function get_duration():Float
    {
        return destroyed ? 0 : backend.getDuration();
    }

    function get_info():Null<VideoInfo>
    {
        return destroyed ? null : backend.getInfo();
    }

    function get_volume():Float
    {
        return destroyed ? 0 : backend.getVolume();
    }

    function set_volume(value:Float):Float
    {
        if (destroyed) return 0;

        value = Math.max(0, Math.min(1, value));
        backend.setVolume(value);
        return value;
    }
}
