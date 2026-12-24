# Little Scholar 🦉

**Turn an old Kindle into a study buddy for your child.**

Little Scholar is a free, offline learning app for Kindle e-readers. It covers English, maths and thinking skills for Australian primary school (Years 1–6), with a Challenge level for kids preparing for the NSW Opportunity Class (OC) and Selective High School tests.

No ads, no accounts, no internet, no screen-time traps. Just questions, stars and a collection of animal cards to earn.

<p>
<img src="docs/screenshots/home.png" width="190" alt="Home screen">
<img src="docs/screenshots/question.png" width="190" alt="A thinking-skills question">
<img src="docs/screenshots/album.png" width="190" alt="Card album">
<img src="docs/screenshots/subject.png" width="190" alt="Choosing a year and level">
</p>

---

## Why a Kindle?

An old Kindle makes a surprisingly good study buddy: no videos, no notifications, no app store, and a paper-like screen that's easy on young eyes. Little Scholar turns one into a focused learning device that grows with your child, from Year 1 basics to OC and Selective-style challenges.

## What's inside

| | |
|---|---|
| 📚 **English** | ~180 questions per year level: sounds and word parts, spelling, vocabulary, grammar and reading comprehension |
| 🔢 **Maths** | Fresh questions every time across 10 topics per year, plus 22 types of multi-step puzzle |
| 🧠 **Thinking skills** | ~140 questions per year: patterns, codes, logic, arguments (strengthen, weaken, "what must be true"), analogies and problem solving |
| 🎯 **Three levels** | Each subject has its own year level and a level: **Normal**, **Medium** or **Challenge yourself** |
| ⭐ **Rewards** | Stars (harder levels earn more), day streaks, scholar ranks from *Little Learner* to *Grand Scholar*, 20 trophies, and 48 animal cards to collect (one new card a day), each with a real animal fact |
| 🪜 **Rewards moving up** | Levels not mastered yet pay double stars, and a second try pays more too, so a hard round with a few slips beats an easy one. Get 18 of your last 20 right and the level is *mastered*: a prize of 50 stars for every level cleared and a card pack, then 1 star a question |
| 🔁 **Learns from mistakes** | Missed questions go to a practice list and leave only after being answered right twice |
| 🔒 **Private** | Works fully offline. Progress stays on the Kindle |

Every one of the **1,937 written questions** was written for this app. None are copied from official or commercial practice tests. Every maths question is generated with its working shown, and a checker re-calculates every worked equation (108,000 test questions, 0 errors).

## What you need

- A Kindle that can run [KOReader](https://github.com/koreader/koreader). On most Kindles that means a **jailbroken** Kindle. See [kindlemodding.org](https://kindlemodding.org) for whether yours can be jailbroken.
- A computer and the Kindle's USB cable.

> ⚠️ **Jailbreaking is at your own risk.** Back up your books first, and keep the Kindle in Airplane Mode afterwards so an automatic Amazon update doesn't undo it.

## Install

1. Download `littlescholar.koplugin.zip` from the [Releases](../../releases) page, or build it yourself (see below).
2. Plug the Kindle into your computer.
3. Unzip it, and copy the `littlescholar.koplugin` folder into `koreader/plugins/` on the Kindle.
4. **Optional, recommended for kids:** add Library icons so your child never needs KOReader's menus:
   - Copy `launcher/LittleScholar.sh` and `launcher/Bookshelf.sh` into `documents/` on the Kindle.
   - Make a folder called `littlescholar-covers` at the top of the Kindle drive and copy `launcher/littlescholar.png` and `launcher/bookshelf.png` into it.
5. Eject the Kindle and unplug it.

**To open it:** tap the **Little Scholar** owl in the Kindle Library. Without the icons, open KOReader, tap the top of the screen, then the 🔧 tools menu → **More tools** → **Little Scholar**.

When opened from the owl icon, closing Little Scholar takes your child straight back to the normal Kindle home screen.

## For parents: choosing the right level

Each subject's page has **Change year** and **Change level** buttons.

- Start at your child's school year on **Normal**.
- Aim for about **7 or 8 out of 10** right first time. That's where learning happens.
- If they get 9–10 out of 10 most rounds, move the level up. Once they're on Challenge, move the year up.
- **Challenge yourself** is written in the style of the OC test (Years 3–4) and the Selective test (Years 5–6).

The real OC and Selective tests also include picture puzzles and (for Selective) a writing task, which a black-and-white text app can't cover well. Pair Little Scholar with the [free official NSW practice tests](https://education.nsw.gov.au/schooling/parents-and-carers/choosing-a-school-setting/selective-high-schools/placement-test/opportunity-class-practice-tests).

## Add or change questions

Written questions are plain text, one per line, in `tools/content/` (one file per subject and year):

```
@spelling medium
Which word is spelled correctly?|necessary|neccessary|necesary|nesessary|Necessary has one c and two s's.
```

The right answer always comes first; the app shuffles the options. Then rebuild:

```
python tools/build_bank.py     # checks for duplicates and builds data/
python tools/package.py        # builds install/littlescholar.koplugin.zip
```

Maths questions are made by `lib/mathgen.lua`. After changing it, run `python tools/check_maths.py` (needs `pip install lupa`) to re-check every answer.

## Project layout

| Folder | What's there |
|---|---|
| `main.lua`, `lib/` | The app: screens, saving, rounds, rewards, maths generator |
| `data/` | Built question banks (don't edit by hand) |
| `art/` | Card pictures and card back |
| `launcher/` | Kindle Library icons and covers |
| `tools/` | Question content, build scripts, checkers and the KOReader test harness |

## Licence

Little Scholar is released under the [MIT Licence](LICENSE).

Animal pictures come from [Microsoft Fluent Emoji](https://github.com/microsoft/fluentui-emoji) (MIT). See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
