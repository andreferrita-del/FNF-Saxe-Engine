
package substates;

import flixel.FlxG;
import flixel.FlxCamera;
import flixel.FlxSubState;
import flixel.text.FlxText;
import flixel.ui.FlxButton;
import flixel.util.FlxColor;
import flixel.addons.display.FlxBackdrop;

import openfl.Lib;
import openfl.net.URLRequest;
import openfl.display.BitmapData;
import openfl.geom.Rectangle;

import ui.FlxVirtualPad;
import ui.FlxDPadMode;
import ui.FlxActionMode;

import states.TitleState;

class UpdatePromptSubState extends FlxSubState
{
    var latestVersion:String;
    var installedVersion:String;
    var releaseURL:String;
    var changelog:String;

    var virtualPad:FlxVirtualPad;
    var changelogText:FlxText;
    var changelogCamera:FlxCamera;

    var checkerBackdrop:FlxBackdrop;

    var answered:Bool = false;
    var maxScroll:Float = 0;

    public function new(
        latest:String,
        installed:String,
        url:String,
        fullChangelog:String
    )
    {
        super(0xCC000000);

        latestVersion = latest;
        installedVersion = installed;
        releaseURL = url;
        changelog = fullChangelog;
    }

    override public function create():Void
    {
        super.create();

        createCheckerboard();

        var message = new FlxText(
            0,
            12,
            FlxG.width,
            "Update detected, do you want to update?"
        );

        message.setFormat(
            null,
            20,
            FlxColor.WHITE,
            CENTER
        );

        add(message);

        var versionText = new FlxText(
            0,
            48,
            FlxG.width,
            "Installed: " + installedVersion
            + "    Latest: " + latestVersion
        );

        versionText.setFormat(
            null,
            14,
            FlxColor.GRAY,
            CENTER
        );

        add(versionText);

        var changelogTitle = new FlxText(
            20,
            88,
            FlxG.width - 40,
            "CHANGELOG"
        );

        changelogTitle.setFormat(
            null,
            18,
            FlxColor.YELLOW,
            CENTER
        );

        add(changelogTitle);

        changelogCamera = new FlxCamera(
            0,
            120,
            FlxG.width,
            Std.int(FlxG.height - 230)
        );

        changelogCamera.bgColor = FlxColor.TRANSPARENT;

        FlxG.cameras.add(changelogCamera, false);

        changelogText = new FlxText(
            20,
            0,
            FlxG.width - 40,
            changelog
        );

        changelogText.setFormat(
            null,
            16,
            FlxColor.WHITE,
            LEFT
        );

        changelogText.cameras = [changelogCamera];

        add(changelogText);

        maxScroll = Math.max(
            0,
            changelogText.height - changelogCamera.height
        );

        var yesButton = new FlxButton(
            FlxG.width / 2 - 110,
            FlxG.height - 85,
            "Yes",
            acceptUpdate
        );

        var noButton = new FlxButton(
            FlxG.width / 2 + 20,
            FlxG.height - 85,
            "No",
            declineUpdate
        );

        add(yesButton);
        add(noButton);

        virtualPad = new FlxVirtualPad(
            FlxDPadMode.NONE,
            FlxActionMode.A_B
        );

        if (virtualPad.buttonA != null)
            virtualPad.buttonA.onDown.callback = acceptUpdate;

        if (virtualPad.buttonB != null)
            virtualPad.buttonB.onDown.callback = declineUpdate;

        add(virtualPad);
    }

    function createCheckerboard():Void
    {
        var tileSize:Int = 32;

        var bitmap = new BitmapData(
            tileSize * 2,
            tileSize * 2,
            true,
            0x00000000
        );

        bitmap.fillRect(
            new Rectangle(0, 0, tileSize, tileSize),
            0x665A8DFF
        );

        bitmap.fillRect(
            new Rectangle(tileSize, tileSize, tileSize, tileSize),
            0x665A8DFF
        );

        checkerBackdrop = new FlxBackdrop(bitmap);

        checkerBackdrop.alpha = 0.55;
        checkerBackdrop.scrollFactor.set(0, 0);
        checkerBackdrop.velocity.set(12, 8);

        add(checkerBackdrop);
    }

    function acceptUpdate():Void
    {
        if (answered)
            return;

        answered = true;

        Lib.getURL(new URLRequest(releaseURL));

        close();
    }

    function declineUpdate():Void
    {
        if (answered)
            return;

        answered = true;

        FlxG.switchState(new TitleState());
    }

    function scrollChangelog(amount:Float):Void
    {
        if (changelogCamera == null)
            return;

        changelogCamera.scroll.y = Math.max(
            0,
            Math.min(
                maxScroll,
                changelogCamera.scroll.y + amount
            )
        );
    }

    override public function update(elapsed:Float):Void
    {
        super.update(elapsed);

        if (answered)
            return;

        var scrollSpeed = 350 * elapsed;

        if (FlxG.keys.pressed.UP)
            scrollChangelog(-scrollSpeed);

        if (FlxG.keys.pressed.DOWN)
            scrollChangelog(scrollSpeed);

        if (FlxG.mouse.wheel != 0)
            scrollChangelog(-FlxG.mouse.wheel * 45);

        if (FlxG.keys.justPressed.ENTER)
        {
            acceptUpdate();
            return;
        }

        if (
            FlxG.keys.justPressed.ESCAPE
            || FlxG.keys.justPressed.BACKSPACE
        )
        {
            declineUpdate();
            return;
        }

        #if android
        if (FlxG.android.justPressed.BACK)
        {
            declineUpdate();
            return;
        }
        #end
    }

    override public function destroy():Void
    {
        if (changelogCamera != null)
        {
            FlxG.cameras.remove(changelogCamera, true);
            changelogCamera = null;
        }

        if (checkerBackdrop != null)
        {
            checkerBackdrop.destroy();
            checkerBackdrop = null;
        }

        virtualPad = null;
        changelogText = null;

        super.destroy();
    }
}
