
package states;

import flixel.FlxG;
import flixel.FlxCamera;
import flixel.FlxState;
import flixel.FlxSprite;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import flixel.tweens.FlxTween;
import flixel.tweens.FlxEase;

import openfl.Lib;
import openfl.net.URLRequest;
import openfl.net.URLLoader;
import openfl.net.URLRequestMethod;
import openfl.net.URLRequestHeader;
import openfl.events.Event;
import openfl.events.IOErrorEvent;
import openfl.events.SecurityErrorEvent;
import openfl.display.BitmapData;
import openfl.geom.Rectangle;

import haxe.Json;
import haxe.ds.StringMap;

#if mobile
import ui.FlxVirtualPad;
import ui.FlxVirtualPad.FlxDPadMode;
import ui.FlxVirtualPad.FlxActionMode;
#end

typedef LanguageData =
{
    var name:String;
    var code:String;
    var updatePrompt:String;
    var installed:String;
    var latest:String;
    var changelog:String;
    var language:String;
    var languageHint:String;
    var accept:String;
    var decline:String;
}

class UpdatePromptState extends FlxState
{
    var latestVersion:String;
    var installedVersion:String;
    var releaseURL:String;
    var changelog:String;

    #if mobile
    var virtualPad:FlxVirtualPad;
    #end

    var changelogText:FlxText;
    var changelogCamera:FlxCamera;

    var checker:FlxSprite;
    var checkerTween:FlxTween;

    var messageText:FlxText;
    var versionText:FlxText;
    var changelogTitle:FlxText;
    var languageText:FlxText;
    var languageHintText:FlxText;
    var statusText:FlxText;

    var answered:Bool = false;
    var maxScroll:Float = 0;

    var languageIndex:Int = 0;

    var originalChangelog:String = "";

    var translationCache:StringMap<String> = new StringMap<String>();

    var translationLoader:URLLoader;

    var translationChunks:Array<String> = [];
    var translatedChunks:Array<String> = [];

    var translationIndex:Int = 0;
    var translationLanguage:String = "";

    var translationRequestId:Int = 0;
    var isTranslating:Bool = false;

    // LibreTranslate server.
    // You can replace this URL with your own LibreTranslate instance.
    var translationServer:String = "https://libretranslate.com/translate";

    // Optional API key for servers that require one.
    var translationApiKey:String = "";

    var languages:Array<LanguageData> = [
        {
            name: "English",
            code: "en",
            updatePrompt: "Update detected, do you want to update?",
            installed: "Installed",
            latest: "Latest",
            changelog: "CHANGELOG",
            language: "Language",
            languageHint: "Use LEFT / RIGHT to change language",
            accept: "Press ENTER to update",
            decline: "Press ESC to skip"
        },
        {
            name: "Português (Brasil)",
            code: "pt",
            updatePrompt: "Atualização disponível. Deseja atualizar?",
            installed: "Instalada",
            latest: "Mais recente",
            changelog: "ALTERAÇÕES",
            language: "Idioma",
            languageHint: "Use ESQUERDA / DIREITA para mudar o idioma",
            accept: "Pressione ENTER para atualizar",
            decline: "Pressione ESC para ignorar"
        },
        {
            name: "Español",
            code: "es",
            updatePrompt: "Actualización disponible. ¿Deseas actualizar?",
            installed: "Instalada",
            latest: "Última",
            changelog: "CAMBIOS",
            language: "Idioma",
            languageHint: "Usa IZQUIERDA / DERECHA para cambiar el idioma",
            accept: "Pulsa ENTER para actualizar",
            decline: "Pulsa ESC para omitir"
        },
        {
            name: "Français",
            code: "fr",
            updatePrompt: "Mise à jour disponible. Voulez-vous continuer ?",
            installed: "Installée",
            latest: "Dernière",
            changelog: "MODIFICATIONS",
            language: "Langue",
            languageHint: "Utilisez GAUCHE / DROITE pour changer de langue",
            accept: "Appuyez sur ENTRÉE pour mettre à jour",
            decline: "Appuyez sur ÉCHAP pour ignorer"
        },
        {
            name: "Deutsch",
            code: "de",
            updatePrompt: "Update verfügbar. Möchtest du aktualisieren?",
            installed: "Installiert",
            latest: "Neueste",
            changelog: "ÄNDERUNGEN",
            language: "Sprache",
            languageHint: "Mit LINKS / RECHTS die Sprache ändern",
            accept: "ENTER zum Aktualisieren drücken",
            decline: "ESC zum Überspringen drücken"
        }
    ];

