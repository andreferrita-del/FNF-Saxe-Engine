
package;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.text.FlxText;
import PlayState;
import EventParser.SaxeEvent;
import flixel.util.FlxColor;
import flixel.util.FlxTimer;
import flixel.tweens.FlxTween;
import flixel.tweens.FlxEase;
import flixel.graphics.frames.FlxAtlasFrames;
import openfl.display.BlendMode;
import characters.Character;
import backend.ModScriptManager;

class EventLoader
{
    public var events:Array<SaxeEvent> = [];
    public var eventIndex:Int = 0;
    public var active:Bool = false;

    public var playState:PlayState;

    private var cinematicUpper:FlxSprite;
    private var cinematicLower:FlxSprite;
    private var fadeScreen:FlxSprite;

    private var cinematicCreated:Bool = false;

    private var originalReceptorY:Array<Float> = [];

    private var trailDadEnabled:Bool = false;
    private var trailBfEnabled:Bool = false;

    private var trailTimerDad:Float = 0;
    private var trailTimerBf:Float = 0;

    private var dadTrails:Array<FlxSprite> = [];
    private var bfTrails:Array<FlxSprite> = [];

    private var trailDelay:Float = 0.05;
    private var trailLength:Int = 5;

    private var fadeTexts:Array<FlxText> = [];

    // RAINBOW EYESORES
    public var flashingLights:Bool = true;
    private var rainbowCore:FlxSprite;
    private var rainbowTimer:FlxTimer;
    private var rainbowFadeTimer:FlxTimer;
    private var rainbowFadeSteps:Int = 0;

    public function new(state:PlayState)
    {
        this.playState = state;
        saveReceptorPositions();
    }

    // --------------------------------------------------
    // LOAD EVENTS
    // --------------------------------------------------

    public function load(songName:String):Void
    {
        events = EventParser.load(songName);

        if (events == null)
            events = [];

        eventIndex = 0;
        active = true;

        saveReceptorPositions();

        trace("EventLoader: " + events.length + " events loaded.");
    }

    // --------------------------------------------------
    // UPDATE
    // --------------------------------------------------

    public function update(songPosition:Float):Void
    {
        if (!active || playState == null)
            return;

        while (eventIndex < events.length)
        {
            var event = events[eventIndex];

            if (songPosition < event.time)
                break;

            for (subEvent in event.events)
{
    // Notify external mod scripts.
    ModScriptManager.event(
        subEvent.name,
        subEvent.value1,
        subEvent.value2,
        event.time
    );

    // Execute the engine's native event.
    executeEvent(
        subEvent.name,
        subEvent.value1,
        subEvent.value2
    );
}

            eventIndex++;
        }

        updateTrails(FlxG.elapsed);
    }

    // --------------------------------------------------
    // EVENT DISPATCHER
    // --------------------------------------------------

    private function executeEvent(
        name:String,
        value1:String,
        value2:String
    ):Void
    {
        switch (name)
        {
            case "Set Cam Zoom":
                setCamZoom(value1, value2);

            case "Change Character":
                changeCharacter(value1, value2);

            case "Flash Camera":
                flashCamera(value1);

            case "Toggle Trail":
                toggleTrail(value1, value2);

            case "Cinematics":
                cinematics(value1, value2);

            case "Cinematics2":
                cinematics2(value1, value2);

            case "Goodbye Hud":
                goodbyeHud(value1, value2);

            case "FadeScreen":
                fadeScreenEvent(value1, value2);

            case "FadeText":
                fadeText(value1, value2);

            case "Play Animation":
                playAnimation(value1, value2);

            case "Opponent Fade":
                fadeCharacter(playState.dad, value1, value2);

            case "bf fade":
                fadeCharacter(playState.boyfriend, value1, value2);

            case "Rainbow Eyesore":
                rainbowEyesores(value1, value2);

            default:
                if (!ModScriptManager.hasCustomEvent(name))
                    trace("EventLoader: Unknown event: " + name);
        }
    }

    // --------------------------------------------------
    // PLAY ANIMATION
    // --------------------------------------------------

