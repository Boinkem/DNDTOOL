const http = require('http');
const fs   = require('fs');
const path = require('path');

const PORT = 3000;

/* ── Data folder + file paths ───────────────────────────── */
const DATA_DIR    = path.join(__dirname, 'Data');
if (!fs.existsSync(DATA_DIR)) {
  fs.mkdirSync(DATA_DIR);
  console.log('Created Data folder');
}

const DATA_FILE   = path.join(DATA_DIR, 'ledger-data.json');
const QUESTS_FILE = path.join(DATA_DIR, 'quests.json');
const CHARS_FILE  = path.join(DATA_DIR, 'characters.json'); // legacy single-file — kept only for migration
const CHARS_DIR   = path.join(DATA_DIR, 'characters');
if (!fs.existsSync(CHARS_DIR)) {
  fs.mkdirSync(CHARS_DIR, { recursive: true });
  console.log('Created Data/characters folder');
}
// One-time migration: split the old single-file characters.json into
// individual per-character files. Only runs if the split folder is still
// empty (so it can never re-run and clobber anything), and renames the old
// file afterward rather than deleting it, as a safety net.
(function migrateCharactersToPerFileStorage() {
  try {
    const existingFiles = fs.readdirSync(CHARS_DIR).filter(f => f.endsWith('.json'));
    if (existingFiles.length > 0) return;
    if (!fs.existsSync(CHARS_FILE)) return;
    const legacy = JSON.parse(fs.readFileSync(CHARS_FILE, 'utf8'));
    if (!legacy || typeof legacy !== 'object') return;
    const names = Object.keys(legacy);
    if (!names.length) return;
    names.forEach(name => {
      const filePath = path.join(CHARS_DIR, encodeURIComponent(name) + '.json');
      writeFileAtomic(filePath, JSON.stringify(legacy[name], null, 2));
    });
    fs.renameSync(CHARS_FILE, CHARS_FILE + '.migrated');
    console.log('Migrated ' + names.length + ' character(s) from characters.json into Data/characters/');
  } catch (e) {
    console.error('Character migration failed:', e.message);
  }
})();
const BEST_FILE   = path.join(DATA_DIR, 'bestiary.json');
const MAP_FILE    = path.join(DATA_DIR, 'map.json');
const REGIONS_FILE = path.join(DATA_DIR, 'regions.json');
const NPCS_FILE   = path.join(DATA_DIR, 'npcs.json');
const ROLLS_FILE  = path.join(DATA_DIR, 'dice_rolls.json');
const LOADING_MSG_FILE = path.join(DATA_DIR, 'loading_messages.json');
const KEEP_FILE   = path.join(DATA_DIR, 'keep.json');
const WORLD_FILE  = path.join(DATA_DIR, 'world_state.json');
const BOUNTIES_FILE = path.join(DATA_DIR, 'bounties.json');
const RUMOURS_FILE  = path.join(DATA_DIR, 'rumours.json');
const ENCOUNTERS_FILE = path.join(DATA_DIR, 'encounters.json');
const ACHIEVEMENTS_FILE = path.join(DATA_DIR, 'achievements.json');
const ACTIVITY_FILE     = path.join(DATA_DIR, 'activity_feed.json');
const SESSION_FILE      = path.join(DATA_DIR, 'session_tracking.json');
const FACTION_REP_FILE  = path.join(DATA_DIR, 'faction_reputation.json');
// Faction reputation is stored as a numeric score per faction (can go
// negative). ~100 points separates each of the 7 named tiers below — this
// mirrors the client's REP_TIER_MIN scale in index.html, so a mission's
// point award and the Factions tab's tier badge always agree. Older saves
// stored a tier-name string instead of a number; migrateRepScore() below
// converts those to their tier's baseline score on first read so existing
// campaigns don't reset.
const REP_TIER_MIN = { hated: -300, hostile: -200, unfriendly: -100, neutral: 0, friendly: 100, allied: 200, devoted: 300 };
function migrateRepScore(v) {
  if (typeof v === 'number') return v;
  if (typeof v === 'string' && REP_TIER_MIN[v] != null) return REP_TIER_MIN[v];
  return 0;
}
const PLAYER_ACTIVITY_FILE = path.join(DATA_DIR, 'player_activity.json');
const CAMPAIGN_HISTORY_FILE = path.join(DATA_DIR, 'campaign_history.json');
const TITLES_FILE = path.join(DATA_DIR, 'titles.json');
const WAR_TABLE_FILE = path.join(DATA_DIR, 'war_table.json');
const ITEM_SETS_FILE = path.join(DATA_DIR, 'item_sets.json');
const SET_ITEMS_FILE  = path.join(DATA_DIR, 'set_items.json');
const WHISPERS_FILE   = path.join(DATA_DIR, 'whispers.json');
const STANDARD_ICONS_FILE = path.join(DATA_DIR, 'standard_icons.json');
const LOOT_EVENTS_FILE = path.join(DATA_DIR, 'loot_events.json');
const ROLL_FEED_FILE = path.join(DATA_DIR, 'roll_feed.json');
const CAMPAIGN_ITEMS_FILE = path.join(DATA_DIR, 'campaign_items.json');
const CUSTOM_ACHIEVEMENTS_FILE = path.join(DATA_DIR, 'custom_achievements.json');
const DM_JOURNAL_FILE = path.join(DATA_DIR, 'dm_journal.json');

/* ── Map system v2: image files + per-location records ──── */
const LOCATIONS_DIR = path.join(__dirname, 'Locations');
if (!fs.existsSync(LOCATIONS_DIR)) {
  fs.mkdirSync(LOCATIONS_DIR);
  console.log('Created Locations folder');
}
const MAPS_DIR = path.join(__dirname, 'Maps');
if (!fs.existsSync(MAPS_DIR)) {
  fs.mkdirSync(MAPS_DIR);
  console.log('Created Maps folder');
}

/* ── One-time migration: move legacy files into Data/ ──── */
const LEGACY_MIGRATIONS = {
  'ledger-data.json': DATA_FILE,
  'quests.json':      QUESTS_FILE
};
Object.entries(LEGACY_MIGRATIONS).forEach(([oldName, newPath]) => {
  const oldPath = path.join(__dirname, oldName);
  if (fs.existsSync(oldPath) && !fs.existsSync(newPath)) {
    fs.copyFileSync(oldPath, newPath);
    fs.renameSync(oldPath, oldPath + '.migrated.bak');
    console.log('Migrated ' + oldName + ' -> Data/' + oldName);
  }
});

/* ── Static file map ────────────────────────────────────── */
const STATIC = {
  '/':                    { file: 'index.html',         type: 'text/html' },
  '/index.html':          { file: 'index.html',         type: 'text/html' },
  '/service-worker.js':   { file: 'service-worker.js',  type: 'application/javascript' },
  '/vendor_data.js':      { file: 'vendor_data.js',     type: 'application/javascript' },
  '/talent_data.js':      { file: 'talent_data.js',     type: 'application/javascript' },
  '/talent-editor.html':  { file: 'talent-editor.html', type: 'text/html' },
  '/URLBackground.jpg':   { file: 'URLBackground.jpg',  type: 'image/jpeg' },
  '/srd_magicitems.json': { file: 'srd_magicitems.json', type: 'application/json' },
  '/SCFAV.svg':           { file: 'SCFAV.svg',           type: 'image/svg+xml' }
};

const REF_TYPES = ['spells','classes','races','backgrounds','feats','conditions'];
const REF_DIR = path.join(__dirname, 'reference');
if (!fs.existsSync(REF_DIR)) fs.mkdirSync(REF_DIR);

const HB_TYPES = ['feats','spells','classes','subclasses','classfeatures','races'];
const HB_DIR = path.join(__dirname, 'homebrew');
if (!fs.existsSync(HB_DIR)) fs.mkdirSync(HB_DIR);

const HB_MAGIC_FILE = path.join(DATA_DIR, 'homebrew_magicitems.json');
if (!fs.existsSync(HB_MAGIC_FILE)) {
  writeFileAtomic(HB_MAGIC_FILE, JSON.stringify([], null, 2));
  console.log('Created fresh homebrew_magicitems.json in Data/');
}

// Lets the desktop Campaign Manager tool override which open5e.com
// endpoints the front-end's "Fetch All Data" button pulls SRD reference
// data from, without editing index.html directly. Optional -- if this
// file doesn't exist, the front-end just keeps its built-in defaults.
const REF_SOURCES_FILE = path.join(DATA_DIR, 'reference_sources.json');

// Stores DM-uploaded per-class talent card backgrounds and per-tree header
// images: { "ClassName": { background: "/avatars/Talents/xyz.png", trees: { "TreeName": "/avatars/Talents/abc.png" } } }
// Optional -- if missing, the talent modal just uses its default CSS theme.
const TALENT_THEME_FILE = path.join(DATA_DIR, 'talent_theme.json');

// DM-authored edits to the talent trees themselves (class colors, tree
// names/icons, and individual talents' name/desc/intent/mechanical
// effects), made through the standalone talent-editor.html pop-out.
// Keyed by class name; each value is a *complete replacement* of that
// class's entry in TALENT_TREES, so the client can just do
// `Object.assign(TALENT_TREES, overrides)` on top of the talent_data.js
// defaults. Classes never touched in the editor simply aren't present
// here and keep using talent_data.js as-is. Optional -- if missing (or a
// class key is absent), the base talent_data.js content is used.
const TALENT_TREES_FILE = path.join(DATA_DIR, 'talent_trees_overrides.json');
const RULES_FILE = path.join(DATA_DIR, 'rules.json');
const PARTY_STABLES_FILE = path.join(DATA_DIR, 'party_stables.json');
const PARTY_PETS_FILE = path.join(DATA_DIR, 'party_pets.json');
// inv/vendors/customPool used to live inside the main ledger (DATA_FILE)
// from the original single-datafile tool -- split out the same way
// everything else has been, so nothing but truly small/slow-changing
// config is left writing to the Index. See migrateLedgerFieldsToOwnFiles()
// below for the one-time move of any pre-existing campaign's data.
const INV_FILE = path.join(DATA_DIR, 'inv.json');
const VENDORS_FILE = path.join(DATA_DIR, 'vendors.json');
const CUSTOM_POOL_FILE = path.join(DATA_DIR, 'custom_pool.json');

/* ── Ensure split data files exist with sane defaults ──── */

