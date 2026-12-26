package backend;

@:build(backend.macros.ModClassRegistryMacro.build())
class ModClassRegistry
{
    public static function resolve(classPath:String):Dynamic
    {
        var classType:Dynamic = Type.resolveClass(classPath);

        if (classType != null)
            return classType;

        var enumType:Dynamic = Type.resolveEnum(classPath);

        if (enumType != null)
            return enumType;

        return null;
    }

    public static function contains(classPath:String):Bool
    {
        return paths.indexOf(classPath) != -1;
    }

    public static function getAll():Array<String>
    {
        return paths.copy();
    }

    public static function resolvePackage(packageName:String):Array<String>
    {
        var result:Array<String> = [];

        var prefix = packageName + ".";

        for (classPath in paths)
        {
            if (!StringTools.startsWith(classPath, prefix))
                continue;

            var remainder = classPath.substr(prefix.length);

            if (remainder.indexOf(".") != -1)
                continue;

            result.push(classPath);
        }

        return result;
    }
}
