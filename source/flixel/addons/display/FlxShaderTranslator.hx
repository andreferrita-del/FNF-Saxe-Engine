package flixel.addons.display;

import flixel.FlxCamera;
import flixel.FlxSprite;
import flixel.system.FlxAssets.FlxShader;
import openfl.filters.ShaderFilter;
import openfl.filters.BitmapFilter;

import shaders.ErrorHandledShader;
import shaders.ErrorHandledRuntimeShader;
import shaders.ShaderErrorHandler;

#if sys
import sys.FileSystem;
import sys.io.File;
#end

class FlxShaderTranslator
{
	// ============================================================
	// INTERNAL STATE
	// ============================================================

	static var appliedSprites:Array<FlxSprite> = [];
	static var appliedCameras:Array<FlxCamera> = [];

	static var previousShaders:Map<FlxSprite, Dynamic> = new Map();
	static var previousFilters:Map<FlxCamera, Array<BitmapFilter>> = new Map();

	// ============================================================
	// SOURCE LOADING
	// ============================================================

	/**
	 * Creates a shader from source code (crash-protected)
	 */
	public static function fromSource(fragmentSource:String, ?vertexSource:String, ?shaderName:String = "unnamed"):FlxShader
	{
		if (fragmentSource == null || fragmentSource.length == 0)
			throw "Fragment shader source is empty";

		if (vertexSource != null && vertexSource.length == 0)
			vertexSource = null;

		var shader = new ErrorHandledRuntimeShader(shaderName, fragmentSource, vertexSource);
		ShaderErrorHandler.attach(shader);
		return shader;
	}

	/**
	 * Loads a shader from a .frag / .glsl file
	 */
	public static function fromFile(path:String, ?shaderName:String = null):FlxShader
	{
		#if sys
		if (path == null || path == "")
			throw "Shader path is empty";

		if (!FileSystem.exists(path))
			throw "Shader file not found: " + path;

		if (FileSystem.isDirectory(path))
			throw "Shader path is a directory: " + path;

		var source = File.getContent(path);

		if (source == null || source.length == 0)
			throw "Shader file is empty: " + path;

		// Automatic name based on the file
		if (shaderName == null)
		{
			var parts = path.replace("\\", "/").split("/");
			var fileName = parts[parts.length - 1];
			shaderName = fileName.indexOf(".") != -1 
				? fileName.substr(0, fileName.lastIndexOf(".")) 
				: fileName;
		}

		return fromSource(source, null, shaderName);
		#else
		throw "File loading is not supported on this platform";
		#end
	}

	public static function loadShader(path:String, ?shaderName:String = null):FlxShader
	{
		return fromFile(path, shaderName);
	}

	// ============================================================
	// SHADER APPLICATION
	// ============================================================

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

			if (!appliedSprites.contains(sprite))
				appliedSprites.push(sprite);