    private function playAnimation(
        animationName:String,
        characterName:String
    ):Void
    {
        if (animationName == null || animationName.length == 0)
            return;

        var character:Character = null;

        switch (characterName.toLowerCase())
        {
            case "dad", "opponent":
                character = playState.dad;

            case "bf", "boyfriend", "player":
                character = playState.boyfriend;

            case "gf", "girlfriend":
                character = playState.gf;

            default:
                trace("EventLoader: Unknown animation character: " + characterName);
                return;
        }

        if (character == null)
            return;

        character.playAnim(animationName, true);
    }

    // --------------------------------------------------
    // CHARACTER FADE
    // --------------------------------------------------

    private function fadeCharacter(
        character:Character,
        value1:String,
        value2:String
    ):Void
    {
        if (character == null)
            return;

        var duration:Float = parseFloat(value1, 0);
        var targetAlpha:Float = parseFloat(value2, 1);

        if (duration < 0)
            duration = 0;

        targetAlpha = Math.max(0, Math.min(1, targetAlpha));

        cancelTween(character);

        if (duration == 0)
        {
            character.alpha = targetAlpha;
            return;
        }

        FlxTween.tween(
            character,
            {alpha: targetAlpha},
            duration,
            {
                ease: FlxEase.linear
            }
        );
    }

    // --------------------------------------------------
    // RAINBOW EYESORES
    // --------------------------------------------------

    private function rainbowEyesores(
        value1:String,
        value2:String
    ):Void
    {
        if (!flashingLights)
        {
            trace("Rainbow Eyesores disabled to prevent health issues!");
            return;
        }

        if (playState == null)
            return;

        // Event values
        var moment:Float = parseFloat(value1, 1);
        var speed:Float = parseFloat(value2, 1);

        if (moment < 0)
            moment = 0;

        if (speed <= 0)
            speed = 1;

        // Clean previous timers
        if (rainbowTimer != null)
        {
            rainbowTimer.cancel();
            rainbowTimer = null;
        }

        if (rainbowFadeTimer != null)
        {
            rainbowFadeTimer.cancel();
            rainbowFadeTimer = null;
        }

        // Clean previous sprite
        if (rainbowCore != null)
        {
            playState.remove(rainbowCore, true);
            rainbowCore.destroy();
            rainbowCore = null;
        }

        rainbowFadeSteps = 0;

        // Create animated sprite
        rainbowCore = new FlxSprite();

        rainbowCore.frames = FlxAtlasFrames.fromSparrow(
            "assets/images/rainbowEyesoresRes/raw/assets.png",
            "assets/images/rainbowEyesoresRes/raw/assets.xml"
        );

        // Animation
        rainbowCore.animation.addByPrefix(
            "loop",
            "idle",
            Std.int(speed * 60),
            true
        );

        rainbowCore.animation.play("loop");

        // Scale
        rainbowCore.scale.set(18, 18);
        rainbowCore.updateHitbox();

        // Screen center
        rainbowCore.screenCenter();

        // Camera
        rainbowCore.scrollFactor.set(0, 0);
        rainbowCore.cameras = [playState.camGame];

        // Blend mode
        rainbowCore.blend = BlendMode.MULTIPLY;

        // Visible
        rainbowCore.alpha = 1;

        playState.add(rainbowCore);

        // Wait before fading
        rainbowTimer = new FlxTimer();

        rainbowTimer.start(moment, function(timer:FlxTimer)
        {
            if (rainbowCore == null || playState == null)
                return;

            // Gradual fade using FlxTimer
            rainbowFadeSteps = 0;

            rainbowFadeTimer = new FlxTimer();

            rainbowFadeTimer.start(0.02, function(fadeTimer:FlxTimer)
            {
                if (rainbowCore == null || playState == null)
                    return;

                rainbowFadeSteps++;

                rainbowCore.alpha = Math.max(
                    0,
                    1 - (rainbowFadeSteps / 25)
                );

                if (rainbowFadeSteps >= 25)
                {
                    playState.remove(rainbowCore, true);
                    rainbowCore.destroy();
                    rainbowCore = null;

                    rainbowFadeTimer = null;
                    rainbowTimer = null;
                }
            }, 25);
        });
    }

