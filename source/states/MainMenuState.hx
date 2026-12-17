
package states;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.FlxCamera;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.text.FlxText;
import flixel.text.FlxText.FlxTextAlign;
import flixel.util.FlxColor;
import flixel.ui.FlxVirtualPad;
import flixel.ui.FlxVirtualPad.FlxDPadMode;
import flixel.ui.FlxVirtualPad.FlxActionMode;

#if mobile
import flixel.ui.FlxVirtualPad;
#end

class MainMenuState extends flixel.FlxState
{
    public static var curSelected:Int = 0;

    private var menuItems:FlxTypedGroup<FlxText>;
    private var options:Array<String> = [
        "STORY MODE",
        "FREEPLAY",
        "CREDITS",
        "OPTIONS"
    ];

    private var selectedSomething:Bool = false;

    private var background:FlxSprite;
    private var overlay:FlxSprite;

    #if mobile
    private var mobilePad:FlxVirtualPad;
    #end

    override public function create():Void
    {
        super.create();

        FlxG.mouse.visible = true;

        // Background
        background = new FlxSprite();

        background.loadGraphic(
            "assets/images/menu-ui/menuBG.png"
        );

        background.setGraphicSize(
            FlxG.width,
            FlxG.height
        );

        background.updateHitbox();
        background.screenCenter();

        add(background);

        // Dark overlay
        overlay = new FlxSprite()
            .makeGraphic(
                FlxG.width,
                FlxG.height,
                FlxColor.fromRGB(0, 0, 0, 100)
            );

        add(overlay);

        // Engine title
        var title:FlxText = new FlxText(
            0,
            65,
            FlxG.width,
            "SAXE ENGINE"
        );

        title.setFormat(
            null,
            48,
            FlxColor.WHITE,
            FlxTextAlign.CENTER
        );

        add(title);

        var subtitle:FlxText = new FlxText(
            0,
            120,
            FlxG.width,
            "A FRIDAY NIGHT FUNKIN' ENGINE"
        );

        subtitle.setFormat(
            null,
            16,
            FlxColor.fromRGB(210, 210, 210),
            FlxTextAlign.CENTER
        );

        add(subtitle);

        // Menu options
        menuItems = new FlxTypedGroup<FlxText>();
        add(menuItems);

        for (i in 0...options.length)
        {
            var item:FlxText = new FlxText(
                0,
                230 + (i * 75),
                FlxG.width,
                options[i]
            );

            item.setFormat(
                null,
                32,
                FlxColor.WHITE,
                FlxTextAlign.CENTER
            );

            item.ID = i;

            menuItems.add(item);
        }

        // Footer
        var footer:FlxText = new FlxText(
            0,
            FlxG.height - 35,
            FlxG.width,
            "Saxe Engine 0.1.0"
        );

        footer.setFormat(
            null,
            14,
            FlxColor.GRAY,
            FlxTextAlign.CENTER
        );

        add(footer);

        // Native HaxeFlixel virtual controls
        #if mobile
        mobilePad = new FlxVirtualPad(
            FlxDPadMode.UP_DOWN,
            FlxActionMode.A_B
        );

        add(mobilePad);
        #end

        changeItem(0);

        // Menu music
        FlxG.sound.playMusic(
            "assets/music/freakyMenu.ogg",
            0.7,
            true
        );
    }

    override public function update(elapsed:Float):Void
    {
        super.update(elapsed);

        if (selectedSomething)
            return;

        var up:Bool = FlxG.keys.justPressed.UP;
        var down:Bool = FlxG.keys.justPressed.DOWN;

        var accept:Bool =
            FlxG.keys.justPressed.ENTER ||
            FlxG.keys.justPressed.SPACE;

        var back:Bool = FlxG.keys.justPressed.ESCAPE;

        #if mobile
        up = up || mobilePad.buttonUp.justPressed;
        down = down || mobilePad.buttonDown.justPressed;

        accept = accept || mobilePad.buttonA.justPressed;
        back = back || mobilePad.buttonB.justPressed;
        #end

        // Keyboard navigation
        if (up)
        {
            playSound("scrollMenu");
            changeItem(-1);
        }

        if (down)
        {
            playSound("scrollMenu");
            changeItem(1);
        }

        // Mouse navigation
        menuItems.forEach(function(item:FlxText)
        {
            if (FlxG.mouse.overlaps(item))
            {
                if (curSelected != item.ID)
                {
                    curSelected = item.ID;
                    changeItem(0);
                }

                if (FlxG.mouse.justPressed)
                    accept = true;
            }
        });

        // Return
        if (back)
        {
            playSound("cancelMenu");

            FlxG.switchState(
                () -> new PlaceholderState("Main Menu")
            );

            return;
        }

        // Confirm
        if (accept)
        {
            selectItem();
        }
    }

    private function changeItem(change:Int):Void
    {
        curSelected += change;

        if (curSelected >= options.length)
            curSelected = 0;

        if (curSelected < 0)
            curSelected = options.length - 1;

        menuItems.forEach(function(item:FlxText)
        {
            if (item.ID == curSelected)
            {
                item.color = FlxColor.YELLOW;
                item.scale.set(1.12, 1.12);
            }
            else
            {
                item.color = FlxColor.WHITE;
                item.scale.set(1, 1);
            }

            item.updateHitbox();
        });
    }

    private function selectItem():Void
    {
        if (selectedSomething)
            return;

        selectedSomething = true;

        playSound("confirmMenu");

        var destination:String = "";

        switch (curSelected)
        {
            case 0:
                destination = "Story Mode";

            case 1:
                destination = "Freeplay";

            case 2:
                destination = "Credits";

            case 3:
                destination = "Options";
        }

        FlxG.switchState(
            () -> new PlaceholderState(destination)
        );
    }

    private function playSound(name:String):Void
    {
        FlxG.sound.play(
            "assets/sounds/menus/" + name + ".ogg",
            0.7
        );
    }
}
