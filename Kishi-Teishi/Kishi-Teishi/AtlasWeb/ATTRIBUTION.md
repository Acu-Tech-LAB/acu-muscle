# Anatomy data attribution

`models/atlas.json` and `models/body-*.bin` are adapted from **Acu361 v1.0.1** and are licensed under **CC BY-SA 4.0**.

## Source

Zhang Y, Reese TG, He Y, Zhu M. Acu361: Precise, Expert-Consensus Locations of the 361 WHO Standard Acupoints. Version 1.0.1, 2026. doi:10.5281/zenodo.24448101. Human Motion & Molecular Health Lab, Department of Statistics, Purdue University.

- Source: https://github.com/Elwyn921/Acu361/tree/v1.0.1
- Pinned commit: 9a5ccc1dd5b9458bf624e7be539d5cc87d81f33b
- License: https://creativecommons.org/licenses/by-sa/4.0/

## Required upstream credits

- Z-Anatomy - The libre 3D atlas of anatomy - CC-BY-SA 4.0
  https://github.com/Z-Anatomy/Models-of-human-anatomy
- BodyParts3D - The Database Center for Life Science - CC-BY-SA 2.1 Japan
  https://creativecommons.org/licenses/by-sa/2.1/jp/
- Cranial Nerves and Foramina - by University of Dundee, CAHID - CC-BY 4.0
  https://creativecommons.org/licenses/by/4.0/

## Changes

- The source model was axis-permuted and split into seven regional packs for Acu-Echo. The male external genitalia and the vessels and nerves that run into them were removed, and the skin opening was closed with a smooth surface.
- For this app, the packs are merged (a structure shared by several packs is taken once) and converted back to the viewer frame (metres, +x = the body's left, +y = up, +z = front). Normals are computed, and structures are grouped into display systems with the app's colors. Vertex positions are not otherwise edited (`tools/build_acu361_atlas.py`).
- Kidneys and renal structures, cochlea and vestibule, lung lobes and brain are not included because their licenses are non-commercial or unresolved.

The adapted model data is shared under CC BY-SA 4.0. The authors of Acu361, Z-Anatomy and BodyParts3D do not endorse this app or these changes. The model represents an adult male reference anatomy; it is not a complete model of every human structure or variation. This app is educational and is not a clinical tool.

Nerve data has its own record: `nerves/NERVES-ATTRIBUTION.md`.
