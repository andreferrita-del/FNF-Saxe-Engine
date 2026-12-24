
package;

import openfl.display.Sprite;
import flixel.FlxGame;
import states.TitleState;
import lime.app.Application;
import flixel.system.FlxFPS;

class Main extends Sprite
{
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

        var game = new FlxGame(
            1280,
            720,
            TitleState,
            60,
            60,
            false
        );

        addChild(game);

        // FPS counter
        var fps = new FlxFPS(10, 10);
        addChild(fps);
    }
}
