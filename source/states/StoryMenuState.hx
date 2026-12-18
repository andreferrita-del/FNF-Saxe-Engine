
package states;

import backend.SaxeWeek;

import flixel.FlxG;
import flixel.FlxState;
import flixel.FlxSprite;
import flixel.text.FlxText;
import flixel.text.FlxText.FlxTextAlign;
import flixel.util.FlxColor;

#if mobile
import flixel.ui.FlxVirtualPad;
import flixel.ui.FlxVirtualPad.FlxDPadMode;
import flixel.ui.FlxVirtualPad.FlxActionMode;
#end

class StoryMenuState extends FlxState
{
    public static var curWeek:Int = 0;
    public static var curDifficulty:Int = 1;

    public static var weekCompleted:Map<String, Bool> =
        new Map<String, Bool>();

    var weeks:Array<SaxeWeek> = [];
    var weekTexts:Array<FlxText> = [];

    var titleText:FlxText;
    var weekTitle:FlxText;
    var songsText:FlxText;
    var difficultyText:FlxText;
    var characterText:FlxText;
    var emptyText:FlxText;

    var background:FlxSprite;
    var selected:Bool = false;

    #if mobile
    var mobilePad:FlxVirtualPad;
    #end

    override public function create():Void
    {
        super.create();

        FlxG.mouse.visible = true;

        weeks = SaxeWeek.loadAll();

        background = new FlxSprite();
        background.loadGraphic("assets/images/menu-ui/menuBG.png");
        background.setGraphicSize(FlxG.width, FlxG.height);
        background.updateHitbox();
        background.screenCenter();

        add(background);

        var darkOverlay:FlxSprite = new FlxSprite()
            .makeGraphic(
                FlxG.width,
                FlxG.height,
                0x99000000
            );

        add(darkOverlay);

        titleText = new FlxText(
            0,
            20,
            FlxG.width,
            "STORY MODE"
        );

        titleText.setFormat(
            null,
            36,
            FlxColor.WHITE,
            FlxTextAlign.CENTER
        );

        add(titleText);

        if (weeks.length == 0)
        {
            emptyText = new FlxText(
                0,
                250,
                FlxG.width,
                "NO WEEKS FOUND\n\nPut your week JSON files in:\nassets/data/weeks/"
            );

            emptyText.setFormat(
                null,
                22,
                FlxColor.WHITE,
                FlxTextAlign.CENTER
            );

            add(emptyText);
        }
        else
        {
            if (curWeek >= weeks.length || curWeek < 0)
                curWeek = 0;

            createWeekList();
            createInformation();
            updateWeek();
        }

        #if mobile
        createMobileControls();
        #end
    }

    #if mobile
    
#if mobile
function createMobileControls():Void
{
    mobilePad = new FlxVirtualPad(
        FlxDPadMode.FULL,
        FlxActionMode.A_B_X_Y
    );

    var margin:Float = 24;

    // D-PAD: default HaxeFlixel size
    mobilePad.dPad.scale.set(1, 1);
    mobilePad.dPad.updateHitbox();

    mobilePad.dPad.x = margin;
    mobilePad.dPad.y =
        FlxG.height - mobilePad.dPad.height - margin;

    // ACTION BUTTONS: default HaxeFlixel size
    for (button in [
        mobilePad.buttonA,
        mobilePad.buttonB,
        mobilePad.buttonX,
        mobilePad.buttonY
    ])
    {
        if (button == null)
            continue;

        button.scale.set(1, 1);
        button.updateHitbox();
    }

    // Position action buttons on the right side
    mobilePad.buttonA.x =
        FlxG.width - mobilePad.buttonA.width - margin;

    mobilePad.buttonA.y =
        FlxG.height - mobilePad.buttonA.height - margin;

    mobilePad.buttonB.x =
        mobilePad.buttonA.x;

    mobilePad.buttonB.y =
        mobilePad.buttonA.y - mobilePad.buttonB.height - 12;

    mobilePad.buttonX.x =
        mobilePad.buttonA.x - mobilePad.buttonX.width - 12;

    mobilePad.buttonX.y =
        mobilePad.buttonA.y;

    mobilePad.buttonY.x =
        mobilePad.buttonX.x;

    mobilePad.buttonY.y =
        mobilePad.buttonB.y;

    add(mobilePad);
}
#end


    function createWeekList():Void
    {
        var startY:Float = 150;

        for (i in 0...weeks.length)
        {
            var item:FlxText = new FlxText(
                30,
                startY + i * 55,
                350,
                weeks[i].weekName
            );

            item.setFormat(
                null,
                24,
                FlxColor.WHITE,
                FlxTextAlign.LEFT
            );

            item.ID = i;

            weekTexts.push(item);
            add(item);
        }
    }

