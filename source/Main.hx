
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
            "When you have it, consult a doctor first before playing."
        );

        app.window.frameRate = 350;

        try
        {
            ModManager.initialize();

           /* app.window.alert(
                "Saxe Mods",
                "Mods loaded: " + ModManager.mods.length
            );*/

            app.window.alert(
                "Saxe Mod Manager",
                ModManager.getReport()
            );
        }
        catch (e:Dynamic)
        {
            app.window.alert(
                "Saxe Mods - Loading Error",
                "Failed to load mods:\n\n" + Std.string(e)
            );
        }

        addChild(new FlxGame(1280, 720, TitleState, 60, 60, false));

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
