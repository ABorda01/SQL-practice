-- ###########################################
-- ###########################################
-- CHAPTER 4: Cohort Analysis
-- ###########################################
-- ###########################################



-- RETENTION:

SELECT id_bioguide, min(term_start) AS first_term
FROM legislators_terms
GROUP BY 1;


--        age(later, earlier) returns the time difference between two events
SELECT date_part('year',age(b.term_start,a.first_term)) AS period,
count(distinct a.id_bioguide) AS cohort_retained
FROM (
    SELECT id_bioguide, min(term_start) AS first_term
    FROM legislators_terms
    GROUP BY 1
    ) AS a
INNER JOIN legislators_terms AS b ON a.id_bioguide = b.id_bioguide
GROUP BY 1;




SELECT a.id_bioguide, a.first_term ,b.term_start, b.term_end, c.date, 
date_part('year',age(c.date,a.first_term)) as period
FROM
    (
    SELECT id_bioguide, min(term_start) as first_term
    FROM legislators_terms
    GROUP BY 1 
    ) AS a
INNER JOIN legislators_terms AS b on a.id_bioguide = b.id_bioguide
LEFT JOIN date_dim AS c on c.date between b.term_start and b.term_end
and c.month_name = 'December' and c.day_of_month = 31;




-- coalesce returns the first non-null value in coalesce(x1, x2, x3...)
SELECT coalesce(date_part('year', age(c.date, a.first_term)), 0)  AS period 
count(distinct a.id_bioguide) as cohort_retained
FROM
(
    SELECT id_bioguide, min(term_start) as first_term
    FROM legislators_terms
    GROUP BY 1
) AS a
JOIN legislators_terms b on a.id_bioguide = b.id_bioguide
LEFT JOIN date_dim c on c.date between b.term_start and b.term_end
and c.month_name = 'December' and c.day_of_month = 31
GROUP BY 1;

-- Counts from legislator's term start (set as period = 0.0)
-- How many (succesive or otherwise) years they stayed in office.
-- E.g. elected in 1994 (period 0.0) with term till 1996, and reelected in
-- 2000-2002; misses office in 1997, 98, 99.
-- Then this legislator counts for periods: 0-2, misses, 3-5, counts for
-- periods  6-8.



SELECT first_year, period, cohort_retained,
       FIRST_VALUE(cohort_retained) OVER w AS cohort_size,
       ROUND(100.0 * cohort_retained / FIRST_VALUE(cohort_retained) OVER w, 2) AS pct_retained
FROM (
    SELECT date_part('year', a.first_term) AS first_year,
           COALESCE(date_part('year', age(c.date, a.first_term)), 0) AS period,
           COUNT(DISTINCT a.id_bioguide) AS cohort_retained
    FROM (
        SELECT id_bioguide, min(term_start) AS first_term
        FROM legislators_terms
        GROUP BY 1
        ) AS a
    INNER JOIN legislators_terms AS b ON b.id_bioguide = a.id_bioguide
    LEFT JOIN date_dim c ON c.date BETWEEN b.term_start AND b.term_end
        AND c.month_name = 'December' AND c.day_of_month = 31
    GROUP BY 1, 2
    ) AS t
WINDOW w AS (PARTITION BY first_year ORDER BY period)
ORDER BY 1, 2;




SELECT d.gender,
COALESCE(date_part('year', age(c.date, a.first_term)), 0) AS period,
COUNT(DISTINCT a.id_bioguide) AS cohort_retained
FROM (
    SELECT id_bioguide, MIN(term_start) AS first_term
    FROM legislators_terms
    GROUP BY 1
    ) AS a
INNER JOIN legislators_terms AS b ON b.id_bioguide = a.id_bioguide
LEFT JOIN date_dim c ON c.date BETWEEN b.term_start AND b.term_end
     AND c.month_name = 'December' AND c.day_of_month = 31
INNER JOIN legislators AS d ON d.id_bioguide = a.id_bioguide
GROUP BY 1, 2
ORDER BY 1, 2;





-- SURVIVORSHIP:


SELECT id_bioguide,
MIN(term_start) AS first_term,
MAX(term_end) AS last_term
FROM legislators_terms
GROUP BY 1
ORDER BY MAX(term_end) - MIN(term_start) DESC;



SELECT id_bioguide,
DATE_PART('century', MIN(term_Start)) AS first_century,
MIN(term_start) AS first_term,
MAX(term_start) AS last_term,
DATE_PART('year', AGE(MAX(term_start), MIN(term_start))) AS tenure
FROM legislators_terms
GROUP BY 1
ORDER BY 5 DESC;


