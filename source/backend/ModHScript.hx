
package backend;

import hscript.Parser;
import hscript.Interp;
import hscript.Expr;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.FlxCamera;
import flixel.graphics.frames.FlxAtlasFrames;
import flixel.addons.display.FlxShaderTranslator;
import flixel.system.FlxAssets.FlxShader;

import flixel.util.FlxColor;

import openfl.display.BitmapData;
import openfl.media.Sound;

import flixel.FlxBasic;
import flixel.FlxObject;
import flixel.group.FlxGroup;
import flixel.group.FlxSpriteGroup;
import flixel.graphics.FlxGraphic;
import flixel.graphics.frames.FlxFrame;
import flixel.addons.text.FlxTypeText;
import flixel.util.FlxTimer;
import flixel.tweens.FlxTween;
import flixel.tweens.FlxEase;
import flixel.effects.particles.FlxEmitter;
import flixel.effects.particles.FlxParticle;
import flixel.system.FlxSound;
import flixel.ui.FlxBar;
import flixel.util.FlxSave;

#if flxanimate
import flxanimate.PsychFlxAnimate;
#end
    
import flixel.addons.effects.FlxTrail;
import flixel.addons.effects.chainable.FlxEffectSprite;
import flixel.addons.effects.chainable.IFlxEffect;

import flixel.addons.effects.chainable.FlxGlitchEffect;
import flixel.addons.effects.chainable.FlxOutlineEffect;
import flixel.addons.effects.chainable.FlxRainbowEffect;
import flixel.addons.effects.chainable.FlxShakeEffect;
import flixel.addons.effects.chainable.FlxTrailEffect;
import flixel.addons.effects.chainable.FlxWaveEffect;

import flixel.addons.effects.chainable.FlxGlitchDirection;
import flixel.addons.effects.chainable.FlxOutlineMode;
import flixel.addons.effects.chainable.FlxWaveMode;
import flixel.addons.effects.chainable.FlxWaveDirection;

import flixel.addons.display.FlxBackdrop;
import flixel.addons.display.FlxStarField2D;
import flixel.addons.display.FlxExtendedMouseSprite;
import flixel.addons.text.FlxTypeText;

#if sys
import sys.FileSystem;
import sys.io.File;
#end

using StringTools;

class ModHScript
{
    public var path:String = "";
    public var loaded:Bool = false;
    public var api:Dynamic;

    public var parser:Parser;
    public var interpreter:Interp;

    var modTimers:Array<FlxTimer> = [];
var modTweens:Array<FlxTween> = [];

var modEmitters:Array<FlxEmitter> = [];
var modParticles:Array<FlxParticle> = [];

var modCameras:Array<FlxCamera> = [];
var modSounds:Array<flixel.system.FlxSound> = [];

var modBars:Array<FlxBar> = [];
var modSpriteGroups:Array<FlxSpriteGroup> = [];

var modSaves:Array<FlxSave> = [];

    // ============================================================
// CHAINABLE EFFECTS
// ============================================================

var modEffectSprites:Array<FlxEffectSprite> = [];
var modEffects:Array<IFlxEffect> = [];
var effectTargets:Array<FlxSprite> = [];

    var modSounds:Array<Dynamic> = [];
    var modTrails:Array<FlxTrail> = [];

    var modAnimates:Array<PsychFlxAnimate> = [];

    var modShaders:Array<FlxShader> = [];
    var appliedShaders:Array<Dynamic> = [];

    var modBackdrops:Array<FlxBackdrop> = [];
var modTypeTexts:Array<FlxTypeText> = [];
var modStarFields:Array<FlxStarField2D> = [];
var modExtendedSprites:Array<FlxExtendedMouseSprite> = [];

    public function new()
    {
    }

    function registerDisplayAPI():Void
{
    // Backdrop
    interpreter.variables.set("createModBackdrop", createModBackdrop);
    interpreter.variables.set("destroyModBackdrop", destroyModBackdrop);

    // TypeText
    interpreter.variables.set("createModTypeText", createModTypeText);
    interpreter.variables.set("startModTypeText", startModTypeText);
    interpreter.variables.set("eraseModTypeText", eraseModTypeText);
    interpreter.variables.set("skipModTypeText", skipModTypeText);
    interpreter.variables.set("resetModTypeText", resetModTypeText);
    interpreter.variables.set("destroyModTypeText", destroyModTypeText);

    // StarField
    interpreter.variables.set("createModStarField", createModStarField);
    interpreter.variables.set("setModStarSpeed", setModStarSpeed);
    interpreter.variables.set("destroyModStarField", destroyModStarField);

    // ExtendedSprite
    interpreter.variables.set("createModExtendedSprite", createModExtendedSprite);
    interpreter.variables.set("enableExtendedClicks", enableExtendedClicks);
    interpreter.variables.set("enableExtendedDrag", enableExtendedDrag);
    interpreter.variables.set("disableExtendedClicks", disableExtendedClicks);
    interpreter.variables.set("disableExtendedDrag", disableExtendedDrag);
    interpreter.variables.set("destroyModExtendedSprite", destroyModExtendedSprite);

    // Cleanup
    interpreter.variables.set("destroyAllDisplayObjects", destroyAllDisplayObjects);
}

    // ============================================================
    // LOAD
    // ============================================================

