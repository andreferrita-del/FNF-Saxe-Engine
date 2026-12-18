
package;

import flixel.FlxG;
import flixel.FlxState;
import flixel.FlxSprite;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import flixel.math.FlxPoint;
import flixel.ui.FlxButton;
import flixel.math.FlxMath;
import flixel.input.keyboard.FlxKey;
import Song.SwagSong;
import openfl.utils.Assets;
import Song.SaxeNote;
import states.MainMenuState;
import flixel.FlxCamera;
import characters.Character;
import stages.StageManager;

class PlayState extends FlxState
{
    public static var SONG:SwagSong;

    public static var instance:PlayState;

    public var curBeat:Int = -1;
    public var lastBeat:Int = -1;

    public static var STRUM_X:Float = 42;
    public static var STRUM_X_MIDDLESCROLL:Float = -278;

    public var notes:FlxTypedGroup<Note>;
    public var strumLineNotes:FlxTypedGroup<StrumNote>;
    public var playerStrums:FlxTypedGroup<StrumNote>;
    public var opponentStrums:FlxTypedGroup<StrumNote>;

    public var unspawnNotes:Array<Note> = [];

    public var songSpeed:Float = 1;
    public var spawnTime:Float = 2000;

    public var health:Float = 1;
    public var combo:Int = 0;
    public var songScore:Int = 0;
    public var songMisses:Int = 0;

#if mobile
var mobileArrows:Array<FlxSprite> = [];
var mobilePressed:Array<Bool> = [false, false, false, false];

// 
var mobileTouchLanes:Map<Int, Int> = new Map<Int, Int>();
#end
    // Camera system
    public var camFollow:FlxPoint;
    public var camFollowPos:FlxPoint;
    public var cameraLerp:Float = 4.5;
    public var cameraEnabled:Bool = true;

    public var camGame:FlxCamera;
    public var camHUD:FlxCamera;
    public var camOther:FlxCamera;

    public var sicks:Int = 0;
    public var goods:Int = 0;
    public var bads:Int = 0;
    public var shits:Int = 0;

    public var stageManager:StageManager;

    public var cpuControlled:Bool = false;
    public var practiceMode:Bool = false;

    public var generatedMusic:Bool = false;
    public var startedCountdown:Bool = false;
    public var endingSong:Bool = false;

    public var downScroll:Bool = false;
    public var middleScroll:Bool = true;

    public var receptorY:Float = 570;
    public var scrollSpeed:Float = 0.45;

    public var scoreTxt:FlxText;
    public var healthTxt:FlxText;
    public var songTxt:FlxText;
    public var songNaming:String;

    // Health Icons
    public var iconP1:FlxSprite;
    public var iconP2:FlxSprite;
    public var iconP1Character:String = "bf";
    public var iconP2Character:String = "dad";
    public var iconP1Tracker:FlxSprite;
    public var iconP2Tracker:FlxSprite;

    #if mobile
var mobileButtons:Array<FlxButton> = [];

var mobileColors:Array<FlxColor> = [
    FlxColor.BLUE,
    FlxColor.LIME,
    FlxColor.PURPLE,
    FlxColor.RED
];
#end

    public var boyfriend:Character;
    public var dad:Character;
    public var gf:Character;
    public var singAnimations:Array<String> = [
    "singLEFT",
    "singDOWN",
    "singUP",
    "singRIGHT"
    ];

    public var background:FlxSprite;

    var laneKeys:Array<FlxKey> = [
        FlxKey.LEFT,
        FlxKey.DOWN,
        FlxKey.UP,
        FlxKey.RIGHT
    ];

    var alternateKeys:Array<FlxKey> = [
        FlxKey.A,
        FlxKey.S,
        FlxKey.W,
        FlxKey.D
    ];

    public function new(songming:String)
    {
        super();
        songNaming = songming;
    }

