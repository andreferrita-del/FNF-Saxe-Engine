package shaders;

import shaders.ErrorHandledShader;
import shaders.ErrorHandledRuntimeShader;
import shaders.ErrorHandledShader.IErrorHandler;

/**
 * Centralized shader error handler.
 * Call ShaderErrorHandler.init() once during engine boot.
 */
class ShaderErrorHandler
{
	public static var enabled:Bool = true;
	public static var showAlerts:Bool = true;
	public static var saveLogs:Bool = true;

	/** Global callback you can override */
	public static var onAnyError:Dynamic->Void = null;

	/**
	 * Call this once at the start of the game (e.g. Main.hx or PlayState.create)
	 */
	public static function init():Void
	{
		// Sets the default behavior for all ErrorHandled* shaders
		var defaultHandler = function(error:Dynamic):Void
		{
			if (!enabled) return;

			trace('[ShaderErrorHandler] ' + error);

			if (onAnyError != null)
				onAnyError(error);
		};

		// You can attach it to specific instances later if needed.
		// For now, crashSave already calls the onError of each shader.
	}

	/**
	 * Attaches the default handler to a specific shader
	 */
	public static function attach(shader:IErrorHandler):Void
	{
		if (shader == null) return;

		shader.onError = function(error:Dynamic)
		{
			trace('[Shader "' + shader.shaderName + '"] → ' + error);

			if (onAnyError != null)
				onAnyError(error);
		};
	}

	/**
	 * Convenient method to create an ErrorHandledRuntimeShader already with the handler attached
	 */
	public static function createRuntime(shaderName:String, fragmentSource:String, ?vertexSource:String):ErrorHandledRuntimeShader
	{
		var shader = new ErrorHandledRuntimeShader(shaderName, fragmentSource, vertexSource);
		attach(shader);
		return shader;
	}
}
