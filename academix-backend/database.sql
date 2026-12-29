CREATE DATABASE IF NOT EXISTS academix_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE academix_db;

-- 1. Utilisateurs & rôles (admin, teacher, student)
CREATE TABLE users (
  id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(120) NOT NULL,
  email VARCHAR(120) NOT NULL UNIQUE,
  password_hash VARCHAR(255) NOT NULL,
  role ENUM('admin', 'teacher', 'student') NOT NULL DEFAULT 'student',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 2. Enseignants
CREATE TABLE teachers (
  id INT AUTO_INCREMENT PRIMARY KEY,
  user_id INT NULL,
  full_name VARCHAR(120) NOT NULL,
  specialty VARCHAR(120) NOT NULL,
  phone VARCHAR(40),
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE SET NULL
);

-- 3. Étudiants
CREATE TABLE students (
  id INT AUTO_INCREMENT PRIMARY KEY,
  user_id INT NULL,
  matricule VARCHAR(50) NOT NULL UNIQUE,
  full_name VARCHAR(120) NOT NULL,
  promotion VARCHAR(80) NOT NULL,
  email VARCHAR(120),
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE SET NULL
);

-- 4. Cours
CREATE TABLE courses (
  id INT AUTO_INCREMENT PRIMARY KEY,
  code VARCHAR(30) NOT NULL UNIQUE,
  title VARCHAR(150) NOT NULL,
  promotion VARCHAR(80) NOT NULL,
  credits INT NOT NULL DEFAULT 4,
  cc_weight DECIMAL(3,2) NOT NULL DEFAULT 0.40,
  exam_weight DECIMAL(3,2) NOT NULL DEFAULT 0.60,
  teacher_id INT NULL,
  FOREIGN KEY (teacher_id) REFERENCES teachers(id) ON DELETE SET NULL
);

-- 5. Notes (CC et Examen sur 20)
CREATE TABLE grades (
  id INT AUTO_INCREMENT PRIMARY KEY,
  student_id INT NOT NULL,
  course_id INT NOT NULL,
  cc_score DECIMAL(4,2) NOT NULL DEFAULT 0.00,
  exam_score DECIMAL(4,2) NOT NULL DEFAULT 0.00,
  average_score DECIMAL(4,2) GENERATED ALWAYS AS ((cc_score * 0.40) + (exam_score * 0.60)) STORED,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_student_course (student_id, course_id),
  FOREIGN KEY (student_id) REFERENCES students(id) ON DELETE CASCADE,
  FOREIGN KEY (course_id) REFERENCES courses(id) ON DELETE CASCADE
);

-- Données de test (comptes de démonstration, mots de passe hachés avec bcrypt : voir README)
INSERT INTO users (name, email, password_hash, role) VALUES
('Administrateur', 'admin@academix.edu', '$2b$10$O9V0God1eovY7OnCI09TS.Oi7eGzSiEbTJc.LGlNFhT03kwuHKaYu', 'admin'),
('Dr. Marc Kazadi', 'marc@academix.edu', '$2b$10$4tme1.4wBvZpE4W.bhnSdue24BdsP8X8PZCiZUEhAgPP5ylMwvSoK', 'teacher'),
('Claire Mukendi', 'claire@academix.edu', '$2b$10$YtYH8fl6vsSXg72hWR0w2e8ta0FsAcDbbUFChEtH53hZ28ZxiRkZq', 'student');

INSERT INTO teachers (user_id, full_name, specialty, phone) VALUES
(2, 'Dr. Marc Kazadi', 'Génie Logiciel', '+243 990 000 001');

INSERT INTO students (user_id, matricule, full_name, promotion, email) VALUES
(3, 'ETU-2026-001', 'Claire Mukendi', 'L3 Informatique', 'claire@academix.edu'),
(NULL, 'ETU-2026-002', 'David Kabamba', 'L3 Informatique', 'david@academix.edu');

INSERT INTO courses (code, title, promotion, credits, teacher_id) VALUES
('INF-301', 'Génie Logiciel', 'L3 Informatique', 6, 1),
('INF-302', 'Bases de Données', 'L3 Informatique', 5, 1);

INSERT INTO grades (student_id, course_id, cc_score, exam_score) VALUES
(1, 1, 16.00, 15.00),
(1, 2, 14.00, 15.50),
(2, 1, 11.00, 12.00),
(2, 2, 10.00, 11.50);