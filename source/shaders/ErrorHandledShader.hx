package shaders;

import flixel.system.FlxAssets.FlxShader;
import flixel.addons.display.FlxRuntimeShader;
import lime.graphics.opengl.GLProgram;
import lime.app.Application;

#if sys
import sys.FileSystem;
import sys.io.File;
#end

class ErrorHandledShader extends FlxShader implements IErrorHandler
{
	public var shaderName:String = '';

	public dynamic function onError(error:Dynamic):Void {}

	public function new(?shaderName:String)
	{
		this.shaderName = shaderName != null ? shaderName : "unnamed";
		super();
	}

	override function __createGLProgram(vertexSource:String, fragmentSource:String):GLProgram
	{
		try
		{
			return super.__createGLProgram(vertexSource, fragmentSource);
		}
		catch (error:Dynamic)
		{
			ErrorHandledShader.crashSave(this.shaderName, error, onError);
			return null;
		}
	}

	public static function crashSave(shaderName:String, error:Dynamic, onError:Dynamic):Void
	{
		if (shaderName == null || shaderName.length == 0)
			shaderName = "unnamed";

		var alertTitle:String = 'Error on Shader: "' + shaderName + '"';

		trace("[Shader Error] " + shaderName + " → " + error);

		#if !debug
		try
		{
			var dateNow:String = Date.now().toString().replace(" ", "_").replace(":", "'");

			if (!FileSystem.exists("./logs/"))
				FileSystem.createDirectory("./logs/");

			var crashLogPath:String = "./logs/shader_" + shaderName + "_" + dateNow + ".txt";
			File.saveContent(crashLogPath, Std.string(error));

			Application.current.window.alert("Error log saved at:\n" + crashLogPath, alertTitle);
		}
		catch (e:Dynamic)
		{
			trace("Failed to save shader crash log: " + e);
			Application.current.window.alert(Std.string(error), alertTitle);
		}
		#else
		Application.current.window.alert("Error logs aren't created on debug builds.\nCheck the trace log instead.", alertTitle);
		#end

		if (onError != null)
			onError(error);
	}
}

class ErrorHandledRuntimeShader extends FlxRuntimeShader implements IErrorHandler
{
	public var shaderName:String = '';

	public dynamic function onError(error:Dynamic):Void {}

	public function new(?shaderName:String, ?fragmentSource:String, ?vertexSource:String)
	{
		this.shaderName = shaderName != null ? shaderName : "unnamed";
		super(fragmentSource, vertexSource);
	}

	override function __createGLProgram(vertexSource:String, fragmentSource:String):GLProgram
	{
		try
		{
			return super.__createGLProgram(vertexSource, fragmentSource);
		}
		catch (error:Dynamic)
		{
			ErrorHandledShader.crashSave(this.shaderName, error, onError);
			return null;
		}
	}
}

interface IErrorHandler
{
	public var shaderName:String;
	public dynamic function onError(error:Dynamic):Void;
}
