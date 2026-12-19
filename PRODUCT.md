# Pocketful — product plan

What the app is for and where it's headed, so feature work in any session builds toward the same goals. Keep it short and update it when plans change. Lines marked **(confirm)** are guesses that still need the owner's sign-off.

## The idea

"A little more of what matters." Pocketful uses on-device AI to learn what matters to you, then helps you stay on track through the day with short insights, a daily thought, and reflections.

**Who it's for (confirm):** people who want a calm, low-effort self-reflection habit, not a full journaling or therapy app.

## Core loop

1. **Onboarding:** answer questions about goals, stress, and what helps → the model writes personal **insights** (short reminders).
2. **Daily:** read **Today's Thought** on Home, which is written from your insights.
3. **Reflect:** record or type a **reflection** on an insight → earns water points and grows your **tree**.
4. **Look back:** see progress on the **Tree** tab and everything you've written on the **Journal** tab.

## Feature status

| Area | Status |
| --- | --- |
| Sign in (Firebase, Google) and onboarding | Built |
| Insights: generate, add your own (max 8), delete | Built |
| Today's Thought: model-written, 3 refreshes a day, save/bookmark | Built |
| Reflections: voice and typed | Built |
| Personalizing from reflections: typed and voice reflections (transcribed on device) are summarized on device, merged into a weekly "what we've learned" summary, and used in daily thoughts | Built, not yet tested on device |
| Tree that grows with reflections, water points | Built |
| Tree stages (Seedling → Old Growth) unlocking butterflies, animals, flowers, birds; one-time level-up card | Built, tested in simulator |
| Journal: timeline and free entries | Built |
| Home: week streak, revisit nudge, tree and journal cards | Built, not yet tested on device |
| Check-ins during the day (notifications) | Not started (`NotificationView` is a stub) |
| Profile and settings | Stub, sign out only |

## Product principles

- **Calm, not naggy.** Quiet visuals, gentle nudges, no guilt when you miss a day.
- **Private by default.** AI runs on device, so text the user wrote never leaves the phone for an AI service. The model may read what they write to personalize, unless they turn that off in Profile.
- **Progress never shrinks.** Deleting a reflection doesn't shrink the tree or take back points.
- **Small limits keep it focused.** 8 insights max and 3 new thoughts a day.
- **Respect accessibility settings.** For example, animations stop when Reduce Motion is on.

## Next up (confirm the order)

1. Daytime check-in notifications. The landing page promises the app "checks in throughout the day".
2. Profile: name, notification times, sign out, delete account.
3. Test the new Home cards on a device and tune spacing.

## Core feature ideas (confirm)

Bigger features that deepen the core loop. Not scheduled yet. #1 and #3 are the top picks.

1. **Morning intention → evening look-back.** Turn Today's Thought into one small action for the day, then ask in the evening how it went. Gives check-in notifications something to point to.
2. **Guided reflections.** Instead of a blank box, the on-device model asks one question about the insight, then a short follow-up based on the answer.
3. **Insights that grow.** When the user has worked on an insight a lot, the model suggests "graduating" it: it becomes a blossom or fruit on the tree and frees one of the 8 slots.
4. **Quick mood tag.** One-tap feeling on each reflection or journal entry, used to personalize and to show gentle patterns over time.
5. **"I need this now" mode.** For stressful moments: a short breathing pause, then the insight that fits best.
6. **Look-backs.** A monthly model-written letter about what changed, plus "one month ago you wrote…" memories.

## Open questions

- What should a check-in say, and how often should it come by default?
- Should streaks count journal entries, reflections, or both? (Home currently counts both.)
- Free vs paid: is anything going to be limited behind a subscription?