    public function new(
        latest:String,
        installed:String,
        url:String,
        fullChangelog:String
    )
    {
        super();

        latestVersion = latest;
        installedVersion = installed;
        releaseURL = url;
        changelog = fullChangelog;
        originalChangelog = fullChangelog;
    }

    override public function create():Void
    {
        super.create();

        FlxG.mouse.visible = true;

        createChecker();

        messageText = new FlxText(
            0,
            12,
            FlxG.width,
            ""
        );

        messageText.setFormat(null, 20, FlxColor.WHITE, CENTER);
        add(messageText);

        versionText = new FlxText(
            0,
            48,
            FlxG.width,
            ""
        );

        versionText.setFormat(null, 14, FlxColor.GRAY, CENTER);
        add(versionText);

        languageText = new FlxText(
            0,
            72,
            FlxG.width,
            ""
        );

        languageText.setFormat(null, 15, FlxColor.CYAN, CENTER);
        add(languageText);

        languageHintText = new FlxText(
            0,
            94,
            FlxG.width,
            ""
        );

        languageHintText.setFormat(null, 11, FlxColor.GRAY, CENTER);
        add(languageHintText);

        changelogTitle = new FlxText(
            20,
            120,
            FlxG.width - 40,
            ""
        );

        changelogTitle.setFormat(null, 18, FlxColor.YELLOW, CENTER);
        add(changelogTitle);

        statusText = new FlxText(
            20,
            140,
            FlxG.width - 40,
            ""
        );

        statusText.setFormat(null, 11, FlxColor.GRAY, CENTER);
        add(statusText);

        changelogCamera = new FlxCamera(
            0,
            160,
            FlxG.width,
            Std.int(FlxG.height - 270)
        );

        changelogCamera.bgColor = FlxColor.TRANSPARENT;
        FlxG.cameras.add(changelogCamera, false);

        changelogText = new FlxText(
            20,
            0,
            FlxG.width - 40,
            originalChangelog
        );

        changelogText.setFormat(null, 16, FlxColor.WHITE, LEFT);
        changelogText.cameras = [changelogCamera];

        add(changelogText);

        updateScrollLimit();

        updateLanguage();
        translateChangelog();

        #if mobile

        virtualPad = new FlxVirtualPad(
            FlxDPadMode.NONE,
            FlxActionMode.A_B
        );

        if (virtualPad.buttonA != null)
            virtualPad.buttonA.onDown.callback = acceptUpdate;

        if (virtualPad.buttonB != null)
            virtualPad.buttonB.onDown.callback = declineUpdate;

        add(virtualPad);

        #end
    }

    function updateLanguage():Void
    {
        var lang = languages[languageIndex];

        messageText.text = lang.updatePrompt;

        versionText.text =
            lang.installed + ": " + installedVersion
            + "    "
            + lang.latest + ": " + latestVersion;

        languageText.text =
            "< " + lang.language + ": " + lang.name + " >";

        languageHintText.text = lang.languageHint;

        changelogTitle.text = lang.changelog;
    }

    function changeLanguage(direction:Int):Void
    {
        languageIndex += direction;

        if (languageIndex < 0)
            languageIndex = languages.length - 1;

        if (languageIndex >= languages.length)
            languageIndex = 0;

        updateLanguage();
        translateChangelog();
    }

    // --------------------------------------------------
    // TRANSLATION SYSTEM
    // --------------------------------------------------

