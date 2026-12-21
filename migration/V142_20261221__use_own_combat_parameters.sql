-- 적용 직전 서버에서 쓰던 값을 복사한다. 환경별로 조정한 수치도 그대로 이전한다.
DO $migration$
DECLARE
    item record;
    owner_id bigint;
    key_id bigint;
    current_value parameter_values.value%TYPE;
BEGIN
    FOR item IN SELECT * FROM (VALUES
        ('ember_spirit', 'hp', 'fire_slime', 'hp'),
        ('ember_spirit', 'mass', 'fire_slime', 'mass'),
        ('ember_spirit', 'radius', 'fire_slime', 'radius'),
        ('ember_spirit', 'speed', 'fire_slime', 'speed'),
        ('ember_spirit', 'damage', 'fire_slime', 'damage'),
        ('ember_spirit', 'attack_interval', 'fire_slime', 'attack_interval'),
        ('magma_spirit', 'damage', 'magma_fist', 'damage'),
        ('rock_blast', 'damage', 'rock_explode', 'damage'),
        ('rock_blast', 'medium_blast_damage', 'rock_explode', 'medium_blast_damage'),
        ('firework_tower', 'attack_range', 'firework_shell', 'radius')
    ) AS copy_from(owner_name, key_name, source_name, source_key)
    LOOP
        SELECT id INTO STRICT owner_id FROM game_objects WHERE name = item.owner_name;
        SELECT id INTO STRICT key_id FROM parameters WHERE name = item.key_name;
        SELECT pv.value INTO STRICT current_value
        FROM parameter_values pv
        JOIN game_objects g ON g.id = pv.game_object_id
        JOIN parameters p ON p.id = pv.parameter_id
        WHERE g.name = item.source_name AND p.name = item.source_key AND pv.value IS NOT NULL;

        INSERT INTO parameter_values(game_object_id, parameter_id, value)
        VALUES (owner_id, key_id, current_value)
        ON CONFLICT (parameter_id, game_object_id) DO UPDATE
        SET value = excluded.value, updated_at = now()
        WHERE parameter_values.value IS DISTINCT FROM excluded.value;
    END LOOP;
END $migration$;

-- 기존 근접 공격 사거리와 공중 생성 높이를 초기값으로 사용한다.
INSERT INTO parameter_values(game_object_id, parameter_id, value)
SELECT g.id, p.id, 0.5
FROM game_objects g, parameters p
WHERE g.name = 'pve_corrupted_vine_spirit' AND p.name = 'attack_range'
ON CONFLICT (parameter_id, game_object_id) DO UPDATE
SET value = excluded.value, updated_at = now()
WHERE parameter_values.value IS DISTINCT FROM excluded.value;

INSERT INTO parameter_values(game_object_id, parameter_id, value)
SELECT g.id, p.id, 3
FROM game_objects g, parameters p
WHERE g.name = 'fire_child_spirit' AND p.name = 'spawn_height'
ON CONFLICT (parameter_id, game_object_id) DO NOTHING;

-- 돌진으로 충돌하는 천둥 사슴, 직접 공격하지 않는 소환사, 이동하지 않는 보스
DELETE FROM parameter_values pv
USING game_objects g, parameters p
WHERE pv.game_object_id = g.id AND pv.parameter_id = p.id
  AND (g.name, p.name) IN (
      ('storm_stag', 'attack_interval'),
      ('dimension_toad', 'damage'),
      ('fire_lord_spirit', 'damage'),
      ('fire_lord_spirit', 'attack_interval'),
      ('pve_dimension_toad', 'speed'),
      ('pve_dimension_toad', 'attack_interval'),
      ('pve_evil_ent', 'speed')
  );

-- 불씨 정령의 프리팹을 분리해도 기존 원소 구성을 유지한다.
INSERT INTO prefab_elements(prefab, element)
SELECT 'ember_spirit', element FROM prefab_elements WHERE prefab = 'fire_slime'
ON CONFLICT DO NOTHING;

UPDATE magics SET prefab = 'ember_spirit', updated_at = now()
WHERE name = 'ember_spirit_swarm' AND prefab = 'fire_slime';

-- 폭발 반경은 기존 조준 표시가 참조하는 rock_explode에 둔다.
-- 구버전 서버에서 사용 중인 발사체와 폭발 오브젝트의 원본 값은 보존한다.
UPDATE magics m SET display_stats = replace(m.display_stats::text, r.old_ref, r.new_ref)::jsonb,
                    updated_at = now()
FROM (VALUES
    ('magma_spirit', '$(magma_fist:damage)', '$(self:damage)'),
    ('firework_tower', '$(firework_shell:radius)', '$(self:attack_range)'),
    ('rock_blast', '$(rock_explode:damage)', '$(self:damage)')
) r(name, old_ref, new_ref)
WHERE m.name = r.name AND strpos(m.display_stats::text, r.old_ref) > 0;

UPDATE magics SET display_stats = replace(display_stats::text,
    '$(rock_explode:medium_blast_damage)', '$(self:medium_blast_damage)')::jsonb, updated_at = now()
WHERE name = 'rock_blast' AND strpos(display_stats::text, '$(rock_explode:medium_blast_damage)') > 0;

-- 관리자 밸런스 시트가 이전 피해량을 우선하지 않도록 한다.
DELETE FROM balance_parameter_references b
USING game_objects g, game_objects t
WHERE b.game_object_id = g.id AND g.name = 'magma_spirit' AND b.parameter_name = 'damage'
  AND b.target_game_object_id = t.id AND t.name = 'magma_fist' AND b.target_parameter_name = 'damage';

-- rock_blast의 rock_explode 별칭은 봇이 사용하는 마법 태그 동기화에 필요하다.