    override public function create():Void
    {
        super.create();

        instance = this;

        createCameras();

        if (SONG == null)
            SONG = Song.loadFromJson(songNaming);

        Conductor.mapBPMChanges(SONG);
        Conductor.changeBPM(SONG.bpm);

        Conductor.songPosition = 0;
        Conductor.lastSongPos = 0;

        songSpeed = SONG.speed;

        // 
background = new FlxSprite();
background.makeGraphic(
    FlxG.width,
    FlxG.height,
    FlxColor.fromRGB(25, 25, 35)
);
add(background);

var stageName:String = SONG.stage;

if (stageName == null || stageName.length == 0)
    stageName = "stage";

stageManager = new StageManager(this);

stageManager.loadStage(stageName);

if (stageManager.cameraZoom > 0)
    camGame.zoom = stageManager.cameraZoom;

trace("Saxe: Loaded Stage: " + stageName);
        
        createCharacters();

        camFollow = FlxPoint.get();
        camFollowPos = FlxPoint.get();

        moveCameraToCharacter(dad);
        camFollowPos.copyFrom(camFollow);

        createReceptors();
        createGroups();
        generateSong();
        createHUD();

        startedCountdown = true;
        generatedMusic = true;

        var musicPath = "assets/data/songs/" +
            Song.formatToSongPath(SONG.song) + ".ogg";

        try
        {
            FlxG.sound.playMusic(musicPath, 1, false);
        }
        catch (e:Dynamic)
        {
            trace("Saxe: " + musicPath + "  Bruh, Not Loaded (bimbimbambam)");
        }
    }

    function createHealthIcons():Void
{
    iconP1 = new FlxSprite();
    iconP2 = new FlxSprite();

    loadHealthIcon(iconP1, iconP1Character, true);
    loadHealthIcon(iconP2, iconP2Character, false);

    iconP1.scrollFactor.set(0, 0);
    iconP2.scrollFactor.set(0, 0);

    iconP1.cameras = [camHUD];
    iconP2.cameras = [camHUD];

    // 
    iconP1.setGraphicSize(75, 75);
    iconP2.setGraphicSize(75, 75);

    iconP1.updateHitbox();
    iconP2.updateHitbox();

    iconP1.x = FlxG.width * 0.5 - 155;
    iconP2.x = FlxG.width * 0.5 + 80;

    iconP1.y = 115;
    iconP2.y = 115;

    add(iconP1);
    add(iconP2);
}

function loadHealthIcon(
    icon:FlxSprite,
    character:String,
    isPlayer:Bool
):Void
{
    var path:String = "assets/images/icons/icon-" + character + ".png";

    if (!Assets.exists(path))
        path = "assets/images/icons/" + character + ".png";

    if (!Assets.exists(path))
        path = "assets/images/icons/icon-face.png";

    if (!Assets.exists(path))
    {
        trace("Saxe: Health icon not found: " + character);
        return;
    }

    var bitmap = Assets.getBitmapData(path);

    var frameWidth:Int = Std.int(bitmap.width / 2);
    var frameHeight:Int = bitmap.height;

    icon.loadGraphic(
        bitmap,
        true,
        frameWidth,
        frameHeight
    );

    icon.animation.add(
        character,
        [0, 1],
        0,
        false
    );

    icon.animation.play(character);

    icon.flipX = isPlayer;

    icon.antialiasing = !character.endsWith("-pixel");

    iconP1Character = isPlayer ? character : iconP1Character;
    iconP2Character = !isPlayer ? character : iconP2Character;
}

public function changeHealthIcon(
    character:String,
    isPlayer:Bool
):Void
{
    if (isPlayer)
    {
        iconP1Character = character;
        loadHealthIcon(iconP1, character, true);
    }
    else
    {
        iconP2Character = character;
        loadHealthIcon(iconP2, character, false);
    }

    if (iconP1 != null)
    {
        iconP1.setGraphicSize(75, 75);
        iconP1.updateHitbox();
    }

    if (iconP2 != null)
    {
        iconP2.setGraphicSize(75, 75);
        iconP2.updateHitbox();
    }
}

function updateHealthIcons():Void
{
    if (iconP1 == null || iconP2 == null)
        return;

    // 
    if (iconP1.animation.curAnim != null)
    {
        iconP1.animation.curAnim.curFrame =
            health < 0.4 ? 1 : 0;
    }

    // 
    if (iconP2.animation.curAnim != null)
    {
        iconP2.animation.curAnim.curFrame =
            health > 1.6 ? 1 : 0;
    }
}


#if mobile
function createMobileArrows():Void
{
    var laneWidth:Float = FlxG.width / 4;

    for (i in 0...4)
    {
        var button = new FlxButton(i * laneWidth, 0);

        var width:Int = Std.int(
            Math.ceil(i == 3 ? FlxG.width - i * laneWidth : laneWidth)
        );

        button.makeGraphic(
            width,
            FlxG.height,
            mobileColors[i]
        );

        button.alpha = 0.30;
        button.scrollFactor.set(0, 0);
        button.cameras = [camHUD];
        button.allowSwiping = false;

        mobileButtons.push(button);
        add(button);
    }
}
#end

#if mobile
function updateMobileArrows():Void
{
    for (i in 0...mobileButtons.length)
    {
        var button = mobileButtons[i];

        if (button.justPressed)
        {
            pressLane(i);
            playReceptorAnimation(i, "pressed");
        }

        if (button.pressed)
        {
            holdLane(i);
            button.alpha = 0.25;
        }
        else
        {
            button.alpha = 0.15;
        }

        if (button.justReleased)
        {
            playReceptorAnimation(i, "static");
        }
    }
}
#end
    
function createCharacters():Void
{
    var player:String = SONG.player1;
    var opponent:String = SONG.player2;
    var girlfriend:String = SONG.gfVersion;

    if (player == null || player.length == 0)
        player = "bf";

    if (opponent == null || opponent.length == 0)
        opponent = "dad";

    if (girlfriend == null || girlfriend.length == 0)
        girlfriend = "gf";

    gf = new Character(
        stageManager.girlfriendPosition.x,
        stageManager.girlfriendPosition.y,
        girlfriend,
        false
    );

    dad = new Character(
        stageManager.opponentPosition.x,
        stageManager.opponentPosition.y,
        opponent,
        false
    );

    boyfriend = new Character(
        stageManager.boyfriendPosition.x,
        stageManager.boyfriendPosition.y,
        player,
        true
    );

    gf.cameras = [camGame];
    dad.cameras = [camGame];
    boyfriend.cameras = [camGame];

    add(gf);
    add(dad);
    add(boyfriend);

    boyfriend.flipX = false;

    if (SONG.song.toLowerCase() == "tutorial"){remove(dad, true);}

    trace("Saxe Characters: Successfully loaded!");
    trace("Boyfriend: " + player);
    trace("Opponent: " + opponent);
    trace("Girlfriend: " + girlfriend);
}

