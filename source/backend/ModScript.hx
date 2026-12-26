
package backend;

#if cpp
import llua.Lua;
import llua.LuaL;
import llua.State;
import llua.Convert;
import llua.Lua.Lua_helper;

import flixel.tweens.FlxTween;
import flixel.tweens.FlxEase;
#end

class ModScript
{
    #if cpp
    public var vm:State;
    #else
    public var vm:Dynamic;
    #end

    public var path:String = "";
    public var loaded:Bool = false;
    public var api:Dynamic;

    static var nextID:Int = 0;

    var callbackPrefix:String = "";

    #if cpp
    var activeTweens:Map<String, FlxTween> = new Map();
    #end

    public function new()
    {
        vm = null;
        api = null;
    }

    // ============================================================
    // LOAD
    // ============================================================

    public function load(file:String, gameAPI:Dynamic):Bool
    {
        destroy();

        path = file;
        api = gameAPI;
        loaded = false;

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

            registerAPI();
            registerTweenAPI();

            var status = LuaL.dofile(vm, file);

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

            // onCreate é chamado pelo ModScriptManager.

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

    // ============================================================
    // LUA API
    // ============================================================

    #if cpp

    function registerAPI():Void
    {
        var getName = callbackPrefix + "_get";
        var setName = callbackPrefix + "_set";
        var callName = callbackPrefix + "_call";

        var getter:Dynamic = Reflect.makeVarArgs(
            function(args:Array<Dynamic>):Dynamic
            {
                var propertyPath = args.length > 0
                    ? Std.string(args[0])
                    : "";

                return getPropertyMarker(propertyPath);
            }
        );

        var setter:Dynamic = Reflect.makeVarArgs(
            function(args:Array<Dynamic>):Dynamic
            {
                if (args.length < 2)
                    return "@NIL";

                setPropertyValue(
                    Std.string(args[0]),
                    args[1]
                );

                return true;
            }
        );

        var methodCaller:Dynamic = Reflect.makeVarArgs(
            function(args:Array<Dynamic>):Dynamic
            {
                if (args.length < 1)
                    return "@NIL";

                var methodPath = Std.string(args[0]);
                var methodArguments = args.slice(1);

                var result = callAPI(
                    methodPath,
                    methodArguments
                );

                return result == null ? "@NIL" : result;
            }
        );

        Lua.register(vm, getName, getter);
        Lua.register(vm, setName, setter);
        Lua.register(vm, callName, methodCaller);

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

            "            if value == '@NIL' then\n" +
            "                return nil\n" +
            "            end\n" +

            "            if type(value) == 'string' and " +
            "string.sub(value, 1, 3) == '@O:' then\n" +
            "                return createProxy(string.sub(value, 4))\n" +
            "            end\n" +

            "            if type(value) == 'string' and " +
            "string.sub(value, 1, 3) == '@F:' then\n" +
            "                local methodPath = string.sub(value, 4)\n" +
            "                return function(...)\n" +
            "                    return callMethod(methodPath, ...)\n" +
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

            throw "Could not initialize SaxeLua: " + error;
        }

        Lua.settop(vm, 0);
    }

    // ============================================================
    // TWEEN API REGISTRATION
    // ============================================================

    function registerTweenAPI():Void
    {
        registerLuaFunction("doTweenX", function(args:Array<Dynamic>)
        {
            return tweenProperty("x", args);
        });

        registerLuaFunction("doTweenY", function(args:Array<Dynamic>)
        {
            return tweenProperty("y", args);
        });

        registerLuaFunction("doTweenAngle", function(args:Array<Dynamic>)
        {
            return tweenProperty("angle", args);
        });

        registerLuaFunction("doTweenAlpha", function(args:Array<Dynamic>)
        {
            return tweenProperty("alpha", args);
        });

        registerLuaFunction("doTweenZoom", function(args:Array<Dynamic>)
        {
            return tweenProperty("zoom", args);
        });

        registerLuaFunction("doTweenColor", function(args:Array<Dynamic>)
        {
            return tweenColor(args);
        });

        registerLuaFunction("cancelTween", function(args:Array<Dynamic>)
        {
            if (args.length > 0)
                cancelTween(Std.string(args[0]));

            return true;
        });
    }