    // --------------------------------------------------
    // HELPERS
    // --------------------------------------------------

    private function parseFloat(
        value:String,
        fallback:Float = 0
    ):Float
    {
        if (value == null || value.length == 0)
            return fallback;

        var result = Std.parseFloat(value);

        return Math.isNaN(result) ? fallback : result;
    }

    private function parseInt(
        value:String,
        fallback:Int = 0
    ):Int
    {
        if (value == null || value.length == 0)
            return fallback;

        var result = Std.parseInt(value);

        return result == null ? fallback : result;
    }

    private function cancelTween(object:Dynamic):Void
    {
        if (object != null)
            FlxTween.cancelTweensOf(object);
    }

    // --------------------------------------------------
    // SET CAM ZOOM
    // --------------------------------------------------

    private function setCamZoom(
        value1:String,
        value2:String
    ):Void
    {
        var zoom:Float = parseFloat(value1, -1);

        if (zoom <= 0)
            return;

        var duration:Float = parseFloat(value2, 0);

        if (duration <= 0)
        {
            playState.defaultCamZoom = zoom;
            playState.camGame.zoom = zoom;
            return;
        }

        cancelTween(playState.camGame);

        playState.defaultCamZoom = zoom;

        FlxTween.tween(
            playState.camGame,
            {zoom: zoom},
            duration,
            {
                ease: FlxEase.sineInOut
            }
        );
    }

    // --------------------------------------------------
    // CHANGE CHARACTER
    // --------------------------------------------------

    private function changeCharacter(
        value1:String,
        value2:String
    ):Void
    {
        var characterType = parseInt(value1, -1);

        if (value2 == null || value2.length == 0)
            return;

        var oldCharacter:Character = null;

        switch (characterType)
        {
            case 0:
                oldCharacter = playState.boyfriend;

            case 1:
                oldCharacter = playState.dad;

            case 2:
                oldCharacter = playState.gf;

            default:
                trace("EventLoader: Invalid character type: " + value1);
                return;
        }

        if (oldCharacter == null)
            return;

        var oldX = oldCharacter.x;
        var oldY = oldCharacter.y;

        var isPlayer = characterType == 0;

        var newCharacter = new Character(
            oldX,
            oldY,
            value2,
            isPlayer
        );

        newCharacter.cameras = [playState.camGame];

        playState.remove(oldCharacter, true);
        oldCharacter.destroy();

        playState.add(newCharacter);

        switch (characterType)
        {
            case 0:
                playState.boyfriend = newCharacter;

            case 1:
                playState.dad = newCharacter;

            case 2:
                playState.gf = newCharacter;
        }

        trace("EventLoader: Character changed to " + value2);
    }

    // --------------------------------------------------
    // FLASH CAMERA
    // --------------------------------------------------

    private function flashCamera(value1:String):Void
    {
        var duration = parseFloat(value1, 0.5);

        if (duration <= 0)
            duration = 0.5;

        var flash = new FlxSprite(-10, -10);

        flash.makeGraphic(
            FlxG.width + 20,
            FlxG.height + 20,
            FlxColor.WHITE
        );

        flash.scrollFactor.set(0, 0);
        flash.cameras = [playState.camHUD];
        flash.alpha = 1;

        playState.add(flash);

        FlxTween.tween(
            flash,
            {alpha: 0},
            duration,
            {
                ease: FlxEase.linear,
                onComplete: function(_)
                {
                    playState.remove(flash, true);
                    flash.destroy();
                }
            }
        );
    }

    // --------------------------------------------------
    // CINEMATIC BARS
    // --------------------------------------------------

