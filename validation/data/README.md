`simulatedMaps.mat`: 200 simulated draws of a recovered exponent at 46 values of the generating exponent
(`betaGen`, 0 to 0.75), for 6 analysis pipelines and 24 conditions.
`draws(draw, betaGen, pipeline, condition)` is single precision; `conditions` lists geometry, noise and tempo.
Every value is simulated: no measurements of participants are included. The geometry, noise and sampling rate of
conditions 1 to 18 are dataset-level summaries of three drawing datasets, used here to set the simulation:

| Conditions | Summaries from | Source |
|---|---|---|
| 1 to 6 | Fraser et al. drawing corpus | forthcoming, unpublished; the values may change |
| 7 to 12 | Cook et al. control group | Cook, J. L., Fraser, D. S., Hickman, L. J., Brewer, R., & Huh, D. (2026). The relationship between speed and curvature differs in autistic and non-autistic tracing movements. *Scientific Reports*, 16, 9175. https://doi.org/10.1038/s41598-026-37067-z |
| 13 to 18 | Hickman et al. placebo condition | Hickman, L. J., Sowden-Carvalho, S. L., Fraser, D. S., Schuster, B. A., Rybicki, A. J., Galea, J. M., & Cook, J. L. (2024). Dopaminergic manipulations affect the modulation and meta-modulation of movement speed: Evidence from two pharmacological interventions. *Behavioural Brain Research*, 474, 115213. https://doi.org/10.1016/j.bbr.2024.115213 |
| 19 to 24 | none (fixed shape, range of noise) | |

The summaries were computed for our own analyses from those datasets; they are not quoted from the articles. 271 of 1,324,800 draws are NaN (fits that did not converge).

**The data can be used but not regenerated here:** the simulator is in a separate project. `packData.m` records how
the file was made (as `simulatedMaps_v001.mat`). `observationError.m` and `ruleSingleDraw.m` reproduce the stored
outputs from it.
