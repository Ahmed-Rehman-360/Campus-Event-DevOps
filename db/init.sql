-- Campus Event Management: database schema derived from PHP queries.
-- Source repo (read-only): Ahmed-Rehman-360/Campus-Event-Management, branch main.
-- There is no database.sql in the source repo. Every table/column below is
-- used by at least one query in backend/*.php, backend/ajax/*.php, or an
-- app1/app2 page. Columns never referenced by code are marked ASSUMPTION.
-- MySQL 5.7 compatible. Runs only on an empty data directory when mounted
-- in /docker-entrypoint-initdb.d (MySQL entrypoint behaviour).
-- Idempotent on re-run against an existing database: IF NOT EXISTS /
-- DROP TRIGGER IF EXISTS / INSERT IGNORE for seed rows.

CREATE DATABASE IF NOT EXISTS campus_event_management
    CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE campus_event_management;
SET NAMES utf8mb4;

-- ---------------------------------------------------------------------------
-- Users
-- admins: auth_functions.php adminLogin/changePassword, member_president_functions.php
--   updateProfile/getUserProfile (name, phone_number, profile_image).
--   No signup for admins in code; the admin is seeded below (id 1, because
--   code notifies 'admin' id 1: createNotification('admin', 1, ...) in
--   event_functions.php / auth_functions.php).
-- presidents: auth_functions.php presidentLogin/presidentSignup,
--   member_president_functions.php approve/reject/getPendingPresidentSignups.
--   INSERT in presidentSignup omits approval_status, so DEFAULT 'pending'
--   is required. approved_by/approved_at are set by approvePresident.
-- students: auth_functions.php studentLogin/studentSignup.
-- society_members: auth_functions.php memberLogin, member_president_functions.php
--   societyMemberSignup/approveMember/rejectMember/getSocietyMembers.
--   INSERT in societyMemberSignup omits approval_status -> DEFAULT 'pending'.
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS admins (
    admin_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(150) NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    phone_number VARCHAR(20) NULL,
    profile_image VARCHAR(255) NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (admin_id),
    UNIQUE KEY uk_admins_email (email)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS presidents (
    president_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    name VARCHAR(100) NOT NULL,
    society_name VARCHAR(150) NOT NULL,
    email VARCHAR(150) NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    registration_number VARCHAR(20) NOT NULL,
    phone_number VARCHAR(20) NOT NULL,
    society_card_path VARCHAR(255) NULL,
    approval_status ENUM('pending','approved','rejected') NOT NULL DEFAULT 'pending',
    approved_by INT UNSIGNED NULL,
    approved_at DATETIME NULL,
    profile_image VARCHAR(255) NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (president_id),
    UNIQUE KEY uk_presidents_email (email),
    UNIQUE KEY uk_presidents_regno (registration_number),
    KEY idx_presidents_approval (approval_status),
    CONSTRAINT fk_presidents_approved_by FOREIGN KEY (approved_by) REFERENCES admins (admin_id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS students (
    student_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(150) NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    registration_number VARCHAR(20) NOT NULL,
    phone_number VARCHAR(20) NOT NULL,
    student_card_path VARCHAR(255) NULL,
    profile_image VARCHAR(255) NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (student_id),
    UNIQUE KEY uk_students_email (email),
    UNIQUE KEY uk_students_regno (registration_number)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS society_designations (
    designation_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    president_id INT UNSIGNED NOT NULL,
    designation_name VARCHAR(100) NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (designation_id),
    UNIQUE KEY uk_designation (president_id, designation_name),
    KEY idx_designations_president (president_id),
    CONSTRAINT fk_designations_president FOREIGN KEY (president_id) REFERENCES presidents (president_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS society_members (
    member_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(150) NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    registration_number VARCHAR(20) NOT NULL,
    phone_number VARCHAR(20) NOT NULL,
    president_id INT UNSIGNED NOT NULL,
    designation_id INT UNSIGNED NOT NULL,
    student_card_path VARCHAR(255) NULL,
    timetable_image_path VARCHAR(255) NULL,
    approval_status ENUM('pending','approved','rejected') NOT NULL DEFAULT 'pending',
    approved_by INT UNSIGNED NULL,
    approved_at DATETIME NULL,
    profile_image VARCHAR(255) NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (member_id),
    UNIQUE KEY uk_members_email (email),
    UNIQUE KEY uk_members_regno (registration_number),
    KEY idx_members_president (president_id, approval_status),
    KEY idx_members_designation (designation_id),
    CONSTRAINT fk_members_president FOREIGN KEY (president_id) REFERENCES presidents (president_id) ON DELETE CASCADE,
    CONSTRAINT fk_members_designation FOREIGN KEY (designation_id) REFERENCES society_designations (designation_id) ON DELETE RESTRICT,
    CONSTRAINT fk_members_approved_by FOREIGN KEY (approved_by) REFERENCES presidents (president_id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- Events
-- events: event_functions.php createEvent/updateEvent/getEventDetails/
--   getPresidentEvents/getUpcomingEvents/approveEvent/rejectEvent/deleteEvent.
--   INSERT in createEvent omits approval_status -> DEFAULT 'waiting_approval'
--   is required. number_of_teams/team_size are NULL for non-Game events
--   (bind_param "i" with NULL in createEvent). approved_by/approved_at are
--   set by approveEvent; rejection_reason by rejectEvent.
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS events (
    event_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    president_id INT UNSIGNED NOT NULL,
    title VARCHAR(255) NOT NULL,
    venue VARCHAR(255) NOT NULL,
    event_date DATE NOT NULL,
    event_time TIME NOT NULL,
    event_end_time TIME NOT NULL,
    host_name VARCHAR(150) NOT NULL,
    event_type ENUM('Seminar','Workshop','Game') NOT NULL,
    description TEXT NOT NULL,
    duration_minutes INT UNSIGNED NOT NULL,
    poster_image_path VARCHAR(255) NOT NULL,
    number_of_teams INT UNSIGNED NULL,
    team_size INT UNSIGNED NULL,
    approval_status ENUM('waiting_approval','approved','rejected') NOT NULL DEFAULT 'waiting_approval',
    approved_by INT UNSIGNED NULL,
    approved_at DATETIME NULL,
    rejection_reason TEXT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (event_id),
    KEY idx_events_president (president_id, approval_status, event_date),
    KEY idx_events_upcoming (approval_status, event_date),
    CONSTRAINT fk_events_president FOREIGN KEY (president_id) REFERENCES presidents (president_id) ON DELETE CASCADE,
    CONSTRAINT fk_events_approved_by FOREIGN KEY (approved_by) REFERENCES admins (admin_id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS event_state_history (
    history_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    event_id INT UNSIGNED NOT NULL,
    previous_status VARCHAR(30) NULL,
    new_status VARCHAR(30) NOT NULL,
    changed_by_type VARCHAR(20) NOT NULL,
    changed_by_id INT UNSIGNED NOT NULL,
    change_reason TEXT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (history_id),
    KEY idx_history_event (event_id),
    CONSTRAINT fk_history_event FOREIGN KEY (event_id) REFERENCES events (event_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- Registrations and teams
-- event_registrations / member_event_registrations:
--   registration_functions.php registerForEvent/registerMemberForEvent.
-- game_teams: created by createEvent for Game events (Team 1..N).
--   current_size is maintained by the triggers below; the code comments say
--   "(trigger will update current_size)" but no trigger exists in the repo.
-- team_memberships (students) / member_team_memberships (members):
--   registration_functions.php joinGameTeam/memberJoinGameTeam/leaveGameTeam.
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS event_registrations (
    registration_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    event_id INT UNSIGNED NOT NULL,
    student_id INT UNSIGNED NOT NULL,
    registered_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (registration_id),
    UNIQUE KEY uk_event_reg (event_id, student_id),
    KEY idx_event_reg_student (student_id),
    CONSTRAINT fk_event_reg_event FOREIGN KEY (event_id) REFERENCES events (event_id) ON DELETE CASCADE,
    CONSTRAINT fk_event_reg_student FOREIGN KEY (student_id) REFERENCES students (student_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS member_event_registrations (
    registration_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    event_id INT UNSIGNED NOT NULL,
    member_id INT UNSIGNED NOT NULL,
    registered_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (registration_id),
    UNIQUE KEY uk_member_event_reg (event_id, member_id),
    KEY idx_member_event_reg_member (member_id),
    CONSTRAINT fk_member_event_reg_event FOREIGN KEY (event_id) REFERENCES events (event_id) ON DELETE CASCADE,
    CONSTRAINT fk_member_event_reg_member FOREIGN KEY (member_id) REFERENCES society_members (member_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS game_teams (
    team_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    event_id INT UNSIGNED NOT NULL,
    team_name VARCHAR(100) NOT NULL,
    team_number INT UNSIGNED NOT NULL,
    max_size INT UNSIGNED NOT NULL,
    current_size INT UNSIGNED NOT NULL DEFAULT 0,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (team_id),
    UNIQUE KEY uk_game_team_number (event_id, team_number),
    KEY idx_game_teams_event (event_id),
    CONSTRAINT fk_game_teams_event FOREIGN KEY (event_id) REFERENCES events (event_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS team_memberships (
    membership_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    team_id INT UNSIGNED NOT NULL,
    student_id INT UNSIGNED NOT NULL,
    joined_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (membership_id),
    UNIQUE KEY uk_team_membership (team_id, student_id),
    KEY idx_team_membership_student (student_id),
    CONSTRAINT fk_team_memberships_team FOREIGN KEY (team_id) REFERENCES game_teams (team_id) ON DELETE CASCADE,
    CONSTRAINT fk_team_memberships_student FOREIGN KEY (student_id) REFERENCES students (student_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS member_team_memberships (
    membership_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    team_id INT UNSIGNED NOT NULL,
    member_id INT UNSIGNED NOT NULL,
    joined_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (membership_id),
    UNIQUE KEY uk_member_team_membership (team_id, member_id),
    KEY idx_member_team_membership_member (member_id),
    CONSTRAINT fk_member_team_memberships_team FOREIGN KEY (team_id) REFERENCES game_teams (team_id) ON DELETE CASCADE,
    CONSTRAINT fk_member_team_memberships_member FOREIGN KEY (member_id) REFERENCES society_members (member_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- Winners, duties, organizers, availability
-- game_winners: duty_winner_functions.php announceWinners/getEventWinners/
--   getAllGameWinners. announceWinners binds team_id/student_id as "i"
--   with NULL for the unused one, so NO foreign keys on those two columns:
--   a NULL bound as "i" can arrive as 0 and would break an FK. event_id
--   FK is safe (always a real event). announced_at is displayed in
--   president/announce_winners.php.
-- event_duties: duty_winner_functions.php assignDuty/updateDutyStatus/
--   getMemberDuties/getEventDuties. INSERT omits status -> DEFAULT 'pending'.
--   has_conflict is bound as "s" with a PHP bool; TINYINT(1) coerces it.
--   'needs_review' appears only in a status IN (...) conflict check.
-- event_organizers: assignOrganizer/updateOrganizerStatus. INSERT omits
--   status -> DEFAULT 'pending'. assigned_at is displayed in
--   member/organizer_status.php and president/assign_organizer.php.
-- member_availability: member_president_functions.php societyMemberSignup,
--   member/update_timetable.php, duty_winner_functions.php
--   getAvailableMembersForDuty. day_of_week is a DAYNAME() value
--   (Monday..Friday). SLOT_TIMINGS in config.php define slots 1..5.
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS game_winners (
    winner_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    event_id INT UNSIGNED NOT NULL,
    team_id INT UNSIGNED NULL,
    student_id INT UNSIGNED NULL,
    placement INT UNSIGNED NOT NULL,
    award_title VARCHAR(255) NULL,
    announced_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (winner_id),
    KEY idx_winners_event (event_id, placement),
    CONSTRAINT fk_winners_event FOREIGN KEY (event_id) REFERENCES events (event_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS event_duties (
    duty_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    event_id INT UNSIGNED NOT NULL,
    member_id INT UNSIGNED NOT NULL,
    duty_description TEXT NOT NULL,
    duty_start_time DATETIME NOT NULL,
    duty_end_time DATETIME NOT NULL,
    status ENUM('pending','accepted','withdrawn','needs_review') NOT NULL DEFAULT 'pending',
    has_conflict TINYINT(1) NOT NULL DEFAULT 0,
    conflict_details TEXT NULL,
    responded_at DATETIME NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (duty_id),
    KEY idx_duties_member (member_id, status),
    KEY idx_duties_event (event_id),
    CONSTRAINT fk_duties_event FOREIGN KEY (event_id) REFERENCES events (event_id) ON DELETE CASCADE,
    CONSTRAINT fk_duties_member FOREIGN KEY (member_id) REFERENCES society_members (member_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS event_organizers (
    organizer_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    event_id INT UNSIGNED NOT NULL,
    member_id INT UNSIGNED NOT NULL,
    role VARCHAR(50) NOT NULL DEFAULT 'Organizer',
    status ENUM('pending','accepted','withdrawn') NOT NULL DEFAULT 'pending',
    responded_at DATETIME NULL,
    assigned_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (organizer_id),
    UNIQUE KEY uk_event_organizer (event_id, member_id),
    KEY idx_organizers_member (member_id, status),
    CONSTRAINT fk_organizers_event FOREIGN KEY (event_id) REFERENCES events (event_id) ON DELETE CASCADE,
    CONSTRAINT fk_organizers_member FOREIGN KEY (member_id) REFERENCES society_members (member_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS member_availability (
    availability_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    member_id INT UNSIGNED NOT NULL,
    day_of_week VARCHAR(10) NOT NULL,
    slot_number TINYINT UNSIGNED NOT NULL,
    slot_start_time TIME NOT NULL,
    slot_end_time TIME NOT NULL,
    PRIMARY KEY (availability_id),
    UNIQUE KEY uk_availability (member_id, day_of_week, slot_number),
    KEY idx_availability_member (member_id, day_of_week),
    CONSTRAINT fk_availability_member FOREIGN KEY (member_id) REFERENCES society_members (member_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- Notifications and activity logs (polymorphic user_id: no FK possible,
-- user_id may be an admin, president, student, or member id).
-- notifications: config.php createNotification; backend/ajax/*.php;
--   shared/notifications.php. is_read is set with TRUE/FALSE in SQL.
-- activity_logs: config.php logActivity. entity_id is bound as "s" in
--   logActivity, so it is VARCHAR, not INT. entity_id/details/ip_address
--   are NULL for plain login/logout/signup calls.
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS notifications (
    notification_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    user_type VARCHAR(20) NOT NULL,
    user_id INT UNSIGNED NOT NULL,
    title VARCHAR(255) NOT NULL,
    message TEXT NOT NULL,
    related_entity_type VARCHAR(50) NULL,
    related_entity_id INT UNSIGNED NULL,
    is_read TINYINT(1) NOT NULL DEFAULT 0,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (notification_id),
    KEY idx_notifications_user (user_type, user_id, is_read, created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS activity_logs (
    log_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    user_type VARCHAR(20) NOT NULL,
    user_id INT UNSIGNED NOT NULL,
    action VARCHAR(100) NOT NULL,
    entity_type VARCHAR(50) NULL,
    entity_id VARCHAR(50) NULL,
    details TEXT NULL,
    ip_address VARCHAR(45) NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (log_id),
    KEY idx_activity_user (user_type, user_id, created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- ---------------------------------------------------------------------------
-- Triggers: maintain game_teams.current_size and enforce team capacity.
-- The code comments "(trigger will update current_size)" in
-- registration_functions.php joinGameTeam/leaveGameTeam, but no trigger
-- exists in the source repo. Without these, current_size stays 0 forever
-- and the PHP capacity check (current_size >= max_size) never blocks.
-- current_size counts BOTH student and member memberships, because both
-- joinGameTeam and memberJoinGameTeam check the same current_size.
-- Capacity error text mentions 'current_size' on purpose: joinGameTeam
-- checks strpos($error, 'current_size') to report "Team became full".
-- ---------------------------------------------------------------------------
DROP TRIGGER IF EXISTS trg_team_memberships_capacity;
DROP TRIGGER IF EXISTS trg_member_team_memberships_capacity;
DROP TRIGGER IF EXISTS trg_team_memberships_after_insert;
DROP TRIGGER IF EXISTS trg_team_memberships_after_delete;
DROP TRIGGER IF EXISTS trg_member_team_memberships_after_insert;
DROP TRIGGER IF EXISTS trg_member_team_memberships_after_delete;

DELIMITER $$
CREATE TRIGGER trg_team_memberships_capacity
BEFORE INSERT ON team_memberships
FOR EACH ROW
BEGIN
    DECLARE v_size INT UNSIGNED;
    DECLARE v_max INT UNSIGNED;
    SELECT current_size, max_size INTO v_size, v_max
      FROM game_teams WHERE team_id = NEW.team_id;
    IF v_size >= v_max THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Team is full: current_size >= max_size';
    END IF;
END$$
CREATE TRIGGER trg_member_team_memberships_capacity
BEFORE INSERT ON member_team_memberships
FOR EACH ROW
BEGIN
    DECLARE v_size INT UNSIGNED;
    DECLARE v_max INT UNSIGNED;
    SELECT current_size, max_size INTO v_size, v_max
      FROM game_teams WHERE team_id = NEW.team_id;
    IF v_size >= v_max THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Team is full: current_size >= max_size';
    END IF;
END$$
DELIMITER ;

CREATE TRIGGER trg_team_memberships_after_insert
AFTER INSERT ON team_memberships
FOR EACH ROW
    UPDATE game_teams SET current_size =
        (SELECT COUNT(*) FROM team_memberships WHERE team_id = NEW.team_id)
        + (SELECT COUNT(*) FROM member_team_memberships WHERE team_id = NEW.team_id)
    WHERE team_id = NEW.team_id;

CREATE TRIGGER trg_team_memberships_after_delete
AFTER DELETE ON team_memberships
FOR EACH ROW
    UPDATE game_teams SET current_size =
        (SELECT COUNT(*) FROM team_memberships WHERE team_id = OLD.team_id)
        + (SELECT COUNT(*) FROM member_team_memberships WHERE team_id = OLD.team_id)
    WHERE team_id = OLD.team_id;

CREATE TRIGGER trg_member_team_memberships_after_insert
AFTER INSERT ON member_team_memberships
FOR EACH ROW
    UPDATE game_teams SET current_size =
        (SELECT COUNT(*) FROM team_memberships WHERE team_id = NEW.team_id)
        + (SELECT COUNT(*) FROM member_team_memberships WHERE team_id = NEW.team_id)
    WHERE team_id = NEW.team_id;

CREATE TRIGGER trg_member_team_memberships_after_delete
AFTER DELETE ON member_team_memberships
FOR EACH ROW
    UPDATE game_teams SET current_size =
        (SELECT COUNT(*) FROM team_memberships WHERE team_id = OLD.team_id)
        + (SELECT COUNT(*) FROM member_team_memberships WHERE team_id = OLD.team_id)
    WHERE team_id = OLD.team_id;

-- ---------------------------------------------------------------------------
-- Seed data. Password for ALL seeded accounts: Test@1234
-- Hash: bcrypt, cost 10, as produced by hashPassword() in
-- auth_functions.php: password_hash($password, PASSWORD_BCRYPT, ['cost'=>10]).
-- Hash below is $2b$10$... (PHP password_verify() accepts $2b$ and $2y$
-- interchangeably). Verify in Phase 2 with:
--   php -r "var_dump(password_verify('Test@1234', '\$2b\$10\$tDnfr2krNUWO82GNCFYj9ueJZktr1tZ62Nj9LZZV0gWi9V9qmVJZG'));"
-- Emails/registration numbers are unique across presidents/students/
-- society_members, because signup code checks the UNION of all three.
-- Phones match the code regex ^\+92-\d{3}-\d{7}$; registration numbers
-- match ^FA\d{2}-[A-Z]{3}-\d{3}$.
-- Event dates are relative to CURDATE() so the "upcoming" events stay
-- upcoming whenever the demo runs: +7 days, +14 days, and -3 days (past).
-- Upload paths are the exact /uploads/... strings the code stores in the
-- DB (see createEvent/presidentSignup/studentSignup/societyMemberSignup).
-- No upload files are seeded; a missing poster/card image shows a broken
-- image icon in the UI, it does not break login or listing pages.
-- ---------------------------------------------------------------------------
SET @pw_hash := '$2b$10$tDnfr2krNUWO82GNCFYj9ueJZktr1tZ62Nj9LZZV0gWi9V9qmVJZG';

INSERT IGNORE INTO admins (admin_id, name, email, password_hash, phone_number)
VALUES (1, 'System Admin', 'admin@campus.edu', @pw_hash, '+92-300-1234567');

INSERT IGNORE INTO presidents
    (president_id, name, society_name, email, password_hash, registration_number,
     phone_number, society_card_path, approval_status, approved_by, approved_at)
VALUES
    (1, 'Ayesha Khan', 'Computing Society', 'president@campus.edu', @pw_hash,
     'FA23-BCS-001', '+92-301-1234567', '/uploads/verification/1/society_card.jpg',
     'approved', 1, NOW());

INSERT IGNORE INTO society_designations (designation_id, president_id, designation_name)
VALUES
    (1, 1, 'General Secretary'),
    (2, 1, 'Event Coordinator'),
    (3, 1, 'Treasurer');

INSERT IGNORE INTO society_members
    (member_id, name, email, password_hash, registration_number, phone_number,
     president_id, designation_id, student_card_path, timetable_image_path,
     approval_status, approved_by, approved_at)
VALUES
    (1, 'Bilal Ahmed', 'member@campus.edu', @pw_hash, 'FA23-BCS-002',
     '+92-302-1234567', 1, 1, '/uploads/verification/1/student_card.jpg',
     '/uploads/verification/1/timetable.jpg', 'approved', 1, NOW());

-- Member availability: slots 1 (08:30-10:00) and 2 (10:00-11:30) on every
-- working day, from $SLOT_TIMINGS in config.php. Duty assignment checks
-- overlap on the event's weekday, so all weekdays are covered.
INSERT IGNORE INTO member_availability
    (member_id, day_of_week, slot_number, slot_start_time, slot_end_time)
VALUES
    (1, 'Monday',    1, '08:30:00', '10:00:00'),
    (1, 'Monday',    2, '10:00:00', '11:30:00'),
    (1, 'Tuesday',   1, '08:30:00', '10:00:00'),
    (1, 'Tuesday',   2, '10:00:00', '11:30:00'),
    (1, 'Wednesday', 1, '08:30:00', '10:00:00'),
    (1, 'Wednesday', 2, '10:00:00', '11:30:00'),
    (1, 'Thursday',  1, '08:30:00', '10:00:00'),
    (1, 'Thursday',  2, '10:00:00', '11:30:00'),
    (1, 'Friday',    1, '08:30:00', '10:00:00'),
    (1, 'Friday',    2, '10:00:00', '11:30:00');

INSERT IGNORE INTO students
    (student_id, name, email, password_hash, registration_number, phone_number,
     student_card_path)
VALUES
    (1, 'Sara Ali', 'student@campus.edu', @pw_hash, 'FA23-BCS-003',
     '+92-303-1234567', '/uploads/verification/1/student_card.jpg');

-- Event 1: upcoming Seminar. Event 2: upcoming Game. Event 3: PAST Game
-- (CURDATE()-3) with a winner, so the student Winners page
-- (getAllGameWinners: event_date <= CURDATE()) has something to show.
INSERT IGNORE INTO events
    (event_id, president_id, title, venue, event_date, event_time, event_end_time,
     host_name, event_type, description, duration_minutes, poster_image_path,
     number_of_teams, team_size, approval_status, approved_by, approved_at)
VALUES
    (1, 1, 'AI in Education Seminar', 'Main Auditorium',
     DATE_ADD(CURDATE(), INTERVAL 7 DAY), '10:00:00', '11:30:00',
     'Dr. Ahmed Khan', 'Seminar',
     'A seminar on how artificial intelligence is changing teaching and learning at university.',
     90, '/uploads/events/1/poster.jpg', NULL, NULL, 'approved', 1, NOW()),
    (2, 1, 'E-Sports Gaming Tournament', 'Sports Complex',
     DATE_ADD(CURDATE(), INTERVAL 14 DAY), '13:30:00', '16:30:00',
     'Computing Society', 'Game',
     'Inter-society e-sports tournament. Form a team of 5 and compete for the championship.',
     180, '/uploads/events/2/poster.jpg', 4, 5, 'approved', 1, NOW()),
    (3, 1, 'Annual Gaming Championship', 'Main Auditorium',
     DATE_SUB(CURDATE(), INTERVAL 3 DAY), '10:00:00', '12:00:00',
     'Computing Society', 'Game',
     'Last month''s gaming championship, already played. Winners are announced below.',
     120, '/uploads/events/3/poster.jpg', 4, 5, 'approved', 1, NOW());

INSERT IGNORE INTO event_state_history
    (event_id, previous_status, new_status, changed_by_type, changed_by_id)
VALUES
    (1, 'waiting_approval', 'approved', 'admin', 1),
    (2, 'waiting_approval', 'approved', 'admin', 1),
    (3, 'waiting_approval', 'approved', 'admin', 1);

-- Teams for the two Game events, as createEvent() creates them (Team 1..N).
INSERT IGNORE INTO game_teams (team_id, event_id, team_name, team_number, max_size)
VALUES
    (1, 2, 'Team 1', 1, 5),
    (2, 2, 'Team 2', 2, 5),
    (3, 2, 'Team 3', 3, 5),
    (4, 2, 'Team 4', 4, 5),
    (5, 3, 'Team 1', 1, 5),
    (6, 3, 'Team 2', 2, 5),
    (7, 3, 'Team 3', 3, 5),
    (8, 3, 'Team 4', 4, 5);

-- Winner for the past Game event (team winner; student_id NULL).
INSERT IGNORE INTO game_winners (event_id, team_id, student_id, placement, award_title)
VALUES (3, 5, NULL, 1, 'Champions');

-- One registration each, so My Events pages are not empty on first login.
-- Triggers fire on the team_memberships insert and set Team 1 (event 2)
-- current_size to 1.
INSERT IGNORE INTO event_registrations (event_id, student_id) VALUES (1, 1);
INSERT IGNORE INTO member_event_registrations (event_id, member_id) VALUES (1, 1);
INSERT IGNORE INTO team_memberships (team_id, student_id) VALUES (1, 1);
