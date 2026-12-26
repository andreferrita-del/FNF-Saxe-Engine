
package backend;

#if sys
import sys.FileSystem;
#end

using StringTools;

class ModScriptManager
{
    public static var scripts:Array<ModScript> = [];
    public static var currentSong:String = "";
    public static var isLoaded:Bool = false;

    public static function loadSongScripts(
        song:String,
        api:Dynamic
    ):Void
    {
        unloadScripts();

        currentSong = song;

        #if sys

        if (!ModManager.initialized)
            ModManager.initialize();

        if (!ModManager.initialized)
        {
            trace("[SaxeLua] Mod manager is not initialized.");
            return;
        }

        for (mod in ModManager.getMods())
        {
            var directory = mod.path +
                "/data/scripts/" + song;

            if (!FileSystem.exists(directory))
                continue;

            if (!FileSystem.isDirectory(directory))
                continue;

            var files:Array<String> = [];

            collectScripts(directory, files);
            files.sort(Reflect.compare);

            for (file in files)
            {
                var script = new ModScript();

                if (script.load(file, api))
                {
                    scripts.push(script);

                    trace("[SaxeLua] Loaded script: " + file);
                }
                else
                {
                    script.destroy();
                }
            }
        }

        #end

        isLoaded = true;

        trace(
            "[SaxeLua] Loaded " + scripts.length +
            " scripts for " + song
        );

        call("onCreate");
    }

    #if sys

    static function collectScripts(
        directory:String,
        result:Array<String>
    ):Void
    {
        var entries:Array<String>;

        try
        {
            entries = FileSystem.readDirectory(directory);
        }
        catch (e:Dynamic)
        {
            ModManager.addError(
                "Cannot read script directory " +
                directory + ": " + Std.string(e)
            );

            return;
        }

        entries.sort(Reflect.compare);

        for (entry in entries)
        {
            var fullPath = directory + "/" + entry;

            try
            {
                if (FileSystem.isDirectory(fullPath))
                {
                    collectScripts(fullPath, result);
                    continue;
                }

                if (entry.toLowerCase().endsWith(".lua"))
                    result.push(fullPath);
            }
            catch (e:Dynamic)
            {
                ModManager.addError(
                    "Cannot inspect script " +
                    fullPath + ": " + Std.string(e)
                );
            }
        }
    }

    #end

    // --------------------------------------------------
    // CALLBACK SYSTEM
    // --------------------------------------------------

    public static function call(
        name:String,
        args:Array<Dynamic> = null
    ):Void
    {
        if (!isLoaded)
            return;

        for (script in scripts.copy())
        {
            if (script == null || !script.loaded)
                continue;

            script.call(name, args);
        }
    }

    // --------------------------------------------------
    // LIFECYCLE
    // --------------------------------------------------

    public static function createPost():Void
    {
        call("onCreatePost");
    }

    public static function update(elapsed:Float):Void
    {
        if (!isLoaded)
            return;

        call("onUpdate", [elapsed]);
    }

    public static function updatePost(elapsed:Float):Void
    {
        call("onUpdatePost", [elapsed]);
    }

    public static function destroy():Void
    {
        unloadScripts();
    }

    // --------------------------------------------------
    // SONG CALLBACKS
    // --------------------------------------------------

    public static function songStart():Void
    {
        call("onSongStart");
    }

    public static function endSong():Void
    {
        call("onEndSong");
    }

    // --------------------------------------------------
    // BEAT / STEP CALLBACKS
    // --------------------------------------------------

    public static function beatHit(curBeat:Int):Void
    {
        call("onBeatHit", [curBeat]);
    }

    public static function stepHit(curStep:Int):Void
    {
        call("onStepHit", [curStep]);
    }

    // --------------------------------------------------
    // PLAYER / OPPONENT NOTE CALLBACKS
    // --------------------------------------------------

    public static function goodNoteHit(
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

    public static function opponentNoteHit(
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

    public static function playerNoteHit(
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

    // --------------------------------------------------
    // MISS CALLBACKS
    // --------------------------------------------------

    public static function noteMiss(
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

    public static function noteMissPress(
        direction:Int
    ):Void
    {
        call("noteMissPress", [direction]);
    }

    // --------------------------------------------------
    // NOTE SPAWN
    // --------------------------------------------------

    public static function noteSpawn(id:Int):Void
    {
        call("noteSpawn", [id]);
    }

    // --------------------------------------------------
    // CAMERA CALLBACKS
    // --------------------------------------------------

    public static function moveCamera(focus:String):Void
    {
        call("onMoveCamera", [focus]);
    }

    public static function cameraMove():Void
    {
        call("onCameraMove");
    }

    // --------------------------------------------------
    // EVENT CALLBACKS
    // --------------------------------------------------

    public static function eventPushed(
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

    public static function event(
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

    // --------------------------------------------------
    // CHARACTER CALLBACKS
    // --------------------------------------------------

    public static function characterAnim(
        character:String,
        animation:String
    ):Void
    {
        call("onCharacterAnim", [
            character,
            animation
        ]);
    }

    public static function characterDance(
        character:String
    ):Void
    {
        call("onCharacterDance", [character]);
    }

    // --------------------------------------------------
    // INPUT CALLBACKS
    // --------------------------------------------------

    public static function keyPress(key:String):Void
    {
        call("onKeyPress", [key]);
    }

    public static function keyRelease(key:String):Void
    {
        call("onKeyRelease", [key]);
    }

    public static function keyJustPressed(key:String):Void
    {
        call("onKeyJustPressed", [key]);
    }

    // --------------------------------------------------
    // CUSTOM CALLBACK
    // --------------------------------------------------

    public static function callCustom(
        callback:String,
        args:Array<Dynamic> = null
    ):Void
    {
        call(callback, args);
    }

    // --------------------------------------------------
    // UNLOAD
    // --------------------------------------------------

    public static function unloadScripts():Void
    {
        if (isLoaded)
            call("onDestroy");

        for (script in scripts.copy())
        {
            if (script != null)
                script.destroy();
        }

        scripts = [];
        currentSong = "";
        isLoaded = false;
    }

    // --------------------------------------------------
    // INFORMATION
    // --------------------------------------------------

    public static function getLoadedCount():Int
    {
        return scripts.length;
    }
}