    function playCharacterSing(character:Character, lane:Int):Void
   {
    if (character == null)
        return;

    if (lane < 0 || lane >= singAnimations.length)
        return;

    character.playAnim(singAnimations[lane], true);
   }

    function createGroups():Void
    {
        notes = new FlxTypedGroup<Note>();
        add(notes);
    }

    
function createReceptors():Void
{
    strumLineNotes = new FlxTypedGroup<StrumNote>();
    opponentStrums = new FlxTypedGroup<StrumNote>();
    playerStrums = new FlxTypedGroup<StrumNote>();

    var laneWidth = Note.swagWidth;
    var totalWidth = laneWidth * 4;

    var opponentX = (FlxG.width * 0.25) - totalWidth / 2;
    var playerX = (FlxG.width * 0.75) - totalWidth / 2;

    for (i in 0...4)
    {
        var opponent = new StrumNote(
            opponentX + laneWidth * i,
            receptorY,
            i,
            0
        );

        var player = new StrumNote(
            playerX + laneWidth * i,
            receptorY,
            i,
            1
        );

        opponent.cameras = [camHUD];
        player.cameras = [camHUD];

        opponentStrums.add(opponent);
        playerStrums.add(player);

        strumLineNotes.add(opponent);
        strumLineNotes.add(player);
    }

    add(strumLineNotes);
}
    
public function moveCameraToCharacter(character:Character):Void
{
    if (!cameraEnabled || character == null)
        return;

    var midpoint = character.getMidpoint();

    camFollow.set(
        midpoint.x + character.cameraPosition.x,
        midpoint.y + character.cameraPosition.y
    );

    if (camFollowPos.x == 0 && camFollowPos.y == 0)
        camFollowPos.copyFrom(camFollow);

    midpoint.put();
}

public function updateCameraFollow(elapsed:Float):Void
{
    if (!cameraEnabled || camFollow == null || camFollowPos == null)
        return;

    var lerpAmount = 1 - Math.exp(-cameraLerp * elapsed);

    camFollowPos.x = FlxMath.lerp(
        camFollowPos.x,
        camFollow.x,
        lerpAmount
    );

    camFollowPos.y = FlxMath.lerp(
        camFollowPos.y,
        camFollow.y,
        lerpAmount
    );

    var zoom = camGame.zoom;

    if (zoom <= 0)
        zoom = 1;

    camGame.scroll.set(
        camFollowPos.x - camGame.width / (2 * zoom),
        camFollowPos.y - camGame.height / (2 * zoom)
    );
}

