
package;

import flixel.FlxG;
import flixel.FlxState;
import flixel.FlxSprite;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import flixel.math.FlxPoint;
import flixel.util.FlxTimer;
#if mobile
import android.flixel.FlxButton;
#end
import flixel.ui.FlxBar;
import flixel.tweens.FlxTween;
import flixel.tweens.FlxEase;
import flixel.math.FlxMath;
import flixel.input.keyboard.FlxKey;
import lime.app.Application;
import Song.SwagSong;
import openfl.utils.Assets;
import openfl.system.Capabilities;
import Song.SaxeNote;
import states.MainMenuState;
import flixel.FlxCamera;
import characters.Character;
import stages.StageManager;
import scripting.SXCManager;
import scripting.SXCValue;

import backend.ModManager;
import backend.ModScriptManager;
import backend.ModVideo;

using StringTools;

class PlayState extends FlxState
{
    public static var SONG:SwagSong;

    public static var instance:PlayState;

    public static var isStoryMode:Bool = false;
    public static var storyPlaylist:Array<String> = [];
    public static var storySongIndex:Int = 0;
    public static var storyDifficulty:String = "NORMAL";
    public static var storyModPaths:Array<String> = [];
    private var playerReceptorCache:Array<StrumNote> = [];
    private var opponentReceptorCache:Array<StrumNote> = [];

    // Dynamic Note Spawn Y
public var dynamicSpawnY:Bool = true;

public var defaultSpawnTime:Float = 2000;
public var currentSpawnTime:Float = 2000;

public var minSpawnTime:Float = 100;

public var spawnYThreshold:Int = 150;
public var spawnYMaxNotes:Int = 500;

public var spawnYAdjustSpeed:Float = 3;

    public var curBeat:Int = -1;
    public var lastBeat:Int = -1;

    public var unspawnIndex:Int = 0;
    
    private var chartNoteIndex:Int = 0;

    public var songModPath:Null<String>;

    public var eventLoader:EventLoader;
    
    private var activeSustains:Array<{
    var head:Note;
    var previous:Note;
    var nextTime:Float;
    var endTime:Float;
    var lane:Int;
    var mustPress:Bool;
    var noteType:String;
}> = [];

    static inline var MAX_NOTE_SPAWNS_PER_FRAME:Int = 512;
    private var activeNoteSpriteCount:Int = 0;

    public var charCache:Map<String, Character> = new Map();

    public static var STRUM_X:Float = 42;
    public static var STRUM_X_MIDDLESCROLL:Float = -278;

    public var notes:SaxeNoteGroup;
    public var strumLineNotes:FlxTypedGroup<StrumNote>;
    public var playerStrums:FlxTypedGroup<StrumNote>;
    public var opponentStrums:FlxTypedGroup<StrumNote>;

    public var unspawnNotes:Array<Note> = [];

    public var songSpeed:Float = 1;
    public var spawnTime:Float = 2000;

    // Countdown system (not inclused broooo)
/*public var countdownTimer:FlxTimer;
public var countdownText:FlxText;

public var countdownStep:Int = 0;
public var countdownActive:Bool = false;

public var countdownEnabled:Bool = true;
public var countdownInterval:Float = 0.7;*/

    public var health:Float = 1;
    public var combo:Int = 0;
    public var songScore:Int = 0;
    public var songMisses:Int = 0;

    public var sxc:SXCManager;
    public var lastStep:Int = -1;

    public var iconP1Character:String = "bf";
    public var iconP2Character:String = "dad";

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

    // Camera Beat Settings
public var cameraBeatEnabled:Bool = true;
public var cameraBeatZoom:Float = 0.015;
public var hudBeatZoom:Float = 0.03;

public var defaultCamZoom:Float = 1;
public var defaultHudZoom:Float = 1;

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
    public var middleScroll:Bool = false;

    public var receptorY:Float = 570;
    public var scrollSpeed:Float = 0.45;
    public var scoreTxt:FlxText;
    public var healthTxt:FlxText;
    public var songTxt:FlxText;
    public var songNaming:String;

