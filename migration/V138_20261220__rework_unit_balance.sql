-- 유닛의 전투 수치와 소환 수량을 조정하고, 과성장 중간 단계인 묘목 골렘을 등록한다.
INSERT INTO game_objects(name) VALUES ('sapling_golem') ON CONFLICT (name) DO NOTHING;

DO $$
DECLARE
    desired record;
    object_id bigint;
    parameter_id_to_update bigint;
BEGIN
    FOR desired IN SELECT * FROM (VALUES
        ('electric_spearman', 'damage', 63.0),
        ('electric_spearman', 'sub_damage', 32.0),
        ('electric_spearman', 'chain_radius', 2.0),
        ('rock_golem', 'mana_cost', 40.0),
        ('rock_golem', 'damage', 56.0),
        ('rock_golem', 'hp', 432.0),
        ('mini_rock_swarm', 'mana_cost', 20.0),
        ('mini_rock', 'quantity', 3.0),
        ('mini_rock', 'hp', 200.0),
        ('water_slime_swarm', 'mana_cost', 5.0),
        ('zap_mouse', 'hp', 100.0),
        ('zap_mouse', 'damage', 20.0),
        ('crater_carrier', 'damage', 100.0),
        ('crater_shell', 'radius', 1.0),
        ('crater_shell', 'speed', 4.0),
        ('storm_rider', 'hp', 330.0),
        ('storm_rider', 'speed', 3.5),
        ('dimension_toad', 'mana_cost', 45.0),
        ('evil_ent', 'attack_range', 4.0),
        ('evil_ent', 'sub_attack_range', 4.0),
        ('sea_serpent', 'radius', 0.8),
        ('sea_serpent', 'damage', 5.0),
        ('sea_serpent', 'attack_interval', 0.25),
        ('sapling_golem', 'hp', 200.0),
        ('sapling_golem', 'damage', 30.0),
        ('sapling_golem', 'speed', 0.5),
        ('sapling_golem', 'mass', 3.0),
        ('sapling_golem', 'radius', 0.5),
        ('sapling_golem', 'attack_interval', 1.0),
        ('sapling_golem', 'heal_amount', 10.0),
        ('sapling_golem', 'heal_interval', 1.0)
    ) AS v(object_name, parameter_name, value)
    LOOP
        SELECT id INTO STRICT object_id FROM game_objects WHERE name = desired.object_name;
        SELECT id INTO STRICT parameter_id_to_update FROM parameters WHERE name = desired.parameter_name;
        INSERT INTO parameter_values(game_object_id, parameter_id, value)
        VALUES (object_id, parameter_id_to_update, desired.value)
        ON CONFLICT (parameter_id, game_object_id) DO UPDATE
        SET value = EXCLUDED.value, updated_at = now()
        WHERE parameter_values.value IS DISTINCT FROM EXCLUDED.value;
    END LOOP;
END $$;

INSERT INTO prefab_elements(prefab, element)
SELECT 'sapling_golem', 'Nature'
WHERE NOT EXISTS (
    SELECT 1 FROM prefab_elements WHERE prefab = 'sapling_golem' AND element = 'Nature'
);

-- 바다뱀은 단일 표적 집중 공격으로 전환하고, 가드 및 연쇄 공격의 역할을 반영한다.
DELETE FROM game_object_tags gt USING game_objects go, tags t
WHERE gt.game_object_id = go.id AND gt.tag_id = t.id
  AND ((go.name = 'sea_serpent' AND t.name IN ('CAT_AoE', 'CAT_Large'))
       OR (go.name = 'evil_ent' AND t.name = 'CAT_Large'));
DELETE FROM magic_tags mt USING magics m, tags t
WHERE mt.magic_id = m.id AND mt.tag_id = t.id
  AND ((m.name = 'sea_serpent' AND t.name IN ('CAT_AoE', 'CAT_Large'))
       OR (m.name = 'evil_ent' AND t.name = 'CAT_Large'));

WITH desired(object_name, tag_name) AS (
    VALUES ('sapling_golem', 'TYPE_Unit'), ('sapling_golem', 'CAT_Small'),
           ('sapling_golem', 'CAT_Tank'), ('sapling_golem', 'CAT_Melee'),
           ('mini_rock', 'CAT_Tank'), ('rock_golem', 'CAT_Tank'),
           ('electric_spearman', 'CAT_AoE'), ('sea_serpent', 'CAT_Medium'),
           ('evil_ent', 'CAT_Medium'), ('towerback', 'CAT_Medium')
)
INSERT INTO game_object_tags(game_object_id, tag_id)
SELECT go.id, t.id FROM desired d
JOIN game_objects go ON go.name = d.object_name
JOIN tags t ON t.name = d.tag_name
WHERE NOT EXISTS (
    SELECT 1 FROM game_object_tags gt WHERE gt.game_object_id = go.id AND gt.tag_id = t.id
);