const SPLIT_DEFAULTS = [
  { path: DATA_FILE,   default: {} },
  { path: QUESTS_FILE, default: [] },
  { path: BEST_FILE,   default: null },
  { path: MAP_FILE,    default: { activeMap: null, maps: [] } },
  { path: REGIONS_FILE, default: [] },
  { path: NPCS_FILE,   default: { locations: [], nextId: 1 } },
{ path: ROLLS_FILE,  default: [] },
{ path: LOADING_MSG_FILE, default: { source: 'Default', steps: {}, easter_eggs: [] } },
{ path: KEEP_FILE, default: { resources: { wood: 0, stone: 0, food: 0, iron: 0, gold: 0, livestock: 0, ale: 0 }, population: { citizens: 0, workers: 0, guards: 0, merchants: 0, artisans: 0, scholars: 0 }, buildings: {}, activeBuffs: [], walls: { tier: 0 }, housing: { tier: 0 }, tavern: { tier: 0, workersAssigned: 0 }, production: { pending: {}, shortfall: {}, lastAccrualAt: Date.now() }, captives: [] } },
{ path: WORLD_FILE, default: { regions: [], subregions: [], partyLocation: { region: null, subregion: null }, weather: {}, activeRumours: [], activeBounties: [], worldEvents: [], encounterPools: [], discoveries: [] } },
{ path: BOUNTIES_FILE, default: [] },
{ path: RUMOURS_FILE, default: [] },
{ path: ENCOUNTERS_FILE, default: [] },
{ path: ACHIEVEMENTS_FILE, default: [] },
{ path: ACTIVITY_FILE, default: [] },
{ path: SESSION_FILE, default: {} },
{ path: FACTION_REP_FILE, default: {} },
{ path: PLAYER_ACTIVITY_FILE, default: {} },
{ path: CAMPAIGN_HISTORY_FILE, default: {} },
{ path: TITLES_FILE, default: {} },
{ path: WAR_TABLE_FILE, default: {
  missions: [],
  templates: [],
  heroRoster: {},
  backgrounds: {},
  config: { requiredVoteRatio: 0.5, cooldownHoursByTier: [8, 16, 24, 48, 72, 96], votingWindowHours: 24 }
} },
{ path: ITEM_SETS_FILE, default: {
  bear: {
    name: 'Aspect of the Bear',
    thresholds: {
      2: { desc: '+2 AC, and your fists count as natural weapons (1d6 slashing).', modifiers: { ac: 2 } }
    }
  },
  phoenix: {
    name: "Phoenix Lord's Regalia",
    thresholds: {
      2: { desc: '+10 max HP.', modifiers: { hp: 10 } },
      3: { desc: '+10 ft speed while worn together.', modifiers: { speed: 10 } }
    }
  }
} },
{ path: TALENT_TREES_FILE, default: {} },
{ path: SET_ITEMS_FILE, default: [
  { name: 'Helm of the Bear', category: 'Set Item', cost: null, weight: 3, desc: 'Part of the Aspect of the Bear set. Worn together with the Legguards, it grants +2 AC and claws that count as natural weapons.', rarity: 'rare', requires_attunement: false, setPiece: true, setId: 'bear' },
  { name: 'Legguards of the Bear', category: 'Set Item', cost: null, weight: 8, desc: 'Part of the Aspect of the Bear set. Worn together with the Helm, it grants +2 AC and claws that count as natural weapons.', rarity: 'rare', requires_attunement: false, setPiece: true, setId: 'bear' },
  { name: "Phoenix Lord's Crown", category: 'Set Item', cost: null, weight: 2, desc: "Part of the Phoenix Lord's Regalia set.", rarity: 'veryrare', requires_attunement: true, setPiece: true, setId: 'phoenix' },
  { name: "Phoenix Lord's Wings", category: 'Set Item', cost: null, weight: 5, desc: "Part of the Phoenix Lord's Regalia set.", rarity: 'veryrare', requires_attunement: true, setPiece: true, setId: 'phoenix' },
  { name: "Phoenix Lord's Sash", category: 'Set Item', cost: null, weight: 1, desc: "Part of the Phoenix Lord's Regalia set.", rarity: 'veryrare', requires_attunement: false, setPiece: true, setId: 'phoenix' }
] },
{ path: WHISPERS_FILE, default: [] },
{ path: STANDARD_ICONS_FILE, default: {} },
{ path: LOOT_EVENTS_FILE, default: [] },
{ path: CAMPAIGN_ITEMS_FILE, default: [] },
{ path: CUSTOM_ACHIEVEMENTS_FILE, default: [] },
{ path: DM_JOURNAL_FILE, default: [] },
{ path: ROLL_FEED_FILE, default: [] },
{ path: RULES_FILE, default: { source: 'Basic Rules', rules: [] } },
{ path: PARTY_STABLES_FILE, default: [] },
{ path: PARTY_PETS_FILE, default: [] },
{ path: INV_FILE, default: [] },
{ path: VENDORS_FILE, default: null },
{ path: CUSTOM_POOL_FILE, default: [] }
];
// One-time migration: inv/vendors/customPool used to live inside the main
// ledger (DATA_FILE) before being split into their own files, same as
// quests/characters/bestiary/etc. already were. If a pre-existing campaign
// still has real data sitting in the ledger under these keys, move it into
// the new dedicated files instead of letting the empty defaults below
// silently orphan it. Runs before SPLIT_DEFAULTS seeding so those entries
// see the file already exists (with the migrated data) and skip writing
// their empty default over it.
(function migrateLedgerFieldsToOwnFiles() {
  if (fs.existsSync(INV_FILE) || fs.existsSync(VENDORS_FILE) || fs.existsSync(CUSTOM_POOL_FILE)) return;
  if (!fs.existsSync(DATA_FILE)) return;
  let legacy;
  try { legacy = JSON.parse(fs.readFileSync(DATA_FILE, 'utf8')); } catch (e) { return; }
  let touched = false;
  if (Array.isArray(legacy.inv) && legacy.inv.length) {
    writeFileAtomic(INV_FILE, JSON.stringify(legacy.inv, null, 2));
    console.log('Migrated existing party inventory out of ledger-data.json -> Data/inv.json');
    legacy.inv = [];
    touched = true;
  }
  if (legacy.vendors) {
    writeFileAtomic(VENDORS_FILE, JSON.stringify(legacy.vendors, null, 2));
    console.log('Migrated existing vendor stock out of ledger-data.json -> Data/vendors.json');
    legacy.vendors = null;
    touched = true;
  }
  if (Array.isArray(legacy.customPool) && legacy.customPool.length) {
    writeFileAtomic(CUSTOM_POOL_FILE, JSON.stringify(legacy.customPool, null, 2));
    console.log('Migrated existing custom pool out of ledger-data.json -> Data/custom_pool.json');
    legacy.customPool = [];
    touched = true;
  }
  if (touched) writeFileAtomic(DATA_FILE, JSON.stringify(legacy, null, 2));
})();

SPLIT_DEFAULTS.forEach(entry => {
  if (!fs.existsSync(entry.path)) {
    writeFileAtomic(entry.path, JSON.stringify(entry.default, null, 2));
    console.log('Created fresh ' + path.basename(entry.path));
  }
});


const IMAGES_DIR = path.join(__dirname, 'Images');
const AVATARS_DIR = path.join(__dirname, 'Avatars');
const WARTABLE_IMAGES_DIR = path.join(__dirname, 'WarTable');
const LOADING_SCREENS_DIR = path.join(__dirname, 'LoadingScreens');
const ICONS_DIR = path.join(__dirname, 'Data', 'Icons');
if (!fs.existsSync(ICONS_DIR)) {
  fs.mkdirSync(ICONS_DIR, { recursive: true });
  console.log('Created Data/Icons folder');
}
const AVATAR_CATEGORIES = ['Characters', 'NPCs', 'Factions', 'Locations', 'Talents', 'Bosses', 'Mobs', 'CombatBackgrounds', 'Frames', 'Mounts', 'MountBackgrounds', 'Pets'];
if (!fs.existsSync(AVATARS_DIR)) {
  fs.mkdirSync(AVATARS_DIR);
  console.log('Created Avatars folder');
}
AVATAR_CATEGORIES.forEach(cat => {
  const sub = path.join(AVATARS_DIR, cat);
  if (!fs.existsSync(sub)) {
    fs.mkdirSync(sub);
    console.log('Created Avatars/' + cat + ' folder');
  }
});
if (!fs.existsSync(IMAGES_DIR)) {
  fs.mkdirSync(IMAGES_DIR);
  console.log('Created Images folder');
}
if (!fs.existsSync(WARTABLE_IMAGES_DIR)) {
  fs.mkdirSync(WARTABLE_IMAGES_DIR);
  console.log('Created WarTable folder');
}
if (!fs.existsSync(LOADING_SCREENS_DIR)) {
  fs.mkdirSync(LOADING_SCREENS_DIR);
  console.log('Created LoadingScreens folder');
}

/* ── Case-insensitive static file resolver ──────────────────
   Folder reorganizations (moving server.js + index.html into a
   subfolder together) can leave filenames with different casing
   than the STATIC map expects (e.g. "Index.html" vs "index.html").
   Windows won't care, but this makes lookup robust everywhere and
   gives a clear diagnostic instead of a silent blank page. ──── */
function resolveStaticFile(filename) {
  const direct = path.join(__dirname, filename);
  if (fs.existsSync(direct)) return direct;
  try {
    const dirFiles = fs.readdirSync(__dirname);
    const match = dirFiles.find(f => f.toLowerCase() === filename.toLowerCase());
    if (match) return path.join(__dirname, match);
  } catch (e) { /* ignore, fall through to direct */ }
  return direct;
}

const RESOLVED_INDEX = resolveStaticFile('index.html');
console.log('Serving directory: ' + __dirname);
if (fs.existsSync(RESOLVED_INDEX)) {
  console.log('Front-end file:    ' + RESOLVED_INDEX);
} else {
  console.warn('WARNING: no index.html (or Index.html) found next to server.js in ' + __dirname);
  console.warn('         The web page will show as blank/unreachable until this file is present.');
}

/* ── Request handler ────────────────────────────────────── */
const server = http.createServer((req, res) => {
  const url    = req.url.split('?')[0];   // strip query strings
  const method = req.method;

  res.setHeader('Access-Control-Allow-Origin', '*');
  res.setHeader('Access-Control-Allow-Methods', 'GET, POST, OPTIONS');
  res.setHeader('Access-Control-Allow-Headers', 'Content-Type');

  if (method === 'OPTIONS') { res.writeHead(204); res.end(); return; }

/* ── GET /homebrew/magicitems  →  MUST come BEFORE generic /homebrew/{type} handler ── */
if (method === 'GET' && url === '/homebrew/magicitems') {
  try {
    const raw = fs.readFileSync(HB_MAGIC_FILE, 'utf8');
    res.writeHead(200, { 'Content-Type': 'application/json' });
    res.end(raw);
  } catch (e) {
    res.writeHead(500, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ error: 'Could not read homebrew_magicitems.json' }));
  }
  return;
}

/* ── GET /homebrew/{type}  →  load homebrew data ── */
if (method === 'GET' && url.startsWith('/homebrew/')) {
  const type = url.replace('/homebrew/', '');
  if (!HB_TYPES.includes(type)) {
    res.writeHead(400, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ error: 'Unknown homebrew type' }));
    return;
  }
  const filePath = path.join(HB_DIR, 'homebrew_' + type + '.json');
  if (!fs.existsSync(filePath)) {
    res.writeHead(404, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ error: 'Not yet imported', type: type }));
    return;
  }
  try {
    const raw = fs.readFileSync(filePath, 'utf8');
    res.writeHead(200, { 'Content-Type': 'application/json' });
    res.end(raw);
  } catch (e) {
    res.writeHead(500, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ error: 'Could not read file' }));
  }
  return;
}

/* ── GET /HomebrewMagicItems/{type}  →  load homebrew data ── */
if (method === 'POST' && url === '/homebrew/magicitems') {
  let body = '';
  req.on('data', chunk => { body += chunk; });
  req.on('end', () => {
    try {
      const parsed = JSON.parse(body);
      // Accept either: a full array (overwrite), or a single item (append)
      if (Array.isArray(parsed)) {
        writeFileAtomic(HB_MAGIC_FILE, JSON.stringify(parsed, null, 2));
        res.writeHead(200, { 'Content-Type': 'application/json' });
        res.end(JSON.stringify({ ok: true, count: parsed.length }));
      } else {
        // Legacy single-item append (kept for backwards compat)
        let items = [];
        if (fs.existsSync(HB_MAGIC_FILE)) {
          items = JSON.parse(fs.readFileSync(HB_MAGIC_FILE, 'utf8'));
        }
        items.push({
          name: parsed.name,
          cost: parsed.cost ?? 0,
          weight: parsed.weight ?? 0,
          desc: parsed.desc ?? '',
          rarity: parsed.rarity ?? 'common',
          requires_attunement: !!parsed.requires_attunement,
          modifiers: parsed.modifiers,
          actions: parsed.actions
        });
        writeFileAtomic(HB_MAGIC_FILE, JSON.stringify(items, null, 2));
        res.writeHead(200, { 'Content-Type': 'application/json' });
        res.end(JSON.stringify({ ok: true, count: items.length }));
      }
    } catch (e) {
      res.writeHead(500, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({ error: e.message }));
    }
  });
  return;
}


/* ── GET /reference-sources  →  load configurable open5e endpoint URLs, managed via Campaign Manager's Data Management tab. 404 if none saved yet, so the front-end just keeps its built-in defaults ── */
if (method === 'GET' && url === '/reference-sources') {
  if (!fs.existsSync(REF_SOURCES_FILE)) {
    res.writeHead(404, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ error: 'No custom reference sources configured' }));
    return;
  }
  try {
    const raw = fs.readFileSync(REF_SOURCES_FILE, 'utf8');
    res.writeHead(200, { 'Content-Type': 'application/json' });
    res.end(raw);
  } catch (e) {
    res.writeHead(500, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ error: 'Could not read reference_sources.json' }));
  }
  return;
}

/* ── GET /talent-theme  →  load DM-uploaded talent card backgrounds/tree headers. Empty object if none saved yet ── */
if (method === 'GET' && url === '/talent-theme') {
  if (!fs.existsSync(TALENT_THEME_FILE)) {
    res.writeHead(200, { 'Content-Type': 'application/json' });
    res.end('{}');
    return;
  }
  try {
    const raw = fs.readFileSync(TALENT_THEME_FILE, 'utf8');
    res.writeHead(200, { 'Content-Type': 'application/json' });
    res.end(raw);
  } catch (e) {
    res.writeHead(500, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ error: 'Could not read talent_theme.json' }));
  }
  return;
}

