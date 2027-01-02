# Saxe Engine

A Friday night Funkin' Engine

[![](https://gamebanana.com/tools/embeddables/25789?type=large)](https://gamebanana.com/tools/25789)

## Requirements

- Haxe
- HaxeFlixel
- Lime
- OpenFL
- Hscript
- Lua

## status

[![Build Saxe](https://github.com/andreferrita-del/FNF-Saxe-Engine/actions/workflows/Build.yml/badge.svg)](https://github.com/andreferrita-del/FNF-Saxe-Engine/actions/workflows/Build.yml)

## Install

```bash
haxelib setup
haxelib install lime
haxelib install openfl
haxelib install flixel
haxelib install linc_luajit
haxelib install hscript
haxelib run lime setup
haxelib run lime setup flixel
```

## Windows

```bash
haxelib run lime test Project.xml windows
```

## Android

Install Android SDK and configure Lime:

```bash
haxelib run lime setup android
haxelib run lime test Project.xml android
```

## Controls

- UP / W: Previous option
- DOWN / S: Next option
- ENTER / SPACE: Confirm
- ESC: Return
- Touch: Tap menu options

## Current features

- Main menu
- Keyboard navigation
- Basic touch navigation
- Placeholder states
- Engine configuration

## Large chart performance

- Chart notes are stored as compact fixed-size records instead of one Haxe object per note; visual note sprites are spawned only within the gameplay spawn window.
- Active notes skip HaxeFlixel's separate group-update traversal; gameplay updates note state and positions in one pass, and resolves opponent hits/misses in another.
- Key presses, holds, and autoplay use side/lane indexes instead of searching every active note.

## Planned

- PlayState
- Conductor
- Note system
- Sustain notes
- Scoring
- Health system
- Character system
- Stage system