    function registerLuaFunction(
        name:String,
        callback:Array<Dynamic>->Dynamic
    ):Void
    {
        var callbackName = callbackPrefix + "_" + name;

        var luaCallback:Dynamic = Reflect.makeVarArgs(
            function(args:Array<Dynamic>):Dynamic
            {
                if (!loaded && name != "doTweenX")
                    return false;

                try
                {
                    return callback(args);
                }
                catch (e:Dynamic)
                {
                    ModManager.addError(
                        "Tween API error (" + name + "): " +
                        Std.string(e)
                    );

                    return false;
                }
            }
        );

        Lua.register(vm, callbackName, luaCallback);

        var bootstrap =
            name + " = " + callbackName;

        var status = LuaL.dostring(vm, bootstrap);

        if (status != Lua.LUA_OK)
        {
            var error = Lua.tostring(vm, -1);

            Lua.settop(vm, 0);

            throw "Could not register " + name + ": " + error;
        }

        Lua.settop(vm, 0);
    }

    // ============================================================
    // TWEEN PROPERTY
    // ============================================================

    function tweenProperty(
        property:String,
        args:Array<Dynamic>
    ):Bool
    {
        if (args == null || args.length < 4)
            return false;

        var tag = Std.string(args[0]);
        var objectPath = Std.string(args[1]);

        var targetValue:Float = Std.parseFloat(
            Std.string(args[2])
        );

        var duration:Float = Std.parseFloat(
            Std.string(args[3])
        );

        var easeName = args.length > 4
            ? Std.string(args[4])
            : "linear";

        if (Math.isNaN(targetValue) || Math.isNaN(duration))
            return false;

        var target = resolvePath(objectPath);

        if (target == null)
        {
            ModManager.addError(
                "Tween target not found: " + objectPath
            );

            return false;
        }

        var properties:Dynamic = {};

        Reflect.setField(
            properties,
            property,
            targetValue
        );

        return startTween(
            tag,
            target,
            properties,
            duration,
            easeName
        );
    }

    // ============================================================
    // TWEEN COLOR
    // ============================================================

    function tweenColor(args:Array<Dynamic>):Bool
    {
        if (args == null || args.length < 4)
            return false;

        var tag = Std.string(args[0]);
        var objectPath = Std.string(args[1]);

        var colorText = Std.string(args[2]);

        var duration:Float = Std.parseFloat(
            Std.string(args[3])
        );

        var easeName = args.length > 4
            ? Std.string(args[4])
            : "linear";

        if (Math.isNaN(duration))
            return false;

        var target = resolvePath(objectPath);

        if (target == null)
        {
            ModManager.addError(
                "Tween color target not found: " + objectPath
            );

            return false;
        }

        if (!Reflect.hasField(target, "color"))
        {
            ModManager.addError(
                "Tween color target has no color property: " +
                objectPath
            );

            return false;
        }

        var color = parseColor(colorText);

        if (color == null)
            return false;

        var properties:Dynamic = {
            color: color
        };

        return startTween(
            tag,
            target,
            properties,
            duration,
            easeName
        );
    }

    function parseColor(value:String):Null<Int>
    {
        if (value == null)
            return null;

        value = StringTools.trim(value);

        if (StringTools.startsWith(value, "#"))
            value = value.substr(1);

        if (StringTools.startsWith(value, "0x"))
            value = value.substr(2);

        var parsed = Std.parseInt("0x" + value);

        return parsed;
    }

    // ============================================================
    // CREATE TWEEN
    // ============================================================

    function startTween(
        tag:String,
        target:Dynamic,
        properties:Dynamic,
        duration:Float,
        easeName:String
    ):Bool
    {
        if (!loaded || target == null)
            return false;

        if (tag == null || tag == "")
            return false;

        if (duration < 0)
            return false;

        cancelTween(tag);

        var ease:Dynamic = Reflect.field(
            FlxEase,
            easeName
        );

        if (ease == null || !Reflect.isFunction(ease))
            ease = FlxEase.linear;

        try
        {
            var tween = FlxTween.tween(
                target,
                properties,
                duration,
                {
                    ease: ease,

                    onComplete: function(_)
                    {
                        activeTweens.remove(tag);

                        if (loaded)
                            call("onTweenCompleted", [tag]);
                    }
                }
            );

            if (tween != null)
                activeTweens.set(tag, tween);

            return tween != null;
        }
        catch (e:Dynamic)
        {
            ModManager.addError(
                "Could not create tween '" + tag + "': " +
                Std.string(e)
            );

            return false;
        }
    }

    // ============================================================
    // CANCEL TWEEN
    // ============================================================

    public function cancelTween(tag:String):Void
    {
        if (tag == null || tag == "")
            return;

        var tween = activeTweens.get(tag);

        if (tween != null)
        {
            tween.cancel();
            activeTweens.remove(tag);
        }
    }

