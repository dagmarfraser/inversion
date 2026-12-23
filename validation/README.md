Scripts that run from this repository alone: `mutationCheck.m`, `coverage.m`, `multiplierAndEstimate.m`,
`medianStandardError.m`, `rReference.R`, `compareRStress.m` and `mutationCheckR.m` (the last three need R).
Each saved result is in `outputs/` under the script's name.

`observationError` and `ruleSingleDraw` use `data/simulatedMaps.mat` (see `data/README.md`) and reproduce their stored
outputs. Their originals, which read the same simulations from a separate project, gave the same output; git keeps
them (`observationError_v001.m`, `ruleSingleDraw_v001.m` at tag `v0.2.1`). `limitsOnToolbox` and
`toolboxAgainstPrototype` read that project and an unpublished prototype; only their outputs are here.
`limitsOnToolbox` tests the frozen limits as written and as corrected; `toolboxAgainstPrototype` (formerly
`limitsOnToolbox_v001`) compares the toolbox with the prototype case by case.

`observationError`, `ruleSingleDraw`, `limitsOnToolbox`, `toolboxAgainstPrototype`, `coverage`, `multiplierAndEstimate`
and `medianStandardError` follow the seed practice of the PowerLawSimulationPreReg project: each cell (such as condition,
pipeline, and node or split) draws from its own substream of threefry4x64_20, numbered from its identity; three master
seeds are run (20261130, 1729, 271828); each output gives the full summary for the first master and checks the others
against it; `outputs/*Manifest.csv` lists every cell's substream. The earlier outputs of the first four, from one stream
for the whole run, are at tag `v0.2.1` under the old names
(`ruleSingleDraw_v001.txt`, `limitsOnToolbox_v002.txt`), which the frozen inversion limits documents cite.
`compareRStress` is an equivalence check (any disagreement is a defect) and keeps one recorded seed.

Up to v0.2.1 these files carried version suffixes (`mutationCheck_v001.m`, `suite_v020.txt` and so on); the CHANGELOG
lists the old names.
