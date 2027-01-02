
package;

import flixel.FlxSprite;
import flixel.graphics.frames.FlxAtlasFrames;
import flixel.graphics.FlxGraphic;

import backend.ModManager;

#if sys
import openfl.display.BitmapData;
import sys.FileSystem;
import sys.io.File;
#end

using StringTools;

class Note extends FlxSprite
{
    public static var swagWidth:Float = 160 * 0.7;

    // Shared resources.
    static var atlasCache:Map<String, FlxAtlasFrames> = new Map();

    // Note Pool.
static var notePool:Array<Note> = [];
static inline var MAX_POOL_SIZE:Int = 2048;

var pooled:Bool = false;

    static var defaultColors:Array<Int> = [
        0xFFC24B99,
        0xFF00FFFF,
        0xFF12FA05,
        0xFFFF0000
    ];

    public var strumTime:Float = 0;
    public var mustPress:Bool = true;
    public var noteData:Int = 0;

    public var canBeHit:Bool = false;
    public var tooLate:Bool = false;
    public var wasGoodHit:Bool = false;
    public var ignoreNote:Bool = false;
    public var hitByOpponent:Bool = false;
    public var spawned:Bool = false;

    public var prevNote:Note;
    public var nextNote:Note;
    public var parent:Note;

    public var tail:Array<Note> = [];

    public var sustainLength:Float = 0;
    public var isSustainNote:Bool = false;

    public var noteType:String = "normal";
    public var animSuffix:String = "";

    public var earlyHitMult:Float = 0.5;
    public var lateHitMult:Float = 1;

    public var hitHealth:Float = 0.023;
    public var missHealth:Float = 0.0475;

    public var rating:String = "unknown";
    public var ratingMod:Float = 0;

    public var noAnimation:Bool = false;
    public var noMissAnimation:Bool = false;
    public var hitCausesMiss:Bool = false;

    public var offsetX:Float = 0;
    public var offsetY:Float = 0;
    public var multAlpha:Float = 1;
    public var multSpeed:Float = 1;

    public var noteSplashDisabled:Bool = false;
    public var hitsoundDisabled:Bool = false;

    public var copyX:Bool = true;
    public var copyY:Bool = true;
    public var copyAngle:Bool = true;
    public var copyAlpha:Bool = true;

    public var inEditor:Bool = false;
    public var gfNote:Bool = false;
    public var blockHit:Bool = false;

    public var distance:Float = 2000;

    public var texture:String = "NOTE_assets";

    // Shared default colors.
    // If a mod needs custom colors, it can assign another array.
    public var colors:Array<Int> = defaultColors;

