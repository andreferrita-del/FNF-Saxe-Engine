
package states;

using StringTools;

import flixel.FlxG;
import flixel.FlxState;
import flixel.FlxSprite;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import flixel.group.FlxGroup.FlxTypedGroup;

#if mobile
import flixel.ui.FlxVirtualPad;
import flixel.ui.FlxVirtualPad.FlxDPadMode;
import flixel.ui.FlxVirtualPad.FlxActionMode;
#end 
    
import backend.SaxeWeek;

class FreeplayState extends FlxState
{
    private var weeks:Array<SaxeWeek> = [];
    private var songs:Array<FreeplaySong> = [];

    private var songGroup:FlxTypedGroup<FlxText>;
    private var background:FlxSprite;
    private var titleText:FlxText;
    private var infoText:FlxText;
    private var difficultyText:FlxText;
    private var helpText:FlxText;

    private var curSelected:Int = 0;
    private var curDifficulty:Int = 0;

    private var difficulties:Array<String> = ["Easy", "Normal", "Hard"];

    #if mobile
    private var mobilePad:FlxVirtualPad;
    #end

    override public function create():Void
    {
        super.create();

        persistentUpdate = true;

        loadWeeks();
        createBackground();
        createHeader();
        createSongList();
        createInformation();
        createHelpText();

        #if mobile
        createMobileControls();
        #end

        if (songs.length > 0)
            changeSelection(0, false);
        else
            showEmptyMessage();
    }

    private function loadWeeks():Void
    {
        weeks = SaxeWeek.loadAll();
        songs = [];

        for (weekIndex in 0...weeks.length)
        {
            var week:SaxeWeek = weeks[weekIndex];

            if (week == null || week.songs == null)
                continue;

            for (song in week.songs)
            {
                if (song == null || song.name == null)
                    continue;

                var character = song.character;

                if (character == null || character.length == 0)
                    character = "bf";

                songs.push(new FreeplaySong(
                    song.name,
                    character,
                    weekIndex,
                    week.weekName,
                    song.color
                ));
            }
        }
    }

    private function createBackground():Void
    {
        background = new FlxSprite();

        background.loadGraphic("assets/images/menu-ui/menuDesat.png");
        background.setGraphicSize(FlxG.width, FlxG.height);
        background.updateHitbox();
        background.antialiasing = true;
        background.color = FlxColor.fromRGB(146, 113, 253);

        add(background);
    }

    private function createHeader():Void
    {
        titleText = new FlxText(0, 25, FlxG.width, "FREEPLAY", 42);
        titleText.setFormat(
            null,
            42,
            FlxColor.WHITE,
            CENTER,
            FlxTextBorderStyle.OUTLINE,
            FlxColor.BLACK
        );

        add(titleText);
    }

    private function createSongList():Void
    {
        songGroup = new FlxTypedGroup<FlxText>();
        add(songGroup);

        for (i in 0...songs.length)
        {
            var songText = new FlxText(
                80,
                125 + (i * 55),
                650,
                songs[i].songName,
                30
            );

            songText.setFormat(
                null,
                30,
                FlxColor.WHITE,
                LEFT,
                FlxTextBorderStyle.OUTLINE,
                FlxColor.BLACK
            );

            songText.ID = i;
            songGroup.add(songText);
        }
    }

    private function createInformation():Void
    {
        infoText = new FlxText(0, 90, FlxG.width - 40, "", 22);
        infoText.setFormat(
            null,
            22,
            FlxColor.WHITE,
            RIGHT,
            FlxTextBorderStyle.OUTLINE,
            FlxColor.BLACK
        );

        add(infoText);

        difficultyText = new FlxText(
            0,
            FlxG.height - 110,
            FlxG.width,
            "",
            28
        );

        difficultyText.setFormat(
            null,
            28,
            FlxColor.WHITE,
            CENTER,
            FlxTextBorderStyle.OUTLINE,
            FlxColor.BLACK
        );

        add(difficultyText);
    }

    private function createHelpText():Void
    {
        helpText = new FlxText(
            0,
            FlxG.height - 35,
            FlxG.width,
            "UP/DOWN: SELECT    LEFT/RIGHT: DIFFICULTY    ENTER: PLAY    ESC: BACK",
            14
        );

        helpText.setFormat(null, 14, FlxColor.WHITE, CENTER);
        add(helpText);
    }

    

#if mobile
private function createMobileControls():Void
{
    mobilePad = new FlxVirtualPad(
        FlxDPadMode.UP_DOWN,
        FlxActionMode.A_B
    );

    var margin:Float = 24;

    // D-PAD: default HaxeFlixel size
    mobilePad.dPad.scale.set(1, 1);
    mobilePad.dPad.updateHitbox();

    mobilePad.dPad.x = margin;
    mobilePad.dPad.y =
        FlxG.height - mobilePad.dPad.height - margin;

    // BUTTON A
    mobilePad.buttonA.scale.set(1, 1);
    mobilePad.buttonA.updateHitbox();

    mobilePad.buttonA.x =
        FlxG.width - mobilePad.buttonA.width - margin;

    mobilePad.buttonA.y =
        FlxG.height - mobilePad.buttonA.height - margin;

    // BUTTON B
    mobilePad.buttonB.scale.set(1, 1);
    mobilePad.buttonB.updateHitbox();

    mobilePad.buttonB.x = mobilePad.buttonA.x;

    mobilePad.buttonB.y =
        mobilePad.buttonA.y - mobilePad.buttonB.height - 15;

    add(mobilePad);
}
#end