    public function createCameras():Void
  {
    camGame = new FlxCamera();
    camHUD = new FlxCamera();
    camOther = new FlxCamera();

    camGame.bgColor = FlxColor.BLACK;
    camHUD.bgColor = FlxColor.TRANSPARENT;
    camOther.bgColor = FlxColor.TRANSPARENT;

    FlxG.cameras.reset(camGame);

    FlxG.cameras.add(camHUD, false);
    FlxG.cameras.add(camOther, false);

    camGame.zoom = 1;

    camHUD.zoom = 1;
    camOther.zoom = 1;

    FlxG.camera = camGame;
  }

    function generateSong():Void
    {
        unspawnNotes = [];

        for (chartNote in SONG.notes)
        {
            var previous:Note = null;

            var head = new Note(
                chartNote.time,
                chartNote.lane,
                null,
                false,
                chartNote.mustPress
            );

            head.noteType = chartNote.type;
            head.sustainLength = chartNote.sustain;

            var receptor = getReceptor(
                chartNote.mustPress,
                chartNote.lane
            );

            if (receptor != null)
            {
                head.x = receptor.x +
                    (receptor.width - head.width) / 2;
            }

            unspawnNotes.push(head);
            previous = head;

            if (chartNote.sustain > 0)
            {
                var sustainTime = chartNote.time +
                    Conductor.stepCrochet;

                var endTime = chartNote.time +
                    chartNote.sustain;

                while (sustainTime <= endTime)
                {
                    var sustain = new Note(
                        sustainTime,
                        chartNote.lane,
                        previous,
                        true,
                        chartNote.mustPress
                    );

                    sustain.noteType = chartNote.type;
                    sustain.parent = head;

                    if (receptor != null)
                    {
                        sustain.x = receptor.x +
                            (receptor.width - sustain.width) / 2;
                    }

                    head.tail.push(sustain);
                    unspawnNotes.push(sustain);

                    previous = sustain;
                    sustainTime += Conductor.stepCrochet;
                }
            }
        }

        unspawnNotes.sort(function(a, b)
        {
            if (a.strumTime < b.strumTime) return -1;
            if (a.strumTime > b.strumTime) return 1;
            return 0;
        });
    }

    function createHUD():Void
    {
        songTxt = new FlxText(
            10,
            10,
            FlxG.width - 20,
            SONG.song,
            24
        );

        songTxt.setFormat(
            null,
            24,
            FlxColor.WHITE,
            CENTER
        );

        add(songTxt);

        scoreTxt = new FlxText(
            10,
            45,
            FlxG.width - 20,
            "",
            18
        );

        scoreTxt.setFormat(
            null,
            18,
            FlxColor.WHITE,
            CENTER
        );

        add(scoreTxt);

        healthTxt = new FlxText(
            10,
            75,
            FlxG.width - 20,
            "",
            18
        );

        healthTxt.setFormat(
            null,
            18,
            FlxColor.WHITE,
            CENTER
        );

        add(healthTxt);

        healthTxt.cameras = [camHUD];
        scoreTxt.cameras = [camHUD];
        songTxt.cameras = [camHUD];

        createHealthIcons();

        #if mobile
createMobileArrows();
#end
    }

    function getReceptor(player:Bool, lane:Int):StrumNote
    {
        var group = player ? playerStrums : opponentStrums;

        if (lane < 0 || lane >= group.members.length)
            return null;

        return group.members[lane];
    }

    function spawnNotes():Void
    {
        while (
            unspawnNotes.length > 0
            && unspawnNotes[0].strumTime -
                Conductor.songPosition < spawnTime
        )
        {
            var note = unspawnNotes.shift();

            if (note == null)
                continue;

            note.spawned = true;
            notes.add(note);
            note.cameras = [camHUD];
        }
    }

    function updateNotePositions():Void
    {
        for (note in notes.members)
        {
            if (note == null || !note.exists)
                continue;

            var receptor = getReceptor(
                note.mustPress,
                note.noteData
            );

            if (receptor == null)
                continue;

            var distance = (
                note.strumTime - Conductor.songPosition
            ) * scrollSpeed * songSpeed;

            if (downScroll)
                note.y = receptor.y + distance;
            else
                note.y = receptor.y - distance;

            note.x = receptor.x +
                (receptor.width - note.width) / 2;
        }
    }

    function updateBPM():Void
    {
        var change = Conductor.getBPMFromSeconds(
            Conductor.songPosition
        );

        if (Conductor.bpm != change.bpm)
            Conductor.changeBPM(change.bpm);
    }

