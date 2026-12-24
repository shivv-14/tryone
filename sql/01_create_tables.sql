-- Project 1: star schema for the APRA insurance data (MariaDB / XAMPP)
CREATE DATABASE IF NOT EXISTS insurance_db CHARACTER SET utf8mb4;
USE insurance_db;

DROP TABLE IF EXISTS fact_state;
DROP TABLE IF EXISTS fact_national;
DROP TABLE IF EXISTS dim_state;
DROP TABLE IF EXISTS dim_class;
DROP TABLE IF EXISTS dim_quarter;

CREATE TABLE dim_quarter (
    quarter_id     INT PRIMARY KEY,
    quarter_end    DATE NOT NULL,
    quarter_label  VARCHAR(10) NOT NULL,
    financial_year VARCHAR(6) NOT NULL,
    season         VARCHAR(5) NOT NULL
);

CREATE TABLE dim_class (
    class_id       INT PRIMARY KEY,
    class_name     VARCHAR(50) NOT NULL,
    class_category VARCHAR(30) NOT NULL,
    class_group    VARCHAR(30) NOT NULL
);

CREATE TABLE dim_state (
    state_id   INT PRIMARY KEY,
    state_name VARCHAR(40) NOT NULL,
    state_code VARCHAR(3) NOT NULL
);

-- NULL in a fact table means APRA masked the value with *
-- National and state numbers are in separate tables so they are never added together
CREATE TABLE fact_national (
    quarter_id     INT NOT NULL,
    class_id       INT NOT NULL,
    revenue        BIGINT NULL,
    claims         BIGINT NULL,
    expense        BIGINT NULL,
    service_result BIGINT NULL,
    PRIMARY KEY (quarter_id, class_id),
    FOREIGN KEY (quarter_id) REFERENCES dim_quarter (quarter_id),
    FOREIGN KEY (class_id) REFERENCES dim_class (class_id)
);

CREATE TABLE fact_state (
    quarter_id INT NOT NULL,
    class_id   INT NOT NULL,
    state_id   INT NOT NULL,
    revenue    BIGINT NULL,
    claims     BIGINT NULL,
    PRIMARY KEY (quarter_id, class_id, state_id),
    FOREIGN KEY (quarter_id) REFERENCES dim_quarter (quarter_id),
    FOREIGN KEY (class_id) REFERENCES dim_class (class_id),
    FOREIGN KEY (state_id) REFERENCES dim_state (state_id)
);
