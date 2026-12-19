
package;

import haxe.Json;
import Song.SwagSong;
import Song.SaxeNote;
import Song.SaxeBPMChange;

/**
 * Incremental JSON reader.
 * Reads one JSON value at a time instead of parsing the entire document.
 */
class SaxeJSONReader
{
    public var source:String;
    public var position:Int = 0;
    public var length:Int;

    public function new(source:String)
    {
        this.source = source;
        this.length = source.length;
    }

    public function skipWhitespace():Void
    {
        while (position < length)
        {
            var c = source.charCodeAt(position);

            if (c == 32 || c == 9 || c == 10 || c == 13)
                position++;
            else
                break;
        }
    }

    public function expect(char:String):Void
    {
        skipWhitespace();

        if (position >= length || source.charAt(position) != char)
            throw "Saxe JSON: expected '" + char + "' at position " + position;

        position++;
    }

    public function readString():String
    {
        skipWhitespace();

        if (position >= length || source.charAt(position) != '"')
            throw "Saxe JSON: expected string at position " + position;

        var start = position;
        position++;

        while (position < length)
        {
            var c = source.charCodeAt(position);

            if (c == 92)
            {
                position += 2;
                continue;
            }

            if (c == 34)
            {
                position++;
                var raw = source.substring(start, position);
                return cast Json.parse(raw);
            }

            position++;
        }

        throw "Saxe JSON: unterminated string.";
    }

    /**
     * Extracts one complete JSON value without parsing its contents.
     */
    public function readRawValue():String
    {
        skipWhitespace();

        if (position >= length)
            throw "Saxe JSON: unexpected end of input.";

        var start = position;
        var first = source.charAt(position);

        if (first == '"')
        {
            position++;

            while (position < length)
            {
                var c = source.charCodeAt(position);

                if (c == 92)
                {
                    position += 2;
                    continue;
                }

                if (c == 34)
                {
                    position++;
                    return source.substring(start, position);
                }

                position++;
            }

            throw "Saxe JSON: unterminated string.";
        }

        if (first == '{' || first == '[')
        {
            var depth = 0;
            var inString = false;

            while (position < length)
            {
                var c = source.charCodeAt(position);

                if (inString)
                {
                    if (c == 92)
                    {
                        position += 2;
                        continue;
                    }

                    if (c == 34)
                        inString = false;

                    position++;
                    continue;
                }

                if (c == 34)
                {
                    inString = true;
                    position++;
                    continue;
                }

                if (c == 123 || c == 91)
                    depth++;

                if (c == 125 || c == 93)
                {
                    depth--;

                    if (depth == 0)
                    {
                        position++;
                        return source.substring(start, position);
                    }
                }

                position++;
            }

            throw "Saxe JSON: incomplete object or array.";
        }

        while (position < length)
        {
            var c = source.charCodeAt(position);

            if (c == 32 || c == 9 || c == 10 || c == 13 ||
                c == 44 || c == 125 || c == 93)
                break;

            position++;
        }

        if (position == start)
            throw "Saxe JSON: invalid value at position " + position;

        return source.substring(start, position);
    }

    public function readValue():Dynamic
    {
        return Json.parse(readRawValue());
    }

    public function hasMore():Bool
    {
        skipWhitespace();
        return position < length;
    }
}

class ChartParser
{
    static inline function field(data:Dynamic, key:String):Dynamic
    {
        return data == null ? null : Reflect.field(data, key);
    }

    static inline function getString(
        data:Dynamic,
        key:String,
        fallback:String
    ):String
    {
        var value = field(data, key);

        if (value == null)
            return fallback;

        if (Std.isOfType(value, String))
            return cast value;

        return Std.string(value);
    }

    static inline function getFloat(
        data:Dynamic,
        key:String,
        fallback:Float
    ):Float
    {
        var value = field(data, key);

        if (value == null)
            return fallback;

        var result:Float;

        if (Std.isOfType(value, Int) || Std.isOfType(value, Float))
        {
            result = value;
        }
        else if (Std.isOfType(value, String))
        {
            result = Std.parseFloat(cast value);
        }
        else
        {
            return fallback;
        }

        return Math.isFinite(result) ? result : fallback;
    }

