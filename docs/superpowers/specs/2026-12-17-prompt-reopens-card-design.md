# In Review and Done belong to the user; a new prompt takes a card out

## Why

A task often makes several pull requests. Once its first ones are merged,
the card falls back to Done after every turn, even while the user is still
working on it. The user wants the board to show what is in play, and to
decide alone when a card is in review or done.

## Rules

- Claude works → In Progress. Claude waits for the user → Waiting.
- Only the user puts a card in In Review or Done, by dragging it. Kanban
  never moves a card there on its own: neither an open pull request nor
  merged ones do.
- A card the user put there stays, also while Claude works (already so
  since `d3f629d`).
- A prompt from the user in the card's session (`UserPromptSubmit` hook)
  lifts that placement; the card then follows the first rule.
- Cards that sit in In Review or Done when the new version first runs keep
  their place, as if the user had put them there.

## Non-goals

- No change to Backlog, the archive, launch or resume.
- PR badges, statuses and lookups on cards stay as they are.

## Approaches

1. **Chosen: drop the PR rules from column assignment**, lift the manual
   placement on a user prompt, and mark existing In Review/Done cards as
   manual placements once.
2. Keep automatic moves and snapshot PR states at each prompt (the earlier
   draft). Rejected by the user: they want to move cards to In Review and
   Done themselves.

## Calls made by the builder (correct if wrong)

- Every `UserPromptSubmit` for the card's session counts, also a queued
  prompt the app sends and a message from another agent via `kanban`.
- The one-time migration runs on load, keyed by a flag in settings or on
  the link, so a later drag out of Done is not undone.