/* ── POST /talent-theme  →  save talent card backgrounds/tree headers (client sends the full updated object) ── */
if (method === 'POST' && url === '/talent-theme') {
  let body = '';
  req.on('data', chunk => { body += chunk; });
  req.on('end', () => {
    try {
      const parsed = JSON.parse(body);
      writeFileAtomic(TALENT_THEME_FILE, JSON.stringify(parsed, null, 2));
      res.writeHead(200, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({ ok: true }));
    } catch (e) {
      res.writeHead(400, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({ error: 'Invalid JSON: ' + e.message }));
    }
  });
  return;
}

/* ── GET /talent-trees  →  load DM-authored talent tree overrides from the
   standalone editor. Empty object if the DM hasn't edited anything yet,
   in which case the client just keeps using talent_data.js as shipped ── */
if (method === 'GET' && url === '/talent-trees') {
  if (!fs.existsSync(TALENT_TREES_FILE)) {
    res.writeHead(200, { 'Content-Type': 'application/json' });
    res.end('{}');
    return;
  }
  try {
    const raw = fs.readFileSync(TALENT_TREES_FILE, 'utf8');
    res.writeHead(200, { 'Content-Type': 'application/json' });
    res.end(raw);
  } catch (e) {
    res.writeHead(500, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ error: 'Could not read talent_trees_overrides.json' }));
  }
  return;
}

/* ── POST /talent-trees  →  save talent tree overrides (client sends the
   full updated { ClassName: {...} } object out of talent-editor.html) ── */
if (method === 'POST' && url === '/talent-trees') {
  let body = '';
  req.on('data', chunk => { body += chunk; });
  req.on('end', () => {
    try {
      const parsed = JSON.parse(body);
      writeFileAtomic(TALENT_TREES_FILE, JSON.stringify(parsed, null, 2));
      res.writeHead(200, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({ ok: true }));
    } catch (e) {
      res.writeHead(400, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({ error: 'Invalid JSON: ' + e.message }));
    }
  });
  return;
}

/* ── GET /reference/{type}  →  load cached reference data ── */
if (method === 'GET' && url.startsWith('/reference/')) {
  const type = url.replace('/reference/', '');
  if (!REF_TYPES.includes(type)) {
    res.writeHead(400, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ error: 'Unknown reference type' }));
    return;
  }
  const filePath = path.join(REF_DIR, type + '.json');
  if (!fs.existsSync(filePath)) {
    res.writeHead(404, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ error: 'Not yet fetched', type: type }));
    return;
  }
  try {
    const raw = fs.readFileSync(filePath, 'utf8');
    res.writeHead(200, { 'Content-Type': 'application/json' });
    res.end(raw);
  } catch (e) {
    res.writeHead(500, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ error: 'Could not read file' }));
  }
  return;
}


/* ── GET /data  -->  load state from disk ── */
  if (method === 'GET' && url === '/data') {
    try {
      const raw = fs.readFileSync(DATA_FILE, 'utf8');
      // inv/vendors/customPool are served from their own files now
      // (/inv, /vendors, /custom_pool) -- stripped here rather than just
      // left as empty/null on disk, so a stale or not-yet-migrated on-disk
      // value can never race with the dedicated fetch and clobber it.
      const parsed = JSON.parse(raw);
      delete parsed.inv;
      delete parsed.vendors;
      delete parsed.customPool;
      res.writeHead(200, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify(parsed));
    } catch (e) {
      res.writeHead(500, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({ error: 'Could not read data file.' }));
    }
    return;
  }

/* ── GET /backgrounds  →  list available background images ── */
if (method === 'GET' && url === '/backgrounds') {
  try {
    const files = fs.readdirSync(IMAGES_DIR)
      .filter(f => /\.(png|jpg|jpeg|webp|gif)$/i.test(f));
    res.writeHead(200, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify(files));
  } catch (e) {
    res.writeHead(500, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ error: e.message }));
  }
  return;
}

/* ── GET /loading_screens  →  list available loading-screen art ──
   Any *_mob.<ext> file is treated as a portrait/mobile companion to the
   base image of the same name — the client pairs them up itself. ── */
if (method === 'GET' && url === '/loading_screens') {
  try {
    const files = fs.readdirSync(LOADING_SCREENS_DIR)
      .filter(f => /\.(png|jpg|jpeg|webp|gif)$/i.test(f));
    res.writeHead(200, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify(files));
  } catch (e) {
    res.writeHead(500, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ error: e.message }));
  }
  return;
}



/* ── GET /avatars/{category}  →  list previously uploaded avatars in a
   category, for the "Previously Uploaded" picker galleries client-side ── */
if (method === 'GET' && url.startsWith('/avatars/')) {
  const category = decodeURIComponent(url.replace('/avatars/', '').split('/')[0].split('?')[0]);
  if (!AVATAR_CATEGORIES.includes(category)) {
    res.writeHead(400, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ error: 'Unknown category' }));
    return;
  }
  try {
    const dir = path.join(AVATARS_DIR, category);
    const files = fs.existsSync(dir)
      ? fs.readdirSync(dir)
          .filter(f => /\.(png|jpe?g|webp|gif)$/i.test(f))
          .map(f => ({ filename: f, url: '/Avatars/' + encodeURIComponent(category) + '/' + encodeURIComponent(f) }))
      : [];
    res.writeHead(200, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ ok: true, files }));
  } catch (e) {
    res.writeHead(500, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ error: 'Could not list avatars: ' + e.message }));
  }
  return;
}

/* ── GET /Avatars/{category}/{filename}  →  serve avatar image ── */
if (method === 'GET' && url.startsWith('/Avatars/')) {
  const parts = decodeURIComponent(url.replace('/Avatars/', '')).split('/');
  if (parts.length !== 2) {
    res.writeHead(400);
    res.end('Bad avatar path');
    return;
  }
  const category = parts[0];
  const filename = parts[1];
  if (!AVATAR_CATEGORIES.includes(category)) {
    res.writeHead(400);
    res.end('Unknown avatar category');
    return;
  }
  if (filename.includes('..') || filename.includes('/') || filename.includes('\\')) {
    res.writeHead(400);
    res.end('Invalid filename');
    return;
  }
  const filePath = path.join(AVATARS_DIR, category, filename);
  serveImageFile(req, res, filePath, 'Avatar not found');
  return;
}

/* ── POST /avatars/{category}/{filename}  →  upload avatar ── */
/* ── POST /icons/{filename}  →  save an uploaded item icon (custom
   per-instance icons AND the standard icon library both use this) ── */
if (method === 'POST' && url.startsWith('/icons/')) {
  let filename = decodeURIComponent(url.replace('/icons/', ''));
  if (filename.includes('..') || filename.includes('/') || filename.includes('\\') || filename.length === 0) {
    res.writeHead(400, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ error: 'Invalid filename' }));
    return;
  }
  const ext = path.extname(filename).toLowerCase();
  if (!['.png', '.jpg', '.jpeg', '.webp', '.gif', '.svg'].includes(ext)) {
    res.writeHead(400, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ error: 'Unsupported file type' }));
    return;
  }
  const chunks = [];
  let totalSize = 0;
  const MAX_SIZE = 2 * 1024 * 1024; // 2 MB, matches the client-side check
  req.on('data', chunk => {
    totalSize += chunk.length;
    if (totalSize > MAX_SIZE) { req.destroy(); return; }
    chunks.push(chunk);
  });
  req.on('end', () => {
    if (totalSize > MAX_SIZE) {
      res.writeHead(413, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({ error: 'File too large (max 2MB)' }));
      return;
    }
    try {
      const buffer = Buffer.concat(chunks);
      writeFileAtomic(path.join(ICONS_DIR, filename), buffer);
      res.writeHead(200, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({ ok: true, url: '/Icons/' + encodeURIComponent(filename), filename }));
    } catch (e) {
      res.writeHead(500, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({ error: 'Could not save icon: ' + e.message }));
    }
  });
  return;
}

if (method === 'POST' && url.startsWith('/avatars/')) {
  const parts = decodeURIComponent(url.replace('/avatars/', '')).split('/');
  if (parts.length !== 2) {
    res.writeHead(400, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ error: 'Bad path. Use /avatars/{category}/{filename}' }));
    return;
  }
  const category = parts[0];
  let filename = parts[1];
  if (!AVATAR_CATEGORIES.includes(category)) {
    res.writeHead(400, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ error: 'Unknown category' }));
    return;
  }
  if (filename.includes('..') || filename.includes('/') || filename.includes('\\') || filename.length === 0) {
    res.writeHead(400, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ error: 'Invalid filename' }));
    return;
  }
  // Ensure safe extension
  const ext = path.extname(filename).toLowerCase();
  if (!['.png', '.jpg', '.jpeg', '.webp', '.gif'].includes(ext)) {
    res.writeHead(400, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ error: 'Unsupported file type' }));
    return;
  }
  // Receive binary body
  const chunks = [];
  let totalSize = 0;
  const MAX_SIZE = 10 * 1024 * 1024; // 10 MB
  req.on('data', chunk => {
    totalSize += chunk.length;
    if (totalSize > MAX_SIZE) {
      req.destroy();
      return;
    }
    chunks.push(chunk);
  });
  req.on('end', () => {
    if (totalSize > MAX_SIZE) {
      res.writeHead(413, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({ error: 'File too large (max 10MB)' }));
      return;
    }
    try {
      const buffer = Buffer.concat(chunks);
      const filePath = path.join(AVATARS_DIR, category, filename);
      writeFileAtomic(filePath, buffer);
      res.writeHead(200, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({
        ok: true,
        url: '/Avatars/' + encodeURIComponent(category) + '/' + encodeURIComponent(filename)
      }));
    } catch (e) {
      res.writeHead(500, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({ error: 'Could not save avatar: ' + e.message }));
    }
  });
  return;
}

/* ── GET /Icons/{filename}  →  serve an uploaded item icon ── */
if (method === 'GET' && url.startsWith('/Icons/')) {
  const filename = decodeURIComponent(url.replace('/Icons/', ''));
  if (filename.includes('..') || filename.includes('/') || filename.includes('\\')) {
    res.writeHead(400);
    res.end('Invalid filename');
    return;
  }
  const filePath = path.join(ICONS_DIR, filename);
  serveImageFile(req, res, filePath, 'Icon not found');
  return;
}

/* ── GET /Images/{filename}  →  serve background image ── */
if (method === 'GET' && url.startsWith('/Images/')) {
  const filename = decodeURIComponent(url.replace('/Images/', ''));
  // Prevent path traversal
  if (filename.includes('..') || filename.includes('/') || filename.includes('\\')) {
    res.writeHead(400);
    res.end('Invalid filename');
    return;
  }
  const filePath = path.join(IMAGES_DIR, filename);
  serveImageFile(req, res, filePath, 'Image not found');
  return;
}

/* ── GET /LoadingScreens/{filename}  →  serve loading-screen art ── */
if (method === 'GET' && url.startsWith('/LoadingScreens/')) {
  const filename = decodeURIComponent(url.replace('/LoadingScreens/', ''));
  if (filename.includes('..') || filename.includes('/') || filename.includes('\\')) {
    res.writeHead(400);
    res.end('Invalid filename');
    return;
  }
  const filePath = path.join(LOADING_SCREENS_DIR, filename);
  serveImageFile(req, res, filePath, 'Image not found');
  return;
}

/* ── GET /WarTable/{filename}  →  serve a mission background image ── */
if (method === 'GET' && url.startsWith('/WarTable/')) {
  const filename = decodeURIComponent(url.replace('/WarTable/', ''));
  if (filename.includes('..') || filename.includes('/') || filename.includes('\\')) {
    res.writeHead(400);
    res.end('Invalid filename');
    return;
  }
  const filePath = path.join(WARTABLE_IMAGES_DIR, filename);
  serveImageFile(req, res, filePath, 'War Table image not found');
  return;
}

/* ── POST /WarTable/{filename}  →  upload a mission background image (binary body) ── */
if (method === 'POST' && url.startsWith('/WarTable/')) {
  let filename = decodeURIComponent(url.replace('/WarTable/', ''));
  if (filename.includes('..') || filename.includes('/') || filename.includes('\\') || filename.length === 0) {
    res.writeHead(400, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ error: 'Invalid filename' }));
    return;
  }
  const ext = path.extname(filename).toLowerCase();
  if (!['.png', '.jpg', '.jpeg', '.webp', '.gif'].includes(ext)) {
    res.writeHead(400, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ error: 'Unsupported file type' }));
    return;
  }
  const chunks = [];
  let totalSize = 0;
  const MAX_SIZE = 10 * 1024 * 1024; // 10 MB
  req.on('data', chunk => {
    totalSize += chunk.length;
    if (totalSize > MAX_SIZE) { req.destroy(); return; }
    chunks.push(chunk);
  });
  req.on('end', () => {
    if (totalSize > MAX_SIZE) {
      res.writeHead(413, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({ error: 'File too large (max 10MB)' }));
      return;
    }
    try {
      const buffer = Buffer.concat(chunks);
      const filePath = path.join(WARTABLE_IMAGES_DIR, filename);
      writeFileAtomic(filePath, buffer);
      res.writeHead(200, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({ ok: true, url: '/WarTable/' + encodeURIComponent(filename) }));
    } catch (e) {
      res.writeHead(500, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({ error: 'Could not save image: ' + e.message }));
    }
  });
  return;
}

