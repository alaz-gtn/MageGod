# 1.7.25

- Missing buffs row: in a raid a blessing is only asked for while you carry none (with more paladins than blessings it asked all the time), and if the blessing you picked is already on you it offers one you lack.

# 1.7.24

- The curse strips now work in a raid too: a row for each raid group, five strips in a row, lit while that player carries a curse; a click removes it. The rows follow the raid groups as they are out of combat.

# 1.7.23

- The party curse squares are now thin strips: the curse icon at the left with its time, and the player's name beside it.

# 1.7.22

- Fixed a Lua error from the party curse squares ("calling SetText on bad self"): the name under a square is now written only when the game builds it, and a new one is made when someone else takes that place in the party.

# 1.7.21

- **Curses in your party** (off by default; Rotation tab), as Decursive: five squares, you and the four with you, and one lights up while that player carries a curse, with its icon, its time and the name. A click casts Remove Lesser Curse on them. Nothing shows while there's nothing to remove. The game draws the curses itself, so it works in combat too. Party only. Moved with `/magegod unlock`.

# 1.7.20

- **Rotation, after the raid guide**: Pyroblast with 3 charges of Heating Up goes on top (it was under everything and wasted charges), then Fire Blast, Arcane Wrath, Arcane Missiles with Missile Barrage, Arcane Blast and Scorch to fill. No Pyroblast opener: only with 3 charges.
- **Arcane Blast charges are yours to set** (1 to 4, slider on the Rotation tab): 2 at first, raise it if the mana holds. Its charges are now taken to last 18 s.

# 1.7.19

