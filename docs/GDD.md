# PARTNERS game design document

*Two Brothers. One Dangerous World. A Story That Never Ends.*

Single-player, open-world, story-driven action thriller with two playable brothers. Nova City, 2042.
Five chapters, 38 main missions, about 20.75 planned hours. Hebrew is the default language, with English as the second.

**Related documents:** [Story bible](STORY_BIBLE.md) · [Mission list](MISSION_LIST.md) · [Scene scripts](scripts/README.md) · [Hebrew version](HEBREW.md) ·
[City map](CITY_MAP.md) · [Branching](BRANCHING.md) · [Continuity](CONTINUITY.md) · [Art guide](ART_BIBLE.md) · [Asset list](ASSET_LIST.md)

The engine is Godot 4.8. Technical budgets and the first playable slice are decided separately.

## 1. What makes it PARTNERS

1. **Two full protagonists.** Same city, two ways of seeing it. The plan gives them equal play time.
2. **Switching is the story.** It is free when they trust each other, strained when they do not, and gone when they split up.
3. **The guide is the villain.** The green lights and route line that lead the player for half the game are ORACLE.
4. **Ordinary people matter.** Anyone helped early can turn up later, and they are what ORACLE never predicts.

## 2. Platforms

Orel's targets, set on 1 January 2027:

- **High-end phone**, such as a Galaxy S23 Ultra.
- **PC**, tested on Orel's own machine with a GTX 960.

Every feature must work on the phone. The PC version may look better and never plays differently. What that means for the design:

| Area | Rule |
|---|---|
| Session length | Every mission beat is a save point, and no beat is planned for more than ten minutes. Closing the app mid-beat resumes from the last safe moment. |
| Crowds | Plan for about 25 detailed people near the camera. Use sound, silhouettes and smart camera angles for bigger crowds. |
| Traffic | Plan for about 12 moving cars near the player. Parked cars fill the rest. |
| Set pieces | Each one has an "On a phone" note in its mission outline. The idea is kept and the amount on screen is reduced. |
| Split missions | Only one brother's location is fully active at a time. |
| Look | Mood comes from colour, light baked in advance, fog and wet-looking materials. Costly effects are PC extras. |
| Text | Subtitles and menus must be readable at arm's length on a 6.8-inch screen. |
| Language | Every screen is designed in Hebrew first, right to left, then checked in English. |
| Downloads | Plan chapters as separate downloads so the whole game never has to be installed at once. |

The crowd and traffic numbers are starting guesses. The first playable slice should measure them on a real phone.

## 3. Core loop

**Explore → notice something is wrong → approach it as the right brother → combine both views → learn something → decide whether to say it.**

The last step is the one that makes it this game. Play gives the player information. The story asks who they share it with.

## 4. The brothers in play

| | Ethan | Noah |
|---|---|---|
| Sees | People. Fear, lies, injuries, exits. | Systems. Cables, cameras, locks, signals. |
| Moves | Steady and strong. Carries people, breaks doors, holds ground. | Quick and light. Climbs, slides, squeezes through. |
| Solves by | Talking, calming, first aid, reading a scene | Rewiring, distracting, building, Moth the drone |
| Fights by | Close, patient, defensive. Counters and holds. | Avoids, traps, stuns, uses the room. |
| Drives | Cars and trucks. Heavy and controlled. | Motorbikes. Fast and risky. |
| Screen | Warm, quiet, few markers | Cooler, busier, annotated |

**Joint actions** appear only when both are together, such as a boost over a wall, a two-person door, or one distracting while
the other acts. They are missed when the brothers are apart. That is intended.

**Force.** The brothers are responders, not soldiers. Their tools are non-lethal. Enemies may carry guns, which makes cover and planning matter.

## 5. Character switching

