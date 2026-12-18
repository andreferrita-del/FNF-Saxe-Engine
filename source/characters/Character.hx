
package characters;

import flixel.FlxSprite;
import flixel.graphics.frames.FlxAtlasFrames;
import flixel.util.FlxPoint;
import openfl.utils.Assets;
import haxe.Json;

typedef CharacterAnimation =
{
    var name:String;
    var prefix:String;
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
    @:optional var animations:Array<CharacterAnimation>;
}

class Character extends FlxSprite
{
    public var curCharacter:String;
    public var isPlayer:Bool = false;

    public var danced:Bool = false;
    public var holdTimer:Float = 0;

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

        curCharacter = character;
        this.isPlayer = isPlayer;

        cameraPosition = FlxPoint.get();
        characterOffset = FlxPoint.get();

        loadCharacter(character);
    }

    public function loadCharacter(character:String):Void
    {
        curCharacter = character;

        var basePath = "assets/data/characters/" + character + "/";
        var jsonPath = basePath + "character.json";

        if (!Assets.exists(jsonPath))
        {
            trace("Saxe Character: Configuration not found: " + jsonPath);
            return;
        }

        try
        {
            config = cast Json.parse(Assets.getText(jsonPath));

            var imagePath = basePath + config.image + ".png";
            var xmlPath = basePath + config.image + ".xml";

            if (!Assets.exists(imagePath) || !Assets.exists(xmlPath))
            {
                trace("Saxe Character: Spritesheet not found: " + imagePath);
                return;
            }

            frames = FlxAtlasFrames.fromSparrow(
                imagePath,
                xmlPath
            );

            if (config.scale != null)
                scale.set(config.scale, config.scale);

            if (config.flipX != null)
                flipX = config.flipX;

            antialiasing = config.antialiasing == null
                ? true
                : config.antialiasing;

            if (config.position != null && config.position.length >= 2)
            {
                x += config.position[0];
                y += config.position[1];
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
                    var fps = anim.fps == null ? 24 : anim.fps;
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
                        animation.addByPrefix(
                            anim.name,
                            anim.prefix,
                            fps,
                            loop
                        );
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
        if (animation.getByName(animName) == null)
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

        if (animName.startsWith("sing"))
            holdTimer = 0;
    }

    public function dance():Void
    {
        if (animation.getByName("idle") != null)
        {
            playAnim("idle");
            return;
        }

        if (animation.getByName("danceLeft") != null &&
            animation.getByName("danceRight") != null)
        {
            danced = !danced;
            playAnim(danced ? "danceRight" : "danceLeft");
        }
    }

    override public function update(elapsed:Float):Void
    {
        super.update(elapsed);

        if (!isPlayer && animation.curAnim != null)
        {
            if (animation.curAnim.name.startsWith("sing"))
            {
                holdTimer += elapsed;

                var singDuration = 0.15;

                if (holdTimer >= singDuration)
                    dance();
            }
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

        super.destroy();
    }
}