    // Health Icons
    // Health Bar
public var healthBar:FlxBar;

// Health Icons
public var iconP1:FlxSprite;
public var iconP2:FlxSprite;

private var iconP1BaseScale:Float = 1;
private var iconP2BaseScale:Float = 1;
// Countdown system
public var countdownTimer:FlxTimer;
public var countdownSprite:FlxSprite;

public var countdownStep:Int = 0;
public var countdownActive:Bool = false;
public var countdownEnabled:Bool = true;
public var countdownInterval:Float = 0.7;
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

    public function new(songming:String, ?modPath:String = null)
    {
        super();
        songNaming = songming;
        songModPath = modPath;
    }

    function updateDynamicSpawnY(elapsed:Float):Void
{
    if (!dynamicSpawnY || notes == null)
        return;

    var activeCount:Int = activeNoteSpriteCount;

    var target:Float = defaultSpawnTime;

    if (activeCount > spawnYThreshold)
    {
        var progress:Float = FlxMath.bound(
            (activeCount - spawnYThreshold) /
            (spawnYMaxNotes - spawnYThreshold),
            0,
            1
        );

        target = FlxMath.lerp(
            defaultSpawnTime,
            minSpawnTime,
            progress
        );
    }

    var smooth:Float = 1 - Math.exp(
        -spawnYAdjustSpeed * elapsed
    );

    currentSpawnTime = target < currentSpawnTime
        ? target
        : FlxMath.lerp(currentSpawnTime, target, smooth);
}

    override public function create():Void
    {
        super.create();

        instance = this;

        createCameras();

        defaultSpawnTime = spawnTime;
currentSpawnTime = spawnTime;

        if (songNaming == null || songNaming.trim().length == 0)
    throw "Saxe: Invalid song name!";

SONG = Song.loadFromJson(songNaming, songModPath);

// Set the source before creating notes and receptors.
ModManager.currentSongModPath = songModPath;

trace("[Saxe] Current song: " + SONG.song);
trace("[Saxe] Requested song: " + songNaming);

        Conductor.mapBPMChanges(SONG);
        Conductor.changeBPM(SONG.bpm);

        Conductor.songPosition = 0;
        Conductor.lastSongPos = 0;

        songSpeed = SONG.speed;

var stageName:String = SONG.stage;

if (stageName == null || stageName.length == 0)
    stageName = "stage";

stageManager = new StageManager(this);
add(stageManager);

stageManager.loadStage(stageName);

if (stageManager.cameraZoom > 0)
    camGame.zoom = stageManager.cameraZoom;

defaultCamZoom = camGame.zoom;
defaultHudZoom = camHUD.zoom;


trace("Saxe: Loaded Stage: " + stageName);
        
        createCharacters();

camFollow = FlxPoint.get();
camFollowPos = FlxPoint.get();

if (SONG.song.toLowerCase() == "tutorial")
    moveCameraToCharacter(gf);
else
    moveCameraToCharacter(dad);

camFollowPos.copyFrom(camFollow);


        createReceptors();
createGroups();

generateSong();
createHUD();

eventLoader = new EventLoader(this);
eventLoader.load(SONG.song);

        preloadCharacters();
        
        sxc = new SXCManager();

sxc.installGameplayAPI(this);
sxc.executeSongScripts(SONG.song);
sxc.call("onCreate");

// Load external Lua mod scripts
ModScriptManager.loadSongScripts(
    SONG.song,
    this
);
        ModScriptManager.createPost();

        var video = new hxvideo.flixel.LimeVideoSprite(0, 0);

video.onComplete = function()
{
    trace("Video completed!");
};

video.onError = function(error:String)
{
    trace("Error: " + error);
};

video.onReady = function()
{
    trace("Video uploaded!z");
};

/*if (video.open("assets/videos/intro.mp4"))
{
    add(video);
}*/

        startedCountdown = false;
generatedMusic = false;
    // Botplay indicator.
var botplayTexting:String = cpuControlled ? " | BOTPLAY" : "";

var versionText = new FlxText(
    12,
    FlxG.height - 30,
    FlxG.width,
    "Saxe Engine " + Application.current.meta.get("version") + botplayTexting
);

versionText.setFormat(
    null,
    16,
    0xFFFFFFFF,
    LEFT
);

versionText.scrollFactor.set(0, 0);
versionText.cameras = [camHUD];

add(versionText);

startCountdown();
    }