-- 10 year survivorship:

SELECT t.first_century AS century,
COUNT(DISTINCT t.id_bioguide) AS cohort,
SUM(CASE WHEN t.tenure >= 10 THEN 1 ELSE 0 END) AS survivorship,
ROUND(100 * SUM(CASE WHEN t.tenure >= 10 THEN 1 ELSE 0 END) /
    COUNT(DISTINCT t.id_bioguide), 2) AS survivorship_pct
FROM (
    SELECT id_bioguide,
    DATE_PART('century', MIN(term_Start)) AS first_century,
    MIN(term_start) AS first_term,
    MAX(term_start) AS last_term,
    DATE_PART('year', AGE(MAX(term_start), MIN(term_start))) AS tenure
    FROM legislators_terms
    GROUP BY 1) AS t
GROUP BY 1
ORDER BY 1;



-- Survivorship rate by century and term number

SELECT t.first_century AS Century,
s.terms AS Terms,
COUNT(DISTINCT id_bioguide) AS cohort,
SUM(CASE WHEN s.terms <= t.term_num THEN 1 ELSE 0 END) AS survivors,
ROUND(100.0 * SUM(CASE WHEN s.terms <= t.term_num THEN 1 ELSE 0 END)
            / COUNT(DISTINCT id_bioguide), 2) AS survivorship_pct
FROM (
    SELECT id_bioguide,
    DATE_PART('century', MIN(term_Start)) AS first_century,
    MIN(term_start) AS first_term,
    MAX(term_start) AS last_term,
    COUNT(DISTINCT term_start) AS term_num
    FROM legislators_terms
    GROUP BY 1) AS t
CROSS JOIN (
    SELECT generate_series as terms
    FROM generate_series(1,20,1)) AS s
GROUP BY 1,2
ORDER BY 1,2;




-- RETURNSHIP:



-- Share of representatives who later also served in the Senate, by cohort century

SELECT aa.cohort_century, aa.reps, bb.rep_and_sen,
ROUND(100.0 * bb.rep_and_sen / aa.reps, 2) AS pct_rep_and_sen
FROM (
    SELECT DATE_PART('century', a.first_term) AS cohort_century,
    COUNT(a.id_bioguide) AS reps
    FROM (
        SELECT id_bioguide, MIN(term_start) AS first_term
        FROM legislators_terms
        WHERE term_type = 'rep'
        GROUP BY 1
        ) AS a
    GROUP BY 1
    ) AS aa
LEFT JOIN (
    SELECT DATE_PART('century', b.first_term) AS cohort_century,
    COUNT(DISTINCT b.id_bioguide) AS rep_and_sen
    FROM (
        SELECT id_bioguide, MIN(term_start) AS first_term
        FROM legislators_terms
        WHERE term_type = 'rep'
        GROUP BY 1
        ) AS b
    INNER JOIN legislators_terms AS c ON c.id_bioguide = b.id_bioguide
        AND c.term_type = 'sen' AND c.term_start > b.first_term
    GROUP BY 1
    ) AS bb ON bb.cohort_century = aa.cohort_century
ORDER BY 1;




-- Percentage of century of first election for legislators by year



SELECT f.date,
100 * SUM(CASE WHEN f.first_century = 18 THEN 1  ELSE 0 END) 
    / COUNT(*) AS pct_18,
100 * SUM(CASE WHEN f.first_century = 19 THEN 1  ELSE 0 END) 
    / COUNT(*) AS pct_19,
100 * SUM(CASE WHEN f.first_century = 20 THEN 1  ELSE 0 END) 
    / COUNT(*) AS pct_20,
100 * SUM(CASE WHEN f.first_century = 21 THEN 1  ELSE 0 END) 
    / COUNT(*) AS pct_21
FROM (
    SELECT l.id_bioguide, d.date, t.first_century
    FROM legislators_terms AS l
    INNER JOIN (
        SELECT id_bioguide,
        DATE_PART('century', MIN(term_start)) AS first_century
        FROM legislators_terms
        GROUP BY 1
        ) AS t ON t.id_bioguide = l.id_bioguide
    INNER JOIN date_dim d ON d.date BETWEEN l.term_start AND l.term_end
            AND d.month_name = 'December' AND d.day_of_month = 31
    GROUP BY 1,2,3
    ) AS f
GROUP BY 1
ORDER BY 1 DESC;





