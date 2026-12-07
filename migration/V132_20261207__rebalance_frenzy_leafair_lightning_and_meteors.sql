WITH tuning(object_name, parameter_name, value, magic_name) AS (
    VALUES
        ('frenzy_totem', 'mana_cost', 30, 'frenzy_totem'),
        ('frenzy_totem', 'buff_duration', 4, 'frenzy_totem'),
        ('leafair', 'mana_cost', 5, 'leafair'),
        ('lightning_drop', 'mana_cost', 10, 'lightning_drop'),
        ('lightning_cloud', 'attack_interval', 2, 'lightning_drop'),
        ('lightning_cloud', 'quantity', 3, 'lightning_drop'),
        ('meteor_shower', 'mana_cost', 70, 'meteor_shower'),
        ('meteor_shower', 'radius', 12, 'meteor_shower'),
        ('meteor_shower', 'count', 48, 'meteor_shower'),
        ('meteor_shower', 'attack_interval', 0.2, 'meteor_shower')
),
changed AS (
    UPDATE parameter_values stored
    SET value = tuning.value,
        updated_at = CURRENT_TIMESTAMP
    FROM tuning
    JOIN game_objects object ON object.name = tuning.object_name
    JOIN parameters parameter ON parameter.name = tuning.parameter_name
    WHERE stored.game_object_id = object.id
      AND stored.parameter_id = parameter.id
      AND stored.value IS DISTINCT FROM tuning.value
    RETURNING tuning.magic_name
)
UPDATE magics
SET updated_at = CURRENT_TIMESTAMP
WHERE name IN (SELECT magic_name FROM changed);