    function updateBotplayNotes():Void
{
    if (!cpuControlled)
        return;

    if (!generatedMusic || !startedCountdown || endingSong)
        return;

    var activeNotes = notes.members.copy();

    for (note in activeNotes)
    {
        if (
            note == null
            || !note.exists
            || !note.mustPress
            || note.wasGoodHit
            || note.tooLate
        )
            continue;

        if (note.strumTime > Conductor.songPosition)
            continue;

        if (!note.isSustainNote)
            playReceptorAnimation(note.noteData, "confirm");

        goodNoteHit(note);
    }
}

function charSlot(type:Int):Character
    return switch (type) { case 0: boyfriend; case 1: dad; default: gf; };

function preloadCharacters():Void
{
    for (i in 0...3)
    {
        var c = charSlot(i);
        if (c != null) charCache.set(i + ":" + c.curCharacter, c);
    }

    for (ev in eventLoader.events)
        for (sub in ev.events)
        {
            if (sub.name != "Change Character") continue;

            var type = Std.parseInt(sub.value1);
            var name = sub.value2;
            if (type == null || type < 0 || type > 2 || name == "") continue;
            if (charCache.exists(type + ":" + name)) continue;

            var pos = switch (type)
            {
                case 0: stageManager.boyfriendPosition;
                case 1: stageManager.opponentPosition;
                default: stageManager.girlfriendPosition;
            };

            var c = new Character(pos.x, pos.y, name, type == 0);
            c.cameras = [camGame];
            if (type == 0) c.flipX = false;
            c.alpha = 0.001;

            var index = members.indexOf(charSlot(type));
            if (index >= 0) insert(index, c) else add(c);
            charCache.set(type + ":" + name, c);
        }
}

public function swapCharacter(type:Int, name:String):Void
{
    if (type < 0 || type > 2 || name == null || name == "") return;
    var old = charSlot(type);
    if (old == null) return;

    var key = type + ":" + name;
    var next = charCache.get(key);
    if (next == null)
    {
        var pos = switch (type)
        {
            case 0: stageManager.boyfriendPosition;
            case 1: stageManager.opponentPosition;
            default: stageManager.girlfriendPosition;
        };
        next = new Character(pos.x, pos.y, name, type == 0);
        next.cameras = [camGame];
        if (type == 0) next.flipX = false;
        insert(members.indexOf(old), next);
        charCache.set(key, next);
    }
    if (next == old) return;

    next.exists = true;
    next.alpha = old.alpha;
    old.exists = false;
    next.dance();

    switch (type)
    {
        case 0: boyfriend = next;
        case 1: dad = next;
        case 2: gf = next;
    }
}

