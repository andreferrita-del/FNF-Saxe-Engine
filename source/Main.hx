
package;

import openfl.display.Sprite;
import flixel.FlxGame;
import states.TitleState;
import lime.app.Application;
import backend.ModManager;
import openfl.text.TextField;
import openfl.text.TextFormat;
import openfl.events.Event;

#if sys
import sys.FileSystem;
#end

class Main extends Sprite
{
    var fpsText:TextField;
    var modsText:TextField;

    var frames:Int = 0;
    var lastTime:Float = 0;

    public function new()
    {
        super();

        ErrorHandler.init();

        var app = Application.current;

        app.window.alert(
            "Flashing lights warning!",
            "Flashing lights warning! Please take care while playing."
        );

        app.window.frameRate = 350;

        // Initialize mods
        try
        {
            ModManager.initialize();
        }
        catch (e:Dynamic)
        {
            app.window.alert(
                "Saxe Mods Error",
                Std.string(e)
            );
        }

        // Diagnostics
        showModDiagnostics();

        // Game
        addChild(new FlxGame(
            1280,
            720,
            TitleState,
            60,
            60,
            false
        ));

        // FPS
        fpsText = new TextField();

        fpsText.defaultTextFormat = new TextFormat(
            "_sans",
            16,
            0xFFFFFF,
            true
        );

        fpsText.text = "FPS: 0";
        fpsText.width = 150;
        fpsText.height = 25;
        fpsText.selectable = false;
        fpsText.mouseEnabled = false;

        addChild(fpsText);

        // MOD COUNTER
        modsText = new TextField();

        modsText.defaultTextFormat = new TextFormat(
            "_sans",
            16,
            0xFFFFFF,
            true
        );

        modsText.text = "Mods: " + ModManager.mods.length;
        modsText.width = 200;
        modsText.height = 25;
        modsText.y = 25;
        modsText.selectable = false;
        modsText.mouseEnabled = false;

        addChild(modsText);

        addEventListener(Event.ENTER_FRAME, updateFPS);
    }

    function showModDiagnostics():Void
    {
        var app = Application.current;

        var dir = ModManager.modsDirectory;

        app.window.alert(
            "Saxe Mods - Path",
            dir
        );

        #if sys
        try
        {
            var exists = FileSystem.exists(dir);

            app.window.alert(
                "Saxe Mods - Directory",
                "Directory exists: " + exists
            );

            if (!exists)
                return;

            var folders = FileSystem.readDirectory(dir);

            app.window.alert(
                "Saxe Mods - Entries",
                "Entries found: " + folders.length
            );

            if (folders.length == 0)
                return;

            for (folder in folders)
            {
                var modPath = dir + "/" + folder;
                var configPath = modPath + "/mod.json";

                app.window.alert(
                    "Saxe Mods - Folder",
                    "Name: " + folder
                    + "\nDirectory: "
                    + FileSystem.isDirectory(modPath)
                    + "\nmod.json: "
                    + FileSystem.exists(configPath)
                );
            }
        }
        catch (e:Dynamic)
        {
            app.window.alert(
                "Saxe Mods - Filesystem Error",
                Std.string(e)
            );
        }
        #end

        app.window.alert(
            "Saxe Mods - Result",
            "Loaded mods: " + ModManager.mods.length
            + "\nErrors: " + ModManager.errors.length
        );

        for (error in ModManager.errors)
        {
            app.window.alert(
                "Saxe Mods - Loading Error",
                error
            );
        }
    }

    function updateFPS(e:Event):Void
    {
        frames++;

        var now = haxe.Timer.stamp();

        if (lastTime == 0)
            lastTime = now;

        if (now - lastTime >= 1)
        {
            fpsText.text = "FPS: " + frames;

            modsText.text =
                "Mods: " + ModManager.mods.length;

            frames = 0;
            lastTime = now;
        }
    }
}
