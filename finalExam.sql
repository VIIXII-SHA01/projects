DROP DATABASE IF EXISTS CampusHealth_2311600038;
CREATE DATABASE CampusHealth_2311600038;

USE CampusHealth_2311600038;

CREATE TABLE students (
    student_id INT AUTO_INCREMENT PRIMARY KEY,
    full_name VARCHAR(50) NOT NULL,
    age INT NOT NULL,
    year_level ENUM('1st', '2nd', '3rd', '4th') NOT NULL,
    gender ENUM('Male', 'Female') NOT NULL,
    contact VARCHAR(50) NOT NULL
);
CREATE TABLE doctors (
    doctor_id INT AUTO_INCREMENT PRIMARY KEY,
    full_name VARCHAR(50) NOT NULL,
    age INT NOT NULL,
    gender ENUM('Male', 'Female') NOT NULL,
    contact VARCHAR(50) NOT NULL
);

CREATE TABLE patients(
    patient_id INT AUTO_INCREMENT PRIMARY KEY,
    student_id INT NOT NULL UNIQUE,
    full_name VARCHAR(50) NOT NULL,
    date_of_birth DATE NOT NULL,
    blood_type ENUM('A+', 'A-', 'B+', 'B-', 'AB+', 
    'AB-', 'O+', 'O-'),
    encrypted_ssn VARBINARY(255) NOT NULL,
    FOREIGN KEY (student_id) REFERENCES students(student_id) 
);

DELIMITER $$

CREATE TRIGGER trg_sync_patient_name
BEFORE INSERT ON patients
FOR EACH ROW
BEGIN
    DECLARE studentName VARCHAR(100);

    SELECT full_name INTO studentName
    FROM students
    WHERE student_id = NEW.student_id;

    IF studentName IS NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Student ID does not exist';
    END IF;

    SET NEW.full_name = studentName;

END $$


DELIMITER ;

CREATE TABLE medical_records(
    record_id INT AUTO_INCREMENT PRIMARY KEY,
    patient_id INT NOT NULL,
    visit_date DATE NOT NULL,
    diagnosis VARCHAR(255) NOT NULL,
    treatment VARCHAR(255) NOT NULL,
    doctor_id INT NOT NULL,
    sensitivity_level TINYINT UNSIGNED NOT NULL CHECK
    (sensitivity_level BETWEEN 1 AND 5),
    FOREIGN KEY (patient_id) REFERENCES patients(patient_id),
    FOREIGN KEY (doctor_id) REFERENCES doctors(doctor_id)
);

CREATE TABLE authorized_staff(
    staff_id INT PRIMARY KEY AUTO_INCREMENT,
    role VARCHAR(50) NOT NULL,
    department VARCHAR(50) NOT NULL,
    access_level TINYINT UNSIGNED NOT NULL CHECK (access_level BETWEEN 1 AND 10)
);

CREATE TABLE access_logs(
    log_id INT PRIMARY KEY AUTO_INCREMENT,
    staff_id INT NOT NULL,
    patient_id INT NOT NULL,
    access_time TIME NOT NULL,
    action_taken VARCHAR(50),
    FOREIGN KEY (staff_id) REFERENCES authorized_staff(staff_id),
    FOREIGN KEY (patient_id) REFERENCES patients(patient_id)
);

INSERT INTO students(full_name, age, year_level, gender, contact)
VALUES ('John Doe', 19, '1st', 'Male', '09123456789');

INSERT INTO patients(student_id, date_of_birth, blood_type, encrypted_ssn)
VALUES (
    1,
    '2005-03-12',
    'O+',
    AES_ENCRYPT('123-45-6789', 'my_secret_key_123')
);

INSERT INTO doctors(full_name, age, gender, contact)
VALUES ('Dr. Jane Smith', 40, 'Female', '09998887777');

INSERT INTO medical_records(patient_id, visit_date, diagnosis, treatment, doctor_id, sensitivity_level)
VALUES 
(1, '2025-01-10', 'Flu', 'Fluids + rest', 1, 1),
(1, '2025-02-14', 'Severe Anxiety', 'Therapy referral', 1, 5); 

CREATE OR REPLACE VIEW v_patient_non_sensitive AS
SELECT 
    p.patient_id,
    p.full_name,
    p.date_of_birth,
    p.blood_type,

    -- Hide SSN completely
    '[HIDDEN]' AS ssn,

    m.visit_date,
    CASE 
        WHEN m.sensitivity_level >= 4 THEN '[REDACTED]'
        ELSE m.diagnosis
    END AS diagnosis,

    m.treatment,
    m.sensitivity_level
FROM patients p
LEFT JOIN medical_records m ON p.patient_id = m.patient_id;


-- ============================================================
-- 7. USER ROLES & PERMISSIONS
-- ============================================================

-- Doctor Role
CREATE USER IF NOT EXISTS 'doctor_role'@'%' IDENTIFIED BY 'Doctor123!';
GRANT SELECT, INSERT ON CampusHealth_2311600038.medical_records TO 'doctor_role'@'%';

-- Nurse Role
CREATE USER IF NOT EXISTS 'nurse_role'@'%' IDENTIFIED BY 'Nurse123!';
GRANT SELECT ON CampusHealth_2311600038.medical_records TO 'nurse_role'@'%';
GRANT SELECT ON CampusHealth_2311600038.patients TO 'nurse_role'@'%';

-- Admin Role
CREATE USER IF NOT EXISTS 'admin_role'@'%' IDENTIFIED BY 'Admin123!';
GRANT ALL PRIVILEGES ON CampusHealth_2311600038.* TO 'admin_role'@'%';

-- Apply changes
FLUSH PRIVILEGES;

FLUSH PRIVILEGES;

ALTER USER 'root'@'localhost' IDENTIFIED BY '';
