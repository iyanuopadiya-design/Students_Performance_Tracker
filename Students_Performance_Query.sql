show databases;
create database if not exists students_performance_analysis;
use students_performance_analysis;
show tables;
select * from students_performance;

-- pass rate bys subject 
SELECT
    course AS subject,
    COUNT(*)                                                   AS total_students,
    SUM(CASE WHEN passed = 'Yes' THEN 1 ELSE 0 END)            AS total_passed,
    ROUND(100.0 * SUM(CASE WHEN passed = 'Yes' THEN 1 ELSE 0 END)
          / COUNT(*), 2)                                       AS pass_rate_pct
FROM students_performance
GROUP BY course
ORDER BY pass_rate_pct ASC;

-- Average Score by School type and Gender
SELECT
    school_type,
    ROUND(AVG(CASE WHEN gender = 'Male'   THEN total_score END), 2) AS male_avg_score,
    ROUND(AVG(CASE WHEN gender = 'Female' THEN total_score END), 2) AS female_avg_score
FROM students_performance
GROUP BY school_type
ORDER BY school_type;

-- Schools with pass rate below 50% for Maths
SELECT
    school_id,
    COUNT(*)                                                   AS n_students,
    SUM(CASE WHEN passed = 'Yes' THEN 1 ELSE 0 END)            AS n_passed,
    ROUND(100.0 * SUM(CASE WHEN passed = 'Yes' THEN 1 ELSE 0 END)
          / COUNT(*), 2)                                       AS pass_rate_pct
FROM students_performance
WHERE course = 'Mathematics'
GROUP BY school_id
HAVING ROUND(100.0 * SUM(CASE WHEN passed = 'Yes' THEN 1 ELSE 0 END)
             / COUNT(*), 2) < 50
ORDER BY pass_rate_pct ASC;

-- Top 10 Schools by Overall Pass Rate
SELECT
    school_id,
    COUNT(*)                                                   AS n_students,
    ROUND(100.0 * SUM(CASE WHEN passed = 'Yes' THEN 1 ELSE 0 END)
          / COUNT(*), 2)                                       AS pass_rate_pct
FROM students_performance
GROUP BY school_id
ORDER BY pass_rate_pct DESC
LIMIT 10;

-- Subjects where female students outperform male students
SELECT
    course AS subject,
    ROUND(AVG(CASE WHEN gender = 'Female' THEN total_score END), 2) AS female_avg_score,
    ROUND(AVG(CASE WHEN gender = 'Male'   THEN total_score END), 2) AS male_avg_score
FROM students_performance
GROUP BY course
HAVING AVG(CASE WHEN gender = 'Female' THEN total_score END)
     > AVG(CASE WHEN gender = 'Male'   THEN total_score END)
ORDER BY (AVG(CASE WHEN gender = 'Female' THEN total_score END)
        - AVG(CASE WHEN gender = 'Male'   THEN total_score END)) DESC;

-- Attendance impact
SELECT
    CASE
        WHEN attendance_pct <= 40  THEN '0-40'
        WHEN attendance_pct <= 60  THEN '41-60'
        WHEN attendance_pct <= 80  THEN '61-80'
        WHEN attendance_pct <= 100 THEN '81-100'
    END AS attendance_bucket,
    COUNT(*)                    AS n_students,
    ROUND(AVG(total_score), 2)  AS avg_total_score
FROM students_performance
GROUP BY attendance_bucket
ORDER BY attendance_bucket;


-- Students who passed all subjects in a given academic year
SELECT
    student_id,
    COUNT(*)                                          AS n_subjects,
    SUM(CASE WHEN passed = 'Yes' THEN 1 ELSE 0 END)   AS n_passed
FROM students_performance
WHERE academic_year = '2023/2024'
GROUP BY student_id
HAVING SUM(CASE WHEN passed = 'No' THEN 1 ELSE 0 END) = 0
ORDER BY student_id;

-- LGA performance ranking using RANK()
SELECT
    lga,
    avg_score,
    RANK() OVER (ORDER BY avg_score DESC) AS lga_rank
FROM (
    SELECT lga, ROUND(AVG(total_score), 2) AS avg_score
    FROM students_performance
    GROUP BY lga
) AS lga_avg
ORDER BY lga_rank;

-- Improvement trend
SELECT
    course AS subject,
    ROUND(AVG(CASE WHEN academic_year = '2021/2022' THEN total_score END), 2) AS avg_first_year,
    ROUND(AVG(CASE WHEN academic_year = '2023/2024' THEN total_score END), 2) AS avg_last_year,
    ROUND(
        AVG(CASE WHEN academic_year = '2023/2024' THEN total_score END)
      - AVG(CASE WHEN academic_year = '2021/2022' THEN total_score END)
    , 2) AS change_in_avg_score
FROM students_performance
GROUP BY course
ORDER BY change_in_avg_score DESC;

-- CTE: Identify bottom 10% of students by average score
WITH student_avg AS (
    SELECT
        student_id,
        AVG(total_score) AS avg_score
    FROM students_performance
    GROUP BY student_id
),
ranked AS (
    SELECT
        student_id,
        avg_score,
        PERCENT_RANK() OVER (ORDER BY avg_score) AS pct_rank
    FROM student_avg
)
SELECT
    student_id,
    ROUND(avg_score, 2) AS avg_score
FROM ranked
WHERE pct_rank <= 0.10
ORDER BY avg_score ASC;