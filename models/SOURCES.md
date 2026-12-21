# Geometry sources for Minh and Khoa

The heads, arms and legs are adapted from the [MakeHuman hm08 mesh](https://github.com/makehumancommunity/makehuman/tree/a8bc2d54ff0ac92e78ff71431b1023eda42bf482/makehuman/data). The headers of the four files below specify CC0. The files credit Manuel Bastioni, Data Collection AB, Joel Palmius and Jonas Hauquier.

- [base.obj](https://github.com/makehumancommunity/makehuman/blob/master/makehuman/data/3dobjs/base.obj)
- [asian-male-young.target](https://github.com/makehumancommunity/makehuman/blob/master/makehuman/data/targets/macrodetails/asian-male-young.target)
- [caucasian-male-young.target](https://github.com/makehumancommunity/makehuman/blob/master/makehuman/data/targets/macrodetails/caucasian-male-young.target)
- [universal-male-young-maxmuscle-averageweight.target](https://github.com/makehumancommunity/makehuman/blob/master/makehuman/data/targets/macrodetails/universal-male-young-maxmuscle-averageweight.target)

To regenerate the geometry, put the four files in one folder. From the project root, use Python 3 with NumPy and run the following commands.

```sh
python3 tool/anatomy.py /path/to/hm08
dart tool/export.dart
```

The game loads `assets/athletes.bin` once at startup. Players do not need MakeHuman or Python. Dart code builds the eyes, jerseys, shorts, shoes and accessories and positions the two bone segments of each limb. Both GLB files contain static meshes with vertex colors.