    static inline function getInt(
        data:Dynamic,
        key:String,
        fallback:Int
    ):Int
    {
        var value = field(data, key);

        if (value == null)
            return fallback;

        if (Std.isOfType(value, Int))
            return cast value;

        if (Std.isOfType(value, Float))
        {
            var number:Float = value;

            return Math.isFinite(number)
                ? Std.int(number)
                : fallback;
        }

        if (Std.isOfType(value, String))
        {
            var parsed = Std.parseInt(cast value);
            return parsed == null ? fallback : parsed;
        }

        return fallback;
    }

    static inline function getBool(
        data:Dynamic,
        key:String,
        fallback:Bool
    ):Bool
    {
        var value = field(data, key);

        if (value == null)
            return fallback;

        return Std.isOfType(value, Bool) ? cast value : fallback;
    }

    static function sortNotesIfNeeded(notes:Array<SaxeNote>):Void
    {
        var length = notes.length;

        if (length < 2)
            return;

        for (i in 1...length)
        {
            if (notes[i].time < notes[i - 1].time)
            {
                notes.sort(function(a:SaxeNote, b:SaxeNote):Int
                {
                    if (a.time < b.time) return -1;
                    if (a.time > b.time) return 1;
                    return 0;
                });

                return;
            }
        }
    }

    static function sortBPMChangesIfNeeded(
        changes:Array<SaxeBPMChange>
    ):Void
    {
        var length = changes.length;

        if (length < 2)
            return;

        for (i in 1...length)
        {
            if (changes[i].time < changes[i - 1].time)
            {
                changes.sort(function(a:SaxeBPMChange, b:SaxeBPMChange):Int
                {
                    if (a.time < b.time) return -1;
                    if (a.time > b.time) return 1;
                    return 0;
                });

                return;
            }
        }
    }

    static function readNotes(reader:SaxeJSONReader):Array<SaxeNote>
    {
        var result:Array<SaxeNote> = [];

        reader.expect("[");

        if (reader.hasMore() && reader.source.charAt(reader.position) == "]")
        {
            reader.position++;
            return result;
        }

        while (true)
        {
            var raw = reader.readValue();

            if (raw != null)
            {
                var lane = getInt(raw, "lane", 0);
                var time = getFloat(raw, "time", 0);
                var sustain = getFloat(raw, "sustain", 0);

                if (lane < 0 || lane > 3)
                    throw "Saxe Chart: invalid lane: " + lane;

                if (time < 0 || sustain < 0)
                    throw "Saxe Chart: invalid time or duration.";

                result.push({
                    time: time,
                    lane: lane,
                    mustPress: getBool(raw, "mustPress", true),
                    sustain: sustain,
                    type: getString(raw, "type", "normal")
                });
            }

            reader.skipWhitespace();

            if (reader.position >= reader.length)
                throw "Saxe JSON: unexpected end of notes array.";

            var separator = reader.source.charAt(reader.position);
            reader.position++;

            if (separator == "]")
                break;

            if (separator != ",")
                throw "Saxe JSON: expected comma in notes array.";
        }

        return result;
    }

    static function readBPMChanges(
        reader:SaxeJSONReader
    ):Array<SaxeBPMChange>
    {
        var result:Array<SaxeBPMChange> = [];

        reader.expect("[");

        if (reader.hasMore() && reader.source.charAt(reader.position) == "]")
        {
            reader.position++;
            return result;
        }

        while (true)
        {
            var raw = reader.readValue();

            if (raw != null)
            {
                var changeTime = getFloat(raw, "time", 0);

                // Zero is used as a temporary marker when BPM is omitted.
                var changeBpm = getFloat(raw, "bpm", 0);

                if (changeTime < 0 || (changeBpm != 0 && changeBpm <= 0))
                    throw "Saxe Chart: invalid BPM change.";

                result.push({
                    time: changeTime,
                    bpm: changeBpm
                });
            }

            reader.skipWhitespace();

            if (reader.position >= reader.length)
                throw "Saxe JSON: unexpected end of BPM changes array.";

            var separator = reader.source.charAt(reader.position);
            reader.position++;

            if (separator == "]")
                break;

            if (separator != ",")
                throw "Saxe JSON: expected comma in BPM changes array.";
        }

        return result;
    }