    public function new(
    strumTime:Float,
    noteData:Int,
    ?prevNote:Note,
    ?sustainNote:Bool = false,
    ?mustPress:Bool = true,
    ?laneX:Float = 0
)
{
    super();

    initialize(
        strumTime,
        noteData,
        prevNote,
        sustainNote,
        mustPress,
        laneX
    );
}

/**
 * Gets a Note from the pool or creates a new one.
 */
public static function get(
    strumTime:Float,
    noteData:Int,
    ?prevNote:Note,
    ?sustainNote:Bool = false,
    ?mustPress:Bool = true,
    ?laneX:Float = 0
):Note
{
    if (notePool.length == 0)
    {
        return new Note(
            strumTime,
            noteData,
            prevNote,
            sustainNote,
            mustPress,
            laneX
        );
    }

    var note:Note = notePool.pop();

    note.pooled = false;

    note.initialize(
        strumTime,
        noteData,
        prevNote,
        sustainNote,
        mustPress,
        laneX
    );

    return note;
}

/**
 * Initializes or resets a Note.
 */
function initialize(
    strumTime:Float,
    noteData:Int,
    prevNote:Note,
    sustainNote:Bool,
    mustPress:Bool,
    laneX:Float
):Void
{
    this.strumTime = strumTime;
    this.noteData = noteData;
    this.mustPress = mustPress;
    this.isSustainNote = sustainNote;

    if (this.noteData < 0 || this.noteData > 3)
        this.noteData = 0;

    this.prevNote = prevNote == null ? this : prevNote;
    this.nextNote = null;
    this.parent = null;

    tail.resize(0);

    sustainLength = 0;

    canBeHit = false;
    tooLate = false;
    wasGoodHit = false;
    ignoreNote = false;
    hitByOpponent = false;
    spawned = false;

    noteType = "normal";
    animSuffix = "";

    earlyHitMult = sustainNote ? 0.5 : 1;
    lateHitMult = 1;

    hitHealth = 0.023;
    missHealth = 0.0475;

    rating = "unknown";
    ratingMod = 0;

    noAnimation = false;
    noMissAnimation = false;
    hitCausesMiss = false;

    offsetX = 0;
    offsetY = 0;

    multAlpha = sustainNote ? 0.6 : 1;
    multSpeed = 1;

    noteSplashDisabled = false;
    hitsoundDisabled = sustainNote;

    copyX = true;
    copyY = true;
    copyAngle = true;
    copyAlpha = true;

    inEditor = false;
    gfNote = false;
    blockHit = false;

    distance = 2000;

    texture = "NOTE_assets";
    colors = defaultColors;

    x = laneX;
    y = -2000;

    alpha = sustainNote ? 0.6 : 1;
    angle = 0;
    visible = true;
    active = true;

    flipX = false;
    flipY = false;

    scrollFactor.set(1, 1);
    offset.set(0, 0);
    scale.set(1, 1);

    revive();

    reloadNote();

    var direction:String = getDirection();

    if (sustainNote)
    {
        animation.play(direction + "holdend");

        if (this.prevNote != this)
        {
            this.prevNote.nextNote = this;

            if (this.prevNote.isSustainNote)
            {
                this.prevNote.animation.play(direction + "hold");

                this.prevNote.scale.y *=
                    Conductor.stepCrochet / 100 * 1.05;

                this.prevNote.updateHitbox();
            }
        }
    }
    else
    {
        animation.play(direction + "Scroll");
    }

    x += offsetX;
    y += offsetY;
}

/**
 * Returns a normal tap note to the pool.
 *
 * Sustain chains are deliberately excluded.
 */
public static function recycle(note:Note):Void
{
    if (note == null || note.pooled)
        return;

    if (
        note.isSustainNote ||
        note.sustainLength > 0 ||
        note.tail.length > 0
    )
    {
        note.destroy();
        return;
    }

    // Disconnect references.
    if (
        note.prevNote != null &&
        note.prevNote != note &&
        note.prevNote.nextNote == note
    )
    {
        note.prevNote.nextNote = null;
    }

    if (
        note.parent != null &&
        note.parent.tail != null
    )
    {
        note.parent.tail.remove(note);
    }

    note.prevNote = null;
    note.nextNote = null;
    note.parent = null;

    note.tail.resize(0);

    note.kill();

    note.pooled = true;

    if (notePool.length < MAX_POOL_SIZE)
    {
        notePool.push(note);
    }
    else
    {
        note.pooled = false;
        note.destroy();
    }
}

/**
 * Clears unused pooled objects.
 */
public static function clearNotePool():Void
{
    while (notePool.length > 0)
    {
        var note = notePool.pop();

        if (note != null)
        {
            note.pooled = false;
            note.destroy();
        }
    }
}

/**
 * Number of reusable notes.
 */
public static function getPoolSize():Int
{
    return notePool.length;
}

    public inline function getDirection():String
    {
        return switch (noteData)
        {
            case 0: "purple";
            case 1: "blue";
            case 2: "green";
            case 3: "red";
            default: "purple";
        };
    }

    public function reloadNote():Void
    {
        var atlas = getCachedAtlas(
            texture,
            ModManager.currentSongModPath
        );

        if (atlas != null)
        {
            frames = atlas;
            loadAnimations();
        }
        else
        {
            makeGraphic(112, 112, colors[noteData]);

            animation.add("static", [0]);
            animation.add(getDirection() + "Scroll", [0]);
            animation.add(getDirection() + "hold", [0]);
            animation.add(getDirection() + "holdend", [0]);
        }

        setGraphicSize(Std.int(width * 0.7));
        updateHitbox();

        if (isSustainNote)
            scale.y = 1;
    }

