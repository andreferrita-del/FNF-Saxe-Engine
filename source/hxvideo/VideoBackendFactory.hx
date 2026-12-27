package hxvideo;

class VideoBackendFactory
{
    static var creator:Void->VideoBackend = null;

    public static function register(
        factory:Void->VideoBackend
    ):Void
    {
        creator = factory;
    }

    public static function create():Null<VideoBackend>
    {
        if (creator == null)
        {
            trace("[HxVideo] No native backend registered.");
            return null;
        }

        return creator();
    }

    public static function isAvailable():Bool
    {
        return creator != null;
    }
}
