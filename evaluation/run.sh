#!/bin/sh
# ./run.sh IntroStats   pilot on one package (12 apps)
# ./run.sh              all 96 apps; finished work is skipped, so it is safe to rerun
cd "$(dirname "$0")" || exit 1
PY=../.venv/bin/python
if [ -n "$1" ]; then $PY generate.py --package "$1"; else $PY generate.py; fi || { echo "Generation did not finish. Fix the error above and run this again."; exit 1; }
for i in 0 1 2; do $PY correct.py $i 3 & done; wait
$PY correct.py 0 1 || { echo "Correction step did not finish. Run this again."; exit 1; }
$PY score_all.py && $PY summarize.py
