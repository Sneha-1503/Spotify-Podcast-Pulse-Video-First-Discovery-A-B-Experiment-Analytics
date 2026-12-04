# Spotify podcast video previews A/B test

Start with [executive_summary.md](executive_summary.md). The project uses the supplied simulated experiment and follows the accompanying product brief.

- `analysis.sql` contains the SQLite cleaning, audit, joins, user-level metrics and summaries.
- `analysis.ipynb` contains the executed analysis, randomisation checks, significance tests, robustness checks, guardrails, segments, power and a daily trend chart.
- `data/` contains the supplied CSVs and brief.
- `outputs/` contains the cleaning log, user-level and variant tables, and statistical results.

To rerun, install the dependencies with `python -m pip install -r requirements.txt`. Open `analysis.ipynb` from this folder and run all cells. The notebook loads the CSVs into in-memory SQLite and recreates the CSV outputs and trend chart. The analysis runs with SciPy for power calculations and uses statsmodels when installed.

For an optional Excel cross-check, import `outputs/user_metrics.csv`. In current Excel, convert the range to a table named `Metrics` and use the following formulas for the two-sided Welch p-value and absolute primary lift.

```excel
=T.TEST(FILTER(Metrics[avg_daily_podcast_min],Metrics[Variant]="Treatment"),FILTER(Metrics[avg_daily_podcast_min],Metrics[Variant]="Control"),2,3)
=AVERAGEIF(Metrics[Variant],"Treatment",Metrics[avg_daily_podcast_min])-AVERAGEIF(Metrics[Variant],"Control",Metrics[avg_daily_podcast_min])
```

Expected cross-check values are 0.0149 and 1.0755 minutes per user-day.
