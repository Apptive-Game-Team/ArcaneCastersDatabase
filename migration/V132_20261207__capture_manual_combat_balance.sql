CREATE TABLE IF NOT EXISTS balance_lab_versions (
    version text PRIMARY KEY, ordinal integer[] NOT NULL UNIQUE, source text NOT NULL,
    parameters jsonb NOT NULL CHECK(jsonb_typeof(parameters)='object')
);
CREATE OR REPLACE FUNCTION balance_lab_capture_version(v text) RETURNS void LANGUAGE plpgsql AS $$
DECLARE captured jsonb;
BEGIN
    SELECT jsonb_object_agg(g.name||'.'||p.name,pv.value) INTO STRICT captured
    FROM parameter_values pv JOIN game_objects g ON g.id=pv.game_object_id JOIN parameters p ON p.id=pv.parameter_id;
    INSERT INTO balance_lab_versions VALUES(v,string_to_array(v,'.')::integer[],'migrated',captured)
    ON CONFLICT (version) DO NOTHING;
END $$;
SELECT balance_lab_capture_version('131.20261204');
-- V131에서 이미 조정한 fire_spirit.hp는 유지한다. magic_id 4개의 차이는 동일 카드를 가리키는 환경별 ID다.
-- no-tags: 기존 전투 정의의 수치만 동기화한다.
DO $baseline$
DECLARE r record; current_row parameter_values%ROWTYPE;
BEGIN
    FOR r IN SELECT * FROM (VALUES
        ('bomb_sprite', 'attack_interval', 2.5, 3),
        ('bomb_sprite', 'speed', 1.5, 1),
        ('boulder_strike', 'push_force', 7, 12),
        ('boulder_strike', 'sub_damage', 200, 250),
        ('crater', 'duration', 40, 20),
        ('crater', 'hp', 150, 250),
        ('crater', 'range', 6, 14),
        ('dragon_tower', 'attack_range', 18, 9),
        ('dragon_tower', 'hp', 400, 150),
        ('earth_call', 'mana_cost', 20, 5),
        ('earth_call', 'range', 8, 14),
        ('evil_ent', 'pull_mass_limit', 5, 4),
        ('evil_ent', 'sub_attack_interval', 5, 8),
        ('evil_ent', 'sub_damage', 400, 200),
        ('fire_shot', 'damage', 100, 150),
        ('fire_spirit', 'mana_cost', 40, 30),
        ('fire_spirit', 'quantity', 1, 2),
        ('frenzy_totem', 'buff_duration', 10, 4),
        ('frenzy_totem', 'mana_cost', 20, 30),
        ('grass_generator', 'mana_cost', 30, 15),
        ('meteor_shower', 'mana_cost', 70, 50),
        ('rock_drop', 'damage', 80, 140),
        ('sea_serpent', 'attack_interval', 3.5, 3),
        ('sea_serpent', 'damage', 60, 120),
        ('storm_rider', 'damage', 30, 40),
        ('storm_rider', 'hp', 220, 300),
        ('thunder_bird_swarm', 'mana_cost', 35, 25),
        ('tornado_strike', 'mana_cost', 70, 55),
        ('towerback', 'mana_cost', 35, 25),
        ('tree_golem', 'heal_amount', 1, 30),
        ('tree_golem', 'heal_interval', 1.5, 1),
        ('tree_golem', 'hp', 450, 900),
        ('zap_mouse', 'damage', 40, 30)
    ) AS x(obj, param, old_value, dev_value) LOOP
        SELECT pv.* INTO STRICT current_row FROM parameter_values pv
        JOIN game_objects g ON g.id=pv.game_object_id JOIN parameters p ON p.id=pv.parameter_id
        WHERE g.name=r.obj AND p.name=r.param FOR UPDATE OF pv;
        IF current_row.value IS NOT DISTINCT FROM r.dev_value::float8 THEN CONTINUE; END IF;
        IF current_row.value IS DISTINCT FROM r.old_value::float8 THEN
            RAISE EXCEPTION 'Unexpected %.%: %', r.obj,r.param,current_row.value;
        END IF;
        UPDATE parameter_values SET value=r.dev_value,updated_at=now() WHERE id=current_row.id;
    END LOOP;
END $baseline$;
SELECT balance_lab_capture_version('132.20261207');
