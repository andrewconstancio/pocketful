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
| Tree that grows with reflections, water points | Built |
| Journal: timeline and free entries | Built |
| Home: week streak, revisit nudge, tree and journal cards | Built, not yet tested on device |
| Check-ins during the day (notifications) | Not started (`NotificationView` is a stub) |
| Profile and settings | Stub, sign out only |

## Product principles

- **Calm, not naggy.** Quiet visuals, gentle nudges, no guilt when you miss a day.
- **Private by default.** AI runs on device. Text the user wrote themselves is never sent to the model.
- **Progress never shrinks.** Deleting a reflection doesn't shrink the tree or take back points.
- **Small limits keep it focused.** 8 insights max and 3 new thoughts a day.
- **Respect accessibility settings.** For example, animations stop when Reduce Motion is on.

## Next up (confirm the order)

1. Daytime check-in notifications. The landing page promises the app "checks in throughout the day".
2. Profile: name, notification times, sign out, delete account.
3. Test the new Home cards on a device and tune spacing.

## Open questions

- What should a check-in say, and how often should it come by default?
- Should streaks count journal entries, reflections, or both? (Home currently counts both.)
- Free vs paid: is anything going to be limited behind a subscription?
