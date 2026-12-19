
package scripting;

import haxe.io.Path;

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
            lastError = 'SXC: File not found: $path';
            trace(lastError);
            return false;
        }

        if (Path.extension(path).toLowerCase() != "sxc")
        {
            lastError = "SXC: Invalid script extension.";
            trace(lastError);
            return false;
        }

        var source = File.getContent(path);

        var success = executeString(source);

        if (success && loadedScripts.indexOf(path) == -1)
            loadedScripts.push(path);

        return success;
        #else
        lastError = "SXC: File loading requires a sys target.";
        trace(lastError);
        return false;
        #end
    }

    public function getVariable(name:String):SXCValue
    {
        return interpreter.environment.get(name);
    }

    public function setVariable(
        name:String,
        value:SXCValue
    ):Void
    {
        if (interpreter.environment.exists(name))
        {
            interpreter.environment.assign(name, value);
        }
        else
        {
            interpreter.environment.define(name, value);
        }
    }

    public function reset():Void
    {
        interpreter = new SXCInterpreter();
        loadedScripts = [];
        lastError = "";
    }
}
