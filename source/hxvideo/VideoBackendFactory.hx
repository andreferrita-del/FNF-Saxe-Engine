package hxvideo;

class VideoBackendFactory
{
    static var factory:Void->VideoBackend;

    public static function register(value:Void->VideoBackend):Void
    {
        factory = value;
    }

    public static function create():Null<VideoBackend>
    {
        if (factory == null)
        {
            trace("[HxVideo] Native backend is not registered.");
            return null;
        }

        return factory();
    }

    public static function isAvailable():Bool
    {
        return factory != null;
    }
}
