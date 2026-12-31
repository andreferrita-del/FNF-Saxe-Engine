
package;

import openfl.display.Sprite;
import flixel.FlxGame;
import states.TitleState;
import lime.app.Application;
import backend.ModManager;
import backend.ModAudio;
import openfl.text.TextField;
import openfl.text.TextFormat;
import openfl.events.Event;
import shaders.ShaderErrorHandler;

#if sys
import sys.FileSystem;
#end

class Main extends Sprite
{
    var fpsText:TextField;
    var modsText:TextField;

    var frames:Int = 0;
    var lastTime:Float = 0;

    var modAudioInstalled:Bool = false;

    public function new()
    {
        super();

        ErrorHandler.init();

        var app = Application.current;

        app.window.alert(
            "Please take care while playing.",
            "Flashing lights warning!"
        );

        app.window.frameRate = 350;

        ShaderErrorHandler.init();
        
        ShaderErrorHandler.onAnyError = function(error) {
            trace("shaders who resigned: " + error);
        };

        // Initialize mods
        try
        {
            ModManager.initialize();

            installModAudio();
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

    // =====================================================
    // MOD AUDIO
    // =====================================================

    function installModAudio():Void
    {
        if (modAudioInstalled)
            return;

        if (!ModManager.initialized)
            return;

        try
        {
            ModAudio.install();
            modAudioInstalled = true;
        }
        catch (e:Dynamic)
        {
            Application.current.window.alert(
                "Saxe ModAudio Error",
                Std.string(e)
            );
        }
    }

    // =====================================================
    // DIAGNOSTICS
    // =====================================================

    function showModDiagnostics():Void
    {
        var app = Application.current;
        var dir = ModManager.modsDirectory;

        #if sys
        try
        {
            if (dir == "")
                return;

            var exists = FileSystem.exists(dir);

            if (!exists)
                return;

            var folders = FileSystem.readDirectory(dir);

            if (folders.length == 0)
                return;

            for (folder in folders)
            {
                var modPath = dir + "/" + folder;
                var configPath = modPath + "/mod.json";

                trace(
                    "Mod folder: " + folder
                    + " | Directory: "
                    + FileSystem.isDirectory(modPath)
                    + " | mod.json: "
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

        trace(ModManager.getReport());
    }

    // =====================================================
    // UPDATE
    // =====================================================

    function updateFPS(e:Event):Void
    {
        frames++;

        var now = haxe.Timer.stamp();

        if (lastTime == 0)
            lastTime = now;

        // Check Android storage permission
        #if android
        if (!ModManager.initialized)
        {
            try
            {
                ModManager.checkPermission();

                if (ModManager.initialized)
                {
                    installModAudio();
                    showModDiagnostics();
                }
            }
            catch (e:Dynamic)
            {
                trace("Saxe Mods: " + Std.string(e));
            }
        }
        #end

        // Update FPS and mod counter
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
