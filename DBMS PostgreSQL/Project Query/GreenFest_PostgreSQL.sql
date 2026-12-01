CREATE DATABASE greenfest_baust
  WITH ENCODING = 'UTF8'
       TEMPLATE = template0;

\c greenfest_baust

CREATE EXTENSION IF NOT EXISTS pgcrypto;

CREATE SCHEMA IF NOT EXISTS greenfest;
SET search_path TO greenfest, public;

CREATE OR REPLACE FUNCTION greenfest.fn_touch_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
  NEW.updated_at := CURRENT_TIMESTAMP;
  RETURN NEW;
END;
$$;

CREATE TABLE greenfest.universities (
  university_id  VARCHAR(128) PRIMARY KEY,
  name           VARCHAR(140) NOT NULL CHECK (char_length(trim(name)) >= 2),
  short_name     VARCHAR(24)  NOT NULL CHECK (char_length(trim(short_name)) >= 2),
  location       VARCHAR(120) NOT NULL CHECK (char_length(trim(location)) >= 2),
  campus         VARCHAR(120) NOT NULL CHECK (char_length(trim(campus)) >= 2),
  is_active      BOOLEAN      NOT NULL DEFAULT TRUE,
  is_demo_seed   BOOLEAN      NOT NULL DEFAULT FALSE,
  dataset_id     VARCHAR(64),
  seed_version   INTEGER,
  created_at     TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at     TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE greenfest.users (
  uid                          VARCHAR(128) PRIMARY KEY CHECK (uid ~ '^[a-zA-Z0-9_-]+$'),
  full_name                    VARCHAR(100) NOT NULL CHECK (char_length(trim(full_name)) >= 2),
  email                        VARCHAR(160) NOT NULL UNIQUE,
  phone                        VARCHAR(32),
  university_id                VARCHAR(128) NOT NULL REFERENCES greenfest.universities(university_id) ON UPDATE CASCADE ON DELETE RESTRICT,
  department                   VARCHAR(80)  NOT NULL CHECK (char_length(trim(department)) >= 1),
  student_id                   VARCHAR(40),
  profile_photo_url            VARCHAR(500),
  account_status               VARCHAR(24)  NOT NULL DEFAULT 'pending_verification'
                               CHECK (account_status IN ('active', 'suspended', 'pending_verification')),
  email_verified               BOOLEAN      NOT NULL DEFAULT FALSE,
  total_points                 INTEGER      NOT NULL DEFAULT 0 CHECK (total_points >= 0),
  total_verified_weight        NUMERIC(10,2) NOT NULL DEFAULT 0.00 CHECK (total_verified_weight >= 0),
  approved_contributions_count INTEGER      NOT NULL DEFAULT 0 CHECK (approved_contributions_count >= 0),
  points_updated_at            TIMESTAMPTZ,
  last_claim_id                VARCHAR(128),
  team_id                      VARCHAR(128),
  is_deleted                   BOOLEAN      NOT NULL DEFAULT FALSE,
  is_demo_seed                 BOOLEAN      NOT NULL DEFAULT FALSE,
  dataset_id                   VARCHAR(64),
  seed_version                 INTEGER,
  created_at                   TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at                   TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE greenfest.user_role_profiles (
  uid          VARCHAR(128) PRIMARY KEY REFERENCES greenfest.users(uid) ON DELETE CASCADE,
  assigned_by  VARCHAR(128) NOT NULL REFERENCES greenfest.users(uid) ON DELETE RESTRICT,
  updated_at   TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE greenfest.user_roles (
  uid         VARCHAR(128) NOT NULL REFERENCES greenfest.user_role_profiles(uid) ON DELETE CASCADE,
  role_name   VARCHAR(24)  NOT NULL CHECK (role_name IN ('participant', 'cleaner', 'volunteer', 'waste_manager', 'admin', 'super_admin')),
  granted_at  TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (uid, role_name)
);

CREATE TABLE greenfest.teams (
  team_id                      VARCHAR(128) PRIMARY KEY,
  name                         VARCHAR(80)  NOT NULL CHECK (char_length(trim(name)) >= 2),
  description                  VARCHAR(400),
  university_id                VARCHAR(128) NOT NULL REFERENCES greenfest.universities(university_id) ON DELETE RESTRICT,
  leader_uid                   VARCHAR(128) NOT NULL REFERENCES greenfest.users(uid) ON DELETE RESTRICT,
  total_verified_weight        NUMERIC(10,2) NOT NULL DEFAULT 0.00 CHECK (total_verified_weight >= 0),
  total_points                 INTEGER      NOT NULL DEFAULT 0 CHECK (total_points >= 0),
  approved_contributions_count INTEGER      NOT NULL DEFAULT 0 CHECK (approved_contributions_count >= 0),
  is_deleted                   BOOLEAN      NOT NULL DEFAULT FALSE,
  is_demo_seed                 BOOLEAN      NOT NULL DEFAULT FALSE,
  dataset_id                   VARCHAR(64),
  seed_version                 INTEGER,
  created_at                   TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at                   TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP
);

ALTER TABLE greenfest.users
  ADD CONSTRAINT fk_users_team
  FOREIGN KEY (team_id) REFERENCES greenfest.teams(team_id) ON DELETE SET NULL;

CREATE TABLE greenfest.team_members (
  team_id    VARCHAR(128) NOT NULL REFERENCES greenfest.teams(team_id) ON DELETE CASCADE,
  member_uid VARCHAR(128) NOT NULL REFERENCES greenfest.users(uid) ON DELETE CASCADE,
  joined_at  TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (team_id, member_uid)
);

CREATE TABLE greenfest.campus_zones (
  zone_id                VARCHAR(128) PRIMARY KEY,
  zone_code              VARCHAR(32)  NOT NULL UNIQUE CHECK (char_length(trim(zone_code)) >= 1),
  name                   VARCHAR(120) NOT NULL CHECK (char_length(trim(name)) >= 2),
  name_bn                VARCHAR(140),
  description            VARCHAR(400),
  description_bn         VARCHAR(440),
  has_floors             BOOLEAN      NOT NULL DEFAULT FALSE,
  latitude               NUMERIC(9,6),
  longitude              NUMERIC(9,6),
  is_approximate_coords  BOOLEAN      NOT NULL DEFAULT TRUE,
  proposed_cleaner_slots INTEGER      NOT NULL DEFAULT 1 CHECK (proposed_cleaner_slots >= 0),
  active                 BOOLEAN      NOT NULL DEFAULT TRUE,
  created_by             VARCHAR(128) NOT NULL REFERENCES greenfest.users(uid) ON DELETE RESTRICT,
  updated_by             VARCHAR(128) NOT NULL REFERENCES greenfest.users(uid) ON DELETE RESTRICT,
  created_at             TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at             TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE greenfest.campus_buildings (
  building_id           VARCHAR(128) PRIMARY KEY,
  building_code         VARCHAR(32)  NOT NULL UNIQUE CHECK (char_length(trim(building_code)) >= 1),
  name                  VARCHAR(120) NOT NULL CHECK (char_length(trim(name)) >= 2),
  name_bn               VARCHAR(140),
  zone_id               VARCHAR(128) NOT NULL REFERENCES greenfest.campus_zones(zone_id) ON DELETE RESTRICT,
  floor_count           SMALLINT     NOT NULL DEFAULT 1 CHECK (floor_count >= 0),
  description           VARCHAR(400),
  latitude              NUMERIC(9,6),
  longitude             NUMERIC(9,6),
  is_approximate_coords BOOLEAN      NOT NULL DEFAULT TRUE,
  active                BOOLEAN      NOT NULL DEFAULT TRUE,
  created_by            VARCHAR(128) NOT NULL REFERENCES greenfest.users(uid) ON DELETE RESTRICT,
  updated_by            VARCHAR(128) NOT NULL REFERENCES greenfest.users(uid) ON DELETE RESTRICT,
  created_at            TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at            TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE greenfest.campus_floors (
  floor_id     VARCHAR(128) PRIMARY KEY,
  floor_code   VARCHAR(24)  NOT NULL CHECK (char_length(trim(floor_code)) >= 1),
  floor_number SMALLINT     NOT NULL CHECK (floor_number >= 0),
  name         VARCHAR(100) NOT NULL CHECK (char_length(trim(name)) >= 2),
  name_bn      VARCHAR(120),
  zone_id      VARCHAR(128) NOT NULL REFERENCES greenfest.campus_zones(zone_id) ON DELETE RESTRICT,
  building_id  VARCHAR(128) NOT NULL REFERENCES greenfest.campus_buildings(building_id) ON DELETE RESTRICT,
  active       BOOLEAN      NOT NULL DEFAULT TRUE,
  created_by   VARCHAR(128) NOT NULL REFERENCES greenfest.users(uid) ON DELETE RESTRICT,
  updated_by   VARCHAR(128) NOT NULL REFERENCES greenfest.users(uid) ON DELETE RESTRICT,
  created_at   TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at   TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE (building_id, floor_code),
  UNIQUE (building_id, floor_number)
);

CREATE TABLE greenfest.campus_areas (
  area_id     VARCHAR(128) PRIMARY KEY,
  area_code   VARCHAR(32)  NOT NULL UNIQUE CHECK (char_length(trim(area_code)) >= 1),
  name        VARCHAR(120) NOT NULL CHECK (char_length(trim(name)) >= 2),
  name_bn     VARCHAR(140),
  zone_id     VARCHAR(128) NOT NULL REFERENCES greenfest.campus_zones(zone_id) ON DELETE RESTRICT,
  building_id VARCHAR(128) REFERENCES greenfest.campus_buildings(building_id) ON DELETE SET NULL,
  floor_id    VARCHAR(128) REFERENCES greenfest.campus_floors(floor_id) ON DELETE SET NULL,
  description VARCHAR(400),
  active      BOOLEAN      NOT NULL DEFAULT TRUE,
  created_by  VARCHAR(128) NOT NULL REFERENCES greenfest.users(uid) ON DELETE RESTRICT,
  updated_by  VARCHAR(128) NOT NULL REFERENCES greenfest.users(uid) ON DELETE RESTRICT,
  created_at  TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at  TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE greenfest.campus_waste_categories (
  waste_category_id VARCHAR(128) PRIMARY KEY,
  code              VARCHAR(32)  NOT NULL UNIQUE
                    CHECK (code IN ('organic_compostable', 'recyclable', 'non_recyclable')),
  name              VARCHAR(100) NOT NULL CHECK (char_length(trim(name)) >= 2),
  name_bn           VARCHAR(120),
  description       VARCHAR(400),
  description_bn    VARCHAR(440),
  examples          VARCHAR(400),
  examples_bn       VARCHAR(440),
  handling_note     VARCHAR(400),
  handling_note_bn  VARCHAR(440),
  sort_order        SMALLINT     NOT NULL DEFAULT 1,
  active            BOOLEAN      NOT NULL DEFAULT TRUE,
  created_by        VARCHAR(128) NOT NULL REFERENCES greenfest.users(uid) ON DELETE RESTRICT,
  updated_by        VARCHAR(128) NOT NULL REFERENCES greenfest.users(uid) ON DELETE RESTRICT,
  created_at        TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at        TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE greenfest.dustbins (
  bin_id                  VARCHAR(128) PRIMARY KEY,
  bin_code                VARCHAR(40)  NOT NULL UNIQUE CHECK (char_length(trim(bin_code)) >= 2),
  zone_id                 VARCHAR(128) NOT NULL REFERENCES greenfest.campus_zones(zone_id) ON DELETE RESTRICT,
  building_id             VARCHAR(128) REFERENCES greenfest.campus_buildings(building_id) ON DELETE SET NULL,
  floor_id                VARCHAR(128) REFERENCES greenfest.campus_floors(floor_id) ON DELETE SET NULL,
  area_id                 VARCHAR(128) REFERENCES greenfest.campus_areas(area_id) ON DELETE SET NULL,
  location_description    VARCHAR(200) NOT NULL CHECK (char_length(trim(location_description)) >= 2),
  location_description_bn VARCHAR(220),
  compartment_mode        VARCHAR(16)  NOT NULL CHECK (compartment_mode IN ('single', 'multi')),
  status                  VARCHAR(24)  NOT NULL DEFAULT 'active'
                          CHECK (status IN ('active', 'damaged', 'missing', 'under_maintenance', 'inactive')),
  active                  BOOLEAN      NOT NULL DEFAULT TRUE,
  notes                   VARCHAR(300),
  created_by              VARCHAR(128) NOT NULL REFERENCES greenfest.users(uid) ON DELETE RESTRICT,
  updated_by              VARCHAR(128) NOT NULL REFERENCES greenfest.users(uid) ON DELETE RESTRICT,
  created_at              TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at              TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE greenfest.dustbin_compartments (
  bin_id              VARCHAR(128) NOT NULL REFERENCES greenfest.dustbins(bin_id) ON DELETE CASCADE,
  compartment_code    VARCHAR(32)  NOT NULL,
  label               VARCHAR(100) NOT NULL,
  label_bn            VARCHAR(120),
  waste_category_code VARCHAR(32)  NOT NULL REFERENCES greenfest.campus_waste_categories(code) ON UPDATE CASCADE ON DELETE RESTRICT,
  PRIMARY KEY (bin_id, compartment_code)
);

CREATE TABLE greenfest.campus_system_settings (
  setting_id                             VARCHAR(128) PRIMARY KEY DEFAULT 'campus',
  campus_name                            VARCHAR(140) NOT NULL CHECK (char_length(trim(campus_name)) >= 2),
  default_collection_point               VARCHAR(140) NOT NULL CHECK (char_length(trim(default_collection_point)) >= 2),
  normal_tasks_require_verification      BOOLEAN      NOT NULL DEFAULT FALSE,
  maintenance_tasks_require_verification BOOLEAN      NOT NULL DEFAULT TRUE,
  allow_anonymous_issue_reports          BOOLEAN      NOT NULL DEFAULT TRUE,
  campus_initialized                     BOOLEAN      NOT NULL DEFAULT FALSE,
  initialized_at                         TIMESTAMPTZ,
  updated_by                             VARCHAR(128) NOT NULL REFERENCES greenfest.users(uid) ON DELETE RESTRICT,
  updated_at                             TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE greenfest.stations (
  station_id          VARCHAR(128) PRIMARY KEY,
  name                VARCHAR(100) NOT NULL CHECK (char_length(trim(name)) >= 2),
  code                VARCHAR(24)  NOT NULL UNIQUE CHECK (char_length(trim(code)) >= 2),
  university_id       VARCHAR(128) NOT NULL REFERENCES greenfest.universities(university_id) ON DELETE RESTRICT,
  location_name       VARCHAR(140) NOT NULL CHECK (char_length(trim(location_name)) >= 2),
  latitude            NUMERIC(9,6) NOT NULL,
  longitude           NUMERIC(9,6) NOT NULL,
  operating_status    VARCHAR(20)  NOT NULL DEFAULT 'open'
                      CHECK (operating_status IN ('open', 'busy', 'maintenance', 'closed')),
  is_demo_coordinates BOOLEAN      NOT NULL DEFAULT FALSE,
  is_deleted          BOOLEAN      NOT NULL DEFAULT FALSE,
  is_demo_seed        BOOLEAN      NOT NULL DEFAULT FALSE,
  dataset_id          VARCHAR(64),
  seed_version        INTEGER,
  created_at          TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at          TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE greenfest.station_accepted_categories (
  station_id     VARCHAR(128) NOT NULL REFERENCES greenfest.stations(station_id) ON DELETE CASCADE,
  waste_category VARCHAR(24)  NOT NULL
                 CHECK (waste_category IN ('Plastic', 'Paper', 'Metal', 'Glass', 'Organic', 'E-waste', 'Other')),
  PRIMARY KEY (station_id, waste_category)
);

CREATE TABLE greenfest.station_assigned_volunteers (
  station_id    VARCHAR(128) NOT NULL REFERENCES greenfest.stations(station_id) ON DELETE CASCADE,
  volunteer_uid VARCHAR(128) NOT NULL REFERENCES greenfest.users(uid) ON DELETE CASCADE,
  PRIMARY KEY (station_id, volunteer_uid)
);

CREATE TABLE greenfest.user_role_stations (
  uid        VARCHAR(128) NOT NULL REFERENCES greenfest.user_role_profiles(uid) ON DELETE CASCADE,
  station_id VARCHAR(128) NOT NULL REFERENCES greenfest.stations(station_id) ON DELETE CASCADE,
  PRIMARY KEY (uid, station_id)
);

CREATE TABLE greenfest.user_role_zones (
  uid     VARCHAR(128) NOT NULL REFERENCES greenfest.user_role_profiles(uid) ON DELETE CASCADE,
  zone_id VARCHAR(128) NOT NULL REFERENCES greenfest.campus_zones(zone_id) ON DELETE CASCADE,
  PRIMARY KEY (uid, zone_id)
);

CREATE TABLE greenfest.volunteer_applications (
  volunteer_id         VARCHAR(128) PRIMARY KEY,
  uid                  VARCHAR(128) NOT NULL UNIQUE REFERENCES greenfest.users(uid) ON DELETE RESTRICT,
  display_name         VARCHAR(100) NOT NULL CHECK (char_length(trim(display_name)) >= 2),
  email                VARCHAR(160),
  university_id        VARCHAR(128) NOT NULL REFERENCES greenfest.universities(university_id) ON DELETE RESTRICT,
  department           VARCHAR(80),
  student_id           VARCHAR(40),
  phone                VARCHAR(32),
  motivation           VARCHAR(500),
  preferred_station_id VARCHAR(128),
  volunteer_status     VARCHAR(16)  NOT NULL DEFAULT 'pending'
                       CHECK (volunteer_status IN ('pending', 'approved', 'rejected', 'suspended')),
  availability         VARCHAR(160) NOT NULL DEFAULT 'Flexible fest schedule',
  reviewed_by          VARCHAR(128) REFERENCES greenfest.users(uid) ON DELETE SET NULL,
  reviewed_by_name     VARCHAR(100),
  reviewed_at          TIMESTAMPTZ,
  rejection_reason     VARCHAR(400),
  is_deleted           BOOLEAN      NOT NULL DEFAULT FALSE,
  is_demo_seed         BOOLEAN      NOT NULL DEFAULT FALSE,
  dataset_id           VARCHAR(64),
  seed_version         INTEGER,
  created_at           TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at           TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE greenfest.volunteer_review_history (
  review_event_id           BIGSERIAL    PRIMARY KEY,
  volunteer_id              VARCHAR(128) NOT NULL REFERENCES greenfest.volunteer_applications(volunteer_id) ON DELETE CASCADE,
  decision                  VARCHAR(16)  NOT NULL CHECK (decision IN ('applied', 'reapplied', 'approved', 'rejected', 'suspended')),
  reviewed_by               VARCHAR(128) NOT NULL REFERENCES greenfest.users(uid) ON DELETE RESTRICT,
  reviewed_by_name          VARCHAR(100) NOT NULL,
  reason                    VARCHAR(500),
  previous_rejection_reason VARCHAR(400),
  assigned_station_ids_snap JSONB,
  event_timestamp           TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE greenfest.volunteer_assigned_stations (
  volunteer_id VARCHAR(128) NOT NULL REFERENCES greenfest.volunteer_applications(volunteer_id) ON DELETE CASCADE,
  station_id   VARCHAR(128) NOT NULL REFERENCES greenfest.stations(station_id) ON DELETE CASCADE,
  PRIMARY KEY (volunteer_id, station_id)
);

CREATE TABLE greenfest.volunteer_assigned_zones (
  volunteer_id VARCHAR(128) NOT NULL REFERENCES greenfest.volunteer_applications(volunteer_id) ON DELETE CASCADE,
  zone_id      VARCHAR(128) NOT NULL REFERENCES greenfest.campus_zones(zone_id) ON DELETE CASCADE,
  PRIMARY KEY (volunteer_id, zone_id)
);

CREATE TABLE greenfest.cleaner_assignments (
  assignment_id                VARCHAR(128) PRIMARY KEY,
  slot_label                   VARCHAR(140),
  cleaner_uid                  VARCHAR(128) REFERENCES greenfest.users(uid) ON DELETE SET NULL,
  cleaner_name_snapshot        VARCHAR(100),
  zone_id                      VARCHAR(128) NOT NULL REFERENCES greenfest.campus_zones(zone_id) ON DELETE RESTRICT,
  building_id                  VARCHAR(128) REFERENCES greenfest.campus_buildings(building_id) ON DELETE SET NULL,
  assignment_type              VARCHAR(36)  NOT NULL
                               CHECK (assignment_type IN ('primary_zone', 'floor_assignment', 'temporary_duty', 'collection_verification_duty')),
  collection_verification_duty BOOLEAN      NOT NULL DEFAULT FALSE,
  active                       BOOLEAN      NOT NULL DEFAULT TRUE,
  start_date                   DATE         NOT NULL,
  end_date                     DATE,
  notes                        VARCHAR(300),
  created_by                   VARCHAR(128) NOT NULL REFERENCES greenfest.users(uid) ON DELETE RESTRICT,
  updated_by                   VARCHAR(128) NOT NULL REFERENCES greenfest.users(uid) ON DELETE RESTRICT,
  created_at                   TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at                   TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CHECK (end_date IS NULL OR end_date >= start_date)
);

CREATE TABLE greenfest.cleaner_assignment_floors (
  assignment_id VARCHAR(128) NOT NULL REFERENCES greenfest.cleaner_assignments(assignment_id) ON DELETE CASCADE,
  floor_id      VARCHAR(128) NOT NULL REFERENCES greenfest.campus_floors(floor_id) ON DELETE CASCADE,
  PRIMARY KEY (assignment_id, floor_id)
);

CREATE TABLE greenfest.cleaner_assignment_areas (
  assignment_id VARCHAR(128) NOT NULL REFERENCES greenfest.cleaner_assignments(assignment_id) ON DELETE CASCADE,
  area_id       VARCHAR(128) NOT NULL REFERENCES greenfest.campus_areas(area_id) ON DELETE CASCADE,
  PRIMARY KEY (assignment_id, area_id)
);

CREATE TABLE greenfest.cleaning_schedules (
  schedule_id             VARCHAR(128) PRIMARY KEY,
  code                    VARCHAR(40)  NOT NULL UNIQUE CHECK (char_length(trim(code)) >= 2),
  name                    VARCHAR(120) NOT NULL CHECK (char_length(trim(name)) >= 2),
  name_bn                 VARCHAR(140),
  round_type              VARCHAR(16)  NOT NULL CHECK (round_type IN ('morning', 'midday', 'afternoon', 'custom')),
  description             VARCHAR(400),
  description_bn          VARCHAR(440),
  start_time              TIME         NOT NULL,
  due_time                TIME         NOT NULL,
  includes_floor_sweeping BOOLEAN      NOT NULL DEFAULT FALSE,
  start_date              DATE,
  end_date                DATE,
  requires_verification   BOOLEAN      NOT NULL DEFAULT FALSE,
  active                  BOOLEAN      NOT NULL DEFAULT TRUE,
  created_by              VARCHAR(128) NOT NULL REFERENCES greenfest.users(uid) ON DELETE RESTRICT,
  updated_by              VARCHAR(128) NOT NULL REFERENCES greenfest.users(uid) ON DELETE RESTRICT,
  created_at              TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at              TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE greenfest.cleaning_schedule_zones (
  schedule_id VARCHAR(128) NOT NULL REFERENCES greenfest.cleaning_schedules(schedule_id) ON DELETE CASCADE,
  zone_id     VARCHAR(128) NOT NULL REFERENCES greenfest.campus_zones(zone_id) ON DELETE CASCADE,
  PRIMARY KEY (schedule_id, zone_id)
);

CREATE TABLE greenfest.cleaning_schedule_days (
  schedule_id VARCHAR(128) NOT NULL REFERENCES greenfest.cleaning_schedules(schedule_id) ON DELETE CASCADE,
  day_of_week SMALLINT     NOT NULL CHECK (day_of_week BETWEEN 0 AND 6),
  PRIMARY KEY (schedule_id, day_of_week)
);

CREATE TABLE greenfest.cleaning_schedule_checklist_templates (
  schedule_id VARCHAR(128) NOT NULL REFERENCES greenfest.cleaning_schedules(schedule_id) ON DELETE CASCADE,
  step_order  SMALLINT     NOT NULL CHECK (step_order >= 1),
  label       VARCHAR(240) NOT NULL,
  label_bn    VARCHAR(260),
  PRIMARY KEY (schedule_id, step_order)
);

CREATE TABLE greenfest.cleaning_tasks (
  task_id                 VARCHAR(128) PRIMARY KEY,
  title                   VARCHAR(160) NOT NULL CHECK (char_length(trim(title)) >= 2),
  title_bn                VARCHAR(180),
  description             VARCHAR(500),
  task_category           VARCHAR(32)  NOT NULL
                          CHECK (task_category IN (
                            'morning_cleaning', 'midday_cleaning', 'afternoon_cleaning',
                            'bin_cleaning', 'floor_sweeping', 'litter_collection',
                            'waste_transfer', 'maintenance', 'garden_maintenance',
                            'lawn_maintenance', 'tree_trimming', 'inspection', 'other'
                          )),
  round_type              VARCHAR(16)  CHECK (round_type IN ('morning', 'midday', 'afternoon', 'custom')),
  includes_floor_sweeping BOOLEAN      NOT NULL DEFAULT FALSE,
  zone_id                 VARCHAR(128) NOT NULL REFERENCES greenfest.campus_zones(zone_id) ON DELETE RESTRICT,
  building_id             VARCHAR(128) REFERENCES greenfest.campus_buildings(building_id) ON DELETE SET NULL,
  assigned_cleaner_uid    VARCHAR(128) NOT NULL REFERENCES greenfest.users(uid) ON DELETE RESTRICT,
  assigned_cleaner_name   VARCHAR(100),
  schedule_id             VARCHAR(128) REFERENCES greenfest.cleaning_schedules(schedule_id) ON DELETE SET NULL,
  task_date               DATE         NOT NULL,
  start_time              TIME         NOT NULL,
  due_time                TIME         NOT NULL,
  priority                VARCHAR(12)  NOT NULL DEFAULT 'medium'
                          CHECK (priority IN ('low', 'medium', 'high', 'urgent')),
  status                  VARCHAR(32)  NOT NULL DEFAULT 'assigned'
                          CHECK (status IN (
                            'scheduled', 'assigned', 'in_progress', 'completed',
                            'verified', 'rejected_for_correction', 'cancelled'
                          )),
  requires_verification   BOOLEAN      NOT NULL DEFAULT FALSE,
  completion_notes        VARCHAR(500),
  cancellation_reason     VARCHAR(300),
  verification_notes      VARCHAR(400),
  verification_status     VARCHAR(16)  CHECK (verification_status IN ('pending', 'verified', 'rejected')),
  created_by              VARCHAR(128) NOT NULL REFERENCES greenfest.users(uid) ON DELETE RESTRICT,
  completed_by            VARCHAR(128) REFERENCES greenfest.users(uid) ON DELETE SET NULL,
  verified_by             VARCHAR(128) REFERENCES greenfest.users(uid) ON DELETE SET NULL,
  started_at              TIMESTAMPTZ,
  completed_at            TIMESTAMPTZ,
  verified_at             TIMESTAMPTZ,
  created_at              TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at              TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE greenfest.cleaning_task_floors (
  task_id  VARCHAR(128) NOT NULL REFERENCES greenfest.cleaning_tasks(task_id) ON DELETE CASCADE,
  floor_id VARCHAR(128) NOT NULL REFERENCES greenfest.campus_floors(floor_id) ON DELETE CASCADE,
  PRIMARY KEY (task_id, floor_id)
);

CREATE TABLE greenfest.cleaning_task_areas (
  task_id VARCHAR(128) NOT NULL REFERENCES greenfest.cleaning_tasks(task_id) ON DELETE CASCADE,
  area_id VARCHAR(128) NOT NULL REFERENCES greenfest.campus_areas(area_id) ON DELETE CASCADE,
  PRIMARY KEY (task_id, area_id)
);

CREATE TABLE greenfest.cleaning_task_bins (
  task_id VARCHAR(128) NOT NULL REFERENCES greenfest.cleaning_tasks(task_id) ON DELETE CASCADE,
  bin_id  VARCHAR(128) NOT NULL REFERENCES greenfest.dustbins(bin_id) ON DELETE CASCADE,
  PRIMARY KEY (task_id, bin_id)
);

CREATE TABLE greenfest.cleaning_task_checklist_items (
  task_id           VARCHAR(128) NOT NULL REFERENCES greenfest.cleaning_tasks(task_id) ON DELETE CASCADE,
  checklist_item_id VARCHAR(64)  NOT NULL,
  label             VARCHAR(240) NOT NULL,
  label_bn          VARCHAR(260),
  bin_id            VARCHAR(128) REFERENCES greenfest.dustbins(bin_id) ON DELETE SET NULL,
  bin_code          VARCHAR(40),
  completed         BOOLEAN      NOT NULL DEFAULT FALSE,
  completed_at      TIMESTAMPTZ,
  PRIMARY KEY (task_id, checklist_item_id)
);

CREATE TABLE greenfest.attendance_windows (
  window_id      VARCHAR(128) PRIMARY KEY,
  window_date    DATE         NOT NULL,
  shift          VARCHAR(16)  NOT NULL CHECK (shift IN ('morning', 'midday', 'afternoon', 'custom')),
  title          VARCHAR(120) NOT NULL CHECK (char_length(trim(title)) >= 2),
  title_bn       VARCHAR(140),
  opening_time   TIME         NOT NULL,
  closing_time   TIME         NOT NULL,
  late_threshold TIME         NOT NULL,
  status         VARCHAR(16)  NOT NULL DEFAULT 'scheduled' CHECK (status IN ('scheduled', 'open', 'closed')),
  created_by     VARCHAR(128) NOT NULL REFERENCES greenfest.users(uid) ON DELETE RESTRICT,
  updated_by     VARCHAR(128) NOT NULL REFERENCES greenfest.users(uid) ON DELETE RESTRICT,
  opened_at      TIMESTAMPTZ,
  closed_at      TIMESTAMPTZ,
  created_at     TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at     TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE greenfest.attendance_window_zones (
  window_id VARCHAR(128) NOT NULL REFERENCES greenfest.attendance_windows(window_id) ON DELETE CASCADE,
  zone_id   VARCHAR(128) NOT NULL REFERENCES greenfest.campus_zones(zone_id) ON DELETE CASCADE,
  PRIMARY KEY (window_id, zone_id)
);

CREATE TABLE greenfest.attendance_window_cleaners (
  window_id   VARCHAR(128) NOT NULL REFERENCES greenfest.attendance_windows(window_id) ON DELETE CASCADE,
  cleaner_uid VARCHAR(128) NOT NULL REFERENCES greenfest.users(uid) ON DELETE CASCADE,
  PRIMARY KEY (window_id, cleaner_uid)
);

CREATE TABLE greenfest.attendance_records (
  record_id         VARCHAR(128) PRIMARY KEY,
  cleaner_uid       VARCHAR(128) NOT NULL REFERENCES greenfest.users(uid) ON DELETE RESTRICT,
  cleaner_name      VARCHAR(100),
  window_id         VARCHAR(128) NOT NULL REFERENCES greenfest.attendance_windows(window_id) ON DELETE RESTRICT,
  attendance_date   DATE         NOT NULL,
  shift             VARCHAR(16)  NOT NULL CHECK (shift IN ('morning', 'midday', 'afternoon', 'custom')),
  zone_id           VARCHAR(128) REFERENCES greenfest.campus_zones(zone_id) ON DELETE SET NULL,
  status            VARCHAR(16)  NOT NULL CHECK (status IN ('pending', 'present', 'late', 'absent', 'excused')),
  submitted_at      TIMESTAMPTZ,
  notes             VARCHAR(300),
  corrected_by      VARCHAR(128) REFERENCES greenfest.users(uid) ON DELETE SET NULL,
  correction_reason VARCHAR(400),
  created_at        TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at        TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT uq_attendance_window_cleaner UNIQUE (window_id, cleaner_uid),
  CONSTRAINT chk_attendance_correction_reason
    CHECK (corrected_by IS NULL OR char_length(trim(COALESCE(correction_reason, ''))) >= 3)
);

CREATE TABLE greenfest.attendance_correction_history (
  correction_id     BIGSERIAL    PRIMARY KEY,
  record_id         VARCHAR(128) NOT NULL REFERENCES greenfest.attendance_records(record_id) ON DELETE CASCADE,
  previous_status   VARCHAR(16)  NOT NULL CHECK (previous_status IN ('pending', 'present', 'late', 'absent', 'excused')),
  next_status       VARCHAR(16)  NOT NULL CHECK (next_status IN ('pending', 'present', 'late', 'absent', 'excused')),
  corrected_by      VARCHAR(128) NOT NULL REFERENCES greenfest.users(uid) ON DELETE RESTRICT,
  corrected_by_name VARCHAR(100),
  reason            VARCHAR(400) NOT NULL CHECK (char_length(trim(reason)) >= 3),
  event_timestamp   TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE greenfest.issue_reports (
  report_id            VARCHAR(128) PRIMARY KEY,
  zone_id              VARCHAR(128) NOT NULL REFERENCES greenfest.campus_zones(zone_id) ON DELETE RESTRICT,
  building_id          VARCHAR(128) REFERENCES greenfest.campus_buildings(building_id) ON DELETE SET NULL,
  floor_id             VARCHAR(128) REFERENCES greenfest.campus_floors(floor_id) ON DELETE SET NULL,
  area_id              VARCHAR(128) REFERENCES greenfest.campus_areas(area_id) ON DELETE SET NULL,
  bin_id               VARCHAR(128) REFERENCES greenfest.dustbins(bin_id) ON DELETE SET NULL,
  bin_code             VARCHAR(40),
  issue_type           VARCHAR(32)  NOT NULL
                       CHECK (issue_type IN (
                         'overflowing_bin', 'litter', 'damaged_bin', 'missing_bin',
                         'cleanliness_issue', 'spill', 'garden_lawn_issue', 'other'
                       )),
  description          VARCHAR(600) NOT NULL CHECK (char_length(trim(description)) >= 5),
  reporter_uid         VARCHAR(128) REFERENCES greenfest.users(uid) ON DELETE SET NULL,
  reporter_name        VARCHAR(100),
  is_anonymous         BOOLEAN      NOT NULL DEFAULT FALSE,
  priority             VARCHAR(12)  NOT NULL DEFAULT 'medium'
                       CHECK (priority IN ('low', 'medium', 'high', 'urgent')),
  status               VARCHAR(16)  NOT NULL DEFAULT 'open'
                       CHECK (status IN ('open', 'assigned', 'in_progress', 'resolved', 'verified', 'closed', 'reopened')),
  unassigned_for_admin BOOLEAN      NOT NULL DEFAULT FALSE,
  due_date             DATE,
  resolution_notes     VARCHAR(500),
  admin_notes          VARCHAR(500),
  resolved_by          VARCHAR(128) REFERENCES greenfest.users(uid) ON DELETE SET NULL,
  resolved_at          TIMESTAMPTZ,
  verified_by          VARCHAR(128) REFERENCES greenfest.users(uid) ON DELETE SET NULL,
  verified_at          TIMESTAMPTZ,
  is_deleted           BOOLEAN      NOT NULL DEFAULT FALSE,
  created_at           TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at           TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT chk_issue_anonymous_consistency
    CHECK ((is_anonymous = TRUE AND reporter_uid IS NULL) OR (is_anonymous = FALSE))
);

CREATE TABLE greenfest.issue_report_assigned_cleaners (
  report_id   VARCHAR(128) NOT NULL REFERENCES greenfest.issue_reports(report_id) ON DELETE CASCADE,
  cleaner_uid VARCHAR(128) NOT NULL REFERENCES greenfest.users(uid) ON DELETE CASCADE,
  assigned_at TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (report_id, cleaner_uid)
);

CREATE TABLE greenfest.issue_report_action_history (
  action_event_id BIGSERIAL    PRIMARY KEY,
  report_id       VARCHAR(128) NOT NULL REFERENCES greenfest.issue_reports(report_id) ON DELETE CASCADE,
  action          VARCHAR(64)  NOT NULL,
  actor_uid       VARCHAR(128) NOT NULL,
  actor_name      VARCHAR(100) NOT NULL,
  status_after    VARCHAR(16)  NOT NULL CHECK (status_after IN ('open', 'assigned', 'in_progress', 'resolved', 'verified', 'closed', 'reopened')),
  note            VARCHAR(500),
  event_timestamp TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE greenfest.waste_collection_records (
  record_id                    VARCHAR(128) PRIMARY KEY,
  cleaner_uid                  VARCHAR(128) NOT NULL REFERENCES greenfest.users(uid) ON DELETE RESTRICT,
  cleaner_name                 VARCHAR(100),
  zone_id                      VARCHAR(128) NOT NULL REFERENCES greenfest.campus_zones(zone_id) ON DELETE RESTRICT,
  collection_date              DATE         NOT NULL,
  round_type                   VARCHAR(16)  NOT NULL CHECK (round_type IN ('morning', 'midday', 'afternoon', 'custom')),
  collection_time              TIME         NOT NULL,
  waste_category_code          VARCHAR(32)  NOT NULL REFERENCES greenfest.campus_waste_categories(code) ON UPDATE CASCADE ON DELETE RESTRICT,
  quantity                     NUMERIC(10,2) CHECK (quantity IS NULL OR quantity >= 0),
  unit                         VARCHAR(24)  NOT NULL CHECK (unit IN ('kg', 'bags', 'containers', 'estimated_volume')),
  destination_collection_point VARCHAR(140) NOT NULL,
  notes                        VARCHAR(400),
  chk_assigned_bins_checked    BOOLEAN      NOT NULL DEFAULT TRUE,
  chk_waste_collected          BOOLEAN      NOT NULL DEFAULT TRUE,
  chk_category_recorded        BOOLEAN      NOT NULL DEFAULT TRUE,
  chk_transferred_to_point     BOOLEAN      NOT NULL DEFAULT TRUE,
  chk_entry_submitted          BOOLEAN      NOT NULL DEFAULT TRUE,
  submission_status            VARCHAR(16)  NOT NULL DEFAULT 'submitted' CHECK (submission_status IN ('submitted')),
  verification_status          VARCHAR(16)  NOT NULL DEFAULT 'pending' CHECK (verification_status IN ('pending', 'verified', 'flagged')),
  submitted_by                 VARCHAR(128) NOT NULL REFERENCES greenfest.users(uid) ON DELETE RESTRICT,
  verified_by                  VARCHAR(128) REFERENCES greenfest.users(uid) ON DELETE SET NULL,
  verified_by_name             VARCHAR(100),
  verification_notes           VARCHAR(300),
  verifier_assignment_id       VARCHAR(128) REFERENCES greenfest.cleaner_assignments(assignment_id) ON DELETE SET NULL,
  submitted_at                 TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP,
  verified_at                  TIMESTAMPTZ,
  created_at                   TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at                   TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT chk_waste_collection_no_self_verify CHECK (verified_by IS NULL OR verified_by <> cleaner_uid)
);

CREATE TABLE greenfest.collection_point_transfers (
  transfer_id         VARCHAR(128) PRIMARY KEY,
  transfer_date       DATE         NOT NULL,
  waste_category_code VARCHAR(32)  NOT NULL REFERENCES greenfest.campus_waste_categories(code) ON UPDATE CASCADE ON DELETE RESTRICT,
  quantity            NUMERIC(10,2) NOT NULL CHECK (quantity > 0),
  unit                VARCHAR(24)  NOT NULL CHECK (unit IN ('kg', 'bags', 'containers', 'estimated_volume')),
  destination         VARCHAR(160) NOT NULL CHECK (char_length(trim(destination)) >= 2),
  transfer_notes      VARCHAR(400),
  responsible_uid     VARCHAR(128) NOT NULL REFERENCES greenfest.users(uid) ON DELETE RESTRICT,
  responsible_name    VARCHAR(100) NOT NULL,
  verified_by         VARCHAR(128) REFERENCES greenfest.users(uid) ON DELETE SET NULL,
  verified_at         TIMESTAMPTZ,
  created_at          TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at          TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE greenfest.maintenance_tasks (
  task_id                       VARCHAR(128) PRIMARY KEY,
  title                         VARCHAR(160) NOT NULL CHECK (char_length(trim(title)) >= 2),
  task_type                     VARCHAR(36)  NOT NULL
                                CHECK (task_type IN (
                                  'tree_trimming', 'lawn_maintenance', 'garden_maintenance',
                                  'leaf_collection', 'outdoor_litter_collection', 'walkway_cleaning',
                                  'bin_repair', 'bin_replacement', 'missing_bin_investigation',
                                  'drain_water_issue', 'general_campus_maintenance', 'other'
                                )),
  zone_id                       VARCHAR(128) NOT NULL REFERENCES greenfest.campus_zones(zone_id) ON DELETE RESTRICT,
  area_id                       VARCHAR(128) REFERENCES greenfest.campus_areas(area_id) ON DELETE SET NULL,
  bin_id                        VARCHAR(128) REFERENCES greenfest.dustbins(bin_id) ON DELETE SET NULL,
  assigned_cleaner_uid          VARCHAR(128) REFERENCES greenfest.users(uid) ON DELETE SET NULL,
  assigned_cleaner_name         VARCHAR(100),
  due_date                      DATE         NOT NULL,
  priority                      VARCHAR(12)  NOT NULL DEFAULT 'medium'
                                CHECK (priority IN ('low', 'medium', 'high', 'urgent')),
  instructions                  VARCHAR(600) NOT NULL CHECK (char_length(trim(instructions)) >= 2),
  requires_authorized_personnel BOOLEAN      NOT NULL DEFAULT FALSE,
  requires_verification         BOOLEAN      NOT NULL DEFAULT TRUE,
  status                        VARCHAR(32)  NOT NULL DEFAULT 'assigned'
                                CHECK (status IN (
                                  'scheduled', 'assigned', 'in_progress', 'completed',
                                  'verified', 'rejected_for_correction', 'cancelled',
                                  'requires_authorized_personnel'
                                )),
  completion_notes              VARCHAR(500),
  verification_notes            VARCHAR(400),
  created_by                    VARCHAR(128) NOT NULL REFERENCES greenfest.users(uid) ON DELETE RESTRICT,
  completed_by                  VARCHAR(128) REFERENCES greenfest.users(uid) ON DELETE SET NULL,
  verified_by                   VARCHAR(128) REFERENCES greenfest.users(uid) ON DELETE SET NULL,
  started_at                    TIMESTAMPTZ,
  completed_at                  TIMESTAMPTZ,
  verified_at                   TIMESTAMPTZ,
  created_at                    TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at                    TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT chk_tree_trimming_requires_auth
    CHECK (task_type <> 'tree_trimming' OR requires_authorized_personnel = TRUE)
);

CREATE TABLE greenfest.announcements (
  announcement_id VARCHAR(128) PRIMARY KEY,
  title           VARCHAR(140) NOT NULL CHECK (char_length(trim(title)) >= 2),
  content         VARCHAR(2000) NOT NULL CHECK (char_length(trim(content)) >= 2),
  audience        VARCHAR(16)  NOT NULL CHECK (audience IN ('all', 'participants', 'cleaners', 'volunteers', 'staff')),
  published_by    VARCHAR(128) NOT NULL REFERENCES greenfest.users(uid) ON DELETE RESTRICT,
  published_at    TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP,
  status          VARCHAR(16)  NOT NULL DEFAULT 'published' CHECK (status IN ('published', 'draft', 'archived')),
  is_deleted      BOOLEAN      NOT NULL DEFAULT FALSE,
  is_demo_seed    BOOLEAN      NOT NULL DEFAULT FALSE,
  dataset_id      VARCHAR(64),
  seed_version    INTEGER,
  created_at      TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at      TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE greenfest.notifications (
  notification_id     VARCHAR(160) PRIMARY KEY,
  recipient_uid       VARCHAR(128) NOT NULL REFERENCES greenfest.users(uid) ON DELETE CASCADE,
  recipient_role      VARCHAR(40),
  actor_uid           VARCHAR(128) NOT NULL REFERENCES greenfest.users(uid) ON DELETE RESTRICT,
  actor_name          VARCHAR(100),
  category            VARCHAR(24)  NOT NULL
                      CHECK (category IN (
                        'volunteer_apps', 'contributions', 'rewards', 'governance',
                        'announcements', 'tasks', 'attendance', 'issues',
                        'maintenance', 'collection', 'system'
                      )),
  notification_type   VARCHAR(64)  NOT NULL,
  title               VARCHAR(160) NOT NULL,
  title_bn            VARCHAR(160),
  message             VARCHAR(500) NOT NULL,
  message_bn          VARCHAR(500),
  target_portal       VARCHAR(16)  NOT NULL CHECK (target_portal IN ('participant', 'cleaner', 'volunteer', 'admin', 'public')),
  target_tab          VARCHAR(64),
  zone_id             VARCHAR(128) REFERENCES greenfest.campus_zones(zone_id) ON DELETE SET NULL,
  related_id          VARCHAR(128),
  related_report_id   VARCHAR(128) REFERENCES greenfest.issue_reports(report_id) ON DELETE SET NULL,
  related_task_id     VARCHAR(128) REFERENCES greenfest.cleaning_tasks(task_id) ON DELETE SET NULL,
  related_record_type VARCHAR(64),
  related_collection  VARCHAR(64),
  related_document_id VARCHAR(128),
  is_read             BOOLEAN      NOT NULL DEFAULT FALSE,
  read_at             TIMESTAMPTZ,
  is_demo_seed        BOOLEAN      NOT NULL DEFAULT FALSE,
  created_at          TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE greenfest.audit_logs (
  audit_id            VARCHAR(128) PRIMARY KEY,
  actor_uid           VARCHAR(128) NOT NULL REFERENCES greenfest.users(uid) ON DELETE RESTRICT,
  actor_email         VARCHAR(160),
  target_uid          VARCHAR(128) REFERENCES greenfest.users(uid) ON DELETE SET NULL,
  action              VARCHAR(80)  NOT NULL,
  entity_type         VARCHAR(60)  NOT NULL,
  entity_id           VARCHAR(128) NOT NULL,
  related_document_id VARCHAR(128),
  old_value           VARCHAR(300),
  new_value           VARCHAR(300),
  reason              VARCHAR(400),
  description         VARCHAR(500) NOT NULL,
  metadata            JSONB,
  event_timestamp     TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE greenfest.contributions (
  contribution_id           VARCHAR(128) PRIMARY KEY,
  participant_uid           VARCHAR(128) NOT NULL REFERENCES greenfest.users(uid) ON DELETE RESTRICT,
  participant_name_snapshot VARCHAR(100) NOT NULL,
  university_id             VARCHAR(128) NOT NULL REFERENCES greenfest.universities(university_id) ON DELETE RESTRICT,
  department                VARCHAR(80),
  team_id                   VARCHAR(128) REFERENCES greenfest.teams(team_id) ON DELETE SET NULL,
  station_id                VARCHAR(128) NOT NULL REFERENCES greenfest.stations(station_id) ON DELETE RESTRICT,
  waste_category            VARCHAR(24)  NOT NULL CHECK (waste_category IN ('Plastic', 'Paper', 'Metal', 'Glass', 'Organic', 'E-waste', 'Other')),
  verified_category         VARCHAR(24)  CHECK (verified_category IN ('Plastic', 'Paper', 'Metal', 'Glass', 'Organic', 'E-waste', 'Other')),
  estimated_weight          NUMERIC(10,2) NOT NULL CHECK (estimated_weight > 0),
  claimed_weight            NUMERIC(10,2) CHECK (claimed_weight IS NULL OR claimed_weight > 0),
  verified_weight           NUMERIC(10,2) NOT NULL DEFAULT 0 CHECK (verified_weight >= 0),
  unit                      VARCHAR(8)   NOT NULL DEFAULT 'kg' CHECK (unit IN ('kg')),
  description               VARCHAR(400),
  evidence_url              VARCHAR(500),
  submission_status         VARCHAR(16)  NOT NULL DEFAULT 'submitted' CHECK (submission_status IN ('submitted', 'cancelled')),
  verification_status       VARCHAR(16)  NOT NULL DEFAULT 'pending' CHECK (verification_status IN ('pending', 'verified', 'rejected', 'flagged')),
  status                    VARCHAR(32)  NOT NULL DEFAULT 'pending_volunteer_verification'
                            CHECK (status IN (
                              'pending_volunteer_verification', 'pending_admin_review',
                              'rejected_by_volunteer', 'approved',
                              'rejected_by_admin', 'returned_for_reverification'
                            )),
  verified_by               VARCHAR(128) REFERENCES greenfest.users(uid) ON DELETE SET NULL,
  verified_by_name          VARCHAR(100),
  verification_notes        VARCHAR(400),
  submitted_at              TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP,
  verified_at               TIMESTAMPTZ,
  approved_by               VARCHAR(128) REFERENCES greenfest.users(uid) ON DELETE SET NULL,
  approved_by_name          VARCHAR(100),
  approved_at               TIMESTAMPTZ,
  rejected_by               VARCHAR(128) REFERENCES greenfest.users(uid) ON DELETE SET NULL,
  rejected_by_name          VARCHAR(100),
  rejected_at               TIMESTAMPTZ,
  rejection_reason          VARCHAR(400),
  returned_by               VARCHAR(128) REFERENCES greenfest.users(uid) ON DELETE SET NULL,
  returned_by_name          VARCHAR(100),
  returned_at               TIMESTAMPTZ,
  return_reason             VARCHAR(400),
  points_awarded            INTEGER      NOT NULL DEFAULT 0 CHECK (points_awarded >= 0),
  is_deleted                BOOLEAN      NOT NULL DEFAULT FALSE,
  deleted_at                TIMESTAMPTZ,
  deleted_by                VARCHAR(128) REFERENCES greenfest.users(uid) ON DELETE SET NULL,
  deletion_reason           VARCHAR(240),
  is_demo_seed              BOOLEAN      NOT NULL DEFAULT FALSE,
  dataset_id                VARCHAR(64),
  seed_version              INTEGER,
  created_at                TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at                TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT chk_contrib_no_self_verify  CHECK (verified_by IS NULL OR verified_by <> participant_uid),
  CONSTRAINT chk_contrib_no_self_approve CHECK (approved_by IS NULL OR approved_by <> participant_uid)
);

CREATE TABLE greenfest.contribution_action_history (
  action_id       BIGSERIAL    PRIMARY KEY,
  contribution_id VARCHAR(128) NOT NULL REFERENCES greenfest.contributions(contribution_id) ON DELETE CASCADE,
  action          VARCHAR(32)  NOT NULL
                  CHECK (action IN (
                    'submitted', 'volunteer_verified', 'volunteer_rejected',
                    'admin_approved', 'admin_rejected', 'admin_returned',
                    'soft_deleted', 'restored'
                  )),
  actor_uid       VARCHAR(128) NOT NULL REFERENCES greenfest.users(uid) ON DELETE RESTRICT,
  actor_name      VARCHAR(100) NOT NULL,
  actor_role      VARCHAR(32)  NOT NULL,
  status_after    VARCHAR(32)  NOT NULL,
  note            VARCHAR(400),
  verified_weight NUMERIC(10,2),
  waste_category  VARCHAR(24),
  points_awarded  INTEGER,
  event_timestamp TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE greenfest.legacy_shifts (
  shift_id      VARCHAR(128) PRIMARY KEY,
  station_id    VARCHAR(128) NOT NULL REFERENCES greenfest.stations(station_id) ON DELETE RESTRICT,
  station_name  VARCHAR(100),
  university_id VARCHAR(128) NOT NULL REFERENCES greenfest.universities(university_id) ON DELETE RESTRICT,
  start_time    TIMESTAMPTZ  NOT NULL,
  end_time      TIMESTAMPTZ  NOT NULL,
  shift_status  VARCHAR(16)  NOT NULL DEFAULT 'scheduled' CHECK (shift_status IN ('scheduled', 'active', 'completed', 'cancelled')),
  created_by    VARCHAR(128) NOT NULL REFERENCES greenfest.users(uid) ON DELETE RESTRICT,
  is_deleted    BOOLEAN      NOT NULL DEFAULT FALSE,
  is_demo_seed  BOOLEAN      NOT NULL DEFAULT FALSE,
  dataset_id    VARCHAR(64),
  seed_version  INTEGER,
  created_at    TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at    TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CHECK (end_time > start_time)
);

CREATE TABLE greenfest.legacy_shift_volunteers (
  shift_id      VARCHAR(128) NOT NULL REFERENCES greenfest.legacy_shifts(shift_id) ON DELETE CASCADE,
  volunteer_uid VARCHAR(128) NOT NULL REFERENCES greenfest.users(uid) ON DELETE CASCADE,
  PRIMARY KEY (shift_id, volunteer_uid)
);

CREATE TABLE greenfest.legacy_attendance (
  attendance_id     VARCHAR(128) PRIMARY KEY,
  volunteer_uid     VARCHAR(128) NOT NULL REFERENCES greenfest.users(uid) ON DELETE RESTRICT,
  volunteer_name    VARCHAR(100),
  shift_id          VARCHAR(128) NOT NULL REFERENCES greenfest.legacy_shifts(shift_id) ON DELETE RESTRICT,
  station_id        VARCHAR(128) NOT NULL REFERENCES greenfest.stations(station_id) ON DELETE RESTRICT,
  check_in          TIMESTAMPTZ,
  check_out         TIMESTAMPTZ,
  attendance_status VARCHAR(16)  NOT NULL CHECK (attendance_status IN ('checked_in', 'checked_out', 'absent')),
  recorded_by       VARCHAR(128) NOT NULL REFERENCES greenfest.users(uid) ON DELETE RESTRICT,
  is_demo_seed      BOOLEAN      NOT NULL DEFAULT FALSE,
  dataset_id        VARCHAR(64),
  seed_version      INTEGER,
  created_at        TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at        TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE greenfest.reward_catalog (
  reward_id          VARCHAR(128) PRIMARY KEY,
  name               VARCHAR(100) NOT NULL CHECK (char_length(trim(name)) >= 2),
  description        VARCHAR(400),
  points_required    INTEGER      NOT NULL CHECK (points_required > 0),
  available_quantity INTEGER      NOT NULL CHECK (available_quantity >= 0),
  image_url          VARCHAR(500),
  is_active          BOOLEAN      NOT NULL DEFAULT TRUE,
  is_deleted         BOOLEAN      NOT NULL DEFAULT FALSE,
  is_demo_seed       BOOLEAN      NOT NULL DEFAULT FALSE,
  dataset_id         VARCHAR(64),
  seed_version       INTEGER,
  created_at         TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at         TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE greenfest.reward_claims (
  claim_id         VARCHAR(128) PRIMARY KEY,
  participant_uid  VARCHAR(128) NOT NULL REFERENCES greenfest.users(uid) ON DELETE RESTRICT,
  participant_name VARCHAR(100),
  reward_id        VARCHAR(128) NOT NULL REFERENCES greenfest.reward_catalog(reward_id) ON DELETE RESTRICT,
  reward_name      VARCHAR(100),
  points_spent     INTEGER      NOT NULL CHECK (points_spent > 0),
  claim_status     VARCHAR(16)  NOT NULL DEFAULT 'pending' CHECK (claim_status IN ('pending', 'approved', 'rejected', 'fulfilled')),
  claimed_at       TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP,
  processed_by     VARCHAR(128) REFERENCES greenfest.users(uid) ON DELETE SET NULL,
  processed_at     TIMESTAMPTZ,
  notes            VARCHAR(300),
  is_demo_seed     BOOLEAN      NOT NULL DEFAULT FALSE,
  dataset_id       VARCHAR(64),
  seed_version     INTEGER,
  created_at       TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at       TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE greenfest.reward_ledger (
  ledger_id        VARCHAR(128) PRIMARY KEY,
  participant_uid  VARCHAR(128) NOT NULL REFERENCES greenfest.users(uid) ON DELETE RESTRICT,
  transaction_type VARCHAR(16)  NOT NULL CHECK (transaction_type IN ('earn', 'spend', 'refund', 'adjustment')),
  points           INTEGER      NOT NULL CHECK (points >= 0),
  reference_type   VARCHAR(24)  NOT NULL CHECK (reference_type IN ('contribution', 'reward_claim', 'admin_adjustment')),
  reference_id     VARCHAR(128) NOT NULL,
  description      VARCHAR(300) NOT NULL,
  approved_by      VARCHAR(128) REFERENCES greenfest.users(uid) ON DELETE SET NULL,
  approved_by_name VARCHAR(100),
  is_demo_seed     BOOLEAN      NOT NULL DEFAULT FALSE,
  dataset_id       VARCHAR(64),
  seed_version     INTEGER,
  created_at       TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT uq_ledger_idempotent_ref UNIQUE (reference_type, reference_id, transaction_type)
);

CREATE TABLE greenfest.support_tickets (
  ticket_id        VARCHAR(128) PRIMARY KEY,
  created_by       VARCHAR(128) NOT NULL REFERENCES greenfest.users(uid) ON DELETE RESTRICT,
  creator_name     VARCHAR(100),
  subject          VARCHAR(140) NOT NULL CHECK (char_length(trim(subject)) >= 3),
  description      VARCHAR(1500) NOT NULL CHECK (char_length(trim(description)) >= 5),
  category         VARCHAR(20)  NOT NULL CHECK (category IN ('contribution', 'rewards', 'station', 'account', 'other')),
  status           VARCHAR(16)  NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'in_progress', 'resolved', 'closed')),
  assigned_to      VARCHAR(128) REFERENCES greenfest.users(uid) ON DELETE SET NULL,
  resolution_notes VARCHAR(500),
  is_deleted       BOOLEAN      NOT NULL DEFAULT FALSE,
  is_demo_seed     BOOLEAN      NOT NULL DEFAULT FALSE,
  dataset_id       VARCHAR(64),
  seed_version     INTEGER,
  created_at       TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at       TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE greenfest.incidents (
  incident_id      VARCHAR(128) PRIMARY KEY,
  reported_by      VARCHAR(128) NOT NULL REFERENCES greenfest.users(uid) ON DELETE RESTRICT,
  reporter_name    VARCHAR(100),
  station_id       VARCHAR(128) NOT NULL REFERENCES greenfest.stations(station_id) ON DELETE RESTRICT,
  station_name     VARCHAR(100),
  incident_type    VARCHAR(20)  NOT NULL CHECK (incident_type IN ('overflow', 'contamination', 'equipment', 'safety', 'other')),
  description      VARCHAR(1000) NOT NULL CHECK (char_length(trim(description)) >= 5),
  severity         VARCHAR(16)  NOT NULL CHECK (severity IN ('low', 'medium', 'high', 'critical')),
  status           VARCHAR(16)  NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'investigating', 'resolved')),
  resolved_by      VARCHAR(128) REFERENCES greenfest.users(uid) ON DELETE SET NULL,
  resolution_notes VARCHAR(500),
  is_deleted       BOOLEAN      NOT NULL DEFAULT FALSE,
  is_demo_seed     BOOLEAN      NOT NULL DEFAULT FALSE,
  dataset_id       VARCHAR(64),
  seed_version     INTEGER,
  created_at       TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at       TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE greenfest.station_inventory (
  inventory_id    VARCHAR(128) PRIMARY KEY,
  station_id      VARCHAR(128) NOT NULL REFERENCES greenfest.stations(station_id) ON DELETE RESTRICT,
  station_name    VARCHAR(100),
  waste_category  VARCHAR(24)  NOT NULL CHECK (waste_category IN ('Plastic', 'Paper', 'Metal', 'Glass', 'Organic', 'E-waste', 'Other')),
  current_weight  NUMERIC(10,2) NOT NULL DEFAULT 0 CHECK (current_weight >= 0),
  unit            VARCHAR(8)   NOT NULL DEFAULT 'kg' CHECK (unit IN ('kg')),
  last_updated_by VARCHAR(128) NOT NULL REFERENCES greenfest.users(uid) ON DELETE RESTRICT,
  is_demo_seed    BOOLEAN      NOT NULL DEFAULT FALSE,
  dataset_id      VARCHAR(64),
  seed_version    INTEGER,
  updated_at      TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE (station_id, waste_category)
);

CREATE TABLE greenfest.handovers (
  handover_id     VARCHAR(128) PRIMARY KEY,
  station_id      VARCHAR(128) NOT NULL REFERENCES greenfest.stations(station_id) ON DELETE RESTRICT,
  station_name    VARCHAR(100),
  waste_category  VARCHAR(24)  NOT NULL CHECK (waste_category IN ('Plastic', 'Paper', 'Metal', 'Glass', 'Organic', 'E-waste', 'Other')),
  weight          NUMERIC(10,2) NOT NULL CHECK (weight > 0),
  unit            VARCHAR(8)   NOT NULL DEFAULT 'kg' CHECK (unit IN ('kg')),
  received_by     VARCHAR(120) NOT NULL,
  handed_over_by  VARCHAR(128) NOT NULL REFERENCES greenfest.users(uid) ON DELETE RESTRICT,
  handover_status VARCHAR(16)  NOT NULL DEFAULT 'pending' CHECK (handover_status IN ('pending', 'completed', 'cancelled')),
  handover_date   TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP,
  notes           VARCHAR(400),
  is_demo_seed    BOOLEAN      NOT NULL DEFAULT FALSE,
  dataset_id      VARCHAR(64),
  seed_version    INTEGER,
  created_at      TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at      TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE greenfest.qr_tokens (
  token_id     VARCHAR(128) PRIMARY KEY,
  station_id   VARCHAR(128) NOT NULL REFERENCES greenfest.stations(station_id) ON DELETE CASCADE,
  station_code VARCHAR(24),
  created_by   VARCHAR(128) NOT NULL REFERENCES greenfest.users(uid) ON DELETE RESTRICT,
  is_active    BOOLEAN      NOT NULL DEFAULT TRUE,
  expires_at   TIMESTAMPTZ,
  created_at   TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE greenfest.system_config (
  config_id       VARCHAR(64) PRIMARY KEY DEFAULT 'config',
  active_dataset  VARCHAR(64) NOT NULL DEFAULT 'baust_live',
  seed_version    INTEGER     NOT NULL DEFAULT 1,
  demo_seeded     BOOLEAN     NOT NULL DEFAULT FALSE,
  platform_status VARCHAR(16) NOT NULL DEFAULT 'operational' CHECK (platform_status IN ('operational', 'maintenance')),
  rounding_mode   VARCHAR(12) NOT NULL DEFAULT 'round' CHECK (rounding_mode IN ('round', 'floor', 'ceil')),
  updated_at      TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE greenfest.system_points_rates (
  config_id      VARCHAR(64) NOT NULL REFERENCES greenfest.system_config(config_id) ON DELETE CASCADE,
  waste_category VARCHAR(24) NOT NULL CHECK (waste_category IN ('Plastic', 'Paper', 'Metal', 'Glass', 'Organic', 'E-waste', 'Other')),
  points_per_kg  INTEGER     NOT NULL CHECK (points_per_kg >= 0),
  PRIMARY KEY (config_id, waste_category)
);

CREATE INDEX idx_cleaning_tasks_cleaner_date        ON greenfest.cleaning_tasks (assigned_cleaner_uid, task_date DESC);
CREATE INDEX idx_cleaning_tasks_cleaner_status_date ON greenfest.cleaning_tasks (assigned_cleaner_uid, status, task_date DESC);
CREATE INDEX idx_cleaning_tasks_zone_status_date    ON greenfest.cleaning_tasks (zone_id, status, task_date DESC);

CREATE INDEX idx_issue_reports_deleted_created      ON greenfest.issue_reports (is_deleted, created_at DESC);
CREATE INDEX idx_issue_reports_reporter_created     ON greenfest.issue_reports (reporter_uid, created_at DESC);
CREATE INDEX idx_issue_reports_zone_status_created  ON greenfest.issue_reports (zone_id, status, created_at DESC);
CREATE INDEX idx_issue_assigned_cleaner_lookup      ON greenfest.issue_report_assigned_cleaners (cleaner_uid, report_id);

CREATE INDEX idx_attendance_records_cleaner_date    ON greenfest.attendance_records (cleaner_uid, attendance_date DESC);
CREATE INDEX idx_attendance_records_window_cleaner  ON greenfest.attendance_records (window_id, cleaner_uid);

CREATE INDEX idx_waste_collection_cleaner_date      ON greenfest.waste_collection_records (cleaner_uid, collection_date DESC);
CREATE INDEX idx_waste_collection_zone_date         ON greenfest.waste_collection_records (zone_id, collection_date DESC);
CREATE INDEX idx_collection_transfers_date          ON greenfest.collection_point_transfers (transfer_date DESC);

CREATE INDEX idx_maintenance_cleaner_status_due     ON greenfest.maintenance_tasks (assigned_cleaner_uid, status, due_date ASC);
CREATE INDEX idx_cleaner_assignments_cleaner_active ON greenfest.cleaner_assignments (cleaner_uid, active);
CREATE INDEX idx_dustbins_zone_floor_area           ON greenfest.dustbins (zone_id, floor_id, area_id, status);

CREATE INDEX idx_notifications_recipient_created    ON greenfest.notifications (recipient_uid, created_at DESC);
CREATE INDEX idx_notifications_recipient_read       ON greenfest.notifications (recipient_uid, is_read, created_at DESC);
CREATE INDEX idx_announcements_status_del_pub       ON greenfest.announcements (status, is_deleted, published_at DESC);
CREATE INDEX idx_audit_logs_timestamp               ON greenfest.audit_logs (event_timestamp DESC);
CREATE INDEX idx_audit_logs_entity                  ON greenfest.audit_logs (entity_type, entity_id);
CREATE INDEX idx_audit_logs_metadata_gin            ON greenfest.audit_logs USING GIN (metadata);

CREATE INDEX idx_contrib_participant_del_sub        ON greenfest.contributions (participant_uid, is_deleted, submitted_at DESC);
CREATE INDEX idx_contrib_del_sub                    ON greenfest.contributions (is_deleted, submitted_at DESC);
CREATE INDEX idx_contrib_station_vstatus_sub        ON greenfest.contributions (station_id, verification_status, submitted_at DESC);
CREATE INDEX idx_contrib_station_status_sub         ON greenfest.contributions (station_id, status, submitted_at DESC);
CREATE INDEX idx_contrib_status_del_sub             ON greenfest.contributions (status, is_deleted, submitted_at DESC);
CREATE INDEX idx_contrib_verified_by_at             ON greenfest.contributions (verified_by, verified_at DESC);

CREATE INDEX idx_reward_catalog_del_pts             ON greenfest.reward_catalog (is_deleted, points_required ASC);
CREATE INDEX idx_reward_ledger_participant_created  ON greenfest.reward_ledger (participant_uid, created_at DESC);
CREATE INDEX idx_reward_claims_participant_claimed  ON greenfest.reward_claims (participant_uid, claimed_at DESC);
CREATE INDEX idx_teams_del_pts                      ON greenfest.teams (is_deleted, total_points DESC);
CREATE INDEX idx_stations_uni_del_name              ON greenfest.stations (university_id, is_deleted, name ASC);
CREATE INDEX idx_tickets_creator_created            ON greenfest.support_tickets (created_by, created_at DESC);
CREATE INDEX idx_legacy_attendance_vol_created      ON greenfest.legacy_attendance (volunteer_uid, created_at DESC);

CREATE TRIGGER trg_users_updated_at                   BEFORE UPDATE ON greenfest.users                     FOR EACH ROW EXECUTE FUNCTION greenfest.fn_touch_updated_at();
CREATE TRIGGER trg_campus_zones_updated_at            BEFORE UPDATE ON greenfest.campus_zones              FOR EACH ROW EXECUTE FUNCTION greenfest.fn_touch_updated_at();
CREATE TRIGGER trg_campus_buildings_updated_at        BEFORE UPDATE ON greenfest.campus_buildings          FOR EACH ROW EXECUTE FUNCTION greenfest.fn_touch_updated_at();
CREATE TRIGGER trg_campus_floors_updated_at           BEFORE UPDATE ON greenfest.campus_floors             FOR EACH ROW EXECUTE FUNCTION greenfest.fn_touch_updated_at();
CREATE TRIGGER trg_campus_areas_updated_at            BEFORE UPDATE ON greenfest.campus_areas              FOR EACH ROW EXECUTE FUNCTION greenfest.fn_touch_updated_at();
CREATE TRIGGER trg_dustbins_updated_at                BEFORE UPDATE ON greenfest.dustbins                  FOR EACH ROW EXECUTE FUNCTION greenfest.fn_touch_updated_at();
CREATE TRIGGER trg_cleaner_assignments_updated_at     BEFORE UPDATE ON greenfest.cleaner_assignments       FOR EACH ROW EXECUTE FUNCTION greenfest.fn_touch_updated_at();
CREATE TRIGGER trg_cleaning_schedules_updated_at      BEFORE UPDATE ON greenfest.cleaning_schedules        FOR EACH ROW EXECUTE FUNCTION greenfest.fn_touch_updated_at();
CREATE TRIGGER trg_cleaning_tasks_updated_at          BEFORE UPDATE ON greenfest.cleaning_tasks            FOR EACH ROW EXECUTE FUNCTION greenfest.fn_touch_updated_at();
CREATE TRIGGER trg_attendance_windows_updated_at      BEFORE UPDATE ON greenfest.attendance_windows        FOR EACH ROW EXECUTE FUNCTION greenfest.fn_touch_updated_at();
CREATE TRIGGER trg_attendance_records_updated_at      BEFORE UPDATE ON greenfest.attendance_records        FOR EACH ROW EXECUTE FUNCTION greenfest.fn_touch_updated_at();
CREATE TRIGGER trg_issue_reports_updated_at           BEFORE UPDATE ON greenfest.issue_reports             FOR EACH ROW EXECUTE FUNCTION greenfest.fn_touch_updated_at();
CREATE TRIGGER trg_waste_collection_updated_at        BEFORE UPDATE ON greenfest.waste_collection_records  FOR EACH ROW EXECUTE FUNCTION greenfest.fn_touch_updated_at();
CREATE TRIGGER trg_collection_transfers_updated_at    BEFORE UPDATE ON greenfest.collection_point_transfers FOR EACH ROW EXECUTE FUNCTION greenfest.fn_touch_updated_at();
CREATE TRIGGER trg_maintenance_tasks_updated_at       BEFORE UPDATE ON greenfest.maintenance_tasks         FOR EACH ROW EXECUTE FUNCTION greenfest.fn_touch_updated_at();

CREATE OR REPLACE FUNCTION greenfest.fn_prevent_immutable_mutation()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
  RAISE EXCEPTION 'Table %.% is append-only; % operations are prohibited.',
    TG_TABLE_SCHEMA, TG_TABLE_NAME, TG_OP;
END;
$$;

CREATE TRIGGER trg_audit_logs_immutable
  BEFORE UPDATE OR DELETE ON greenfest.audit_logs
  FOR EACH ROW EXECUTE FUNCTION greenfest.fn_prevent_immutable_mutation();

CREATE TRIGGER trg_reward_ledger_immutable
  BEFORE UPDATE OR DELETE ON greenfest.reward_ledger
  FOR EACH ROW EXECUTE FUNCTION greenfest.fn_prevent_immutable_mutation();

CREATE OR REPLACE FUNCTION greenfest.fn_enforce_maintenance_safety_gate()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
  IF NEW.task_type = 'tree_trimming' THEN
    NEW.requires_authorized_personnel := TRUE;
  END IF;

  IF NEW.requires_authorized_personnel = TRUE AND NEW.assigned_cleaner_uid IS NULL THEN
    NEW.status := 'requires_authorized_personnel';
  END IF;

  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_maintenance_safety_gate
  BEFORE INSERT OR UPDATE ON greenfest.maintenance_tasks
  FOR EACH ROW EXECUTE FUNCTION greenfest.fn_enforce_maintenance_safety_gate();

CREATE OR REPLACE FUNCTION greenfest.fn_validate_waste_collection_verifier()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
  v_valid_verifier BOOLEAN;
BEGIN
  IF NEW.verified_by IS NOT NULL AND (TG_OP = 'INSERT' OR OLD.verified_by IS DISTINCT FROM NEW.verified_by) THEN
    IF NEW.verified_by = NEW.cleaner_uid THEN
      RAISE EXCEPTION 'Self-verification of waste collection records is strictly prohibited.';
    END IF;

    SELECT EXISTS (
      SELECT 1 FROM greenfest.user_roles ur
      WHERE ur.uid = NEW.verified_by AND ur.role_name IN ('admin', 'super_admin')
    )
    OR EXISTS (
      SELECT 1 FROM greenfest.cleaner_assignments ca
      WHERE ca.assignment_id = NEW.verifier_assignment_id
        AND ca.cleaner_uid = NEW.verified_by
        AND ca.active = TRUE
        AND ca.collection_verification_duty = TRUE
    )
    INTO v_valid_verifier;

    IF NOT v_valid_verifier THEN
      RAISE EXCEPTION 'Verifier % lacks Admin role or active collection_verification_duty assignment.', NEW.verified_by;
    END IF;
  END IF;
  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_waste_collection_verifier_check
  BEFORE INSERT OR UPDATE ON greenfest.waste_collection_records
  FOR EACH ROW EXECUTE FUNCTION greenfest.fn_validate_waste_collection_verifier();

CREATE OR REPLACE VIEW greenfest.vw_staff_directory_admins AS
SELECT
  u.uid,
  u.full_name,
  u.email,
  ARRAY_AGG(ur.role_name ORDER BY ur.role_name) AS admin_roles
FROM greenfest.users u
JOIN greenfest.user_roles ur ON ur.uid = u.uid
WHERE u.is_deleted = FALSE
  AND u.account_status = 'active'
  AND ur.role_name IN ('admin', 'super_admin')
GROUP BY u.uid, u.full_name, u.email;

CREATE OR REPLACE VIEW greenfest.vw_location_assigned_cleaners AS
SELECT
  ca.zone_id,
  cz.zone_code,
  caf.floor_id,
  caa.area_id,
  ca.assignment_id,
  ca.cleaner_uid,
  u.full_name AS cleaner_name,
  ca.assignment_type,
  ca.collection_verification_duty
FROM greenfest.cleaner_assignments ca
JOIN greenfest.campus_zones cz ON cz.zone_id = ca.zone_id
LEFT JOIN greenfest.users u ON u.uid = ca.cleaner_uid
LEFT JOIN greenfest.cleaner_assignment_floors caf ON caf.assignment_id = ca.assignment_id
LEFT JOIN greenfest.cleaner_assignment_areas caa ON caa.assignment_id = ca.assignment_id
WHERE ca.active = TRUE
  AND ca.cleaner_uid IS NOT NULL;

CREATE OR REPLACE VIEW greenfest.vw_public_leaderboard AS
SELECT
  u.uid AS participant_uid,
  u.full_name AS display_name,
  u.university_id,
  u.department,
  u.team_id,
  t.name AS team_name,
  u.total_points AS points,
  u.total_verified_weight AS verified_weight,
  u.approved_contributions_count AS verified_count,
  u.points_updated_at,
  u.is_demo_seed
FROM greenfest.users u
JOIN greenfest.user_roles ur ON ur.uid = u.uid AND ur.role_name = 'participant'
LEFT JOIN greenfest.teams t ON t.team_id = u.team_id
WHERE u.is_deleted = FALSE
  AND u.account_status = 'active'
  AND u.total_points > 0
ORDER BY u.total_points DESC, u.total_verified_weight DESC, u.points_updated_at ASC NULLS LAST;

CREATE OR REPLACE VIEW greenfest.vw_public_stats AS
SELECT
  (SELECT COUNT(*) FROM greenfest.user_roles ur JOIN greenfest.users u ON u.uid = ur.uid
   WHERE ur.role_name = 'participant' AND u.is_deleted = FALSE AND u.is_demo_seed = FALSE) AS total_participants,
  (SELECT COUNT(*) FROM greenfest.volunteer_applications va
   WHERE va.volunteer_status = 'approved' AND va.is_deleted = FALSE AND va.is_demo_seed = FALSE) AS total_volunteers,
  (SELECT COALESCE(SUM(verified_weight), 0) FROM greenfest.contributions
   WHERE status = 'approved' AND is_deleted = FALSE AND is_demo_seed = FALSE) AS total_verified_weight,
  (SELECT COUNT(*) FROM greenfest.contributions
   WHERE is_deleted = FALSE AND is_demo_seed = FALSE) AS total_contributions,
  (SELECT COALESCE(SUM(points_awarded), 0) FROM greenfest.contributions
   WHERE status = 'approved' AND is_deleted = FALSE AND is_demo_seed = FALSE) AS total_points_awarded,
  (SELECT COUNT(*) FROM greenfest.stations WHERE is_deleted = FALSE) AS total_stations,
  (SELECT COUNT(*) FROM greenfest.campus_zones WHERE active = TRUE) AS total_active_campus_zones,
  (SELECT COUNT(*) FROM greenfest.dustbins WHERE active = TRUE) AS total_active_dustbins;

CREATE OR REPLACE VIEW greenfest.vw_daily_task_completion_summary AS
SELECT
  ct.task_date,
  cz.zone_code,
  cz.name AS zone_name,
  COUNT(*) FILTER (WHERE ct.status <> 'cancelled') AS total_tasks,
  COUNT(*) FILTER (WHERE ct.status IN ('completed', 'verified')) AS completed_or_verified_tasks,
  COUNT(*) FILTER (WHERE ct.status = 'verified') AS verified_tasks,
  ROUND(
    100.0 * COUNT(*) FILTER (WHERE ct.status IN ('completed', 'verified'))
    / NULLIF(COUNT(*) FILTER (WHERE ct.status <> 'cancelled'), 0),
    2
  ) AS completion_rate_pct
FROM greenfest.cleaning_tasks ct
JOIN greenfest.campus_zones cz ON cz.zone_id = ct.zone_id
GROUP BY ct.task_date, cz.zone_code, cz.name;

CREATE OR REPLACE VIEW greenfest.vw_waste_collection_reconciliation AS
WITH stage1 AS (
  SELECT
    collection_date AS op_date,
    waste_category_code,
    unit,
    SUM(COALESCE(quantity, 0)) AS stage1_collected_qty,
    COUNT(*) AS stage1_log_count,
    COUNT(*) FILTER (WHERE verification_status = 'verified') AS stage1_verified_count
  FROM greenfest.waste_collection_records
  GROUP BY collection_date, waste_category_code, unit
),
stage2 AS (
  SELECT
    transfer_date AS op_date,
    waste_category_code,
    unit,
    SUM(quantity) AS stage2_transferred_qty,
    COUNT(*) AS stage2_transfer_count
  FROM greenfest.collection_point_transfers
  GROUP BY transfer_date, waste_category_code, unit
)
SELECT
  COALESCE(s1.op_date, s2.op_date) AS operation_date,
  COALESCE(s1.waste_category_code, s2.waste_category_code) AS waste_category_code,
  COALESCE(s1.unit, s2.unit) AS unit,
  COALESCE(s1.stage1_collected_qty, 0) AS stage1_collected_qty,
  COALESCE(s1.stage1_log_count, 0) AS stage1_log_count,
  COALESCE(s1.stage1_verified_count, 0) AS stage1_verified_count,
  COALESCE(s2.stage2_transferred_qty, 0) AS stage2_transferred_qty,
  COALESCE(s2.stage2_transfer_count, 0) AS stage2_transfer_count
FROM stage1 s1
FULL OUTER JOIN stage2 s2
  ON s1.op_date = s2.op_date
 AND s1.waste_category_code = s2.waste_category_code
 AND s1.unit = s2.unit;

SELECT
  ca.assignment_id,
  COALESCE(u.full_name, 'UNFILLED SLOT') AS cleaner_name,
  cz.zone_code,
  cz.name AS zone_name,
  ca.assignment_type,
  ca.collection_verification_duty,
  STRING_AGG(DISTINCT cf.floor_code, ', ' ORDER BY cf.floor_code) AS assigned_floors
FROM greenfest.cleaner_assignments ca
JOIN greenfest.campus_zones cz ON cz.zone_id = ca.zone_id
LEFT JOIN greenfest.users u ON u.uid = ca.cleaner_uid
LEFT JOIN greenfest.cleaner_assignment_floors caf ON caf.assignment_id = ca.assignment_id
LEFT JOIN greenfest.campus_floors cf ON cf.floor_id = caf.floor_id
WHERE ca.active = TRUE
GROUP BY ca.assignment_id, u.full_name, cz.zone_code, cz.name, ca.assignment_type, ca.collection_verification_duty
ORDER BY cz.zone_code, ca.assignment_id;

SELECT
  cz.zone_code,
  cz.name AS zone_name,
  COUNT(d.bin_id) AS total_bins,
  COUNT(d.bin_id) FILTER (WHERE d.status IN ('damaged', 'missing', 'under_maintenance')) AS problem_bins
FROM greenfest.campus_zones cz
JOIN greenfest.dustbins d ON d.zone_id = cz.zone_id
GROUP BY cz.zone_code, cz.name
HAVING COUNT(d.bin_id) FILTER (WHERE d.status IN ('damaged', 'missing', 'under_maintenance')) > 0;

SELECT u.uid, u.full_name, aw.window_id, aw.title
FROM greenfest.attendance_window_cleaners awc
JOIN greenfest.attendance_windows aw ON aw.window_id = awc.window_id
JOIN greenfest.users u ON u.uid = awc.cleaner_uid
WHERE aw.status = 'open'
  AND NOT EXISTS (
    SELECT 1 FROM greenfest.attendance_records ar
    WHERE ar.window_id = aw.window_id AND ar.cleaner_uid = awc.cleaner_uid
  );

SELECT
  lb.participant_uid,
  lb.display_name,
  lb.department,
  lb.points AS profile_points,
  COALESCE((
    SELECT SUM(CASE WHEN rl.transaction_type = 'spend' THEN -rl.points ELSE rl.points END)
    FROM greenfest.reward_ledger rl
    WHERE rl.participant_uid = lb.participant_uid
  ), 0) AS ledger_reconciled_balance
FROM greenfest.vw_public_leaderboard lb;

SELECT
  ct.task_id,
  ct.title,
  ct.round_type,
  ct.status,
  COUNT(ci.checklist_item_id) AS total_steps,
  COUNT(ci.checklist_item_id) FILTER (WHERE ci.completed = TRUE) AS completed_steps
FROM greenfest.cleaning_tasks ct
LEFT JOIN greenfest.cleaning_task_checklist_items ci ON ci.task_id = ct.task_id
WHERE ct.assigned_cleaner_uid = 'uid_cleaner_01'
  AND ct.task_date = CURRENT_DATE
GROUP BY ct.task_id, ct.title, ct.round_type, ct.status;

UPDATE greenfest.issue_reports
SET status = 'assigned',
    unassigned_for_admin = FALSE,
    admin_notes = 'Assigned to Academic GF cleaner Kamrul Hasan'
WHERE report_id = 'iss_002' AND status = 'open';

UPDATE greenfest.issue_reports
SET is_deleted = TRUE,
    status = 'closed',
    admin_notes = 'Duplicate report archived after verification'
WHERE report_id = 'iss_002';

DELETE FROM greenfest.qr_tokens
WHERE is_active = FALSE
  AND expires_at IS NOT NULL
  AND expires_at < CURRENT_TIMESTAMP;
