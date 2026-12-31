package flxanimate;

import flixel.util.FlxDestroyUtil;
import flixel.system.FlxAssets.FlxGraphicAsset;

import flxanimate.frames.FlxAnimateFrames;
import flxanimate.data.AnimationData;
import flxanimate.FlxAnimate as OriginalFlxAnimate;

import sys.io.File;
import StringTools;

class PsychFlxAnimate extends OriginalFlxAnimate
{
	public function loadAtlasEx(
		img:FlxGraphicAsset,
		pathOrStr:String = null,
		myJson:Dynamic = null
	)
	{
		var animJson:AnimAtlas = null;

		if (myJson is String)
		{
			var jsonText:String = cast myJson;
			var jsonPath:String = StringTools.trim(
				pathOrStr == null ? "" : pathOrStr
			);

			if (StringTools.endsWith(jsonPath.toLowerCase(), ".json"))
				jsonText = File.getContent(jsonPath);

			animJson = cast haxe.Json.parse(_removeBOM(jsonText));
		}
		else
		{
			animJson = cast myJson;
		}

		var isXml:Null<Bool> = null;
		var myData:Dynamic = pathOrStr;

		var trimmed:String = StringTools.trim(
			pathOrStr == null ? "" : pathOrStr
		);

		var lowerPath:String = trimmed.toLowerCase();

		if (StringTools.endsWith(lowerPath, ".json"))
		{
			myData = File.getContent(trimmed);
			isXml = false;
		}
		else if (StringTools.endsWith(lowerPath, ".xml"))
		{
			myData = File.getContent(trimmed);
			isXml = true;
		}

		myData = _removeBOM(myData);

		switch (isXml)
		{
			case true:
				myData = Xml.parse(myData);

			case false:
				myData = haxe.Json.parse(myData);

			case null:
				try
				{
					myData = haxe.Json.parse(myData);
					isXml = false;
				}
				catch (e:Dynamic)
				{
					myData = Xml.parse(myData);
					isXml = true;
				}
		}

		anim._loadAtlas(animJson);

		if (!isXml)
			frames = FlxAnimateFrames.fromSpriteMap(cast myData, img);
		else
			frames = FlxAnimateFrames.fromSparrow(cast myData, img);

		origin = anim.curInstance.symbol.transformationPoint;
	}

	override function draw()
	{
		if (anim.curInstance == null || anim.curSymbol == null)
			return;

		super.draw();
	}

	override function destroy()
	{
		try
		{
			super.destroy();
		}
		catch (e:Dynamic)
		{
			anim.curInstance = FlxDestroyUtil.destroy(anim.curInstance);
			anim.stageInstance = FlxDestroyUtil.destroy(anim.stageInstance);

			if (anim.metadata != null)
				anim.metadata.destroy();

			anim.symbolDictionary = null;
		}
	}

	function _removeBOM(str:String):String
	{
		if (str == null || str.length == 0)
			return "";

		if (str.charCodeAt(0) == 0xFEFF)
			str = str.substr(1);

		return str;
	}

	public function pauseAnimation()
	{
		if (anim.curInstance == null || anim.curSymbol == null)
			return;

		anim.pause();
	}

	public function resumeAnimation()
	{
		if (anim.curInstance == null || anim.curSymbol == null)
			return;

		anim.play();
	}
}
