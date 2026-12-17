
package mobile.options;

import flixel.FlxG;
import flixel.FlxSprite;
import options.BaseOptionsMenu;
import options.Option;

class MobileOptionsSubState extends BaseOptionsMenu
{
	var bg:FlxSprite;

	#if TOUCH_CONTROLS
	var hitboxTypes:Array<String> = [
		"Classic",
		"New"
	];
	#end

	public function new()
	{
		super();

		title = "Mobile Options";
		rpcTitle = "Mobile Options Menu";

		bg = new FlxSprite(-80, -80);
		bg.loadGraphic("assets/images/menu-ui/menuBG.png");
		bg.setGraphicSize(Std.int(FlxG.width * 1.2));
		bg.updateHitbox();
		bg.screenCenter();
		bg.scrollFactor.set(0, 0);
		bg.antialiasing = true;

		insert(0, bg);

		#if TOUCH_CONTROLS
		var alphaOption:Option = new Option(
			"MobilePad Alpha:",
			"Changes the transparency of the mobile controls.",
			"mobilePadAlpha",
			"percent",
			0.6
		);
		alphaOption.scrollSpeed = 1.6;
		alphaOption.minValue = 0;
		alphaOption.maxValue = 1;
		alphaOption.changeValue = 0.1;
		alphaOption.decimals = 1;
		addOption(alphaOption);

		var extraControls:Option = new Option(
			"Extra Controls",
			"Allows additional mobile controls.",
			"extraKeys",
			"float",
			2
		);
		extraControls.minValue = 0;
		extraControls.maxValue = 4;
		extraControls.changeValue = 1;
		extraControls.decimals = 0;
		addOption(extraControls);

		var hitboxLocation:Option = new Option(
			"Extra Control Location:",
			"Choose the position of the extra controls.",
			"hitboxLocation",
			"string",
			"Bottom",
			["Bottom", "Top", "Middle"]
		);
		addOption(hitboxLocation);

		var hitboxMode:Option = new Option(
			"Hitbox Mode:",
			"Choose your mobile hitbox style.",
			"hitboxmode",
			"string",
			"New",
			hitboxTypes
		);
		addOption(hitboxMode);

		var hitboxDesign:Option = new Option(
			"Hitbox Design:",
			"Choose how your hitboxes should look.",
			"hitboxtype",
			"string",
			"Gradient",
			["Gradient", "No Gradient", "No Gradient (Old)"]
		);
		addOption(hitboxDesign);

		var hitboxHint:Option = new Option(
			"Hitbox Hint",
			"Enable or disable hitbox hints.",
			"hitboxhint",
			"bool",
			false
		);
		addOption(hitboxHint);

		var hitboxAlpha:Option = new Option(
			"Hitbox Opacity:",
			"Changes the opacity of the mobile hitboxes.",
			"hitboxalpha",
			"float",
			0.7
		);
		hitboxAlpha.scrollSpeed = 1.6;
		hitboxAlpha.minValue = 0;
		hitboxAlpha.maxValue = 1;
		hitboxAlpha.changeValue = 0.1;
		hitboxAlpha.decimals = 1;
		addOption(hitboxAlpha);
		#end
	}
}
