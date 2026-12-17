
from pathlib import Path
import re

ROOT = Path.cwd()
week_path = ROOT / "source/backend/SaxeWeek.hx"
freeplay_path = ROOT / "source/states/FreeplayState.hx"

def read(path):
    if not path.exists():
        raise FileNotFoundError(path)
    return path.read_text(encoding="utf-8")

def save(path, content):
    path.write_text(content, encoding="utf-8")
    print(f"[OK] {path.relative_to(ROOT)}")

# --------------------------------------------------
# 1. SaxeWeek.hx
# --------------------------------------------------

week = read(week_path)

# Dificuldades: aceitar Array ou String
start = week.find('        if (\n            Reflect.hasField(data, "difficulties")')
end = week.find('\n        if (\n            Reflect.hasField(data, "songs")', start)

if start != -1 and end != -1:
    replacement = '''        if (
            Reflect.hasField(data, "difficulties") &&
            data.difficulties != null
        )
        {
            week.difficulties = [];

            if (Std.isOfType(data.difficulties, Array))
            {
                for (difficulty in (cast data.difficulties:Array<Dynamic>))
                {
                    var value:String = StringTools.trim(Std.string(difficulty));

                    if (value != "")
                        week.difficulties.push(value);
                }
            }
            else
            {
                var diffString:String = Std.string(data.difficulties);

                for (difficulty in diffString.split(","))
                {
                    var value:String = StringTools.trim(difficulty);

                    if (value != "")
                        week.difficulties.push(value);
                }
            }
        }
'''
    week = week[:start] + replacement + week[end:]
    print("[OK] SaxeWeek: dificuldades agora aceitam arrays e strings.")
else:
    print("[AVISO] Bloco de dificuldades não encontrado.")

# Adicionar color ao objeto SaxeWeekSong
if "public var color:Int" not in week:
    week = week.replace(
        '    public var character:String = "";',
        '    public var character:String = "";\n'
        '    public var color:Int = -7179779;'
    )
    print("[OK] SaxeWeekSong: campo color adicionado.")

# Color em músicas no formato de array
old_array = '''                    if (values.length > 1)
                        song.character = Std.string(values[1]);
'''

new_array = old_array + '''
                    if (values.length > 2 && values[2] != null)
                        song.color = Std.int(values[2]);
'''

if old_array in week and "values.length > 2" not in week:
    week = week.replace(old_array, new_array)
    print("[OK] Cor carregada de músicas em formato de array.")

# Color em músicas no formato de objeto
old_object = '''                    if (Reflect.hasField(songData, "character"))
                        song.character = Std.string(songData.character);
'''

new_object = old_object + '''
                    if (Reflect.hasField(songData, "color") && songData.color != null)
                    {
                        if (Std.isOfType(songData.color, String))
                        {
                            var parsedColor:Null<Int> =
                                Std.parseInt(Std.string(songData.color));

                            if (parsedColor != null)
                                song.color = parsedColor;
                        }
                        else
                        {
                            song.color = Std.int(songData.color);
                        }
                    }
'''

if old_object in week and 'Reflect.hasField(songData, "color")' not in week:
    week = week.replace(old_object, new_object)
    print("[OK] Cor carregada de músicas em formato de objeto.")

save(week_path, week)

# --------------------------------------------------
# 2. FreeplayState.hx
# --------------------------------------------------

freeplay = read(freeplay_path)

# Corrigir split e tipagem
freeplay, count = re.subn(
    r'var\s+parsed\s*=\s*week\.difficulties\.split\([\'"]\,[\'"]\);',
    'var parsed:Array<String> = week.difficulties;',
    freeplay
)

if count:
    print("[OK] FreeplayState: split removido.")
elif "var parsed:Array<String> = week.difficulties;" in freeplay:
    print("[OK] FreeplayState: dificuldades já corrigidas.")
else:
    print("[AVISO] Linha de split não encontrada; confira o trecho manualmente.")

save(freeplay_path, freeplay)

print("\nCorreções concluídas!")