    public function load(file:String, gameAPI:Dynamic):Bool
    {
        destroy();

        #if sys
        try
        {
            if (!FileSystem.exists(file) || FileSystem.isDirectory(file))
                throw "HScript file not found: " + file;

            path = file;
            api = gameAPI;

            parser = new Parser();
            interpreter = new Interp();

            interpreter.variables.set("Math", Math);
            interpreter.variables.set("Std", Std);
            interpreter.variables.set("Type", Type);
            interpreter.variables.set("Reflect", Reflect);
            interpreter.variables.set("StringTools", StringTools);

            interpreter.variables.set("Saxe", gameAPI);
            interpreter.variables.set("game", gameAPI);
            interpreter.variables.set("PlayState", gameAPI);

            interpreter.variables.set("scriptPath", file);

            interpreter.variables.set("getModImage", getModImage);
            interpreter.variables.set("getModSound", getModSound);

            interpreter.variables.set("playModSound", playModSound);
            interpreter.variables.set("stopModSound", stopModSounds);

            interpreter.variables.set("loadModSparrow", loadModSparrow);
            
            interpreter.variables.set("loadModAnimate", loadModAnimate);
            interpreter.variables.set("createModAnimate", createModAnimate);
            interpreter.variables.set("playAnimate", playAnimate);
            interpreter.variables.set("pauseAnimate", pauseAnimate);
            interpreter.variables.set("resumeAnimate", resumeAnimate);
            interpreter.variables.set("destroyAnimate", destroyAnimate);
            interpreter.variables.set("destroyAllAnimates", destroyAllAnimates);
            
            interpreter.variables.set("createModSprite", createModSprite);

            interpreter.variables.set("createTrail", createTrail);
            interpreter.variables.set("destroyTrail", destroyTrail);
            interpreter.variables.set("destroyAllTrails", destroyAllTrails);

            registerShaderAPI();
            registerEffectsAPI();
            registerDisplayAPI();
            registerTimerTweenAPI();
            registerEmitterAPI();
            registerCameraAPI();
            registerSoundAPI();
            registerBarAPI();
            registerSpriteGroupAPI();
            registerSaveAPI();

            var source:String = File.getContent(file);
            source = resolveImports(source);

            var expression:Expr = parser.parseString(source);

            interpreter.execute(expression);

            loaded = true;

            trace("[SaxeHScript] Loaded: " + file);
            return true;
        }
        catch (e:Dynamic)
        {
            report("Load error (" + file + "): " + Std.string(e));
            destroy();
            return false;
        }
        #else
        report("Filesystem is unavailable on this target.");
        return false;
        #end
    }

    function registerTimerTweenAPI():Void
{
    interpreter.variables.set("FlxTimer", FlxTimer);
    interpreter.variables.set("FlxTween", FlxTween);
    interpreter.variables.set("FlxEase", FlxEase);

    interpreter.variables.set("createModTimer", createModTimer);
    interpreter.variables.set("cancelModTimer", cancelModTimer);
    interpreter.variables.set("resetModTimer", resetModTimer);
    interpreter.variables.set("destroyModTimer", destroyModTimer);
    interpreter.variables.set("destroyAllModTimers", destroyAllModTimers);

    interpreter.variables.set("createModTween", createModTween);
    interpreter.variables.set("createModAngleTween", createModAngleTween);
    interpreter.variables.set("createModColorTween", createModColorTween);
    interpreter.variables.set("cancelModTween", cancelModTween);
    interpreter.variables.set("destroyAllModTweens", destroyAllModTweens);
}

function registerEmitterAPI():Void
{
    interpreter.variables.set("FlxEmitter", FlxEmitter);
    interpreter.variables.set("FlxParticle", FlxParticle);

    interpreter.variables.set("createModEmitter", createModEmitter);
    interpreter.variables.set("startModEmitter", startModEmitter);
    interpreter.variables.set("stopModEmitter", stopModEmitter);
    interpreter.variables.set("destroyModEmitter", destroyModEmitter);
    interpreter.variables.set("destroyAllModEmitters", destroyAllModEmitters);
}

function registerCameraAPI():Void
{
    interpreter.variables.set("FlxCamera", FlxCamera);

    interpreter.variables.set("createModCamera", createModCamera);
    interpreter.variables.set("setModCameraZoom", setModCameraZoom);
    interpreter.variables.set("setModCameraTarget", setModCameraTarget);
    interpreter.variables.set("destroyModCamera", destroyModCamera);
}

function registerSoundAPI():Void
{
    interpreter.variables.set("FlxSound", FlxSound);

    interpreter.variables.set("playModSound", playModSound);
    interpreter.variables.set("stopModSound", stopModSound);
    interpreter.variables.set("pauseModSound", pauseModSound);
    interpreter.variables.set("resumeModSound", resumeModSound);
    interpreter.variables.set("setModSoundVolume", setModSoundVolume);
}

function registerBarAPI():Void
{
    interpreter.variables.set("FlxBar", FlxBar);

    interpreter.variables.set("createModBar", createModBar);
    interpreter.variables.set("updateModBar", updateModBar);
    interpreter.variables.set("destroyModBar", destroyModBar);
}

function registerSpriteGroupAPI():Void
{
    interpreter.variables.set("FlxSpriteGroup", FlxSpriteGroup);

    interpreter.variables.set("createModSpriteGroup", createModSpriteGroup);
    interpreter.variables.set("addToModSpriteGroup", addToModSpriteGroup);
    interpreter.variables.set("removeFromModSpriteGroup", removeFromModSpriteGroup);
    interpreter.variables.set("destroyModSpriteGroup", destroyModSpriteGroup);
}

function registerSaveAPI():Void
{
    interpreter.variables.set("FlxSave", FlxSave);

    interpreter.variables.set("createModSave", createModSave);
    interpreter.variables.set("bindModSave", bindModSave);
    interpreter.variables.set("flushModSave", flushModSave);
    interpreter.variables.set("destroyModSave", destroyModSave);
}

