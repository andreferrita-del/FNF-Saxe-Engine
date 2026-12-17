
package backend;

import openfl.utils.Assets;

class SaxeWeek
{
    public var fileName:String;
    public var weekName:String;
    public var storyName:String;
    public var weekBackground:String;
    public var weekCharacters:Array<String>;
    public var difficulties:Array<String>;
    public var songs:Array<SaxeWeekSong>;
    public var startUnlocked:Bool;

    public function new()
    {
        fileName = "";
        weekName = "";
        storyName = "";
        weekBackground = "";

        weekCharacters = ["bf", "dad", "gf"];
        difficulties = ["Easy", "Normal", "Hard"];

        songs = [];
        startUnlocked = true;
    }

    public static function loadAll():Array<SaxeWeek>
    {
        var result:Array<SaxeWeek> = [];

        var assets:Array<String> = Assets.list();

        for (asset in assets)
        {
            var normalized:String = asset.replace("\\", "/");

            if (
                normalized.startsWith("assets/data/weeks/") &&
                normalized.toLowerCase().endsWith(".json")
            )
            {
                try
                {
                    var content:String = Assets.getText(asset);

                    if (content == null)
                        continue;

                    var json:Dynamic = haxe.Json.parse(content);

                    var week:SaxeWeek = fromJson(json);

                    week.fileName = normalized
                        .substring(
                            "assets/data/weeks/".length,
                            normalized.length - 5
                        );

                    if (week.weekName == "")
                        week.weekName = week.fileName;

                    if (week.storyName == "")
                        week.storyName = week.weekName;

                    result.push(week);
                }
                catch (e:Dynamic)
                {
                    trace(
                        "Saxe: erro carregando semana " +
                        asset + ": " + e
                    );
                }
            }
        }

        result.sort(function(a:SaxeWeek, b:SaxeWeek):Int
        {
            return Reflect.compare(a.fileName, b.fileName);
        });

        trace("Saxe: " + result.length + " weeks carregadas.");

        return result;
    }

    public static function fromJson(data:Dynamic):SaxeWeek
    {
        var week:SaxeWeek = new SaxeWeek();

        if (Reflect.hasField(data, "weekName"))
            week.weekName = Std.string(data.weekName);

        if (Reflect.hasField(data, "storyName"))
            week.storyName = Std.string(data.storyName);

        if (Reflect.hasField(data, "weekBackground"))
            week.weekBackground = Std.string(data.weekBackground);

        if (Reflect.hasField(data, "startUnlocked"))
            week.startUnlocked = data.startUnlocked == true;

        if (
            Reflect.hasField(data, "weekCharacters") &&
            Std.isOfType(data.weekCharacters, Array)
        )
        {
            week.weekCharacters = [];

            for (character in (cast data.weekCharacters:Array<Dynamic>))
                week.weekCharacters.push(Std.string(character));
        }

        if (
            Reflect.hasField(data, "difficulties") &&
            data.difficulties != null
        )
        {
            var diffString:String = Std.string(data.difficulties);

            week.difficulties = [];

            for (difficulty in diffString.split(","))
            {
                var value:String = StringTools.trim(difficulty);

                if (value != "")
                    week.difficulties.push(value);
            }
        }

        if (
            Reflect.hasField(data, "songs") &&
            Std.isOfType(data.songs, Array)
        )
        {
            for (songData in (cast data.songs:Array<Dynamic>))
            {
                var song:SaxeWeekSong = new SaxeWeekSong();

                if (Std.isOfType(songData, Array))
                {
                    var values:Array<Dynamic> = cast songData;

                    if (values.length > 0)
                        song.name = Std.string(values[0]);

                    if (values.length > 1)
                        song.character = Std.string(values[1]);
                }
                else
                {
                    if (Reflect.hasField(songData, "name"))
                        song.name = Std.string(songData.name);

                    if (Reflect.hasField(songData, "character"))
                        song.character = Std.string(songData.character);
                }

                if (song.name != "")
                    week.songs.push(song);
            }
        }

        return week;
    }
}

class SaxeWeekSong
{
    public var name:String = "";
    public var character:String = "";

    public function new()
    {
    }
}