    public function cancelAllTweens():Void
    {
        for (tag in activeTweens.keys())
        {
            var tween = activeTweens.get(tag);

            if (tween != null)
                tween.cancel();
        }

        activeTweens.clear();
    }

    #end

    // ============================================================
    // PROPERTY PATH
    // ============================================================

    #if cpp

    function normalizePath(propertyPath:String):String
    {
        if (propertyPath == null)
            return "";

        if (StringTools.startsWith(propertyPath, "Saxe."))
            return propertyPath.substr(5);

        if (StringTools.startsWith(propertyPath, "game."))
            return propertyPath.substr(5);

        if (StringTools.startsWith(propertyPath, "PlayState."))
            return propertyPath.substr(10);

        if (
            propertyPath == "Saxe" ||
            propertyPath == "game" ||
            propertyPath == "PlayState"
        )
            return "";

        return propertyPath;
    }

    function getPathPart(current:Dynamic, part:String):Dynamic
    {
        if (current == null)
            return null;

        if (current == api && part == "instance")
            return api;

        if (Std.isOfType(current, Array))
        {
            var index = Std.parseInt(part);

            if (index != null)
            {
                var array:Array<Dynamic> = cast current;

                if (index < 0 || index >= array.length)
                    return null;

                return array[index];
            }
        }

        return Reflect.getProperty(current, part);
    }

    function resolvePath(propertyPath:String):Dynamic
    {
        if (api == null)
            return null;

        propertyPath = normalizePath(propertyPath);

        if (propertyPath == "")
            return api;

        var parts = propertyPath.split(".");
        var current:Dynamic = api;

        for (part in parts)
        {
            current = getPathPart(current, part);

            if (current == null)
                return null;
        }

        return current;
    }

    function resolveParent(propertyPath:String):Dynamic
    {
        if (api == null)
            return null;

        propertyPath = normalizePath(propertyPath);

        var parts = propertyPath.split(".");

        if (parts.length < 2)
            return null;

        var current:Dynamic = api;

        for (i in 0...(parts.length - 1))
        {
            current = getPathPart(current, parts[i]);

            if (current == null)
                return null;
        }

        return current;
    }

    // ============================================================
    // GET PROPERTY
    // ============================================================

    function getPropertyMarker(propertyPath:String):Dynamic
    {
        var value = resolvePath(propertyPath);

        if (value == null)
            return "@NIL";

        if (Reflect.isFunction(value))
            return "@F:" + normalizePath(propertyPath);

        if (Std.isOfType(value, String))
            return value;

        switch (Type.typeof(value))
        {
            case TBool, TInt, TFloat:
                return value;

            case TEnum(_):
                return Std.string(value);

            default:
                return "@O:" + normalizePath(propertyPath);
        }
    }

    // ============================================================
    // SET PROPERTY
    // ============================================================

    function setPropertyValue(
        propertyPath:String,
        value:Dynamic
    ):Void
    {
        propertyPath = normalizePath(propertyPath);

        var parent = resolveParent(propertyPath);

        if (parent == null)
            return;

        var parts = propertyPath.split(".");
        var fieldName = parts[parts.length - 1];

        if (Std.isOfType(parent, Array))
        {
            var index = Std.parseInt(fieldName);

            if (index != null)
            {
                var array:Array<Dynamic> = cast parent;

                if (index >= 0 && index < array.length)
                    array[index] = value;

                return;
            }
        }

        var oldValue = Reflect.getProperty(
            parent,
            fieldName
        );

        if (
            Std.isOfType(oldValue, Int) &&
            Std.isOfType(value, Float)
        )
        {
            value = Std.int(value);
        }

        Reflect.setProperty(
            parent,
            fieldName,
            value
        );
    }

    // ============================================================
    // CALL HAXE METHOD
    // ============================================================

    function callAPI(
        methodPath:String,
        arguments:Array<Dynamic>
    ):Dynamic
    {
        methodPath = normalizePath(methodPath);

        var parent = resolveParent(methodPath);

        if (parent == null)
            return null;

        var parts = methodPath.split(".");
        var methodName = parts[parts.length - 1];

        var method = Reflect.getProperty(
            parent,
            methodName
        );

        if (method == null || !Reflect.isFunction(method))
            return null;

        if (arguments == null)
            arguments = [];

        return Reflect.callMethod(
            parent,
            method,
            arguments
        );
    }

    #end

    // ============================================================
    // GENERIC LUA CALLBACK
    // ============================================================

    public function call(
        name:String,
        args:Array<Dynamic> = null
    ):Void
    {
        if (!loaded || vm == null || name == null || name == "")
            return;

        #if cpp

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

        #end
    }

