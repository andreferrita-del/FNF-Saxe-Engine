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

- Visual note sprites are spawned only within the gameplay spawn window; chart data remains available without creating a sprite for every note.
- Active notes skip HaxeFlixel's separate group-update traversal, and only notes inside the screen viewport are drawn.
- The spawn window contracts quickly when many notes are active, and note creation is capped at 512 per frame to reduce processing spikes without imposing a hard cap on active notes.
- Up to 2,048 ordinary note sprites are retained for reuse to reduce allocation churn.

## Planned

- PlayState
- Conductor
- Note system
- Sustain notes
- Scoring
- Health system
- Character system
- Stage system
