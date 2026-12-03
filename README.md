# Spotify Podcast Video Previews A/B Test

Start with `executive_summary.md`. This project uses a simulated A/B experiment to evaluate whether video previews improve podcast listening and engagement while keeping app crashes and music listening within acceptable limits.

## Project files

- `analysis.sql` — SQLite queries for cleaning, auditing, and joining the data, plus user-level metrics and summaries.
- `analysis.ipynb` — Executed Python notebook with randomisation checks, significance tests, guardrail checks, segment analysis, power analysis, and a daily trend chart.
- `data/` — Supplied CSVs and experiment brief.
- `outputs/` — Cleaning log, user-level metrics, group summaries, and statistical results.

## How to run

1. Install dependencies with `python -m pip install -r requirements.txt`.
2. Open `analysis.ipynb` from the project folder and run all cells.
3. The notebook loads the CSVs into in-memory SQLite and recreates the output tables and daily trend chart.

## Key finding

Video previews increased daily podcast listening by **10.4%** (p = 0.0149). App crashes increased **18.8%**, exceeding the **10%** limit. The recommendation is to **fix the crash issue and retest before launch**. The supplied data did not capture episode starts, completions, or premium cancellations.

## Optional Excel cross-check

Import `outputs/user_metrics.csv` and create an Excel table named `Metrics`. Use these formulas to verify the two-sided Welch p-value and the absolute lift in podcast listening.

```excel
=T.TEST(FILTER(Metrics[avg_daily_podcast_min],Metrics[Variant]="Treatment"),FILTER(Metrics[avg_daily_podcast_min],Metrics[Variant]="Control"),2,3)
=AVERAGEIF(Metrics[Variant],"Treatment",Metrics[avg_daily_podcast_min])-AVERAGEIF(Metrics[Variant],"Control",Metrics[avg_daily_podcast_min])
```

The expected results are **p = 0.0149** and **+1.0755 minutes per user-day**.
