
package shaders;

import shaders.ErrorHandledShader.IErrorHandler;
import shaders.ErrorHandledRuntimeShader;

class ShaderErrorHandler
{
	public static var enabled:Bool = true;
	public static var showAlerts:Bool = true;
	public static var saveLogs:Bool = true;

	public static var onAnyError:Dynamic->Void = null;

	public static function init():Void
	{
		// Initialize centralized shader error handling.
	}

	public static function attach(shader:IErrorHandler):Void
	{
		if (shader == null)
			return;

		shader.onError = function(error:Dynamic):Void
		{
			if (!enabled)
				return;

			trace('[Shader "' + shader.shaderName + '"] → ' + error);

			if (onAnyError != null)
				onAnyError(error);
		};
	}

	public static function createRuntime(
		shaderName:String,
		fragmentSource:String,
		?vertexSource:String
	):ErrorHandledRuntimeShader
	{
		var shader = new ErrorHandledRuntimeShader(
			shaderName,
			fragmentSource,
			vertexSource
		);

		attach(shader);

		return shader;
	}
}