- One button or one tap on the other brother's portrait.
- The brother not being played carries on with something sensible and never fails a mission by himself.
- Six modes are defined in the [mission list](MISSION_LIST.md#switching-modes). Every mission names the one it uses.
- **The lock.** From the end of 3.8 until 4.7 the portrait is an empty frame. It returns the moment the brothers see each other through the glass.

## 6. Guidance, and the trick in it

| Part of the game | How the player finds the way |
|---|---|
| Chapters 1 to 3 | Route line, green lights and "suggested" roads |
| Blackout, 3.6 | Landmarks and people |
| Chapter 4 | Paper chart for Ethan. Noah's route line works until it snaps in 4.6. |
| Chapter 5 | Maya's hand-drawn map. Green now means danger. |

Players who need navigation help can keep a clear marker on throughout. It simply changes its look, and the story still works.

## 7. Controls

| Action | Touch | Controller |
|---|---|---|
| Move, look | Floating left stick, drag on the right | Left and right sticks |
| Interact, main action | One large button that changes with context | One face button |
| Evade or climb | Second button | Face button |
| Brother's sense | Hold the portrait | Shoulder button |
| Switch brother | Tap the portrait | D-pad |
| Drive | Tilt, slider or buttons, chosen by the player | Triggers and stick |

- At most four buttons on the touch screen at any moment.
- All buttons can be moved, resized and mirrored for left-handed play.
- No rapid tapping, and no action that needs three fingers.
- Keyboard and mouse follow the same action list.

## 8. Action systems

- **Stealth.** Simple and readable. Sight, sound, and a short chance to recover when noticed.
- **Combat.** Short encounters with few enemies, usually with a way round. Three or four at once is a big fight.
- **Driving.** Forgiving handling, strong sound, clear sense of weight. Vehicles get damaged and never explode from one mistake.
- **Rescue.** The signature action. Triage, carry, shore up, reroute. Mistakes cost time and change dialogue before they cause failure.
- **Investigation.** Each brother gathers half a scene. Switching joins the halves into a short reconstruction.
- **Conversation.** Two to four clear options. Silence is an option. The game never shows points for choices.

## 9. Fail and retry

1. Restart at the last beat, within seconds, with discoveries kept.
2. Lines already heard are shortened or skipped.
3. Failing as one brother never repeats the other's half.
4. Quiet scenes cannot be failed.
5. After repeated failures the game offers a gentler version without comment.

## 10. Open world and optional activities

Optional content comes after the main story works from start to finish, as the brief asks. Candidates, in order:

1. **Calls.** Short VANTAGE emergencies. After 3.8 they are calls from neighbours.
2. **The Ledger.** Withheld warnings to investigate. Each one is a person's story.
3. **People.** Return visits to those who were helped.
4. **Samuel's places.** Small family memories that only one brother remembers, different for each.
5. **Lowe & Lowe.** Repairs and upgrades for the wagon, the motorbike and Moth.

There are no collectibles without a story, and no towers to climb for map icons.

## 11. Progression

- Each brother has one short skill track, earned through story missions.
- In Chapter 4 each learns one thing from the other. Ethan learns to bypass a simple lock. Noah learns to calm a person. These are used in 4.7 and 5.5.
- There is no loot and there are no in-game purchases in this design.

## 12. Sound and music

- **Ethan.** Warm strings, piano, room tone. **Noah.** Pulses, plucked sounds, tape noise. The two parts are written to fit together, and are first heard complete in 4.7.
- **The Halo Line chime** is three notes. It is a clue, a timing cue and the first three notes of the main theme.
- **Silence** belongs to 3.7, 3.8 and 4.8.
- Assume phone speakers as well as headphones. Nothing vital is only low-frequency or only directional.

## 13. Accessibility

Hebrew and English subtitles with speaker names and adjustable size, sound cues shown on screen, colour-safe markers (green and red lights also
differ in shape), one-handed layout, hold or toggle for every held action, reduced motion and camera shake, difficulty
settings separate for combat, driving and puzzles, and a content note before 4.5.

## 14. Content and tone

A thriller about family with real warmth and jokes. Violence is brief and has consequences. Fire, flooding, grief and a
medical condition are shown with care. Suggested target audience is teenagers and older. The official rating comes from the rating bodies later.

## 15. Chapter pacing

| Chapter | Feeling | Loudest moment | Quietest moment |
|---|---|---|---|
| 1. The Reunion | Curious, prickly, funny | Lost Signal | Nobody's Kitchen |
| 2. Something Is Wrong | Close, then uneasy | Night Shift | The Call |
| 3. The Betrayal | Tight, then broken | No Way Out | If You're Watching This Together |
| 4. The Truth | Lonely, then open | The Other Side | Something Recent |
| 5. Partners | Brave, sad, whole | Against the Current | Last Chance |

## 16. Candidate for the first playable slice

**1.4 Lost Signal**, cut down to the ambulance run. It has one street, one interior, both brothers, a vehicle, rain and a short
conversation, which is what the brief asks the slice to contain. It also shows the switching idea in one minute. The
technical plan makes the final choice.

## 17. Still to do

- Radio lines, street conversations, combat lines and optional scenes.
- Playtesting. Every length in these documents is a target until someone has played it.