    private function createCinematicBars():Void
    {
        if (cinematicCreated)
            return;

        cinematicUpper = new FlxSprite(0, -120);
        cinematicUpper.makeGraphic(
            FlxG.width,
            120,
            FlxColor.BLACK
        );

        cinematicUpper.scrollFactor.set(0, 0);
        cinematicUpper.cameras = [playState.camHUD];

        cinematicLower = new FlxSprite(0, FlxG.height);
        cinematicLower.makeGraphic(
            FlxG.width,
            120,
            FlxColor.BLACK
        );

        cinematicLower.scrollFactor.set(0, 0);
        cinematicLower.cameras = [playState.camHUD];

        playState.add(cinematicUpper);
        playState.add(cinematicLower);

        cinematicCreated = true;
    }

    // --------------------------------------------------
    // RECEPTOR POSITIONS
    // --------------------------------------------------

    private function saveReceptorPositions():Void
    {
        originalReceptorY = [];

        if (playState == null || playState.strumLineNotes == null)
            return;

        for (receptor in playState.strumLineNotes.members)
        {
            if (receptor == null)
                continue;

            originalReceptorY.push(receptor.y);
        }
    }

    private function moveReceptors(targetY:Float):Void
{
    if (playState.strumLineNotes == null)
        return;

    for (receptor in playState.strumLineNotes.members)
    {
        if (receptor == null)
            continue;

        cancelTween(receptor);

        var destinationY:Float;

        if (playState.downScroll)
        {
            // Move receptors further down in downscroll mode.
            destinationY = receptor.y + 350;
        }
        else
        {
            // Keep the original upscroll behavior.
            destinationY = targetY + 50;
        }

        FlxTween.tween(
            receptor,
            {y: destinationY},
            0.5,
            {
                ease: FlxEase.sineInOut
            }
        );
    }
}

    private function restoreReceptors():Void
    {
        if (playState.strumLineNotes == null)
            return;

        var index = 0;

        for (receptor in playState.strumLineNotes.members)
        {
            if (receptor == null)
                continue;

            if (index >= originalReceptorY.length)
                break;

            cancelTween(receptor);

            FlxTween.tween(
                receptor,
                {y: originalReceptorY[index]},
                0.5,
                {
                    ease: FlxEase.sineInOut
                }
            );

            index++;
        }
    }

    // --------------------------------------------------
    // HUD
    // --------------------------------------------------

    private function cinematicHud(alpha:Float):Void
    {
        var objects:Array<Dynamic> = [
            playState.healthBar,
            playState.scoreTxt,
            playState.healthTxt,
            playState.songTxt
        ];

        for (object in objects)
        {
            if (object == null)
                continue;

            cancelTween(object);

            FlxTween.tween(
                object,
                {alpha: alpha},
                0.5,
                {
                    ease: FlxEase.linear
                }
            );
        }
    }

    // --------------------------------------------------
    // CINEMATICS
    // --------------------------------------------------

    private function cinematics(
        value1:String,
        value2:String
    ):Void
    {
        var start = parseInt(value1, 0);
        var finish = parseInt(value2, 0);

        createCinematicBars();

        if (start == 1)
        {
            var targetY = playState.downScroll ? 530 : 120;

            cancelTween(cinematicUpper);
            cancelTween(cinematicLower);

            FlxTween.tween(
                cinematicUpper,
                {
                    y: playState.downScroll ? -50 : 0
                },
                0.5,
                {
                    ease: FlxEase.sineInOut
                }
            );

            FlxTween.tween(
                cinematicLower,
                {
                    y: playState.downScroll ? 650 : 600
                },
                0.5,
                {
                    ease: FlxEase.sineInOut
                }
            );

            moveReceptors(targetY);
            cinematicHud(0);
        }

        if (finish == 2)
        {
            cancelTween(cinematicUpper);
            cancelTween(cinematicLower);

            FlxTween.tween(
                cinematicUpper,
                {y: -120},
                0.5,
                {
                    ease: FlxEase.sineInOut
                }
            );

            FlxTween.tween(
                cinematicLower,
                {y: FlxG.height},
                0.5,
                {
                    ease: FlxEase.sineInOut
                }
            );

            restoreReceptors();
            cinematicHud(1);
        }
    }

    // --------------------------------------------------
    // CINEMATICS 2
    // --------------------------------------------------

