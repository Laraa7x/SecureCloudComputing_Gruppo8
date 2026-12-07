
-- =====================================================
-- GLUCOSE PREDICTION SYSTEM
-- Database: PostgreSQL 16
-- Initial schema: 11 tables
-- =====================================================

-- 1. USERS
CREATE TABLE IF NOT EXISTS users (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    email VARCHAR(255) NOT NULL UNIQUE,
    password_hash TEXT NOT NULL,
    role VARCHAR(30) NOT NULL
        CHECK (role IN (
            'ADMIN',
            'LOCAL_DOCTOR',
            'PATIENT',
            'SPECIALIST_DOCTOR'
        )),
    status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE'
        CHECK (status IN ('ACTIVE', 'INACTIVE', 'LOCKED')),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 2. PATIENTS
CREATE TABLE IF NOT EXISTS patients (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL UNIQUE REFERENCES users(id),
    date_of_birth DATE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 3. DOCTOR_PATIENTS
CREATE TABLE IF NOT EXISTS doctor_patients (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    doctor_user_id UUID NOT NULL REFERENCES users(id),
    patient_id UUID NOT NULL REFERENCES patients(id),
    assigned_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    revoked_at TIMESTAMPTZ,
    CHECK (revoked_at IS NULL OR revoked_at >= assigned_at)
);

-- 4. SPECIALIST_GRANTS
CREATE TABLE IF NOT EXISTS specialist_grants (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    specialist_user_id UUID NOT NULL REFERENCES users(id),
    patient_id UUID NOT NULL REFERENCES patients(id),
    granted_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    revoked_at TIMESTAMPTZ,
    CHECK (revoked_at IS NULL OR revoked_at >= granted_at)
);

-- 5. GLUCOSE_MEASUREMENTS
CREATE TABLE IF NOT EXISTS glucose_measurements (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    patient_id UUID NOT NULL REFERENCES patients(id),
    glucose_mg_dl NUMERIC(6,2) NOT NULL
        CHECK (glucose_mg_dl > 0),
    measured_at TIMESTAMPTZ NOT NULL,
    source VARCHAR(20) NOT NULL
        CHECK (source IN ('MANUAL', 'CGM', 'OTHER')),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 6. MEALS
CREATE TABLE IF NOT EXISTS meals (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    patient_id UUID NOT NULL REFERENCES patients(id),
    consumed_at TIMESTAMPTZ NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 7. MEAL_ITEMS
CREATE TABLE IF NOT EXISTS meal_items (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    meal_id UUID NOT NULL REFERENCES meals(id) ON DELETE CASCADE,
    description VARCHAR(255) NOT NULL,
    carbohydrates_g NUMERIC(7,2) NOT NULL
        CHECK (carbohydrates_g >= 0)
);

-- 8. ML_MODELS
CREATE TABLE IF NOT EXISTS ml_models (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(150) NOT NULL,
    version VARCHAR(50) NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'TESTING'
        CHECK (status IN ('AVAILABLE', 'TESTING', 'RETIRED')),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (name, version)
);

-- 9. PATIENT_MODELS
CREATE TABLE IF NOT EXISTS patient_models (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    patient_id UUID NOT NULL REFERENCES patients(id),
    model_id UUID NOT NULL REFERENCES ml_models(id),
    assigned_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    revoked_at TIMESTAMPTZ,
    CHECK (revoked_at IS NULL OR revoked_at >= assigned_at)
);

-- 10. PREDICTIONS
CREATE TABLE IF NOT EXISTS predictions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    patient_id UUID NOT NULL REFERENCES patients(id),
    model_id UUID NOT NULL REFERENCES ml_models(id),
    predicted_glucose_mg_dl NUMERIC(6,2) NOT NULL
        CHECK (predicted_glucose_mg_dl > 0),
    generated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    target_time TIMESTAMPTZ NOT NULL,
    model_version VARCHAR(50) NOT NULL
);

-- 11. AUDIT_LOGS
CREATE TABLE IF NOT EXISTS audit_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES users(id) ON DELETE SET NULL,
    action VARCHAR(100) NOT NULL,
    resource_type VARCHAR(100),
    resource_id UUID,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- =====================================================
-- INDEXES
-- =====================================================

CREATE INDEX IF NOT EXISTS idx_doctor_patients_doctor
    ON doctor_patients(doctor_user_id);

CREATE INDEX IF NOT EXISTS idx_doctor_patients_patient
    ON doctor_patients(patient_id);

CREATE UNIQUE INDEX IF NOT EXISTS uq_doctor_patient_active
    ON doctor_patients(doctor_user_id, patient_id)
    WHERE revoked_at IS NULL;

CREATE INDEX IF NOT EXISTS idx_specialist_grants_patient
    ON specialist_grants(patient_id);

CREATE UNIQUE INDEX IF NOT EXISTS uq_specialist_patient_active
    ON specialist_grants(specialist_user_id, patient_id)
    WHERE revoked_at IS NULL;

CREATE INDEX IF NOT EXISTS idx_glucose_patient_time
    ON glucose_measurements(patient_id, measured_at DESC);

CREATE INDEX IF NOT EXISTS idx_meals_patient_time
    ON meals(patient_id, consumed_at DESC);

CREATE UNIQUE INDEX IF NOT EXISTS uq_patient_model_active
    ON patient_models(patient_id)
    WHERE revoked_at IS NULL;

CREATE INDEX IF NOT EXISTS idx_predictions_patient_time
    ON predictions(patient_id, generated_at DESC);

CREATE INDEX IF NOT EXISTS idx_audit_logs_user_time
    ON audit_logs(user_id, created_at DESC);

-- =====================================================
-- END OF INITIAL SCHEMA
-- =====================================================
