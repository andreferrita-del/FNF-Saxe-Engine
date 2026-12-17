
package options;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.FlxState;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.input.keyboard.FlxKey;

class OptionsState extends FlxState
{
    var options:Array<String> = [
        "Note Colors",
        "Controls",
        "Adjust Delay and Combo",
        "Graphics",
        "Visuals and UI",
        "Gameplay",
        "Mobile Options"
    ];

    var curSelected:Int = 0;
    var grpOptions:FlxTypedGroup<Alphabet>;
    var background:FlxSprite;
    var description:FlxText;

    override public function create():Void
    {
        super.create();

        background = new FlxSprite().loadGraphic("assets/images/menu-ui/menuDesat.png");
        background.color = 0xFF202020;
        background.setGraphicSize(FlxG.width, FlxG.height);
        background.updateHitbox();
        add(background);

        var title = new FlxText(0, 35, FlxG.width, "OPTIONS", 42);
        title.setFormat(null, 42, FlxColor.WHITE, CENTER);
        add(title);

        grpOptions = new FlxTypedGroup<Alphabet>();
        add(grpOptions);

        for (i in 0...options.length)
        {
            var item = new Alphabet(0, 130 + i * 75, options[i], true);
            item.isMenuItem = true;
            item.targetY = i;
            grpOptions.add(item);
        }

        description = new FlxText(40, FlxG.height - 75, FlxG.width - 80, "", 18);
        description.setFormat(null, 18, FlxColor.WHITE, CENTER);
        add(description);

        changeSelection(0);
    }

    function changeSelection(change:Int):Void
    {
        curSelected += change;

        if (curSelected < 0)
            curSelected = options.length - 1;

        if (curSelected >= options.length)
            curSelected = 0;

        for (i in 0...grpOptions.length)
        {
            var item = grpOptions.members[i];

            if (item == null)
                continue;

            item.targetY = i - curSelected;
            item.alpha = i == curSelected ? 1 : 0.6;
        }

        description.text = switch (curSelected)
        {
            case 0: "Customize note colors.";
            case 1: "Configure keyboard controls.";
            case 2: "Adjust note delay and combo offsets.";
            case 3: "Configure graphics settings.";
            case 4: "Customize visuals and interface.";
            case 5: "Configure gameplay settings.";
            case 6: "Configure mobile options.";
            default: "";
        };
    }

    function openSelected():Void
    {
        switch (curSelected)
        {
            case 0:
                openSubState(new PlaceholderState("Note Colors"));

            case 1:
                openSubState(new ControlsSubState());

            case 2:
                FlxG.switchState(() -> new NoteOffsetState());

            case 3:
                openSubState(new GraphicsSettingsSubState());

            case 4:
                openSubState(new VisualsUISubState());

            case 5:
                openSubState(new GameplaySettingsSubState());

            case 6:
                openSubState(new PlaceholderState("Mobile Options"));
        }
    }

    override public function update(elapsed:Float):Void
    {
        super.update(elapsed);

        if (FlxG.keys.justPressed.UP)
            changeSelection(-1);

        if (FlxG.keys.justPressed.DOWN)
            changeSelection(1);

        if (FlxG.keys.justPressed.ENTER || FlxG.keys.justPressed.SPACE)
            openSelected();

        if (FlxG.keys.justPressed.ESCAPE || FlxG.keys.justPressed.BACKSPACE)
            FlxG.switchState(() -> new MainMenuState());
    }
}
