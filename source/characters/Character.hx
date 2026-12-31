package characters;

import flixel.FlxSprite;
import flixel.math.FlxPoint;
import flixel.graphics.frames.FlxAtlasFrames;
import openfl.utils.Assets;
import openfl.display.BitmapData;
import haxe.Json;
import backend.ModPaths;
import StringTools;

#if sys
import sys.FileSystem;
#end

#if flxanimate
import flxanimate.PsychFlxAnimate;
#end

typedef CharacterAnimation =
{
    var name:String;
    var prefix:String;
    @:optional var singDuration:Float;
    @:optional var fps:Int;
    @:optional var loop:Bool;
    @:optional var indices:Array<Int>;
    @:optional var offsetX:Float;
    @:optional var offsetY:Float;
}

typedef CharacterConfig =
{
    var image:String;
    @:optional var scale:Float;
    @:optional var flipX:Bool;
    @:optional var antialiasing:Bool;
    @:optional var position:Array<Float>;
    @:optional var cameraPosition:Array<Float>;
    @:optional var singDuration:Float;
    @:optional var animations:Array<CharacterAnimation>;
}

class Character extends FlxSprite
{
    public var curCharacter:String = "bf";
    public var isPlayer:Bool = false;

    public var danced:Bool = false;
    public var holdTimer:Float = 0;

    public var singDuration:Float = 1.0;

    // Nome da animação atual, compartilhado entre Sparrow e FlxAnimate.
    public var currentAnimName:String = "";

    public var cameraPosition:FlxPoint;
    public var characterOffset:FlxPoint;

    public var config:CharacterConfig;

    #if flxanimate
    public var atlas:PsychFlxAnimate;
    public var isAnimateAtlas:Bool = false;
    #end

    public function new(
        x:Float,
        y:Float,
        character:String = "bf",
        isPlayer:Bool = false
    )
    {
        super(x, y);

        this.curCharacter = character;
        this.isPlayer = isPlayer;

        cameraPosition = FlxPoint.get();
        characterOffset = FlxPoint.get();

        loadCharacter(character);
    }

    public function loadCharacter(character:String):Void
    {
        curCharacter = character;
        singDuration = 1.0;
        currentAnimName = "";

        var basePath = "assets/data/characters/" + character + "/";
        var jsonPath = basePath + "character.json";

        if (!ModPaths.exists(jsonPath))
        {
            trace("Saxe Character: Configuration not found: " + jsonPath);
            return;
        }

        try
        {
            config = cast Json.parse(ModPaths.getText(jsonPath));

            if (config == null || config.image == null)
                throw "Invalid character configuration.";

            singDuration = config.singDuration != null && config.singDuration > 0
                ? config.singDuration
                : 1.0;

            #if flxanimate
            var animationPath = basePath + "Animation.json";
            isAnimateAtlas = ModPaths.exists(animationPath);
            #end

            var imagePath = basePath + config.image + ".png";
            var xmlPath = basePath + config.image + ".xml";

            #if flxanimate
            if (isAnimateAtlas)
            {
                var animationPath = basePath + "Animation.json";
                var spriteJsonPath = basePath + "spritemap0.json";
                var spriteImagePath = basePath + "spritemap0.png";

                if (!ModPaths.exists(animationPath)
                    || !ModPaths.exists(spriteJsonPath)
                    || !ModPaths.exists(spriteImagePath))
                    throw "FlxAnimate atlas files are missing.";

                var resolvedImage = ModPaths.resolve(spriteImagePath);

                #if sys
                var bitmap = BitmapData.fromFile(resolvedImage);
                #else
                var bitmap = Assets.getBitmapData(spriteImagePath);
                #end

                if (bitmap == null)
                    throw "Could not load FlxAnimate bitmap.";

                atlas = new PsychFlxAnimate();
                atlas.showPivot = false;

                atlas.loadAtlasEx(
                    bitmap,
                    ModPaths.getText(spriteJsonPath),
                    ModPaths.getText(animationPath)
                );

                if (atlas.frames == null)
                    throw "Failed to load FlxAnimate frames.";
            }
            else
            #end
            {
                if (!ModPaths.exists(imagePath) || !ModPaths.exists(xmlPath))
                    throw "Spritesheet or XML not found: " + imagePath;

                var resolvedImage = ModPaths.resolve(imagePath);
                var resolvedXML = ModPaths.resolve(xmlPath);

                #if sys
                if (resolvedImage != imagePath && FileSystem.exists(resolvedImage))
                {
                    var bitmap = BitmapData.fromFile(resolvedImage);
                    var xml = ModPaths.getText(xmlPath);

                    if (bitmap == null)
                        throw "Could not load external character bitmap.";

                    frames = FlxAtlasFrames.fromSparrow(bitmap, xml);
                }
                else
                #end
                {
                    frames = FlxAtlasFrames.fromSparrow(imagePath, xmlPath);
                }
            }

            if (config.scale != null && config.scale > 0)
                scale.set(config.scale, config.scale);

            if (config.flipX != null)
                flipX = config.flipX;

            antialiasing = config.antialiasing == null
                ? true
                : config.antialiasing;

            if (config.position != null && config.position.length >= 2)
            {
                characterOffset.set(
                    config.position[0],
                    config.position[1]
                );

                x += characterOffset.x;
                y += characterOffset.y;
            }

            if (config.cameraPosition != null && config.cameraPosition.length >= 2)
            {
                cameraPosition.set(
                    config.cameraPosition[0],
                    config.cameraPosition[1]
                );
            }

            if (config.animations != null)
            {
                for (anim in config.animations)
                {
                    if (anim == null || anim.name == null || anim.prefix == null)
                        continue;

                    var fps = anim.fps == null || anim.fps <= 0 ? 24 : anim.fps;
                    var loop = anim.loop == null ? false : anim.loop;

                    #if flxanimate
if (isAnimateAtlas)
{
    if (anim.indices != null && anim.indices.length > 0)
    {
        atlas.anim.addBySymbolIndices(
            anim.name,
            anim.prefix,
            anim.indices,
            fps,
            loop
        );
    }
    else
    {
        atlas.anim.addBySymbol(
            anim.name,
            anim.prefix,
            fps,
            loop
        );
    }
}
else
                    #end
                    {
                        if (anim.indices != null && anim.indices.length > 0)
                        {
                            animation.addByIndices(
                                anim.name,
                                anim.prefix,
                                anim.indices,
                                "",
                                fps,
                                loop
                            );
                        }
                        else
                        {
                            animation.addByPrefix(
                                anim.name,
                                anim.prefix,
                                fps,
                                loop
                            );
                        }
                    }
                }
            }

            updateHitbox();
            dance();

            trace("Saxe Character: Successfully loaded: " + character);
        }
        catch (e:Dynamic)
        {
            trace("Saxe Character Error: " + e);
        }
    }

