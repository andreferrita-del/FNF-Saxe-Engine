
package scripting;

import haxe.io.Path;
import states.PlayState;

#if sys
import sys.FileSystem;
import sys.io.File;
#end

class SXCManager
{
    public var interpreter:SXCInterpreter;
    public var lastError:String = "";
    public var loadedScripts:Array<String> = [];

    public function new()
    {
        interpreter = new SXCInterpreter();
    }

    public function installGameplayAPI(playState:PlayState):Void
    {
        SXCGameAPI.install(interpreter, playState);
    }

    public function executeString(source:String):Bool
    {
        lastError = "";

        try
        {
            var lexer = new SXCLexer(source);
            var tokens = lexer.scanTokens();
            var parser = new SXCParser(tokens);
            var statements = parser.parse();

            interpreter.interpret(statements);
            return true;
        }
        catch (error:Dynamic)
        {
            lastError = Std.string(error);
            trace("SXC Runtime Error: " + lastError);
            return false;
        }
    }

    public function executeFile(path:String):Bool
    {
        #if sys
        if (!FileSystem.exists(path))
        {
            lastError = "SXC: File not found: " + path;
            trace(lastError);
            return false;
        }

        if (Path.extension(path).toLowerCase() != "sxc")
        {
            lastError = "SXC: Invalid script extension.";
            trace(lastError);
            return false;
        }

        try
        {
            var success = executeString(File.getContent(path));

            if (success && loadedScripts.indexOf(path) == -1)
                loadedScripts.push(path);

            return success;
        }
        catch (error:Dynamic)
        {
            lastError = Std.string(error);
            trace("SXC File Error: " + lastError);
            return false;
        }
        #else
        lastError = "SXC: File loading requires a sys target.";
        return false;
        #end
    }

    public function executeDirectory(directory:String):Int
    {
        #if sys
        if (!FileSystem.exists(directory))
        {
            trace("SXC: Script directory not found: " + directory);
            return 0;
        }

        if (!FileSystem.isDirectory(directory))
        {
            trace("SXC: Path is not a directory: " + directory);
            return 0;
        }

        var files:Array<String> = [];

        for (file in FileSystem.readDirectory(directory))
        {
            var fullPath = Path.join([directory, file]);

            if (!FileSystem.isDirectory(fullPath)
                && Path.extension(file).toLowerCase() == "sxc")
            {
                files.push(fullPath);
            }
        }

        // Execute scripts in alphabetical order.
        files.sort(function(a:String, b:String):Int
        {
            var nameA = Path.withoutDirectory(a).toLowerCase();
            var nameB = Path.withoutDirectory(b).toLowerCase();

            return Reflect.compare(nameA, nameB);
        });

        var successCount:Int = 0;

        trace("SXC: Found " + files.length + " scripts in " + directory);

        for (file in files)
        {
            trace("SXC: Loading " + Path.withoutDirectory(file));

            if (executeFile(file))
            {
                successCount++;
            }
            else
            {
                trace("SXC: Failed to load " + file);
            }
        }

        trace(
            "SXC: Loaded " + successCount +
            " of " + files.length + " scripts."
        );

        return successCount;
        #else
        lastError = "SXC: Directory loading requires a sys target.";
        return 0;
        #end
    }

    public function executeSongScripts(songName:String):Int
    {
        if (songName == null || songName.length == 0)
        {
            lastError = "SXC: Invalid song name.";
            return 0;
        }

        var folderName = Song.formatToSongPath(songName);

        var directory = "assets/data/scripts/" + folderName;

        trace("SXC: Loading song scripts for " + songName);

        return executeDirectory(directory);
    }

    public function call(
    name:String,
    args:Array<SXCValue> = null
):SXCValue
{
    if (args == null)
        args = [];

    if (!interpreter.environment.exists(name))
        return SXCValue.VNull;

    try
    {
        return interpreter.callGlobal(name, args);
    }
    catch (e:Dynamic)
    {
        lastError = Std.string(e);
        trace("SXC Callback Error [" + name + "]: " + lastError);
        return SXCValue.VNull;
    }
}

    public function getVariable(name:String):SXCValue
    {
        return interpreter.environment.get(name);
    }

    public function setVariable(name:String, value:SXCValue):Void
    {
        if (interpreter.environment.exists(name))
            interpreter.environment.assign(name, value);
        else
            interpreter.environment.define(name, value);
    }

    public function reset():Void
    {
        interpreter = new SXCInterpreter();
        loadedScripts = [];
        lastError = "";
    }
}
