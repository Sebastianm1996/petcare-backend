
-- ============================================================
--  ESQUEMA COMPLETO POSTGRESQL
-- Version: 1.0
-- Motor recomendado: PostgreSQL 15+
-- ============================================================

BEGIN;

CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- ============================================================
-- 1. CATÁLOGOS Y SEGURIDAD
-- ============================================================

CREATE TABLE roles (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code VARCHAR(50) NOT NULL UNIQUE,
    name VARCHAR(100) NOT NULL,
    description TEXT,
    is_system_role BOOLEAN NOT NULL DEFAULT FALSE,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at TIMESTAMPTZ
);

CREATE TABLE permissions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code VARCHAR(100) NOT NULL UNIQUE,
    name VARCHAR(150) NOT NULL,
    description TEXT,
    module VARCHAR(100),
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at TIMESTAMPTZ
);

CREATE TABLE specialties (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code VARCHAR(80) NOT NULL UNIQUE,
    name VARCHAR(150) NOT NULL,
    description TEXT,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at TIMESTAMPTZ
);

CREATE TABLE exam_types (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code VARCHAR(80) NOT NULL UNIQUE,
    name VARCHAR(150) NOT NULL,
    category VARCHAR(50) NOT NULL,
    description TEXT,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at TIMESTAMPTZ,
    CONSTRAINT chk_exam_type_category CHECK (
        category IN (
            'LABORATORY','XRAY','ULTRASOUND','MRI','CT',
            'CYTOLOGY','PATHOLOGY','URINALYSIS','OTHER'
        )
    )
);

CREATE TABLE medications (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(150) NOT NULL,
    active_ingredient VARCHAR(150),
    presentation VARCHAR(150),
    manufacturer VARCHAR(150),
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at TIMESTAMPTZ
);

-- ============================================================
-- 2. USUARIOS
-- ============================================================

CREATE TABLE users (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    cognito_user_id VARCHAR(255) UNIQUE,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(150) NOT NULL,
    email VARCHAR(255) NOT NULL UNIQUE,
    phone_country_code VARCHAR(10),
    phone_number VARCHAR(30),
    whatsapp_country_code VARCHAR(10),
    whatsapp_number VARCHAR(30),
    whatsapp_enabled BOOLEAN NOT NULL DEFAULT TRUE,
    email_verified BOOLEAN NOT NULL DEFAULT FALSE,
    phone_verified BOOLEAN NOT NULL DEFAULT FALSE,
    profile_photo_key TEXT,
    preferred_language VARCHAR(10) NOT NULL DEFAULT 'es',
    timezone VARCHAR(50) NOT NULL DEFAULT 'America/Costa_Rica',
    terms_accepted_at TIMESTAMPTZ,
    privacy_accepted_at TIMESTAMPTZ,
    last_login_at TIMESTAMPTZ,
    is_blocked BOOLEAN NOT NULL DEFAULT FALSE,
    block_reason TEXT,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at TIMESTAMPTZ
);

CREATE INDEX idx_users_email ON users(email);
CREATE INDEX idx_users_phone ON users(phone_number);
CREATE INDEX idx_users_active ON users(is_active);

CREATE TABLE role_permissions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    role_id UUID NOT NULL,
    permission_id UUID NOT NULL,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at TIMESTAMPTZ,

    CONSTRAINT fk_role_permissions_role
        FOREIGN KEY (role_id)
        REFERENCES roles(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_role_permissions_permission
        FOREIGN KEY (permission_id)
        REFERENCES permissions(id)
        ON DELETE RESTRICT,

    CONSTRAINT uq_role_permission UNIQUE (role_id, permission_id)
);

CREATE TABLE emergency_contacts (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(150),
    relationship VARCHAR(100),
    phone_country_code VARCHAR(10),
    phone_number VARCHAR(30) NOT NULL,
    whatsapp_number VARCHAR(30),
    email VARCHAR(255),
    is_primary BOOLEAN NOT NULL DEFAULT FALSE,
    can_receive_emergency_updates BOOLEAN NOT NULL DEFAULT TRUE,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at TIMESTAMPTZ,

    CONSTRAINT fk_emergency_contacts_user
        FOREIGN KEY (user_id)
        REFERENCES users(id)
        ON DELETE RESTRICT
);

CREATE INDEX idx_emergency_contacts_user ON emergency_contacts(user_id);

CREATE TABLE user_addresses (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL,
    label VARCHAR(100),
    address_text TEXT NOT NULL,
    details TEXT,
    latitude NUMERIC(10,7),
    longitude NUMERIC(10,7),
    google_maps_url TEXT,
    is_default BOOLEAN NOT NULL DEFAULT FALSE,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at TIMESTAMPTZ,

    CONSTRAINT fk_user_addresses_user
        FOREIGN KEY (user_id)
        REFERENCES users(id)
        ON DELETE RESTRICT,

    CONSTRAINT chk_user_addresses_lat CHECK (
        latitude IS NULL OR latitude BETWEEN -90 AND 90
    ),

    CONSTRAINT chk_user_addresses_lng CHECK (
        longitude IS NULL OR longitude BETWEEN -180 AND 180
    )
);

CREATE INDEX idx_user_addresses_user ON user_addresses(user_id);

-- ============================================================
-- 3. CLÍNICAS
-- ============================================================

CREATE TABLE clinics (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    legal_name VARCHAR(200),
    commercial_name VARCHAR(200) NOT NULL,
    identification_number VARCHAR(100),
    description TEXT,
    email VARCHAR(255),
    phone VARCHAR(30),
    whatsapp VARCHAR(30),
    website TEXT,
    emergency_24h BOOLEAN NOT NULL DEFAULT FALSE,
    open_24h BOOLEAN NOT NULL DEFAULT FALSE,
    logo_s3_key TEXT,
    status VARCHAR(30) NOT NULL DEFAULT 'PENDING',
    onboarding_status VARCHAR(30) NOT NULL DEFAULT 'PENDING',
    verified BOOLEAN NOT NULL DEFAULT FALSE,
    verified_at TIMESTAMPTZ,
    verified_by UUID,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at TIMESTAMPTZ,

    CONSTRAINT fk_clinics_verified_by
        FOREIGN KEY (verified_by)
        REFERENCES users(id)
        ON DELETE SET NULL,

    CONSTRAINT chk_clinic_status CHECK (
        status IN ('PENDING','ACTIVE','SUSPENDED','INACTIVE')
    ),

    CONSTRAINT chk_clinic_onboarding_status CHECK (
        onboarding_status IN ('PENDING','IN_REVIEW','APPROVED','REJECTED')
    )
);

CREATE INDEX idx_clinics_status ON clinics(status);
CREATE INDEX idx_clinics_active ON clinics(is_active);

CREATE TABLE clinic_locations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    clinic_id UUID NOT NULL,
    name VARCHAR(150) NOT NULL,
    address TEXT NOT NULL,
    province VARCHAR(100),
    canton VARCHAR(100),
    district VARCHAR(100),
    latitude NUMERIC(10,7),
    longitude NUMERIC(10,7),
    maps_url TEXT,
    phone VARCHAR(30),
    whatsapp VARCHAR(30),
    emergency_24h BOOLEAN NOT NULL DEFAULT FALSE,
    is_main BOOLEAN NOT NULL DEFAULT FALSE,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at TIMESTAMPTZ,

    CONSTRAINT fk_clinic_locations_clinic
        FOREIGN KEY (clinic_id)
        REFERENCES clinics(id)
        ON DELETE RESTRICT,

    CONSTRAINT chk_clinic_location_lat CHECK (
        latitude IS NULL OR latitude BETWEEN -90 AND 90
    ),

    CONSTRAINT chk_clinic_location_lng CHECK (
        longitude IS NULL OR longitude BETWEEN -180 AND 180
    )
);