    public static function parse(rawJson:String):SwagSong
    {
        if (rawJson == null || rawJson.length == 0)
            throw "Saxe Chart: empty chart data.";

        var reader = new SaxeJSONReader(rawJson);

        var bpm:Float = 100;
        var version:Int = 1;
        var song:String = "Unknown";
        var speed:Float = 1;
        var needsVoices:Bool = true;
        var player1:String = "bf";
        var player2:String = "dad";
        var gfVersion:String = "gf";
        var stage:String = "stage";

        var notes:Array<SaxeNote> = [];
        var bpmChanges:Array<SaxeBPMChange> = [];
        var events:Array<Dynamic> = [];

        try
        {
            reader.expect("{");

            while (true)
            {
                reader.skipWhitespace();

                if (reader.position >= reader.length)
                    throw "Saxe JSON: incomplete root object.";

                if (reader.source.charAt(reader.position) == "}")
                {
                    reader.position++;
                    break;
                }

                var key = reader.readString();

                reader.expect(":");

                switch (key)
                {
                    case "notes":
                        notes = readNotes(reader);

                    case "bpmChanges":
                        bpmChanges = readBPMChanges(reader);

                    case "events":
                        var rawEvents = reader.readValue();

                        if (rawEvents != null)
                        {
                            if (!Std.isOfType(rawEvents, Array))
                                throw "Saxe Chart: events must be an array.";

                            events = cast rawEvents;
                        }

                    case "bpm":
                        bpm = getFloat(
                            {value: reader.readValue()},
                            "value",
                            100
                        );

                    case "version":
                        version = getInt(
                            {value: reader.readValue()},
                            "value",
                            1
                        );

                    case "song":
                        song = getString(
                            {value: reader.readValue()},
                            "value",
                            "Unknown"
                        );

                    case "speed":
                        speed = getFloat(
                            {value: reader.readValue()},
                            "value",
                            1
                        );

                    case "needsVoices":
                        needsVoices = getBool(
                            {value: reader.readValue()},
                            "value",
                            true
                        );

                    case "player1":
                        player1 = getString(
                            {value: reader.readValue()},
                            "value",
                            "bf"
                        );

                    case "player2":
                        player2 = getString(
                            {value: reader.readValue()},
                            "value",
                            "dad"
                        );

                    case "gfVersion":
                        gfVersion = getString(
                            {value: reader.readValue()},
                            "value",
                            "gf"
                        );

                    case "stage":
                        stage = getString(
                            {value: reader.readValue()},
                            "value",
                            "stage"
                        );

                    default:
                        reader.readRawValue();
                }

                reader.skipWhitespace();

                if (reader.position >= reader.length)
                    throw "Saxe JSON: incomplete root object.";

                var separator = reader.source.charAt(reader.position);
                reader.position++;

                if (separator == "}")
                    break;

                if (separator != ",")
                    throw "Saxe JSON: expected comma in root object.";
            }

            if (reader.hasMore())
                throw "Saxe JSON: unexpected data after root object.";
        }
        catch (e:Dynamic)
        {
            throw "Saxe Chart: invalid json: " + Std.string(e);
        }

        if (!Math.isFinite(bpm) || bpm <= 0)
            throw "Saxe Chart: BPM needs to be greater than zero.";

        // Resolve BPM values omitted from individual changes.
        for (change in bpmChanges)
        {
            if (change.bpm == 0)
                change.bpm = bpm;
        }

        sortNotesIfNeeded(notes);
        sortBPMChangesIfNeeded(bpmChanges);

        return {
            version: version,
            song: song,
            bpm: bpm,
            speed: speed,
            needsVoices: needsVoices,
            player1: player1,
            player2: player2,
            gfVersion: gfVersion,
            stage: stage,
            notes: notes,
            bpmChanges: bpmChanges,
            events: events
        };
    }
}
