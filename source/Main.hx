
package;

import openfl.display.Sprite;
import flixel.FlxGame;
import states.TitleState;
import lime.app.Application;
import backend.ModManager;
import openfl.text.TextField;
import openfl.text.TextFormat;
import openfl.events.Event;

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

        // Initialize Mods
        ModManager.initialize();

        // Build diagnostic report
        var report:String = "";

        report += "Mods directory:\n";
        report += ModManager.modsDirectory + "\n\n";

        #if sys
        try
        {
            report += "Directory exists: "
                + sys.FileSystem.exists(ModManager.modsDirectory)
                + "\n";

            if (sys.FileSystem.exists(ModManager.modsDirectory))
            {
                var folders = sys.FileSystem.readDirectory(
                    ModManager.modsDirectory
                );

                report += "Entries found: " + folders.length + "\n\n";

                for (folder in folders)
                {
                    var modPath = ModManager.modsDirectory + "/" + folder;
                    var configPath = modPath + "/mod.json";

                    report += "Folder: " + folder + "\n";
                    report += "Is directory: "
                        + sys.FileSystem.isDirectory(modPath) + "\n";
                    report += "mod.json exists: "
                        + sys.FileSystem.exists(configPath) + "\n\n";
                }
            }
        }
        catch (e:Dynamic)
        {
            report += "\nFilesystem error:\n" + Std.string(e);
        }
        #end

        report += "\nMods loaded: " + ModManager.mods.length;

        if (ModManager.errors.length > 0)
        {
            report += "\n\nErrors:";

            for (error in ModManager.errors)
                report += "\n- " + error;
        }

        app.window.alert(
            "Saxe Mods Diagnostic",
            report
        );

        // Game
        addChild(new FlxGame(1280, 720, TitleState, 60, 60, false));

        // FPS
        fpsText = new TextField();
        fpsText.defaultTextFormat = new TextFormat(
            "_sans", 16, 0xFFFFFF, true
        );
        fpsText.text = "FPS: 0";
        fpsText.width = 150;
        fpsText.height = 25;
        fpsText.selectable = false;
        fpsText.mouseEnabled = false;

        addChild(fpsText);

        // Mods counter
        modsText = new TextField();
        modsText.defaultTextFormat = new TextFormat(
            "_sans", 16, 0xFFFFFF, true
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

    function updateFPS(e:Event):Void
    {
        frames++;

        var now = haxe.Timer.stamp();

        if (lastTime == 0)
            lastTime = now;

        if (now - lastTime >= 1)
        {
            fpsText.text = "FPS: " + frames;
            modsText.text = "Mods: " + ModManager.mods.length;

            frames = 0;
            lastTime = now;
        }
    }
}
