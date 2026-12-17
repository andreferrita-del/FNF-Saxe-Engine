
package states;

import flixel.FlxG;
import flixel.FlxState;
import flixel.FlxSprite;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.text.FlxText;
import flixel.text.FlxText.FlxTextAlign;
import flixel.util.FlxColor;
import flixel.util.FlxTimer;
import flixel.tweens.FlxTween;
import flixel.tweens.FlxEase;
import options.OptionsState;

/*#if android
import flixel.ui.FlxVirtualPad;
import flixel.ui.FlxVirtualPad.FlxDPadMode;
import flixel.ui.FlxVirtualPad.FlxActionMode;
#end*/

class MainMenuState extends FlxState
{
    public static var curSelected:Int = 0;

    private var menuItems:FlxTypedGroup<FlxText>;

    private var options:Array<String> = [
        "STORY MODE",
        "FREEPLAY",
        "OPTIONS"
    ];

    private var selectedSomething:Bool = false;

    private var background:FlxSprite;
    private var magenta:FlxSprite;
    private var overlay:FlxSprite;

    /*#if android
    private var mobilePad:FlxVirtualPad;
    #end*/

    override public function create():Void
    {
        super.create();

        selectedSomething = false;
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

        // Magenta effect
        magenta = new FlxSprite();

        magenta.loadGraphic(
            "assets/images/menu-ui/menuBG.png"
        );

        magenta.setGraphicSize(
            FlxG.width,
            FlxG.height
        );

        magenta.updateHitbox();
        magenta.screenCenter();

        magenta.color = 0xFFFD719B;
        magenta.alpha = 0;
        magenta.visible = true;

        add(magenta);

        // Dark overlay
        overlay = new FlxSprite();

        overlay.makeGraphic(
            FlxG.width,
            FlxG.height,
            FlxColor.fromRGB(0, 0, 0, 110)
        );

        add(overlay);

        // Title
        var title = new FlxText(
            0,
            55,
            FlxG.width,
            "SAXE ENGINE"
        );

        title.setFormat(
            null,
            52,
            FlxColor.WHITE,
            FlxTextAlign.CENTER
        );

        add(title);

        // Subtitle
        var subtitle = new FlxText(
            0,
            120,
            FlxG.width,
            "A FRIDAY NIGHT FUNKIN' ENGINE"
        );

        subtitle.setFormat(
            null,
            18,
            FlxColor.WHITE,
            FlxTextAlign.CENTER
        );

        add(subtitle);

        // Menu items
        menuItems = new FlxTypedGroup<FlxText>();
        add(menuItems);

        var spacing:Float = 92;
        var startY:Float = 215;

        for (i in 0...options.length)
        {
            var item = new FlxText(
                0,
                startY + (i * spacing),
                FlxG.width,
                options[i]
            );

            item.setFormat(
                null,
                42,
                FlxColor.WHITE,
                FlxTextAlign.CENTER
            );

            item.ID = i;
            item.antialiasing = true;

            menuItems.add(item);
        }

        // Version
        var version = new FlxText(
            12,
            FlxG.height - 30,
            FlxG.width,
            "Saxe Engine 0.1.0"
        );

        version.setFormat(
            null,
            14,
            FlxColor.GRAY,
            FlxTextAlign.LEFT
        );

        add(version);

        // Android virtual controls
        /*#if android
        mobilePad = new FlxVirtualPad(
            FlxDPadMode.UP_DOWN,
            FlxActionMode.A_B
        );

        add(mobilePad);
        #end*/

        // Initial selection
        if (curSelected < 0 || curSelected >= options.length)
            curSelected = 0;

        changeItem(0);

        // Music
        FlxG.sound.playMusic(
            "assets/music/freakyMenu.ogg",
            0.7,
            true
        );
    }

    override public function update(elapsed:Float):Void
    {
        super.update(elapsed);

        // Music volume
        if (FlxG.sound.music != null)
        {
            if (FlxG.sound.music.volume < 0.8)
            {
                FlxG.sound.music.volume +=
                    0.5 * elapsed;

                if (FlxG.sound.music.volume > 0.8)
                    FlxG.sound.music.volume = 0.8;
            }
        }

        if (selectedSomething)
            return;

        // Keyboard navigation
        var up:Bool =
            FlxG.keys.justPressed.UP ||
            FlxG.keys.justPressed.W;

        var down:Bool =
            FlxG.keys.justPressed.DOWN ||
            FlxG.keys.justPressed.S;

        var accept:Bool =
            FlxG.keys.justPressed.ENTER ||
            FlxG.keys.justPressed.SPACE;

        var back:Bool =
            FlxG.keys.justPressed.ESCAPE;

        // Android controls
       /* #if android
        up = up || mobilePad.buttonUp.justPressed;
        down = down || mobilePad.buttonDown.justPressed;

        accept = accept || mobilePad.buttonA.justPressed;
        back = back || mobilePad.buttonB.justPressed;
        #end*/

        // Navigation
        if (up)
        {
            playSound("scrollMenu");
            changeItem(-1);
        }
        else if (down)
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

                    playSound("scrollMenu");
                    changeItem(0);
                }

                if (FlxG.mouse.justPressed)
                    accept = true;
            }
        });

        // Back
        if (back)
        {
            playSound("cancelMenu");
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

        while (curSelected >= options.length)
            curSelected -= options.length;

        while (curSelected < 0)
            curSelected += options.length;

        menuItems.forEach(function(item:FlxText)
        {
            var selected:Bool = item.ID == curSelected;

            if (selected)
            {
                item.color = FlxColor.YELLOW;
                item.scale.set(1.18, 1.18);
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

        // Selection effect
        FlxTween.tween(
            magenta,
            {alpha: 0.8},
            0.25,
            {
                ease: FlxEase.quadOut
            }
        );

        var destination:String = "";

        switch (curSelected)
        {
            case 0:
                destination = "Story Mode";

            case 1:
                destination = "Freeplay";

            case 3:
                destination = "Options";

            default:
                selectedSomething = false;
                return;
        }

        // Fade other options
        menuItems.forEach(function(item:FlxText)
        {
            if (item.ID != curSelected)
            {
                FlxTween.tween(
                    item,
                    {alpha: 0},
                    0.35,
                    {
                        ease: FlxEase.quadOut
                    }
                );
            }
            else
            {
                FlxTween.tween(
                    item.scale,
                    {x: 1.35, y: 1.35},
                    0.3,
                    {
                        ease: FlxEase.quadOut
                    }
                );
            }
        });

        new FlxTimer().start(0.4, function(timer)
        {
            if (destination == "Story Mode") {
            FlxG.switchState(
                () -> new StoryMenuState()
            );
            }else if (destination == "Freeplay") {
                FlxG.switchState(
                () -> new FreeplayState()
            );
            }else{
                FlxG.switchState(
                () -> new OptionsState()
            );
        }
     }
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