    // ============================================================
// FLX BACKDROP
// ============================================================

public function createModBackdrop(
    x:Float,
    y:Float,
    imageName:String,
    speedX:Float = 0,
    speedY:Float = 0
):FlxBackdrop
{
    #if sys
    try
    {
        var imagePath = getModImage(imageName);

        if (imagePath == "")
            throw "Backdrop image not found: " + imageName;

        var bitmap = BitmapData.fromFile(imagePath);

        if (bitmap == null)
            throw "Could not load backdrop bitmap.";

        var backdrop = new FlxBackdrop(bitmap);

        backdrop.x = x;
        backdrop.y = y;
        backdrop.velocity.set(speedX, speedY);

        modBackdrops.push(backdrop);

        if (api != null)
            api.add(backdrop);

        return backdrop;
    }
    catch (e:Dynamic)
    {
        report("Backdrop error: " + Std.string(e));
    }
    #else
    report("Backdrop filesystem unavailable.");
    #end

    return null;
}

public function destroyModBackdrop(
    backdrop:FlxBackdrop
):Void
{
    if (backdrop == null)
        return;

    if (api != null)
        api.remove(backdrop);

    modBackdrops.remove(backdrop);
    backdrop.destroy();
}
    // ============================================================
// FLX TYPE TEXT
// ============================================================

public function createModTypeText(
    x:Float,
    y:Float,
    width:Int,
    text:String,
    size:Int = 16
):FlxTypeText
{
    try
    {
        var typeText = new FlxTypeText(
            x,
            y,
            width,
            text,
            size
        );

        modTypeTexts.push(typeText);

        if (api != null)
            api.add(typeText);

        return typeText;
    }
    catch (e:Dynamic)
    {
        report("TypeText creation error: " + Std.string(e));
    }

    return null;
}

public function startModTypeText(
    text:FlxTypeText,
    delay:Float = 0.05,
    autoErase:Bool = false
):Void
{
    if (text == null)
        return;

    text.start(delay, true, autoErase);
}

public function eraseModTypeText(
    text:FlxTypeText,
    delay:Float = 0.02
):Void
{
    if (text == null)
        return;

    text.erase(delay, true);
}

public function skipModTypeText(
    text:FlxTypeText
):Void
{
    if (text != null)
        text.skip();
}

public function resetModTypeText(
    text:FlxTypeText,
    newText:String
):Void
{
    if (text != null)
        text.resetText(newText);
}

public function destroyModTypeText(
    text:FlxTypeText
):Void
{
    if (text == null)
        return;

    if (api != null)
        api.remove(text);

    modTypeTexts.remove(text);
    text.destroy();
}
    // ============================================================
// FLX STAR FIELD 2D
// ============================================================

public function createModStarField(
    x:Int = 0,
    y:Int = 0,
    width:Int = 1280,
    height:Int = 720,
    amount:Int = 300
):FlxStarField2D
{
    try
    {
        width = Std.int(Math.max(1, Math.min(8192, width)));
        height = Std.int(Math.max(1, Math.min(8192, height)));
        amount = Std.int(Math.max(1, Math.min(2000, amount)));

        var stars = new FlxStarField2D(
            x,
            y,
            width,
            height,
            amount
        );

        modStarFields.push(stars);

        if (api != null)
            api.add(stars);

        return stars;
    }
    catch (e:Dynamic)
    {
        report("StarField error: " + Std.string(e));
    }

    return null;
}

public function setModStarSpeed(
    stars:FlxStarField2D,
    speedX:Float,
    speedY:Float
):Void
{
    if (stars == null)
        return;

    stars.starVelocityOffset.x = speedX;
    stars.starVelocityOffset.y = speedY;
}

public function destroyModStarField(
    stars:FlxStarField2D
):Void
{
    if (stars == null)
        return;

    if (api != null)
        api.remove(stars);

    modStarFields.remove(stars);
    stars.destroy();
}
    // ============================================================
// FLX EXTENDED SPRITE
// ============================================================

public function createModExtendedSprite(
    x:Float,
    y:Float,
    imageName:String
):FlxExtendedMouseSprite
{
    #if sys
    try
    {
        var imagePath = getModImage(imageName);

        if (imagePath == "")
            throw "ExtendedSprite image not found: " + imageName;

        var bitmap = BitmapData.fromFile(imagePath);

        if (bitmap == null)
            throw "Could not load ExtendedSprite bitmap.";

        var sprite = new FlxExtendedMouseSprite(
            x,
            y,
            bitmap
        );

        modExtendedSprites.push(sprite);

        if (api != null)
            api.add(sprite);

        return sprite;
    }
    catch (e:Dynamic)
    {
        report("ExtendedSprite error: " + Std.string(e));
    }
    #else
    report("ExtendedSprite filesystem unavailable.");
    #end

    return null;
}

public function enableExtendedClicks(
    sprite:FlxExtendedMouseSprite,
    onRelease:Bool = true,
    pixelPerfect:Bool = false
):Void
{
    if (sprite == null)
        return;

    sprite.enableMouseClicks(onRelease, pixelPerfect);
}

public function enableExtendedDrag(
    sprite:FlxExtendedMouseSprite,
    lockCenter:Bool = false
):Void
{
    if (sprite == null)
        return;

    sprite.enableMouseDrag(lockCenter);
}

public function disableExtendedClicks(
    sprite:FlxExtendedMouseSprite
):Void
{
    if (sprite != null)
        sprite.disableMouseClicks();
}

public function disableExtendedDrag(
    sprite:FlxExtendedMouseSprite
):Void
{
    if (sprite != null)
        sprite.disableMouseDrag();
}

public function destroyModExtendedSprite(
    sprite:FlxExtendedMouseSprite
):Void
{
    if (sprite == null)
        return;

    if (api != null)
        api.remove(sprite);

    modExtendedSprites.remove(sprite);
    sprite.destroy();
}
    // ============================================================
// DISPLAY OBJECT CLEANUP
// ============================================================

public function destroyAllDisplayObjects():Void
{
    for (item in modBackdrops.copy())
    {
        if (item == null)
            continue;

        if (api != null)
            api.remove(item);

        item.destroy();
    }

    modBackdrops = [];

    for (item in modTypeTexts.copy())
    {
        if (item == null)
            continue;

        if (api != null)
            api.remove(item);

        item.destroy();
    }

    modTypeTexts = [];

    for (item in modStarFields.copy())
    {
        if (item == null)
            continue;

        if (api != null)
            api.remove(item);

        item.destroy();
    }

    modStarFields = [];

    for (item in modExtendedSprites.copy())
    {
        if (item == null)
            continue;

        if (api != null)
            api.remove(item);

        item.destroy();
    }

    modExtendedSprites = [];
}
    
    // ============================================================
    // FLXANIMATE
    // ============================================================

