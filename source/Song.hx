package;

import backend.ModPaths;

using StringTools;

typedef SaxeNote =
{
    var time:Float;
    var lane:Int;
    var mustPress:Bool;
    var sustain:Float;
    var type:String;
}

typedef SaxeBPMChange =
{
    var time:Float;
    var bpm:Float;
}

typedef SwagSong =
{
    var version:Int;
    var song:String;
    var bpm:Float;
    var speed:Float;
    var needsVoices:Bool;
    var player1:String;
    var player2:String;
    var gfVersion:String;
    var stage:String;
    var notes:Array<SaxeNote>;
    var bpmChanges:Array<SaxeBPMChange>;
    var events:Array<Dynamic>;
}

class Song
{
    public static function loadFromJson(songName:String):SwagSong
    {
        var path:String = "assets/data/charts/"
            + formatToSongPath(songName)
            + ".json";

        var rawJson:String = ModPaths.getText(path);

        if (rawJson == null || rawJson.trim() == "")
            throw 'Chart not found or empty: $path';

        return ChartParser.parse(rawJson);
    }

    public static function parseJSON(rawJson:String):SwagSong
    {
        if (rawJson == null || rawJson.trim() == "")
            throw "Cannot parse an empty chart.";

        return ChartParser.parse(rawJson);
    }

    public static function formatToSongPath(value:String):String
    {
        if (value == null)
            return "";

        return value.toLowerCase().trim().replace(" ", "-");
    }
}
