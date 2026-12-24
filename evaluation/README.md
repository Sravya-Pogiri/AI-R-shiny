# Evaluation: full generator vs. plain prompt

Question: does giving the LLM a package's real source code produce better Shiny apps than a plain prompt?

8 packages x 2 app specs x 2 conditions x 3 repeats = 96 apps. Both conditions get the same spec, function names, packages, model and temperature.

- `specs.py`: the 16 specs and the R code for each correct answer. Fixed before generation.
- `build_prompts.py`: runs the real app and captures the prompt it would send. Rerun it after any change to `app_new.py`, and before generating.
- `generate.py`, `correct.py`, `score_all.py`, `summarize.py`: the steps in `run.sh`. `correct.py` replays each full-tool answer through the real app, which may ask the model once for a correction.
- `make_fixtures.py`: known-good and deliberately broken apps that check the scorer.

"Runs" means the app starts, every tab opens without an error, and every requested output appears. "Numbers" are compared with direct package calls (within 0.0001) for the default inputs and one changed set. Apps run in a sandbox that blocks the internet, except Google Fonts, and the API key.

Limits to report
- The generator's export parser was fixed before any app was generated. All tested functions are now read by the tool itself.
- For some generic functions (those whose body is only `UseMethod`), the tool finds the signature and help page but no source.
- The argument check covers named arguments only, and accepts anything a function takes through `...`.
- The specs fix input and output IDs so scoring can be automatic. Real users would give looser instructions.
- IntroStats is by the project's PI. nphDesign is left out because several generation rules were written around it.
- With 8 packages this is a pilot.
- Report the model named in `summary.md`. Google may serve a newer model under an older name.
- A 12-app pilot (`results/pilot_first_part_only`) showed Gemini can split an answer into several parts, while the app at that time read only the first. The test joins the parts in both conditions, and the app was fixed afterwards to do the same (replaying the 96 saved answers through it gives exactly the scored code). All pilot apps were then regenerated. Prompts, specs and scoring did not change.

Runs
- Run 1 (`results/run1_before_control_checks`): the generator before the control checks. Runs without edits: 44/48 full, 38/48 plain.
- Run 2 (`results/`): the generator with the control checks, both conditions regenerated. 46/48 full, 35/48 plain. Plain prompts, specs and scorer are identical to run 1, so changes in the plain condition are chance.
- In run 2 the checks first raised a false alarm (`summary()` treated as internal to survival) in 4 apps and changed them. It was found before scoring. The check was fixed, the original answers restored, and the correction step repeated. It then changed no app, so run 2 does not measure any benefit of the correction step. The altered versions are in `results/false_alarm_corrections`.
- All three full-tool `boot_2` apps ran but computed the ratio upside down (u/x instead of x/u).
