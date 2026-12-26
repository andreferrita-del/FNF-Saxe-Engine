
package backend;

import hscript.Parser;
import hscript.Interp;

#if sys
import sys.io.File;
#end

class ModScript
{
    public var interp:Interp;
    public var path:String;

    public function new()
    {
        interp = new Interp();
        path = "";
    }

    public function load(file:String, api:Dynamic):Bool
    {
        #if sys
        path = file;

        try
        {
            var parser = new Parser();
            var program = parser.parseString(File.getContent(file));

            interp.variables.set("Saxe", api);

            interp.execute(program);

            trace("[Saxe] Loaded script: " + file);

            return true;
        }
        catch (e:Dynamic)
        {
            ModManager.addError(
                file + ": " + Std.string(e)
            );
        }
        #end

        return false;
    }

    public function call(
        name:String,
        args:Array<Dynamic> = null
    ):Void
    {
        try
        {
            var callback = interp.variables.get(name);

            if (callback == null || !Reflect.isFunction(callback))
                return;

            Reflect.callMethod(
                null,
                callback,
                args == null ? [] : args
            );
        }
        catch (e:Dynamic)
        {
            ModManager.addError(
                path + " [" + name + "]: " + Std.string(e)
            );
        }
    }
}