    function translateChangelog():Void
    {
        if (changelogText == null)
            return;

        var lang = languages[languageIndex].code;

        if (lang == "en")
        {
            translationRequestId++;
            isTranslating = false;

            if (translationLoader != null)
            {
                translationLoader.close();
                translationLoader = null;
            }

            changelogText.text = originalChangelog;
            statusText.text = "";

            updateScrollLimit();
            return;
        }

        var cacheKey = lang + ":" + originalChangelog;

        if (translationCache.exists(cacheKey))
        {
            translationRequestId++;
            isTranslating = false;

            if (translationLoader != null)
            {
                translationLoader.close();
                translationLoader = null;
            }

            changelogText.text = translationCache.get(cacheKey);
            statusText.text = "Translation completed";

            updateScrollLimit();
            return;
        }

        translationRequestId++;

        var requestId = translationRequestId;

        translationLanguage = lang;
        isTranslating = true;

        changelogText.text = originalChangelog;
        statusText.text = "Translating changelog...";

        translationChunks = [];
        translatedChunks = [];

        translationIndex = 0;

        // Split text into smaller pieces.
        var remaining = originalChangelog;

        while (remaining.length > 0)
        {
            var length = Std.int(Math.min(1800, remaining.length));

            if (length < remaining.length)
            {
                var split = remaining.lastIndexOf("\n", length);

                if (split > 0)
                    length = split + 1;
            }

            translationChunks.push(
                remaining.substr(0, length)
            );

            remaining = remaining.substr(length);
        }

        if (translationChunks.length == 0)
        {
            isTranslating = false;
            changelogText.text = "";
            statusText.text = "";
            updateScrollLimit();
            return;
        }

        translateNextChunk(requestId);
    }

    function translateNextChunk(requestId:Int):Void
    {
        if (requestId != translationRequestId)
            return;

        if (translationIndex >= translationChunks.length)
        {
            finishTranslation(requestId);
            return;
        }

        var chunk = translationChunks[translationIndex];

        var payload:Dynamic = {
            q: chunk,
            source: "auto",
            target: translationLanguage,
            format: "text"
        };

        if (translationApiKey != "")
            payload.api_key = translationApiKey;

        var request = new URLRequest(translationServer);

        request.method = URLRequestMethod.POST;

        request.contentType = "application/json";

        request.data = Json.stringify(payload);

        var loader = new URLLoader();

        translationLoader = loader;

        loader.addEventListener(Event.COMPLETE, function(event:Event)
        {
            if (requestId != translationRequestId)
                return;

            try
            {
                var response:Dynamic = Json.parse(
                    Std.string(loader.data)
                );

                if (response == null || response.translatedText == null)
                    throw "Invalid translation response.";

                translatedChunks.push(
                    Std.string(response.translatedText)
                );

                translationIndex++;

                translationLoader = null;

                translateNextChunk(requestId);
            }
            catch (e:Dynamic)
            {
                translationFailed(requestId);
            }
        });

        loader.addEventListener(IOErrorEvent.IO_ERROR, function(event:IOErrorEvent)
        {
            translationFailed(requestId);
        });

        loader.addEventListener(SecurityErrorEvent.SECURITY_ERROR, function(event:SecurityErrorEvent)
        {
            translationFailed(requestId);
        });

        try
        {
            loader.load(request);
        }
        catch (e:Dynamic)
        {
            translationFailed(requestId);
        }
    }

    function finishTranslation(requestId:Int):Void
    {
        if (requestId != translationRequestId)
            return;

        var result = translatedChunks.join("");

        translationCache.set(
            translationLanguage + ":" + originalChangelog,
            result
        );

        isTranslating = false;
        translationLoader = null;

        changelogText.text = result;
        statusText.text = "Translation completed";

        updateScrollLimit();
    }

    function translationFailed(requestId:Int):Void
    {
        if (requestId != translationRequestId)
            return;

        isTranslating = false;
        translationLoader = null;

        trace("Saxe Translator: Translation failed.");

        changelogText.text = originalChangelog;

        statusText.text =
            "Translation unavailable. Showing original text.";

        updateScrollLimit();
    }

    // --------------------------------------------------
    // SCROLL
    // --------------------------------------------------

    function updateScrollLimit():Void
    {
        if (changelogText == null || changelogCamera == null)
            return;

        changelogText.updateHitbox();

        maxScroll = Math.max(
            0,
            changelogText.height - changelogCamera.height
        );

        changelogCamera.scroll.y = 0;
    }

    function scrollChangelog(amount:Float):Void
    {
        if (changelogCamera == null)
            return;

        changelogCamera.scroll.y = Math.max(
            0,
            Math.min(
                maxScroll,
                changelogCamera.scroll.y + amount
            )
        );
    }