/* GET /wartable/images  →  list every uploaded background filename, for the
   DM's Background Art picker (avoids needing a directory-listing hack client-side) */
if (method === 'GET' && url === '/wartable/images') {
  try {
    const files = fs.readdirSync(WARTABLE_IMAGES_DIR).filter(f => /\.(png|jpe?g|webp|gif)$/i.test(f));
    res.writeHead(200, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify(files.map(f => '/WarTable/' + encodeURIComponent(f))));
  } catch (e) {
    res.writeHead(500, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ error: 'Could not list WarTable folder' }));
  }
  return;
}


/* ── Locations (Locations/{id}.json) ─────────────────────────
   Each location is its own file so the map system can lazily
   load/save individual records instead of one giant blob. ── */
function safeLocationId(id) {
  if (!id) return null;
  const clean = decodeURIComponent(id);
  if (clean.includes('..') || clean.includes('/') || clean.includes('\\') || !clean.trim()) return null;
  return clean;
}

/* GET /locations  →  list every location record */
if (method === 'GET' && url === '/locations') {
  try {
    const files = fs.readdirSync(LOCATIONS_DIR).filter(f => f.endsWith('.json'));
    const records = files.map(f => {
      try { return JSON.parse(fs.readFileSync(path.join(LOCATIONS_DIR, f), 'utf8')); }
      catch (e) { return null; }
    }).filter(Boolean);
    res.writeHead(200, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify(records));
  } catch (e) {
    res.writeHead(500, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ error: 'Could not read Locations folder' }));
  }
  return;
}

/* GET /locations/{id}  →  single location record */
if (method === 'GET' && url.startsWith('/locations/')) {
  const id = safeLocationId(url.replace('/locations/', ''));
  if (!id) { res.writeHead(400, { 'Content-Type': 'application/json' }); res.end(JSON.stringify({ error: 'Invalid location id' })); return; }
  const filePath = path.join(LOCATIONS_DIR, id + '.json');
  if (!fs.existsSync(filePath)) { res.writeHead(404, { 'Content-Type': 'application/json' }); res.end(JSON.stringify({ error: 'Not found' })); return; }
  try {
    res.writeHead(200, { 'Content-Type': 'application/json' });
    res.end(fs.readFileSync(filePath, 'utf8'));
  } catch (e) {
    res.writeHead(500, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ error: 'Could not read location' }));
  }
  return;
}

/* POST /locations/{id}  →  create/update a location record */
if (method === 'POST' && url.startsWith('/locations/')) {
  const id = safeLocationId(url.replace('/locations/', ''));
  if (!id) { res.writeHead(400, { 'Content-Type': 'application/json' }); res.end(JSON.stringify({ error: 'Invalid location id' })); return; }
  let body = '';
  req.on('data', chunk => { body += chunk; });
  req.on('end', () => {
    try {
      const parsed = JSON.parse(body);
      writeFileAtomic(path.join(LOCATIONS_DIR, id + '.json'), JSON.stringify(parsed, null, 2));
      res.writeHead(200, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({ ok: true }));
    } catch (e) {
      res.writeHead(400, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({ error: 'Invalid location JSON' }));
    }
  });
  return;
}

/* DELETE /locations/{id}  →  remove a location record */
if (method === 'DELETE' && url.startsWith('/locations/')) {
  const id = safeLocationId(url.replace('/locations/', ''));
  if (!id) { res.writeHead(400, { 'Content-Type': 'application/json' }); res.end(JSON.stringify({ error: 'Invalid location id' })); return; }
  try {
    const filePath = path.join(LOCATIONS_DIR, id + '.json');
    if (fs.existsSync(filePath)) fs.unlinkSync(filePath);
    res.writeHead(200, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ ok: true }));
  } catch (e) {
    res.writeHead(500, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ error: 'Could not delete location' }));
  }
  return;
}

/* ── Map images (Maps/{filename}) ─────────────────────────
   Map images now live as normal files on disk instead of
   being embedded as base64 inside map.json. ── */

/* GET /Maps/{filename}  →  serve a map image */
if (method === 'GET' && url.startsWith('/Maps/')) {
  const filename = decodeURIComponent(url.replace('/Maps/', ''));
  if (filename.includes('..') || filename.includes('/') || filename.includes('\\')) {
    res.writeHead(400);
    res.end('Invalid filename');
    return;
  }
  const filePath = path.join(MAPS_DIR, filename);
  serveImageFile(req, res, filePath, 'Map image not found');
  return;
}

/* POST /Maps/{filename}  →  upload a map image (binary body) */
if (method === 'POST' && url.startsWith('/Maps/')) {
  let filename = decodeURIComponent(url.replace('/Maps/', ''));
  if (filename.includes('..') || filename.includes('/') || filename.includes('\\') || filename.length === 0) {
    res.writeHead(400, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ error: 'Invalid filename' }));
    return;
  }
  const ext = path.extname(filename).toLowerCase();
  if (!['.png', '.jpg', '.jpeg', '.webp', '.gif'].includes(ext)) {
    res.writeHead(400, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ error: 'Unsupported file type' }));
    return;
  }
  const chunks = [];
  let totalSize = 0;
  const MAX_SIZE = 20 * 1024 * 1024; // 20 MB — map images tend to be large
  req.on('data', chunk => {
    totalSize += chunk.length;
    if (totalSize > MAX_SIZE) { req.destroy(); return; }
    chunks.push(chunk);
  });
  req.on('end', () => {
    if (totalSize > MAX_SIZE) {
      res.writeHead(413, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({ error: 'File too large (max 20MB)' }));
      return;
    }
    try {
      const buffer = Buffer.concat(chunks);
      writeFileAtomic(path.join(MAPS_DIR, filename), buffer);
      res.writeHead(200, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({ ok: true, url: '/Maps/' + encodeURIComponent(filename) }));
    } catch (e) {
      res.writeHead(500, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({ error: 'Could not save map image: ' + e.message }));
    }
  });
  return;
}

/* ── GET /quests  →  load quests from disk ── */
if (method === 'GET' && url === '/quests') {
  try {
    const raw = fs.readFileSync(QUESTS_FILE, 'utf8');
    res.writeHead(200, { 'Content-Type': 'application/json' });
    res.end(raw);
  } catch (e) {
    res.writeHead(500, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ error: 'Could not read quests file' }));
  }
  return;
}

/* ── POST /quests  →  save quests to disk ── */
/* ── Keep resource gathering: DM-specified in-game days ──
   Lets the DM say "7 days passed" and get exactly a week's worth of
   production and upkeep credited (accrueKeepProduction, defined further
   below) — the only path that ever moves the Keep's economy, deliberately;
   there's no background ticker depending on how much real-world time
   elapsed between sessions. See the comment above accrueKeepProduction for
   why that distinction matters. */
if (method === 'POST' && url === '/keep/advance_days') {
  let body = '';
  req.on('data', chunk => { body += chunk; });
  req.on('end', () => {
    try {
      const parsed = JSON.parse(body);
      const days = Number(parsed.days);
      if (!isFinite(days) || days <= 0) {
        res.writeHead(400, { 'Content-Type': 'application/json' });
        res.end(JSON.stringify({ error: 'days must be a positive number' }));
        return;
      }
      const result = accrueKeepProduction(days / 7);
      if (!result) {
        res.writeHead(500, { 'Content-Type': 'application/json' });
        res.end(JSON.stringify({ error: 'No Keep data to advance' }));
        return;
      }
      res.writeHead(200, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({ ok: true, keep: result.keep, gained: result.gained,
        consumed: result.consumed || {}, shortfall: result.shortfall || {},
        events: result.events || [], days }));
    } catch (e) {
      res.writeHead(400, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({ error: 'Invalid request body' }));
    }
  });
  return;
}

if (method === 'POST' && url === '/quests') {
  let body = '';
  req.on('data', chunk => { body += chunk; });
  req.on('end', () => {
    try {
      const parsed = JSON.parse(body);
      writeFileAtomic(QUESTS_FILE, JSON.stringify(parsed, null, 2));
      res.writeHead(200, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({ ok: true }));
    } catch (e) {
      res.writeHead(400, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({ error: 'Invalid quests JSON' }));
    }
  });
  return;
}

/* ── Characters: per-character file storage ───────────────────────────
   GET /characters still returns the same merged {name: record} shape the
   client already expects, so nothing on the read side had to change.
   Writes are per-character: POST /characters/{name} writes just that
   character's file, DELETE /characters/{name} removes it. Two people
   editing different characters can no longer race each other — there's
   no single shared file for their saves to collide over. ── */
/* ── GET /sync — combined poll endpoint ──
   Bundles whispers, loot events, roll feed, vendor visibility, and the
   full character roster into ONE response, so a client polling every few
   seconds makes 1 request instead of 5. Supports conditional GET: the
   ETag is a cheap sum of mtimes across the underlying files, so if
   nothing changed since the client's last poll, this returns a bare 304
   instead of re-serializing and re-sending every character on the roster
   every single tick — which, at fast poll rates, is the expensive part. */
if (method === 'GET' && url === '/sync') {
  try {
    const statMs = (f) => { try { return fs.statSync(f).mtimeMs; } catch (e) { return 0; } };
    let charsSig = 0;
    let charFiles = [];
    try {
      charFiles = fs.readdirSync(CHARS_DIR).filter(f => f.endsWith('.json'));
      charFiles.forEach(f => { charsSig += statMs(path.join(CHARS_DIR, f)); });
    } catch (e) { /* CHARS_DIR missing — treat as empty roster */ }
    const sigParts = [
      statMs(WHISPERS_FILE),
      statMs(LOOT_EVENTS_FILE),
      statMs(ROLL_FEED_FILE),
      statMs(DATA_FILE),
      statMs(PARTY_STABLES_FILE),
      statMs(PARTY_PETS_FILE),
      statMs(INV_FILE),
      statMs(VENDORS_FILE),
      statMs(CUSTOM_POOL_FILE),
      charsSig
    ];
    const etag = '"' + sigParts.reduce((a, b) => a + b, 0).toString(16) + '-' + charFiles.length + '"';
    if (req.headers['if-none-match'] === etag) {
      res.writeHead(304);
      res.end();
      return;
    }
    const ledger = readJsonSafe(DATA_FILE, {});
    const characters = {};
    charFiles.forEach(f => {
      const name = decodeURIComponent(f.replace(/\.json$/, ''));
      try { characters[name] = JSON.parse(fs.readFileSync(path.join(CHARS_DIR, f), 'utf8')); }
      catch (e) { /* skip one unreadable character rather than failing the whole sync */ }
    });
    const payload = {
      whispers: readJsonSafe(WHISPERS_FILE, []),
      lootEvents: readJsonSafe(LOOT_EVENTS_FILE, []),
      rollFeed: readJsonSafe(ROLL_FEED_FILE, []),
      vendorVisibility: ledger.vendorVisibility || {},
      // Split out of the ledger recently -- included here so a second open
      // tab (e.g. a player's browser) picks up a DM's purchase/gift
      // without needing its own manual refresh.
      partyStables: readJsonSafe(PARTY_STABLES_FILE, []),
      partyPets: readJsonSafe(PARTY_PETS_FILE, []),
      inv: readJsonSafe(INV_FILE, []),
      vendors: readJsonSafe(VENDORS_FILE, null),
      customPool: readJsonSafe(CUSTOM_POOL_FILE, []),
      characters
    };
    res.writeHead(200, {
      'Content-Type': 'application/json',
      'ETag': etag,
      'Cache-Control': 'no-cache' // always revalidate — this is live game state, not a static asset
    });
    res.end(JSON.stringify(payload));
  } catch (e) {
    res.writeHead(500, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ error: e.message }));
  }
  return;
}

