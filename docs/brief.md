# Alley Cat Sanctuary

## Moments and feel

### Catch reveal

The catcher sees the server-confirmed cat after a successful bowl collection or wild tame. A silhouette turns toward the player, then a short hop and a radial burst frame the breed, rarity, weight, mutation and trait. First discoveries earn a NEW BREED banner tied to the permanent Cat Index. Higher tiers add sparks and hold longer. Legendary and Secret catches also send a short server announcement. Trades and market deliveries skip this sequence.

One viewport at a time, ten light rays and 8–18 diamonds. No world lights. Repeats below Epic take about 1.5 seconds. Skip advances the queue. Reduced motion shows the result immediately. The reveal never changes the roll or grants items.

## Encounter audit, 2026-12-16

Studio Play with a fresh mock profile verified a [first Tuxedo from a bowl](../art/audits/2026-12-16/CatchFinal.jpg). The [Chimera preview](../art/audits/2026-12-16/SecretGacha2.jpg) used a synthetic client payload. Two queued previews in reduced motion showed different meshes in order and closed. Wild victory was reviewed in code, not played end to end.

### Where discovery breaks down

1. The active starter bowl has a small shrub. Additional unlocked bowls alternate crates and shrubs. The eight wild markers have no equivalent rustle or reveal prop. Studio showed four active cats, one per zone, with enabled prompts. Nameplates reach 55 studs or 100 for Epic and above. The second park spot is about 186 studs from entry. The first rooftop spot is about 238 studs from entry.
2. A player spends their encounter attempt when offering bait. After a loss the same cat is hidden for that player until replacement. Each ordinary encounter lasts 180–300 seconds. There is no local countdown to the next cat.
3. The first global event starts 20–30 minutes after server startup and lasts five minutes. The HUD names the area. The beacon is fixed at spot one, even when a Blood Moon rooftop cat rolls spot two.
4. Studio raycasts at all eight markers found the spawn pivot 0.75–1.12 studs above visible surfaces. The approved body bottom aligned with the pivot on the four sampled cats. Check grounding before dressing the spots.

### Suggested next pass

Keep the existing server rolls. Mark both possible spots per zone with distinct cover (park grasses, town cartons, pier fish crates, rooftop planters). Animate only the active one and guide the player from the entry gate. Hide cues after an attempt, show a respawn timer and anchor event guidance to the actual encounter. Give Z2 a short guided hunt after unlocking without waiting for a global event.
