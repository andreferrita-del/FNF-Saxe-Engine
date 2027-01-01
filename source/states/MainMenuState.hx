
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
import flixel.graphics.frames.FlxAtlasFrames;

import backend.ModAssetOverride;

import lime.app.Application;

import openfl.net.URLLoader;
import openfl.net.URLRequest;
import openfl.events.Event;
import openfl.events.IOErrorEvent;

import options.OptionsState;
import states.UpdatePromptState;

class MainMenuState extends FlxState
{
    public static var curSelected:Int = 0;
    public static var updateCheckStarted:Bool = false;

    private static inline var CHANGELOG_URL:String =
        "https://raw.githubusercontent.com/andreferrita-del/FNF-Saxe-Engine/main/changelog.md";

    private static inline var RELEASES_URL:String =
        "https://github.com/andreferrita-del/FNF-Saxe-Engine/releases";

    private var menuItems:FlxTypedGroup<FlxSprite>;

    private var options:Array<String> = [
        "story_mode",
        "freeplay",
        "mods",
        "donate",
        "hitbox"
    ];

    private var selectedSomething:Bool = false;

    private var hitboxText:FlxText;

    private var background:FlxSprite;
    private var magenta:FlxSprite;
    private var overlay:FlxSprite;

    // Menu movement
    private var menuBaseY:Float = 230;
    private var menuSpacing:Float = 120;
    private var menuSlideOffset:Float = 12;