    private function showEmptyMessage():Void
    {
        var emptyText = new FlxText(
            0,
            FlxG.height / 2 - 20,
            FlxG.width,
            "NO SONGS FOUND",
            32
        );

        emptyText.setFormat(null, 32, FlxColor.WHITE, CENTER);
        add(emptyText);
    }

    private function changeSelection(
        change:Int = 0,
        updateDifficulty:Bool = true
    ):Void
    {
        if (songs.length == 0)
            return;

        curSelected += change;

        if (curSelected < 0)
            curSelected = songs.length - 1;

        if (curSelected >= songs.length)
            curSelected = 0;

        var selectedSong = songs[curSelected];

        background.color = selectedSong.color;

        for (item in songGroup.members)
        {
            if (item == null)
                continue;

            item.alpha = 0.55;
            item.color = FlxColor.WHITE;

            if (item.ID == curSelected)
            {
                item.alpha = 1;
                item.color = FlxColor.YELLOW;
            }
        }

        infoText.text =
            "SONG: " + selectedSong.songName +
            "\nWEEK: " + selectedSong.weekName +
            "\nCHARACTER: " + selectedSong.character;

        if (updateDifficulty)
            loadDifficulties();

        updateDifficultyText();
    }

    private function loadDifficulties():Void
    {
        difficulties = ["Normal"];

        if (curSelected < 0 || curSelected >= songs.length)
            return;

        var weekIndex = songs[curSelected].week;

        if (weekIndex < 0 || weekIndex >= weeks.length)
            return;

        var week = weeks[weekIndex];

        if (week.difficulties == null || week.difficulties.length == 0)
            return;

        var parsed:Array<String> = week.difficulties;
        var result:Array<String> = [];

        for (difficulty in parsed)
        {
            var value = StringTools.trim(difficulty);

            if (value.length > 0)
                result.push(value);
        }

        if (result.length > 0)
            difficulties = result;

        if (curDifficulty >= difficulties.length)
            curDifficulty = 0;
    }

    private function changeDifficulty(change:Int):Void
    {
        if (difficulties.length == 0)
            return;

        curDifficulty += change;

        if (curDifficulty < 0)
            curDifficulty = difficulties.length - 1;

        if (curDifficulty >= difficulties.length)
            curDifficulty = 0;

        updateDifficultyText();
    }

    private function updateDifficultyText():Void
    {
        if (difficulties.length == 0)
            return;

        difficultyText.text = "< " + difficulties[curDifficulty] + " >";
    }

    private function selectSong():Void
    {
        if (songs.length == 0)
            return;

        var song = songs[curSelected];

        trace("Song: " + song.songName);
        trace("Week: " + song.weekName);
        trace("Difficulty: " + difficulties[curDifficulty]);

        FlxG.switchState(
            () -> new PlayState(
            
            )
        );
    }

    private function goBack():Void
    {
        FlxG.switchState(() -> new MainMenuState());
    }

    override public function update(elapsed:Float):Void
    {
        super.update(elapsed);

        if (songs.length == 0)
        {
            if (FlxG.keys.justPressed.ESCAPE)
                goBack();

            return;
        }

        var up = FlxG.keys.justPressed.UP;
        var down = FlxG.keys.justPressed.DOWN;
        var left = FlxG.keys.justPressed.LEFT;
        var right = FlxG.keys.justPressed.RIGHT;
        var accept = FlxG.keys.justPressed.ENTER;
        var back = FlxG.keys.justPressed.ESCAPE;

        #if mobile
        up = up || mobilePad.buttonUp.justPressed;
        down = down || mobilePad.buttonDown.justPressed;
        accept = accept || mobilePad.buttonA.justPressed;
        back = back || mobilePad.buttonB.justPressed;
        #end

        if (up)
            changeSelection(-1);

        if (down)
            changeSelection(1);

        if (left)
            changeDifficulty(-1);

        if (right)
            changeDifficulty(1);

        if (FlxG.mouse.wheel != 0)
            changeSelection(-FlxG.mouse.wheel);

       /* if (FlxG.mouse.justPressed)
        {
            var mousePosition = FlxG.mouse.getWorldPosition();

            for (item in songGroup.members)
            {
                if (item != null && item.overlapsPoint(mousePosition))
                {
                    if (curSelected == item.ID)
                        selectSong();
                    else
                        changeSelection(item.ID - curSelected);

                    break;
                }
            }
        }*/

        if (accept)
            selectSong();

        if (back)
            goBack();
    }
}

class FreeplaySong
{
    public var songName:String;
    public var character:String;
    public var week:Int;
    public var weekName:String;
    public var color:Int;

    public function new(
        songName:String,
        character:String,
        week:Int,
        weekName:String,
        ?color:Int = -7179779
    )
    {
        this.songName = songName;
        this.character = character;
        this.week = week;
        this.weekName = weekName;
        this.color = color;
    }
}
