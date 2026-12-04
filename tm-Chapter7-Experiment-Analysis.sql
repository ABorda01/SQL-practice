-- ###########################################
-- ###########################################
-- CHAPTER 7: Experiment Analysis
-- ###########################################
-- ###########################################


-- Contingency table to prepare chi-squared test

SELECT a.variant,
COUNT(CASE WHEN b.user_id IS NOT NULL THEN a.user_id END) AS completed,
COUNT(CASE WHEN b.user_id IS NULL THEN a.user_id END) AS not_completed
FROM exp_assignment a
LEFT JOIN game_actions b ON a.user_id = b.user_id
    AND b.action = 'onboarding complete'
WHERE a.exp_name = 'Onboarding'
GROUP BY 1;


-- We compute the statistics to then test significance

SELECT a.variant,
COUNT(a.user_id) AS total_cohorted,
COUNT(b.user_id) AS completions,
ROUND(100.0 * COUNT(b.user_id) 
    / COUNT(a.user_id), 2) AS pct_completed
FROM exp_assignment a
LEFT JOIN game_actions b on a.user_id = b.user_id
 AND b.action = 'onboarding complete'
WHERE a.exp_name = 'Onboarding'
GROUP BY 1;




-- Continous variables


SELECT t.variant, COUNT(t.user_id) AS total_cohorted,
AVG(t.amount) AS average,
STDDEV(t.amount) AS standard_deviation
FROM (
    SELECT a.variant, a.user_id,
    SUM(COALESCE(b.amount, 0)) AS amount
    FROM exp_assignment a
    LEFT JOIN game_purchases b ON a.user_id = b.user_id
    WHERE a.exp_name = 'Onboarding'
    GROUP BY 1,2
    ) AS t
GROUP BY 1;




SELECT a.country
,count(distinct a.user_id) as total_cohorted
,count(distinct b.user_id) as purchasers
,ROUND( 100.0 * count(distinct b.user_id) / 
    count(distinct a.user_id), 2)
 as pct_purchased
FROM game_users a
LEFT JOIN game_purchases b on a.user_id = b.user_id
WHERE a.country in ('United States','Canada')
GROUP BY 1;













