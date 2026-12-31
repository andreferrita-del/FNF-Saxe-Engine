
package shaders;

import flixel.addons.display.FlxRuntimeShader;
import lime.graphics.opengl.GLProgram;
import shaders.ErrorHandledShader.IErrorHandler;

class ErrorHandledRuntimeShader extends FlxRuntimeShader implements IErrorHandler
{
	public var shaderName:String = "unnamed";

	public dynamic function onError(error:Dynamic):Void {}

	public function new(
		?shaderName:String,
		?fragmentSource:String,
		?vertexSource:String
	)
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
			ErrorHandledShader.crashSave(shaderName, error, onError);
			return null;
		}
	}
}
