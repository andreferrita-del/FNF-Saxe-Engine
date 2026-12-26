
package backend;

class ModClassRegistry
{
    private static var cache:Map<String, Dynamic> = new Map();

    public static function resolve(classPath:String):Dynamic
    {
        if (classPath == null || classPath == "")
            return null;

        classPath = StringTools.trim(classPath);

        if (cache.exists(classPath))
            return cache.get(classPath);

        var resolved:Dynamic = null;

        try
        {
            resolved = Type.resolveClass(classPath);

            if (resolved == null)
                resolved = Type.resolveEnum(classPath);
        }
        catch (e:Dynamic)
        {
            resolved = null;
        }

        if (resolved != null)
            cache.set(classPath, resolved);

        return resolved;
    }

    public static function isAvailable(classPath:String):Bool
    {
        return resolve(classPath) != null;
    }

    public static function register(
        classPath:String,
        type:Dynamic
    ):Void
    {
        if (classPath == null || classPath == "")
            return;

        if (type == null)
            return;

        cache.set(classPath, type);
    }

    public static function clearCache():Void
    {
        cache = new Map();
    }

    public static function getRegisteredCount():Int
    {
        var count = 0;

        for (_ in cache.keys())
            count++;

        return count;
    }
}
