# BLACK FOG Ω — Campaign Story Bible

## Canon
- Town: Graven, erased from maps after the 2009 Helios incident.
- Protagonist: Adam Cole, summoned by an impossible message from his sister Emily.
- Primary locations: the approach road, police station, abandoned metro, St. Mary Hospital, Helios underground facility, level seven, reconstructed family home, nightmare corridors, Room 014, and the memory core.
- Central horror: Helios does not resurrect people. It reconstructs bodies from recorded memories. The reconstructed person believes they are the original.
- Adam's truth: Subject 001 is his original body. The playable Adam is a reconstructed memory-pattern.
- Emily: Subject 014 and eventually revealed as the living interface/core of the memory system.
- Dr. Victor Hall: lead researcher; knows what Adam is and concealed the experiment's cost.

## Thirty-page adaptation into playable chapters
| Story pages | Game chapter | Core playable sequence |
|---|---|---|
| 1–4 | The Message | Night road, Emily's recording, first fog encounter, reach Graven |
| 5–7 | The Station | Search police station, contradictory records, encounter the mutant officer |
| 8–10 | Below Graven | Metro exploration, power restoration, sound-reactive stalker |
| 11–14 | St. Mary | Hospital wards, patient files, Subject 014 evidence |
| 15–17 | Helios | Laboratory puzzles, containment rooms, first reveal of Subject 001 |
| 18–20 | Level Seven | Memory fragments, reconstructed family home, identity contradictions |
| 21–23 | The Original | Find Adam's original body; confrontation with Dr. Victor Hall |
| 24–26 | The Nightmare | Traverse a fractured Graven memory corridor and align Emily, Adam and 014 echoes |
| 27–28 | The Other Town | Nightmare version of Graven, face-monster, shifting corridors |
| 29 | Room 014 | Hall's confession; Emily's true role and the system's purpose |
| 30 | The Core | Reactor choice and branching endings |

## Final choices
- RESTORE: restore the recorded memory pattern at the cost of the living subjects.
- PURGE: destroy the memory core and erase the reconstructed identities.
- TRANSFER: move Emily's pattern into a new host.
- SEPARATE (secret ending): disconnect memory from the core without allowing it to choose a body. Adam chooses SEPARATE in the canon route. Emily's location remains unknown; the final display reads MEMORY CORE ONLINE / PHASE TWO.

## Implemented in the current campaign expansion
- Seven traversable interior spaces are generated as separate explorable locations: Graven Police Station, the abandoned metro, St. Mary Hospital, the HELIOS facility, Level Seven (the reconstructed family home), the Nightmare Corridor, and Room 014 (Emily's neural interface).
- Interior geometry includes collision-enabled floors and walls, door openings, room-specific props, lighting, signs, hospital beds, metro rails, server racks, and containment pods. These interiors are procedural Godot geometry, not finished photogrammetry or bespoke architectural art.
- The police records terminal unlocks the metro. The metro power puzzle requires the sequence A → C → B. The hospital archive requires at least three collected town clues. HELIOS relays require 001 → 014 → 2009 before the memory core can be used.
- Narrative transition cards use a fade and pause/resume interaction. They are in-engine story cards, not full motion-captured cinematic sequences.
- The HELIOS core unlocks Level Seven, where Subject 001 is revealed as Adam's original body and the playable character as a memory reconstruction. Examining this record unlocks the Nightmare Corridor. The corridor's echo puzzle requires Emily → Adam → 014 and then unlocks Room 014.
- Room 014 presents Dr. Victor Hall's confession and Emily's role as the neural interface. Its record unlocks the final memory core.
- The finale presents four separate choices: RESTORE, PURGE, TRANSFER, and SEPARATE. The selected outcome is written to the evidence journal.
- Enemy awareness uses directional field-of-view and obstruction-aware ray tests. The flashlight increases detection range; sprinting and walking produce different noise radii, while crouching suppresses movement noise. The creature investigates its last known position, searches briefly, and telegraphs attacks before damage. Firearm hits also require an unobstructed ray.
- The creature has a more distorted silhouette with elongated arms and claw-like hands; this is procedural geometry and does not yet include a complete skeletal animation set.

## Current implementation status and limitations
The project now contains a playable exterior evidence loop plus a campaign progression path through seven generated interiors, puzzle gates, narrative cards, and four ending selections. Level Seven and Room 014 are now playable procedural story spaces. The nightmare corridors and a fully staged confrontation with Dr. Hall still need dedicated level design and content. Enemy pathfinding is currently direct pursuit with a lightweight perception state machine; it is not navigation-mesh pathfinding and can still be obstructed by complex geometry. Final visual quality, frame rate, touch usability, and thermal behavior must be checked on physical Android devices. The CI artifact is a QA/debug APK, not a Play Store-signed release.

## Environmental realism layer

- Local rain particles are emitted around the player to keep the weather effect bounded and mobile-friendly.
- Roadside puddles, scattered debris and steel drums add environmental storytelling to the exterior.
- Each major interior receives floor wear, exposed ceiling conduits and fluorescent practical fixtures.
- Interior fixtures flicker subtly without enabling additional dynamic shadow maps, limiting the performance cost on Android.
- These effects are procedural placeholders for authored PBR materials and bespoke environmental art; they do not claim photogrammetric realism.


## Environment realism update

The exterior pass now adds mobile-scaled rain, distant storm flashes, procedural noise breakup on asphalt, worn road paint, curb stones and storm drains. The all seven campaign interiors receive distinct prop dressing and surface wear. These are procedural scene enhancements built from Godot geometry and materials; they are not scans, photogrammetry, or a substitute for authored high-resolution PBR asset packs.


## PBR asset provenance

The project build fetches Road001, Concrete049 and WoodFloor051 2K JPG PBR sets from ambientCG. Each set includes color, OpenGL normal and roughness maps and is distributed under ambientCG's CC0 license. Godot applies these maps to asphalt, concrete and wood surfaces, with procedural fallback materials when the maps are not present in an editor-only checkout.


## The Other Town — new playable transition

After the Nightmare Corridor echo sequence (Emily → Adam → 014), Adam no longer enters Room 014 directly. The corridor now opens into the Other Town: a reversed Graven memory-space with an altered street layout, dark shop fronts, broken overhead structures, and a distinct cold palette. The new room has its own saved progression state and a return route.

The central interaction is a confrontation with Dr. Victor Hall. Hall appears as a deliberately unstable memory projection, not a confirmed living body. He reveals that HELIOS copied experimental records to a backup outside the main facility and that the Other Town was built to conceal the second core's location. Adam rejects Hall's claim of ownership over Subject 001 and demands the route to Emily. Only after this confrontation does the route to Room 014 open. The existing confession and four endings remain in their original order.

This is a new procedural chapter built from the current Godot geometry system. It is not yet a bespoke scanned city environment or a photorealistic character performance.
