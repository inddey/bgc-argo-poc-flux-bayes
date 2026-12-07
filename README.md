# BGC-Argo POC flux distribution

Log-normal models of particulate organic carbon (POC) flux at 100, 200, 500 and 900 m from BGC-Argo floats, with no
profile effect. Part of a Bayesian statistics course project. The method follows Edwards et al. (2026, GRL).

## Status (2026-11-21)

| Part | Status |
|---|---|
| Data cleaning (steps 0–2) | Done; can be reused |
| One log-normal model per depth (step 3) | Done |
| All depths in one model, comparison with Edwards et al. (step 4) | Done |
| Continuous-depth profile model (step 5) | Notebook/model prepared; full archive fit not run |
| Test on floats the model has not seen | Planned in step 5; not run |
| Profile effect (the core of the proposal) | Included in step 5 prototype; not validated |

Steps 3–5 are one way to fit the data, not a template. The step 5 input archive is external to this repository.

## Data

| Quantity | Source |
|---|---|
| POC flux F, date, position | BGC-Argo floats: BBP converted to sPOC and lPOC concentrations by the existing pipeline (Galí et al. 2022) |
| Chl-a | Satellite, not the float: [Copernicus GlobColour](https://data.marine.copernicus.eu/product/OCEANCOLOUR_GLO_BGC_L4_MY_009_104/description), `cmems_obs-oc_glo_bgc-plankton_my_l4-gapfree-multi-4km_P1D` |
| SST | Satellite, not the float: [NOAA OISST](https://www.ncei.noaa.gov/products/optimum-interpolation-sst), daily |

- Flux: F = 5 × sPOC + 12 × lPOC, in mmol C m⁻² d⁻¹. The sinking speeds of 5 and 12 m/d are assumed, not measured.
- Each depth value is the arithmetic mean over ±10 dbar.
- Chl-a and SST are the same-day median in a ±0.5° box around the profile. `source_data_perdepth.xlsx` also holds 1° monthly means, which are not used in the notebooks.
- Edwards et al. use other products (OC-CCI v6 for Chl-a, Merged Hadley-NOAA/OI for SST) at 1° monthly resolution.

## Data cleaning

Rows left after each rule, applied in order:

| Rule | 100 m | 200 m | 500 m | 900 m |
|---|---:|---:|---:|---:|
| All profiles | 80,645 | 80,645 | 80,645 | 80,645 |
| F exists | 80,573 | 80,359 | 78,903 | 77,439 |
| Median BBP below 500 dbar ≤ 0.005 m⁻¹, or no data there | 80,462 | 80,248 | 78,792 | 77,331 |
| Same-day SST exists | 79,127 | 78,913 | 77,448 | 75,993 |
| Same-day Chl-a exists | 75,276 | 75,062 | 73,614 | 72,170 |

- lPOC is averaged over `zoo_excluded = 0` levels only; sPOC is averaged over all levels.
- The deep BBP rule removes whole profiles and is what removes the extreme values: without it the largest F is 1.7–7.6 × 10⁶, with it 298–852. The tail of deep BBP is continuous, so 0.005 is a choice, not a natural break.
- No low-value cut and no percentile cut are applied.

## Models

```
ln F ~ Normal(mu, sigma)
Step 3, per depth:  mu, ln sigma = linear in T, C, T C
Step 4, all depths: mu, ln sigma = linear in T, C, Z, T C, T Z, C Z
T = ln(SST + 2), C = ln(Chl-a), Z = ln(depth), each standardized
```

Stan NUTS, 4 chains, 1000 warm-up and 1000 sampling iterations, priors Normal(0, 5) on mu terms and Normal(0, 2) on ln sigma terms. All fits converged: R-hat ≤ 1.003, ESS above 2,300, no divergent transitions.

Differences from Edwards et al.: ln σ instead of σ is linear in the predictors, weakly informative priors, SST + 2 instead of SST + 1.79, same-day instead of monthly predictors, and four fixed depths.

## Results

| Per-depth model (step 3) | 100 m | 200 m | 500 m | 900 m |
|---|---:|---:|---:|---:|
| K-S with σ | 0.048 | 0.053 | 0.070 | 0.075 |
| K-S with σ = 0 | 0.426 | 0.300 | 0.223 | 0.221 |
| K-S with no predictors | 0.057 | 0.068 | 0.076 | 0.079 |
| Model / observed at P50 | 1.03 | 1.02 | 1.02 | 1.02 |
| Model / observed at P99 | 0.78 | 0.78 | 0.71 | 0.73 |
| Model / observed at P99.9 | 0.49 | 0.37 | 0.31 | 0.28 |
| r², σ = 0 | 0.01 | 0.08 | 0.09 | 0.09 |
| Within ±30%: model | 56.4% | 64.7% | 68.7% | 67.6% |
| Within ±30%: depth median only | 57.0% | 63.8% | 66.6% | 65.0% |

1. **Distribution:** the main body is reproduced. P1–P95 are within ±30%.
2. **Upper tail:** it is not reproduced. P99 is 22–29% too low and P99.9 is 51–72% too low.
3. **Why the distribution fits:** mainly because the flux is close to log-normal. One mean and one SD per depth, taken from the POC data, already give K-S 0.06–0.08. SST and Chl-a improve it by 0.004–0.015.
4. **Individual values, within one depth:** SST and Chl-a explain 1–9% of the variance of ln F, and the model is almost no better than one median per depth.
5. **Individual values, all depths together:** depth does most of the work.

   | Prediction | Within ±30% | Typical error factor | r² |
   |---|---:|---:|---:|
   | One median, no depth | 20.7% | 1.92 | −0.01 |
   | One median per depth | 63.1% | 1.25 | 0.750 |
   | Per-depth model | 64.3% | 1.24 | 0.767 |
   | All-depth model | 61.1% | 1.26 | 0.750 |

6. **Against Edwards et al.:**

   | | This work (step 4) | Edwards et al. |
   |---|---:|---:|
   | Observations | 296,122 | 12,936 |
   | K-S with σ / σ = 0 | 0.040 / 0.138 | 0.044 / 0.12 |
   | r with σ / σ = 0 | 0.75 / 0.87 | 0.45 / 0.68 |
   | SST, Chl-a, depth effect on μ | 0.04, 0.10, −0.73 | 0.39, 0.73, −0.73 |

   Our SST and Chl-a effects are clearly smaller than those they report. Each effect is per 1 SD of the predictor in its own data set, so the exact ratio cannot be read from these numbers. Our r comes mostly from four widely spaced depths, and they do not report how much of their r comes from depth alone.

## Step 6: all pressure-level events

Step 6 extends the four fixed-depth analyses to profile measurements across 100–950 dbar. It reads the per-profile CSV files from the external archive, averages measurements within depth bins for each profile, and calculates flux as `F = 5 × sPOC + 12 × lPOC`. sPOC is averaged over valid levels; lPOC is included only where `zoo_excluded = 0`. The continuous-depth log-normal model includes environmental predictors and float- and profile-level random intercepts, and holds out whole floats for evaluation.

The full archive preprocessing completed: 80,645 profile CSVs were scanned, 80,641 had usable flux bins, and four files lacked the required columns. There were 38,568,667 valid level rows in the selected depth range before binning and other profile/covariate filters. The generated full-archive bin caches contain:

| Bin width | Profile-depth bin rows |
|---|---:|
| 50 dbar | 1,347,873 |
| 150 dbar | 554,897 |

These are aggregated profile-by-bin rows, not independent raw sensor readings. They are counts before all later metadata and covariate filters. Increasing the bin width reduces the number of model rows, but archive preprocessing still has to read and scan the archive to create a new cache. In the pilot coverage/flux plot, flux generally decreased with depth, with substantial variation among profile-bin observations; this is descriptive, not evidence that the fitted model is reliable.

The full archive has been preprocessed. The latest saved fit uses 1,500 training profiles (24,993 rows across 429 floats); 143 whole floats, with 247,844 rows, were held out. On those held-out observations, population-mean predictions had MAE 0.279, RMSE 0.400, and R² 0.575 on the ln-flux scale. The run reported zero divergent transitions; the displayed beta/gamma/tau summary had a maximum R-hat of 1.008. CmdStan also reported non-fatal `normal_lpdf` warnings about invalid location or scale values during sampling. Treat these results as exploratory, not final. Fitting every eligible training profile has not been completed and is expected to take substantially longer because the model handles many observations and profile effects. Unlike the status table above, this run did evaluate one whole-float holdout; repeated splits remain an open validation task.

## Limits

- Steps 3–4 use the cleaned fixed-depth data; step 6 uses a separate per-level archive aggregated into depth bins. They are not directly comparable until the same profiles, flux calculation, filters, and shared depth windows are used.
- Step 6's full-archive bin counts do not equal the final model sample: joins to profile metadata and satellite covariates and quality filters can remove rows.
- The step 6 model has not been fitted to all eligible profiles. The latest fit used a cap of 1,500 training profiles, not the full training data.
- Only one held-out-float split has been used so far. Repeated grouped cross-validation is still needed for a robust predictive-performance estimate.
- Earlier step 6 sampling produced convergence warnings. Do not interpret its coefficients or predictions as final until diagnostics are satisfactory.
- Step 6 uses 5 and 12 m/d sinking speeds to match steps 3–4. These are assumptions, not measured speeds; results may change under other choices.
- The `on_spike` flag is reported but is not currently used to exclude observations; its meaning and handling need review.
- Same-day Chl-a is missing mostly at |lat| > 50°, so high latitudes are under-sampled.
- Step 4's density scatter uses a colour scale that saturates at 800, while the largest count is 10,202.

## Open tasks

1. **Reliable all-depth fit:** investigate the `normal_lpdf` warnings and assess runtime before increasing the training sample beyond 1,500 profiles. A fit using every eligible training profile remains outstanding.
2. **Predictive validation:** repeat whole-float holdouts or use grouped cross-validation; report error and predictive-interval coverage by depth.
3. **Step 4 comparison:** construct matched observations around 100, 200, 500, and 900 dbar and evaluate both models on the same held-out floats.
4. **Bin-width choice:** compare 50- and 150-dbar bins for runtime, depth resolution, and stability, then document the chosen resolution.
5. **Quality flags and filters:** review `on_spike`, the four schema-skipped profiles, and other profile-level quality rules.
6. **Scientific checks:** compare flux against sediment-trap data, test other sinking speeds, and investigate a heavier-tailed distribution for the upper tail.
7. **Predictors:** test monthly satellite values, lagged Chl-a, or carefully quality-controlled float temperature/chlorophyll.

## Files

| File or folder | Content |
|---|---|
| `README.md` | Project description, current results, limitations, and run instructions |
| `step0-2_data_cleaning.ipynb` | Source data, raw distributions, and data cleaning |
| `step3_fit_model.ipynb` | Separate log-normal model at each of the four target depths |
| `step4_pooled_fit.ipynb` | Pooled model at the four target depths and comparison with Edwards et al. |
| `step5_all_profile_depths.ipynb` | Continuous-depth analysis from the external per-profile archive, including binning, fitting, and held-out-float checks |
| `model/perdepth_lognormal_v3_1103.stan` | Stan model used for the fixed-depth analyses |
| `model/all_profile_depths.stan` | Hierarchical continuous-depth Stan model used in step 6 |
| `source_data_perdepth.xlsx`, `cleaned_data.csv` | Existing fixed-depth source and cleaned data |
| `source/` | Input tables for the fixed-depth data cleaning and models |
| `fits/` | Generated posterior draws and local profile-bin caches; generated caches are not source data |
| `figures/` | Figures generated by the analyses |

The per-profile archive `main_analysis_dp_le3dbar_v3_100_950.tar.gz` is external and is not included in this repository. It must be obtained separately and its local path configured in the step 6 notebook.

## Running the notebooks

Open the repository folder in Jupyter or VS Code and run the notebooks from the repository root. The model-fitting notebooks require CmdStan in addition to the Python packages:

```text
pip install numpy pandas scipy matplotlib seaborn cmcrameri openpyxl xlsxwriter cmdstanpy ipykernel
python -m cmdstanpy.install_cmdstan
```

For step 6, set `LEVEL_ARCHIVE` to the location of the external `.tar.gz` archive. `BIN_WIDTH_DBAR` controls the aggregation resolution. Set `MAX_ARCHIVE_PROFILES = None` to preprocess the full archive; a different bin width or archive limit creates a separate cache under `fits/`, so the archive must be scanned again to build it. `MAX_TRAIN_PROFILES` limits the number of training profiles after whole floats are held out. The current notebook uses a cap of 1,500 profiles; a smaller cap is useful for a faster pilot, while setting it to `None` attempts to fit all remaining training profiles and may take a very long time or exceed available resources. Preprocessing the full archive does not mean that all profiles are included in the model fit.

After changing settings, save the notebook and restart the kernel before rerunning the relevant cells so stale in-memory data are not reused. First run through preprocessing and inspect the row counts and depth coverage; start the model-fitting cell only when ready.