    // ============================================================
    // LIFECYCLE CALLBACKS
    // ============================================================

    public function onCreate():Void
    {
        call("onCreate");
    }

    public function onCreatePost():Void
    {
        call("onCreatePost");
    }

    public function onUpdate(elapsed:Float):Void
    {
        call("onUpdate", [elapsed]);
    }

    public function onUpdatePost(elapsed:Float):Void
    {
        call("onUpdatePost", [elapsed]);
    }

    public function onDestroy():Void
    {
        call("onDestroy");
    }

    // ============================================================
    // SONG CALLBACKS
    // ============================================================

    public function onSongStart():Void
    {
        call("onSongStart");
    }

    public function onEndSong():Void
    {
        call("onEndSong");
    }

    public function onBeatHit():Void
    {
        call("onBeatHit");
    }

    public function onStepHit():Void
    {
        call("onStepHit");
    }

    // ============================================================
    // NOTE CALLBACKS
    // ============================================================

    public function goodNoteHit(
        id:Int,
        direction:Int,
        noteType:String,
        isSustainNote:Bool
    ):Void
    {
        call("goodNoteHit", [
            id,
            direction,
            noteType,
            isSustainNote
        ]);
    }

    public function playerNoteHit(
        id:Int,
        direction:Int,
        noteType:String,
        isSustainNote:Bool
    ):Void
    {
        call("playerNoteHit", [
            id,
            direction,
            noteType,
            isSustainNote
        ]);
    }

    public function opponentNoteHit(
        id:Int,
        direction:Int,
        noteType:String,
        isSustainNote:Bool
    ):Void
    {
        call("opponentNoteHit", [
            id,
            direction,
            noteType,
            isSustainNote
        ]);
    }

    public function noteMiss(
        id:Int,
        direction:Int,
        noteType:String,
        isSustainNote:Bool
    ):Void
    {
        call("noteMiss", [
            id,
            direction,
            noteType,
            isSustainNote
        ]);
    }

    public function noteMissPress(direction:Int):Void
    {
        call("noteMissPress", [direction]);
    }

    public function noteSpawn(id:Int):Void
    {
        call("noteSpawn", [id]);
    }

    // ============================================================
    // CAMERA CALLBACKS
    // ============================================================

    public function onMoveCamera(focus:String):Void
    {
        call("onMoveCamera", [focus]);
    }

    public function onCameraMove():Void
    {
        call("onCameraMove");
    }

    // ============================================================
    // EVENT CALLBACKS
    // ============================================================

    public function onEvent(
        eventName:String,
        value1:String,
        value2:String
    ):Void
    {
        call("onEvent", [
            eventName,
            value1,
            value2
        ]);
    }

    public function onEventPushed(
        eventName:String,
        value1:String,
        value2:String
    ):Void
    {
        call("onEventPushed", [
            eventName,
            value1,
            value2
        ]);
    }

    // ============================================================
    // CHARACTER CALLBACKS
    // ============================================================

    public function onCharacterAnim(
        character:String,
        animation:String
    ):Void
    {
        call("onCharacterAnim", [
            character,
            animation
        ]);
    }

    public function onCharacterDance(character:String):Void
    {
        call("onCharacterDance", [character]);
    }

    // ============================================================
    // INPUT CALLBACKS
    // ============================================================

    public function onKeyPress(key:String):Void
    {
        call("onKeyPress", [key]);
    }

    public function onKeyRelease(key:String):Void
    {
        call("onKeyRelease", [key]);
    }

    public function onKeyJustPressed(key:String):Void
    {
        call("onKeyJustPressed", [key]);
    }

    // ============================================================
    // CUSTOM CALLBACK
    // ============================================================

    public function callCustom(
        callback:String,
        args:Array<Dynamic> = null
    ):Void
    {
        call(callback, args);
    }

    // ============================================================
    // DESTROY
    // ============================================================

    public function destroy():Void
    {
        loaded = false;

        #if cpp

        cancelAllTweens();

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

                var tweenFunctions = [
                    "doTweenX",
                    "doTweenY",
                    "doTweenAngle",
                    "doTweenAlpha",
                    "doTweenZoom",
                    "doTweenColor",
                    "cancelTween"
                ];

                for (name in tweenFunctions)
                {
                    Lua_helper.remove_callback(
                        vm,
                        callbackPrefix + "_" + name
                    );
                }
            }

            Lua.close(vm);
            vm = null;
        }

        #end

        callbackPrefix = "";
        api = null;
    }
}
