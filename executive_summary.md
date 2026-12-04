# Podcast Video-First Discovery Feed
**Experiment EXP-PODVID-014 · 3–16 March 2025 · Simulated Spotify case study**

**Decision — Iterate and retest.** Video previews increased podcast listening, but the app crash guardrail was breached. Diagnose and fix the stability regression before a new controlled test.

**Design.** The 14-day A/B test compared static cover art with muted autoplay previews. The hypothesis was that previews would increase daily podcast listening minutes per assigned user. SQL reduced 19,741 activity rows to 19,631 after removing 78 exact duplicates, 20 orphan rows and 12 impossible durations. The analysis retained all 2,000 assigned users. The allocation of 1,015 control and 985 treatment users passed the sample ratio check (p = 0.502). Region differed at the nominal 5% level (p = 0.026), while subscription and account age showed no clear imbalance.

| Metric | Control | Treatment | Result |
|---|---:|---:|---|
| **Podcast minutes per user-day** | **10.35** | **11.42** | **+1.08 min (+10.4%), 95% CI +0.21 to +1.94 min, p = 0.0149** |
| Feed clicks per user-day | 0.688 | 0.986 | +43.3%, Bonferroni-adjusted p < 0.001 |
| Podcast listening days per user | 6.72 | 6.99 | +0.27 days, adjusted p = 0.0449 |
| Podcast listener rate | 99.70% | 99.59% | −0.11 percentage points, adjusted p = 1.000 |
| Podcast share of listening | 20.63% | 21.64% | +1.01 percentage points, adjusted p = 0.398 |
| App crashes per 1,000 user-days | 16.11 | 19.14 | **+18.8%, above the +10% limit and significant on a one-sided harm test (p = 0.032)** |
| Music minutes per user-day | 38.54 | 38.47 | −0.18%, within the 3% point-estimate limit. The one-sided test could not rule out a 3% drop (p = 0.064) |
| Active-day rate | 69.50% | 70.74% | +1.24 percentage points, no significant decline (one-sided p = 0.933) |
| Premium cancellation rate | — | — | Billing events unavailable |

**Interpretation.** Adjusting for region gave a similar lift (+1.08 min, p = 0.0151). The point estimate exceeded the analyst-selected +5% benchmark, but the confidence interval still included effects smaller than that benchmark. The minimum detectable effect at 80% power was about 10.8% of control. Five secondary tests used Bonferroni adjustment. Region and subscription cuts are exploratory. The daily logs lack episode starts and completions, so listener reach and listening days are the available engagement measures.

**Retest.** Size the next experiment for an agreed minimum worthwhile lift and for the crash and music guardrail margins. Capture episode start and completion events and join billing cancellations to evaluate the remaining outcomes.
