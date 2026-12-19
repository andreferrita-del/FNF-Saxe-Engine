
package;

import haxe.Json;
import Song.SwagSong;
import Song.SaxeNote;
import Song.SaxeBPMChange;

class ChartParser
{
    static function getString(
        data:Dynamic,
        field:String,
        fallback:String
    ):String
    {
        if (data == null)
            return fallback;

        var value:Dynamic = Reflect.field(data, field);

        if (value == null)
            return fallback;

        return Std.isOfType(value, String)
            ? cast value
            : Std.string(value);
    }

    static function getFloat(
        data:Dynamic,
        field:String,
        fallback:Float
    ):Float
    {
        if (data == null)
            return fallback;

        var value:Dynamic = Reflect.field(data, field);

        if (value == null)
            return fallback;

        if (Std.isOfType(value, Float) || Std.isOfType(value, Int))
        {
            var number:Float = value;
            return Math.isNaN(number) ? fallback : number;
        }

        if (Std.isOfType(value, String))
        {
            var parsed = Std.parseFloat(cast value);
            return Math.isNaN(parsed) ? fallback : parsed;
        }

        return fallback;
    }

    static function getInt(
        data:Dynamic,
        field:String,
        fallback:Int
    ):Int
    {
        if (data == null)
            return fallback;

        var value:Dynamic = Reflect.field(data, field);

        if (value == null)
            return fallback;

        if (Std.isOfType(value, Int))
            return cast value;

        if (Std.isOfType(value, Float))
        {
            var number:Float = value;

            if (!Math.isNaN(number) && Math.isFinite(number))
                return Std.int(number);

            return fallback;
        }

        if (Std.isOfType(value, String))
        {
            var parsed = Std.parseInt(cast value);
            return parsed == null ? fallback : parsed;
        }

        return fallback;
    }

    static function getBool(
        data:Dynamic,
        key:String,
        defaultValue:Bool
    ):Bool
    {
        if (data == null)
            return defaultValue;

        var value:Dynamic = Reflect.field(data, key);

        if (value == null)
            return defaultValue;

        return value == true;
    }

    static function sortNotesIfNeeded(
        notes:Array<SaxeNote>
    ):Void
    {
        var needsSort = false;

        for (i in 1...notes.length)
        {
            if (notes[i].time < notes[i - 1].time)
            {
                needsSort = true;
                break;
            }
        }

        if (needsSort)
        {
            notes.sort(function(a, b)
            {
                if (a.time < b.time) return -1;
                if (a.time > b.time) return 1;
                return 0;
            });
        }
    }

    static function sortBPMChangesIfNeeded(
        changes:Array<SaxeBPMChange>
    ):Void
    {
        var needsSort = false;

        for (i in 1...changes.length)
        {
            if (changes[i].time < changes[i - 1].time)
            {
                needsSort = true;
                break;
            }
        }

        if (needsSort)
        {
            changes.sort(function(a, b)
            {
                if (a.time < b.time) return -1;
                if (a.time > b.time) return 1;
                return 0;
            });
        }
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

        if (data == null)
            throw "Saxe Chart: empty chart data.";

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

        sortNotesIfNeeded(notes);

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

        sortBPMChangesIfNeeded(bpmChanges);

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
