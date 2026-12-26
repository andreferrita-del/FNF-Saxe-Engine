
package backend;

import llua.Lua;
import llua.LuaL;
import llua.State;
import llua.Convert;
import llua.Lua.Lua_helper;

#if sys
import sys.io.File;
#end

class ModScript
{
    public var vm:State;
    public var path:String = "";
    public var loaded:Bool = false;
    public var api:Dynamic;

    static var nextID:Int = 0;

    var callbackPrefix:String = "";

    public function new()
    {
        vm = null;
        api = null;
    }

    public function load(file:String, gameAPI:Dynamic):Bool
    {
        destroy();

        path = file;
        api = gameAPI;

        #if !cpp
        ModManager.addError(
            "SaxeLua requires the C++ target: " + file
        );
        return false;
        #else

        try
        {
            vm = LuaL.newstate();

            if (vm == null)
            {
                ModManager.addError(
                    "Could not create LuaJIT state: " + file
                );
                return false;
            }

            LuaL.openlibs(vm);
            Lua.init_callbacks(vm);

            callbackPrefix = "__saxelua_" + nextID++;
            
            registerBridge();

            var source = File.getContent(file);

            var status = LuaL.dostring(
                vm,
                source
            );

            if (status != Lua.LUA_OK)
            {
                var error = Lua.tostring(vm, -1);

                ModManager.addError(
                    "Lua script error (" + file + "): " + error
                );

                Lua.settop(vm, 0);
                destroy();

                return false;
            }

            Lua.settop(vm, 0);

            loaded = true;

            trace("[SaxeLua] Loaded: " + file);

            return true;
        }
        catch (e:Dynamic)
        {
            ModManager.addError(
                "Lua loading error (" + file + "): " +
                Std.string(e)
            );

            destroy();
            return false;
        }

        #end
    }

    function registerBridge():Void
    {
        var getName = callbackPrefix + "_get";
        var setName = callbackPrefix + "_set";
        var callName = callbackPrefix + "_call";

        Lua.register(
            vm,
            getName,
            function(propertyPath:String):Dynamic
            {
                return getPropertyMarker(propertyPath);
            }
        );

        Lua.register(
            vm,
            setName,
            function(propertyPath:String, value:Dynamic):Dynamic
            {
                setPropertyValue(propertyPath, value);
                return true;
            }
        );

        Lua.register(
            vm,
            callName,
            function(methodPath:String, arguments:Array<Dynamic>):Dynamic
            {
                return callAPI(methodPath, arguments);
            }
        );

        var bootstrap =
            "local getProperty = " + getName + "\n" +
            "local setProperty = " + setName + "\n" +
            "local callMethod = " + callName + "\n" +

            "local function createProxy(path)\n" +
            "    local proxy = {}\n" +

            "    return setmetatable(proxy, {\n" +

            "        __index = function(_, key)\n" +
            "            local fullPath = path == '' and tostring(key) " +
            "or path .. '.' .. tostring(key)\n" +

            "            local value = getProperty(fullPath)\n" +

            "            if type(value) == 'string' and " +
            "string.sub(value, 1, 2) == '@O' then\n" +
            "                return createProxy(string.sub(value, 3))\n" +
            "            end\n" +

            "            if type(value) == 'string' and " +
            "string.sub(value, 1, 2) == '@F' then\n" +
            "                local methodPath = string.sub(value, 3)\n" +
            "                return function(...)\n" +
            "                    return callMethod(methodPath, {...})\n" +
            "                end\n" +
            "            end\n" +

            "            return value\n" +
            "        end,\n" +

            "        __newindex = function(_, key, value)\n" +
            "            local fullPath = path == '' and tostring(key) " +
            "or path .. '.' .. tostring(key)\n" +

            "            setProperty(fullPath, value)\n" +
            "        end\n" +

            "    })\n" +
            "end\n" +

            "Saxe = createProxy('')\n" +
            "game = createProxy('')\n" +
            "PlayState = createProxy('')\n";

        var status = LuaL.dostring(vm, bootstrap);

        if (status != Lua.LUA_OK)
        {
            var error = Lua.tostring(vm, -1);
            Lua.settop(vm, 0);

            throw "Could not initialize SaxeLua API: " + error;
        }

        Lua.settop(vm, 0);
    }

