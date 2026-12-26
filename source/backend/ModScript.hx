
package backend;

import cpp.RawPointer;
import hxluajit.Lua;
import hxluajit.LuaL;
import hxluajit.Types;
import hxluajit.wrapper.LuaUtils;

import sys.io.File;

class ModScript
{
    public var vm:Null<RawPointer<Lua_State>>;
    public var path:String;
    public var loaded:Bool = false;
    public var api:Dynamic;

    public function new()
    {
        vm = null;
        path = "";
        api = null;
    }

    public function load(file:String, gameAPI:Dynamic):Bool
    {
        path = file;
        api = gameAPI;
        loaded = false;

        try
        {
            destroy();

            path = file;
            api = gameAPI;

            vm = LuaL.newstate();

            if (vm == null)
            {
                ModManager.addError(
                    "Could not create LuaJIT state: " + file
                );
                return false;
            }

            LuaL.openlibs(vm);

            var source:String = File.getContent(file);

            LuaUtils.doString(vm,
                "function __saxe_has_callback(name)\n" +
                "    return type(_G[name]) == 'function'\n" +
                "end\n"
            );

            LuaUtils.doString(vm, source);

            loaded = true;

            trace("[SaxeLua] Loaded: " + file);

            return true;
        }
        catch (e:Dynamic)
        {
            ModManager.addError(
                "Lua script error (" + file + "): " +
                Std.string(e)
            );

            destroy();
            return false;
        }
    }

    public function call(
        name:String,
        args:Array<Dynamic> = null
    ):Void
    {
        if (!loaded || vm == null)
            return;

        try
        {
            var result = LuaUtils.callFunctionByName(
                vm,
                "__saxe_has_callback",
                [name]
            );

            if (
                result == null ||
                result.length == 0 ||
                result[0] != true
            )
                return;

            LuaUtils.callFunctionByName(
                vm,
                name,
                args == null ? [] : args
            );
        }
        catch (e:Dynamic)
        {
            ModManager.addError(
                "Lua callback error: " + name +
                " (" + path + "): " +
                Std.string(e)
            );
        }
    }

    public function destroy():Void
    {
        loaded = false;

        if (vm != null)
        {
            Lua.close(vm);
            vm = null;
        }

        api = null;
    }
}