    #if sys
    function findAnimateFile(
        name:String,
        extensions:Array<String>
    ):String
    {
        var root = getModRoot();

        if (root == "" || !isSafeRelativePath(name))
            return "";

        var normalized = name.split("\\").join("/");
        var candidates:Array<String> = [];

        var hasExtension = false;

        for (ext in extensions)
        {
            if (normalized.toLowerCase().endsWith(ext))
            {
                hasExtension = true;
                break;
            }
        }

        if (hasExtension)
        {
            candidates.push(root + "/images/" + normalized);
        }
        else
        {
            for (ext in extensions)
                candidates.push(root + "/images/" + normalized + ext);
        }

        for (candidate in candidates)
        {
            if (FileSystem.exists(candidate)
                && !FileSystem.isDirectory(candidate))
                return candidate;
        }

        return "";
    }
    #end

    /**
     * Creates a FlxAnimate instance using files
     * stored inside the mod.
     *
     * Expected files:
     * images/character.png
     * images/character-Animation.json
     * images/character-spritemap.json
     */
    public function createModAnimate(
        x:Float,
        y:Float,
        name:String
    ):PsychFlxAnimate
    {
        #if sys
        try
        {
            if (!isSafeRelativePath(name))
                return null;

            var imagePath = findAnimateFile(
                name,
                [".png"]
            );

            var atlasPath = findAnimateFile(
                name + "-Animation",
                [".json"]
            );

            var spriteMapPath = findAnimateFile(
                name + "-spritemap",
                [".json"]
            );

            if (imagePath == ""
                || atlasPath == ""
                || spriteMapPath == "")
            {
                report("FlxAnimate files not found: " + name);
                return null;
            }

            var bitmap = BitmapData.fromFile(imagePath);

            if (bitmap == null)
                throw "Could not load image: " + imagePath;

            var atlasContent = File.getContent(atlasPath);
            var spriteMapContent = File.getContent(spriteMapPath);

            if (atlasContent == null || spriteMapContent == null)
                throw "Could not read atlas JSON files.";

            var atlasData:Dynamic = haxe.Json.parse(
                atlasContent
            );

            var sprite:PsychFlxAnimate =
                new PsychFlxAnimate(x, y);

            sprite.loadAtlasEx(
                bitmap,
                spriteMapContent,
                atlasData
            );

            modAnimates.push(sprite);

            if (api != null)
                api.add(sprite);

            trace("[SaxeMods] FlxAnimate loaded: " + name);

            return sprite;
        }
        catch (e:Dynamic)
        {
            report(
                "FlxAnimate loading error (" +
                name + "): " + Std.string(e)
            );
        }
        #else
        report("FlxAnimate filesystem unavailable.");
        #end

        return null;
    }

    /**
     * Loads FlxAnimate into an existing instance.
     */
    public function loadModAnimate(
        sprite:PsychFlxAnimate,
        name:String
    ):Bool
    {
        if (sprite == null)
            return false;

        var loaded = createModAnimate(
            sprite.x,
            sprite.y,
            name
        );

        if (loaded == null)
            return false;

        if (api != null)
            api.remove(loaded);

        modAnimates.remove(loaded);

        sprite.destroy();

        return true;
    }

    /**
     * Start the current FlxAnimate timeline.
     */
    public function playAnimate(
        sprite:PsychFlxAnimate
    ):Void
    {
        if (sprite == null)
            return;

        try
        {
            if (sprite.anim == null)
                return;

            sprite.resumeAnimation();
        }
        catch (e:Dynamic)
        {
            report("FlxAnimate play error: " + Std.string(e));
        }
    }

    /**
     * Pause animation.
     */
    public function pauseAnimate(
        sprite:PsychFlxAnimate
    ):Void
    {
        if (sprite == null)
            return;

        sprite.pauseAnimation();
    }

    /**
     * Resume animation.
     */
    public function resumeAnimate(
        sprite:PsychFlxAnimate
    ):Void
    {
        if (sprite == null)
            return;

        sprite.resumeAnimation();
    }

    /**
     * Remove and destroy an animation.
     */
    public function destroyAnimate(
        sprite:PsychFlxAnimate
    ):Void
    {
        if (sprite == null)
            return;

        if (api != null)
            api.remove(sprite);

        modAnimates.remove(sprite);

        sprite.destroy();
    }

    /**
     * Destroy all animations created by this script.
     */
    public function destroyAllAnimates():Void
    {
        for (sprite in modAnimates.copy())
        {
            if (sprite == null)
                continue;

            if (api != null)
                api.remove(sprite);

            sprite.destroy();
        }

        modAnimates = [];
    }


    // ============================================================
    // MOD ROOT
    // ============================================================

    function getModRoot():String
    {
        if (path == null || path == "")
            return "";

        var normalized = path.split("\\").join("/");
        var marker = "/data/scripts/";
        var index = normalized.lastIndexOf(marker);

        if (index >= 0)
            return normalized.substr(0, index);

        marker = "data/scripts/";
        index = normalized.indexOf(marker);

        if (index >= 0)
        {
            var root = normalized.substr(0, index);

            while (root.endsWith("/"))
                root = root.substr(0, root.length - 1);

            return root;
        }

        return "";
    }

    // ============================================================
    // PATH VALIDATION
    // ============================================================

    function isSafeRelativePath(name:String):Bool
    {
        if (name == null || name == "")
            return false;

        var normalized = name.split("\\").join("/");

        if (normalized.startsWith("/") || normalized.indexOf(":") >= 0)
            return false;

        var parts = normalized.split("/");

        for (part in parts)
        {
            if (part == ".." || part == "")
                return false;
        }

        return true;
    }

    // ============================================================
    // FILE SEARCH
    // ============================================================

    #if sys
    function findModFile(
        folder:String,
        name:String,
        extensions:Array<String>
    ):String
    {
        var root = getModRoot();

        if (
            root == "" ||
            !isSafeRelativePath(name) ||
            !isSafeRelativePath(folder)
        )
        {
            return "";
        }

        var relative = name.split("\\").join("/");
        var hasExtension = false;

        for (extension in extensions)
        {
            if (relative.toLowerCase().endsWith(extension.toLowerCase()))
            {
                hasExtension = true;
                break;
            }
        }

        var candidates:Array<String> = [];

        if (hasExtension)
        {
            candidates.push(root + "/" + folder + "/" + relative);
        }
        else
        {
            for (extension in extensions)
                candidates.push(root + "/" + folder + "/" + relative + extension);
        }

        for (candidate in candidates)
        {
            try
            {
                if (
                    FileSystem.exists(candidate) &&
                    !FileSystem.isDirectory(candidate)
                )
                {
                    return candidate;
                }
            }
            catch (e:Dynamic)
            {
                trace("[SaxeMods] Cannot inspect resource: " + candidate);
            }
        }

        return "";
    }
    #end