if (method === 'GET' && url === '/characters') {
  try {
    const files = fs.readdirSync(CHARS_DIR).filter(f => f.endsWith('.json'));
    const merged = {};
    files.forEach(f => {
      const name = decodeURIComponent(f.replace(/\.json$/, ''));
      try {
        merged[name] = JSON.parse(fs.readFileSync(path.join(CHARS_DIR, f), 'utf8'));
      } catch (e) { /* skip a single unreadable file rather than failing the whole request */ }
    });
    res.writeHead(200, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify(merged));
  } catch (e) {
    res.writeHead(500, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ error: e.message }));
  }
  return;
}

if (method === 'POST' && url.startsWith('/characters/')) {
  const rawName = decodeURIComponent(url.slice('/characters/'.length));
  if (!rawName) {
    res.writeHead(400, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ error: 'Missing character name' }));
    return;
  }
  let body = '';
  req.on('data', chunk => { body += chunk; });
  req.on('end', () => {
    try {
      const data = JSON.parse(body);
      // Always re-encode the name ourselves rather than trusting the raw
      // URL segment as a filename — this guarantees no '/', '\', or '..'
      // can ever reach the filesystem path, regardless of what was sent.
      const filePath = path.join(CHARS_DIR, encodeURIComponent(rawName) + '.json');
      writeFileAtomic(filePath, JSON.stringify(data, null, 2));
      res.writeHead(200, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({ ok: true }));
    } catch (e) {
      res.writeHead(400, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({ error: 'Invalid character JSON: ' + e.message }));
    }
  });
  return;
}

if (method === 'DELETE' && url.startsWith('/characters/')) {
  const rawName = decodeURIComponent(url.slice('/characters/'.length));
  if (!rawName) {
    res.writeHead(400, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ error: 'Missing character name' }));
    return;
  }
  try {
    const filePath = path.join(CHARS_DIR, encodeURIComponent(rawName) + '.json');
    if (fs.existsSync(filePath)) fs.unlinkSync(filePath);
    res.writeHead(200, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ ok: true }));
  } catch (e) {
    res.writeHead(500, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ error: e.message }));
  }
  return;
}

/* ── Generic split-file routes: bestiary, map, npcs (characters gets its
   own per-file handlers above, not this whole-blob mechanism) ── */
const SPLIT_ROUTES = {
  '/bestiary':         BEST_FILE,
  '/map':              MAP_FILE,
  '/regions':          REGIONS_FILE,
  '/npcs':             NPCS_FILE,
  '/dice_rolls':       ROLLS_FILE,
  '/loading_messages': LOADING_MSG_FILE,
  '/keep':             KEEP_FILE,
  '/world_state':      WORLD_FILE,
  '/bounties':         BOUNTIES_FILE,
  '/rumours':          RUMOURS_FILE,
  '/encounters':       ENCOUNTERS_FILE,
  '/achievements':     ACHIEVEMENTS_FILE,
  '/activity_feed':    ACTIVITY_FILE,
  '/session_tracking': SESSION_FILE,
  '/faction_reputation': FACTION_REP_FILE,
  '/player_activity': PLAYER_ACTIVITY_FILE,
  '/campaign_history': CAMPAIGN_HISTORY_FILE,
  '/titles':            TITLES_FILE,
  '/war_table':         WAR_TABLE_FILE,
  '/item_sets':         ITEM_SETS_FILE,
  '/set_items':         SET_ITEMS_FILE,
  '/whispers':          WHISPERS_FILE,
  '/standard_icons':    STANDARD_ICONS_FILE,
  '/loot_events':       LOOT_EVENTS_FILE,
  '/roll_feed':         ROLL_FEED_FILE,
  '/campaign_items':    CAMPAIGN_ITEMS_FILE,
  '/custom_achievements': CUSTOM_ACHIEVEMENTS_FILE,
  '/dm_journal':          DM_JOURNAL_FILE,
  '/rules':               RULES_FILE,
  '/party_stables':       PARTY_STABLES_FILE,
  '/party_pets':          PARTY_PETS_FILE,
  '/inv':                 INV_FILE,
  '/vendors':             VENDORS_FILE,
  '/custom_pool':         CUSTOM_POOL_FILE
};
if (method === 'GET' && SPLIT_ROUTES[url]) {
  const file = SPLIT_ROUTES[url];
  try {
    const raw = fs.readFileSync(file, 'utf8');
    res.writeHead(200, { 'Content-Type': 'application/json' });
    res.end(raw);
  } catch (e) {
    res.writeHead(500, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ error: 'Could not read ' + path.basename(file) }));
  }
  return;
}

if (method === 'POST' && SPLIT_ROUTES[url]) {
  const file = SPLIT_ROUTES[url];
  let body = '';
  req.on('data', chunk => { body += chunk; });
  req.on('end', () => {
    try {
      const parsed = JSON.parse(body);
      writeFileAtomic(file, JSON.stringify(parsed, null, 2));
      res.writeHead(200, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({ ok: true }));
    } catch (e) {
      res.writeHead(400, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({ error: 'Invalid JSON for ' + path.basename(file) }));
    }
  });
  return;
}


/* ── POST /homebrew/{type}  →  save homebrew data ── */
if (method === 'POST' && url.startsWith('/homebrew/')) {
  const type = url.replace('/homebrew/', '');
  if (!HB_TYPES.includes(type)) {
    res.writeHead(400, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ error: 'Unknown homebrew type' }));
    return;
  }
  let body = '';
  req.on('data', chunk => { body += chunk; });
  req.on('end', () => {
    try {
      const parsed = JSON.parse(body);
      const filePath = path.join(HB_DIR, 'homebrew_' + type + '.json');
      writeFileAtomic(filePath, JSON.stringify(parsed, null, 2));
      res.writeHead(200, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({ ok: true }));
    } catch (e) {
      res.writeHead(400, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({ error: 'Invalid JSON' }));
    }
  });
  return;
}


/* ── POST /reference/{type}  →  cache reference data ── */
if (method === 'POST' && url.startsWith('/reference/')) {
  const type = url.replace('/reference/', '');
  if (!REF_TYPES.includes(type)) {
    res.writeHead(400, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ error: 'Unknown reference type' }));
    return;
  }
  let body = '';
  req.on('data', chunk => { body += chunk; });
  req.on('end', () => {
    try {
      const parsed = JSON.parse(body);
      const filePath = path.join(REF_DIR, type + '.json');
      writeFileAtomic(filePath, JSON.stringify(parsed, null, 2));
      res.writeHead(200, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({ ok: true, count: Array.isArray(parsed) ? parsed.length : 0 }));
    } catch (e) {
      res.writeHead(400, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({ error: 'Invalid JSON' }));
    }
  });
  return;
}


  /* ── POST /data  -->  save state to disk ── */
  if (method === 'POST' && url === '/data') {
    let body = '';
    req.on('data', chunk => { body += chunk; });
    req.on('end', () => {
      try {
        const parsed = JSON.parse(body);
        writeFileAtomic(DATA_FILE, JSON.stringify(parsed, null, 2));
        res.writeHead(200, { 'Content-Type': 'application/json' });
        res.end(JSON.stringify({ ok: true }));
      } catch (e) {
        res.writeHead(400, { 'Content-Type': 'application/json' });
        res.end(JSON.stringify({ error: 'Invalid JSON.' }));
      }
    });
    return;
  }

  /* ── GET /manifest.json  →  dynamically-scoped PWA manifest.
     A DM install and a Player install each get their OWN manifest
     (different name + start_url) based on the ?view= param already
     in the page URL when the browser reads this file. That means
     "Add to Home Screen" from the DM view and from the Player view
     produce two separate, correctly-labeled home-screen icons that
     each launch straight back into that view — no launcher app
     needed. ── */
  if (method === 'GET' && url === '/manifest.json') {
    const rawQuery = req.url.split('?')[1] || '';
    const view = new URLSearchParams(rawQuery).get('view');

    let name = 'Shadows of Calthera';
    let shortName = 'Calthera';
    let startUrl = './';
    if (view === 'player') {
      name = 'Shadows of Calthera — Player';
      shortName = 'Calthera Player';
      startUrl = './?view=player';
    } else {
      // Default covers both "?view=dm" and no param at all, since the
      // app itself already treats a missing view as DM.
      name = 'Shadows of Calthera — DM';
      shortName = 'Calthera DM';
      startUrl = './?view=dm';
    }

    const manifest = {
      name,
      short_name: shortName,
      start_url: startUrl,
      scope: './',
      display: 'standalone',
      background_color: '#1a1a2e',
      theme_color: '#1a1a2e',
      orientation: 'any',
      icons: [
        { src: '/SCFAV.svg', sizes: 'any', type: 'image/svg+xml', purpose: 'any' }
      ]
    };
    res.writeHead(200, { 'Content-Type': 'application/manifest+json' });
    res.end(JSON.stringify(manifest));
    return;
  }

  /* ── Static files ── */
  const entry = STATIC[url];
  if (method === 'GET' && entry) {
    const filePath = resolveStaticFile(entry.file);
    try {
      const content = fs.readFileSync(filePath, 'utf8');
      res.writeHead(200, { 'Content-Type': entry.type });
      res.end(content);
    } catch (e) {
      res.writeHead(404);
      res.end(entry.file + ' not found in server directory (' + __dirname + ').');
    }
    return;
  }

  /* ── 404 ── */
  res.writeHead(404);
  res.end('Not found');
});

/* ══════════════════════════════════════════════════════════
   WAR TABLE — mission resolution cron
   Runs on a timer inside this already-persistent process rather than
   relying on an external scheduler. Every tick, any 'dispatched'
   mission whose resolvesAt has passed gets resolved: outcome rolled,
   rewards/losses applied to Keep + party inventory + faction rep,
   hero cooldowns set, and an activity feed entry logged. Everything
   a resolved mission needs for its "reveal card" (band, roll, chance,
   which effects were negated) is written onto mission.outcome so the
   client never has to recompute it.
   ══════════════════════════════════════════════════════════ */

// Which perk negates which failure-effect tag. Mirrors the client-side
// map used to render the sword/moon/speech-bubble/sparkle/heart icons.
const PERK_NEGATES_TAG = {
  vanguard: 'combat',
  shadow: 'stealth',
  silver_tongue: 'diplomacy',
  arcanist: 'arcane',
  warden: 'injury'
};

// Atomic file write: write to a temp file first, then rename it over the
// real target. A rename is atomic on virtually every filesystem, so a
// server crash or power loss mid-write can never leave a real data file
// half-written or truncated (which would fail to parse on next load,
// potentially losing everything in that file) — worst case, an orphaned
// temp file is left behind and the real file stays at its last good state.
function writeFileAtomic(filePath, contents) {
  const tmpPath = filePath + '.tmp' + process.pid + '-' + Date.now();
  fs.writeFileSync(tmpPath, contents);
  fs.renameSync(tmpPath, filePath);
}

function readJsonSafe(file, fallback) {
  try { return JSON.parse(fs.readFileSync(file, 'utf8')); }
  catch (e) { return fallback; }
}

const IMAGE_MIMES = {
  '.png': 'image/png',
  '.jpg': 'image/jpeg',
  '.jpeg': 'image/jpeg',
  '.webp': 'image/webp',
  '.gif': 'image/gif',
  '.svg': 'image/svg+xml'
};

// Serves a static image file with proper caching: browsers get a
// Cache-Control + ETag + Last-Modified, and a matching If-None-Match on a
// later request gets a 304 (no body re-sent) instead of the full file —
// previously every single load re-downloaded every icon, avatar, and
// background image from scratch, every time, with no caching at all.
// notFoundMessage lets each call site keep its own 404 wording.
function serveImageFile(req, res, filePath, notFoundMessage) {
  if (!fs.existsSync(filePath)) {
    res.writeHead(404);
    res.end(notFoundMessage || 'File not found');
    return;
  }
  try {
    const stat = fs.statSync(filePath);
    const etag = '"' + stat.size.toString(16) + '-' + stat.mtimeMs.toString(16) + '"';
    if (req.headers['if-none-match'] === etag) {
      res.writeHead(304);
      res.end();
      return;
    }
    const ext = path.extname(filePath).toLowerCase();
    const content = fs.readFileSync(filePath);
    res.writeHead(200, {
      'Content-Type': IMAGE_MIMES[ext] || 'application/octet-stream',
      'Cache-Control': 'public, max-age=3600', // 1hr — short enough that a re-uploaded file with the same name isn't stuck stale for long
      'ETag': etag,
      'Last-Modified': stat.mtime.toUTCString()
    });
    res.end(content);
  } catch (e) {
    res.writeHead(500);
    res.end('Could not read file');
  }
}
function writeJsonSafe(file, data) {
  try { writeFileAtomic(file, JSON.stringify(data, null, 2)); return true; }
  catch (e) { console.error('War Table: failed to write ' + path.basename(file) + ':', e.message); return false; }
}

