
package states;

import backend.ModManager;
import backend.ModManager.SaxeModInfo;
import flixel.FlxG;
import flixel.FlxSubState;
import flixel.FlxSprite;
import flixel.text.FlxText;
import flixel.text.FlxTextAlign;
import flixel.ui.FlxButton;
import flixel.util.FlxColor;

class ModsSubState extends FlxSubState
{
    var mods:Array<SaxeModInfo> = [];
    var selected:Int = 0;
    var scroll:Int = 0;
    var visibleItems:Int = 8;

    var titleText:FlxText;
    var listText:FlxText;
    var infoText:FlxText;

    var upButton:FlxButton;
    var downButton:FlxButton;
    var toggleButton:FlxButton;
    var restartButton:FlxButton;

    var dragStartY:Float = 0;
    var draggingList:Bool = false;

    override public function create():Void
    {
        super.create();

        FlxG.camera.bgColor = FlxColor.fromRGB(12, 12, 24);

        mods = ModManager.getAllMods();

        titleText = new FlxText(0, 25, FlxG.width, "SAXE ENGINE - MODS");
        titleText.setFormat(null, 24, FlxColor.WHITE, FlxTextAlign.CENTER);
        add(titleText);

        listText = new FlxText(35, 85, FlxG.width - 70, "");
        listText.setFormat(null, 17, FlxColor.WHITE, FlxTextAlign.LEFT);
        add(listText);

        infoText = new FlxText(35, FlxG.height - 155, FlxG.width - 70, "");
        infoText.setFormat(null, 14, FlxColor.GRAY, FlxTextAlign.CENTER);
        add(infoText);

        upButton = new FlxButton(25, FlxG.height - 95, "UP", function()
        {
            moveSelection(-1);
        });

        downButton = new FlxButton(105, FlxG.height - 95, "DOWN", function()
        {
            moveSelection(1);
        });

        toggleButton = new FlxButton(FlxG.width - 185, FlxG.height - 95, "A - TOGGLE", function()
        {
            toggleSelected();
        });

        restartButton = new FlxButton(FlxG.width - 95, 25, "B - RESTART", function()
        {
            restartGame();
        });

        add(upButton);
        add(downButton);
        add(toggleButton);
        add(restartButton);

        refreshList();
    }

    override public function update(elapsed:Float):Void
    {
        super.update(elapsed);

        if (FlxG.keys.justPressed.UP)
            moveSelection(-1);

        if (FlxG.keys.justPressed.DOWN)
            moveSelection(1);

        if (FlxG.keys.justPressed.ENTER || FlxG.keys.justPressed.SPACE || FlxG.keys.justPressed.A)
            toggleSelected();

        if (FlxG.keys.justPressed.ESCAPE || FlxG.keys.justPressed.B || FlxG.keys.justPressed.BACKSPACE)
            restartGame();

        if (FlxG.mouse.wheel != 0)
            moveSelection(FlxG.mouse.wheel > 0 ? -1 : 1);

        if (FlxG.mouse.justPressed)
        {
            if (FlxG.mouse.x < FlxG.width - 140 && FlxG.mouse.y < FlxG.height - 120)
            {
                draggingList = true;
                dragStartY = FlxG.mouse.y;
            }
        }

        if (FlxG.mouse.justReleased && draggingList)
        {
            var difference = FlxG.mouse.y - dragStartY;

            if (Math.abs(difference) > 25)
                moveSelection(difference > 0 ? -1 : 1);

            draggingList = false;
        }
    }

    function refreshList():Void
    {
        mods = ModManager.getAllMods();

        if (mods.length == 0)
        {
            listText.text = "No mods found..\n\nDirectory: " + ModManager.modsDirectory;
            infoText.text = "Place your mods in the SaxeMods folder.";
            return;
        }

        if (selected < 0)
            selected = 0;

        if (selected >= mods.length)
            selected = mods.length - 1;

        if (selected < scroll)
            scroll = selected;

        if (selected >= scroll + visibleItems)
            scroll = selected - visibleItems + 1;

        var output = "";

        var end = Std.int(Math.min(mods.length, scroll + visibleItems));

        for (i in scroll...end)
        {
            var mod = mods[i];
            var marker = i == selected ? "> " : "  ";
            var status = mod.enabled ? "[ON]" : "[OFF]";

            output += marker + status + " " + mod.name + "\n";
            output += "    ID: " + mod.id + "\n\n";
        }

        listText.text = output;

        var current = mods[selected];

        infoText.text = "Mod: " + current.name
            + " | Version: " + current.version
            + " | Author: " + current.author
            + "\n" + current.description
            + "\n" + (current.enabled ? "ACTIVATED" : "DISABLED")
            + " | " + (selected + 1) + "/" + mods.length;
    }

    function moveSelection(amount:Int):Void
    {
        if (mods.length == 0)
            return;

        selected += amount;

        if (selected < 0)
            selected = mods.length - 1;

        if (selected >= mods.length)
            selected = 0;

        refreshList();
    }

    function toggleSelected():Void
    {
        if (mods.length == 0)
            return;

        var mod = mods[selected];
        var newState = !mod.enabled;

        if (ModManager.setModEnabled(mod.id, newState))
        {
            refreshList();
        }
        else
        {
            infoText.text = "It was not possible to change the mod's state.";
        }
    }

    function restartGame():Void
    {
        FlxG.resetGame();
    }
}
