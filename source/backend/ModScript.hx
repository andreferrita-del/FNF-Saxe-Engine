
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

#if sys
import sys.FileSystem;
import sys.io.File;
#end

using StringTools;

class ModScript
{
    #if cpp
    public var vm:State;
    var activeTweens:Map<String, FlxTween> = new Map();
    #else
    public var vm:Dynamic;
    #end

    public var path:String = "";
    public var loaded:Bool = false;
    public var loading:Bool = false;
    public var api:Dynamic;

    public var customEventName:String = "";
    public var customEventValues:Array<String> = [];

    static var nextID:Int = 0;
    var callbackPrefix:String = "";

    public function new()
    {
        vm = null;
        api = null;
    }

    // ============================================================
    // LOAD CUSTOM EVENT JSON
    // ============================================================

    public function loadCustomEventJSON():Bool
    {
        #if sys
        if (path == null || path.length == 0)
            return false;

        var normalizedPath = path.replace("\\", "/");
        var slash = normalizedPath.lastIndexOf("/");

        var directory = slash >= 0
            ? normalizedPath.substr(0, slash + 1)
            : "";

        var fileName = slash >= 0
            ? normalizedPath.substr(slash + 1)
            : normalizedPath;

        var extension = fileName.lastIndexOf(".");

        if (extension >= 0)
            fileName = fileName.substr(0, extension);

        var jsonPath = directory + fileName + ".json";

        if (!FileSystem.exists(jsonPath))
            return false;

        try
        {
            var content = File.getContent(jsonPath);
            var data:Dynamic = haxe.Json.parse(content);

            if (data == null || !Reflect.hasField(data, "EventName"))
            {
                ModManager.addError(
                    "[SaxeEvents] Missing EventName: " + jsonPath
                );
                return false;
            }

            customEventName = Std.string(data.EventName);
            customEventValues = [];

            if (Reflect.hasField(data, "Values"))
            {
                var values:Dynamic = Reflect.field(data, "Values");

                if (Std.isOfType(values, Array))
                {
                    for (value in (cast values:Array<Dynamic>))
                        customEventValues.push(Std.string(value));
                }
            }

            if (customEventName.length == 0)
                return false;

            trace(
                "[SaxeEvents] Registered: " +
                customEventName +
                " (" + customEventValues.length + " values)"
            );

            return true;
        }
        catch (e:Dynamic)
        {
            ModManager.addError(
                "[SaxeEvents] JSON error (" +
                jsonPath + "): " + Std.string(e)
            );
            return false;
        }
        #else
        return false;
        #end
    }

    // ============================================================
    // LOAD LUA
    // ============================================================

    public function load(file:String, gameAPI:Dynamic):Bool
    {
        destroy();

        path = file;
        api = gameAPI;
        loaded = false;
        loading = false;

        loadCustomEventJSON();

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
            registerGroupAPI();
            registerTweenAPI();
            registerVideoAPI();

            // Allow Lua API calls during initial script execution.
            loading = true;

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

            loading = false;
            loaded = true;

            trace("[SaxeLua] Loaded: " + file);

            return true;
        }
        catch (e:Dynamic)
        {
            ModManager.addError(
                "Lua loading error (" + file + "): " + Std.string(e)
            );

            destroy();
            return false;
        }
        #end
    }

    // ============================================================
// STRUM GROUP API
// ============================================================

function getStrumGroupMember(
    groupName:String,
    index:Int
):Dynamic
{
    if (api == null || index < 0)
        return null;

    // Only expose the receptor groups.
    switch (groupName)
    {
        case "playerStrums",
             "opponentStrums",
             "strumLineNotes":

        default:
            return null;
    }

    var group = Reflect.getProperty(api, groupName);

    if (group == null)
        return null;

    var members:Dynamic = Reflect.getProperty(
        group,
        "members"
    );

    if (members == null || !Std.isOfType(members, Array))
        return null;

    var array:Array<Dynamic> = cast members;

    if (index >= array.length)
        return null;

    return array[index];
}