    // --------------------------------------------------
    // BACKGROUND
    // --------------------------------------------------

    function createChecker():Void
    {
        var tileSize:Int = 32;

        var bitmap = new BitmapData(
            tileSize * 2,
            tileSize * 2,
            true,
            0x00000000
        );

        bitmap.fillRect(
            new Rectangle(0, 0, tileSize, tileSize),
            0x665A8DFF
        );

        bitmap.fillRect(
            new Rectangle(tileSize, tileSize, tileSize, tileSize),
            0x665A8DFF
        );

        checker = new FlxSprite();

        checker.loadGraphic(bitmap);

        checker.setGraphicSize(
            FlxG.width + 128,
            FlxG.height + 128
        );

        checker.updateHitbox();
        checker.alpha = 0.35;
        checker.scrollFactor.set(0, 0);

        add(checker);

        moveChecker();
    }

    function moveChecker():Void
    {
        if (checker == null || answered)
            return;

        var targetX = FlxG.random.float(-64, 64);
        var targetY = FlxG.random.float(-64, 64);

        checkerTween = FlxTween.tween(
            checker,
            {
                x: targetX,
                y: targetY
            },
            FlxG.random.float(5, 9),
            {
                ease: FlxEase.sineInOut,
                onComplete: function(tween:FlxTween)
                {
                    moveChecker();
                }
            }
        );
    }

    // --------------------------------------------------
    // UPDATE ACTIONS
    // --------------------------------------------------

    function acceptUpdate():Void
    {
        if (answered)
            return;

        answered = true;

        Lib.getURL(new URLRequest(releaseURL));

        returnToMenu();
    }

    function declineUpdate():Void
    {
        if (answered)
            return;

        answered = true;

        returnToMenu();
    }

    function returnToMenu():Void
    {
        translationRequestId++;

        if (translationLoader != null)
        {
            translationLoader.close();
            translationLoader = null;
        }

        if (checkerTween != null)
        {
            checkerTween.cancel();
            checkerTween = null;
        }

        FlxG.switchState(() -> new MainMenuState());
    }

    // --------------------------------------------------
    // UPDATE
    // --------------------------------------------------

    override public function update(elapsed:Float):Void
    {
        super.update(elapsed);

        if (answered)
            return;

        if (FlxG.keys.justPressed.LEFT)
            changeLanguage(-1);

        if (FlxG.keys.justPressed.RIGHT)
            changeLanguage(1);

        if (FlxG.mouse.justPressed
            && FlxG.mouse.overlaps(languageText))
        {
            changeLanguage(1);
        }

        var scrollSpeed = 350 * elapsed;

        if (FlxG.keys.pressed.UP)
            scrollChangelog(-scrollSpeed);

        if (FlxG.keys.pressed.DOWN)
            scrollChangelog(scrollSpeed);

        if (FlxG.mouse.wheel != 0)
            scrollChangelog(-FlxG.mouse.wheel * 45);

        if (FlxG.keys.justPressed.ENTER)
        {
            acceptUpdate();
            return;
        }

        if (
            FlxG.keys.justPressed.ESCAPE
            || FlxG.keys.justPressed.BACKSPACE
        )
        {
            declineUpdate();
            return;
        }

        /*
        #if android
        if (FlxG.android.justPressed.BACK)
        {
            declineUpdate();
            return;
        }
        #end
        */
    }

    // --------------------------------------------------
    // DESTROY
    // --------------------------------------------------

    override public function destroy():Void
    {
        translationRequestId++;

        if (translationLoader != null)
        {
            translationLoader.close();
            translationLoader = null;
        }

        if (checkerTween != null)
        {
            checkerTween.cancel();
            checkerTween = null;
        }

        if (changelogCamera != null)
        {
            FlxG.cameras.remove(changelogCamera, true);
            changelogCamera = null;
        }

        checker = null;

        #if mobile
        virtualPad = null;
        #end

        changelogText = null;
        messageText = null;
        versionText = null;
        changelogTitle = null;
        languageText = null;
        languageHintText = null;
        statusText = null;

        translationChunks = [];
        translatedChunks = [];

        translationCache = null;
        originalChangelog = "";

        languages = null;

        super.destroy();
    }
}
