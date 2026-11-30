`simulatedMaps_v001.mat`: 200 simulated draws of a recovered exponent at 46 values of the generating exponent
(`betaGen`, 0 to 0.75), for 6 analysis pipelines and 24 conditions.
`draws(draw, betaGen, pipeline, condition)` is single precision; `conditions` lists geometry, noise and tempo.
Every value is simulated: no measurements of participants are included. Conditions 1 to 18 use geometry and noise
levels typical of three drawing datasets. 271 of 1,324,800 draws are NaN (fits that did not converge).

**The data can be used but not regenerated here:** the simulator is in a separate project. `packData_v001.m` records how
the file was made. `observationError_v002.m` and `ruleSingleDraw_v002.m` reproduce the stored outputs from it.
