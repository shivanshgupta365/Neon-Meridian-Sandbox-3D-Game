# Neon Meridian Art Source

All signature art is authored at one Blender unit per meter. Characters and
vehicles face Blender `-Y`, which exports through glTF as Godot local `-Z`.

Generate the benchmark sedan:

```sh
blender --background --python art-source/scripts/create_neon_sedan.py
```

The script saves the editable `.blend` source and exports the runtime GLB.
