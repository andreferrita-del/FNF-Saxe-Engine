
package shaders;

import flixel.system.FlxAssets.FlxShader;
import lime.graphics.opengl.GLProgram;
import lime.app.Application;

#if sys
import sys.FileSystem;
import sys.io.File;
#end

class ErrorHandledShader extends FlxShader implements IErrorHandler
{
	public var shaderName:String = "unnamed";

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
			crashSave(shaderName, error, onError);
			return null;
		}
	}

	public static function crashSave(
		shaderName:String,
		error:Dynamic,
		?onError:Dynamic->Void
	):Void
	{
		if (shaderName == null || shaderName.length == 0)
			shaderName = "unnamed";

		var alertTitle = 'Error on Shader: "' + shaderName + '"';
		var errorText = Std.string(error);

		trace("[Shader Error] " + shaderName + " → " + errorText);

		#if sys
		if (ShaderErrorHandler.saveLogs && !#if debug true #else false #end)
		{
			try
			{
				var dateNow = Date.now().toString();
				dateNow = StringTools.replace(dateNow, " ", "_");
				dateNow = StringTools.replace(dateNow, ":", "-");

				if (!FileSystem.exists("./logs/"))
					FileSystem.createDirectory("./logs/");

				var safeName = StringTools.replace(shaderName, "/", "_");
				safeName = StringTools.replace(safeName, "\\", "_");

				var crashLogPath = "./logs/shader_" + safeName + "_" + dateNow + ".txt";

				File.saveContent(crashLogPath, errorText);

				if (ShaderErrorHandler.showAlerts && Application.current != null
					&& Application.current.window != null)
				{
					Application.current.window.alert(
						"Error log saved at:\n" + crashLogPath,
						alertTitle
					);
				}
			}
			catch (e:Dynamic)
			{
				trace("Failed to save shader crash log: " + e);
			}
		}
		#elseif debug
		trace("Shader error occurred on debug build.");
		#end

		if (onError != null)
			onError(error);
	}
}

interface IErrorHandler
{
	public var shaderName:String;
	public dynamic function onError(error:Dynamic):Void;
}
