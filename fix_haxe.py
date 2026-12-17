
from pathlib import Path

ROOT = Path(__file__).resolve().parent

def edit_file(relative_path, replacements):
    path = ROOT / relative_path

    if not path.exists():
        print(f"[FALTA] {relative_path}")
        return

    source = path.read_text(encoding="utf-8")
    original = source

    for old, new in replacements:
        if old in source:
            source = source.replace(old, new)
            print(f"[OK] {relative_path}: corrigido")
        elif new in source:
            print(f"[OK] {relative_path}: já corrigido")
        else:
            print(f"[AVISO] {relative_path}: trecho não encontrado: {old}")

    if source != original:
        path.write_text(source, encoding="utf-8")


def add_string_tools(relative_path):
    path = ROOT / relative_path

    if not path.exists():
        print(f"[FALTA] {relative_path}")
        return

    source = path.read_text(encoding="utf-8")

    if "using StringTools;" in source:
        print(f"[OK] {relative_path}: StringTools já existe")
        return

    lines = source.splitlines()
    package_index = next(
        (i for i, line in enumerate(lines) if line.strip().startswith("package")),
        None
    )

    if package_index is None:
        print(f"[AVISO] {relative_path}: package não encontrado")
        return

    lines.insert(package_index + 1, "")
    lines.insert(package_index + 2, "using StringTools;")

    path.write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(f"[OK] {relative_path}: using StringTools adicionado")


# Corrige imports
edit_file(
    "source/states/StoryMenuState.hx",
    [
        (
            "import flixel.text.FlxTextAlign;",
            "import flixel.text.FlxText.FlxTextAlign;"
        )
    ]
)

edit_file(
    "source/options/OptionsState.hx",
    [
        (
            "import flixel.group.FlxTypedGroup;",
            "import flixel.group.FlxGroup.FlxTypedGroup;"
        )
    ]
)

# Corrige métodos de String
add_string_tools("source/backend/SaxeWeek.hx")
add_string_tools("source/states/FreeplayState.hx")


# Mostra os trechos que ainda precisam de correção manual
def show_context(relative_path, start, end):
    path = ROOT / relative_path

    if not path.exists():
        return

    lines = path.read_text(encoding="utf-8").splitlines()

    print(f"\n===== {relative_path} ({start}-{end}) =====")

    for i in range(start - 1, min(end, len(lines))):
        print(f"{i + 1}: {lines[i]}")


print("\nCorreções automáticas concluídas.")
print("Agora precisamos conferir os campos color e difficulties.")

show_context("source/backend/SaxeWeek.hx", 1, 75)
show_context("source/states/FreeplayState.hx", 75, 100)
show_context("source/states/FreeplayState.hx", 275, 300)