    // ============================================================
    // IMAGES
    // ============================================================

    public function getModImage(name:String):String
    {
        #if sys
        return findModFile("images", name, [".png", ".jpg", ".jpeg"]);
        #else
        return "";
        #end
    }

    // ============================================================
    // SOUNDS
    // ============================================================

    public function getModSound(name:String):String
    {
        #if sys
        return findModFile("sounds", name, [".ogg", ".mp3", ".wav"]);
        #else
        return "";
        #end
    }

    public function playModSound(
        name:String,
        volume:Float = 1,
        looped:Bool = false
    ):Dynamic
    {
        #if sys
        try
        {
            var soundPath = getModSound(name);

            if (soundPath == "")
            {
                trace("[SaxeMods] Sound not found: " + name);
                return null;
            }

            var sound = Sound.fromFile(soundPath);

            if (sound == null)
                return null;

            if (Math.isNaN(volume))
                volume = 1;

            volume = Math.max(0, Math.min(1, volume));

            var playingSound = FlxG.sound.play(
                sound,
                volume,
                looped
            );

            if (playingSound != null)
                modSounds.push(playingSound);

            return playingSound;
        }
        catch (e:Dynamic)
        {
            report("Sound error (" + name + "): " + Std.string(e));
        }
        #end

        return null;
    }

    public function stopModSounds():Void
    {
        for (sound in modSounds)
        {
            if (sound == null)
                continue;

            try
            {
                sound.stop();
            }
            catch (e:Dynamic)
            {
                trace("[SaxeMods] Could not stop mod sound: " + Std.string(e));
            }
        }

        modSounds = [];
    }

    // ============================================================
    // SPARROW
    // ============================================================

    public function loadModSparrow(
        sprite:FlxSprite,
        name:String
    ):Bool
    {
        #if sys
        try
        {
            if (sprite == null)
                return false;

            var imagePath = findModFile("images", name, [".png"]);

            if (imagePath == "")
                return false;

            var xmlName = name;

            if (xmlName.toLowerCase().endsWith(".png"))
                xmlName = xmlName.substr(0, xmlName.length - 4);

            var xmlPath = findModFile("images", xmlName, [".xml"]);

            if (xmlPath == "")
                return false;

            var bitmap = BitmapData.fromFile(imagePath);

            if (bitmap == null)
                return false;

            var xmlContent = File.getContent(xmlPath);

            if (xmlContent == null || xmlContent == "")
                return false;

            var frames = FlxAtlasFrames.fromSparrow(
                bitmap,
                xmlContent
            );

            if (frames == null)
                return false;

            sprite.frames = frames;

            trace("[SaxeMods] Loaded Sparrow: " + name);
            return true;
        }
        catch (e:Dynamic)
        {
            report("Spritesheet error (" + name + "): " + Std.string(e));
        }
        #end

        return false;
    }

    public function createModSprite(
        x:Float,
        y:Float,
        name:String
    ):FlxSprite
    {
        var sprite = new FlxSprite(x, y);

        if (!loadModSparrow(sprite, name))
        {
            sprite.destroy();
            return null;
        }

        return sprite;
    }

    // ============================================================
    // TRAILS
    // ============================================================

    public function createTrail(
        target:FlxSprite,
        length:Int = 4,
        delay:Int = 24,
        alpha:Float = 0.3,
        diff:Float = 0.069
    ):FlxTrail
    {
        if (target == null)
            return null;

        var trail = new FlxTrail(
            target,
            null,
            length,
            delay,
            alpha,
            diff
        );

        if (api != null)
            api.add(trail);

        modTrails.push(trail);

        return trail;
    }

    public function destroyTrail(trail:FlxTrail):Void
    {
        if (trail == null)
            return;

        if (api != null)
            api.remove(trail);

        trail.destroy();
        modTrails.remove(trail);
    }

    public function destroyAllTrails():Void
    {
        for (trail in modTrails.copy())
        {
            if (trail == null)
                continue;

            if (api != null)
                api.remove(trail);

            trail.destroy();
        }

        modTrails = [];
    }

    // ============================================================
    // SHADER API REGISTRATION
    // ============================================================

    function registerShaderAPI():Void
    {
        interpreter.variables.set("loadModShader", loadModShader);
        interpreter.variables.set("applyModShader", applyModShader);
        interpreter.variables.set("removeModShader", removeModShader);
        interpreter.variables.set("removeAllModShaders", removeAllModShaders);

        interpreter.variables.set("setShaderFloat", setShaderFloat);
        interpreter.variables.set("getShaderFloat", getShaderFloat);

        interpreter.variables.set("setShaderFloatArray", setShaderFloatArray);
        interpreter.variables.set("getShaderFloatArray", getShaderFloatArray);

        interpreter.variables.set("setShaderInt", setShaderInt);
        interpreter.variables.set("getShaderInt", getShaderInt);

        interpreter.variables.set("setShaderIntArray", setShaderIntArray);
        interpreter.variables.set("getShaderIntArray", getShaderIntArray);

        interpreter.variables.set("setShaderBool", setShaderBool);
        interpreter.variables.set("getShaderBool", getShaderBool);

        interpreter.variables.set("setShaderBoolArray", setShaderBoolArray);
        interpreter.variables.set("getShaderBoolArray", getShaderBoolArray);

        interpreter.variables.set("setShaderSampler2D", setShaderSampler2D);
        interpreter.variables.set("getShaderSampler2D", getShaderSampler2D);
    }

