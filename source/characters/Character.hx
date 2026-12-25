
package characters;

import flixel.FlxSprite;
import flixel.graphics.frames.FlxAtlasFrames;
import flixel.math.FlxPoint;
import openfl.utils.Assets;
import openfl.display.BitmapData;
import haxe.Json;
import backend.ModPaths;

#if sys
import sys.FileSystem;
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

    public var cameraPosition:FlxPoint;
    public var characterOffset:FlxPoint;

    public var config:CharacterConfig;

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

            var imagePath = basePath + config.image + ".png";
            var xmlPath = basePath + config.image + ".xml";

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

            if (frames == null)
                throw "Failed to load character atlas.";

            if (config.scale != null && config.scale > 0)
                scale.set(config.scale, config.scale);

            if (config.flipX != null)
                flipX = config.flipX;

            antialiasing = config.antialiasing == null
                ? true
                : config.antialiasing;

            if (config.position != null && config.position.length >= 2)
            {
                characterOffset.set(config.position[0], config.position[1]);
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
                        animation.addByPrefix(anim.name, anim.prefix, fps, loop);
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
        if (animName == null || animation.getByName(animName) == null)
            return;

        animation.play(animName, force, reversed, frame);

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

    override public function update(elapsed:Float):Void
    {
        super.update(elapsed);

        if (animation.curAnim == null)
            return;

        if (!StringTools.startsWith(animation.curAnim.name, "sing"))
            return;

        if (holdTimer < singDuration)
            holdTimer += elapsed;

        if (holdTimer >= singDuration && !isPlayer)
        {
            holdTimer = 0;
            dance();
        }
    }

    override public function destroy():Void
    {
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

        super.destroy();
    }
}