function appendActivity(characterName, type, text) {
  const list = readJsonSafe(ACTIVITY_FILE, []);
  list.push({
    id: 'act' + Date.now() + Math.random().toString(36).slice(2, 6),
    characterName: characterName || null,
    type: type || 'general',
    text: text || '',
    ts: Date.now()
  });
  if (list.length > 500) list.splice(0, list.length - 500);
  writeJsonSafe(ACTIVITY_FILE, list);
}

// Roll and apply the outcome of a single dispatched mission. Mutates
// `mission` in place and writes side effects (Keep, inventory, faction
// rep) to their own files. Returns nothing — caller persists war_table.json.
function resolveMission(mission, wt) {
  const sc = mission.successChanceAtDispatch != null ? mission.successChanceAtDispatch : 50;
  const roll = Math.round(Math.random() * 10000) / 100; // 0.00 - 100.00
  let band;
  if (roll < sc * 0.2) band = 'critical';
  else if (roll < sc) band = 'success';
  else if (roll < sc + (100 - sc) * 0.4) band = 'partial';
  else band = 'failure';

  const assigned = Array.isArray(mission.assignedHeroes) ? mission.assignedHeroes : [];
  const heroPerks = {}; // heroId -> perks[]
  assigned.forEach(a => {
    const hero = wt.heroRoster[a.heroId];
    if (hero) heroPerks[a.heroId] = hero.perks || [];
  });
  const partyPerks = new Set();
  Object.values(heroPerks).forEach(perks => perks.forEach(p => partyPerks.add(p)));

  const keep = readJsonSafe(KEEP_FILE, null);
  const rewardScale = band === 'critical' ? 1.5 : band === 'success' ? 1 : band === 'partial' ? 0.5 : 0;
  const rewardsApplied = { resources: {}, items: [] };
  const effectsApplied = [];
  const effectsNegated = [];

  if (keep) {
    if (!keep.resources) keep.resources = {};
    if (!keep.population) keep.population = {};

    // Rewards — success/critical/partial (scaled)
    if (rewardScale > 0 && mission.rewards && mission.rewards.resources) {
      Object.entries(mission.rewards.resources).forEach(([res, amt]) => {
        const val = Math.round(amt * rewardScale);
        if (val <= 0) return;
        keep.resources[res] = (keep.resources[res] || 0) + val;
        rewardsApplied.resources[res] = val;
      });
    }

    // Failure effects — partial/failure only, minus anything a matching perk negates
    if (band === 'partial' || band === 'failure') {
      const severity = band === 'failure' ? 1 : 0.5;
      (mission.failureEffects || []).forEach(eff => {
        const negatingPerk = Object.keys(PERK_NEGATES_TAG).find(p => PERK_NEGATES_TAG[p] === eff.tag && partyPerks.has(p));
        if (negatingPerk) {
          effectsNegated.push({ tag: eff.tag, type: eff.type, byPerk: negatingPerk });
          return;
        }
        const val = Math.max(1, Math.round((eff.amount || 0) * severity));
        if (eff.type === 'troopLoss') {
          keep.population.guards = Math.max(0, (keep.population.guards || 0) - val);
        } else if (eff.type === 'resourceLoss' && eff.resource) {
          keep.resources[eff.resource] = Math.max(0, (keep.resources[eff.resource] || 0) - val);
        }
        effectsApplied.push({ tag: eff.tag, type: eff.type, amount: val });
      });
    }

    writeJsonSafe(KEEP_FILE, keep);
  }

  // Item rewards — into party inventory (now its own file, Data/inv.json)
  if (rewardScale > 0 && mission.rewards && Array.isArray(mission.rewards.items) && mission.rewards.items.length) {
    const inv = readJsonSafe(INV_FILE, []);
    const invArr = Array.isArray(inv) ? inv : [];
    mission.rewards.items.forEach(it => {
      const qty = Math.max(1, Math.round((it.qty || 1) * rewardScale));
      const existing = invArr.find(x => x.name === it.name);
      if (existing) existing.qty = (existing.qty || 0) + qty;
      else invArr.push({ name: it.name, qty, weight: it.weight || 0, desc: it.desc || '' });
      rewardsApplied.items.push({ name: it.name, qty });
    });
    writeJsonSafe(INV_FILE, invArr);
  }

  // Faction reputation — numeric point accrual (a slow burn by design).
  // mission.rewards.reputation maps faction name -> base points awarded on
  // a plain success; harder/higher-tier missions should carry a larger base
  // so tougher work moves the needle further, while low-tier missions are
  // a trickle (see WT_TIER_CONFIG.suggestedRepPoints client-side). ~100
  // points separates each of the 7 tiers (REP_TIER_MIN above), so it takes
  // a real string of missions to shift a whole tier — deliberate, since
  // story-driven DM adjustments are still the primary way reputation moves.
  // The War Room's "Standing Envoys" upgrade adds a 50% bonus on top of a
  // successful diplomacy-tagged mission instead of a flat extra tier jump.
  const reputationApplied = [];
  if (mission.rewards && mission.rewards.reputation) {
    const wr = keep && keep.buildings && keep.buildings.war_room;
    const hasStandingEnvoys = wr && wr.level === 2 && wr.upgrade === 'war_room_alliances';
    const isDiplomacyMission = (mission.tags || []).includes('diplomacy');
    const rep = readJsonSafe(FACTION_REP_FILE, {});
    Object.entries(mission.rewards.reputation).forEach(([faction, basePoints]) => {
      const base = Number(basePoints) || 0;
      if (!base) return;
      let delta = 0;
      if (band === 'success' || band === 'critical') {
        delta = Math.round(base * (band === 'critical' ? 1.5 : 1));
        if (hasStandingEnvoys && isDiplomacyMission) delta = Math.round(delta * 1.5);
      } else if (band === 'failure') {
        const negated = effectsNegated.some(e => e.tag === 'diplomacy');
        delta = negated ? 0 : -base;
      }
      if (!delta) return;
      const current = migrateRepScore(rep[faction]);
      const next = current + delta;
      rep[faction] = next;
      reputationApplied.push({ faction, delta, newScore: next });
    });
    writeJsonSafe(FACTION_REP_FILE, rep);
  }

  // Hero cooldowns — Warden on the mission halves the whole party's cooldown.
  // mission.tier is 1-6, mapping directly onto Novice..Legendary — the same
  // scale used for character power ratings, so no separate translation.
  const tierIdx = Math.max(0, Math.min(5, (mission.tier || 1) - 1));
  const baseCooldownH = (wt.config.cooldownHoursByTier || [8, 16, 24, 48, 72, 96])[tierIdx];
  const cooldownH = partyPerks.has('warden') ? Math.round(baseCooldownH / 2) : baseCooldownH;
  const cooldownUntil = Date.now() + cooldownH * 3600000;
  assigned.forEach(a => {
    const hero = wt.heroRoster[a.heroId];
    if (hero) { hero.status = 'cooldown'; hero.cooldownUntil = cooldownUntil; }
  });

  mission.status = 'resolved';
  mission.seenBy = [];
  mission.outcome = {
    band, roll, successChance: sc,
    rewardsApplied, effectsApplied, effectsNegated, reputationApplied,
    resolvedAt: Date.now()
  };

  appendActivity(null, 'war_table',
    'War Table mission "' + mission.title + '" resolved: ' + band.toUpperCase() +
    ' (rolled ' + roll + ' vs ' + sc + '% chance).');
}

/* ══════════════════════════════════════════════════════════
   KEEP — resource production & population upkeep
   Wood Cutters, Miners, and Farmers (workers assigned to the
   Lumbermill/Mine/Farmland) generate resources; the population in turn
   consumes food, firewood, ale and livestock. Both run through the exact
   same DM-declared "N days passed" advance (POST /keep/advance_days,
   accrueKeepProduction below) rather than any real-world clock — a table
   that doesn't meet on a fixed schedule can't sensibly be charged for
   however long the server happened to sit running between sessions.
   Output lands in keep.production.pending rather than the treasury
   directly — players collect it from the Keep tab, which gives the
   passive economy a moment of active engagement instead of numbers just
   silently climbing.
   ══════════════════════════════════════════════════════════ */
const PRODUCTION_BUILDINGS = {
  lumbermill:  { workersRequired: 4, produces: [{ resource: 'wood', level1: 40, level2: 75 }] },
  mine:        { workersRequired: 5, produces: [{ resource: 'stone', level1: 35, level2: 65 }, { resource: 'iron', level1: 15, level2: 30 }] },
  farmland:    { workersRequired: 5, produces: [{ resource: 'food', level1: 50, level2: 90 }] },
  pasture:     { workersRequired: 4, produces: [{ resource: 'livestock', level1: 30, level2: 55 }] },
  marketplace: { workersRequired: 5, produces: [{ resource: 'gold', level1: 30, level2: 60 }] }
};
const TAVERN_GOLD_PER_WEEK = [0, 0, 20, 55]; // indexed by tavern.tier (0-3)
const TAVERN_ALE_PER_WEEK = [0, 10, 25, 50]; // mirrors TAVERN_TIERS' alePerWeek in index.html

// Blacksmith, Enchanter, and Jewelcrafter are each Keep buildings that
// unlock a real shop on the Vendors tab (see KEEP_BUILDINGS in index.html)
// — their trade goods flow through the town Marketplace, so once the
// Marketplace is built, each of these adds its own weekly gold on top of
// the Marketplace's base rate. No Marketplace, no bonus — the flavor is
// "there's an actual market for that trade to run through." Enchanter
// carries the largest bonus since it deals in rarer, higher-margin goods.
// Each is staffed by one named NPC (staffNpcId) rather than a headcount —
// mirrors the War Table's "assign a specific hero" pattern — so an
// assigned NPC = full efficiency, no NPC = not operating at all.
const VENDOR_TRADE_BONUS = {
  blacksmith:   { level1: 8,  level2: 15 },
  enchanter:    { level1: 12, level2: 22 },
  jewelcrafter: { level1: 10, level2: 18 }
};

// Full replica of computeKeepRenown() in index.html — same formula, same
// point weights, run here so the gold multiplier below always matches
// what the DM sees on the Keep's own Renown banner. If you tune the
// scoring on one side, update the other; there's no shared source since
// one runs in the browser and one runs here.
function computeKeepRenownServer(keep) {
  let buildingPts = 0;
  Object.values(keep.buildings || {}).forEach(b => { buildingPts += (b && b.level ? b.level : 0) * 5; });
  const wallPts = ((keep.walls && keep.walls.tier) || 0) * 15;
  const housingPts = ((keep.housing && keep.housing.tier) || 0) * 15;
  const tavernPts = ((keep.tavern && keep.tavern.tier) || 0) * 15;

  const ledger = readJsonSafe(DATA_FILE, {});
  const factions = Array.isArray(ledger.factions) ? ledger.factions : [];
  const rep = readJsonSafe(FACTION_REP_FILE, {});
  let factionPts = 0;
  factions.forEach(f => { factionPts += Math.max(0, migrateRepScore(rep[f.name])) / 10; });
  factionPts = Math.round(factionPts);

  const wt = readJsonSafe(WAR_TABLE_FILE, { missions: [] });
  let missionPts = 0;
  (wt.missions || []).forEach(m => {
    if (m.status !== 'resolved' || !m.outcome) return;
    const band = m.outcome.band;
    missionPts += band === 'critical' ? 4 : band === 'success' ? 3 : band === 'partial' ? 1 : 0.5;
  });
  missionPts = Math.round(missionPts);

  return Math.round(buildingPts + wallPts + housingPts + tavernPts + factionPts + missionPts);
}

// Mirrors RENOWN_TIERS' own breakpoints in index.html (0/40/100/180/280/
// 400/550/750) — as the Keep's renown climbs through those same tiers,
// more trade flocks to it and every gold source (Marketplace, the
// specialty-vendor bonus, and the Tavern) earns proportionally more.
// Escalates hard toward the top: gold itself is meant to feel like it
// buys less by the endgame (everything costs more at that point in the
// story), so Realm-Shaping Power deliberately overcorrects — 5x base
// income — rather than a modest bump, to keep a maxed-out Keep's coffers
// feeling as mighty as the title suggests despite that inflation.
const RENOWN_GOLD_MULT_TIERS = [
  { min: 0,   mult: 1.00 },  // Ramshackle Outpost   — +0%
  { min: 40,  mult: 1.05 },  // Fledgling Keep        — +5%
  { min: 100, mult: 1.15 },  // Rising Stronghold     — +15%
  { min: 180, mult: 1.35 },  // Established Domain    — +35%
  { min: 280, mult: 1.75 },  // Renowned Keep         — +75%
  { min: 400, mult: 2.50 },  // Mighty Bastion        — +150%
  { min: 550, mult: 3.50 },  // Legendary Stronghold  — +250%
  { min: 750, mult: 5.00 }   // Realm-Shaping Power   — +400% (5x total)
];
function getRenownGoldMultiplier(score) {
  let mult = 1;
  RENOWN_GOLD_MULT_TIERS.forEach(t => { if (score >= t.min) mult = t.mult; });
  return mult;
}