    function updateInputs():Void
    {
        if (!generatedMusic || !startedCountdown)
            return;

        if (cpuControlled)
            return;

        for (lane in 0...4)
        {
            if (keyJustPressed(lane))
            {
                pressLane(lane);
                playReceptorAnimation(lane, "confirm");
            }

            if (keyJustReleased(lane))
                playReceptorAnimation(lane, "static");

            if (keyPressed(lane))
                holdLane(lane);
        }
    }

    function keyJustPressed(lane:Int):Bool
    {
        return FlxG.keys.checkStatus(
            laneKeys[lane],
            JUST_PRESSED
        ) || FlxG.keys.checkStatus(
            alternateKeys[lane],
            JUST_PRESSED
        );
    }

    function keyPressed(lane:Int):Bool
    {
        return FlxG.keys.checkStatus(
            laneKeys[lane],
            PRESSED
        ) || FlxG.keys.checkStatus(
            alternateKeys[lane],
            PRESSED
        );
    }

    function keyJustReleased(lane:Int):Bool
    {
        return FlxG.keys.checkStatus(
            laneKeys[lane],
            JUST_RELEASED
        ) || FlxG.keys.checkStatus(
            alternateKeys[lane],
            JUST_RELEASED
        );
    }

    function playReceptorAnimation(
        lane:Int,
        anim:String
    ):Void
    {
        var receptor = getReceptor(true, lane);

        if (receptor == null)
            return;

        receptor.playAnim(anim);

        if (anim == "confirm")
            receptor.resetAnim = 0.15;
    }

    function pressLane(lane:Int):Void
    {
        var closest:Note = null;
        var closestDistance:Float = Math.POSITIVE_INFINITY;

        for (note in notes.members)
        {
            if (
                note == null
                || !note.exists
                || !note.mustPress
                || note.noteData != lane
                || note.isSustainNote
                || note.wasGoodHit
                || note.tooLate
            )
                continue;

            if (!note.canBeHit)
                continue;

            var difference = Math.abs(
                note.strumTime - Conductor.songPosition
            );

            if (difference < closestDistance)
            {
                closestDistance = difference;
                closest = note;
            }
        }

        if (closest != null)
        {
            goodNoteHit(closest);
        }
    }

    function holdLane(lane:Int):Void
    {
        for (note in notes.members)
        {
            if (
                note == null
                || !note.exists
                || !note.mustPress
                || !note.isSustainNote
                || note.noteData != lane
                || note.wasGoodHit
                || note.tooLate
                || !note.canBeHit
            )
                continue;

            goodNoteHit(note);
        }
    }

    function updateOpponentNotes():Void
    {
        for (note in notes.members)
        {
            if (
                note == null
                || !note.exists
                || note.mustPress
                || note.hitByOpponent
            )
                continue;

            if (note.strumTime <= Conductor.songPosition)
                opponentNoteHit(note);
        }
    }

    function updateMisses():Void
    {
        for (note in notes.members)
        {
            if (
                note == null
                || !note.exists
                || !note.mustPress
                || note.isSustainNote
                || note.wasGoodHit
                || !note.tooLate
            )
                continue;

            noteMiss(note);
        }
    }

    function goodNoteHit(note:Note):Void
    {
        if (note.wasGoodHit)
            return;

        if (note.hitCausesMiss)
        {
            noteMiss(note);
            removeNote(note);
            return;
        }

        note.wasGoodHit = true;

        if (!note.isSustainNote)
    {
    playCharacterSing(boyfriend, note.noteData);
    moveCameraToCharacter(boyfriend);
   }

        if (!note.isSustainNote)
        {
            combo++;
            songScore += 350;
            songScore = Std.int(Math.max(0, songScore));

            var difference = Math.abs(
                note.strumTime - Conductor.songPosition
            );

            if (difference <= 45)
                sicks++;
            else if (difference <= 90)
                goods++;
            else if (difference <= 135)
                bads++;
            else
                shits++;
        }

        health += note.hitHealth;
        health = Math.min(2, health);

        if (!note.isSustainNote)
            removeNote(note);
        else
            removeNote(note);
    }

    function opponentNoteHit(note:Note):Void
    {
        if (note.hitByOpponent)
            return;

        note.hitByOpponent = true;
        note.wasGoodHit = true;

        if (!note.isSustainNote)
   {
    if (SONG.song.toLowerCase() == "tutorial")
    {
        playCharacterSing(gf, note.noteData);
        moveCameraToCharacter(gf);
        
    }
    else
    {
        playCharacterSing(dad, note.noteData);
        moveCameraToCharacter(dad);
    }
}

        if (!note.isSustainNote)
            removeNote(note);
        else
            removeNote(note);
    }

