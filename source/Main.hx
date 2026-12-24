
package;

import openfl.display.Sprite;
import flixel.FlxGame;
import flixel.FlxG;
import states.TitleState;

class Main extends Sprite
{
    public function new()
    {
        super();

        ErrorHandler.init();

        addChild(new FlxGame(
            1280,
            720,
            TitleState,
            60,
            60,
            true
        ));

        FlxG.debugger.visible = true;
        FlxG.debugger.drawDebug = true;
    }
}