    function registerEffectsAPI():Void
{
    // Effect sprites
    interpreter.variables.set("createEffectSprite", createEffectSprite);

    // Outline
    interpreter.variables.set("addOutlineEffect", addOutlineEffect);

    // Rainbow
    interpreter.variables.set("addRainbowEffect", addRainbowEffect);

    // Glitch
    interpreter.variables.set("addGlitchEffect", addGlitchEffect);

    // Wave
    interpreter.variables.set("addWaveEffect", addWaveEffect);

    // Shake
    interpreter.variables.set("addShakeEffect", addShakeEffect);

    // Trail
    interpreter.variables.set("addTrailEffect", addTrailEffect);

    // Effect control
    interpreter.variables.set("setEffectActive", setEffectActive);
    interpreter.variables.set("setEffectSpriteEnabled", setEffectSpriteEnabled);

    // Cleanup
    interpreter.variables.set("removeEffect", removeEffect);
    interpreter.variables.set("removeAllEffects", removeAllEffects);
}
    
// ============================================================
// EFFECT SPRITES
// ============================================================

public function createEffectSprite(
    target:FlxSprite
):FlxEffectSprite
{
    if (target == null)
        return null;

    try
    {
        var effectSprite = new FlxEffectSprite(target);

        // The original sprite continues updating in the game.
        effectSprite.updateTargetAnimation = false;

        effectTargets.push(target);
        modEffectSprites.push(effectSprite);

        target.visible = false;

        if (api != null)
            api.add(effectSprite);

        return effectSprite;
    }
    catch (e:Dynamic)
    {
        report("Effect sprite error: " + Std.string(e));
    }

    return null;
}

// ============================================================
// ADD EFFECT
// ============================================================

function attachEffect(
    target:FlxEffectSprite,
    effect:IFlxEffect
):Bool
{
    if (target == null || effect == null)
        return false;

    try
    {
        if (!modEffectSprites.contains(target))
            throw "Effect sprite was not created by this script.";

        target.effects.push(effect);
        modEffects.push(effect);

        return true;
    }
    catch (e:Dynamic)
    {
        report("Attach effect error: " + Std.string(e));
    }

    return false;
}

// ============================================================
// OUTLINE
// ============================================================

public function addOutlineEffect(
    target:FlxEffectSprite,
    color:Int = 0xFFFFFFFF,
    thickness:Int = 2,
    quality:Float = 1
):IFlxEffect
{
    try
    {
        var effect = new FlxOutlineEffect(
            null,
            cast color,
            thickness,
            0,
            quality
        );

        if (attachEffect(target, effect))
            return effect;

        effect.destroy();
    }
    catch (e:Dynamic)
    {
        report("Outline error: " + Std.string(e));
    }

    return null;
}

// ============================================================
// RAINBOW
// ============================================================

public function addRainbowEffect(
    target:FlxEffectSprite,
    alpha:Float = 1,
    brightness:Float = 1,
    speed:Float = 5,
    startHue:Int = 0
):IFlxEffect
{
    try
    {
        var effect = new FlxRainbowEffect(
            alpha,
            brightness,
            speed,
            startHue
        );

        if (attachEffect(target, effect))
            return effect;

        effect.destroy();
    }
    catch (e:Dynamic)
    {
        report("Rainbow error: " + Std.string(e));
    }

    return null;
}

// ============================================================
// GLITCH
// ============================================================

public function addGlitchEffect(
    target:FlxEffectSprite,
    strength:Int = 4,
    size:Int = 1,
    delay:Float = 0.05
):IFlxEffect
{
    try
    {
        var effect = new FlxGlitchEffect(
            strength,
            size,
            delay
        );

        if (attachEffect(target, effect))
            return effect;

        effect.destroy();
    }
    catch (e:Dynamic)
    {
        report("Glitch error: " + Std.string(e));
    }

    return null;
}

// ============================================================
// WAVE
// ============================================================

public function addWaveEffect(
    target:FlxEffectSprite,
    strength:Int = 10,
    center:Float = 0.5,
    speed:Float = 3,
    wavelength:Int = 5
):IFlxEffect
{
    try
    {
        var effect = new FlxWaveEffect(
            null,
            strength,
            center,
            speed,
            wavelength
        );

        if (attachEffect(target, effect))
            return effect;

        effect.destroy();
    }
    catch (e:Dynamic)
    {
        report("Wave error: " + Std.string(e));
    }

    return null;
}

// ============================================================
// SHAKE
// ============================================================

public function addShakeEffect(
    target:FlxEffectSprite,
    intensity:Float = 5,
    duration:Float = 0.5
):IFlxEffect
{
    try
    {
        var effect = new FlxShakeEffect(
            intensity,
            duration
        );

        if (attachEffect(target, effect))
        {
            effect.start();
            return effect;
        }

        effect.destroy();
    }
    catch (e:Dynamic)
    {
        report("Shake error: " + Std.string(e));
    }

    return null;
}

// ============================================================
// TRAIL EFFECT
// ============================================================

public function addTrailEffect(
    target:FlxEffectSprite,
    length:Int = 10,
    alpha:Float = 0.5,
    framesDelay:Int = 2,
    cachePixels:Bool = true
):IFlxEffect
{
    try
    {
        var effect = new FlxTrailEffect(
            target,
            length,
            alpha,
            framesDelay,
            cachePixels
        );

        if (attachEffect(target, effect))
            return effect;

        effect.destroy();
    }
    catch (e:Dynamic)
    {
        report("Trail effect error: " + Std.string(e));
    }

    return null;
}

// ============================================================
// EFFECT CONTROL
// ============================================================

public function setEffectActive(
    effect:IFlxEffect,
    active:Bool
):Void
{
    if (effect == null)
        return;

    effect.active = active;
}

public function setEffectSpriteEnabled(
    target:FlxEffectSprite,
    enabled:Bool
):Void
{
    if (target == null)
        return;

    target.effectsEnabled = enabled;
}

// ============================================================
// REMOVE EFFECT
// ============================================================

public function removeEffect(
    target:FlxEffectSprite,
    effect:IFlxEffect
):Void
{
    if (target == null || effect == null)
        return;

    if (!modEffectSprites.contains(target))
        return;

    target.effects.remove(effect);
    modEffects.remove(effect);

    effect.destroy();
}

// ============================================================
// REMOVE ALL EFFECTS
// ============================================================

public function removeAllEffects():Void
{
    for (effect in modEffects.copy())
    {
        if (effect == null)
            continue;

        effect.destroy();
    }

    modEffects = [];

    for (sprite in modEffectSprites.copy())
    {
        if (sprite == null)
            continue;

        if (api != null)
            api.remove(sprite);

        sprite.destroy();
    }

    modEffectSprites = [];

    for (target in effectTargets)
    {
        if (target != null)
            target.visible = true;
    }

    effectTargets = [];
}


