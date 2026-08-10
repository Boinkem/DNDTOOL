&#x20;The Ledger — README

A self-hosted D\&D 5e campaign companion tool. Runs as a local Node.js server, supports the DM at the table, and lets players access shared campaign state from any device on the network.



\##########################################################################################



🎯 What it does

For the DM:



Manage vendors with stock rotation, custom items, and homebrew arcana

Track NPCs grouped by location, with portraits, status, met-flagging, and tags

Faction reputation tracking across 7 levels

Initiative tracker with bulk monster groups, HP tracking, and cinematic combat screen

Bestiary, spells, classes, races, backgrounds, feats, and conditions browsable inline

Interactive map with markers, zoom, and pan

Random encounter and wild magic tables

Quick d20 roller with crit/fumble flair



For players (via share URL):



Personal character sheet — class-aware, multiclass-aware, race-aware

Spell slot management with auto-calculated suggestions

Spell picker filtered to their classes

Inventory + party coffer

Attune magic items from inventory

Read class features and racial traits inline

Browse the campaign's NPCs (only ones they've met)

View shared map



Architecture:



DM runs Node server on host PC

Persistent state in ledger-data.json saved on every change (debounced)

Player share URL: ?view=player

Cinematic combat screen: ?view=combat (auto-polls every 2s)

Five visual themes that persist across sessions



\##########################################################################################



🏗️ Project structure

your-folder/

├── server.js                       # Node HTTP server (port 3000)

├── index.html                      # The full app (HTML + CSS + JS, single file)

├── vendor\_data.js                  # Static item catalog (weapons, armor, gear, etc.)

├── srd\_magicitems.json             # SRD magic items from open5e

├── URLBackground.png               # Landing page artwork

├── ledger-data.json                # Auto-generated persistent state

├── reference/                      # Cached open5e SRD data

│   ├── spells.json

│   ├── classes.json

│   ├── races.json

│   ├── backgrounds.json

│   ├── feats.json

│   └── conditions.json

└── homebrew/                       # Manually-transcribed supplement content

&#x20;   ├── homebrew\_feats.json

&#x20;   ├── homebrew\_spells.json

&#x20;   └── homebrew\_subclasses.json



\##########################################################################################



🔄 Data flow 🔄

Boot sequence



Browser loads index.html

JS calls loadFromServer() which fetches:



/data → main app state (party inventory, characters, vendors, NPCs, etc.)

/reference/{type} → cached open5e SRD data (6 types)

/homebrew/{type} → optional supplement content

/srd\_magicitems.json → static SRD magic items





Once all loads complete, render functions populate the UI



Save flow



Any state-changing action (buying an item, attuning, editing HP, etc.) calls sv(key, value)

sv() updates the in-memory STATE object and triggers debouncedSave()

After 500ms of inactivity, POST /data writes to ledger-data.json

Reference data uses POST /reference/{type} to cache fetched open5e content

Homebrew uses POST /homebrew/{type} for manually-edited supplement files



Vendor → Inventory → Attunement flow



Vendor stock rotates from item pools (vendor\_data.js, srd\_magicitems.json, or homebrew)

Player clicks Buy → item enters party inventory with carried metadata (rarity, requires\_attunement)

Send To transfers item from party inventory to character inventory, preserving metadata

Character clicks an attunement slot → picker shows items in character + party inventory where requires\_attunement: true \&\& attuned: false

Picking sets attuned: true on the inventory item

Sheet displays the attuned item from inventory state



\##########################################################################################



📦 Data files explained

vendor\_data.js

JavaScript module loaded by index.html via `4.0.



\##########################################################################################



🎲 Tips



Backup ledger-data.json regularly — it's your entire campaign state

Homebrew JSON files survive server restarts — they're persistent on disk

?view=combat URL opens a cinematic combat screen ideal for a second monitor or TV during sessions

Press R anywhere (when not typing) to roll a d20

