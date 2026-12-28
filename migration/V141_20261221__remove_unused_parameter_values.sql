-- 전투, 봇, 마법서에서 읽지 않는 값만 이름 쌍으로 지정한다.
-- magic_id, 오브젝트와 파라미터 정의, 실제 마법의 비용과 시전 거리는 유지한다.
WITH unused(object_name, parameter_name) AS (
    VALUES
        -- 거품 생성기는 attack_interval과 attack_range를 읽는다.
        ('bubble_generator', 'effect_interval'),
        ('bubble_generator', 'effect_radius'),
        ('sea_serpent', 'beam_width'),
        ('rock_mage', 'count'),
        ('game', 'count'),
        -- 감전 함정은 trigger_delay와 stun_duration을 사용한다.
        ('shock_trap', 'attack_interval'),
        ('shock_trap', 'duration'),
        -- 유성우는 낙하 횟수와 간격으로 끝나고 지상 타워는 수명 제한이 없다.
        ('meteor_shower', 'duration'),
        ('ground_tower', 'duration'),
        ('evil_ent', 'sub_speed'),
        ('pve_evil_ent', 'sub_speed'),

        -- 도망 행동이 없는 유닛과 고정형 보스에 남은 감지 거리와 도주 시간
        ('zap_mouse', 'detection_range'),
        ('zap_mouse', 'panic_duration'),
        ('fire_tadpole', 'detection_range'),
        ('fire_tadpole', 'panic_duration'),
        ('lightning_tadpole', 'detection_range'),
        ('lightning_tadpole', 'panic_duration'),
        ('pve_fire_tadpole', 'detection_range'),
        ('pve_fire_tadpole', 'panic_duration'),
        ('pve_lightning_tadpole', 'detection_range'),
        ('pve_lightning_tadpole', 'panic_duration'),
        ('pve_dimension_toad', 'detection_range'),
        ('pve_dimension_toad', 'panic_duration'),

        -- 아래 프리팹은 RigidBody를 만들지 않는다. PvE 덩굴 군락은 vine_colony.mass를 읽는다.
        ('electric_summon', 'mass'),
        ('fire_summon', 'mass'),
        ('rock_summon', 'mass'),
        ('wind_summon', 'mass'),
        ('giant_vine', 'mass'),
        ('mana_well', 'mass'),
        ('seed_nest', 'mass'),
        ('pve_vine_colony', 'mass'),

        -- V129에서 은퇴한 풀 생성기의 전투 값. 과거 조준 표시에 필요한 두 반경은 유지한다.
        ('grass_generator', 'hp'),
        ('grass_generator', 'mass'),
        ('grass_generator', 'duration'),
        ('grass_generator', 'quantity'),
        ('grass_generator', 'attack_interval'),

        -- 개별 프리팹과 마법 이름으로 조회하면서 더는 쓰지 않는 공통 기본값
        ('field', 'radius'),
        ('field', 'duration'),
        ('field_short', 'radius'),
        ('field_short', 'duration'),
        ('wind_shoot', 'damage'),
        ('wind_shoot', 'radius'),
        ('slime', 'hp'),
        ('slime', 'mass'),
        ('slime', 'speed'),
        ('slime', 'damage'),
        ('slime', 'radius'),
        ('slime', 'quantity'),
        ('slime', 'attack_interval'),
        ('build', 'hp'),
        ('build', 'speed'),
        ('build', 'radius'),
        ('shoot', 'speed'),
        ('shoot', 'damage'),
        ('shoot', 'radius'),
        -- drop과 explode의 damage, radius는 공통 초기화 코드에서 여전히 읽는다.
        ('build', 'range'),
        ('build', 'mana_cost'),
        ('shoot', 'range'),
        ('shoot', 'mana_cost'),
        ('drop', 'range'),
        ('drop', 'mana_cost'),
        ('explode', 'range'),
        ('explode', 'mana_cost'),
        ('spawn', 'range'),
        ('spawn', 'mana_cost'),
        ('fire', 'range'),
        ('fire', 'mana_cost'),
        ('water', 'range'),
        ('water', 'mana_cost'),
        ('wind', 'range'),
        ('wind', 'mana_cost'),
        ('nature', 'range'),
        ('nature', 'mana_cost'),
        ('rock', 'range'),
        ('rock', 'mana_cost'),
        ('lightning', 'range'),
        ('lightning', 'mana_cost')
), indicator_refs AS (
    SELECT lower(ref ->> 'object') AS object_name, lower(ref ->> 'parameter') AS parameter_name
    FROM magics m
    CROSS JOIN LATERAL jsonb_path_query(m.indicator,
        'strict $.** ? (exists (@.object) && exists (@.parameter))') AS ref
), removed AS (
    DELETE FROM parameter_values AS pv
    USING unused AS u, game_objects AS g, parameters AS p
    WHERE g.name = u.object_name AND p.name = u.parameter_name
      AND pv.game_object_id = g.id AND pv.parameter_id = p.id
      -- 환경별로 추가한 밸런스 시트, 조준 표시, 마법서 참조를 보존한다.
      AND NOT EXISTS (
          SELECT FROM balance_parameter_references AS b
          WHERE b.target_game_object_id = g.id AND b.target_parameter_name = p.name
      )
      AND NOT EXISTS (
          SELECT FROM indicator_refs i
          WHERE i.object_name = g.name AND i.parameter_name = p.name
      )
      AND NOT EXISTS (
          SELECT FROM magics AS m
          WHERE (m.name = g.name AND p.name IN ('mana_cost', 'range'))
             OR (m.name = 'grass_generator' AND g.name = m.name AND m.purpose <> 'LEGACY')
             OR strpos(lower(m.display_stats::text), '$(' || g.name || ':' || p.name || ')') > 0
             OR (g.name IN (m.name, m.prefab)
                 AND strpos(lower(m.display_stats::text), '$(self:' || p.name || ')') > 0)
      )
    RETURNING pv.id
)
-- 로비는 남은 행의 updated_at으로 전체 목록을 다시 보낼지 결정한다.
-- 삭제된 행이 있을 때만 game.duration의 시각을 갱신한다.
UPDATE parameter_values AS pv
SET updated_at = now()
FROM game_objects AS g, parameters AS p
WHERE g.id = pv.game_object_id AND g.name = 'game'
  AND p.id = pv.parameter_id AND p.name = 'duration'
  AND EXISTS (SELECT FROM removed);
