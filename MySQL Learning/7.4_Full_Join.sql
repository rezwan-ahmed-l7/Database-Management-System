DROP DATABASE IF EXISTS University;
CREATE DATABASE University;
USE University;

CREATE TABLE Student(
	ID INT PRIMARY KEY,
    Name VARCHAR(50)
);

INSERT INTO Student(ID, Name)
VALUES
(102, 'Abir'),
(103, 'Badhon'),
(104, 'Fahim'),
(108, 'Rafi'),
(109, 'Sami');

CREATE TABLE Course(
	St_ID INT PRIMARY KEY,
    Course VARCHAR(50)
);

INSERT INTO Course(St_ID, Course)
VALUES
(101, 'CSE'),
(102, 'EEE'),
(103, 'English'),
(104, 'BBA'),
(105, 'IPE');

SELECT * FROM Student
INNER JOIN Course				-- Inner Join
ON Student.ID = Course.St_ID
UNION
SELECT * FROM Student
Right JOIN Course				-- Right Join
ON Student.ID = Course.St_ID;