    public function playAnim(
        animName:String,
        force:Bool = false,
        reversed:Bool = false,
        frame:Int = 0
    ):Void
    {
        if (animName == null)
            return;

        #if flxanimate
        if (isAnimateAtlas)
        {
            if (atlas == null)
                return;

            atlas.anim.play(animName, force, reversed, frame);
            atlas.update(0);
        }
        else
        #end
        {
            if (animation.getByName(animName) == null)
                return;

            animation.play(animName, force, reversed, frame);
        }

        currentAnimName = animName;

        if (config != null && config.animations != null)
        {
            for (anim in config.animations)
            {
                if (anim.name == animName)
                {
                    offset.set(
                        anim.offsetX == null ? 0 : anim.offsetX,
                        anim.offsetY == null ? 0 : anim.offsetY
                    );

                    break;
                }
            }
        }

        if (StringTools.startsWith(animName, "sing"))
            holdTimer = 0;
    }

    public function dance():Void
    {
        #if flxanimate
        if (isAnimateAtlas)
        {
            if (atlas == null)
                return;

            if (hasAnimation("danceLeft") && hasAnimation("danceRight"))
            {
                danced = !danced;
                playAnim(danced ? "danceRight" : "danceLeft");
                return;
            }

            if (hasAnimation("idle"))
                playAnim("idle");

            return;
        }
        #end

        if (animation.getByName("danceLeft") != null
            && animation.getByName("danceRight") != null)
        {
            danced = !danced;
            playAnim(danced ? "danceRight" : "danceLeft");
            return;
        }

        if (animation.getByName("idle") != null)
            playAnim("idle");
    }

    public function hasAnimation(name:String):Bool
    {
        if (name == null)
            return false;

        #if flxanimate
        if (isAnimateAtlas)
        {
            if (atlas == null)
                return false;

            return atlas.anim.getByName(name) != null;
        }
        #end

        return animation.getByName(name) != null;
    }

    override public function update(elapsed:Float):Void
    {
        #if flxanimate
        if (isAnimateAtlas && atlas != null)
            atlas.update(elapsed);
        #end

        super.update(elapsed);

        #if flxanimate
        if (isAnimateAtlas)
        {
            if (atlas == null || atlas.anim.curInstance == null
                || atlas.anim.curSymbol == null)
                return;
        }
        else
        #end
        {
            if (animation.curAnim == null)
                return;
        }

        var currentAnim:String = "";

        #if flxanimate
        if (isAnimateAtlas)
        {
            currentAnim = currentAnimName;
        }
        else
        #end
        {
            if (animation.curAnim != null)
                currentAnim = animation.curAnim.name;
        }

        if (!StringTools.startsWith(currentAnim, "sing"))
            return;

        if (holdTimer < singDuration)
            holdTimer += elapsed;

        if (holdTimer >= singDuration && !isPlayer)
        {
            holdTimer = 0;
            dance();
        }
    }

    #if flxanimate
    override public function draw():Void
    {
        if (isAnimateAtlas)
        {
            if (atlas == null || atlas.anim.curInstance == null)
                return;

            atlas.cameras = cameras;
            atlas.scrollFactor = scrollFactor;
            atlas.scale = scale;
            atlas.offset = offset;
            atlas.origin = origin;
            atlas.x = x;
            atlas.y = y;
            atlas.angle = angle;
            atlas.alpha = alpha;
            atlas.visible = visible;
            atlas.flipX = flipX;
            atlas.flipY = flipY;
            atlas.shader = shader;
            atlas.antialiasing = antialiasing;
            atlas.color = color;

            atlas.draw();
            return;
        }

        super.draw();
    }
    #end

    override public function destroy():Void
    {
        #if flxanimate
        if (atlas != null)
        {
            atlas.destroy();
            atlas = null;
        }
        #end

        if (cameraPosition != null)
        {
            cameraPosition.put();
            cameraPosition = null;
        }

        if (characterOffset != null)
        {
            characterOffset.put();
            characterOffset = null;
        }

        config = null;
        currentAnimName = "";

        super.destroy();
    }
}