    override public function create():Void
    {
        super.create();

        selectedSomething = false;
        FlxG.mouse.visible = true;

        // Background
        background = new FlxSprite();

        loadModGraphic(
        background,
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

        loadModGraphic(
        magenta,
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

        // Menu sprites
        menuItems = new FlxTypedGroup<FlxSprite>();
        add(menuItems);

        for (i in 0...options.length)
        {
            var name = options[i];

            var item = new FlxSprite();

            var imagePath =
                "assets/images/mainmenu/menu_" +
                name + ".png";

            var xmlPath =
                "assets/images/mainmenu/menu_" +
                name + ".xml";

            item.frames = loadModAtlas(
                imagePath,
                xmlPath
            );

            item.animation.addByPrefix(
                "idle",
                name + " basic",
                24,
                true
            );

            item.animation.addByPrefix(
                "selected",
                name + " white",
                24,
                true
            );

            item.animation.play("idle");

            item.scale.set(0.65, 0.65);
            item.updateHitbox();

            item.x = (FlxG.width - item.width) / 2;
            item.y = menuBaseY + (i * menuSpacing);

            item.ID = i;
            item.antialiasing = true;

            menuItems.add(item);
        }

        // Version
        var version = new FlxText(
            12,
            FlxG.height - 30,
            FlxG.width,
            "Saxe Engine " + Application.current.meta.get("version")
        );

        version.setFormat(
            null,
            14,
            FlxColor.GRAY,
            FlxTextAlign.LEFT
        );

        add(version);

        // Initial selection
        if (curSelected < 0 || curSelected >= options.length)
            curSelected = 0;

        changeItem(0);

        // Music
        playModMusic(
            "assets/music/freakyMenu.ogg",
            0.7,
            true
        );

        // Update checker
        if (!updateCheckStarted)
        {
            updateCheckStarted = true;
            checkForUpdates();
        }

        hitboxText = new FlxText(
            0,
            FlxG.height - 70,
            FlxG.width,
            ""
        );

        hitboxText.setFormat(
            null,
            32,
            FlxColor.BLACK,
            FlxTextAlign.CENTER
        );

        hitboxText.alpha = 0;
        add(hitboxText);
    }

    private function loadModAtlas(
    imagePath:String,
    xmlPath:String
):FlxAtlasFrames
{
    var modImage = ModAssetOverride.resolve(imagePath);
    var modXML = ModAssetOverride.resolve(xmlPath);

    if (modImage != null && modXML != null)
    {
        return FlxAtlasFrames.fromSparrow(
            modImage,
            modXML
        );
    }

    return FlxAtlasFrames.fromSparrow(
        imagePath,
        xmlPath
    );
}

private function loadModGraphic(sprite:FlxSprite, path:String):Void
{
    if (!ModAssetOverride.loadGraphic(sprite, path))
        sprite.loadGraphic(path);
}

private function playModMusic(
    path:String,
    volume:Float = 1,
    looped:Bool = false
):Void
{
    var replacement = ModAssetOverride.resolve(path);

    #if sys
    if (replacement != null)
    {
        FlxG.sound.playMusic(replacement, volume, looped);
        return;
    }
    #end

    FlxG.sound.playMusic(path, volume, looped);
}

private function playModSound(
    path:String,
    volume:Float = 1
):Void
{
    var replacement = ModAssetOverride.resolve(path);

    #if sys
    if (replacement != null)
    {
        FlxG.sound.play(replacement, volume);
        return;
    }
    #end

    FlxG.sound.play(path, volume);
}

    // UPDATE CHECKER

    private function checkForUpdates():Void
    {
        var loader = new URLLoader();

        loader.addEventListener(Event.COMPLETE, function(e:Event):Void
        {
            var data:String = Std.string(loader.data);

            trace("UPDATE: Changelog received");

            if (data == null || data.length == 0)
            {
                trace("UPDATE ERROR: Empty changelog");
                updateCheckStarted = false;
                return;
            }

            var lines = data.split("\n");

            if (lines.length == 0)
            {
                trace("UPDATE ERROR: No lines");
                updateCheckStarted = false;
                return;
            }

            var firstLine = StringTools.trim(
                StringTools.replace(lines[0], "\r", "")
            );

            trace("UPDATE: First line = " + firstLine);

            if (!StringTools.startsWith(firstLine, "Version:"))
            {
                trace("UPDATE ERROR: Invalid version format");
                updateCheckStarted = false;
                return;
            }

            var latestVersion = StringTools.trim(
                firstLine.substr("Version:".length)
            );

            var installedVersion = Std.string(
                Application.current.meta.get("version")
            );

            trace("UPDATE: Latest = " + latestVersion);
            trace("UPDATE: Installed = " + installedVersion);

            if (isNewerVersion(latestVersion, installedVersion))
            {
                trace("UPDATE: New version detected!");

                Application.current.window.alert(
                    "A new update was detected!\n\nInstalled: "
                    + installedVersion
                    + "\nLatest: "
                    + latestVersion,
                    "Saxe Engine - Update Checker"
                );

                FlxG.switchState(
                    () -> new UpdatePromptState(
                        latestVersion,
                        installedVersion,
                        RELEASES_URL,
                        data
                    )
                );
            }
            else
            {
                trace("UPDATE: No update available");
            }
        });

        loader.addEventListener(IOErrorEvent.IO_ERROR, function(e:IOErrorEvent):Void
        {
            trace("UPDATE ERROR: " + e.text);
            updateCheckStarted = false;
        });

        try
        {
            loader.load(new URLRequest(CHANGELOG_URL));
        }
        catch (e:Dynamic)
        {
            trace("UPDATE ERROR: " + Std.string(e));
            updateCheckStarted = false;
        }
    }

    private function isNewerVersion(
        latest:String,
        installed:String
    ):Bool
    {
        var latestParts = latest.split(".");
        var installedParts = installed.split(".");

        var count = Std.int(
            Math.max(latestParts.length, installedParts.length)
        );

        for (i in 0...count)
        {
            var latestPart = i < latestParts.length
                ? Std.parseInt(latestParts[i])
                : 0;

            var installedPart = i < installedParts.length
                ? Std.parseInt(installedParts[i])
                : 0;

            if (latestPart == null || installedPart == null)
                return false;

            if (latestPart > installedPart)
                return true;

            if (latestPart < installedPart)
                return false;
        }

        return false;
    }

    override public function update(elapsed:Float):Void
    {
        super.update(elapsed);

        // Music volume
        if (FlxG.sound.music != null)
        {
            if (FlxG.sound.music.volume < 0.8)
            {
                FlxG.sound.music.volume += 0.5 * elapsed;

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
        menuItems.forEach(function(item:FlxSprite)
        {
            if (FlxG.mouse.overlaps(item))
            {
                if (curSelected != item.ID)
                {
                    playSound("scrollMenu");
                    changeItem(item.ID - curSelected);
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
            selectItem();
    }

    // Smooth menu movement
    private function changeItem(change:Int):Void
    {
        curSelected += change;

        while (curSelected >= options.length)
            curSelected -= options.length;

        while (curSelected < 0)
            curSelected += options.length;

        menuItems.forEach(function(item:FlxSprite)
        {
            var selected:Bool = item.ID == curSelected;

            FlxTween.cancelTweensOf(item);

            var targetY:Float =
                menuBaseY + (item.ID * menuSpacing);

            if (selected)
            {
                item.animation.play("selected", true);
                item.scale.set(0.72, 0.72);

                targetY -= menuSlideOffset;
            }
            else
            {
                item.animation.play("idle", true);
                item.scale.set(0.65, 0.65);
            }

            FlxTween.tween(
                item,
                {y: targetY},
                0.18,
                {
                    ease: FlxEase.quadOut
                }
            );
        });
    }

    private function selectItem():Void
    {
        if (selectedSomething)
            return;

        // Donate
        if (curSelected == 3)
        {
            FlxG.openURL(
                "https://github.com/andreferrita-del/FNF-Saxe-Engine/"
            );

            return;
        }

        // Hitbox
        if (curSelected == 4)
        {
            toggleHitbox();
            return;
        }

        selectedSomething = true;

        playSound("confirmMenu");

        FlxTween.tween(
            magenta,
            {alpha: 0.8},
            0.25,
            {
                ease: FlxEase.quadOut
            }
        );

        // Fade other options
        menuItems.forEach(function(item:FlxSprite)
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
                    {x: 0.85, y: 0.85},
                    0.3,
                    {
                        ease: FlxEase.quadOut
                    }
                );
            }
        });

        new FlxTimer().start(2.0, function(timer)
        {
            switch (curSelected)
            {
                case 0:
                    FlxG.switchState(
                        () -> new StoryMenuState()
                    );

                case 1:
                    FlxG.switchState(
                        () -> new FreeplayState()
                    );

                case 2:
                    openSubState(new states.ModsSubState());
            }
        });
    }

    private function playSound(name:String):Void
    {
        playModSound(
        "assets/sounds/menus/" + name + ".ogg",
        0.7
        );
    }

    private function toggleHitbox():Void
    {
        var visible:Bool =
            !(FlxG.save.data.hitboxVisible != false);

        FlxG.save.data.hitboxVisible = visible;
        FlxG.save.flush();

        playSound("confirmMenu");

        FlxTween.cancelTweensOf(hitboxText);

        hitboxText.text = "HITBOX: " + (visible ? "ON" : "OFF");
        hitboxText.alpha = 1;

        FlxTween.tween(
            hitboxText,
            {alpha: 0},
            0.5,
            {
                startDelay: 1
            }
        );
    }
}