    private function cinematics2(
        value1:String,
        value2:String
    ):Void
    {
        var start = parseInt(value1, 0);
        var finish = parseInt(value2, 0);

        if (start == 1)
            cinematicHud(0);

        if (finish == 2)
            cinematicHud(1);
    }

    // --------------------------------------------------
    // GOODBYE HUD
    // --------------------------------------------------

    private function goodbyeHud(
        value1:String,
        value2:String
    ):Void
    {
        var alpha = parseFloat(value1, 0);
        var duration = parseFloat(value2, 1);

        alpha = Math.max(0, Math.min(1, alpha));

        if (duration < 0)
            duration = 0;

        cancelTween(playState.camHUD);

        FlxTween.tween(
            playState.camHUD,
            {alpha: alpha},
            duration,
            {
                ease: FlxEase.linear
            }
        );
    }

    // --------------------------------------------------
    // FADE SCREEN
    // --------------------------------------------------

    private function createFadeScreen():Void
    {
        if (fadeScreen != null)
            return;

        fadeScreen = new FlxSprite(-10, -10);

        fadeScreen.makeGraphic(
            FlxG.width + 20,
            FlxG.height + 20,
            FlxColor.BLACK
        );

        fadeScreen.scrollFactor.set(0, 0);
        fadeScreen.cameras = [playState.camHUD];
        fadeScreen.alpha = 0;

        playState.add(fadeScreen);
    }

    private function fadeScreenEvent(
        value1:String,
        value2:String
    ):Void
    {
        createFadeScreen();

        var targetAlpha = parseFloat(value1, 0);
        var duration = parseFloat(value2, 1);

        targetAlpha = Math.max(0, Math.min(1, targetAlpha));

        if (duration < 0)
            duration = 0;

        cancelTween(fadeScreen);

        FlxTween.tween(
            fadeScreen,
            {alpha: targetAlpha},
            duration,
            {
                ease: FlxEase.linear
            }
        );
    }

    // --------------------------------------------------
    // FADE TEXT
    // --------------------------------------------------

    private function fadeText(
        value1:String,
        value2:String
    ):Void
    {
        if (value1 == null || value1.length == 0)
            return;

        var duration = parseFloat(value2, 2);

        if (duration < 0)
            duration = 0;

        var text = new FlxText(
            0,
            FlxG.height * 0.5 - 30,
            FlxG.width,
            value1,
            40
        );

        text.setFormat(
            null,
            40,
            FlxColor.fromRGB(174, 174, 174),
            "center"
        );

        text.scrollFactor.set(0, 0);
        text.cameras = [playState.camHUD];
        text.alpha = 0;

        playState.add(text);
        fadeTexts.push(text);

        FlxTween.tween(
            text,
            {alpha: 1},
            0.25,
            {
                ease: FlxEase.linear,
                onComplete: function(_)
                {
                    new FlxTimer().start(duration, function(_)
                    {
                        if (playState == null)
                            return;

                        FlxTween.tween(
                            text,
                            {alpha: 0},
                            0.5,
                            {
                                ease: FlxEase.linear,
                                onComplete: function(_)
                                {
                                    if (playState != null)
                                        playState.remove(text, true);

                                    text.destroy();
                                    fadeTexts.remove(text);
                                }
                            }
                        );
                    });
                }
            }
        );
    }

    // --------------------------------------------------
    // TOGGLE TRAIL
    // --------------------------------------------------

    private function toggleTrail(
        value1:String,
        value2:String
    ):Void
    {
        trailDadEnabled = parseInt(value1, 0) == 1;
        trailBfEnabled = parseInt(value2, 0) == 1;

        if (!trailDadEnabled)
            clearTrails(dadTrails);

        if (!trailBfEnabled)
            clearTrails(bfTrails);

        trailTimerDad = 0;
        trailTimerBf = 0;
    }

