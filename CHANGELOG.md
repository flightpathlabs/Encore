# Changelog

## Unreleased

- `/encore report` opens a "Report a problem" window: what a bug report
  needs (versions, Enchanting skill, related addons and any errors from
  Encore), ready to copy, with the address to paste it into. No character
  names, realm or gold. `/encore idea` opens the address of the shared
  board for ideas and questions. If something goes wrong inside Encore, one
  line in chat says so, once per session.

## 0.1.0

First version.

**Enchant, skip confirm**

- A button beside the Professions window's Enchant button, for an enchant
  on a single item. One press casts the enchant and says Yes to the
  "replace the existing enchant?" prompt.
- It presses the window's own Enchant button and the prompt's Yes through
  the game's secure buttons, and only answers a prompt its own press
  opened.
- A key binding for it, under Options > Keybindings > Encore.

**Disenchant from a list**

- A Disenchant All... button on the Professions window while Enchanting is
  open, or `/encore`, opens a list of the gear in your bags that could be
  disenchanted, each with a tick box.
- Gear in an equipment set, gear you've worn, upgrades, rare and epic
  items, and anything on Goldwise's Keep list start unticked, with the
  reason shown. Unticked items stay unticked next time.
- One press per item disenchants the next ticked one, with its own key
  binding. Encore takes the loot, and an item the game refuses is unticked
  with the game's reason shown.
- A running total under the list of the dust, essences and shards gained
  since it was opened, with an auction value from Gold Wise if it's
  installed. Point at it for the breakdown.