    // ============================================================
    // SHADER LOADING
    // ============================================================

    public function loadModShader(
        name:String,
        ?vertexName:String
    ):FlxShader
    {
        #if sys
        try
        {
            var fragmentPath = findModFile(
                "data/shaders",
                name,
                [".frag"]
            );

            trace("[SaxeShaders] Searching: " + name);
            trace("[SaxeShaders] Path: " + fragmentPath);

            if (fragmentPath == "")
                throw "Fragment shader not found: " + name;

            var fragmentSource = File.getContent(fragmentPath);

            if (fragmentSource == null || fragmentSource == "")
                throw "Fragment shader is empty: " + name;

            var vertexSource:String = null;

            if (vertexName != null && vertexName != "")
            {
                var vertexPath = findModFile(
                    "data/shaders",
                    vertexName,
                    [".vert"]
                );

                if (vertexPath == "")
                    throw "Vertex shader not found: " + vertexName;

                vertexSource = File.getContent(vertexPath);

                if (vertexSource == null || vertexSource == "")
                    throw "Vertex shader is empty: " + vertexName;
            }

            var shader:FlxShader = FlxShaderTranslator.fromSource(
                fragmentSource,
                vertexSource
            );

            if (shader == null)
                throw "FlxShaderTranslator returned null";

            modShaders.push(shader);

            trace("[SaxeShaders] Shader created: " + name);

            return shader;
        }
        catch (e:Dynamic)
        {
            report("Shader loading error (" + name + "): " + Std.string(e));
        }
        #else
        report("Shader filesystem is unavailable on this target.");
        #end

        return null;
    }

    // ============================================================
    // SHADER APPLICATION
    // ============================================================

    public function applyModShader(
        target:Dynamic,
        shader:FlxShader
    ):Bool
    {
        try
        {
            if (target == null)
                throw "Shader target is null";

            if (shader == null)
                throw "Shader is null";

            removeModShader(target);

            var success = FlxShaderTranslator.apply(
                target,
                shader
            );

            if (!success)
                throw "FlxShaderTranslator failed to apply shader";

            appliedShaders.push({
                target: target,
                shader: shader
            });

            trace("[SaxeShaders] Shader applied successfully!");

            return true;
        }
        catch (e:Dynamic)
        {
            report("Shader application error: " + Std.string(e));
        }

        return false;
    }

    // ============================================================
    // SHADER REMOVAL
    // ============================================================

    public function removeModShader(target:Dynamic):Void
    {
        if (target == null)
            return;

        try
        {
            FlxShaderTranslator.remove(target);

            for (entry in appliedShaders.copy())
            {
                if (entry != null && entry.target == target)
                    appliedShaders.remove(entry);
            }

            trace("[SaxeShaders] Shader removed.");
        }
        catch (e:Dynamic)
        {
            report("Shader removal error: " + Std.string(e));
        }
    }

    public function removeAllModShaders():Void
    {
        try
        {
            for (entry in appliedShaders.copy())
            {
                if (entry == null || entry.target == null)
                    continue;

                FlxShaderTranslator.remove(entry.target);
            }

            appliedShaders = [];
            modShaders = [];

            trace("[SaxeShaders] All mod shaders removed.");
        }
        catch (e:Dynamic)
        {
            report("Shader cleanup error: " + Std.string(e));
        }
    }

    // ============================================================
    // SHADER UNIFORM HELPERS
    // ============================================================

    function getUniform(shader:FlxShader, name:String):Dynamic
    {
        if (shader == null)
            throw "Shader is null";

        if (shader.data == null)
            throw "Shader data is null";

        var uniform = Reflect.field(shader.data, name);

        if (uniform == null)
            throw "Uniform not found: " + name;

        return uniform;
    }

    function setUniformValue(
        shader:FlxShader,
        name:String,
        value:Dynamic
    ):Void
    {
        var uniform = getUniform(shader, name);

        Reflect.setField(uniform, "value", value);
    }

    function getUniformValue(
        shader:FlxShader,
        name:String
    ):Dynamic
    {
        var uniform = getUniform(shader, name);

        return Reflect.field(uniform, "value");
    }

    // ============================================================
    // FLOAT
    // ============================================================

    public function setShaderFloat(
        shader:FlxShader,
        name:String,
        value:Float
    ):Void
    {
        try
        {
            FlxShaderTranslator.setFloat(shader, name, value);
        }
        catch (e:Dynamic)
        {
            report("Shader float error: " + Std.string(e));
        }
    }

    public function getShaderFloat(
        shader:FlxShader,
        name:String
    ):Null<Float>
    {
        try
        {
            var value:Dynamic = getUniformValue(shader, name);

            if (value == null || value.length == 0)
                return null;

            return cast value[0];
        }
        catch (e:Dynamic)
        {
            report("Shader float read error: " + Std.string(e));
        }

        return null;
    }

    // ============================================================
    // FLOAT ARRAY
    // ============================================================

    public function setShaderFloatArray(
        shader:FlxShader,
        name:String,
        value:Array<Float>
    ):Void
    {
        try
        {
            FlxShaderTranslator.setFloatArray(shader, name, value);
        }
        catch (e:Dynamic)
        {
            report("Shader float array error: " + Std.string(e));
        }
    }

    public function getShaderFloatArray(
        shader:FlxShader,
        name:String
    ):Array<Float>
    {
        try
        {
            return cast getUniformValue(shader, name);
        }
        catch (e:Dynamic)
        {
            report("Shader float array read error: " + Std.string(e));
        }

        return null;
    }

