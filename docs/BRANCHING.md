# PARTNERS branching story graph

The story has one main line, ten remembered choices and three endings. Choices change who knows what, how scenes
play and which endings are open. They never lock a player out of a mission.

```mermaid
flowchart TD
  C1[Chapter 1] --> H{"1.6 house"} --> P{"1.7 photo"} --> C2[Chapter 2]
  C2 --> V{"2.4 victoria"} --> S{"2.7 share"} --> C3[Chapter 3]
  C3 --> M{"3.3 messages"} --> D{"3.6 hospital"} --> SP["3.8 They separate. Always happens"]
  SP --> C4["Chapter 4. Switching locked"] --> G["4.7 They reunite. Always happens"] --> CAR{"4.8 car"}
  CAR --> C5[Chapter 5] --> N{"5.2 name"} --> R{"5.3 record"} --> F{"5.4 file"} --> CORE["5.6 and 5.7 The Core"]
  CORE --> X{"5.8 Final choice"}
  X -->|Destroy, always open| E1["1. A NEW BEGINNING"]
  X -->|Keep, always open| E2["2. CONTROL"]
  X -->|"Disable, needs Julian's record and 4 honest choices"| E3["3. PARTNERS"]
```

## The choices

Honest choices are the ones where a brother tells the truth when he could hide. There are seven.

| Choice | Mission | Honest option | Other option | Counts as honest |
|---|---|---|---|---|
| house | 1.6 | Admit the break-ins and the fear | Say it was practical | Yes |
| photo | 1.7 | Call Noah over | Pocket it and be caught | Yes |
| victoria | 2.4 | Ask her | Follow her | Yes |
| share | 2.7 | Put everything on the table | Agree to wait | Yes |
| messages | 3.3 | Hand over the phone | Show some of them | Yes |
| hospital | 3.6 | Help Mercy General | Keep to the trail | No, it changes who helps later |
| car | 4.8 | Tell Ethan what he saw | Say only that he understands | Yes |
| name | 5.2 | Publish Ethan's name | Leave it out | No, it changes the epilogue |
| record | 5.3 | Copy Julian's record | Leave unseen | No, but Ending 3 needs it |
| file | 5.4 | Hand Noah the file unopened | Keep it | Yes |

What each one changes later is written in the matching [mission outline](MISSION_LIST.md).

## Endings

| Ending | How to reach it | Julian | Samuel | The brothers |
|---|---|---|---|---|
| 1. A NEW BEGINNING | Choose Destroy | Safe with the record. Without it he lives, and the seizures return. | Alive, and answers in court | Rebuilding, together |
| 2. CONTROL | Choose Keep. Whichever brother is being played at that moment keeps it. | Stable while ORACLE runs | Alive, and leaves with the other son | Broken |
| 3. PARTNERS | Choose Disable, with Julian's record and at least 4 of the 7 honest choices | Safe | Dies eleven weeks later, free | Whole, with a new question |

**If Disable is not open** the option is still shown. Samuel says what is missing, in story terms, so the player knows
it exists. Chapter 5 can be replayed from the menu after the credits, and its missions alone can supply the record.

**Checked by script.** `tools/story.py` runs all 1,024 combinations of the ten choices and confirms that every ending can be
reached and that every playthrough leaves at least two endings open.

## Scenes that always happen

The separation in 3.8 happens even if Ethan has been honest about everything else. What breaks them is the one
thing he cannot say. Honest players get a sadder, gentler version of the same scene.
