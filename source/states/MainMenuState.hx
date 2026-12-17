package states;

import flixel.FlxG;
import flixel.FlxState;
import flixel.FlxSprite;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import backend.EngineConfig;

class MainMenuState extends FlxState
{
    var options:Array<String> = [
        "STORY MODE",
        "FREEPLAY",
        "OPTIONS",
        "CREDITS"
    ];

    var texts:Array<FlxText> = [];
    var selected:Int = 0;

    override public function create():Void
    {
        super.create();

        FlxG.camera.bgColor = FlxColor.fromRGB(13, 13, 23);

        var line = new FlxSprite(0, 160);
        line.makeGraphic(
            EngineConfig.WIDTH,
            4,
            FlxColor.fromRGB(0, 220, 190)
        );
        add(line);

        var title = new FlxText(
            0, 55, EngineConfig.WIDTH,
            "SAXE ENGINE", 64
        );

        title.setFormat(
            null, 64, FlxColor.WHITE,
            CENTER, OUTLINE, FlxColor.BLACK
        );

        add(title);

        var subtitle = new FlxText(
            0, 125, EngineConfig.WIDTH,
            "HAXEFLIXEL RHYTHM GAME ENGINE", 18
        );

        subtitle.setFormat(
            null, 18,
            FlxColor.fromRGB(0, 220, 190),
            CENTER
        );

        add(subtitle);

        for (i in 0...options.length)
        {
            var item = new FlxText(
                0,
                240 + i * 75,
                EngineConfig.WIDTH,
                options[i],
                34
            );

            item.setFormat(null, 34, FlxColor.WHITE, CENTER);
            item.ID = i;

            texts.push(item);
            add(item);
        }

        var footer = new FlxText(
            0, 660, EngineConfig.WIDTH,
            "UP/DOWN: SELECT   ENTER: CONFIRM   TOUCH: TAP",
            16
        );

        footer.setFormat(
            null, 16,
            FlxColor.fromRGB(160, 160, 180),
            CENTER
        );

        add(footer);

        updateSelection();
    }

    override public function update(elapsed:Float):Void
    {
        super.update(elapsed);

        if (FlxG.keys.justPressed.UP ||
            FlxG.keys.justPressed.W)
            changeSelection(-1);

        if (FlxG.keys.justPressed.DOWN ||
            FlxG.keys.justPressed.S)
            changeSelection(1);

        if (FlxG.keys.justPressed.ENTER ||
            FlxG.keys.justPressed.SPACE)
            confirmSelection();

        if (FlxG.mouse.justPressed)
        {
            for (item in texts)
            {
                if (FlxG.mouse.overlaps(item))
                {
                    selected = item.ID;
                    updateSelection();
                    confirmSelection();
                    break;
                }
            }
        }
    }

    function changeSelection(change:Int):Void
    {
        selected = (selected + change + options.length)
            % options.length;

        updateSelection();
    }

    function updateSelection():Void
    {
        for (i in 0...texts.length)
        {
            var item = texts[i];

            if (i == selected)
            {
                item.color = FlxColor.fromRGB(0, 240, 205);
                item.scale.set(1.08, 1.08);
            }
            else
            {
                item.color = FlxColor.WHITE;
                item.scale.set(1, 1);
            }

            item.updateHitbox();
        }
    }

    function confirmSelection():Void
    {
        switch (selected)
        {
            case 0:
                FlxG.switchState(
                    () -> new PlaceholderState("STORY MODE")
                );

            case 1:
                FlxG.switchState(
                    () -> new PlaceholderState("FREEPLAY")
                );

            case 2:
                FlxG.switchState(
                    () -> new PlaceholderState("OPTIONS")
                );

            case 3:
                FlxG.switchState(
                    () -> new PlaceholderState("CREDITS")
                );
        }
    }
}
