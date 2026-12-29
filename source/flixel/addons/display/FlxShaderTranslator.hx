
package flixel.addons.display;

import flixel.FlxCamera;
import flixel.FlxSprite;
import flixel.system.FlxAssets.FlxShader;
import openfl.display.ShaderFilter;
import openfl.display.ShaderInput;
import openfl.display.ShaderParameter;

#if sys
import sys.FileSystem;
import sys.io.File;
#end

class FlxShaderTranslator
{
    static var appliedSprites:Array<FlxSprite> = [];
    static var appliedCameras:Array<FlxCamera> = [];

    static var previousShaders:Map<FlxSprite, Dynamic> = new Map();
    static var previousFilters:Map<FlxCamera, Array<Dynamic>> = new Map();

    public static function fromSource(source:String):FlxShader
    {
        if (source == null || source.length == 0)
            throw "Shader source is empty";

        var shader = new FlxShader();
        shader.glFragmentSource = source;

        return shader;
    }

    public static function fromFile(path:String):FlxShader
    {
        #if sys
        if (!FileSystem.exists(path))
            throw "Shader file not found: " + path;

        return fromSource(File.getContent(path));
        #else
        throw "File loading is not supported on this platform";
        #end
    }

    public static function loadShader(path:String):FlxShader
    {
        return fromFile(path);
    }

    public static function apply(target:Dynamic, shader:FlxShader):Bool
    {
        if (target == null)
            throw "Shader target is null";

        if (shader == null)
            throw "Shader is null";

        if (Std.isOfType(target, FlxSprite))
        {
            var sprite:FlxSprite = cast target;

            remove(sprite);

            previousShaders.set(sprite, sprite.shader);
            sprite.shader = shader;

            appliedSprites.push(sprite);

            return true;
        }

        if (Std.isOfType(target, FlxCamera))
        {
            var camera:FlxCamera = cast target;

            remove(camera);

            var oldFilters:Array<Dynamic> = [];

            if (camera.filters != null)
                oldFilters = cast camera.filters.copy();

            previousFilters.set(camera, oldFilters);

            var filters = oldFilters.copy();
            filters.push(new ShaderFilter(shader));

            camera.filters = filters;

            appliedCameras.push(camera);

            return true;
        }

        throw "Unsupported shader target";
    }

    public static function remove(target:Dynamic):Void
    {
        if (target == null)
            return;

        if (Std.isOfType(target, FlxSprite))
        {
            var sprite:FlxSprite = cast target;

            if (previousShaders.exists(sprite))
            {
                sprite.shader = cast previousShaders.get(sprite);
                previousShaders.remove(sprite);
            }

            appliedSprites.remove(sprite);
            return;
        }

        if (Std.isOfType(target, FlxCamera))
        {
            var camera:FlxCamera = cast target;

            if (previousFilters.exists(camera))
            {
                camera.filters = previousFilters.get(camera);
                previousFilters.remove(camera);
            }

            appliedCameras.remove(camera);
        }
    }

    public static function removeAll():Void
    {
        while (appliedSprites.length > 0)
            remove(appliedSprites[0]);

        while (appliedCameras.length > 0)
            remove(appliedCameras[0]);
    }

    public static function setFloat(shader:FlxShader, name:String, value:Float):Void
    {
        validate(shader, name);
        Reflect.setField(Reflect.field(shader.data, name), "value", [value]);
    }

    public static function setInt(shader:FlxShader, name:String, value:Int):Void
    {
        validate(shader, name);
        Reflect.setField(Reflect.field(shader.data, name), "value", [value]);
    }

    public static function setBool(shader:FlxShader, name:String, value:Bool):Void
    {
        validate(shader, name);
        Reflect.setField(Reflect.field(shader.data, name), "value", [value]);
    }

    public static function setFloatArray(shader:FlxShader, name:String, values:Array<Float>):Void
    {
        validate(shader, name);
        Reflect.setField(Reflect.field(shader.data, name), "value", values);
    }

    public static function setIntArray(shader:FlxShader, name:String, values:Array<Int>):Void
    {
        validate(shader, name);
        Reflect.setField(Reflect.field(shader.data, name), "value", values);
    }

    public static function setSampler2D(shader:FlxShader, name:String, bitmap:Dynamic):Void
    {
        validate(shader, name);

        var input:Dynamic = Reflect.field(shader.data, name);

        if (input == null)
            throw "Sampler not found: " + name;

        Reflect.setField(input, "input", bitmap);
    }

    static function validate(shader:FlxShader, name:String):Void
    {
        if (shader == null)
            throw "Shader is null";

        if (shader.data == null)
            throw "Shader data is null";

        if (!Reflect.hasField(shader.data, name))
            throw "Uniform not found: " + name;
    }
}
