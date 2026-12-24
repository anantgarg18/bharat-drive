# Pinned NCR atlas source

`ncr-v45-atlas.json.gz` contains the generated NCR road, building and place dataset used by the validated Pataudi Road West checkpoint. It contains no audio, third-party meshes or game code. The extract uses the BBBike New Delhi OpenStreetMap PBF with replication timestamp 2026-12-12 00:00 UTC. The generator and extraction bounds are in `tools/atlas.py` at source checkpoint `ceefc4e`.

Source PBF SHA-256
`3b9f95a2e28e18987cc07d6ca4ac9d7ddb7a85b6a2f941390f499b9a0c92ec1f`

Decompressed atlas SHA-256
`aee791b3edb276c0cdf4c0062bfe82848529a8701a8b0b638db418c5b8519165`

The atlas contains 108,102 nodes, 117,841 directed or bidirectional edge records and 16,416.37 metres of connected western Pataudi extensions. Restore the local asset with `gzip -dc data/ncr-v45-atlas.json.gz > assets/atlas.json` in a clean checkout. To refresh the source intentionally, regenerate with `ATLAS_PBF=/path/to/NewDelhi.osm.pbf python3 tools/atlas.py` and reverify the road and release matrix before updating this snapshot.

Data © OpenStreetMap contributors, licensed under the Open Database Licence 1.0. The rendered interface includes attribution and CI publishes the generated JSON with this notice. [OpenStreetMap copyright and ODbL](https://www.openstreetmap.org/copyright)