    function startCountdown():Void
{
    if (countdownActive || startedCountdown)
        return;

    if (!countdownEnabled)
    {
        finishCountdown();
        return;
    }

    countdownActive = true;
    countdownStep = 0;

    startedCountdown = false;
    generatedMusic = false;

    countdownInterval = 60 / SONG.bpm;

    if (countdownInterval <= 0)
        countdownInterval = 0.7;

    countdownTimer = new FlxTimer();

    showCountdownImage("ready");
    playCountdownSound("intro3");

    countdownTimer.start(
        countdownInterval,
        function(timer:FlxTimer)
        {
            countdownStep++;

            switch (countdownStep)
            {
                case 1:
                    showCountdownImage("set");
                    playCountdownSound("intro2");

                case 2:
                    showCountdownImage("go");
                    playCountdownSound("intro1");

                case 3:
                    playCountdownSound("introGo");
                    finishCountdown();
            }
        },
        3
    );
}

function showCountdownImage(name:String):Void
{
    if (countdownSprite != null)
    {
        FlxTween.cancelTweensOf(countdownSprite);
        FlxTween.cancelTweensOf(countdownSprite.scale);

        remove(countdownSprite, true);
        countdownSprite.destroy();
        countdownSprite = null;
    }

    var path:String = "assets/images/play/" + name + ".png";

    if (!Assets.exists(path))
    {
        trace("Saxe Countdown: Image not found: " + path);
        return;
    }

    countdownSprite = new FlxSprite();

    countdownSprite.loadGraphic(Assets.getBitmapData(path));
    countdownSprite.updateHitbox();

    countdownSprite.screenCenter();
    countdownSprite.scrollFactor.set(0, 0);
    countdownSprite.cameras = [camHUD];

    countdownSprite.alpha = 0;
    countdownSprite.scale.set(1.3, 1.3);

    add(countdownSprite);

    FlxTween.tween(
        countdownSprite,
        {alpha: 1},
        0.15,
        {ease: FlxEase.quadOut}
    );

    FlxTween.tween(
        countdownSprite.scale,
        {x: 1, y: 1},
        0.25,
        {ease: FlxEase.backOut}
    );
}

function playCountdownSound(name:String):Void
{
    var path:String = "assets/sound/intro/" + name + ".ogg";

    if (!Assets.exists(path))
    {
        trace("Saxe Countdown: Sound not found: " + path);
        return;
    }

    try
    {
        FlxG.sound.play(path);
    }
    catch (e:Dynamic)
    {
        trace("Saxe Countdown sound error: " + e);
    }
}

function finishCountdown():Void
{
    countdownActive = false;

    if (countdownTimer != null)
    {
        countdownTimer.cancel();
        countdownTimer = null;
    }

    if (countdownSprite != null)
    {
        FlxTween.cancelTweensOf(countdownSprite);
        FlxTween.cancelTweensOf(countdownSprite.scale);

        remove(countdownSprite, true);
        countdownSprite.destroy();
        countdownSprite = null;
    }

    Conductor.songPosition = 0;
    Conductor.lastSongPos = 0;

    startedCountdown = true;
    generatedMusic = true;

    var musicPath:String =
        "assets/data/songs/" +
        Song.formatToSongPath(SONG.song) + ".ogg";

    try
    {
        FlxG.sound.playMusic(musicPath, 1, false);
    }
    catch (e:Dynamic)
    {
        trace("Saxe: Could not load song: " + musicPath);
        trace(e);
    }

    for (c in charCache)
        if (c != boyfriend && c != dad && c != gf) c.exists = false;
}

    
function cameraBeat():Void
{
    if (!cameraBeatEnabled || camGame == null || camHUD == null)
        return;

    camGame.zoom += cameraBeatZoom;
    camHUD.zoom += hudBeatZoom;
}

function updateCameraBeat(elapsed:Float):Void
{
    if (!cameraBeatEnabled || camGame == null || camHUD == null)
        return;

    camGame.zoom = FlxMath.lerp(
        camGame.zoom,
        defaultCamZoom,
        1 - Math.exp(-5 * elapsed)
    );

    camHUD.zoom = FlxMath.lerp(
        camHUD.zoom,
        defaultHudZoom,
        1 - Math.exp(-5 * elapsed)
    );
}

 
    function createHealthBar():Void
{
    var barWidth:Int = Std.int(FlxG.width * 0.6);
    var barHeight:Int = 20;
    var barX:Float = (FlxG.width - barWidth) / 2;
    var barY:Float = FlxG.height - 70;

    healthBar = new FlxBar(
        barX,
        barY,
        FlxBarFillDirection.LEFT_TO_RIGHT,
        barWidth,
        barHeight,
        this,
        "health",
        0,
        2
    );

    healthBar.createFilledBar(
        FlxColor.RED,
        FlxColor.LIME
    );

    healthBar.cameras = [camHUD];
    healthBar.scrollFactor.set(0, 0);

    add(healthBar);
}
                    
#if mobile
function createMobileArrows():Void
{
    var laneWidth:Float = FlxG.width / 4;
    var showHitbox:Bool = FlxG.save.data.hitboxVisible != false;

    for (i in 0...4)
    {
        var button = new FlxButton(i * laneWidth, 0);

        var width:Int = Std.int(
            Math.ceil(i == 3
                ? FlxG.width - i * laneWidth
                : laneWidth)
        );

        button.makeGraphic(width, FlxG.height, mobileColors[i]);

        button.alpha = showHitbox ? 0.15 : 0;
        button.scrollFactor.set(0, 0);
        button.cameras = [camOther];
        button.allowSwiping = true;

        mobileButtons.push(button);
        add(button);
    }
}
#end
    
#if mobile
function updateMobileArrows():Void
{
    var showHitbox:Bool = FlxG.save.data.hitboxVisible != false;

    for (i in 0...mobileButtons.length)
    {
        var button = mobileButtons[i];

        if (button.justPressed)
        {
            pressLane(i);
            playReceptorAnimation(i, "pressed");
        }

        if (button.pressed)
            holdLane(i);

        button.alpha = showHitbox
            ? (button.pressed ? 0.25 : 0.15)
            : 0;

        if (button.justReleased)
            playReceptorAnimation(i, "static");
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
        notes = new SaxeNoteGroup();
        notes.active = false;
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

    var strumY:Float;

    if (downScroll)
    {
        strumY = FlxG.height - 200;
    }
    else
    {
        strumY = 50;
    }

    for (i in 0...4)
    {
        var opponent = new StrumNote(
            opponentX + laneWidth * i,
            strumY,
            i,
            0
        );

        var player = new StrumNote(
            playerX + laneWidth * i,
            strumY,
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

    playerReceptorCache = playerStrums.members.copy();
    opponentReceptorCache = opponentStrums.members.copy();
}

    function updateNotesOptimized(elapsed:Float):Void
{
    if (notes == null)
        return;

    notes.beginRender();
    var members = notes.members;
    var i:Int = members.length - 1;

    while (i >= 0)
    {
        var note = members[i];
        i--;

        if (note == null || !note.exists)
            continue;

        if (note.active)
        {
            note.update(elapsed);

            var receptor = getCachedReceptor(
                note.mustPress,
                note.noteData
            );

            if (receptor != null)
            {
                var distance:Float =
                    (note.strumTime - Conductor.songPosition)
                    * scrollSpeed
                    * songSpeed;

                if (!downScroll)
                {
                    note.y = receptor.y + distance;
                    if (!note.mustPress || cpuControlled)
                        note.y = Math.max(note.y, receptor.y);
                }
                else
                {
                    note.y = receptor.y - distance;
                    if (!note.mustPress || cpuControlled)
                        note.y = Math.min(note.y, receptor.y);
                }

                note.x = receptor.x +
                    (receptor.width - note.width) / 2;

                if (
                    note.y + note.height >= 0
                    && note.y <= FlxG.height
                )
                    notes.addRender(note);
            }
        }

        if (!note.mustPress)
        {
            if (
                !note.hitByOpponent &&
                note.strumTime <= Conductor.songPosition
            )
            {
                opponentNoteHit(note);
            }

            continue;
        }

        // Botplay.
        if (
            cpuControlled &&
            generatedMusic &&
            startedCountdown &&
            !endingSong &&
            !note.wasGoodHit &&
            !note.tooLate &&
            note.strumTime <= Conductor.songPosition
        )
        {
            if (!note.isSustainNote)
                playReceptorAnimation(note.noteData, "confirm");

            goodNoteHit(note);
            continue;
        }

        if (
            note.isSustainNote &&
            !note.wasGoodHit &&
            note.tooLate
        )
        {
            removeNote(note);
            continue;
        }

        // Misses.
        if (
            !note.isSustainNote &&
            !note.wasGoodHit &&
            note.tooLate
        )
        {
            noteMiss(note);
        }
    }
}

inline function getCachedReceptor(
    mustPress:Bool,
    lane:Int
):StrumNote
{
    if (lane < 0 || lane >= 4)
        return null;

    return mustPress
        ? playerReceptorCache[lane]
        : opponentReceptorCache[lane];
}

public function moveCameraToCharacter(character:Character):Void
{
    if (
        !cameraEnabled ||
        character == null ||
        camFollow == null
    )
        return;

    var midpoint = character.getMidpoint();

    var offsetX:Float = character.cameraPosition.x;
    var offsetY:Float = character.cameraPosition.y;

    if (character.isPlayer)
        offsetX = -offsetX;

    camFollow.set(
        midpoint.x + offsetX,
        midpoint.y + offsetY
    );

    midpoint.put();
}

public function updateCameraFollow(elapsed:Float):Void
{
    if (
        !cameraEnabled ||
        camFollow == null ||
        camFollowPos == null ||
        camGame == null
    )
        return;

    var lerpAmount:Float = 1 - Math.exp(-cameraLerp * elapsed);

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

    var zoom:Float = camGame.zoom;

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
    chartNoteIndex = 0;
    unspawnIndex = 0;

    unspawnNotes = [];
    activeSustains = [];
    
    if (SONG.notes == null)
        return;

    trace(
        "Saxe: Chart prepared with " +
        SONG.notes.length +
        " chart notes."
    );
}

                    
function spawnSustainNotes(limit:Float, spawnBudget:Int):Int
{
    if (Conductor.stepCrochet <= 0 || spawnBudget <= 0)
        return 0;

    var spawned:Int = 0;
    var i = activeSustains.length - 1;

    while (i >= 0)
    {
        var sustainData = activeSustains[i];

        while (
            sustainData.nextTime <= sustainData.endTime
            && sustainData.nextTime < limit
            && spawned < spawnBudget
        )
        {
            var sustain = new Note(
                sustainData.nextTime,
                sustainData.lane,
                sustainData.previous,
                true,
                sustainData.mustPress
            );

            sustain.noteType = sustainData.noteType;
            sustain.parent = sustainData.head;

            var receptor = getReceptor(
                sustainData.mustPress,
                sustainData.lane
            );

            if (receptor != null)
            {
                sustain.x = receptor.x +
                    (receptor.width - sustain.width) / 2;
            }

            sustain.cameras = [camHUD];

            sustainData.head.tail.push(sustain);
            notes.add(sustain);
            activeNoteSpriteCount++;

            sustainData.previous = sustain;

            sustainData.nextTime += Conductor.stepCrochet;
            spawned++;
        }

        if (sustainData.nextTime > sustainData.endTime)
            activeSustains.splice(i, 1);

        i--;
    }

    return spawned;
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

        createHealthBar();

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
    if (SONG == null || SONG.notes == null)
        return;

    var limit = Conductor.songPosition + spawnTime;
    var total = SONG.notes.length;
    var spawnedThisFrame:Int = 0;

    while (
        chartNoteIndex < total
        && spawnedThisFrame < MAX_NOTE_SPAWNS_PER_FRAME
    )
    {
        var chartNote = SONG.notes[chartNoteIndex];

        if (chartNote.time >= limit)
            break;

        chartNoteIndex++;

        var head = Note.get(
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

        head.cameras = [camHUD];

        notes.add(head);
        activeNoteSpriteCount++;
        spawnedThisFrame++;

        if (
            chartNote.sustain > 0
            && Conductor.stepCrochet > 0
        )
        {
            activeSustains.push({
                head: head,
                previous: head,
                nextTime: chartNote.time + Conductor.stepCrochet,
                endTime: chartNote.time + chartNote.sustain,
                lane: chartNote.lane,
                mustPress: chartNote.mustPress,
                noteType: chartNote.type
            });
        }
    }

    spawnSustainNotes(
        limit,
        MAX_NOTE_SPAWNS_PER_FRAME - spawnedThisFrame
    );
}

 
function updateNotePositions():Void
{
    for (note in notes.members)
    {
        if (note == null || !note.exists || !note.active)
            continue;

        var receptor = getReceptor(
            note.mustPress,
            note.noteData
        );

        if (receptor == null)
            continue;

        var distance:Float =
            (note.strumTime - Conductor.songPosition)
            * scrollSpeed
            * songSpeed;

        var targetY:Float;

        if (!downScroll)
        {
            targetY = receptor.y + distance;
            if (!note.mustPress || cpuControlled)
                targetY = Math.max(targetY, receptor.y);
        }
        else
        {
            targetY = receptor.y - distance;
            if (!note.mustPress || cpuControlled)
                targetY = Math.min(targetY, receptor.y);
        }

        note.y = targetY;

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
            return;
        }

        note.wasGoodHit = true;

        if (!note.isSustainNote)
    {
    if (note.noteType == "GF Sing")
        playCharacterSing(gf, note.noteData);
    else if (note.noteType != "Second Char Sing" && note.noteType != "Second Char Glitch")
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

        ModScriptManager.goodNoteHit(0, note.noteData, note.noteType, note.isSustainNote);

        health += note.hitHealth;
        health = Math.min(2, health);

            removeNote(note);
    }

    function opponentNoteHit(note:Note):Void
    {
        if (note.hitByOpponent)
            return;

        note.hitByOpponent = true;
        note.wasGoodHit = true;

        var tutorial = SONG.song.toLowerCase() == "tutorial";

        if (!note.isSustainNote)
        {
            if (tutorial || note.noteType == "GF Sing")
                playCharacterSing(gf, note.noteData);
            else if (note.noteType != "Second Char Sing" && note.noteType != "Second Char Glitch")
                playCharacterSing(dad, note.noteData);

            moveCameraToCharacter(tutorial ? gf : dad);
        }

        ModScriptManager.opponentNoteHit(0, note.noteData, note.noteType, note.isSustainNote);
        removeNote(note);
    }

function updateBoyfriendDance(elapsed:Float):Void
{
    if (
        boyfriend == null ||
        boyfriend.animation.curAnim == null
    )
        return;

    if (StringTools.startsWith(
        boyfriend.animation.curAnim.name,
        "sing"
    ))
    {
        if (boyfriend.holdTimer >= boyfriend.singDuration)
        {
            boyfriend.holdTimer = 0;
            boyfriend.dance();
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

    if (sxc != null && startedCountdown)
        sxc.call("onBeatHit");

    ModScriptManager.beatHit(curBeat);

    cameraBeat();

    #if EROTJENAKAISBDEKRVEISMAUAGDODBSOSSOSBODDM
    beatHit();
    #end

    if (
        gf != null &&
        (gf.animation.curAnim == null ||
        !StringTools.startsWith(gf.animation.curAnim.name, "sing"))
    )
        gf.dance();

    if (
        dad != null &&
        (dad.animation.curAnim == null ||
        !StringTools.startsWith(dad.animation.curAnim.name, "sing"))
    )
        dad.dance();

    if (
        boyfriend != null &&
        (boyfriend.animation.curAnim == null ||
        !StringTools.startsWith(boyfriend.animation.curAnim.name, "sing"))
    )
        boyfriend.dance();
}
    function noteMiss(note:Note):Void
    {
        if (note.wasGoodHit)
            return;

        note.wasGoodHit = true;

        combo = 0;
        songMisses++;
        songScore -= 10;

        ModScriptManager.noteMiss(0, note.noteData, note.noteType, note.isSustainNote);
        health -= note.missHealth;
        health = Math.max(0, health);

        removeNote(note);
    }

    function removeNote(note:Note):Void
{
    if (note == null || notes == null || !note.exists)
        return;

    if (activeNoteSpriteCount > 0)
        activeNoteSpriteCount--;

    // Only ordinary tap notes are reusable.
    var canRecycle:Bool =
        !note.isSustainNote &&
        note.sustainLength <= 0 &&
        note.tail.length == 0;

    if (canRecycle)
    {
        notes.remove(note, false);
        Note.recycle(note);
    }
    else
    {
        notes.remove(note, true);
        note.kill();
    }
}

    function updateHUD():Void
{
    health = FlxMath.bound(health, 0, 2);

    scoreTxt.text =
        "Score: " + songScore +
        " | Combo: " + combo +
        " | Misses: " + songMisses;

    healthTxt.text =
        "Health: " + Math.round(health * 50) + "%";

    //updateHealthIcons();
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
        activeNoteSpriteCount = 0;
        unspawnNotes = [];

        activeSustains = [];
        chartNoteIndex = SONG.notes.length;
        unspawnIndex = 0;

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

    if (music.playing && music.time < music.length - 100)
        return;

    endingSong = true;

    music.stop();
    FlxG.sound.music = null;

    notes.clear();
    activeNoteSpriteCount = 0;
    unspawnNotes = [];
    activeSustains = [];

    chartNoteIndex = 0;
    unspawnIndex = 0;

    
if (isStoryMode)
{
    storySongIndex++;

    if (storySongIndex < storyPlaylist.length)
    {
        var nextSong:String = storyPlaylist[storySongIndex];

        var nextModPath:Null<String> = null;

        if (storySongIndex < storyModPaths.length)
            nextModPath = storyModPaths[storySongIndex];

        trace("[Story Mode] Loading next song: " + nextSong);
        trace("[Story Mode] Mod source: " + nextModPath);

        FlxG.switchState(
            () -> new PlayState(nextSong, nextModPath)
        );

        return;
    }

    trace("[Story Mode] Week completed!");

    isStoryMode = false;
    storyPlaylist = [];
    storyModPaths = [];
    storySongIndex = 0;

    ModManager.currentSongModPath = null;

    FlxG.switchState(
        () -> new states.StoryMenuState()
    );

    return;
}


    FlxG.switchState(
        () -> new states.FreeplayState()
    );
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

// Decode one video frame before FlxVideoSprite updates.
ModVideo.update();

super.update(elapsed);

// ESC can cancel the countdown.
if (FlxG.keys.justPressed.ESCAPE)
{
    if (FlxG.sound.music != null)
        FlxG.sound.music.stop();

    if (countdownTimer != null)
    {
        countdownTimer.cancel();
        countdownTimer = null;
    }

    FlxG.switchState(() -> new MainMenuState());
    return;
}

// Wait until the countdown finishes.
if (countdownActive)
{
    updateCameraFollow(elapsed);
    return;
}

if (endingSong)
    return;

if (sxc != null)
    sxc.call("onUpdate", [SXCValue.VNumber(elapsed)]);

updateCameraBeat(elapsed);
updateCameraFollow(elapsed);

updateCharactersBeat();
updateSXCStep();
updateBoyfriendDance(elapsed);

updateDynamicSpawnY(elapsed);
spawnTime = currentSpawnTime;
spawnNotes();

// Move strums through mod scripts.
ModScriptManager.update(elapsed);
ModScriptManager.updatePost(elapsed);

// Now notes follow the updated strum positions.
updateNotesOptimized(elapsed);
updateInputs();

#if mobile
updateMobileArrows();
#end

updateHUD();
checkGameOver();
checkSongEnd();

if (eventLoader != null && startedCountdown && !endingSong)
    eventLoader.update(Conductor.songPosition);

}

    function updateSXCStep():Void
{
    if (
        sxc == null ||
        !startedCountdown ||
        Conductor.stepCrochet <= 0
    )
        return;

    var currentStep:Int = Std.int(
        Math.floor(Conductor.songPosition / Conductor.stepCrochet)
    );

    if (currentStep == lastStep)
        return;

    lastStep = currentStep;

    sxc.call(
        "onStepHit",
        [SXCValue.VNumber(currentStep)]
    );

    ModScriptManager.stepHit(currentStep);
}

    override public function destroy():Void
   {
    // Release active mod video before destroying the game state.
    ModVideo.stop();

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

    sxc = null;

    ModScriptManager.unloadScripts();

       if (countdownTimer != null)
{
    countdownTimer.cancel();
    countdownTimer = null;
}

if (countdownSprite != null)
{
    FlxTween.cancelTweensOf(countdownSprite);
    FlxTween.cancelTweensOf(countdownSprite.scale);

    countdownSprite.destroy();
    countdownSprite = null;
}
       if (eventLoader != null)
{
    eventLoader.destroy();
    eventLoader = null;
}

    super.destroy();
   }
}