    function createInformation():Void
    {
        weekTitle = new FlxText(400, 160, 450, "");

        weekTitle.setFormat(
            null,
            32,
            FlxColor.YELLOW,
            FlxTextAlign.CENTER
        );

        add(weekTitle);

        characterText = new FlxText(400, 220, 450, "");

        characterText.setFormat(
            null,
            20,
            FlxColor.WHITE,
            FlxTextAlign.CENTER
        );

        add(characterText);

        songsText = new FlxText(400, 290, 450, "");

        songsText.setFormat(
            null,
            22,
            FlxColor.WHITE,
            FlxTextAlign.CENTER
        );

        add(songsText);

        difficultyText = new FlxText(400, 520, 450, "");

        difficultyText.setFormat(
            null,
            24,
            FlxColor.YELLOW,
            FlxTextAlign.CENTER
        );

        add(difficultyText);

        var footer:FlxText = new FlxText(
            0,
            FlxG.height - 35,
            FlxG.width,
            "UP/DOWN: WEEK   LEFT/RIGHT: DIFFICULTY   ENTER/A: SELECT   ESC/B: BACK"
        );

        footer.setFormat(
            null,
            12,
            FlxColor.WHITE,
            FlxTextAlign.CENTER
        );

        add(footer);
    }

    override public function update(elapsed:Float):Void
    {
        super.update(elapsed);

        if (selected)
            return;

        if (weeks.length == 0)
        {
            var emptyBack:Bool = FlxG.keys.justPressed.ESCAPE;

            #if mobile
            emptyBack = emptyBack ||
                mobilePad.buttonB.justPressed;
            #end

            if (emptyBack)
                FlxG.switchState(() -> new MainMenuState());

            return;
        }

        var up:Bool = FlxG.keys.justPressed.UP;
        var down:Bool = FlxG.keys.justPressed.DOWN;

        var left:Bool = FlxG.keys.justPressed.LEFT;
        var right:Bool = FlxG.keys.justPressed.RIGHT;

        var accept:Bool =
            FlxG.keys.justPressed.ENTER ||
            FlxG.keys.justPressed.SPACE;

        var back:Bool = FlxG.keys.justPressed.ESCAPE;

        #if mobile
        up = up || mobilePad.buttonUp.justPressed;
        down = down || mobilePad.buttonDown.justPressed;

        left = left || mobilePad.buttonLeft.justPressed;
        right = right || mobilePad.buttonRight.justPressed;

        accept = accept || mobilePad.buttonA.justPressed;
        back = back || mobilePad.buttonB.justPressed;
        #end

        if (up)
            changeWeek(-1);

        if (down)
            changeWeek(1);

        if (left)
            changeDifficulty(-1);

        if (right)
            changeDifficulty(1);

        if (back)
        {
            FlxG.switchState(
                () -> new MainMenuState()
            );

            return;
        }

        if (accept)
            selectWeek();
    }

    function changeWeek(change:Int):Void
    {
        if (weeks.length == 0)
            return;

        curWeek += change;

        if (curWeek >= weeks.length)
            curWeek = 0;

        if (curWeek < 0)
            curWeek = weeks.length - 1;

        updateWeek();

        FlxG.sound.play(
            "assets/sounds/menus/scrollMenu.ogg",
            0.7
        );
    }

    function changeDifficulty(change:Int):Void
    {
        var difficulties:Array<String> =
            weeks[curWeek].difficulties;

        if (difficulties.length == 0)
            return;

        curDifficulty += change;

        if (curDifficulty >= difficulties.length)
            curDifficulty = 0;

        if (curDifficulty < 0)
            curDifficulty = difficulties.length - 1;

        updateWeek();

        FlxG.sound.play(
            "assets/sounds/menus/scrollMenu.ogg",
            0.7
        );
    }

    function updateWeek():Void
    {
        if (weeks.length == 0)
            return;

        var week:SaxeWeek = weeks[curWeek];

        for (item in weekTexts)
        {
            item.color = item.ID == curWeek
                ? FlxColor.YELLOW
                : FlxColor.WHITE;
        }

        weekTitle.text = week.storyName.toUpperCase();

        characterText.text =
            "CHARACTERS: " +
            week.weekCharacters.join(" / ");

        songsText.text = "TRACKLIST\n\n";

        for (song in week.songs)
        {
            songsText.text +=
                song.name.toUpperCase() + "\n";
        }

        if (week.difficulties.length > 0)
        {
            if (curDifficulty >= week.difficulties.length ||
                curDifficulty < 0)
            {
                curDifficulty = 0;
            }

            difficultyText.text =
                "< " +
                week.difficulties[curDifficulty].toUpperCase() +
                " >";
        }
        else
        {
            difficultyText.text = "NO DIFFICULTIES";
        }
    }

    function selectWeek():Void
    {
        if (weeks.length == 0)
            return;

        var week:SaxeWeek = weeks[curWeek];

        if (week.songs.length == 0)
        {
            trace("This week has no songs.");
            return;
        }

        selected = true;

        FlxG.sound.play(
            "assets/sounds/menus/confirmMenu.ogg",
            0.7
        );

        trace("Selected week: " + week.fileName);

        if (week.difficulties.length > 0)
        {
            trace(
                "Difficulty: " +
                week.difficulties[curDifficulty]
            );
        }

        FlxG.switchState(
            () -> new PlayState()
        );
    }
}