function registerGroupAPI():Void
{
    // --------------------------------------------------------
    // getPropertyFromGroup
    // --------------------------------------------------------

    registerLuaFunction(
        "getPropertyFromGroup",
        function(args:Array<Dynamic>):Dynamic
        {
            if (args == null || args.length < 3)
                return "@NIL";

            var groupName = Std.string(args[0]);
            var index = Std.parseInt(Std.string(args[1]));
            var property = Std.string(args[2]);

            if (index == null || property.length == 0)
                return "@NIL";

            var member = getStrumGroupMember(
                groupName,
                index
            );

            if (member == null)
                return "@NIL";

            var value = Reflect.getProperty(
                member,
                property
            );

            if (value == null)
                return "@NIL";

            if (Reflect.isFunction(value))
                return "@NIL";

            switch (Type.typeof(value))
            {
                case TBool, TInt, TFloat:
                    return value;

                case TEnum(_):
                    return Std.string(value);

                default:
                    if (Std.isOfType(value, String))
                        return value;

                    return "@NIL";
            }
        }
    );

    // --------------------------------------------------------
    // setPropertyFromGroup
    // --------------------------------------------------------

    registerLuaFunction(
        "setPropertyFromGroup",
        function(args:Array<Dynamic>):Dynamic
        {
            if (args == null || args.length < 4)
                return false;

            var groupName = Std.string(args[0]);
            var index = Std.parseInt(Std.string(args[1]));
            var property = Std.string(args[2]);
            var value = args[3];

            if (
                index == null ||
                property.length == 0 ||
                value == null
            )
                return false;

            var member = getStrumGroupMember(
                groupName,
                index
            );

            if (member == null)
                return false;

            if (!Reflect.hasField(member, property))
            {
                // Haxe properties can also be exposed through accessors.
                var current = Reflect.getProperty(
                    member,
                    property
                );

                if (current == null)
                    return false;
            }

            Reflect.setProperty(
                member,
                property,
                value
            );

            return true;
        }
    );
}

    // ============================================================
    // API PROXY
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

                var result = callAPI(
                    Std.string(args[0]),
                    args.slice(1)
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
            " local proxy = {}\n" +
            " return setmetatable(proxy, {\n" +
            "  __index = function(_, key)\n" +
            "   local fullPath = path == '' and tostring(key) or path .. '.' .. tostring(key)\n" +
            "   local value = getProperty(fullPath)\n" +
            "   if value == '@NIL' then return nil end\n" +
            "   if type(value) == 'string' and string.sub(value,1,3) == '@O:' then return createProxy(string.sub(value,4)) end\n" +
            "   if type(value) == 'string' and string.sub(value,1,3) == '@F:' then\n" +
            "    local methodPath = string.sub(value,4)\n" +
            "    return function(...) return callMethod(methodPath, ...) end\n" +
            "   end\n" +
            "   return value\n" +
            "  end,\n" +
            "  __newindex = function(_, key, value)\n" +
            "   local fullPath = path == '' and tostring(key) or path .. '.' .. tostring(key)\n" +
            "   setProperty(fullPath, value)\n" +
            "  end\n" +
            " })\n" +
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
    // LUA FUNCTION REGISTRATION
    // ============================================================

    function registerLuaFunction(
        name:String,
        callback:Array<Dynamic>->Dynamic
    ):Void
    {
        var callbackName = callbackPrefix + "_" + name;

        var luaCallback:Dynamic = Reflect.makeVarArgs(
            function(args:Array<Dynamic>):Dynamic
            {
                if (!loaded && !loading)
                    return false;

                try
                {
                    return callback(args);
                }
                catch (e:Dynamic)
                {
                    ModManager.addError(
                        "Lua API error (" + name + "): " +
                        Std.string(e)
                    );

                    return false;
                }
            }
        );

        Lua.register(vm, callbackName, luaCallback);

        var status = LuaL.dostring(
            vm,
            name + " = " + callbackName
        );

        if (status != Lua.LUA_OK)
        {
            var error = Lua.tostring(vm, -1);
            Lua.settop(vm, 0);

            throw "Could not register " + name + ": " + error;
        }

        Lua.settop(vm, 0);
    }

    // ============================================================
    // TWEEN API
    // ============================================================

    function registerTweenAPI():Void
    {
        registerLuaFunction(
            "doTweenX",
            args -> tweenProperty("x", args)
        );

        registerLuaFunction(
            "doTweenY",
            args -> tweenProperty("y", args)
        );

        registerLuaFunction(
            "doTweenAngle",
            args -> tweenProperty("angle", args)
        );

        registerLuaFunction(
            "doTweenAlpha",
            args -> tweenProperty("alpha", args)
        );

        registerLuaFunction(
            "doTweenZoom",
            args -> tweenProperty("zoom", args)
        );

        registerLuaFunction(
            "doTweenColor",
            args -> tweenColor(args)
        );

        registerLuaFunction(
            "cancelTween",
            function(args:Array<Dynamic>)
            {
                if (args.length > 0)
                    cancelTween(Std.string(args[0]));

                return true;
            }
        );
    }

    function tweenProperty(
        property:String,
        args:Array<Dynamic>
    ):Bool
    {
        if (args == null || args.length < 4)
            return false;

        var tag = Std.string(args[0]);
        var target = resolvePath(Std.string(args[1]));
        var value = Std.parseFloat(Std.string(args[2]));
        var duration = Std.parseFloat(Std.string(args[3]));

        var easeName = args.length > 4
            ? Std.string(args[4])
            : "linear";

        if (
            target == null ||
            Math.isNaN(value) ||
            Math.isNaN(duration)
        )
            return false;

        var properties:Dynamic = {};
        Reflect.setField(properties, property, value);

        return startTween(
            tag,
            target,
            properties,
            duration,
            easeName
        );
    }

    function tweenColor(args:Array<Dynamic>):Bool
    {
        if (args == null || args.length < 4)
            return false;

        var target = resolvePath(Std.string(args[1]));
        var duration = Std.parseFloat(Std.string(args[3]));

        if (target == null || Math.isNaN(duration))
            return false;

        var colorText = StringTools.trim(
            Std.string(args[2])
        );

        colorText = colorText.replace("#", "");
        colorText = colorText.replace("0x", "");

        var color = Std.parseInt("0x" + colorText);

        if (color == null)
            return false;

        return startTween(
            Std.string(args[0]),
            target,
            {color: color},
            duration,
            args.length > 4
                ? Std.string(args[4])
                : "linear"
        );
    }

    function startTween(
        tag:String,
        target:Dynamic,
        properties:Dynamic,
        duration:Float,
        easeName:String
    ):Bool
    {
        if (
            (!loaded && !loading) ||
            target == null ||
            tag == "" ||
            duration < 0
        )
            return false;

        cancelTween(tag);

        var ease:Dynamic = Reflect.field(
            FlxEase,
            easeName
        );

        if (ease == null || !Reflect.isFunction(ease))
            ease = FlxEase.linear;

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

    public function cancelTween(tag:String):Void
    {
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

    // ============================================================
    // VIDEO API - HxVideo
    // ============================================================

    function registerVideoAPI():Void
    {
        registerLuaFunction(
            "playVideo",
            function(args:Array<Dynamic>)
            {
                if (args.length < 1)
                    return false;

                var file = Std.string(args[0]);

                var camera = args.length > 1
                    ? Std.string(args[1])
                    : "game";

                return ModVideo.play(
                    api,
                    path,
                    file,
                    camera
                );
            }
        );

        registerLuaFunction(
            "pauseVideo",
            function(args:Array<Dynamic>)
            {
                ModVideo.pause();
                return true;
            }
        );

        registerLuaFunction(
            "resumeVideo",
            function(args:Array<Dynamic>)
            {
                ModVideo.resume();
                return true;
            }
        );

        registerLuaFunction(
            "stopVideo",
            function(args:Array<Dynamic>)
            {
                ModVideo.stop();
                return true;
            }
        );

        registerLuaFunction(
            "setVideoCamera",
            function(args:Array<Dynamic>)
            {
                if (args.length < 1)
                    return false;

                ModVideo.setCamera(
                    Std.string(args[0])
                );

                return true;
            }
        );

        registerLuaFunction(
            "setVideoVolume",
            function(args:Array<Dynamic>)
            {
                if (args.length < 1)
                    return false;

                var volume = Std.parseFloat(
                    Std.string(args[0])
                );

                if (Math.isNaN(volume))
                    return false;

                ModVideo.setVolume(volume);
                return true;
            }
        );

        registerLuaFunction(
            "setVideoPosition",
            function(args:Array<Dynamic>)
            {
                if (args.length < 1)
                    return false;

                var position = Std.parseFloat(
                    Std.string(args[0])
                );

                if (Math.isNaN(position))
                    return false;

                ModVideo.setPosition(position);
                return true;
            }
        );

        registerLuaFunction(
            "getVideoPosition",
            function(args:Array<Dynamic>)
            {
                return ModVideo.getPosition();
            }
        );

        registerLuaFunction(
            "isVideoPlaying",
            function(args:Array<Dynamic>)
            {
                return ModVideo.isPlaying();
            }
        );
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

        if (propertyPath.startsWith("Saxe."))
            return propertyPath.substr(5);

        if (propertyPath.startsWith("game."))
            return propertyPath.substr(5);

        if (propertyPath.startsWith("PlayState."))
            return propertyPath.substr(10);

        if (
            propertyPath == "Saxe" ||
            propertyPath == "game" ||
            propertyPath == "PlayState"
        )
            return "";

        return propertyPath;
    }

    function getPathPart(
        current:Dynamic,
        part:String
    ):Dynamic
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

        var current:Dynamic = api;

        for (part in propertyPath.split("."))
        {
            current = getPathPart(current, part);

            if (current == null)
                return null;
        }

        return current;
    }

    function resolveParent(propertyPath:String):Dynamic
    {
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
        var field = parts[parts.length - 1];

        Reflect.setProperty(parent, field, value);
    }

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

        return Reflect.callMethod(
            parent,
            method,
            arguments == null ? [] : arguments
        );
    }

    #end

    // ============================================================
    // LUA CALLBACK EXECUTION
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
                ModManager.addError(
                    "Lua callback error: " + name +
                    " (" + path + "): " +
                    Lua.tostring(vm, -1)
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
    // EVENTS
    // ============================================================

    public function onCustomEvent(
        eventName:String,
        value1:String,
        value2:String,
        strumTime:Float = 0
    ):Void
    {
        if (customEventName == "" || eventName != customEventName)
            return;

        call("onCustomEvent", [
            eventName,
            value1,
            value2,
            strumTime
        ]);
    }

    // ============================================================
    // LIFECYCLE
    // ============================================================

    public function onCreate():Void
        call("onCreate");

    public function onCreatePost():Void
        call("onCreatePost");

    public function onUpdate(elapsed:Float):Void
        call("onUpdate", [elapsed]);

    public function onUpdatePost(elapsed:Float):Void
        call("onUpdatePost", [elapsed]);

    public function onDestroy():Void
        call("onDestroy");

    public function onSongStart():Void
        call("onSongStart");

    public function onEndSong():Void
        call("onEndSong");

    public function onBeatHit():Void
        call("onBeatHit");

    public function onStepHit():Void
        call("onStepHit");

    public function goodNoteHit(
        id:Int,
        direction:Int,
        noteType:String,
        isSustainNote:Bool
    ):Void
        call("goodNoteHit", [
            id,
            direction,
            noteType,
            isSustainNote
        ]);

    public function playerNoteHit(
        id:Int,
        direction:Int,
        noteType:String,
        isSustainNote:Bool
    ):Void
        call("playerNoteHit", [
            id,
            direction,
            noteType,
            isSustainNote
        ]);

    public function opponentNoteHit(
        id:Int,
        direction:Int,
        noteType:String,
        isSustainNote:Bool
    ):Void
        call("opponentNoteHit", [
            id,
            direction,
            noteType,
            isSustainNote
        ]);

    public function noteMiss(
        id:Int,
        direction:Int,
        noteType:String,
        isSustainNote:Bool
    ):Void
        call("noteMiss", [
            id,
            direction,
            noteType,
            isSustainNote
        ]);

    public function noteMissPress(direction:Int):Void
        call("noteMissPress", [direction]);

    public function noteSpawn(id:Int):Void
        call("noteSpawn", [id]);

    public function onMoveCamera(focus:String):Void
        call("onMoveCamera", [focus]);

    public function onCameraMove():Void
        call("onCameraMove");

    public function onEvent(
        eventName:String,
        value1:String,
        value2:String,
        strumTime:Float = 0
    ):Void
    {
        call("onEvent", [
            eventName,
            value1,
            value2,
            strumTime
        ]);
    }

    public function onEventPushed(
        eventName:String,
        value1:String,
        value2:String
    ):Void
        call("onEventPushed", [
            eventName,
            value1,
            value2
        ]);

    public function onCharacterAnim(
        character:String,
        animation:String
    ):Void
        call("onCharacterAnim", [
            character,
            animation
        ]);

    public function onCharacterDance(character:String):Void
        call("onCharacterDance", [character]);

    public function onKeyPress(key:String):Void
        call("onKeyPress", [key]);

    public function onKeyRelease(key:String):Void
        call("onKeyRelease", [key]);

    public function onKeyJustPressed(key:String):Void
        call("onKeyJustPressed", [key]);

    public function callCustom(
        callback:String,
        args:Array<Dynamic> = null
    ):Void
        call(callback, args);

    // ============================================================
    // DESTROY
    // ============================================================

    public function destroy():Void
    {
        loaded = false;
        loading = false;

        #if cpp
        cancelAllTweens();

        if (vm != null)
        {
            if (callbackPrefix != "")
            {
                var names = [
                    "_get",
                    "_set",
                    "_call",

                    "_getPropertyFromGroup",
                    "_setPropertyFromGroup",

                    "_doTweenX",
                    "_doTweenY",
                    "_doTweenAngle",
                    "_doTweenAlpha",
                    "_doTweenZoom",
                    "_doTweenColor",
                    "_cancelTween",

                    "_playVideo",
                    "_pauseVideo",
                    "_resumeVideo",
                    "_stopVideo",
                    "_setVideoCamera",
                    "_setVideoVolume",
                    "_setVideoPosition",
                    "_getVideoPosition",
                    "_isVideoPlaying"
                ];

                for (name in names)
                {
                    Lua_helper.remove_callback(
                        vm,
                        callbackPrefix + name
                    );
                }
            }

            Lua.close(vm);
            vm = null;
        }
        #end

        callbackPrefix = "";
        api = null;
        customEventName = "";
        customEventValues = [];
    }
}
