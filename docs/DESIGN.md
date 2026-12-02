# Design

## Direction

Kolo should feel made by people, not generated. The redesign followed
research into crafted finance apps (Copilot, Monzo, Cash App and Kuda) and
into the tells that make an interface look AI-made: identical rounded cards
everywhere, an icon tile on every row, explanatory sentences under every
label, stock fonts, and the same fade on every element.

What we do instead:

| Principle | In Kolo |
| --- | --- |
| **One loud thing per screen** | The safe-to-spend number on a fired-clay gradient card. It's the only element with a deep shadow. |
| **Own the type** | Bricolage Grotesque (OFL) for titles and big numbers, with its optical-size axis set to the point size. Body text and controls stay on the system face. |
| **Money set like print** | The ₦ is smaller and lifted to cap height. Figures are tabular. Short amounts are written the way people say them: ₦18.5k, ₦1.25m. |
| **3D icons, not glyph tiles** | A custom vector set ([`tool/generate_art.py`](../tool/generate_art.py)): one light source at the top left, a contact shadow, an extruded darker edge, gradient faces and a gloss highlight. Pure gradients, so it renders exactly in `flutter_svg`. |
| **Fewer boxes, more air** | A warm off-white canvas (`#F4F2EF`), never pure white, and a warm near-black in dark mode. Lists sit on one surface with no dividers. Sections are 36pt apart. Elevation is kept for things you act on: the hero, goal tiles and keypad keys. |
| **Terse copy** | "Groceries · ₦92.6k left", "On track", "Enter PIN". Screen readers still get the full sentence, for example "Groceries, on track, 92,600 naira left of 120,000 naira". |

## Signature

**The kolo**, the clay money box many Nigerians grew up saving coins in:

- Each savings goal is a kolo that fills as you save, painted with the same
  light and shadow as the icon set.
- Tapping a goal tile flies its kolo into the detail page (a Hero
  transition).

## Tokens

| Token | Light | Dark | Contrast |
| --- | --- | --- | --- |
| Canvas | `#F4F2EF` | `#110F0E` | |
| Surface | `#FFFFFF` | `#1C1917` | |
| Ink | `#1C1714` | `#F5F0EB` | 15.9:1 · 16.9:1 |
| Secondary text | `#6B625B` | `#A69C94` | 5.3:1 · 7.1:1 |
| Clay (primary) | `#A2462A` | `#F2946E` | 5.5:1 · 8.4:1 |
| Hero gradient | `#3A2117` → `#6B321C` | same | white 14.9 → 10.0:1 |

Shadows use two layers tinted with the clay brown: a contact shadow (y 1,
blur 2, 6%) and an ambient shadow (y 12, blur 28, 8%). The hero uses a
deeper version.

## Motion

Values from crafted fintech apps; all respect Reduce Motion.

| Moment | Spec |
| --- | --- |
| Staggered entrance | Fade + 14pt lift + 0.98→1 scale, 520 ms, cubic-bezier(0.23, 1, 0.32, 1), 60 ms apart, capped at 8 items. Runs once when a screen first appears. Never blocks taps. |
| Press | Scale to 0.97 over 160 ms |
| Numbers | Count up over 650 ms on first show |
| Pace chart | Draws in over 900 ms. The "today" dot appears at the end. |
| Kolo fill | Fills over 900 ms |
| Goal → detail | The Hero kolo flies into the detail page |

## Accessibility

- Every text and background pair passes WCAG AA in light and dark mode.
- Status always pairs colour with an icon and a word.
- Charts have spoken summaries.
- Hide amounts also masks what screen readers say.
- Layouts are tested at 320pt wide with 200% text: no overflow.

## Screens

| Overview | Budgets | Activity | Goals |
| --- | --- | --- | --- |
| ![Overview](screenshots/03-overview-light.png) | ![Budgets](screenshots/05-budgets-light.png) | ![Activity](screenshots/06-activity-light.png) | ![Goals](screenshots/07-goals-light.png) |
| ![Overview, dark](screenshots/03-overview-dark.png) | ![Budgets, dark](screenshots/05-budgets-dark.png) | ![Activity, dark](screenshots/06-activity-dark.png) | ![Goals, dark](screenshots/07-goals-dark.png) |

| Welcome | Lock | Goal | Settings |
| --- | --- | --- | --- |
| ![Welcome](screenshots/01-welcome.png) | ![Lock screen](screenshots/02-lock.png) | ![Goal detail](screenshots/08-goal-detail-light.png) | ![Settings](screenshots/09-settings-light.png) |

The first version, for comparison, is in [`screenshots/before/`](screenshots/before/).
