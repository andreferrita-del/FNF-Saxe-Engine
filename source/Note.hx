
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

    // Shared atlas cache.
    static var atlasCache:Map<String, FlxAtlasFrames> = new Map();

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

    public var colors:Array<Int> = [
        0xFFC24B99,
        0xFF00FFFF,
        0xFF12FA05,
        0xFFFF0000
    ];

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

        this.strumTime = strumTime;
        this.noteData = noteData;
        this.mustPress = mustPress;
        this.isSustainNote = sustainNote;

        if (prevNote == null)
            prevNote = this;

        this.prevNote = prevNote;

        x = laneX;
        y = -2000;

        scrollFactor.set();

        if (this.noteData < 0 || this.noteData > 3)
            this.noteData = 0;

        reloadNote();

        if (isSustainNote)
        {
            alpha = 0.6;
            multAlpha = 0.6;
            hitsoundDisabled = true;

            animation.play(getDirection() + "holdend");

            if (prevNote != null && prevNote != this)
            {
                prevNote.nextNote = this;

                if (prevNote.isSustainNote)
                {
                    prevNote.animation.play(getDirection() + "hold");

                    prevNote.scale.y *= Conductor.stepCrochet / 100 * 1.05;
                    prevNote.updateHitbox();
                }
            }
        }
        else
        {
            earlyHitMult = 1;
            animation.play(getDirection() + "Scroll");
        }

        x += offsetX;
        y += offsetY;
    }

    public function getDirection():String
    {
        return [
            "purple",
            "blue",
            "green",
            "red"
        ][noteData];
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

    /**
     * Gets an atlas belonging to the current song's mod.
     *
     * Both PNG and XML must exist in the same mod.
     * Otherwise, the original game atlas is used.
     *
     * This method is shared with StrumNote.
     */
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

            // Normalize the mod directory.
            while (modPath.endsWith("/") || modPath.endsWith("\\"))
            {
                modPath = modPath.substr(0, modPath.length - 1);
            }

            var modImage:String =
                modPath + "/images/" + textureName + ".png";

            var modXML:String =
                modPath + "/images/" + textureName + ".xml";

            // The cache key is unique to this mod and texture.
            var modCacheKey:String =
                "mod/" + modPath + "/" + textureName;

            if (atlasCache.exists(modCacheKey))
                return atlasCache.get(modCacheKey);

            // Never mix an image from one mod with XML from another.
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

        // Original game atlas.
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
        {
            atlasCache.set(
                originalKey,
                originalAtlas
            );
        }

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
        if (value <= 0)
            return;

        var ratio = value / multSpeed;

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

        if (mustPress)
        {
            canBeHit =
                strumTime > Conductor.songPosition -
                    (Conductor.safeZoneOffset * lateHitMult)
                &&
                strumTime < Conductor.songPosition +
                    (Conductor.safeZoneOffset * earlyHitMult);

            if (
                strumTime < Conductor.songPosition -
                    Conductor.safeZoneOffset
                && !wasGoodHit
            )
            {
                tooLate = true;
            }
        }
        else
        {
            canBeHit = false;

            if (
                strumTime < Conductor.songPosition +
                    (Conductor.safeZoneOffset * earlyHitMult)
            )
            {
                if (
                    (isSustainNote && prevNote.wasGoodHit)
                    || strumTime <= Conductor.songPosition
                )
                {
                    wasGoodHit = true;
                }
            }
        }

        if (tooLate && !inEditor && alpha > 0.3)
            alpha = 0.3;
    }

    /**
     * Clears the shared atlas cache.
     */
    public static function clearAtlasCache():Void
    {
        atlasCache.clear();
    }
}