    public static function getCachedAtlas(
        textureName:String,
        ?songModPath:Null<String>
    ):FlxAtlasFrames
    {
        var imagePath:String =
            "assets/images/" + textureName + ".png";

        var xmlPath:String =
            "assets/images/" + textureName + ".xml";

        #if sys

        if (songModPath != null && songModPath.length > 0)
        {
            var modPath:String = songModPath;

            while (
                modPath.endsWith("/")
                || modPath.endsWith("\\")
            )
            {
                modPath = modPath.substr(0, modPath.length - 1);
            }

            var modCacheKey:String =
                "mod/" + modPath + "/" + textureName;

            if (atlasCache.exists(modCacheKey))
                return atlasCache.get(modCacheKey);

            var modImage:String =
                modPath + "/images/" + textureName + ".png";

            var modXML:String =
                modPath + "/images/" + textureName + ".xml";

            if (
                FileSystem.exists(modImage)
                && FileSystem.exists(modXML)
                && !FileSystem.isDirectory(modImage)
                && !FileSystem.isDirectory(modXML)
            )
            {
                try
                {
                    var bitmap:BitmapData =
                        BitmapData.fromFile(modImage);

                    if (bitmap != null)
                    {
                        var graphic:FlxGraphic =
                            FlxGraphic.fromBitmapData(
                                bitmap,
                                false,
                                modCacheKey
                            );

                        var modAtlas:FlxAtlasFrames =
                            FlxAtlasFrames.fromSparrow(
                                graphic,
                                File.getContent(modXML)
                            );

                        if (modAtlas != null)
                        {
                            atlasCache.set(
                                modCacheKey,
                                modAtlas
                            );

                            trace(
                                "[Saxe] Loaded note atlas from mod: "
                                + modPath
                            );

                            return modAtlas;
                        }
                    }
                }
                catch (e:Dynamic)
                {
                    trace(
                        "[Saxe] Mod note atlas error: " + e
                    );
                }
            }
            else
            {
                trace(
                    "[Saxe] Mod atlas incomplete. Using original atlas: "
                    + modPath
                );
            }
        }

        #end

        var originalKey:String =
            "original/" + textureName;

        if (atlasCache.exists(originalKey))
            return atlasCache.get(originalKey);

        var originalAtlas:FlxAtlasFrames = null;

        try
        {
            originalAtlas = FlxAtlasFrames.fromSparrow(
                imagePath,
                xmlPath
            );
        }
        catch (e:Dynamic)
        {
            trace(
                "[Saxe] Original note atlas error: " + e
            );
        }

        if (originalAtlas != null)
            atlasCache.set(originalKey, originalAtlas);

        return originalAtlas;
    }

    static function loadAnimationsFor(
        sprite:Note,
        direction:String
    ):Void
    {
        sprite.animation.addByPrefix(
            direction + "Scroll",
            direction + "0"
        );

        sprite.animation.addByPrefix(
            direction + "holdend",
            direction + " hold end"
        );

        sprite.animation.addByPrefix(
            direction + "hold",
            direction + " hold piece"
        );
    }

    function loadAnimations():Void
    {
        loadAnimationsFor(this, getDirection());
    }

    public function setMultSpeed(value:Float):Void
    {
        if (value <= 0 || value == multSpeed)
            return;

        var ratio:Float = value / multSpeed;

        if (isSustainNote)
        {
            scale.y *= ratio;
            updateHitbox();
        }

        multSpeed = value;
    }

    public function setNoteType(value:String):Void
    {
        noteType = value;

        switch (value)
        {
            case "Hurt Note":
                ignoreNote = mustPress;
                hitCausesMiss = true;
                missHealth = isSustainNote ? 0.1 : 0.3;

            case "Alt Animation":
                animSuffix = "-alt";

            case "No Animation":
                noAnimation = true;
                noMissAnimation = true;

            case "GF Sing":
                gfNote = true;
        }
    }

    override public function update(elapsed:Float):Void
    {
        super.update(elapsed);

        // Read Conductor values only once per update.
        var songPos:Float = Conductor.songPosition;
        var safeZone:Float = Conductor.safeZoneOffset;

        if (mustPress)
        {
            var lateWindow:Float = safeZone * lateHitMult;
            var earlyWindow:Float = safeZone * earlyHitMult;

            canBeHit =
                (
                    strumTime > songPos - lateWindow
                    && strumTime < songPos + earlyWindow
                )
                || (
                    PlayState.instance != null
                    && PlayState.instance.cpuControlled
                );

            if (
                strumTime < songPos - safeZone
                && !wasGoodHit
            )
            {
                tooLate = true;
            }
        }
        else
        {
            canBeHit = false;

            if (strumTime < songPos + safeZone * earlyHitMult)
            {
                if (
                    (isSustainNote && prevNote != null && prevNote.wasGoodHit)
                    || strumTime <= songPos
                )
                {
                    wasGoodHit = true;
                }
            }
        }

        if (tooLate && !inEditor && alpha > 0.3)
            alpha = 0.3;
    }

    public static function clearAtlasCache():Void
    {
        atlasCache.clear();
    }
}
