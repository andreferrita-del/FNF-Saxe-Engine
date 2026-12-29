
package states;

import flixel.FlxG;
import flixel.FlxCamera;
import flixel.FlxState;
import flixel.FlxSprite;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import flixel.tweens.FlxTween;
import flixel.tweens.FlxEase;

import openfl.Lib;
import openfl.net.URLRequest;
import openfl.display.BitmapData;
import openfl.geom.Rectangle;

#if mobile
import ui.FlxVirtualPad;
import ui.FlxVirtualPad.FlxDPadMode;
import ui.FlxVirtualPad.FlxActionMode;
#end

class UpdatePromptState extends FlxState
{
    var latestVersion:String;
    var installedVersion:String;
    var releaseURL:String;
    var changelog:String;

    #if mobile
    var virtualPad:FlxVirtualPad;
    #end
        
    var changelogText:FlxText;
    var changelogCamera:FlxCamera;

    var checker:FlxSprite;
    var checkerTween:FlxTween;

    var answered:Bool = false;
    var maxScroll:Float = 0;

    public function new(
        latest:String,
        installed:String,
        url:String,
        fullChangelog:String
    )
    {
        super();

        latestVersion = latest;
        installedVersion = installed;
        releaseURL = url;
        changelog = fullChangelog;
    }

    override public function create():Void
    {
        super.create();

        FlxG.mouse.visible = true;

        createChecker();

        var message = new FlxText(
            0,
            12,
            FlxG.width,
            "Update detected, do you want to update?"
        );

        message.setFormat(null, 20, FlxColor.WHITE, CENTER);
        add(message);

        var versionText = new FlxText(
            0,
            48,
            FlxG.width,
            "Installed: " + installedVersion
            + "    Latest: " + latestVersion
        );

        versionText.setFormat(null, 14, FlxColor.GRAY, CENTER);
        add(versionText);

        var changelogTitle = new FlxText(
            20,
            88,
            FlxG.width - 40,
            "CHANGELOG"
        );

        changelogTitle.setFormat(null, 18, FlxColor.YELLOW, CENTER);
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

        changelogText.setFormat(null, 16, FlxColor.WHITE, LEFT);
        changelogText.cameras = [changelogCamera];

        add(changelogText);

        maxScroll = Math.max(
            0,
            changelogText.height - changelogCamera.height
        );

        #if mobile

        virtualPad = new FlxVirtualPad(
            FlxDPadMode.NONE,
            FlxActionMode.A_B
        );

        if (virtualPad.buttonA != null)
            virtualPad.buttonA.onDown.callback = acceptUpdate;

        if (virtualPad.buttonB != null)
            virtualPad.buttonB.onDown.callback = declineUpdate;

        add(virtualPad);

        #end
    }

    function createChecker():Void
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

        checker = new FlxSprite();

        checker.loadGraphic(bitmap);
        checker.setGraphicSize(
            FlxG.width + 128,
            FlxG.height + 128
        );

        checker.updateHitbox();
        checker.alpha = 0.35;
        checker.scrollFactor.set(0, 0);

        add(checker);

        moveChecker();
    }

    function moveChecker():Void
    {
        if (checker == null || answered)
            return;

        var targetX = FlxG.random.float(-64, 64);
        var targetY = FlxG.random.float(-64, 64);

        checkerTween = FlxTween.tween(
            checker,
            {
                x: targetX,
                y: targetY
            },
            FlxG.random.float(5, 9),
            {
                ease: FlxEase.sineInOut,
                onComplete: function(tween:FlxTween)
                {
                    moveChecker();
                }
            }
        );
    }

    function acceptUpdate():Void
    {
        if (answered)
            return;

        answered = true;

        Lib.getURL(new URLRequest(releaseURL));

        returnToMenu();
    }

    function declineUpdate():Void
    {
        if (answered)
            return;

        answered = true;

        returnToMenu();
    }

    function returnToMenu():Void
    {
        if (checkerTween != null)
        {
            checkerTween.cancel();
            checkerTween = null;
        }

        FlxG.switchState(() -> new MainMenuState());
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
        /*

        #if android
        if (FlxG.android.justPressed.BACK)
        {
            declineUpdate();
            return;
        }
        #end*/
    }

    override public function destroy():Void
    {
        if (checkerTween != null)
        {
            checkerTween.cancel();
            checkerTween = null;
        }

        if (changelogCamera != null)
        {
            FlxG.cameras.remove(changelogCamera, true);
            changelogCamera = null;
        }

        checker = null;
        
        #if mobile 
        virtualPad = null;
        #end
            
        changelogText = null;

        super.destroy();
    }
}
