# Hartbridge combat test

Play as Ilyra Vale and drive her shield through three enemy companies. This is the first standalone Godot battlefield test for Fantasy Game.

## Play

- Android uses a landscape layout. Drag on the left to move and tap Sweep or Charge. Reset restarts the battle.
- Desktop uses WASD or arrow keys, J to sweep, K to charge, and R to reset.
- Select 60, 180, or 360 troops in the upper left. The captain is counted separately. The HUD shows FPS, defeats, and the most enemies hit by one attack.

## Run from a source checkout

1. Run `python3 tools/fetch_knight.py` to fetch the pinned CC0 KayKit model.
2. Run `blender -b -P tools/make_shield.py` from the project root to create the editable shield and runtime GLB.
3. Import `project.godot` using Godot 4.7.2, then press F5. The Android preset uses the matching export templates and an Android SDK.

The packaged source ZIP already includes both GLBs and the Blender shield master.

## Asset layout

- `art/source/` holds editable Blender projects.
- `assets/characters/` holds exported character rigs, meshes, and animation clips.
- `assets/weapons/` holds exported weapon models.
- `tools/` holds asset preparation scripts.

The Knight and its animations are by Kay Lousberg, from [KayKit Character Pack Adventures](https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0/tree/672074b73ba276876a19e8816ecdc5241817ab47), under [CC0 1.0](art/KayKit-LICENSE.txt). The Open Gate shield was created for this project. The bridge and battlefield use procedural blockout geometry.