/* ══════════════════════════════════════════════════════════
   KEEP EVENTS — random happenings rolled alongside production
   Uses the same weekFraction the resource accrual already computes, so
   the odds of something happening scale with in-game days passed, not
   real-world downtime — same fix as production itself. Defence math is a
   full replica of computeDerivedStats()'s Defence formula in index.html;
   keep both in sync if that formula changes.
   ══════════════════════════════════════════════════════════ */
const DEFENCE_BUILDINGS = {
  barracks:      { level1: 10, level2: 18 },
  watchtower:    { level1: 8,  level2: 14 },
  war_room:      { level1: 4,  level2: 8  },
  training_yard: { level1: 6,  level2: 11 },
  holding_cell:  { level1: 2,  level2: 4  }
};
const WALL_TIER_DEFENCE = [10, 20, 32, 50]; // indexed by (walls.tier - 1), matches WALL_TIERS in index.html
function computeKeepDefenceServer(keep) {
  let defence = 10; // base
  defence += Math.round(((keep.population && keep.population.guards) || 0) * 1.5);
  Object.entries(DEFENCE_BUILDINGS).forEach(([key, def]) => {
    const b = keep.buildings && keep.buildings[key];
    if (!b || b.level === 0) return;
    defence += (b.level === 2 ? def.level2 : def.level1);
  });
  const wallTier = (keep.walls && keep.walls.tier) || 0;
  if (wallTier > 0) defence += WALL_TIER_DEFENCE[wallTier - 1] || 0;
  return Math.max(0, Math.min(100, defence));
}

// School (and, in future, any other building that contributes to
// Productivity) makes the whole workforce more efficient — a real
// multiplier on raw-resource output (wood/stone/food/iron/livestock),
// deliberately excluding gold since that's Renown's domain, not labor's.
// Mirrors School's own contribute values in KEEP_BUILDINGS (index.html).
const PRODUCTIVITY_BUILDINGS = {
  school: { workersRequired: 3, level1: 8, level2: 15 }
};
function computeKeepProductivityServer(keep) {
  let productivity = 100; // baseline = no bonus, matches computeDerivedStats() client-side
  Object.entries(PRODUCTIVITY_BUILDINGS).forEach(([key, def]) => {
    const b = keep.buildings && keep.buildings[key];
    if (!b || b.level === 0) return;
    const eff = Math.min(1, (b.workersAssigned || 0) / def.workersRequired);
    productivity += (b.level === 2 ? def.level2 : def.level1) * eff;
  });
  return Math.max(0, productivity) / 100; // as a multiplier, e.g. 1.15 = +15%
}

/* ══════════════════════════════════════════════════════════
   KEEP — population upkeep (resource consumption)
   The counterweight to production: citizens eat, burn firewood to keep
   warm, and drink. Deliberately tuned so a functioning keep still nets
   positive at every stage — upkeep is a drag on growth, not a treadmill
   you can never get ahead of — while the *ratio* of income to upkeep
   widens sharply as buildings tier up. A Lv1 Farmland feeding a shanty
   town clears a small surplus; a Lv2 Farmland with Crop Rotation feeding
   a Stone Quarter with a Lv2 Mess Hall clears several times that, both
   because production multiplies up and because per-head demand
   multiplies down.

   GATING: a resource is only demanded once the keep has some way of
   producing it. No Tavern means nobody expects ale; no Pasture means no
   meat ration. Charging a keep for a need it structurally cannot meet
   would just be a tax on being early.
   ══════════════════════════════════════════════════════════ */
const KEEP_UPKEEP = {
  // perCitizen is per in-game WEEK, matching the production rates above.
  food:      { perCitizen: 2.0, label: 'Rations',      gate: null },
  wood:      { perCitizen: 1.2, label: 'Firewood',     gate: null },
  ale:       { perCitizen: 0.5, label: 'Ale',          gate: 'tavern' },
  livestock: { perCitizen: 0.4, label: 'Meat & dairy', gate: 'pasture' }
};

// Better housing holds heat — a Walled District burns a little over half
// the firewood a shanty town does for the same number of people.
// Indexed by housing.tier, mirrors HOUSING_TIERS in index.html.
const HOUSING_FIREWOOD_MULT = [1.00, 0.88, 0.75, 0.60];

// Proper housing also means proper larders and cellars — less spoilage,
// less waste. A smaller effect than the firewood one, but it's the reason
// a big well-built keep isn't automatically a starving one.
const HOUSING_LARDER_MULT = [1.00, 0.96, 0.92, 0.88];

// How badly an unmet need hurts morale. Going hungry is a crisis; running
// out of ale is a grumble. Applied client-side in computeDerivedStats().
const UPKEEP_SHORTFALL_WEIGHT = { food: 1.5, wood: 1.0, livestock: 0.75, ale: 0.5 };

// Returns { citizens, demand: {resource: perWeek}, notes: {resource: [{label, mult}]} }.
// notes exists purely so the UI can show the DM *why* a line is cheaper
// than base — same "show your working" approach as the stat breakdowns.
function computeKeepUpkeep(keep) {
  const pop = keep.population || {};
  const citizens = Math.max(0, pop.citizens || 0);
  const buildings = keep.buildings || {};
  const tavernTier = (keep.tavern && keep.tavern.tier) || 0;
  const demand = {}, notes = {};
  if (citizens <= 0) return { citizens: 0, demand, notes };

  Object.entries(KEEP_UPKEEP).forEach(([resource, def]) => {
    // A tavern with nobody behind the bar is shut, and a shut tavern doesn't
    // set an expectation it can't meet. Without this, building the cheap
    // Lean-To Bar would saddle the keep with a permanent ale shortage.
    if (def.gate === 'tavern' && (tavernTier <= 0 || ((keep.tavern && keep.tavern.workersAssigned) || 0) <= 0)) return;
    if (def.gate && def.gate !== 'tavern') {
      const g = buildings[def.gate];
      if (!g || g.level === 0) return;
    }

    let mult = 1;
    const parts = [];
    const apply = (m, label) => { mult *= m; parts.push({ label, mult: m }); };

    if (resource === 'food') {
      const mh = buildings.mess_hall;
      if (mh && mh.level >= 1) {
        apply(mh.level === 2 ? 0.78 : 0.90, 'Mess Hall Lv' + mh.level);
        if (mh.level === 2 && mh.upgrade === 'organized_kitchens') apply(0.88, 'Organized Kitchens');
      }
      const ht = Math.max(0, Math.min(HOUSING_LARDER_MULT.length - 1, (keep.housing && keep.housing.tier) || 0));
      if (HOUSING_LARDER_MULT[ht] !== 1) apply(HOUSING_LARDER_MULT[ht], 'Larders & cellars');
    } else if (resource === 'wood') {
      const tier = Math.max(0, Math.min(HOUSING_FIREWOOD_MULT.length - 1, (keep.housing && keep.housing.tier) || 0));
      if (HOUSING_FIREWOOD_MULT[tier] !== 1) apply(HOUSING_FIREWOOD_MULT[tier], 'Housing insulation');
    } else if (resource === 'livestock') {
      const p = buildings.pasture;
      if (p && p.level === 2 && p.upgrade === 'dairy_herd') apply(0.85, 'Dairy Herd');
    } else if (resource === 'ale') {
      if (tavernTier >= 3) apply(0.80, 'Large Tavern brewing at scale');
    }

    const amount = citizens * def.perCitizen * mult;
    if (amount > 0) { demand[resource] = amount; notes[resource] = parts; }
  });

  return { citizens, demand, notes };
}

// Base weekly chance that *something* happens — scaled by weekFraction so
// a short Days Passed advance carries a proportionally small chance and a
// big declared time-skip properly compounds the odds, rather than every
// advance guaranteeing nothing or everything regardless of span.
const KEEP_EVENT_BASE_WEEKLY_CHANCE = 0.25;
const KEEP_EVENT_RAID_LOSS_PCT = 0.12;

function rollKeepEvents(keep, weekFraction, defence) {
  const events = [];
  const chance = Math.min(0.9, KEEP_EVENT_BASE_WEEKLY_CHANCE * weekFraction);
  if (chance <= 0 || Math.random() >= chance) return events;

  const roll = Math.random() * 100;
  const resourceKeys = ['wood', 'stone', 'food', 'iron', 'livestock', 'ale'];

  if (roll < 40) {
    // Raid attempt — d20 + (defence/10) vs DC 12.
    const d20 = Math.floor(Math.random() * 20) + 1;
    const defenceBonus = Math.floor(defence / 10);
    const total = d20 + defenceBonus;
    if (total >= 12) {
      const reward = 5 + Math.floor(Math.random() * 11); // 5-15 gold, spoils from the repelled raiders
      keep.resources.gold = (keep.resources.gold || 0) + reward;
      events.push({ id: 'kev_' + Date.now().toString(36) + Math.random().toString(36).slice(2, 6), ts: Date.now(), type: 'raid_repelled',
        text: 'Raiders tested the Keep\'s defences (rolled ' + total + ' vs DC 12) and were driven off — +' + reward + ' gp in recovered spoils.' });
    } else {
      const goldLoss = Math.round((keep.resources.gold || 0) * KEEP_EVENT_RAID_LOSS_PCT);
      keep.resources.gold = Math.max(0, (keep.resources.gold || 0) - goldLoss);
      const hitResource = resourceKeys[Math.floor(Math.random() * resourceKeys.length)];
      const resLoss = Math.round((keep.resources[hitResource] || 0) * KEEP_EVENT_RAID_LOSS_PCT);
      keep.resources[hitResource] = Math.max(0, (keep.resources[hitResource] || 0) - resLoss);
      events.push({ id: 'kev_' + Date.now().toString(36) + Math.random().toString(36).slice(2, 6), ts: Date.now(), type: 'raided',
        text: 'A raid breached the Keep\'s defences (rolled ' + total + ' vs DC 12) — lost ' + goldLoss + ' gp and ' + resLoss + ' ' + hitResource + '.' });
    }
  } else if (roll < 70) {
    const reward = 10 + Math.floor(Math.random() * 31); // 10-40 gold
    keep.resources.gold = (keep.resources.gold || 0) + reward;
    events.push({ id: 'kev_' + Date.now().toString(36) + Math.random().toString(36).slice(2, 6), ts: Date.now(), type: 'merchants',
      text: 'A caravan of traveling merchants passed through and traded well — +' + reward + ' gp.' });
  } else if (roll < 90) {
    const resource = resourceKeys[Math.floor(Math.random() * resourceKeys.length)];
    const reward = 10 + Math.floor(Math.random() * 21); // 10-30 units
    keep.resources[resource] = (keep.resources[resource] || 0) + reward;
    events.push({ id: 'kev_' + Date.now().toString(36) + Math.random().toString(36).slice(2, 6), ts: Date.now(), type: 'bounty',
      text: 'A bountiful season yielded extra supplies — +' + reward + ' ' + resource + '.' });
  } else {
    events.push({ id: 'kev_' + Date.now().toString(36) + Math.random().toString(36).slice(2, 6), ts: Date.now(), type: 'visitor',
      text: 'A notable visitor arrived at the Keep, drawn by its growing renown — a hook for the DM to develop.' });
  }

  if (!Array.isArray(keep.eventLog)) keep.eventLog = [];
  keep.eventLog.push(...events);
  if (keep.eventLog.length > 25) keep.eventLog.splice(0, keep.eventLog.length - 25);
  return events;
}