			return true;
		}

		if (Std.isOfType(target, FlxCamera))
		{
			var camera:FlxCamera = cast target;

			remove(camera);

			var oldFilters:Array<BitmapFilter> = [];
			if (camera.filters != null)
				oldFilters = camera.filters.copy();

			previousFilters.set(camera, oldFilters);

			var filters:Array<BitmapFilter> = oldFilters.copy();
			filters.push(new ShaderFilter(shader));
			camera.filters = filters;

			if (!appliedCameras.contains(camera))
				appliedCameras.push(camera);

			return true;
		}

		throw "Unsupported shader target";
	}

	// ============================================================
	// SHADER REMOVAL
	// ============================================================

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
		{
			var sprite = appliedSprites[0];
			if (sprite == null)
			{
				appliedSprites.shift();
				continue;
			}
			remove(sprite);
		}

		while (appliedCameras.length > 0)
		{
			var camera = appliedCameras[0];
			if (camera == null)
			{
				appliedCameras.shift();
				continue;
			}
			remove(camera);
		}

		previousShaders.clear();
		previousFilters.clear();
	}

	// ============================================================
	// UNIFORM HELPERS
	// ============================================================

	static function validate(shader:FlxShader, name:String):Void
	{
		if (shader == null)
			throw "Shader is null";

		if (name == null || name == "")
			throw "Uniform name is empty";

		if (shader.data == null)
			throw "Shader data is null (shader probably failed to compile)";

		if (!Reflect.hasField(shader.data, name))
			throw "Uniform not found: " + name;
	}

	static function getUniform(shader:FlxShader, name:String):Dynamic
	{
		validate(shader, name);

		var uniform = Reflect.field(shader.data, name);
		if (uniform == null)
			throw "Uniform is null: " + name;

		return uniform;
	}

	static function setUniformValue(shader:FlxShader, name:String, value:Dynamic):Void
	{
		Reflect.setField(getUniform(shader, name), "value", value);
	}

	static function getUniformValue(shader:FlxShader, name:String):Dynamic
	{
		return Reflect.field(getUniform(shader, name), "value");
	}

	// ============================================================
	// FLOAT
	// ============================================================

	public static function setFloat(shader:FlxShader, name:String, value:Float):Void
	{
		setUniformValue(shader, name, [value]);
	}

	public static function getFloat(shader:FlxShader, name:String):Null<Float>
	{
		var value:Dynamic = getUniformValue(shader, name);
		if (value == null || value.length == 0)
			return null;
		return cast value[0];
	}

	public static function setFloatArray(shader:FlxShader, name:String, values:Array<Float>):Void
	{
		if (values == null)
			throw "Float array cannot be null";
		setUniformValue(shader, name, values);
	}

	public static function getFloatArray(shader:FlxShader, name:String):Array<Float>
	{
		return cast getUniformValue(shader, name);
	}

	// ============================================================
	// INT
	// ============================================================

	public static function setInt(shader:FlxShader, name:String, value:Int):Void
	{
		setUniformValue(shader, name, [value]);
	}

	public static function getInt(shader:FlxShader, name:String):Null<Int>
	{
		var value:Dynamic = getUniformValue(shader, name);
		if (value == null || value.length == 0)
			return null;
		return cast value[0];
	}

	public static function setIntArray(shader:FlxShader, name:String, values:Array<Int>):Void
	{
		if (values == null)
			throw "Integer array cannot be null";
		setUniformValue(shader, name, values);
	}

	public static function getIntArray(shader:FlxShader, name:String):Array<Int>
	{
		return cast getUniformValue(shader, name);
	}

	// ============================================================
	// BOOL
	// ============================================================

	public static function setBool(shader:FlxShader, name:String, value:Bool):Void
	{
		setUniformValue(shader, name, [value]);
	}

	public static function getBool(shader:FlxShader, name:String):Null<Bool>
	{
		var value:Dynamic = getUniformValue(shader, name);
		if (value == null || value.length == 0)
			return null;
		return cast value[0];
	}

	public static function setBoolArray(shader:FlxShader, name:String, values:Array<Bool>):Void
	{
		if (values == null)
			throw "Boolean array cannot be null";
		setUniformValue(shader, name, values);
	}

	public static function getBoolArray(shader:FlxShader, name:String):Array<Bool>
	{
		return cast getUniformValue(shader, name);
	}

	// ============================================================
	// SAMPLER 2D
	// ============================================================

	public static function setSampler2D(shader:FlxShader, name:String, bitmap:Dynamic):Void
	{
		Reflect.setField(getUniform(shader, name), "input", bitmap);
	}

	public static function getSampler2D(shader:FlxShader, name:String):Dynamic
	{
		return Reflect.field(getUniform(shader, name), "input");
	}

	// ============================================================
	// UNIFORM ACCESS
	// ============================================================

	public static function hasUniform(shader:FlxShader, name:String):Bool
	{
		if (shader == null || shader.data == null)
			return false;
		return Reflect.hasField(shader.data, name);
	}

	public static function getUniformNames(shader:FlxShader):Array<String>
	{
		if (shader == null || shader.data == null)
			return [];
		return Reflect.fields(shader.data);
	}
}
