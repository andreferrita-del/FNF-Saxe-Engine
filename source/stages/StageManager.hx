
package stages;

import flixel.FlxState;
import flixel.FlxSprite;
import flixel.FlxG;
import flixel.util.FlxColor;
import haxe.Json;
import openfl.utils.Assets;

typedef StageObjectData =
{
    var name:String;
    var image:String;
    var x:Float;
    var y:Float;
    var scrollX:Float;
    var scrollY:Float;
    var scale:Float;
}

typedef StageCharacterData =
{
    var x:Float;
    var y:Float;
}

typedef StageConfig =
{
    var name:String;
    var cameraZoom:Float;
    var background:String;
    var objects:Array<StageObjectData>;
    var boyfriend:StageCharacterData;
    var opponent:StageCharacterData;
    var girlfriend:StageCharacterData;
}

class StageManager
{
    public var state:FlxState;

    public var stageName:String = "stage";
    public var cameraZoom:Float = 0.9;

    public var boyfriendPosition:StagePosition;
    public var opponentPosition:StagePosition;
    public var girlfriendPosition:StagePosition;

    public var sprites:Array<FlxSprite> = [];

    public var config:StageConfig;

    public function new(state:FlxState)
    {
        this.state = state;

        boyfriendPosition = new StagePosition(770, 100);
        opponentPosition = new StagePosition(100, 100);
        girlfriendPosition = new StagePosition(400, 130);
    }

    public function loadStage(name:String):Void
    {
        clearStage();

        if (name == null || name.length == 0)
            name = "stage";

        stageName = name;

        var path = "assets/stages/" + name + "/stage.json";

        if (!Assets.exists(path))
        {
            trace("Saxe Stage: configuration not found: " + path);
            loadDefaultStage();
            return;
        }

        try
        {
            var json = Assets.getText(path);
            config = Json.parse(json);

            if (config == null)
            {
                loadDefaultStage();
                return;
            }

            cameraZoom = config.cameraZoom;

            if (config.boyfriend != null)
            {
                boyfriendPosition = new StagePosition(
                    config.boyfriend.x,
                    config.boyfriend.y
                );
            }

            if (config.opponent != null)
            {
                opponentPosition = new StagePosition(
                    config.opponent.x,
                    config.opponent.y
                );
            }

            if (config.girlfriend != null)
            {
                girlfriendPosition = new StagePosition(
                    config.girlfriend.x,
                    config.girlfriend.y
                );
            }

            if (config.objects != null)
            {
                for (object in config.objects)
                    addStageObject(object);
            }

            FlxG.camera.zoom = cameraZoom;

            trace("Saxe Loaded Stage: " + stageName);
        }
        catch (e:Dynamic)
        {
            trace("Saxe Stage error: " + e);
            loadDefaultStage();
        }
    }

    function addStageObject(data:StageObjectData):Void
    {
        if (data == null || data.image == null)
            return;

        var sprite = new FlxSprite(data.x, data.y);

        var imagePath = "assets/stages/" +
            stageName + "/" + data.image + ".png";

        if (!Assets.exists(imagePath))
        {
            trace("Saxe stage image not found: " + imagePath);
            return;
        }

        sprite.loadGraphic(imagePath);

        sprite.scrollFactor.set(
            data.scrollX,
            data.scrollY
        );

        sprite.scale.set(
            data.scale,
            data.scale
        );

        sprite.updateHitbox();

        state.add(sprite);
        sprites.push(sprite);
    }

    function loadDefaultStage():Void
    {
        stageName = "stage";
        cameraZoom = 0.9;

        boyfriendPosition = new StagePosition(770, 100);
        opponentPosition = new StagePosition(100, 100);
        girlfriendPosition = new StagePosition(400, 130);

        FlxG.camera.zoom = cameraZoom;

        trace("Saxe Stage: using the standard position.");
    }

    public function clearStage():Void
    {
        for (sprite in sprites)
        {
            if (sprite != null)
            {
                state.remove(sprite, true);
                sprite.destroy();
            }
        }

        sprites = [];
    }

    public function destroy():Void
    {
        clearStage();
        config = null;
    }
}
