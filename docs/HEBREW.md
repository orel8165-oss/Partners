# Hebrew version

Hebrew is the default language of PARTNERS. English is the second language. Orel's decision, 1 January 2027.

Both versions are originals. A Hebrew line should sound like something two Israeli brothers would say. It does not have
to match the English word for word. It has to do the same job in the scene.

- Scripts: [scripts/he](scripts/he/) in Hebrew, [scripts](scripts/) in English
- In-game text: `data/loc/`, one CSV file per mission plus `ui.csv`

## Names and key words

| English | Hebrew | Note |
|---|---|---|
| PARTNERS, "Partners?" | שותפים, "שותפים?" | Always this exact word. It carries the whole story. |
| Ethan Lowe | איתן לואו | |
| Noah Lowe | נואה לואו | Never נח, which also means "resting" |
| Samuel Lowe | סמואל לואו | |
| Marcus Hale | מרקוס הייל | |
| Victoria and Julian Cross | ויקטוריה וג'וליאן קרוס | |
| Daniel Reed | דניאל ריד | |
| Maya Rahal | מאיה רחאל | |
| Owen Pryce, Isla, Mr. Oyelaran | אוון פרייס, איילה, מר אויילארן | |
| Moth, the drone | עש | Masculine |
| Nova City | נובה סיטי | |
| VANTAGE | ואנטג' | The logo stays in Latin letters |
| ORACLE | אורקל | Masculine, "הוא" |
| THE CORE | הליבה | |
| The Ledger | הפנקס | |
| Halo Line | קו הילה | |
| Central Exchange | צומת המרכז, תחנת המרכז | The crossing, and the station below it |
| Mercy Bridge, Mercy General | גשר החסד, בית החולים החסד | |
| Lantern Row | שדרת הפנסים | |
| LANTERN, the next project | "פנס" | Echoes the street on purpose |
| Pier 9 | רציף 9 | |
| Salt flats | מישורי המלח | |
| Larkspur Holdings | אחזקות לרקספר | |
| Withheld | לא נמסר | |
| Not proof | לא הוכחה | |
| Lowe & Lowe | לואו את לואו | The usual way to name a family business |

## Phrases that must never change

They are clues, so a player has to recognise them when they return.

| Who | Hebrew | English |
|---|---|---|
| The voice pass and the lock | שומר המגדלור סופר עד שתיים, ואז סופר שוב. | The lighthouse keeper counts to two, and then he counts again. |
| Daniel | אם זה שווה משהו, | For what it's worth, |
| Marcus | הזהרתי אותם. | I warned them. |
| Samuel's log | הוא כבר אף פעם לא טועה. ככה אני יודע שמשהו לא בסדר. | It is never wrong anymore. That is how I know something is wrong. |

## Voice

- Spoken Hebrew, not written Hebrew. "אני לא יודע" and not "אינני יודע".
- **Ethan** is short and dry. **Noah** is quick, with jokes that stop when he is hurt. **Marcus** is the only one who speaks in full, polished sentences.
- Check who is speaking to whom. Hebrew verbs change with gender, so each line in the CSV names its speaker and, when it matters, the listener.
- Menus and hints avoid addressing the player as a man or a woman. Use "גוררים", "לדבר" or a noun.
- Use short words when the player is moving. Keep a subtitle under 90 characters.

## Screen rules

1. Text is right-aligned and reads right to left. Menus, lists, arrows, sliders and progress bars are mirrored.
2. **Not mirrored:** the touch sticks, pedals, steering, the world, the city map and anything physical. Left-handed layout is a separate setting.
3. Numbers and key names stay left to right inside Hebrew lines. Test "23:14", "{done} מתוך {total}" and "W A S D".
4. Use a font with a complete Hebrew set that stays clear at small sizes. Record its licence.
5. Text that matters to the story, such as messages, labels, the Ledger and screens, appears in the chosen language. Background signs can stay as they are.
6. Use ordinary letters without vowel points, unless a word could be misread.

## Voices

Hebrew recording is the main one. English can follow or use subtitles. Lip movement must work with Hebrew speech, so test it
with a Hebrew line first.

## Still to do

Menus and "Lost Signal" are complete in both languages. The other scripts are complete as scenes, and are turned into CSV
lines when each mission is built. The planning documents are in English. A Hebrew speaker should read everything aloud before recording.
