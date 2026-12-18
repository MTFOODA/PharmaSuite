BEGIN;

CREATE TABLE alembic_version (
    version_num VARCHAR(32) NOT NULL,
    CONSTRAINT alembic_version_pkc PRIMARY KEY (version_num)
);

-- Running upgrade  -> 20261218_01

CREATE TABLE profiles (
    id UUID NOT NULL,
    display_name VARCHAR(200),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL,
    PRIMARY KEY (id)
);

COMMENT ON TABLE profiles IS 'The profile ID is the verified Supabase authentication subject.';

CREATE TABLE pharmacies (
    id UUID DEFAULT gen_random_uuid() NOT NULL,
    name_en VARCHAR(200) NOT NULL,
    name_ar VARCHAR(200),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL,
    PRIMARY KEY (id),
    CONSTRAINT ck_pharmacy_name_en CHECK (length(btrim(name_en)) > 0)
);

CREATE TABLE pharmacy_memberships (
    pharmacy_id UUID NOT NULL,
    profile_id UUID NOT NULL,
    role VARCHAR(32) NOT NULL,
    is_active BOOLEAN DEFAULT false NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL,
    PRIMARY KEY (pharmacy_id, profile_id),
    CONSTRAINT ck_pharmacy_membership_role CHECK (role IN ('owner', 'pharmacist', 'cashier', 'warehouse_employee', 'delivery_employee')),
    FOREIGN KEY(pharmacy_id) REFERENCES pharmacies (id) ON DELETE RESTRICT,
    FOREIGN KEY(profile_id) REFERENCES profiles (id) ON DELETE RESTRICT
);

COMMENT ON TABLE pharmacy_memberships IS 'Membership activation and role changes require backend authorization.';

CREATE INDEX ix_pharmacy_memberships_profile_id ON pharmacy_memberships (profile_id);

INSERT INTO alembic_version (version_num) VALUES ('20261218_01') RETURNING alembic_version.version_num;

COMMIT;
