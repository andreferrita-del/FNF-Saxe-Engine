
package;

import haxe.Json;
import Song.SwagSong;
import Song.SaxeNote;
import Song.SaxeBPMChange;

class ChartParser
{
    static function getString(data:Dynamic, field:String, fallback:String):String
    {
        var value = Reflect.field(data, field);
        return value == null ? fallback : Std.string(value);
    }

    static function getFloat(data:Dynamic, field:String, fallback:Float):Float
    {
        var value = Reflect.field(data, field);
        if (value == null) return fallback;

        var result = Std.parseFloat(Std.string(value));
        return Math.isNaN(result) ? fallback : result;
    }

    static function getInt(data:Dynamic, field:String, fallback:Int):Int
    {
        var value = Reflect.field(data, field);
        if (value == null) return fallback;

        var result = Std.parseInt(Std.string(value));
        return result == null ? fallback : result;
    }

    static function getBool(data:Dynamic, key:String, defaultValue:Bool):Bool
   {
    if (data == null)
        return defaultValue;

    var value:Dynamic = Reflect.field(data, key);

    if (value == null)
        return defaultValue;

    return value == true;
   }

    public static function parse(rawJson:String):SwagSong
    {
        var data:Dynamic;

        try
        {
            data = Json.parse(rawJson);
        }
        catch (e:Dynamic)
        {
            throw "Saxe Chart: invalid json: " + Std.string(e);
        }

        var bpm = getFloat(data, "bpm", 100);

        if (bpm <= 0)
            throw "Saxe Chart: BPM needs to be greater than zero.";

        var notes:Array<SaxeNote> = [];
        var rawNotes:Array<Dynamic> = Reflect.field(data, "notes");

        if (rawNotes == null)
            rawNotes = [];

        for (rawNote in rawNotes)
        {
            var lane = getInt(rawNote, "lane", 0);
            var time = getFloat(rawNote, "time", 0);
            var sustain = getFloat(rawNote, "sustain", 0);

            if (lane < 0 || lane > 3)
                throw "Saxe Chart: invalid lane: " + lane;

            if (time < 0 || sustain < 0)
                throw "Saxe Chart: invalid time or duration.";

            var note:SaxeNote =
            {
                time: time,
                lane: lane,
                mustPress: getBool(rawNote, "mustPress", true),
                sustain: sustain,
                type: getString(rawNote, "type", "normal")
            };

            notes.push(note);
        }

        notes.sort(function(a, b)
        {
            if (a.time < b.time) return -1;
            if (a.time > b.time) return 1;
            return 0;
        });

        var bpmChanges:Array<SaxeBPMChange> = [];
        var rawChanges:Array<Dynamic> = Reflect.field(data, "bpmChanges");

        if (rawChanges != null)
        {
            for (change in rawChanges)
            {
                var changeBpm = getFloat(change, "bpm", bpm);
                var changeTime = getFloat(change, "time", 0);

                if (changeBpm <= 0 || changeTime < 0)
                    throw "Saxe Chart: Invalid BPM change.";

                bpmChanges.push({
                    time: changeTime,
                    bpm: changeBpm
                });
            }
        }

        bpmChanges.sort(function(a, b)
        {
            if (a.time < b.time) return -1;
            if (a.time > b.time) return 1;
            return 0;
        });

        var events:Array<Dynamic> = Reflect.field(data, "events");

        if (events == null)
            events = [];

        return {
            version: getInt(data, "version", 1),
            song: getString(data, "song", "Unknown"),
            bpm: bpm,
            speed: getFloat(data, "speed", 1),
            needsVoices: getBool(data, "needsVoices", true),
            player1: getString(data, "player1", "bf"),
            player2: getString(data, "player2", "dad"),
            gfVersion: getString(data, "gfVersion", "gf"),
            stage: getString(data, "stage", "stage"),
            notes: notes,
            bpmChanges: bpmChanges,
            events: events
        };
    }
}
