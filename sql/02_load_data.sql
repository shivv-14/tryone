-- Load the clean CSV files (use this in the MySQL command line).
-- Start the client with:  mysql -u root --local-infile=1
-- If you move the project, change the folder path.
-- For phpMyAdmin, use 02b_load_data_phpmyadmin.sql instead.
USE insurance_db;

LOAD DATA LOCAL INFILE 'C:/Projects/insurance-dashboard/data/clean/dim_quarter.csv'
INTO TABLE dim_quarter
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY ''
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(quarter_id, quarter_end, quarter_label, financial_year, season);

LOAD DATA LOCAL INFILE 'C:/Projects/insurance-dashboard/data/clean/dim_class.csv'
INTO TABLE dim_class
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY ''
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(class_id, class_name, class_category, class_group);

LOAD DATA LOCAL INFILE 'C:/Projects/insurance-dashboard/data/clean/dim_state.csv'
INTO TABLE dim_state
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY ''
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(state_id, state_name, state_code);

LOAD DATA LOCAL INFILE 'C:/Projects/insurance-dashboard/data/clean/fact_national.csv'
INTO TABLE fact_national
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY ''
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(quarter_id, class_id, @revenue, @claims, @expense, @service_result)
SET revenue = NULLIF(@revenue, ''),
    claims = NULLIF(@claims, ''),
    expense = NULLIF(@expense, ''),
    service_result = NULLIF(@service_result, '');

LOAD DATA LOCAL INFILE 'C:/Projects/insurance-dashboard/data/clean/fact_state.csv'
INTO TABLE fact_state
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY ''
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(quarter_id, class_id, state_id, @revenue, @claims)
SET revenue = NULLIF(@revenue, ''),
    claims = NULLIF(@claims, '');