-- 돌풍 정령은 모험에서 소환하는 프리팹을 유지하고 대전 덱에서 제외한다.
DO $$
DECLARE
    wind_id bigint;
    replacement_id bigint;
BEGIN
    SELECT id INTO STRICT wind_id FROM magics WHERE name = 'wind_spirit';
    SELECT id INTO STRICT replacement_id FROM magics WHERE name = 'thunder_spirit' AND purpose = 'PLAYER';
    UPDATE magics SET purpose = 'PVE', access_type = 'NONE', updated_at = now()
    WHERE id = wind_id AND (purpose IS DISTINCT FROM 'PVE' OR access_type IS DISTINCT FROM 'NONE');

    -- 현재 덱에는 마법별 장수 제한이 없어, 보유 장수와 덱 크기를 각각 보존한다.
    INSERT INTO user_magics(user_id, magic_id, count)
    SELECT user_id, replacement_id, count
    FROM user_magics WHERE magic_id = wind_id
    ON CONFLICT (user_id, magic_id) DO UPDATE
    SET count = user_magics.count + EXCLUDED.count;

    INSERT INTO deck_cards(deck_id, magic_id, count)
    SELECT deck_id, replacement_id, count
    FROM deck_cards WHERE magic_id = wind_id
    ON CONFLICT (magic_id, deck_id) DO UPDATE
    SET count = deck_cards.count + EXCLUDED.count;

    -- 시작 덱(user_id = 0)에는 users 행이 없으므로 등록된 사용자와 봇의 보유 장수만 보정한다.
    INSERT INTO user_magics(user_id, magic_id, count)
    SELECT d.user_id, replacement_id, MAX(dc.count)
    FROM deck_cards dc JOIN decks d ON d.id = dc.deck_id
    JOIN users u ON u.id = d.user_id
    WHERE dc.magic_id = replacement_id
      AND EXISTS (SELECT 1 FROM deck_cards old WHERE old.deck_id = d.id AND old.magic_id = wind_id)
    GROUP BY d.user_id
    ON CONFLICT (user_id, magic_id) DO UPDATE
    SET count = GREATEST(user_magics.count, EXCLUDED.count);

    UPDATE progression_reward_items i SET magic_id = replacement_id, reward_key = 'thunder_spirit'
    FROM progression_reward_claims c WHERE i.claim_id = c.id AND c.claimed_at IS NULL
      AND i.magic_id = wind_id;
    UPDATE quest_rewards SET target_id = replacement_id
    WHERE reward_type = 'MAGIC' AND target_id = wind_id;
    UPDATE chest_rewards SET target_id = replacement_id
    WHERE reward_type = 'MAGIC' AND target_id = wind_id;
    DELETE FROM progression_magic_rewards WHERE magic_id = wind_id;
    DELETE FROM deck_cards WHERE magic_id = wind_id;
    DELETE FROM user_magics WHERE magic_id = wind_id;
END $$;

UPDATE magics SET updated_at = now()
WHERE name IN ('electric_spearman', 'rock_golem', 'mini_rock_swarm', 'water_slime_swarm',
               'zap_mouse', 'crater_carrier', 'storm_rider', 'dimension_toad', 'evil_ent',
               'sea_serpent', 'overgrowth');

SELECT sync_magic_tags_from_game_objects();

DO $$
BEGIN
    IF (SELECT count(*) FROM game_object_tags gt
        JOIN game_objects go ON go.id = gt.game_object_id
        JOIN tags t ON t.id = gt.tag_id
        WHERE go.name = 'sapling_golem'
        AND t.name IN ('TYPE_Unit', 'CAT_Small', 'CAT_Tank', 'CAT_Melee')) <> 4 THEN
        RAISE EXCEPTION 'sapling_golem requires small melee tank tags';
    END IF;
    IF (SELECT count(*) FROM parameter_values pv JOIN game_objects go ON go.id = pv.game_object_id
        JOIN parameters p ON p.id = pv.parameter_id WHERE go.name = 'sapling_golem'
        AND p.name IN ('hp','damage','speed','mass','radius','attack_interval','heal_amount','heal_interval')) <> 8 THEN
        RAISE EXCEPTION 'sapling_golem parameters are incomplete';
    END IF;
END $$;

SELECT balance_lab_capture_version('138.20261220');
