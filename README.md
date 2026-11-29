# Everwild

A small cooperative fantasy RPG for Android (Godot 4, GDScript). See `docs/DESIGN.md`.

## Getting a build

Every push runs the **Build Android APK** workflow (GitHub: Actions tab). Open the latest
run and download the `everwild-debug-apk` artifact, unzip it, and install `everwild.apk`
on an Android phone (you may need to allow installs from unknown sources).

## Controls (current test build)

- Touch: the d-pad in the bottom toolbar moves the character.
- Computer: WASD or arrow keys.

## Placeholder sprites

`tools/make_sprites.py` generates the placeholder character sprites into `assets/sprites/`.