    function resolvePath(propertyPath:String):Dynamic
    {
        if (api == null || propertyPath == null || propertyPath.length == 0)
            return null;

        var parts = propertyPath.split(".");
        var current:Dynamic = api;

        for (part in parts)
        {
            if (current == null)
                return null;

            current = Reflect.getProperty(current, part);
        }

        return current;
    }

    function resolveParent(propertyPath:String):Dynamic
    {
        if (api == null || propertyPath == null)
            return null;

        var parts = propertyPath.split(".");

        if (parts.length < 2)
            return null;

        var current:Dynamic = api;

        for (i in 0...(parts.length - 1))
        {
            if (current == null)
                return null;

            current = Reflect.getProperty(current, parts[i]);
        }

        return current;
    }

    function getPropertyMarker(propertyPath:String):Dynamic
    {
        var value = resolvePath(propertyPath);

        if (value == null)
            return null;

        if (Reflect.isFunction(value))
            return "@F" + propertyPath;

        switch (Type.typeof(value))
        {
            case TBool, TInt, TFloat, TNull:
                return value;

            case TClass(String):
                return value;

            default:
                return "@O" + propertyPath;
        }
    }

    function setPropertyValue(
        propertyPath:String,
        value:Dynamic
    ):Void
    {
        var parent = resolveParent(propertyPath);

        if (parent == null)
            return;

        var parts = propertyPath.split(".");
        var fieldName = parts[parts.length - 1];

        Reflect.setProperty(parent, fieldName, value);
    }

    function callAPI(
        methodPath:String,
        arguments:Array<Dynamic>
    ):Dynamic
    {
        var parent = resolveParent(methodPath);

        if (parent == null)
            return null;

        var parts = methodPath.split(".");
        var methodName = parts[parts.length - 1];

        var method = Reflect.getProperty(parent, methodName);

        if (method == null || !Reflect.isFunction(method))
            return null;

        if (arguments == null)
            arguments = [];

        return Reflect.callMethod(parent, method, arguments);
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
            Lua.settop(vm, 0);

            Lua.getglobal(vm, name);

            if (Lua.type(vm, -1) != Lua.LUA_TFUNCTION)
            {
                Lua.settop(vm, 0);
                return;
            }

            if (args == null)
                args = [];

            for (argument in args)
            {
                if (!Convert.toLua(vm, argument))
                    Lua.pushnil(vm);
            }

            var status = Lua.pcall(
                vm,
                args.length,
                0,
                0
            );

            if (status != Lua.LUA_OK)
            {
                var error = Lua.tostring(vm, -1);

                ModManager.addError(
                    "Lua callback error: " + name +
                    " (" + path + "): " + error
                );
            }

            Lua.settop(vm, 0);
        }
        catch (e:Dynamic)
        {
            ModManager.addError(
                "Lua callback error: " + name +
                " (" + path + "): " + Std.string(e)
            );

            if (vm != null)
                Lua.settop(vm, 0);
        }
    }

    public function destroy():Void
    {
        loaded = false;

        if (vm != null)
        {
            if (callbackPrefix != "")
            {
                Lua_helper.remove_callback(
                    vm,
                    callbackPrefix + "_get"
                );

                Lua_helper.remove_callback(
                    vm,
                    callbackPrefix + "_set"
                );

                Lua_helper.remove_callback(
                    vm,
                    callbackPrefix + "_call"
                );
            }

            Lua.close(vm);
            vm = null;
        }

        callbackPrefix = "";
        api = null;
    }
}
