-- EXP-PODVID-014 | SQLite
-- Load both CSVs using their filenames without extensions as table names.

CREATE TEMP VIEW clean_users AS
SELECT User_ID, Variant,
       CASE UPPER(TRIM(Region))
           WHEN 'NORTH AMERICA' THEN 'North America'
           WHEN 'EUROPE' THEN 'Europe'
           WHEN 'LATAM' THEN 'LATAM'
           WHEN 'APAC' THEN 'APAC'
           WHEN 'MEA' THEN 'MEA'
       END AS Region,
       Premium_Status, Account_Age_Days
FROM users_experiment_map;

-- Only identical rows are collapsed. Conflicting user-days are audited below.
CREATE TEMP VIEW distinct_activity AS
SELECT DISTINCT * FROM daily_user_activity;

CREATE TEMP VIEW enrolled_activity AS
SELECT a.* FROM distinct_activity a
JOIN clean_users u ON a.User_ID = u.User_ID;

CREATE TEMP VIEW window_activity AS
SELECT * FROM enrolled_activity
WHERE Date >= '2025-03-03' AND Date < '2025-03-17';

-- Follow the PRD's row exclusion for impossible podcast times.
-- Keep null podcast fields so the day's other measurements remain available.
CREATE TEMP VIEW clean_activity AS
SELECT * FROM window_activity
WHERE Podcast_Minutes_Listened IS NULL
   OR Podcast_Minutes_Listened BETWEEN 0 AND 1440;

CREATE TEMP VIEW activity_audit AS
SELECT 1 AS stage, 'Raw activity' AS step, COUNT(*) AS rows_remaining FROM daily_user_activity
UNION ALL SELECT 2, 'Exact duplicates removed', COUNT(*) FROM distinct_activity
UNION ALL SELECT 3, 'Orphan IDs removed', COUNT(*) FROM enrolled_activity
UNION ALL SELECT 4, 'Outside window removed', COUNT(*) FROM window_activity
UNION ALL SELECT 5, 'Impossible podcast values removed', COUNT(*) FROM clean_activity;

CREATE TEMP VIEW data_quality AS
SELECT
    (SELECT COUNT(*) FROM users_experiment_map) AS enrolled_users,
    (SELECT COUNT(*) - COUNT(DISTINCT User_ID) FROM users_experiment_map) AS invalid_assignment_keys,
    (SELECT COUNT(*) FROM clean_users WHERE Variant IS NULL OR Variant NOT IN ('Control','Treatment')
        OR Region IS NULL OR Premium_Status IS NULL OR Premium_Status NOT IN ('Free','Premium')) AS invalid_covariates,
    (SELECT COUNT(*) FROM (
        SELECT User_ID, Date FROM window_activity GROUP BY User_ID, Date HAVING COUNT(*) > 1
    )) AS conflicting_user_days,
    (SELECT COUNT(*) FROM clean_activity WHERE Podcast_Minutes_Listened IS NULL) AS null_podcast_days,
    (SELECT COUNT(*) FROM clean_activity WHERE Music_Minutes_Listened IS NULL
        OR Music_Minutes_Listened NOT BETWEEN 0 AND 1440 OR Discovery_Feed_Clicks IS NULL
        OR Discovery_Feed_Clicks < 0 OR App_Crashes IS NULL OR App_Crashes < 0) AS invalid_other_outcomes,
    (SELECT COUNT(*) FROM users_experiment_map r JOIN clean_users u USING (User_ID)
        WHERE r.Region <> u.Region) AS normalized_regions,
    (SELECT COUNT(*) FROM clean_users WHERE Account_Age_Days IS NULL) AS missing_ages,
    (SELECT COUNT(*) FROM clean_users u LEFT JOIN clean_activity a USING (User_ID)
        WHERE a.User_ID IS NULL) AS users_without_activity;

-- LEFT JOIN gives every assigned user 14 days of follow-up, including inactive users.
CREATE TEMP VIEW user_metrics AS
WITH totals AS (
    SELECT u.User_ID, u.Variant, u.Region, u.Premium_Status, u.Account_Age_Days,
           COALESCE(SUM(a.Podcast_Minutes_Listened), 0) AS podcast_minutes,
           COALESCE(SUM(a.Music_Minutes_Listened), 0) AS music_minutes,
           COALESCE(SUM(a.Discovery_Feed_Clicks), 0) AS clicks,
           COALESCE(SUM(a.App_Crashes), 0) AS crashes,
           COUNT(a.Date) AS active_days,
           COUNT(a.Date) - COUNT(a.Podcast_Minutes_Listened) AS null_podcast_days,
           COUNT(CASE WHEN a.Podcast_Minutes_Listened > 0 THEN 1 END) AS podcast_days
    FROM clean_users u
    LEFT JOIN clean_activity a ON a.User_ID = u.User_ID
    GROUP BY u.User_ID, u.Variant, u.Region, u.Premium_Status, u.Account_Age_Days
),
invalid_days AS (
    SELECT User_ID, COUNT(*) AS dropped_days
    FROM window_activity
    WHERE Podcast_Minutes_Listened NOT BETWEEN 0 AND 1440
    GROUP BY User_ID
)
SELECT t.*,
       podcast_minutes / 14.0 AS avg_daily_podcast_min,
       music_minutes / 14.0 AS avg_daily_music_min,
       clicks / 14.0 AS avg_daily_clicks,
       crashes / 14.0 AS avg_daily_crashes,
       active_days / 14.0 AS active_day_rate,
       CAST(podcast_minutes >= 1 AS INTEGER) AS podcast_listener,
       CASE WHEN podcast_minutes + music_minutes > 0
            THEN 1.0 * podcast_minutes / (podcast_minutes + music_minutes)
            ELSE 0.0 END AS podcast_share,
       null_podcast_days + COALESCE(dropped_days, 0) AS unobserved_podcast_days
FROM totals t
LEFT JOIN invalid_days USING (User_ID);

CREATE TEMP VIEW variant_summary AS
SELECT Variant, COUNT(*) AS users,
       AVG(avg_daily_podcast_min) AS podcast_min,
       AVG(avg_daily_music_min) AS music_min,
       AVG(avg_daily_clicks) AS clicks,
       AVG(avg_daily_crashes) AS crashes,
       AVG(active_day_rate) AS active_rate,
       AVG(podcast_listener) AS listener_rate,
       AVG(podcast_days) AS listening_days,
       AVG(podcast_share) AS podcast_share
FROM user_metrics GROUP BY Variant;

-- All assigned users form the denominator on every date.
CREATE TEMP VIEW daily_summary AS
WITH RECURSIVE dates(day) AS (
    VALUES ('2025-03-03')
    UNION ALL SELECT DATE(day, '+1 day') FROM dates WHERE day < '2025-03-16'
), arms AS (
    SELECT Variant, COUNT(*) AS users FROM clean_users GROUP BY Variant
), daily_totals AS (
    SELECT a.Date, u.Variant, SUM(a.Podcast_Minutes_Listened) AS minutes
    FROM clean_activity a JOIN clean_users u USING (User_ID)
    GROUP BY a.Date, u.Variant
)
SELECT day AS Date, arms.Variant, COALESCE(minutes, 0.0) / arms.users AS podcast_min
FROM dates CROSS JOIN arms
LEFT JOIN daily_totals t ON t.Date = day AND t.Variant = arms.Variant;
