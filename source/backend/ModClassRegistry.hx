package backend;

import haxe.ds.StringMap;

@:build(backend.macros.ModClassRegistryMacro.build())
class ModClassRegistry
{
    public static var paths:Array<String>;

    static var cache:StringMap<Dynamic> = new StringMap<Dynamic>();

    public static function resolve(path:String):Dynamic
    {
        if (cache.exists(path))
            return cache.get(path);

        var resolved:Dynamic = null;

        // Native Haxe classes.
        if (path == "Math")
            resolved = Math;
        else if (path == "Std")
            resolved = Std;
        else if (path == "String")
            resolved = String;
        else if (path == "Type")
            resolved = Type;
        else
        {
            resolved = Type.resolveClass(path);

            if (resolved == null)
                resolved = Type.resolveEnum(path);
        }

        if (resolved != null)
            cache.set(path, resolved);

        return resolved;
    }

    public static function registerAll(interp:hscript.Interp):Void
    {
        // Native Haxe classes.
        interp.variables.set("Math", Math);
        interp.variables.set("Std", Std);
        interp.variables.set("String", String);
        interp.variables.set("Type", Type);

        // Compiled project classes.
        for (path in paths)
        {
            var resolved = resolve(path);

            if (resolved == null)
                continue;

            var parts = path.split(".");
            var shortName = parts[parts.length - 1];

            interp.variables.set(shortName, resolved);
        }
    }
}