    // ============================================================
    // INT
    // ============================================================

    public function setShaderInt(
        shader:FlxShader,
        name:String,
        value:Int
    ):Void
    {
        try
        {
            FlxShaderTranslator.setInt(shader, name, value);
        }
        catch (e:Dynamic)
        {
            report("Shader int error: " + Std.string(e));
        }
    }

    public function getShaderInt(
        shader:FlxShader,
        name:String
    ):Null<Int>
    {
        try
        {
            var value:Dynamic = getUniformValue(shader, name);

            if (value == null || value.length == 0)
                return null;

            return cast value[0];
        }
        catch (e:Dynamic)
        {
            report("Shader int read error: " + Std.string(e));
        }

        return null;
    }

    // ============================================================
    // INT ARRAY
    // ============================================================

    public function setShaderIntArray(
        shader:FlxShader,
        name:String,
        value:Array<Int>
    ):Void
    {
        try
        {
            FlxShaderTranslator.setIntArray(shader, name, value);
        }
        catch (e:Dynamic)
        {
            report("Shader int array error: " + Std.string(e));
        }
    }

    public function getShaderIntArray(
        shader:FlxShader,
        name:String
    ):Array<Int>
    {
        try
        {
            return cast getUniformValue(shader, name);
        }
        catch (e:Dynamic)
        {
            report("Shader int array read error: " + Std.string(e));
        }

        return null;
    }

    // ============================================================
    // BOOL
    // ============================================================

    public function setShaderBool(
        shader:FlxShader,
        name:String,
        value:Bool
    ):Void
    {
        try
        {
            FlxShaderTranslator.setBool(shader, name, value);
        }
        catch (e:Dynamic)
        {
            report("Shader bool error: " + Std.string(e));
        }
    }

    public function getShaderBool(
        shader:FlxShader,
        name:String
    ):Null<Bool>
    {
        try
        {
            var value:Dynamic = getUniformValue(shader, name);

            if (value == null || value.length == 0)
                return null;

            return cast value[0];
        }
        catch (e:Dynamic)
        {
            report("Shader bool read error: " + Std.string(e));
        }

        return null;
    }

    // ============================================================
    // BOOL ARRAY
    // ============================================================

    public function setShaderBoolArray(
        shader:FlxShader,
        name:String,
        value:Array<Bool>
    ):Void
    {
        try
        {
            FlxShaderTranslator.setBoolArray(shader, name, value);
        }
        catch (e:Dynamic)
        {
            report("Shader bool array error: " + Std.string(e));
        }
    }

    public function getShaderBoolArray(
        shader:FlxShader,
        name:String
    ):Array<Bool>
    {
        try
        {
            return cast getUniformValue(shader, name);
        }
        catch (e:Dynamic)
        {
            report("Shader bool array read error: " + Std.string(e));
        }

        return null;
    }

    // ============================================================
    // SAMPLER 2D
    // ============================================================

    public function setShaderSampler2D(
        shader:FlxShader,
        name:String,
        value:BitmapData
    ):Void
    {
        try
        {
            FlxShaderTranslator.setSampler2D(
                shader,
                name,
                value
            );
        }
        catch (e:Dynamic)
        {
            report("Shader sampler error: " + Std.string(e));
        }
    }

    public function getShaderSampler2D(
        shader:FlxShader,
        name:String
    ):BitmapData
    {
        try
        {
            var uniform = getUniform(shader, name);
            return cast Reflect.field(uniform, "input");
        }
        catch (e:Dynamic)
        {
            report("Shader sampler read error: " + Std.string(e));
        }

        return null;
    }

    // ============================================================
    // IMPORTS
    // ============================================================

    function resolveImports(source:String):String
    {
        var lines = source.split("\n");
        var output:Array<String> = [];

        for (line in lines)
        {
            var trimmed = line.trim();

            if (StringTools.startsWith(trimmed, "import "))
            {
                resolveImport(trimmed);
                output.push("");
            }
            else
            {
                output.push(line);
            }
        }

        return output.join("\n");
    }

    function resolveImport(line:String):Void
    {
        var declaration = line.substr(7).trim();

        if (StringTools.endsWith(declaration, ";"))
            declaration = declaration.substr(0, declaration.length - 1).trim();

        var alias:String = null;
        var aliasParts = declaration.split(" as ");

        if (aliasParts.length == 2)
        {
            declaration = aliasParts[0].trim();
            alias = aliasParts[1].trim();
        }

        if (declaration == "" || declaration.indexOf("*") != -1)
            throw "Unsupported import: " + line;

        var classType = Type.resolveClass(declaration);

        if (classType != null)
        {
            var name = alias != null
                ? alias
                : declaration.split(".").pop();

            interpreter.variables.set(name, classType);
            return;
        }

        var enumType = Type.resolveEnum(declaration);

        if (enumType != null)
        {
            var name = alias != null
                ? alias
                : declaration.split(".").pop();

            interpreter.variables.set(name, enumType);
            return;
        }

        throw "Could not resolve import: " + declaration;
    }

    // ============================================================
    // CALLBACKS
    // ============================================================

    public function call(
        name:String,
        args:Array<Dynamic> = null
    ):Dynamic
    {
        if (!loaded || interpreter == null || name == null || name == "")
            return null;

        try
        {
            var callback = interpreter.variables.get(name);

            if (callback == null || !Reflect.isFunction(callback))
                return null;

            return Reflect.callMethod(
                null,
                callback,
                args == null ? [] : args
            );
        }
        catch (e:Dynamic)
        {
            report("Callback " + name + ": " + Std.string(e));
        }

        return null;
    }

    // ============================================================
    // DESTROY
    // ============================================================

    public function destroy():Void
    {
        stopModSounds();
        destroyAllTrails();

        removeAllModShaders();
        destroyAllDisplayObjects();

        loaded = false;

        interpreter = null;
        parser = null;

        api = null;
        path = "";
    }

    // ============================================================
    // ERROR REPORT
    // =====================destroyAllDisplayObjects();=======================================

    function report(message:String):Void
    {
        ModManager.addError(
            "[HScript] " + message
        );
    }
}
