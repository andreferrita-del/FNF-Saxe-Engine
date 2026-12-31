
package states;

import backend.ModManager;
import backend.ModManager.SaxeModInfo;
import ui.FlxVirtualPad;
import ui.FlxVirtualPad.FlxDPadMode;
import ui.FlxVirtualPad.FlxActionMode;
import flixel.FlxG;
import flixel.FlxSubState;
import flixel.text.FlxText;
import flixel.text.FlxText.FlxTextAlign;
import flixel.util.FlxColor;

class ModsSubState extends FlxSubState
{
    var mods:Array<SaxeModInfo> = [];
    var selected:Int = 0;
    var scroll:Int = 0;
    var visibleItems:Int = 7;

    var titleText:FlxText;
    var listText:FlxText;
    var infoText:FlxText;
    var controlsText:FlxText;

    var virtualPad:FlxVirtualPad;

    var dragStartY:Float = 0;
    var draggingList:Bool = false;

    override public function create():Void
    {
        super.create();

        cameras = [FlxG.camera];
        FlxG.camera.bgColor = FlxColor.fromRGB(12, 12, 24);

        mods = ModManager.getAllMods();

        titleText = new FlxText(0, 20, FlxG.width, "SAXE ENGINE - MODS");
        titleText.setFormat(null, 24, FlxColor.WHITE, FlxTextAlign.CENTER);
        add(titleText);

        listText = new FlxText(25, 80, FlxG.width - 50, "");
        listText.setFormat(null, 17, FlxColor.WHITE, FlxTextAlign.LEFT);
        add(listText);

        infoText = new FlxText(20, FlxG.height - 175, FlxG.width - 40, "");
        infoText.setFormat(null, 13, FlxColor.GRAY, FlxTextAlign.CENTER);
        add(infoText);

        controlsText = new FlxText(0, FlxG.height - 115, FlxG.width, "UP/DOWN: Navegar    A: Alternar    B: Reiniciar");
        controlsText.setFormat(null, 12, FlxColor.WHITE, FlxTextAlign.CENTER);
        add(controlsText);

        virtualPad = new FlxVirtualPad(FlxDPadMode.FULL, FlxActionMode.A_B);

        virtualPad.buttonUp.onDown.callback = function()
        {
            moveSelection(-1);
        };

        virtualPad.buttonDown.onDown.callback = function()
        {
            moveSelection(1);
        };

        virtualPad.buttonA.onDown.callback = function()
        {
            toggleSelected();
        };

        virtualPad.buttonB.onDown.callback = function()
        {
            restartGame();
        };

        add(virtualPad);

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
            if (FlxG.mouse.y < FlxG.height - 190)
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

        if (mods == null || mods.length == 0)
        {
            listText.text = "Nenhum mod encontrado.\n\nDiretorio: " + ModManager.modsDirectory;
            infoText.text = "Coloque seus mods dentro da pasta SaxeMods.";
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
            + " | Versao: " + current.version
            + " | Autor: " + current.author
            + "\n" + current.description
            + "\n" + (current.enabled ? "ATIVADO" : "DESATIVADO")
            + " | " + (selected + 1) + "/" + mods.length;
    }

    function moveSelection(amount:Int):Void
    {
        if (mods == null || mods.length == 0)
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
        if (mods == null || mods.length == 0)
            return;

        var mod = mods[selected];
        var newState = !mod.enabled;

        if (ModManager.setModEnabled(mod.id, newState))
        {
            refreshList();
        }
        else
        {
            infoText.text = "Nao foi possivel alterar o estado do mod.";
        }
    }

    function restartGame():Void
    {
        FlxG.resetGame();
    }

    override public function destroy():Void
    {
        virtualPad = null;
        super.destroy();
    }
}