    function updateBoyfriendDance(elapsed:Float):Void
{
    if (boyfriend == null || boyfriend.animation.curAnim == null)
        return;

    if (StringTools.startsWith(boyfriend.animation.curAnim.name, "sing"))
    {
        boyfriend.holdTimer += elapsed;

        if (boyfriend.holdTimer >= 1.0)
        {
            boyfriend.dance();
            boyfriend.holdTimer = 0;
        }
    }
}

function updateCharactersBeat():Void
{
    if (Conductor.stepCrochet <= 0)
        return;

    var beatLength = Conductor.stepCrochet * 4;

    curBeat = Std.int(
        Math.floor(Conductor.songPosition / beatLength)
    );

    if (curBeat == lastBeat)
        return;

    lastBeat = curBeat;

    if (gf != null)
    {
        if (
            gf.animation.curAnim == null ||
            !StringTools.startsWith(gf.animation.curAnim.name, "sing")
        )
        {
            gf.dance();
        }
    }

    if (dad != null)
    {
        if (
            dad.animation.curAnim == null ||
            !StringTools.startsWith(dad.animation.curAnim.name, "sing")
        )
        {
            dad.dance();
        }
    }

    if (boyfriend != null)
    {
        
        if (
            boyfriend.animation.curAnim == null ||
            !StringTools.startsWith(boyfriend.animation.curAnim.name, "sing")
        )
        {
            boyfriend.dance();
        }
    }
}

    function noteMiss(note:Note):Void
    {
        if (note.wasGoodHit)
            return;

        note.wasGoodHit = true;

        combo = 0;
        songMisses++;
        songScore -= 10;

        health -= note.missHealth;
        health = Math.max(0, health);

        removeNote(note);
    }

    function removeNote(note:Note):Void
    {
        notes.remove(note, true);
    }

    function updateHUD():Void
{
    scoreTxt.text =
        "Score: " + songScore +
        " | Combo: " + combo +
        " | Misses: " + songMisses;

    #if LIME
    healthTxt.text =
        "Health: " + Math.round(health * 50) + "%";
    #end
        
    updateHealthIcons();
}

    function checkGameOver():Void
{
    if (health <= 0 && !endingSong)
    {
        health = 0;
        endingSong = true;

        if (FlxG.sound.music != null)
            FlxG.sound.music.stop();

        notes.clear();
        unspawnNotes = [];

        FlxG.switchState(
            () -> new characters.GameOverState(
                boyfriend.x,
                boyfriend.y,
                SONG.player1
            )
        );
    }
}

    function checkSongEnd():Void
{
    if (endingSong)
        return;

    var music = FlxG.sound.music;

    if (music == null || music.length <= 0)
        return;

    // Wait until the song finishes.
    if (music.playing && music.time < music.length - 100)
        return;

    endingSong = true;

    music.stop();

    notes.clear();
    unspawnNotes = [];

    FlxG.switchState(() -> new states.FreeplayState());
}

    override public function update(elapsed:Float):Void
    {
        if (
            FlxG.sound.music != null
            && generatedMusic
            && !endingSong
        )
        {
            Conductor.lastSongPos = Conductor.songPosition;
            Conductor.songPosition = FlxG.sound.music.time;
        }

        updateBPM();

        super.update(elapsed);

        updateCameraFollow(elapsed);

        updateCharactersBeat();
        updateBoyfriendDance(elapsed);

        if (FlxG.keys.justPressed.ESCAPE)
        {
            FlxG.sound.music.stop();
            FlxG.switchState(() -> new MainMenuState());
            return;
        }

        if (endingSong)
            return;

        spawnNotes();
        updateNotePositions();
        updateInputs();
        #if mobile
updateMobileArrows();
#end
        updateOpponentNotes();
        updateMisses();
        updateHUD();
        checkGameOver();
        checkSongEnd();
    }

    override public function destroy():Void
   {
    if (stageManager != null)
    {
        stageManager.destroy();
        stageManager = null;
    }

    if (instance == this)
        instance = null;

    boyfriend = null;
    dad = null;
    gf = null;

    if (camFollow != null)
{
    camFollow.put();
    camFollow = null;
}

if (camFollowPos != null)
{
    camFollowPos.put();
    camFollowPos = null;
}
    camGame = null;
    camHUD = null;

       
    camOther = null;

    super.destroy();
   }
}