    private function updateTrails(elapsed:Float):Void
    {
        if (trailDadEnabled && playState.dad != null)
        {
            trailTimerDad += elapsed;

            if (trailTimerDad >= trailDelay)
            {
                trailTimerDad = 0;

                createTrail(
                    playState.dad,
                    dadTrails,
                    0xFFFF00FF
                );
            }
        }

        if (trailBfEnabled && playState.boyfriend != null)
        {
            trailTimerBf += elapsed;

            if (trailTimerBf >= trailDelay)
            {
                trailTimerBf = 0;

                createTrail(
                    playState.boyfriend,
                    bfTrails,
                    0xFFFF3D6E
                );
            }
        }

        updateTrailAlpha(dadTrails, elapsed);
        updateTrailAlpha(bfTrails, elapsed);
    }

    private function createTrail(
        character:Character,
        trailList:Array<FlxSprite>,
        tint:Int
    ):Void
    {
        if (character == null || character.frame == null)
            return;

        var trail = new FlxSprite(character.x, character.y);

        trail.frames = character.frames;
        trail.frame = character.frame;

        trail.scale.copyFrom(character.scale);
        trail.offset.copyFrom(character.offset);
        trail.origin.copyFrom(character.origin);

        trail.angle = character.angle;
        trail.flipX = character.flipX;
        trail.flipY = character.flipY;

        trail.color = tint;
        trail.alpha = 0.6;

        trail.scrollFactor.copyFrom(character.scrollFactor);
        trail.cameras = [playState.camGame];

        playState.add(trail);

        trailList.push(trail);

        while (trailList.length > trailLength)
        {
            var oldTrail = trailList.shift();

            if (oldTrail != null)
            {
                playState.remove(oldTrail, true);
                oldTrail.destroy();
            }
        }
    }

    private function updateTrailAlpha(
        trailList:Array<FlxSprite>,
        elapsed:Float
    ):Void
    {
        for (trail in trailList)
        {
            if (trail == null)
                continue;

            trail.alpha -= elapsed * 0.8;
        }

        var i = trailList.length - 1;

        while (i >= 0)
        {
            var trail = trailList[i];

            if (trail == null || trail.alpha <= 0)
            {
                if (trail != null)
                {
                    playState.remove(trail, true);
                    trail.destroy();
                }

                trailList.splice(i, 1);
            }

            i--;
        }
    }

    private function clearTrails(trailList:Array<FlxSprite>):Void
    {
        while (trailList.length > 0)
        {
            var trail = trailList.pop();

            if (trail == null)
                continue;

            cancelTween(trail);

            playState.remove(trail, true);
            trail.destroy();
        }
    }

    // --------------------------------------------------
    // DESTROY
    // --------------------------------------------------

    public function destroy():Void
    {
        active = false;

        // Stop Rainbow timers
        if (rainbowTimer != null)
        {
            rainbowTimer.cancel();
            rainbowTimer = null;
        }

        if (rainbowFadeTimer != null)
        {
            rainbowFadeTimer.cancel();
            rainbowFadeTimer = null;
        }

        rainbowFadeSteps = 0;

        if (playState != null)
        {
            // Rainbow cleanup
            if (rainbowCore != null)
            {
                playState.remove(rainbowCore, true);
                rainbowCore.destroy();
                rainbowCore = null;
            }

            if (cinematicUpper != null)
            {
                cancelTween(cinematicUpper);
                playState.remove(cinematicUpper, true);
                cinematicUpper.destroy();
                cinematicUpper = null;
            }

            if (cinematicLower != null)
            {
                cancelTween(cinematicLower);
                playState.remove(cinematicLower, true);
                cinematicLower.destroy();
                cinematicLower = null;
            }

            if (fadeScreen != null)
            {
                cancelTween(fadeScreen);
                playState.remove(fadeScreen, true);
                fadeScreen.destroy();
                fadeScreen = null;
            }

            clearTrails(dadTrails);
            clearTrails(bfTrails);

            for (text in fadeTexts)
            {
                if (text == null)
                    continue;

                cancelTween(text);
                playState.remove(text, true);
                text.destroy();
            }
        }

        fadeTexts = [];
        events = [];
        eventIndex = 0;

        playState = null;
    }
}