function accrueKeepProduction(overrideWeekFraction) {
  const keep = readJsonSafe(KEEP_FILE, null);
  if (!keep) return null;
  if (!keep.production) keep.production = { pending: {}, lastAccrualAt: Date.now() };
  if (!keep.production.pending) keep.production.pending = {};
  if (!keep.buildings) keep.buildings = {};

  const now = Date.now();
  let weekFraction;
  if (typeof overrideWeekFraction === 'number') {
    // DM-specified in-game time (see POST /keep/advance_days below) —
    // used instead of real elapsed time, for exactly the gap the DM says
    // actually passed in the story, not however long the server sat off.
    weekFraction = Math.max(0, overrideWeekFraction);
  } else {
    // Real-time fallback. Only reachable if something calls this function
    // without an explicit day count — nothing in this codebase does
    // anymore (the ambient setInterval that used to do exactly that has
    // been removed; see the comment above resetKeepAccrualClockOnBoot
    // further down). Left in as a safe default rather than throwing, but
    // treat any code path that hits this branch as a bug to fix, not a
    // feature to rely on — the whole point of the DM-driven model is that
    // nothing accrues (production OR upkeep) without a deliberate advance.
    const last = keep.production.lastAccrualAt || now;
    weekFraction = Math.max(0, now - last) / (7 * 24 * 3600000);
  }
  if (weekFraction <= 0) { keep.production.lastAccrualAt = now; writeJsonSafe(KEEP_FILE, keep); return keep; }

  const renownScore = computeKeepRenownServer(keep);
  const renownGoldMult = getRenownGoldMultiplier(renownScore);
  const productivityMult = computeKeepProductivityServer(keep);

  const gained = {};
  Object.entries(PRODUCTION_BUILDINGS).forEach(([key, def]) => {
    const b = keep.buildings[key];
    if (!b || b.level === 0) return;
    const eff = Math.min(1, (b.workersAssigned || 0) / def.workersRequired);
    if (eff <= 0) return;

    let messHallMult = 1, wellMult = 1;
    if (key === 'farmland') {
      const mh = keep.buildings.mess_hall;
      if (mh && mh.level === 2 && mh.upgrade === 'organized_kitchens') messHallMult = 1.15;
      const well = keep.buildings.well;
      if (well && well.level === 2 && well.upgrade === 'aqueduct') wellMult = 1.1;
    }

    def.produces.forEach(p => {
      const base = b.level === 2 ? p.level2 : p.level1;
      let mult = 1;
      if (key === 'lumbermill' && b.upgrade === 'river_flume') mult = 1.15;
      if (key === 'mine' && p.resource === 'iron' && b.upgrade === 'deep_shaft') mult = 1.2;
      if (key === 'farmland' && b.upgrade === 'crop_rotation') mult = 1.2;
      if (key === 'pasture' && b.upgrade === 'selective_breeding') mult = 1.2;
      if (key === 'marketplace' && b.upgrade === 'trade_charter') mult = 1.2;
      // Renown only boosts gold (the trade economy); Productivity (from
      // School) only boosts the raw resources — an educated workforce
      // digs faster, but doesn't make the town more famous.
      const renownFactor = p.resource === 'gold' ? renownGoldMult : 1;
      const productivityFactor = p.resource === 'gold' ? 1 : productivityMult;
      const weekly = base * eff * mult * messHallMult * wellMult * renownFactor * productivityFactor;
      const amt = weekly * weekFraction;
      keep.production.pending[p.resource] = (keep.production.pending[p.resource] || 0) + amt;
      gained[p.resource] = (gained[p.resource] || 0) + amt;
    });
  });

  const marketBuilding = keep.buildings.marketplace;
  if (marketBuilding && marketBuilding.level > 0) {
    let vendorBonusWeekly = 0;
    Object.entries(VENDOR_TRADE_BONUS).forEach(([key, def]) => {
      const b = keep.buildings[key];
      if (!b || b.level === 0 || !b.staffNpcId) return;   // staffed by a named NPC, not a headcount
      vendorBonusWeekly += (b.level === 2 ? def.level2 : def.level1);
    });
    if (vendorBonusWeekly > 0) {
      const amt = vendorBonusWeekly * renownGoldMult * weekFraction;
      keep.production.pending.gold = (keep.production.pending.gold || 0) + amt;
      gained.gold = (gained.gold || 0) + amt;
    }
  }

  const tavern = keep.tavern;
  if (tavern && tavern.tier > 0) {
    const eff = Math.min(1, (tavern.workersAssigned || 0) / 2);
    const weeklyGold = (TAVERN_GOLD_PER_WEEK[tavern.tier] || 0) * eff * renownGoldMult;
    if (weeklyGold > 0) {
      const amt = weeklyGold * weekFraction;
      keep.production.pending.gold = (keep.production.pending.gold || 0) + amt;
      gained.gold = (gained.gold || 0) + amt;
    }
    // Ale is a raw good like wood/food — Productivity (better brewers)
    // boosts it, Renown (fame drawing trade) does not.
    const weeklyAle = (TAVERN_ALE_PER_WEEK[tavern.tier] || 0) * eff * productivityMult;
    if (weeklyAle > 0) {
      const amt = weeklyAle * weekFraction;
      keep.production.pending.ale = (keep.production.pending.ale || 0) + amt;
      gained.ale = (gained.ale || 0) + amt;
    }
  }

  keep.production.lastAccrualAt = now;
  if (!keep.resources) keep.resources = { wood: 0, stone: 0, food: 0, iron: 0, gold: 0, livestock: 0, ale: 0 };

  // ── Population upkeep ──
  // Charged against the incoming stream first, then against the treasury.
  // Doing it in that order means the Collect card shows a true net figure
  // rather than a gross one the DM has to mentally discount, while a keep
  // that produces nothing this week still visibly eats into its stores.
  const upkeep = computeKeepUpkeep(keep);
  const consumed = {}, shortfall = {};
  const upkeepEvents = [];
  Object.entries(upkeep.demand).forEach(([resource, weekly]) => {
    const owedTotal = weekly * weekFraction;
    if (owedTotal <= 0) return;
    let owed = owedTotal;

    const fromPending = Math.min(owed, keep.production.pending[resource] || 0);
    if (fromPending > 0) { keep.production.pending[resource] -= fromPending; owed -= fromPending; }
    const fromStores = Math.min(owed, keep.resources[resource] || 0);
    if (fromStores > 0) { keep.resources[resource] -= fromStores; owed -= fromStores; }

    consumed[resource] = fromPending + fromStores;
    // Stored as the FRACTION of demand left unmet, not the raw shortfall —
    // that way the morale penalty means the same thing whether the DM
    // advanced one day or three weeks.
    if (owed > 0.0001) shortfall[resource] = Math.min(1, owed / owedTotal);
  });
  keep.production.shortfall = shortfall;

  if (Object.keys(shortfall).length) {
    const list = Object.entries(shortfall)
      .map(([r, frac]) => Math.ceil(upkeep.demand[r] * weekFraction * frac) + ' ' + r)
      .join(', ');
    upkeepEvents.push({
      id: 'kev_' + Date.now().toString(36) + Math.random().toString(36).slice(2, 6),
      ts: Date.now(), type: 'shortage',
      text: 'The stores ran dry — the keep came up ' + list + ' short. Morale suffers until supply recovers.'
    });
    if (!Array.isArray(keep.eventLog)) keep.eventLog = [];
    keep.eventLog.push(...upkeepEvents);
  }

  const defence = computeKeepDefenceServer(keep);
  const events = upkeepEvents.concat(rollKeepEvents(keep, weekFraction, defence));
  writeJsonSafe(KEEP_FILE, keep);
  return { keep, gained, consumed, shortfall, events };
}

// The ambient 5-minute real-time ticker that used to live here has been
// removed. It seemed harmless for production alone, but once upkeep landed
// it meant the population was also silently eating through stores on
// whatever cadence the server happened to be running — completely
// decoupled from how much time had actually passed in the story, and
// unmanageable for a table that doesn't keep the server up on a fixed
// schedule. The Keep's economy (both gathering AND upkeep) now moves
// exclusively through the DM's deliberate POST /keep/advance_days call —
// see the "Days Passed" control on the Keep tab. Nothing here runs on a
// timer anymore; if accrueKeepProduction isn't invoked, the Keep simply
// doesn't move.

// Startup used to call accrueKeepProduction() unconditionally, crediting
// whatever real-world time had elapsed since the server last ran — fine
// if the DM's machine stays on between sessions a week apart, but wildly
// wrong if it sat off for a month between two sessions that were only a
// few in-game days apart (a very normal gap for a table that doesn't play
// on a fixed weekly schedule). Startup now just resets the clock without
// crediting that downtime — the DM decides how much in-game time actually
// passed via POST /keep/advance_days below, once, deliberately. With the
// ambient ticker gone this is largely a formality (lastAccrualAt is only
// ever consumed by that same explicit call), but it's cheap insurance
// against ever reintroducing a real-time-elapsed code path by accident.
(function resetKeepAccrualClockOnBoot() {
  const keep = readJsonSafe(KEEP_FILE, null);
  if (!keep) return;
  if (!keep.production) keep.production = { pending: {}, lastAccrualAt: Date.now() };
  keep.production.lastAccrualAt = Date.now();
  writeJsonSafe(KEEP_FILE, keep);
})();


setInterval(() => {
  const wt = readJsonSafe(WAR_TABLE_FILE, null);
  if (!wt || !Array.isArray(wt.missions)) return;
  if (!wt.heroRoster) wt.heroRoster = {};
  if (!wt.config) wt.config = { requiredVoteRatio: 0.5, cooldownHoursByTier: [12, 24, 48, 96], votingWindowHours: 24 };

  const now = Date.now();
  let changed = false;

  wt.missions.forEach(m => {
    if (m.status === 'dispatched' && m.resolvesAt && now >= m.resolvesAt) {
      resolveMission(m, wt);
      changed = true;
    }
    // Voting window expired without majority — refund committed resources
    if (m.status === 'voting' && m.votingDeadline && now >= m.votingDeadline) {
      const keep = readJsonSafe(KEEP_FILE, null);
      if (keep && m.cost) {
        Object.entries(m.cost).forEach(([res, amt]) => {
          if (keep.resources && res in keep.resources) keep.resources[res] = (keep.resources[res] || 0) + amt;
          else if (keep.population && res in keep.population) keep.population[res] = (keep.population[res] || 0) + amt;
        });
        writeJsonSafe(KEEP_FILE, keep);
      }
      (m.assignedHeroes || []).forEach(a => {
        const hero = wt.heroRoster[a.heroId];
        if (hero) hero.status = 'available';
      });
      m.status = 'available';
      m.votes = {};
      m.assignedHeroes = [];
      m.committedAt = null;
      m.votingDeadline = null;
      appendActivity(null, 'war_table', 'War Table mission "' + m.title + '" failed to reach a majority vote — resources refunded.');
      changed = true;
    }
  });

  if (changed) writeJsonSafe(WAR_TABLE_FILE, wt);
}, 60 * 1000);

// Pulls the campaign name straight from index.html (the <h1> inside the
// page header, falling back to <title>), so the console banner always
// matches whatever title is set on the Campaign tab in the Manager --
// no need to hand-edit this file when you rename a campaign.
function getCampaignTitle() {
  try {
    const html = fs.readFileSync(RESOLVED_INDEX, 'utf8');
    const h1Match = html.match(/<div class="hdr">[\s\S]*?<h1>([^<]*)<\/h1>/);
    if (h1Match && h1Match[1].trim()) return h1Match[1].trim();
    const titleMatch = html.match(/<title>([^<]*)<\/title>/);
    if (titleMatch && titleMatch[1].trim()) return titleMatch[1].trim();
  } catch (e) {
    // fall through to default
  }
  return 'Untitled Campaign';
}

// Builds the "+====+ / | text | / +====+" banner box sized to fit
// whatever label is passed in, so long or short campaign names both
// render cleanly instead of overflowing a fixed-width box.
function renderBannerBox(label) {
  const inner = ' ' + label + ' ';
  const width = inner.length;
  const top = '  +' + '='.repeat(width) + '+';
  const mid = '  |' + inner + '|';
  console.log(top);
  console.log(mid);
  console.log(top);
}

server.listen(PORT, '0.0.0.0', () => {
 console.log(`
                 /           /
                /' .,,,,  ./
               /';'     ,/
              / /   ,,//,\`'\`
             ( ,, '_,  ,,,' \`\`
             |    /@  ,,, ;" \`
            /    .   ,''/' \`,\`\`
           /   .     ./, \`,, \` ;
        ,./  .   ,-,',\` ,,/''\\,'
       |   /; ./,,'\`,,'' |   |
       |     /   ','    /    |
        \\___/'   '     |     |
          \`,,'  |      /     \`\\
                /      |        ~\\
               '       (
              :
             ; .         \\--
           :   \\         ;
                                                       Art by Ooyamaneko`);
console.log('');
renderBannerBox('The Ledger -- ' + getCampaignTitle().toUpperCase());
  console.log('');
  console.log('  Running at  http://localhost:' + PORT);
  console.log('  Data file   ' + DATA_FILE);
  console.log('  World file  ' + WORLD_FILE);
  console.log('');
  console.log('  Press Ctrl+C to stop.');
  console.log('');
});