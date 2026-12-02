# Design

## Thesis

Kolo answers one question first: **how much can I safely spend?** Everything
else in the app supports that answer:

- the pace chart shows *how* you got there,
- budgets show *where* the money went,
- goals show *what* you're saving for.

The app is named after the **kolo**, the clay money box many Nigerians grew up
saving coins in. That object is the app's one signature element: every savings
goal is drawn as a kolo that fills as you save. Everything else uses standard
iOS components, following Apple's Human Interface Guidelines.

## Research that shaped it

| Source | Pattern adopted |
| --- | --- |
| Copilot Money | A "Safe to spend" figure above a pace chart: a dashed line for an even spend, a solid line for actual spending, a dot for today. Bills are left out of the pace. |
| Copilot categories | Each category shows its status by pace: *On track*, *At risk*, *Over budget*. |
| Apple Card spending summary | A segmented bar of spending by category, plus one plain sentence comparing with the last period. |
| Monzo, Rocket Money | "Safe to spend" = income − bills − savings plan − spending so far. A breakdown sheet shows the working. |
| PiggyVest SafeLock | Savings goals you can lock. Breaking a lock needs you to confirm it's you. |
| Nigerian payroll | Budget periods start on payday (the 25th by default), which you can change in Settings. |
| YNAB | Hide amounts. |

## Tokens

All surfaces and text use iOS semantic colours (`systemGroupedBackground`,
`label` and so on), so light mode, dark mode and Increase Contrast work
without an in-app switch. Custom colours define all four variants. Contrast is
measured as WCAG 2.x ratios.

| Token | Light | Dark | Contrast |
| --- | --- | --- | --- |
| Clay (primary actions, savings) | `#A2462A` | `#F2946E` | 6.09:1 white on clay · 7.48:1 on `#1C1C1E` |
| Secondary text (replaces `secondaryLabel`, which is about 3.4:1) | `#6C6C70` | `#A1A1A6` | 5.23:1 on white · 4.69:1 on `#F2F2F7` · 6.61:1 dark |
| Positive | `#1E7A43` | `#4CD07D` | 5.36:1 · 8.61:1 |
| Caution | `#8F5A00` | `#FFB340` | 5.78:1 · 9.54:1 |
| Negative | `#C4291C` | `#FF6B5E` | 5.70:1 · 6.09:1 |

Type uses the iOS text styles (SF Pro): largeTitle 34, title1 28, title2 22,
title3 20, headline 17 semibold, body 17, subheadline 15, footnote 13 and
caption 12. Amounts use tabular figures. The one display moment is the
safe-to-spend figure, at 44 bold.

## HIG decisions

- **Navigation:** four tabs (Overview, Budgets, Activity, Goals) with filled
  symbols and one-word labels. Tabs only navigate. Actions (`+`, Settings)
  live in the navigation bar. Each tab keeps its own stack, and sheets cover
  the tab bar.
- **Sign-in wording:** buttons name the method ("Unlock with Face ID") and
  only mention methods the device has. The app says **PIN**, never
  *passcode*.
- **Biometric opt-in.** Apple says to *"in general, avoid"* an in-app
  biometric switch. Kolo keeps one, deliberately. Banking norms and OWASP
  expect explicit consent, Android has no per-app system switch, and the
  onboarding step gives the Face ID permission prompt its context. Turning it
  off requires the PIN.
- **Feedback** appears in the interface (banners with Undo), not in alerts.
  Destructive actions use an action sheet with Cancel. Forms validate as you
  type, and the main action stays disabled until the form is valid.
- **Accessibility:**
  - Dynamic Type is supported up to 200%, and the layouts are tested at 320 pt.
  - Every chart has a spoken summary.
  - Status always pairs colour with an icon and a word.
  - Icon-only buttons are 44 × 44 pt with labels.
  - Swipe-to-delete is also available as a VoiceOver custom action.
  - Reduce Motion turns off the vessel fill and the PIN shake.
- **Charts:** a common chart type (a line), with a dashed against a solid line
  so the two series differ by more than colour, a text headline, and
  accessibility labels written from real values.

## Screens

| Overview | Budgets | Activity | Goals |
| --- | --- | --- | --- |
| ![Overview](screenshots/03-overview-light.png) | ![Budgets](screenshots/05-budgets-light.png) | ![Activity](screenshots/06-activity-light.png) | ![Goals](screenshots/07-goals-light.png) |
| ![Overview, dark](screenshots/03-overview-dark.png) | ![Budgets, dark](screenshots/05-budgets-dark.png) | ![Activity, dark](screenshots/06-activity-dark.png) | ![Goals, dark](screenshots/07-goals-dark.png) |

| Welcome | Lock | Goal | Settings |
| --- | --- | --- | --- |
| ![Welcome](screenshots/01-welcome.png) | ![Lock screen](screenshots/02-lock.png) | ![Goal detail](screenshots/08-goal-detail-light.png) | ![Settings](screenshots/09-settings-light.png) |