CREATE INDEX idx_clinic_locations_clinic ON clinic_locations(clinic_id);

CREATE TABLE clinic_hours (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    clinic_location_id UUID NOT NULL,
    day_of_week SMALLINT NOT NULL,
    opens_at TIME,
    closes_at TIME,
    closed BOOLEAN NOT NULL DEFAULT FALSE,
    emergency_hours BOOLEAN NOT NULL DEFAULT FALSE,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at TIMESTAMPTZ,

    CONSTRAINT fk_clinic_hours_location
        FOREIGN KEY (clinic_location_id)
        REFERENCES clinic_locations(id)
        ON DELETE RESTRICT,

    CONSTRAINT chk_clinic_hours_day CHECK (
        day_of_week BETWEEN 0 AND 6
    )
);

CREATE TABLE clinic_specialties (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    clinic_id UUID NOT NULL,
    specialty_id UUID NOT NULL,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at TIMESTAMPTZ,

    CONSTRAINT fk_clinic_specialties_clinic
        FOREIGN KEY (clinic_id)
        REFERENCES clinics(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_clinic_specialties_specialty
        FOREIGN KEY (specialty_id)
        REFERENCES specialties(id)
        ON DELETE RESTRICT,

    CONSTRAINT uq_clinic_specialty UNIQUE (clinic_id, specialty_id)
);

CREATE TABLE clinic_services (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    clinic_id UUID NOT NULL,
    specialty_id UUID,
    code VARCHAR(100),
    name VARCHAR(200) NOT NULL,
    description TEXT,
    service_type VARCHAR(50) NOT NULL,
    base_price NUMERIC(12,2),
    currency CHAR(3) NOT NULL DEFAULT 'CRC',
    duration_minutes INTEGER,
    requires_appointment BOOLEAN NOT NULL DEFAULT TRUE,
    requires_preapproval BOOLEAN NOT NULL DEFAULT FALSE,
    available_for_emergency BOOLEAN NOT NULL DEFAULT FALSE,
    price_is_estimate BOOLEAN NOT NULL DEFAULT FALSE,
    tax_percentage NUMERIC(5,2) NOT NULL DEFAULT 0,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at TIMESTAMPTZ,

    CONSTRAINT fk_clinic_services_clinic
        FOREIGN KEY (clinic_id)
        REFERENCES clinics(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_clinic_services_specialty
        FOREIGN KEY (specialty_id)
        REFERENCES specialties(id)
        ON DELETE SET NULL,

    CONSTRAINT chk_clinic_service_price CHECK (
        base_price IS NULL OR base_price >= 0
    ),

    CONSTRAINT chk_clinic_service_duration CHECK (
        duration_minutes IS NULL OR duration_minutes > 0
    ),

    CONSTRAINT chk_clinic_service_tax CHECK (
        tax_percentage BETWEEN 0 AND 100
    )
);

CREATE INDEX idx_clinic_services_clinic ON clinic_services(clinic_id);
CREATE INDEX idx_clinic_services_specialty ON clinic_services(specialty_id);

-- ============================================================
-- 4. ROLES POR USUARIO
-- ============================================================

CREATE TABLE user_roles (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL,
    role_id UUID NOT NULL,
    clinic_id UUID,
    granted_by UUID,
    granted_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    expires_at TIMESTAMPTZ,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at TIMESTAMPTZ,

    CONSTRAINT fk_user_roles_user
        FOREIGN KEY (user_id)
        REFERENCES users(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_user_roles_role
        FOREIGN KEY (role_id)
        REFERENCES roles(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_user_roles_clinic
        FOREIGN KEY (clinic_id)
        REFERENCES clinics(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_user_roles_granted_by
        FOREIGN KEY (granted_by)
        REFERENCES users(id)
        ON DELETE SET NULL
);

CREATE INDEX idx_user_roles_user ON user_roles(user_id);
CREATE INDEX idx_user_roles_clinic ON user_roles(clinic_id);

-- ============================================================
-- 5. VETERINARIOS
-- ============================================================

CREATE TABLE veterinarians (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL UNIQUE,
    professional_license VARCHAR(100) NOT NULL,
    license_country VARCHAR(100) DEFAULT 'Costa Rica',
    bio TEXT,
    verified BOOLEAN NOT NULL DEFAULT FALSE,
    verified_at TIMESTAMPTZ,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at TIMESTAMPTZ,

    CONSTRAINT fk_veterinarians_user
        FOREIGN KEY (user_id)
        REFERENCES users(id)
        ON DELETE RESTRICT
);

CREATE TABLE veterinarian_clinics (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    veterinarian_id UUID NOT NULL,
    clinic_id UUID NOT NULL,
    position VARCHAR(150),
    start_date DATE,
    end_date DATE,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at TIMESTAMPTZ,

    CONSTRAINT fk_veterinarian_clinics_veterinarian
        FOREIGN KEY (veterinarian_id)
        REFERENCES veterinarians(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_veterinarian_clinics_clinic
        FOREIGN KEY (clinic_id)
        REFERENCES clinics(id)
        ON DELETE RESTRICT
);

CREATE INDEX idx_veterinarian_clinics_vet ON veterinarian_clinics(veterinarian_id);
CREATE INDEX idx_veterinarian_clinics_clinic ON veterinarian_clinics(clinic_id);

-- ============================================================
-- 6. MASCOTAS
-- ============================================================

CREATE TABLE pets (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    medical_record_number VARCHAR(100) NOT NULL UNIQUE,
    name VARCHAR(150) NOT NULL,
    species VARCHAR(100) NOT NULL,
    breed VARCHAR(150),
    sex VARCHAR(30),
    birth_date DATE,
    approximate_birth_date BOOLEAN NOT NULL DEFAULT FALSE,
    weight_kg NUMERIC(6,2),
    color VARCHAR(100),
    microchip_number VARCHAR(150) UNIQUE,
    sterilized BOOLEAN,
    blood_type VARCHAR(50),
    photo_s3_key TEXT,
    notes TEXT,
    is_deceased BOOLEAN NOT NULL DEFAULT FALSE,
    deceased_at DATE,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at TIMESTAMPTZ,

    CONSTRAINT chk_pet_weight CHECK (
        weight_kg IS NULL OR weight_kg >= 0
    )
);

CREATE INDEX idx_pets_name ON pets(name);
CREATE INDEX idx_pets_active ON pets(is_active);

CREATE TABLE pet_owners (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    pet_id UUID NOT NULL,
    user_id UUID NOT NULL,
    relationship VARCHAR(100),
    is_primary_owner BOOLEAN NOT NULL DEFAULT FALSE,
    can_authorize_medical BOOLEAN NOT NULL DEFAULT FALSE,
    can_authorize_payments BOOLEAN NOT NULL DEFAULT FALSE,
    can_view_medical_history BOOLEAN NOT NULL DEFAULT TRUE,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at TIMESTAMPTZ,

    CONSTRAINT fk_pet_owners_pet
        FOREIGN KEY (pet_id)
        REFERENCES pets(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_pet_owners_user
        FOREIGN KEY (user_id)
        REFERENCES users(id)
        ON DELETE RESTRICT,

    CONSTRAINT uq_pet_owner UNIQUE (pet_id, user_id)
);

CREATE INDEX idx_pet_owners_pet ON pet_owners(pet_id);
CREATE INDEX idx_pet_owners_user ON pet_owners(user_id);

CREATE TABLE pet_allergies (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    pet_id UUID NOT NULL,
    allergen VARCHAR(200) NOT NULL,
    reaction TEXT,
    severity VARCHAR(30),
    diagnosed_at DATE,
    notes TEXT,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at TIMESTAMPTZ,

    CONSTRAINT fk_pet_allergies_pet
        FOREIGN KEY (pet_id)
        REFERENCES pets(id)
        ON DELETE RESTRICT,

    CONSTRAINT chk_pet_allergy_severity CHECK (
        severity IS NULL OR severity IN ('LOW','MODERATE','HIGH','CRITICAL')
    )
);

CREATE TABLE pet_conditions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    pet_id UUID NOT NULL,
    condition_name VARCHAR(200) NOT NULL,
    description TEXT,
    diagnosed_at DATE,
    resolved_at DATE,
    is_chronic BOOLEAN NOT NULL DEFAULT FALSE,
    status VARCHAR(30) NOT NULL DEFAULT 'ACTIVE',
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at TIMESTAMPTZ,

    CONSTRAINT fk_pet_conditions_pet
        FOREIGN KEY (pet_id)
        REFERENCES pets(id)
        ON DELETE RESTRICT,

    CONSTRAINT chk_pet_condition_status CHECK (
        status IN ('ACTIVE','CONTROLLED','RESOLVED','UNKNOWN')
    )
);

-- ============================================================
-- 7. CITAS
-- ============================================================

CREATE TABLE appointments (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    appointment_number VARCHAR(100) NOT NULL UNIQUE,
    pet_id UUID NOT NULL,
    owner_id UUID NOT NULL,
    clinic_id UUID NOT NULL,
    clinic_location_id UUID,
    veterinarian_id UUID,
    specialty_id UUID,
    requested_service_id UUID,
    requested_by UUID NOT NULL,
    requested_by_role VARCHAR(50),
    reason TEXT,
    additional_information TEXT,
    requested_start_at TIMESTAMPTZ NOT NULL,
    confirmed_start_at TIMESTAMPTZ,
    estimated_end_at TIMESTAMPTZ,
    pickup_required BOOLEAN NOT NULL DEFAULT FALSE,
    pickup_address_id UUID,
    pickup_address_snapshot JSONB,
    pickup_details TEXT,
    status VARCHAR(40) NOT NULL DEFAULT 'REQUESTED',
    clinic_confirmation_status VARCHAR(30) NOT NULL DEFAULT 'PENDING',
    client_confirmation_status VARCHAR(30) NOT NULL DEFAULT 'PENDING',
    operations_user_id UUID,
    cancellation_reason TEXT,
    cancelled_by UUID,
    cancelled_at TIMESTAMPTZ,
    completed_at TIMESTAMPTZ,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at TIMESTAMPTZ,

    CONSTRAINT fk_appointments_pet
        FOREIGN KEY (pet_id)
        REFERENCES pets(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_appointments_owner
        FOREIGN KEY (owner_id)
        REFERENCES users(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_appointments_clinic
        FOREIGN KEY (clinic_id)
        REFERENCES clinics(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_appointments_clinic_location
        FOREIGN KEY (clinic_location_id)
        REFERENCES clinic_locations(id)
        ON DELETE SET NULL,

    CONSTRAINT fk_appointments_veterinarian
        FOREIGN KEY (veterinarian_id)
        REFERENCES veterinarians(id)
        ON DELETE SET NULL,

    CONSTRAINT fk_appointments_specialty
        FOREIGN KEY (specialty_id)
        REFERENCES specialties(id)
        ON DELETE SET NULL,

    CONSTRAINT fk_appointments_service
        FOREIGN KEY (requested_service_id)
        REFERENCES clinic_services(id)
        ON DELETE SET NULL,

    CONSTRAINT fk_appointments_requested_by
        FOREIGN KEY (requested_by)
        REFERENCES users(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_appointments_pickup_address
        FOREIGN KEY (pickup_address_id)
        REFERENCES user_addresses(id)
        ON DELETE SET NULL,

    CONSTRAINT fk_appointments_operations_user
        FOREIGN KEY (operations_user_id)
        REFERENCES users(id)
        ON DELETE SET NULL,

    CONSTRAINT fk_appointments_cancelled_by
        FOREIGN KEY (cancelled_by)
        REFERENCES users(id)
        ON DELETE SET NULL,

    CONSTRAINT chk_appointment_status CHECK (
        status IN (
            'REQUESTED','WAITING_OPERATIONS','CONTACTING_CLINIC',
            'WAITING_CLIENT_APPROVAL','CONFIRMED','IN_PROGRESS',
            'COMPLETED','CANCELLED','NO_SHOW','REJECTED'
        )
    ),

    CONSTRAINT chk_appointment_clinic_confirmation CHECK (
        clinic_confirmation_status IN ('PENDING','CONFIRMED','REJECTED')
    ),

    CONSTRAINT chk_appointment_client_confirmation CHECK (
        client_confirmation_status IN ('PENDING','APPROVED','REJECTED','NOT_REQUIRED')
    )
);

CREATE INDEX idx_appointments_pet ON appointments(pet_id);
CREATE INDEX idx_appointments_owner ON appointments(owner_id);
CREATE INDEX idx_appointments_clinic ON appointments(clinic_id);
CREATE INDEX idx_appointments_vet ON appointments(veterinarian_id);
CREATE INDEX idx_appointments_status ON appointments(status);
CREATE INDEX idx_appointments_requested_start ON appointments(requested_start_at);

CREATE TABLE appointment_proposals (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    appointment_id UUID NOT NULL,
    proposed_by UUID NOT NULL,
    original_start_at TIMESTAMPTZ,
    proposed_start_at TIMESTAMPTZ NOT NULL,
    reason TEXT,
    status VARCHAR(30) NOT NULL DEFAULT 'PENDING',
    expires_at TIMESTAMPTZ,
    responded_at TIMESTAMPTZ,
    response_by UUID,
    rejection_reason TEXT,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at TIMESTAMPTZ,

    CONSTRAINT fk_appointment_proposals_appointment
        FOREIGN KEY (appointment_id)
        REFERENCES appointments(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_appointment_proposals_proposed_by
        FOREIGN KEY (proposed_by)
        REFERENCES users(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_appointment_proposals_response_by
        FOREIGN KEY (response_by)
        REFERENCES users(id)
        ON DELETE SET NULL,

    CONSTRAINT chk_appointment_proposal_status CHECK (
        status IN ('PENDING','APPROVED','REJECTED','EXPIRED','CANCELLED')
    )
);

CREATE INDEX idx_appointment_proposals_appointment ON appointment_proposals(appointment_id);
CREATE INDEX idx_appointment_proposals_status ON appointment_proposals(status);

CREATE TABLE appointment_status_history (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    appointment_id UUID NOT NULL,
    previous_status VARCHAR(40),
    new_status VARCHAR(40) NOT NULL,
    changed_by UUID,
    reason TEXT,
    changed_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at TIMESTAMPTZ,

    CONSTRAINT fk_appointment_status_history_appointment
        FOREIGN KEY (appointment_id)
        REFERENCES appointments(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_appointment_status_history_changed_by
        FOREIGN KEY (changed_by)
        REFERENCES users(id)
        ON DELETE SET NULL
);

CREATE INDEX idx_appointment_status_history_appointment ON appointment_status_history(appointment_id);

CREATE TABLE appointment_notes (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    appointment_id UUID NOT NULL,
    author_id UUID NOT NULL,
    note_type VARCHAR(50),
    note TEXT NOT NULL,
    internal_only BOOLEAN NOT NULL DEFAULT TRUE,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at TIMESTAMPTZ,

    CONSTRAINT fk_appointment_notes_appointment
        FOREIGN KEY (appointment_id)
        REFERENCES appointments(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_appointment_notes_author
        FOREIGN KEY (author_id)
        REFERENCES users(id)
        ON DELETE RESTRICT
);

-- ============================================================
-- 8. HISTORIAL MÉDICO
-- ============================================================

CREATE TABLE medical_records (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    record_number VARCHAR(100) NOT NULL UNIQUE,
    pet_id UUID NOT NULL,
    appointment_id UUID,
    clinic_id UUID NOT NULL,
    veterinarian_id UUID,
    record_type VARCHAR(40) NOT NULL,
    title VARCHAR(200) NOT NULL,
    consultation_reason TEXT,
    physical_exam TEXT,
    diagnosis_summary TEXT,
    recommendations TEXT,
    next_followup_at TIMESTAMPTZ,
    followup_reason TEXT,
    recorded_by UUID NOT NULL,
    recorded_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    status VARCHAR(30) NOT NULL DEFAULT 'DRAFT',
    is_locked BOOLEAN NOT NULL DEFAULT FALSE,
    locked_at TIMESTAMPTZ,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at TIMESTAMPTZ,

    CONSTRAINT fk_medical_records_pet
        FOREIGN KEY (pet_id)
        REFERENCES pets(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_medical_records_appointment
        FOREIGN KEY (appointment_id)
        REFERENCES appointments(id)
        ON DELETE SET NULL,

    CONSTRAINT fk_medical_records_clinic
        FOREIGN KEY (clinic_id)
        REFERENCES clinics(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_medical_records_veterinarian
        FOREIGN KEY (veterinarian_id)
        REFERENCES veterinarians(id)
        ON DELETE SET NULL,

    CONSTRAINT fk_medical_records_recorded_by
        FOREIGN KEY (recorded_by)
        REFERENCES users(id)
        ON DELETE RESTRICT,

    CONSTRAINT chk_medical_record_type CHECK (
        record_type IN (
            'CONSULTATION','EMERGENCY','FOLLOW_UP','VACCINATION',
            'SURGERY','HOSPITALIZATION','PROCEDURE','OTHER'
        )
    ),

    CONSTRAINT chk_medical_record_status CHECK (
        status IN ('DRAFT','FINAL','AMENDED','VOID')
    )
);

CREATE INDEX idx_medical_records_pet ON medical_records(pet_id);
CREATE INDEX idx_medical_records_appointment ON medical_records(appointment_id);
CREATE INDEX idx_medical_records_clinic ON medical_records(clinic_id);
CREATE INDEX idx_medical_records_recorded_at ON medical_records(recorded_at);

CREATE TABLE medical_vitals (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    medical_record_id UUID NOT NULL,
    pet_id UUID NOT NULL,
    weight_kg NUMERIC(6,2),
    temperature_c NUMERIC(4,1),
    heart_rate_bpm INTEGER,
    respiratory_rate_rpm INTEGER,
    blood_pressure_systolic INTEGER,
    blood_pressure_diastolic INTEGER,
    oxygen_saturation NUMERIC(5,2),
    recorded_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    recorded_by UUID,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at TIMESTAMPTZ,

    CONSTRAINT fk_medical_vitals_record
        FOREIGN KEY (medical_record_id)
        REFERENCES medical_records(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_medical_vitals_pet
        FOREIGN KEY (pet_id)
        REFERENCES pets(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_medical_vitals_recorded_by
        FOREIGN KEY (recorded_by)
        REFERENCES users(id)
        ON DELETE SET NULL,

    CONSTRAINT chk_medical_vitals_weight CHECK (
        weight_kg IS NULL OR weight_kg >= 0
    ),

    CONSTRAINT chk_medical_vitals_oxygen CHECK (
        oxygen_saturation IS NULL OR oxygen_saturation BETWEEN 0 AND 100
    )
);

CREATE TABLE diagnoses (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    medical_record_id UUID NOT NULL,
    pet_id UUID NOT NULL,
    diagnosis_name VARCHAR(255) NOT NULL,
    diagnosis_code VARCHAR(100),
    description TEXT,
    diagnosis_type VARCHAR(50),
    severity VARCHAR(30),
    confirmed BOOLEAN NOT NULL DEFAULT FALSE,
    diagnosed_by UUID,
    diagnosed_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    resolved_at TIMESTAMPTZ,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at TIMESTAMPTZ,

    CONSTRAINT fk_diagnoses_record
        FOREIGN KEY (medical_record_id)
        REFERENCES medical_records(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_diagnoses_pet
        FOREIGN KEY (pet_id)
        REFERENCES pets(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_diagnoses_diagnosed_by
        FOREIGN KEY (diagnosed_by)
        REFERENCES users(id)
        ON DELETE SET NULL,

    CONSTRAINT chk_diagnosis_severity CHECK (
        severity IS NULL OR severity IN ('LOW','MODERATE','HIGH','CRITICAL')
    )
);

-- ============================================================
-- 9. AUTORIZACIONES
-- ============================================================

CREATE TABLE payment_customers (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL,
    provider VARCHAR(50) NOT NULL,
    provider_customer_id VARCHAR(255) NOT NULL,
    currency CHAR(3) NOT NULL DEFAULT 'CRC',
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at TIMESTAMPTZ,

    CONSTRAINT fk_payment_customers_user
        FOREIGN KEY (user_id)
        REFERENCES users(id)
        ON DELETE RESTRICT,

    CONSTRAINT uq_payment_customer_provider UNIQUE (provider, provider_customer_id)
);

CREATE TABLE payment_methods (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL,
    payment_customer_id UUID NOT NULL,
    provider VARCHAR(50) NOT NULL,
    provider_payment_method_id VARCHAR(255) NOT NULL,
    type VARCHAR(30) NOT NULL DEFAULT 'CARD',
    brand VARCHAR(50),
    last4 CHAR(4),
    exp_month SMALLINT,
    exp_year SMALLINT,
    cardholder_name VARCHAR(200),
    is_default BOOLEAN NOT NULL DEFAULT FALSE,
    status VARCHAR(30) NOT NULL DEFAULT 'ACTIVE',
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at TIMESTAMPTZ,

    CONSTRAINT fk_payment_methods_user
        FOREIGN KEY (user_id)
        REFERENCES users(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_payment_methods_customer
        FOREIGN KEY (payment_customer_id)
        REFERENCES payment_customers(id)
        ON DELETE RESTRICT,

    CONSTRAINT chk_payment_method_month CHECK (
        exp_month IS NULL OR exp_month BETWEEN 1 AND 12
    ),

    CONSTRAINT chk_payment_method_status CHECK (
        status IN ('ACTIVE','EXPIRED','BLOCKED','REMOVED')
    ),

    CONSTRAINT uq_payment_method_provider UNIQUE (provider, provider_payment_method_id)
);

CREATE INDEX idx_payment_methods_user ON payment_methods(user_id);

CREATE TABLE service_authorizations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    authorization_number VARCHAR(100) NOT NULL UNIQUE,
    appointment_id UUID NOT NULL,
    pet_id UUID NOT NULL,
    owner_id UUID NOT NULL,
    clinic_id UUID NOT NULL,
    medical_record_id UUID,
    requested_by UUID NOT NULL,
    service_id UUID,
    procedure_name VARCHAR(200) NOT NULL,
    description TEXT,
    amount NUMERIC(12,2) NOT NULL,
    currency CHAR(3) NOT NULL DEFAULT 'CRC',
    status VARCHAR(30) NOT NULL DEFAULT 'PENDING',
    payment_method_id UUID,
    expires_at TIMESTAMPTZ,
    approved_at TIMESTAMPTZ,
    rejected_at TIMESTAMPTZ,
    responded_by UUID,
    rejection_reason TEXT,
    charged_at TIMESTAMPTZ,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at TIMESTAMPTZ,

    CONSTRAINT fk_service_authorizations_appointment
        FOREIGN KEY (appointment_id)
        REFERENCES appointments(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_service_authorizations_pet
        FOREIGN KEY (pet_id)
        REFERENCES pets(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_service_authorizations_owner
        FOREIGN KEY (owner_id)
        REFERENCES users(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_service_authorizations_clinic
        FOREIGN KEY (clinic_id)
        REFERENCES clinics(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_service_authorizations_medical_record
        FOREIGN KEY (medical_record_id)
        REFERENCES medical_records(id)
        ON DELETE SET NULL,

    CONSTRAINT fk_service_authorizations_requested_by
        FOREIGN KEY (requested_by)
        REFERENCES users(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_service_authorizations_service
        FOREIGN KEY (service_id)
        REFERENCES clinic_services(id)
        ON DELETE SET NULL,

    CONSTRAINT fk_service_authorizations_payment_method
        FOREIGN KEY (payment_method_id)
        REFERENCES payment_methods(id)
        ON DELETE SET NULL,

    CONSTRAINT fk_service_authorizations_responded_by
        FOREIGN KEY (responded_by)
        REFERENCES users(id)
        ON DELETE SET NULL,

    CONSTRAINT chk_service_authorization_amount CHECK (
        amount >= 0
    ),

    CONSTRAINT chk_service_authorization_status CHECK (
        status IN (
            'PENDING','APPROVED','REJECTED','EXPIRED','CANCELLED',
            'CHARGING','CHARGED','PAYMENT_FAILED'
        )
    )
);

CREATE INDEX idx_service_authorizations_appointment ON service_authorizations(appointment_id);
CREATE INDEX idx_service_authorizations_owner ON service_authorizations(owner_id);
CREATE INDEX idx_service_authorizations_status ON service_authorizations(status);

-- ============================================================
-- 10. PROCEDIMIENTOS Y RECETAS
-- ============================================================

CREATE TABLE medical_procedures (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    medical_record_id UUID NOT NULL,
    appointment_id UUID,
    pet_id UUID NOT NULL,
    clinic_id UUID NOT NULL,
    clinic_service_id UUID,
    name VARCHAR(200) NOT NULL,
    description TEXT,
    performed_by UUID,
    performed_at TIMESTAMPTZ,
    price NUMERIC(12,2),
    currency CHAR(3) NOT NULL DEFAULT 'CRC',
    authorization_id UUID,
    payment_status VARCHAR(30) NOT NULL DEFAULT 'PENDING',
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at TIMESTAMPTZ,

    CONSTRAINT fk_medical_procedures_record
        FOREIGN KEY (medical_record_id)
        REFERENCES medical_records(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_medical_procedures_appointment
        FOREIGN KEY (appointment_id)
        REFERENCES appointments(id)
        ON DELETE SET NULL,

    CONSTRAINT fk_medical_procedures_pet
        FOREIGN KEY (pet_id)
        REFERENCES pets(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_medical_procedures_clinic
        FOREIGN KEY (clinic_id)
        REFERENCES clinics(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_medical_procedures_service
        FOREIGN KEY (clinic_service_id)
        REFERENCES clinic_services(id)
        ON DELETE SET NULL,

    CONSTRAINT fk_medical_procedures_performed_by
        FOREIGN KEY (performed_by)
        REFERENCES users(id)
        ON DELETE SET NULL,

    CONSTRAINT fk_medical_procedures_authorization
        FOREIGN KEY (authorization_id)
        REFERENCES service_authorizations(id)
        ON DELETE SET NULL,

    CONSTRAINT chk_medical_procedure_price CHECK (
        price IS NULL OR price >= 0
    ),

    CONSTRAINT chk_medical_procedure_payment_status CHECK (
        payment_status IN ('PENDING','AUTHORIZED','PAID','FAILED','WAIVED','REFUNDED')
    )
);

CREATE TABLE prescriptions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    medical_record_id UUID NOT NULL,
    pet_id UUID NOT NULL,
    veterinarian_id UUID,
    issued_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    notes TEXT,
    status VARCHAR(30) NOT NULL DEFAULT 'ACTIVE',
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at TIMESTAMPTZ,

    CONSTRAINT fk_prescriptions_record
        FOREIGN KEY (medical_record_id)
        REFERENCES medical_records(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_prescriptions_pet
        FOREIGN KEY (pet_id)
        REFERENCES pets(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_prescriptions_veterinarian
        FOREIGN KEY (veterinarian_id)
        REFERENCES veterinarians(id)
        ON DELETE SET NULL,

    CONSTRAINT chk_prescription_status CHECK (
        status IN ('ACTIVE','COMPLETED','CANCELLED','EXPIRED')
    )
);

CREATE TABLE prescription_items (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    prescription_id UUID NOT NULL,
    medication_id UUID,
    medication_name VARCHAR(200) NOT NULL,
    dose VARCHAR(100),
    frequency VARCHAR(150),
    duration VARCHAR(150),
    route VARCHAR(100),
    instructions TEXT,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at TIMESTAMPTZ,

    CONSTRAINT fk_prescription_items_prescription
        FOREIGN KEY (prescription_id)
        REFERENCES prescriptions(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_prescription_items_medication
        FOREIGN KEY (medication_id)
        REFERENCES medications(id)
        ON DELETE SET NULL
);

-- ============================================================
-- 11. VACUNAS
-- ============================================================

CREATE TABLE vaccinations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    medical_record_id UUID,
    pet_id UUID NOT NULL,
    clinic_id UUID NOT NULL,
    veterinarian_id UUID,
    vaccine_name VARCHAR(200) NOT NULL,
    manufacturer VARCHAR(150),
    lot_number VARCHAR(150),
    dose VARCHAR(100),
    route VARCHAR(100),
    applied_at TIMESTAMPTZ NOT NULL,
    expires_at DATE,
    next_dose_at DATE,
    certificate_file_id UUID,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at TIMESTAMPTZ,

    CONSTRAINT fk_vaccinations_record
        FOREIGN KEY (medical_record_id)
        REFERENCES medical_records(id)
        ON DELETE SET NULL,

    CONSTRAINT fk_vaccinations_pet
        FOREIGN KEY (pet_id)
        REFERENCES pets(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_vaccinations_clinic
        FOREIGN KEY (clinic_id)
        REFERENCES clinics(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_vaccinations_veterinarian
        FOREIGN KEY (veterinarian_id)
        REFERENCES veterinarians(id)
        ON DELETE SET NULL
);

CREATE INDEX idx_vaccinations_pet ON vaccinations(pet_id);
CREATE INDEX idx_vaccinations_next_dose ON vaccinations(next_dose_at);

-- ============================================================
-- 12. EXÁMENES
-- ============================================================

CREATE TABLE exams (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    exam_number VARCHAR(100) NOT NULL UNIQUE,
    pet_id UUID NOT NULL,
    owner_id UUID NOT NULL,
    appointment_id UUID,
    medical_record_id UUID,
    clinic_id UUID NOT NULL,
    veterinarian_id UUID,
    exam_type_id UUID NOT NULL,
    requested_by UUID NOT NULL,
    performed_by UUID,
    name VARCHAR(200) NOT NULL,
    description TEXT,
    ordered_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    performed_at TIMESTAMPTZ,
    result_available_at TIMESTAMPTZ,
    result_summary TEXT,
    status VARCHAR(40) NOT NULL DEFAULT 'REQUESTED',
    authorization_id UUID,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at TIMESTAMPTZ,

    CONSTRAINT fk_exams_pet
        FOREIGN KEY (pet_id)
        REFERENCES pets(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_exams_owner
        FOREIGN KEY (owner_id)
        REFERENCES users(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_exams_appointment
        FOREIGN KEY (appointment_id)
        REFERENCES appointments(id)
        ON DELETE SET NULL,

    CONSTRAINT fk_exams_medical_record
        FOREIGN KEY (medical_record_id)
        REFERENCES medical_records(id)
        ON DELETE SET NULL,

    CONSTRAINT fk_exams_clinic
        FOREIGN KEY (clinic_id)
        REFERENCES clinics(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_exams_veterinarian
        FOREIGN KEY (veterinarian_id)
        REFERENCES veterinarians(id)
        ON DELETE SET NULL,

    CONSTRAINT fk_exams_type
        FOREIGN KEY (exam_type_id)
        REFERENCES exam_types(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_exams_requested_by
        FOREIGN KEY (requested_by)
        REFERENCES users(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_exams_performed_by
        FOREIGN KEY (performed_by)
        REFERENCES users(id)
        ON DELETE SET NULL,

    CONSTRAINT fk_exams_authorization
        FOREIGN KEY (authorization_id)
        REFERENCES service_authorizations(id)
        ON DELETE SET NULL,

    CONSTRAINT chk_exam_status CHECK (
        status IN (
            'REQUESTED','WAITING_AUTHORIZATION','AUTHORIZED','SCHEDULED',
            'IN_PROGRESS','RESULT_PENDING','RESULT_AVAILABLE',
            'REVIEWED','CANCELLED'
        )
    )
);

CREATE INDEX idx_exams_pet ON exams(pet_id);
CREATE INDEX idx_exams_clinic ON exams(clinic_id);
CREATE INDEX idx_exams_status ON exams(status);
CREATE INDEX idx_exams_medical_record ON exams(medical_record_id);

-- ============================================================
-- 13. ARCHIVOS S3
-- ============================================================

CREATE TABLE files (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    entity_type VARCHAR(50),
    entity_id UUID,
    pet_id UUID NOT NULL,
    owner_id UUID NOT NULL,
    clinic_id UUID,
    medical_record_id UUID,
    appointment_id UUID,
    exam_id UUID,
    uploaded_by UUID NOT NULL,
    file_name VARCHAR(255) NOT NULL,
    original_file_name VARCHAR(255),
    mime_type VARCHAR(150),
    file_size_bytes BIGINT,
    s3_bucket VARCHAR(255) NOT NULL,
    s3_key TEXT NOT NULL,
    checksum VARCHAR(255),
    category VARCHAR(80),
    description TEXT,
    uploaded_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    is_private BOOLEAN NOT NULL DEFAULT TRUE,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at TIMESTAMPTZ,

    CONSTRAINT fk_files_pet
        FOREIGN KEY (pet_id)
        REFERENCES pets(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_files_owner
        FOREIGN KEY (owner_id)
        REFERENCES users(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_files_clinic
        FOREIGN KEY (clinic_id)
        REFERENCES clinics(id)
        ON DELETE SET NULL,

    CONSTRAINT fk_files_medical_record
        FOREIGN KEY (medical_record_id)
        REFERENCES medical_records(id)
        ON DELETE SET NULL,

    CONSTRAINT fk_files_appointment
        FOREIGN KEY (appointment_id)
        REFERENCES appointments(id)
        ON DELETE SET NULL,

    CONSTRAINT fk_files_exam
        FOREIGN KEY (exam_id)
        REFERENCES exams(id)
        ON DELETE SET NULL,

    CONSTRAINT fk_files_uploaded_by
        FOREIGN KEY (uploaded_by)
        REFERENCES users(id)
        ON DELETE RESTRICT,

    CONSTRAINT chk_file_size CHECK (
        file_size_bytes IS NULL OR file_size_bytes >= 0
    ),

    CONSTRAINT uq_files_s3_object UNIQUE (s3_bucket, s3_key)
);

CREATE INDEX idx_files_pet ON files(pet_id);
CREATE INDEX idx_files_record ON files(medical_record_id);
CREATE INDEX idx_files_exam ON files(exam_id);

ALTER TABLE vaccinations
    ADD CONSTRAINT fk_vaccinations_certificate_file
    FOREIGN KEY (certificate_file_id)
    REFERENCES files(id)
    ON DELETE SET NULL;

-- ============================================================
-- 14. PAGOS
-- ============================================================

CREATE TABLE payments (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    payment_number VARCHAR(100) NOT NULL UNIQUE,
    user_id UUID NOT NULL,
    pet_id UUID,
    clinic_id UUID NOT NULL,
    appointment_id UUID,
    authorization_id UUID,
    payment_method_id UUID,
    subtotal NUMERIC(12,2) NOT NULL DEFAULT 0,
    tax NUMERIC(12,2) NOT NULL DEFAULT 0,
    total NUMERIC(12,2) NOT NULL,
    currency CHAR(3) NOT NULL DEFAULT 'CRC',
    provider_payment_id VARCHAR(255),
    status VARCHAR(30) NOT NULL DEFAULT 'PENDING',
    failure_code VARCHAR(100),
    failure_message TEXT,
    paid_at TIMESTAMPTZ,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at TIMESTAMPTZ,

    CONSTRAINT fk_payments_user
        FOREIGN KEY (user_id)
        REFERENCES users(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_payments_pet
        FOREIGN KEY (pet_id)
        REFERENCES pets(id)
        ON DELETE SET NULL,

    CONSTRAINT fk_payments_clinic
        FOREIGN KEY (clinic_id)
        REFERENCES clinics(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_payments_appointment
        FOREIGN KEY (appointment_id)
        REFERENCES appointments(id)
        ON DELETE SET NULL,

    CONSTRAINT fk_payments_authorization
        FOREIGN KEY (authorization_id)
        REFERENCES service_authorizations(id)
        ON DELETE SET NULL,

    CONSTRAINT fk_payments_method
        FOREIGN KEY (payment_method_id)
        REFERENCES payment_methods(id)
        ON DELETE SET NULL,

    CONSTRAINT chk_payment_amounts CHECK (
        subtotal >= 0 AND tax >= 0 AND total >= 0
    ),

    CONSTRAINT chk_payment_status CHECK (
        status IN (
            'PENDING','PROCESSING','PAID','FAILED',
            'CANCELLED','REFUNDED','PARTIALLY_REFUNDED'
        )
    )
);

CREATE INDEX idx_payments_user ON payments(user_id);
CREATE INDEX idx_payments_appointment ON payments(appointment_id);
CREATE INDEX idx_payments_status ON payments(status);

CREATE TABLE payment_items (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    payment_id UUID NOT NULL,
    service_id UUID,
    description VARCHAR(255) NOT NULL,
    quantity NUMERIC(10,2) NOT NULL DEFAULT 1,
    unit_price NUMERIC(12,2) NOT NULL,
    total NUMERIC(12,2) NOT NULL,
    authorization_id UUID,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at TIMESTAMPTZ,

    CONSTRAINT fk_payment_items_payment
        FOREIGN KEY (payment_id)
        REFERENCES payments(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_payment_items_service
        FOREIGN KEY (service_id)
        REFERENCES clinic_services(id)
        ON DELETE SET NULL,

    CONSTRAINT fk_payment_items_authorization
        FOREIGN KEY (authorization_id)
        REFERENCES service_authorizations(id)
        ON DELETE SET NULL,

    CONSTRAINT chk_payment_item_quantity CHECK (
        quantity > 0
    ),

    CONSTRAINT chk_payment_item_values CHECK (
        unit_price >= 0 AND total >= 0
    )
);

CREATE TABLE refunds (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    payment_id UUID NOT NULL,
    amount NUMERIC(12,2) NOT NULL,
    reason TEXT,
    requested_by UUID NOT NULL,
    provider_refund_id VARCHAR(255),
    status VARCHAR(30) NOT NULL DEFAULT 'PENDING',
    refunded_at TIMESTAMPTZ,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at TIMESTAMPTZ,

    CONSTRAINT fk_refunds_payment
        FOREIGN KEY (payment_id)
        REFERENCES payments(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_refunds_requested_by
        FOREIGN KEY (requested_by)
        REFERENCES users(id)
        ON DELETE RESTRICT,

    CONSTRAINT chk_refund_amount CHECK (
        amount > 0
    ),

    CONSTRAINT chk_refund_status CHECK (
        status IN ('PENDING','PROCESSING','REFUNDED','FAILED','CANCELLED')
    )
);

-- ============================================================
-- 15. EMERGENCIAS
-- ============================================================

CREATE TABLE emergencies (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    emergency_number VARCHAR(100) NOT NULL UNIQUE,
    pet_id UUID NOT NULL,
    owner_id UUID NOT NULL,
    emergency_type VARCHAR(80),
    description TEXT NOT NULL,
    priority VARCHAR(30) NOT NULL DEFAULT 'URGENT',
    pickup_latitude NUMERIC(10,7),
    pickup_longitude NUMERIC(10,7),
    pickup_address TEXT,
    pickup_details TEXT,
    clinic_id UUID,
    assigned_operations_user UUID,
    status VARCHAR(40) NOT NULL DEFAULT 'REQUESTED',
    requested_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    accepted_at TIMESTAMPTZ,
    dispatched_at TIMESTAMPTZ,
    arrived_at TIMESTAMPTZ,
    completed_at TIMESTAMPTZ,
    cancelled_at TIMESTAMPTZ,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at TIMESTAMPTZ,

    CONSTRAINT fk_emergencies_pet
        FOREIGN KEY (pet_id)
        REFERENCES pets(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_emergencies_owner
        FOREIGN KEY (owner_id)
        REFERENCES users(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_emergencies_clinic
        FOREIGN KEY (clinic_id)
        REFERENCES clinics(id)
        ON DELETE SET NULL,

    CONSTRAINT fk_emergencies_operations_user
        FOREIGN KEY (assigned_operations_user)
        REFERENCES users(id)
        ON DELETE SET NULL,

    CONSTRAINT chk_emergency_priority CHECK (
        priority IN ('NORMAL','IMPORTANT','URGENT','EMERGENCY')
    ),

    CONSTRAINT chk_emergency_status CHECK (
        status IN (
            'REQUESTED','REVIEWING','ASSIGNED','AMBULANCE_DISPATCHED',
            'ARRIVED','TRANSPORTING','AT_CLINIC','COMPLETED','CANCELLED'
        )
    )
);

CREATE INDEX idx_emergencies_status ON emergencies(status);
CREATE INDEX idx_emergencies_priority ON emergencies(priority);
CREATE INDEX idx_emergencies_pet ON emergencies(pet_id);

-- ============================================================
-- 16. NOTIFICACIONES
-- ============================================================

CREATE TABLE notifications (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL,
    type VARCHAR(80) NOT NULL,
    category VARCHAR(80),
    priority VARCHAR(30) NOT NULL DEFAULT 'NORMAL',
    title VARCHAR(200) NOT NULL,
    message TEXT NOT NULL,
    entity_type VARCHAR(80),
    entity_id UUID,
    action_url TEXT,
    read_at TIMESTAMPTZ,
    expires_at TIMESTAMPTZ,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at TIMESTAMPTZ,

    CONSTRAINT fk_notifications_user
        FOREIGN KEY (user_id)
        REFERENCES users(id)
        ON DELETE RESTRICT,

    CONSTRAINT chk_notification_priority CHECK (
        priority IN ('LOW','NORMAL','IMPORTANT','URGENT','EMERGENCY')
    )
);

CREATE INDEX idx_notifications_user ON notifications(user_id);
CREATE INDEX idx_notifications_user_unread ON notifications(user_id, read_at);
CREATE INDEX idx_notifications_created_at ON notifications(created_at DESC);

CREATE TABLE notification_deliveries (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    notification_id UUID NOT NULL,
    channel VARCHAR(30) NOT NULL,
    destination VARCHAR(255),
    provider VARCHAR(80),
    provider_message_id VARCHAR(255),
    status VARCHAR(30) NOT NULL DEFAULT 'PENDING',
    sent_at TIMESTAMPTZ,
    delivered_at TIMESTAMPTZ,
    failed_at TIMESTAMPTZ,
    failure_reason TEXT,
    retry_count INTEGER NOT NULL DEFAULT 0,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at TIMESTAMPTZ,

    CONSTRAINT fk_notification_deliveries_notification
        FOREIGN KEY (notification_id)
        REFERENCES notifications(id)
        ON DELETE RESTRICT,

    CONSTRAINT chk_notification_channel CHECK (
        channel IN ('IN_APP','PUSH','EMAIL','WHATSAPP')
    ),

    CONSTRAINT chk_notification_delivery_status CHECK (
        status IN ('PENDING','SENT','DELIVERED','FAILED')
    )
);

CREATE TABLE notification_preferences (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL,
    notification_type VARCHAR(80) NOT NULL,
    push_enabled BOOLEAN NOT NULL DEFAULT TRUE,
    email_enabled BOOLEAN NOT NULL DEFAULT TRUE,
    whatsapp_enabled BOOLEAN NOT NULL DEFAULT TRUE,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at TIMESTAMPTZ,

    CONSTRAINT fk_notification_preferences_user
        FOREIGN KEY (user_id)
        REFERENCES users(id)
        ON DELETE RESTRICT,

    CONSTRAINT uq_notification_preference UNIQUE (user_id, notification_type)
);

CREATE TABLE device_tokens (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL,
    device_id VARCHAR(255),
    expo_push_token VARCHAR(255) NOT NULL UNIQUE,
    platform VARCHAR(30),
    device_name VARCHAR(150),
    last_seen_at TIMESTAMPTZ,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at TIMESTAMPTZ,

    CONSTRAINT fk_device_tokens_user
        FOREIGN KEY (user_id)
        REFERENCES users(id)
        ON DELETE RESTRICT,

    CONSTRAINT chk_device_platform CHECK (
        platform IS NULL OR platform IN ('IOS','ANDROID','WEB')
    )
);

-- ============================================================
-- 17. ACCESO A HISTORIAL MÉDICO
-- ============================================================

CREATE TABLE pet_medical_access (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    pet_id UUID NOT NULL,
    granted_by_user_id UUID NOT NULL,
    clinic_id UUID NOT NULL,
    access_type VARCHAR(50) NOT NULL DEFAULT 'CLINIC_CARE',
    can_view_history BOOLEAN NOT NULL DEFAULT TRUE,
    can_view_files BOOLEAN NOT NULL DEFAULT TRUE,
    can_download_files BOOLEAN NOT NULL DEFAULT TRUE,
    can_add_records BOOLEAN NOT NULL DEFAULT TRUE,
    granted_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    expires_at TIMESTAMPTZ,
    revoked_at TIMESTAMPTZ,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at TIMESTAMPTZ,

    CONSTRAINT fk_pet_medical_access_pet
        FOREIGN KEY (pet_id)
        REFERENCES pets(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_pet_medical_access_granted_by
        FOREIGN KEY (granted_by_user_id)
        REFERENCES users(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_pet_medical_access_clinic
        FOREIGN KEY (clinic_id)
        REFERENCES clinics(id)
        ON DELETE RESTRICT
);

CREATE INDEX idx_pet_medical_access_pet ON pet_medical_access(pet_id);
CREATE INDEX idx_pet_medical_access_clinic ON pet_medical_access(clinic_id);

-- ============================================================
-- 18. AUDITORÍA
-- ============================================================

CREATE TABLE audit_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID,
    role_code VARCHAR(50),
    clinic_id UUID,
    action VARCHAR(100) NOT NULL,
    entity_type VARCHAR(80) NOT NULL,
    entity_id UUID,
    previous_data JSONB,
    new_data JSONB,
    ip_address INET,
    user_agent TEXT,
    request_id UUID,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT fk_audit_logs_user
        FOREIGN KEY (user_id)
        REFERENCES users(id)
        ON DELETE SET NULL,

    CONSTRAINT fk_audit_logs_clinic
        FOREIGN KEY (clinic_id)
        REFERENCES clinics(id)
        ON DELETE SET NULL
);

CREATE INDEX idx_audit_logs_user ON audit_logs(user_id);
CREATE INDEX idx_audit_logs_entity ON audit_logs(entity_type, entity_id);
CREATE INDEX idx_audit_logs_created_at ON audit_logs(created_at DESC);

-- ============================================================
-- 19. TRIGGER GLOBAL updated_at
-- ============================================================

CREATE OR REPLACE FUNCTION set_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DO $$
DECLARE
    t TEXT;
BEGIN
    FOREACH t IN ARRAY ARRAY[
        'roles','permissions','specialties','exam_types','medications',
        'users','role_permissions','emergency_contacts','user_addresses',
        'clinics','clinic_locations','clinic_hours','clinic_specialties',
        'clinic_services','user_roles','veterinarians','veterinarian_clinics',
        'pets','pet_owners','pet_allergies','pet_conditions',
        'appointments','appointment_proposals','appointment_status_history',
        'appointment_notes','medical_records','medical_vitals','diagnoses',
        'payment_customers','payment_methods','service_authorizations',
        'medical_procedures','prescriptions','prescription_items',
        'vaccinations','exams','files','payments','payment_items','refunds',
        'emergencies','notifications','notification_deliveries',
        'notification_preferences','device_tokens','pet_medical_access'
    ]
    LOOP
        EXECUTE format(
            'CREATE TRIGGER trg_%I_updated_at
             BEFORE UPDATE ON %I
             FOR EACH ROW
             EXECUTE FUNCTION set_updated_at();',
            t, t
        );
    END LOOP;
END;
$$;

-- ============================================================
-- 20. DATOS BASE - ROLES
-- ============================================================

INSERT INTO roles (code, name, description, is_system_role)
VALUES
('CLIENT', 'Cliente', 'Dueño o responsable de mascotas', TRUE),
('VETERINARIAN', 'Veterinario', 'Profesional veterinario', TRUE),
('CLINIC_ADMIN', 'Administrador de clínica', 'Administra una clínica', TRUE),
('CLINIC_STAFF', 'Personal de clínica', 'Personal operativo de clínica', TRUE),
('OPERATIONS', 'Operaciones', 'Usuarios como Andrea con acceso operacional global', TRUE),
('MASTER_ADMIN', 'Administrador maestro', 'Control completo de la plataforma', TRUE)
ON CONFLICT (code) DO NOTHING;

-- ============================================================
-- 21. DATOS BASE - PERMISOS
-- ============================================================

INSERT INTO permissions (code, name, module)
VALUES
('APPOINTMENT_CREATE', 'Crear citas', 'appointments'),
('APPOINTMENT_VIEW_ALL', 'Ver todas las citas', 'appointments'),
('APPOINTMENT_CONFIRM', 'Confirmar citas', 'appointments'),
('APPOINTMENT_PROPOSE_CHANGE', 'Proponer cambios de cita', 'appointments'),
('MEDICAL_RECORD_CREATE', 'Crear historial médico', 'medical'),
('MEDICAL_RECORD_VIEW', 'Ver historial médico', 'medical'),
('MEDICAL_RECORD_VIEW_ALL', 'Ver todos los historiales', 'medical'),
('EXAM_CREATE', 'Crear exámenes', 'exams'),
('EXAM_UPLOAD', 'Subir resultados de exámenes', 'exams'),
('EXAM_DOWNLOAD', 'Descargar exámenes', 'exams'),
('CLINIC_CREATE', 'Crear clínicas', 'clinics'),
('CLINIC_EDIT', 'Editar clínicas', 'clinics'),
('CLINIC_SERVICE_MANAGE', 'Administrar servicios de clínica', 'clinics'),
('AUTHORIZATION_CREATE', 'Solicitar autorización de servicio', 'authorizations'),
('AUTHORIZATION_APPROVE', 'Aprobar autorización', 'authorizations'),
('PAYMENT_VIEW', 'Ver pagos', 'payments'),
('PAYMENT_REFUND', 'Crear reembolsos', 'payments'),
('EMERGENCY_MANAGE', 'Administrar emergencias', 'emergencies'),
('USER_MANAGE', 'Administrar usuarios', 'users'),
('ROLE_MANAGE', 'Administrar roles y permisos', 'security')
ON CONFLICT (code) DO NOTHING;

-- ============================================================
-- FIN
-- ============================================================

COMMIT;
