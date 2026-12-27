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
            #if android
            AndroidVideoBackend.register();
            #end
        }

        if (factory == null)
        {
            trace("[HxVideo] Native backend is not registered.");
            return null;
        }

        return factory();
    }

    public static function isAvailable():Bool
    {
        #if android
        if (factory == null)
            AndroidVideoBackend.register();
        #end

        return factory != null;
    }
}
