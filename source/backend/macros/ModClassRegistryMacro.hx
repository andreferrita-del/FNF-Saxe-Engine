package backend.macros;

#if macro
import haxe.macro.Context;
import haxe.macro.Expr;

import sys.FileSystem;
import sys.io.File;
#end

class ModClassRegistryMacro
{
    #if macro

    static var found:Map<String, Bool> = [];

    public static function build():Array<Field>
    {
        var fields = Context.getBuildFields();
        var classPaths = Context.getClassPath();

        found = [];

        for (classPath in classPaths)
            scanDirectory(classPath);

        var paths:Array<String> = [];

        for (path in found.keys())
            paths.push(path);

        paths.sort(Reflect.compare);

        var expressions:Array<Expr> = [];

        for (path in paths)
            expressions.push(macro $v{path});

        var arrayExpression:Expr = {
            expr: EArrayDecl(expressions),
            pos: Context.currentPos()
        };

        fields.push({
            name: "paths",
            access: [APublic, AStatic],
            kind: FVar(macro:Array<String>, arrayExpression),
            pos: Context.currentPos()
        });

        return fields;
    }

    static function scanDirectory(directory:String):Void
    {
        if (!FileSystem.exists(directory))
            return;

        if (!FileSystem.isDirectory(directory))
            return;

        var entries:Array<String>;

        try
        {
            entries = FileSystem.readDirectory(directory);
        }
        catch (e:Dynamic)
        {
            return;
        }

        for (entry in entries)
        {
            if (entry == null || entry.length == 0)
                continue;

            if (StringTools.startsWith(entry, "."))
                continue;

            if (entry == "node_modules" || entry == ".git")
                continue;

            var fullPath = directory + "/" + entry;

            if (FileSystem.isDirectory(fullPath))
            {
                scanDirectory(fullPath);
                continue;
            }

            if (!StringTools.endsWith(entry, ".hx"))
                continue;

            registerModule(fullPath);
        }
    }

    static function registerModule(filePath:String):Void
    {
        var source:String;

        try
        {
            source = File.getContent(filePath);
        }
        catch (e:Dynamic)
        {
            return;
        }

        var packageName = "";

        var packageRegex = ~/package\s+([A-Za-z0-9_.]+)\s*;/;

        if (packageRegex.match(source))
            packageName = packageRegex.matched(1);

        var fileName = filePath.split("/").pop();

        if (fileName == null)
            return;

        var moduleName = fileName.substr(0, fileName.length - 3);

        if (moduleName.length == 0)
            return;

        var fullName = packageName.length > 0
            ? packageName + "." + moduleName
            : moduleName;

        found.set(fullName, true);
    }

    #end
}