- **Raid consumables** (off by default; Reminders tab), apart from the reminders: one bar each for a flask (any: Forever's Natural ones, Supreme Power, Distilled Wisdom...), Elixir of the Owl, Mageblood Elixir (any size), Wizard Oil on the main hand (any) and Nightfin Soup (Well Fed). The time left in blue (amber under 5 minutes), "missing · 3" in red, none in grey. A click uses the one you carry, out of combat. In raids, or anywhere if you want; each one can be turned off. `/magegod consumables` says it in the chat.

# 1.7.18

- **Mage services** is now a tab of its own in the options window, with all the autoinvite's options.

# 1.7.17

- The autoinvite's options (Trade, the invites window, the whisper and where you are) have their own section, **Mage services**, in the Buffs tab.

# 1.7.16

- **Invites from Trade too** (off by default; Buffs tab): other mages invite from Trade before the request reaches General. Trade is shared by every city, so the whisper says where you are.
- **Where you are in the whisper**: %z puts in where you are; write it in the new box ("Ironforge bank door"), or leave it empty for your zone. The default whisper now says it: "Got portal: Darnassus for you at Ironforge bank door! ..."

# 1.7.15

- **"Already in a group"**: when the game answers that the player is in a group already (another mage got there first), the invites window marks them "in another group", and the whisper, if on, isn't sent: it now waits a moment for that answer.

# 1.7.14

- **A whisper with each invite** (off by default; Buffs tab): other mages invite just as fast, so a word helps them pick yours: "Got portal: Darnassus for you! I've invited you, accept and it's yours." The text is yours to change; %s puts in what they asked for. It shows in the invites window too.

# 1.7.13

- **The invites' window**: each player the invites bring shows in a small window that opens with the invite. On the left, one row each: who, what they asked for (the portal to which city, or mage water), how long ago, and whether they're in your group yet. Click one to see the message they asked in and your whispers back and forth, whisper them from the box at the bottom, or invite them again. /magegod invites opens it any time; it can be kept from opening on its own in the Buffs tab.

# 1.7.12

- **No invites for free ones**: a request that says "free" or "gratis" ("LF mage water / free") no longer invites.

# 1.7.11

- **More ways of asking**: the invites now also take requests written out, "WANT TO BUY PORTAL TO DARNASSUS", "can someone port me", "buying water", "pls", "alguien", "quiero"... (only "WTB" and "LF" counted). Sellers are still left out.

# 1.7.10

- **Invites only where you are**: from what is said or yelled near you and from your zone's General ("General - Ironforge" in Ironforge). No longer from other cities' General, Trade (one channel for every city), channels with no zone, whispers or the guild.
- **The portal to the city they ask for**: "WTB darnassus portal" only invites if you know the portal to Darnassus (it invited with any portal). Cities are read by name and the usual short forms (SW, IF, darn, org, UC, TB, Forjaz, Ventormenta...). With no city named, any portal will do.

# 1.7.9

- **Clearcasting, drawn anew**: three arcane orbs circling you at your waist, with their trails. As it procs they whirl in fast with a flash, then keep circling while it lasts (the circle on the ground at your feet was hard to read).
- **Heating Up only with its 3 charges**: with 1 or 2 nothing shows; at 3 the embers rise, with their burst. The game itself counts the charges, so it works in combat too.

# 1.7.8

- **Invites for portals and water** (off by default; Buffs tab): invites whoever asks in the chat (channels, say, yell, whispers, guild) for a portal or mage water: "LF portal to SW", "LFM mage water", "need port", "WTB water", "busco portal". It takes someone asking: "portal" or "mage water" alone, or anyone selling (WTS, selling, LFW, vendo), doesn't, since those may be other mages offering. Not in dungeons, not with your party full or led by someone else, portals only if you know one, the same player once every two minutes. It says in the chat whom it invited.
- **The rotation now comes off by default**, as HunterGod's: turn it on in the Procs tab (it was on for everyone before; this update turns it off once).

# 1.7.7

- **Fire Blast first**: the rotation now puts Fire Blast at the top, whenever it's ready, before Arcane Wrath.
- **Fixed**: the rotation icons greyed spells you could cast. Grey now comes only from the game's own global cooldown timer, and not in its last 0.4 s (the game already takes the next spell then).
- **Fixed**: spells marked out of range that were in range: the range is now asked by the spell's name, as your spellbook has it (with the reach your talents give it).

# 1.7.6

- **Rotation icons in the game's colours**: blue when you lack the mana for that spell (it now keeps its place instead of being skipped), red when your target is out of its range. Both the main icon and the next one. When the game keeps the range secret in a fight, no red.

# 1.7.5

- **Fixed**: Alaindia, the reagent vendor in Darnassus, was marked on the map in the Temple of the Moon; she stands by the bank.

# 1.7.4

- **Fixed**: the rotation could show Arcane Blast or Scorch with Missile Barrage up (or Pyroblast with 3 charges of Heating Up). Those two steps are drawn by the game and can only be shown out of combat; they were only shown with a target, so a fight started without one left them out until it ended. They now stay out whenever the rotation is on.

# 1.7.3

- **A clearer wait on the rotation**: the cooldown sweep is darker, and the icons turn grey while they wait (the global cooldown, or a cooldown of their own), back in colour when they're ready.

# 1.7.2

- **Cooldown sweeps on the rotation**: the big icon sweeps the global cooldown, whichever step it shows, and the next one, to its right, sweeps its own wait (its cooldown, or the global one) with the seconds left on it.

# 1.7.1

- **The next spell**: beside the rotation icon, half its size and to its right, the spell that comes after the one shown: what will be first once you've cast it (its cooldown starts, the proc is used, Arcane Blast gets one more charge), counting Arcane Wrath or Fire Blast if they're back by the time the cast ends. It can be turned off in the Procs tab.
- In a fight it reads Missile Barrage and Heating Up from the glow the game puts on the spell, once it has seen out of combat that the glow goes with the buff. Until then, in a fight it takes those procs as not up for the next icon (the main icon still shows them).

# 1.7.0

- **Rotation**: one icon with the spell to cast now, by priority: Arcane Wrath when it's ready, Arcane Missiles with Missile Barrage, Arcane Blast until it has 2 charges (to save mana), Pyroblast with 3 charges of Heating Up, Fire Blast, and Scorch to fill. It shows in a fight or with an enemy targeted, only for the spells you know and have the mana for. Each step can be turned off in the Procs tab, where you also set its size; move it with /magegod unlock. /magegod rotation says how each step is read.
- Forever hides your buffs from addons in a fight: the missiles and Pyroblast steps are drawn by the game itself, and Arcane Blast's charges are worked out from its mana cost or your casts. If neither can be read, Arcane Blast shows without the 2-charge rule.

# 1.6.6

- **One gathering reminder, not two**: with FarmGod installed and its tracking reminder on, this addon leaves that reminder to FarmGod, so Find Herbs or Find Minerals is never asked for twice. Without FarmGod, or with its reminder off, it shows here as before.

# 1.6.5

- **One click less for your XP food**: when you carry only one kind of food that gives XP, a click on the food reminder eats it straight away instead of opening the list to pick it from. With two or more kinds, the list opens as before.

# 1.6.4

- **Fingers of Frost really drops a snowflake with one charge**: in 1.6.3 the right snowflake still stayed after spending a charge, because the game only follows one bar per buff and the addon had given it two. Now one bar carries the whole right snowflake, and the game hides it while you have a single charge.

# 1.6.3

- **Fingers of Frost shows its charges**: one snowflake for each. With two charges there's one by each hand; once you spend one, the right one goes and only the left one stays. The game itself fills this in, so it works in a fight too.

# 1.6.2

- **The shield bar goes when the shield breaks in a fight**: there the game hides how much it has left, so the addon couldn't see it break and the empty bar stayed, at 0, until its time ran out. Now the bar's visibility is worked out by the game itself from that hidden amount, so it vanishes as soon as the shield is gone.

# 1.6.1

- **A softer ice on the shield bar**: the frost, the light on top, the gleam and the flashes were too bright and made the bar look white. Now they're about half as strong and tinted blue, so the bar keeps Ice Barrier's colour.

# 1.6.0

- **The shield bar looks like ice**: on Ice Barrier (and Frost Ward and the frost potion) the full part of the bar is a slab of ice, with crystal facets, thin cracks and frost on its edges, lighter at the top. A gleam crosses it every few seconds and its end glows. Each hit makes it flash, in its last five seconds it flickers as it melts, and when it breaks it bursts into frost. The other shields keep their own colour with the same light and movement, without the frost. You can turn it all off in the bar's options.

# 1.5.5

- **No more false Ice Block, Evocation and Blink pulses in a fight**: the global cooldown shows all three cooling down at once, and in a fight the game may hide it entirely, so a few spells cast one after another made them pulse as if back. Now, while all three cool down together, that time doesn't count; one of them still cooling down once the others are ready is on its own cooldown, and pulses when it's back.

# 1.5.4

- **No false pulses after shooting your wand**: every wand shot shows your spells cooling down for a moment, and in a fight the game hides whose it is, so when you stopped shooting Blink, Ice Block and Evocation pulsed as if back. Now the time spent shooting doesn't count. A spell cast in a fight that comes back while you're still shooting may not pulse.

# 1.5.3

- **No more Lua errors in a group** ("Auras cannot be accessed when secret"): when a party member was fighting and you weren't, the game hides their buffs, and asking for them is an error in Forever. Now the addon checks first and leaves that member out until the fight is over.

# 1.5.2

- **No false pulses after a silence** (or a stun, or a school lockout): while it lasts the game shows every spell cooling down, and when it ended Blink, Ice Block and Evocation pulsed as if back. Now that time doesn't count; a spell that was really cooling down still pulses when it's back.

# 1.5.1

- **No more false "back" pulses for Ice Block and Evocation** in combat: casting instant spells one after another kept the global cooldown running non-stop, and since the game hides cooldown times in a fight, that looked like those spells cooling down. Now the global cooldown is checked on its own and its time doesn't count.

# 1.5.0

- **Missing buffs row** in dungeons and raids: a small row with the buffs your group can give you and you don't have (Arcane Intellect with a mage in the group, Fortitude with a priest, Mark of the Wild with a druid, a blessing per paladin). Click one to ask for it in the group chat ("Missing Arcane Intellect"); the paladin's lets you pick the blessing to ask for, and remembers it. Your own class's buffs are left out, and nothing in combat. Drag it with Move displays; an option turns it off, another shows it outside dungeons too.

# 1.4.0

- **Reagent vendors on the world map**: the vendors who sell the reagents of the spells you know (runes, Arcane Powder, Light Feathers), only your faction's, each pin with the reagent's icon. Hover one for what it has of yours and how many you carry; click it for a waypoint (TomTom's if you have it). None with Reagent Economy. An option in the reagents section turns it off. Data from QuestieDB. If you update with the game open, restart it: the addon brings a new Libs folder.

# 1.3.2

- **Reagents running low, a little earlier**: Runes of Teleportation and of Portals and Light Feathers now remind you with 5 or fewer left (before, under 3 runes and under 5 feathers).

# 1.3.1

- **Group buffs (Arcane Intellect) only for who you can buff now**: a party member in another city, out of sight or out of range no longer counts, so being grouped with someone far away doesn't nag you. It looks again every couple of seconds while you're in a group (out of combat), so the reminder comes as soon as they walk up.

# 1.3.0

- **Repair at a merchant** (an option, off by default): talking to a merchant who repairs fixes everything you wear and carry with your money, and says in the chat what it cost; without enough money it says so. Only this class's addon does it, so with every ...God addon on you pay once.
- **Buy your reagents at a merchant** (an option, off by default): a merchant who sells one you spend tops you up to a handful (10 runes, 20 powders, candles or feathers, 5 seeds...), only for the spells you know and not with Reagent Economy; it buys only what your money pays for and says in the chat what it bought and spent. Works with the low reagent reminder off too.
- **Cooldown pulses**: casting several spells in a row (your buffs from the reminders, say) no longer makes Ice Block, Evocation and the rest when they weren't cooling down pulse as if they had come back: a global cooldown's time no longer counts.

# 1.2.4

- **Fingers of Frost**: the snowflakes sit further out to your sides, clear of your character, and show more while the proc lasts (twice the strength you set for the others, being small).

# 1.2.3

- **Counterspell ready no longer shows for casts that can't be cut.** In a fight Forever hides from addons whether a cast can be interrupted; the icon now lets the game itself show or hide it, and follows a cast that turns cuttable or uncuttable halfway.
- **The Counterspell icon is smaller by default** (30 instead of 44), like the family's other icons.

# 1.2.2

- **With every ...God addon on**: on a character of another class this one stays out of the way. It says nothing in the chat (a vendor no longer hears the same line from each addon) and won't enter move mode; it tells you why if you try.

# 1.2.1

- **Group buffs**: warriors and rogues no longer count as missing your Arcane Intellect; they have no mana, so it does nothing for them.

# 1.2.0

- **More proc animations**, each only with its talent, small and see-through like the lightning: **Clearcasting** (Arcane Concentration) a circle of arcane light at your feet, **Heating Up** (Fire) embers rising on both sides of you, and **Fingers of Frost** (Frost) a snowflake turning by each hand. A burst as each procs, then calmer while it lasts, with its seconds. They work in combat. Colour, size, place and strength in the Procs tab; `/magegod procs` shows them.
- **Shield bar for every shield, each in its own colour**: Ice Barrier, Mana Shield, Fire Ward, Frost Ward, a priest's Power Word: Shield, and the protection potions (in their school's colour, 2 minutes). The game only gives the total of every shield on you: with two at once the bar shows both, in the colour of the last one.
- **Pick your armor**: knowing more than one, a click on the armor reminder opens them (Ice or Frost Armor, Mage Armor, Molten Armor if you have it) and puts on the one you pick.
- **Wand swing timer**: a bar with when your wand's next shot comes, lit up as it nears, grey out of reach. `/magegod wand`.
- **Big cooldowns back**: the Blink pulse now also comes for Evocation, Ice Block, Cold Snap, Presence of Mind, Arcane Power and Combustion, each with its own switch; two at once pulse one after the other.
- **Counterspell ready**: its icon while your target casts something you can cut, Counterspell is ready and in reach.
- **Your debuffs on the target**: Fire Vulnerability (Improved Scorch) and Winter's Chill beside its nameplate, with their stacks and seconds, drawn by the game so they work in combat.
- **Group buffs**: in a group, how many are missing your Arcane Intellect; a click casts it on the first one in range, the next click on the next.
- **Reagents running low**: Rune of Teleportation, Rune of Portals, Arcane Powder and Light Feathers, only for the spells you know, and not with the legacy talent Reagent Economy. A merchant who sells one you're low on says so in the chat.
- **Herbs and minerals tracking reminder** out in the world, click to put it on.
- **Gear and bags**: a reminder when your gear is under 25% or your bags have 2 free slots or fewer; a merchant who repairs tells you how worn your gear is.

# 1.1.0

- **Talent reset price at your trainer**: a note under your mage trainer's window says when you last reset your talents, what it costs now, and when the price drops and to what. It shows under the trainer's price too, so you can see whether waiting pays. The game doesn't tell addons when you last reset or when the price drops, so MageGod writes down each reset you pay for from now on and counts from there: a step up with each reset (1, 5, 10, then 5 g more up to 50 g) and a step down for each week since the last one, as players report it. The price the trainer asks always wins. Legacy talents get their own lines. `/magegod respec` says it anywhere.

# 1.0.1

- The Missile Barrage lightning starts smaller (60%) and a little lower, around your character. If you had changed its size or moved it, yours stays.

# 1.0.0

- First release: purple lightning on Missile Barrage with its countdown, a pulse when Blink is ready again, reminders for your armor, Arcane Intellect, mana gem, Well Fed and Comprehension scrolls, an Ice Barrier and Mana Shield bar, a reminder to decipher the scrolls you carry (one click casts Comprehend Scroll on one) and to open your Bundle of Scrolls, a five-second rule bar, the range to your target and an aggro warning. English and Spanish.
