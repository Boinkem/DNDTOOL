// Talent Tree data -- kept as its own file (like vendor_data.js) so it's
// easy to find/edit/version separately from the rest of the app logic.
// Loaded via <script src="talent_data.js"></script> before the main script
// block runs, so TALENT_TREES is a ready global by the time any code needs it.
// NOTE: Cleric and Sorcerer only had 2 trees provided in the source
// material (no 3rd tree given for either) -- the UI already renders
// however many tree columns a class has, so this works fine as-is,
// it just means those two classes show 2 columns instead of 3.
const TALENT_TREES = {
  Barbarian: { color:'#dc2626', trees: {
    'Berserker': { icon:'🩸', talents:[
      {level:3, name:'Blood Frenzy', desc:"Trigger: While raging, reduce a hostile creature to 0 HP.\n\nEffect: Gain temporary hit points equal to (2 × Constitution modifier) + Barbarian level.\n\nLimit: Once per turn.", intent:'Rewards aggressive play and turns kills into survivability.'},
      {level:6, name:'Savage Momentum', desc:"Trigger: Score a critical hit while raging.\n\nEffect: Choose one — extend Rage duration by 1 round, or move up to half your movement speed without provoking opportunity attacks. Additionally, your next weapon attack before the end of your next turn deals +1d6 weapon damage.\n\nLimit: Once per round.", intent:'Creates a snowballing berserker playstyle.'},
      {level:9, name:'Killing Spree', desc:"Trigger: Reduce a creature to 0 HP while raging.\n\nEffect: Immediately make one additional weapon attack as a bonus action. If this bonus attack kills another creature, repeat this effect (maximum 2 additional attacks gained per turn).", intent:'Creates a chain-killing melee build.'},
      {level:12, name:'Endless Rage', desc:'Effect: Once per combat, your Rage does not end early even if you fail to attack a hostile creature or take damage on your turn. Additionally, while raging below 50% maximum HP, gain resistance to psychic damage and advantage on saving throws against fear and charm.', intent:'Gives the Barbarian breathing room to reposition or hold back for a turn without losing Rage — without turning Rage into an unlimited-duration toggle.'},
      {level:15, name:'Avatar of War', desc:"Activation: Bonus Action. Duration: 1 minute. Limit: Once per long rest.\n\nEffect: Enter Avatar of War — melee weapon attacks deal +2d6 damage, critical hits occur on rolls of 19-20, and you cannot be frightened or knocked prone.\n\nCost: When the effect ends, gain 1 level of exhaustion.", intent:'A legendary berserker transformation.'}
    ]},
    'Juggernaut': { icon:'🛡️', talents:[
      {level:3, name:'Iron Hide', desc:'Effect: While raging, increase AC by your Constitution modifier ÷ 4 (rounded down), minimum +1, maximum +3.', intent:'Rewards Constitution-focused Barbarians.'},
      {level:6, name:'Unstoppable', desc:"Effect: While raging, your movement speed cannot be reduced below half, and you automatically succeed against being shoved, knocked prone, or forcibly moved.\n\nException: Teleportation effects still function.", intent:'Creates an immovable frontline.'},
      {level:9, name:'Shockwave', desc:"Trigger: Entering Rage.\n\nEffect: Creatures within 10 feet make a Strength saving throw (DC 8 + proficiency bonus + Strength modifier). Failure: take 2d8 thunder damage and fall prone. Success: half damage, no prone.\n\nLimit: Once per Rage.", intent:'Makes Rage impact the battlefield.'},
      {level:12, name:'Living Fortress', desc:"Effect: While raging, allies within 10 feet gain +2 AC and advantage on saving throws against fear.\n\nReaction: When an ally within range takes damage, you may move up to your speed toward them.", intent:'Creates a protective tank Barbarian.'},
      {level:15, name:'Worldbreaker', desc:"Activation: Replace one weapon attack. Limit: Once per short rest.\n\nEffect: Strike the ground — creatures within 15 feet make a Strength saving throw (DC 8 + proficiency bonus + Strength modifier). Failure: take 4d10 bludgeoning damage, fall prone, and are knocked 10 feet away. Success: half damage, no knockback.", intent:'Turns the Barbarian into a siege weapon.'}
    ]},
    'Spirit Walker': { icon:'👻', talents:[
      {level:3, name:'Spirit Guide', desc:'Effect: Gain proficiency in Nature or Religion. While raging, gain advantage on Wisdom (Perception) checks and can communicate simple ideas with spirits.', intent:'Adds spiritual identity outside combat.'},
      {level:6, name:"Ancestor's Protection", desc:"Trigger: Damage a creature while raging.\n\nEffect: That creature has disadvantage when attacking targets other than you until the start of your next turn.\n\nLimit: One creature can be affected at a time.", intent:'Creates a taunting tank mechanic.'},
      {level:9, name:'Ghost Step', desc:"Activation: Bonus Action. Cost: 1 round of Rage duration.\n\nEffect: Until the end of your turn, move through creatures and non-magical objects, and gain resistance to opportunity attack damage.", intent:'Adds supernatural mobility.'},
      {level:12, name:'Spirit Army', desc:"Activation: Bonus Action while raging. Limit: Once per long rest. Duration: 1 minute.\n\nEffect: Summon ancestral spirits. While active, enemies within 10 feet take 1d8 force damage at the start of their turn, and you gain +2 AC.", intent:'Creates an aura-based Barbarian.'},
      {level:15, name:'Primal Ascension', desc:"Activation: Bonus Action. Limit: Once per long rest. Duration: 1 minute.\n\nEffect: Gain a flying speed equal to your walking speed, +2 Strength, +2 Constitution, and your attacks deal +2d6 force damage.\n\nCost: Cannot Rage again until completing a short rest.", intent:'A legendary primal transformation.'}
    ]}
  }},
  Fighter: { color:'#94a3b8', trees: {
    'Weapon Master': { icon:'⚔️', talents:[
      {level:3, name:'Weapon Specialisation', desc:"Activation: Choose one weapon type.\n\nEffect: While using your chosen weapon, gain +1 to attack rolls and increase your weapon damage die by one step (e.g. 1d6→1d8, 1d8→1d10, 1d10→1d12).\n\nLimit: Only applies to your one chosen weapon type.", intent:'Creates a Fighter who masters a signature weapon.'},
      {level:6, name:'Exploit Weakness', desc:"Trigger: Hit a creature with a weapon attack.\n\nEffect: The target's AC is reduced by 1 against your attacks until the start of your next turn (maximum -3 AC).", intent:'Rewards focusing down powerful enemies.'},
      {level:9, name:'Perfect Form', desc:'Trigger: Miss with a weapon attack.\n\nEffect: Once per turn, reroll the attack roll. If the reroll hits, add +1d8 weapon damage.', intent:'Represents flawless martial technique.'},
      {level:12, name:'Relentless Assault', desc:'Trigger: Successfully hit with every attack made during your turn.\n\nEffect: Gain one additional weapon attack as a bonus action.\n\nLimit: Once per turn.', intent:'Rewards accuracy and sustained offense.'},
      {level:15, name:'Master Duelist', desc:'Effect: Against creatures you have damaged this turn, your critical hit range becomes 19-20 and you gain +2 damage per weapon attack.', intent:'Creates a legendary single-target fighter.'}
    ]},
    'Commander': { icon:'🎖️', talents:[
      {level:3, name:'Rallying Orders', desc:'Trigger: Use Second Wind.\n\nEffect: Choose one ally within 30 feet — that ally gains temporary HP equal to your Fighter level + Constitution modifier.', intent:'Turns personal recovery into team support.'},
      {level:6, name:'Coordinated Strike', desc:"Trigger: Hit a creature with a weapon attack.\n\nEffect: Choose one ally within 30 feet. That ally may use their reaction to move up to half their movement speed, or make one weapon attack.\n\nLimit: Once per round.", intent:'Creates a battlefield commander.'},
      {level:9, name:'Tactical Advance', desc:'Trigger: Roll initiative.\n\nEffect: You and allies within 30 feet gain +10 movement speed until the end of the first round. Affected allies also cannot be surprised.', intent:'Creates a prepared military force.'},
      {level:12, name:'Hold the Line', desc:'Effect: Enemies provoke opportunity attacks from you when they enter your reach, move within your reach, or attack an ally within your reach. Your opportunity attacks deal +2d6 weapon damage.', intent:'Creates a frontline protector.'},
      {level:15, name:'Legendary Commander', desc:"Trigger: Use Action Surge.\n\nEffect: Choose one ally within 60 feet — that ally gains one additional action, with advantage on attacks made during it.\n\nLimit: Once per long rest.", intent:'Represents a commander creating a perfect opening.'}
    ]},
    'Vanguard': { icon:'🏇', talents:[
      {level:3, name:'Mobile Combatant', desc:'Effect: Gain +10 movement speed. Standing up from prone costs 0 movement, and opportunity attacks against you deal half damage.', intent:'Creates an aggressive mobile Fighter.'},
      {level:6, name:'Breakthrough', desc:'Trigger: Move at least 15 feet before attacking.\n\nEffect: Your first weapon attack that turn deals +2d6 damage and pushes the target 5 feet.', intent:'Rewards movement-based combat.'},
      {level:9, name:'Combat Momentum', desc:'Trigger: Move at least 20 feet during your turn.\n\nEffect: Gain temporary HP equal to your Fighter level + Strength modifier.\n\nLimit: Once per turn.', intent:'Creates a Fighter who thrives in motion.'},
      {level:12, name:'Whirlwind Advance', desc:'Activation: Action.\n\nEffect: Move up to your movement speed. During this movement you may make one weapon attack against each creature you move adjacent to, up to a maximum equal to your proficiency bonus.', intent:'Creates a battlefield-clearing warrior.'},
      {level:15, name:'Unyielding Charge', desc:"Trigger: Move at least 20 feet toward a creature and hit it with a melee attack.\n\nEffect: The creature makes a Strength saving throw (DC 8 + proficiency bonus + Strength modifier). Failure: knocked prone and pushed 10 feet. Success: remains standing. Either way, the attack deals +3d8 weapon damage.", intent:'Creates a legendary charging warrior.'}
    ]}
  }},
  Rogue: { color:'#7c3aed', trees: {
    'Assassin': { icon:'🗡️', talents:[
      {level:3, name:"Killer's Instinct", desc:'Trigger: Attack a creature that has not yet taken a turn in combat.\n\nEffect: Your first weapon attack against that creature deals +1d6 additional damage (+2d6 if the target is surprised).', intent:'Creates a deadly opening strike playstyle.'},
      {level:6, name:'Precise Strike', desc:'Trigger: Deal Sneak Attack damage.\n\nEffect: You may exchange Sneak Attack dice for accuracy — for each Sneak Attack die removed, gain +2 to the attack roll (e.g. trade 4d6 Sneak Attack for 2d6 Sneak Attack + a +4 attack bonus).', intent:'Allows reliability versus high AC targets.'},
      {level:9, name:'Bleeding Wounds', desc:'Trigger: Deal Sneak Attack damage.\n\nEffect: The target suffers 1d6 bleeding damage at the start of its turn until healed or until it receives magical healing (maximum 3 stacks).', intent:'Adds sustained damage to burst attacks.'},
      {level:12, name:'Death Mark', desc:"Activation: Bonus Action. Target: One creature within 60 feet. Duration: 1 minute.\n\nEffect: While marked, your Sneak Attack deals an additional +2d6 damage, you always know the creature's direction within 1 mile, and it cannot benefit from invisibility against you.\n\nLimit: Once per short rest.", intent:'Creates a dedicated assassination target.'},
      {level:15, name:'Executioner', desc:'Trigger: Attack a creature below 25% maximum HP.\n\nEffect: Your Sneak Attack dice are treated as maximum value (e.g. 8d6 Sneak Attack becomes 48 damage).\n\nLimit: Once per turn.', intent:'Creates a true finisher.'}
    ]},
    'Shadow': { icon:'🌑', talents:[
      {level:3, name:'Shadowstep', desc:'Activation: Bonus Action. Requirement: You must be standing in dim light or darkness.\n\nEffect: Teleport up to 15 feet (60 feet at level 12).', intent:'Creates supernatural mobility.'},
      {level:6, name:'Cloak of Darkness', desc:'Effect: While in dim light or darkness, gain advantage on Stealth checks, creatures relying on sight have disadvantage to detect you, and you may hide while lightly obscured.', intent:'Makes darkness a tactical resource.'},
      {level:9, name:'Silent Killer', desc:'Trigger: Attack while Hidden.\n\nEffect: You remain Hidden if the attack kills the target, and may immediately attempt a Stealth check.', intent:'Allows assassin-style repositioning.'},
      {level:12, name:'Vanish', desc:'Trigger: Use Cunning Action.\n\nEffect: Become invisible until the start of your next turn. Ends early if you attack, cast a spell, or interact with an object.\n\nLimit: Once per short rest.', intent:'Creates a true shadow rogue.'},
      {level:15, name:'Master of Shadows', desc:"Effect: Shadowstep's range becomes 60 feet and no longer requires line of sight — you can teleport between any connected shadows. After teleporting, gain advantage on your next attack.", intent:'Creates a legendary infiltrator.'}
    ]},
    'Trickster': { icon:'🎭', talents:[
      {level:3, name:'Dirty Fighting', desc:"Trigger: Hit a creature with Sneak Attack.\n\nEffect: Choose one — the target has disadvantage on its next attack, cannot take reactions until the start of your next turn, or has its movement speed reduced by 10 feet.\n\nLimit: Once per turn.", intent:'Makes the Rogue a control specialist.'},
      {level:6, name:'Misdirection', desc:'Trigger: A creature misses you with an attack.\n\nEffect: Use your reaction to move up to 15 feet, become hidden if you end behind cover, and force the attacker to reroll if another creature is adjacent to it.\n\nLimit: Once per round.', intent:'Rewards evasive positioning.'},
      {level:9, name:'Evasive Maneuvers', desc:'Effect: When subjected to Dexterity saving throws, opportunity attacks, or area effects, gain a +2 bonus to the saving throw. If you succeed, you may move 10 feet.', intent:'Creates an untouchable Rogue.'},
      {level:12, name:'Confounding Strike', desc:'Trigger: Deal Sneak Attack damage.\n\nEffect: The target makes an Intelligence saving throw (DC 8 + proficiency bonus + Dexterity modifier). Failure: until your next turn it cannot take reactions and has disadvantage against creatures other than you.', intent:'Creates a duelist Rogue.'},
      {level:15, name:'Grand Deceiver', desc:'Activation: Action. Target: One creature within 30 feet.\n\nEffect: The creature makes a Wisdom saving throw (DC 8 + proficiency bonus + Charisma modifier). Failure: for 1 round it treats you as an ally and cannot knowingly harm you.\n\nLimit: Once per long rest.', intent:'Creates the ultimate manipulator.'}
    ]}
  }},
  Ranger: { color:'#84cc16', trees: {
    'Hunter': { icon:'🏹', talents:[
      {level:3, name:"Hunter's Marksmanship", desc:"Trigger: Apply Hunter's Mark to a creature.\n\nEffect: Hunter's Mark's bonus damage improves from +1d6 to +1d8. It no longer requires concentration, and you may move it to a new target as a bonus action instead of only after killing the marked creature.", intent:'Creates a dedicated target hunter.'},
      {level:6, name:'Predator', desc:"Trigger: Attack your Hunter's Mark target.\n\nEffect: Gain +2 damage on weapon attacks against the marked creature. If it's below 50% HP, the bonus increases to +1d6.", intent:'Rewards finishing weakened enemies.'},
      {level:9, name:'Relentless Pursuit', desc:"Trigger: Your Hunter's Mark target moves.\n\nEffect: Use your reaction to move up to half your movement speed. This movement doesn't provoke opportunity attacks and may pass through difficult terrain.", intent:'Makes escaping the Ranger difficult.'},
      {level:12, name:'Trophy Hunter', desc:"Trigger: Score a critical hit against your Hunter's Mark target.\n\nEffect: The attack deals +2 additional weapon damage dice (e.g. a longbow's 1d8 becomes 3d8 total). The target also has disadvantage on its next saving throw against your abilities.", intent:'Creates a monster-slayer fantasy.'},
      {level:15, name:'Apex Predator', desc:"Effect: Against your Hunter's Mark target, critical hits occur on 19-20, your first attack each turn has advantage, and you ignore resistance to your weapon damage.", intent:'Creates a legendary hunter.'}
    ]},
    'Beastmaster': { icon:'🐺', talents:[
      {level:3, name:'Bonded Companion', desc:"Effect: You gain a spirit-bonded animal companion — work with your DM to pick a simple beast stat block (wolf, mastiff, hawk, etc.). If you already have an official companion from your subclass, this bonds with it instead of summoning a new one. Your companion gains additional HP equal to your Ranger level, and an AC bonus equal to your proficiency bonus ÷ 3 (rounded down, minimum +1). You can communicate simple commands to it mentally within 100 feet.", intent:'Lets the tree work for any Ranger, not just Beast Masters — it grants its own companion if you don\'t already have one, and upgrades the one you have if you do.'},
      {level:6, name:'Shared Instincts', desc:'Effect: You and your companion both gain advantage on Perception and Survival checks. When either of you succeeds on an initiative roll, the other gains +2 initiative.', intent:'Creates a coordinated predator pair.'},
      {level:9, name:'Alpha Training', desc:"Effect: Your companion's attacks count as magical, its damage rolls gain a bonus equal to your proficiency bonus, and it gains one additional reaction per round.", intent:'Turns the companion into a real combat threat.'},
      {level:12, name:'Coordinated Assault', desc:'Trigger: You hit a creature with an attack.\n\nEffect: Your companion may use its reaction to make one attack against the same target. If both attacks hit, the target takes an additional +2d6 damage.\n\nLimit: Once per round.', intent:'Creates a synchronized fighting style.'},
      {level:15, name:'King of Beasts', desc:'Activation: Bonus Action. Duration: 1 minute. Limit: Once per long rest.\n\nEffect: Your companion enters Apex Form — its size increases by one category, it gains +2 Strength, +2 Constitution, deals +2d8 damage on attacks, and gains resistance to bludgeoning, piercing, and slashing damage.', intent:'Creates a legendary beast companion.'}
    ]},
    'Warden': { icon:'🌳', talents:[
      {level:3, name:"Nature's Grasp", desc:'Effect: Difficult terrain you create costs enemies 3× movement instead of 2×. You ignore your own terrain effects.', intent:'Creates a battlefield controller.'},
      {level:6, name:'Thorned Ground', desc:'Trigger: A creature enters or moves through your nature effects.\n\nEffect: The creature takes 1d6 piercing damage (2d6 at level 11, 3d6 at level 17).', intent:'Makes terrain dangerous.'},
      {level:9, name:'Rootbound', desc:'Trigger: Deal weapon damage to a creature.\n\nEffect: Target makes a Strength saving throw (DC 8 + proficiency bonus + Wisdom modifier). Failure: movement speed reduced to 0 until the start of your next turn. Success: movement reduced by half.\n\nLimit: Once per turn.', intent:'Adds crowd control.'},
      {level:12, name:'Living Forest', desc:'Activation: Action. Duration: 1 minute. Limit: Once per short rest.\n\nEffect: Create a 20-foot radius zone. Inside it, terrain becomes difficult for enemies, allies gain half cover, and enemies take 2d6 piercing damage when entering.', intent:'Creates a mobile battlefield.'},
      {level:15, name:'Wrath of Nature', desc:'Activation: Bonus Action. Duration: 1 minute. Limit: Once per long rest.\n\nEffect: At the start of each enemy turn inside your terrain, they make a Dexterity saving throw (DC 8 + proficiency bonus + Wisdom modifier). Failure: take 4d8 piercing damage and have movement speed reduced by half. Success: half damage.', intent:'Creates an ultimate nature battlefield.'}
    ]}
  }},
  Paladin: { color:'#fcd34d', trees: {
    'Crusader': { icon:'⚜️', talents:[
      {level:3, name:'Divine Charge', desc:'Trigger: Use Divine Smite.\n\nEffect: You may move up to 10 feet + your Charisma modifier without provoking opportunity attacks. Your next weapon attack before the end of your next turn deals +1d6 radiant damage.', intent:'Creates a mobile offensive Paladin.'},
      {level:6, name:'Empowered Smite', desc:'Trigger: Use Divine Smite.\n\nEffect: Increase Divine Smite damage by +1d8 radiant damage. If the target is Undead, Fiend, or Aberration, add another +1d8 radiant damage.', intent:'Creates a specialist against evil creatures.'},
      {level:9, name:'Radiant Burst', desc:'Trigger: Deal Divine Smite damage.\n\nEffect: Choose creatures within 5 feet of the target — they take half your Divine Smite damage as radiant damage (Dexterity save, DC 8 + proficiency bonus + Charisma modifier, for half).', intent:'Turns single-target damage into area pressure.'},
      {level:12, name:'Holy Execution', desc:"Trigger: Score a critical hit while using Divine Smite.\n\nEffect: In addition to the normal critical hit doubling, treat all of the attack's damage dice — weapon and Divine Smite alike — as though they rolled their maximum value before doubling (e.g. a 1d8 weapon + 4d8 Divine Smite deals (8+32) x 2 = 80 damage instead of a normal roll).", intent:'A real payoff for landing a Smite crit, rather than just restating how critical hits already work.'},
      {level:15, name:'Avatar of Justice', desc:"Activation: Bonus Action. Duration: 1 minute. Limit: Once per long rest.\n\nEffect: While active, Divine Smite costs no spell slot once per turn, weapon attacks deal +2d8 radiant damage, you emit bright light in a 20-foot radius, and fiends and undead have disadvantage attacking you.\n\nCost: Gain one level of exhaustion after the effect ends.", intent:'Creates a temporary divine champion.'}
    ]},
    'Guardian': { icon:'🛡️', talents:[
      {level:3, name:'Sacred Defender', desc:'Effect: Allies within 10 feet gain +1 AC. You also gain +1 AC while at least one ally is within range.', intent:'Creates a protective frontline.'},
      {level:6, name:'Shield of the Faithful', desc:'Trigger: An ally within 10 feet takes damage.\n\nReaction: Reduce the damage by 1d10 + Charisma modifier + Paladin level.', intent:'Turns the Paladin into a damage protector.'},
      {level:9, name:'Intercession', desc:'Trigger: An ally within 30 feet is targeted by an attack.\n\nReaction: Teleport to an unoccupied space adjacent to that ally — the attack targets you instead.\n\nLimit: Once per short rest.', intent:'Creates heroic rescue moments.'},
      {level:12, name:'Bulwark of Light', desc:'Effect: Your Aura of Protection additionally grants resistance to necrotic and radiant damage.', intent:'Creates a holy fortress.'},
      {level:15, name:'Divine Bastion', desc:"Effect: While conscious, you cannot be pushed, pulled, or knocked prone, allies behind you gain half cover, and your Aura of Protection's range increases by 10 feet.", intent:'Creates an immovable guardian.'}
    ]},
    'Zealot': { icon:'🔥', talents:[
      {level:3, name:'Inspiring Presence', desc:'Effect: Whenever you use Lay on Hands, the target also gains temporary HP equal to your Charisma modifier + proficiency bonus.', intent:'Makes healing more impactful.'},
      {level:6, name:'Shared Zeal', desc:'Trigger: Deal Divine Smite damage.\n\nEffect: Choose one ally within 30 feet — their next attack deals +1d8 radiant damage.', intent:'Shares your divine power.'},
      {level:9, name:'Battle Hymn', desc:'Effect: Allies within your Aura of Protection gain +10 movement speed and advantage against fear effects.', intent:'Creates a crusading army.'},
      {level:12, name:'Fanatical Charge', desc:'Trigger: You hit a creature with Divine Smite.\n\nEffect: Allies gain advantage on attacks against that creature until your next turn.', intent:'Creates a coordinated assault.'},
      {level:15, name:'Herald of Glory', desc:'Effect: Your Aura of Protection doubles in size and grants temporary HP equal to your Charisma modifier to allies at the start of their turns.', intent:'Creates a legendary inspirational Paladin.'}
    ]}
  }},
  Cleric: { color:'#fbbf24', trees: {
    'Lightbringer': { icon:'☀️', talents:[
      {level:3, name:'Sacred Flamekeeper', desc:'Effect: Your Sacred Flame cantrip deals one additional damage die (1d8 becomes 2d8). A creature that fails its save against Sacred Flame also has disadvantage on the next saving throw it makes before the start of your next turn.', intent:'Gives Lightbringer a controller/debuff identity at the low end, rather than just the same flat elemental-damage bonus every other elemental caster gets.'},
      {level:6, name:'Solar Blessing', desc:'Trigger: Deal radiant damage.\n\nEffect: Gain temporary HP equal to your proficiency bonus + Wisdom modifier.\n\nLimit: Once per turn.', intent:'Combines offense and defense.'},
      {level:9, name:'Purifying Fire', desc:'Effect: Your radiant damage ignores resistance and half cover bonuses. Against undead and fiends, treat immunity as resistance.', intent:'Creates an anti-corruption specialist.'},
      {level:12, name:"Dawn's Wrath", desc:'Trigger: Deal radiant damage.\n\nEffect: The target cannot become invisible or ethereal until the start of your next turn.', intent:'Counters supernatural enemies.'},
      {level:15, name:'Living Sun', desc:'Activation: Action. Duration: 1 minute. Limit: Once per long rest.\n\nEffect: Create a 30-foot radiant aura. Enemies entering or starting their turn inside take 4d8 radiant damage. Allies inside gain resistance to necrotic damage.', intent:'Creates a walking holy battlefield.'}
    ]},
    'Shepherd': { icon:'🕊️', talents:[
      {level:3, name:'Blessed Healer', desc:'Trigger: Heal another creature.\n\nEffect: You regain HP equal to your proficiency bonus.\n\nLimit: Once per spell.', intent:'Rewards supporting allies.'},
      {level:6, name:'Overflowing Grace', desc:"Effect: Healing above a target's maximum HP becomes temporary HP instead, up to a maximum equal to twice your Cleric level.", intent:'Makes healing proactive.'},
      {level:9, name:'Life Bond', desc:'Reaction: When an ally within 30 feet takes damage, split the damage equally between you and the ally.\n\nLimit: Once per round.', intent:'Creates a true life guardian.'},
      {level:12, name:'Miracle Worker', desc:'Effect: When healing with dice, reroll all 1s (e.g. on a 4d8 healing spell, any rolled 1s are rerolled).', intent:'Improves consistency.'},
      {level:15, name:'Saintly Presence', desc:'Effect: Allies within 10 feet regain HP equal to your Wisdom modifier at the start of their turn.', intent:'Creates a powerful healing aura.'}
    ]}
  }},
  Druid: { color:'#65a30d', trees: {
    'Wildheart': { icon:'🐾', talents:[
      {level:3, name:'Enhanced Form', desc:'Trigger: Enter Wild Shape.\n\nEffect: Your Wild Shape form gains temporary HP equal to your Druid level + Wisdom modifier, and +1 AC while transformed. Your natural weapon attacks count as magical.', intent:'Creates a durable frontline shapeshifter.'},
      {level:6, name:'Predator Form', desc:'Trigger: While in Wild Shape.\n\nEffect: Your natural weapon attacks gain +1d6 damage (+2d6 at Druid level 11, +3d6 at level 17).', intent:'Creates an aggressive beast form.'},
      {level:9, name:'Adaptive Evolution', desc:'Trigger: Enter Wild Shape.\n\nEffect: Choose one adaptation — Climber (climbing speed equal to walking speed), Aquatic (swimming speed equal to walking speed and breathe underwater), Nocturnal (darkvision 120 feet), or Predator (advantage on Perception checks using sight or smell). You may change your choice each time you Wild Shape.', intent:'Makes Wild Shape adaptable.'},
      {level:12, name:'Ancient Beast', desc:'Effect: While in Wild Shape, gain +2 AC, may increase your size by one category if desired, and your attacks count as one size larger for damage (e.g. 1d8 becomes 1d10).', intent:'Creates a legendary beast form.'},
      {level:15, name:'Apex Shape', desc:'Activation: Bonus Action. Limit: Once per long rest. Duration: 1 minute.\n\nEffect: While transformed, gain resistance to all physical damage, your attacks deal +2d8 damage, and you regain 10 HP at the start of each turn.', intent:'Creates an ultimate transformation.'}
    ]},
    'Stormcaller': { icon:'⚡', talents:[
      {level:3, name:'Storm Affinity', desc:'Activation: Choose one damage type — Lightning or Thunder.\n\nEffect: Spells you cast dealing that damage type ignore resistance from non-magical sources (such as environmental effects), and deal an extra +1d4 damage against a target that is wet or wearing metal armor.', intent:'Gives Stormcaller a battlefield-reading, conditional-bonus identity rather than the same flat elemental-damage bonus every other elemental caster gets.'},
      {level:6, name:'Lightning Conduit', desc:'Trigger: Deal lightning damage.\n\nEffect: Choose another creature within 10 feet — it takes 1d6 lightning damage (2d6 at level 12).\n\nLimit: Once per turn.', intent:'Creates chain lightning effects.'},
      {level:9, name:'Tempest Core', desc:'Effect: Gain resistance to lightning and thunder damage. You also cannot be deafened by magical effects.', intent:'Creates storm immunity.'},
      {level:12, name:'Eye of the Storm', desc:'Effect: While concentrating on a storm spell, gain advantage on concentration checks, and enemies within 10 feet have disadvantage on ranged attacks.', intent:'Creates a storm caster who controls space.'},
      {level:15, name:"Nature's Fury", desc:'Activation: Action. Limit: Once per long rest. Duration: 1 minute.\n\nEffect: Create a 30-foot storm aura. At the start of each enemy turn, roll 1d6 — on 1-2, a lightning strike deals 2d10 lightning damage; on 3-4, a thunder burst deals 2d10 thunder damage; on 5-6, a wind attack pushes the target 15 feet.', intent:'Creates a battlefield-changing storm.'}
    ]},
    'Grovekeeper': { icon:'🌿', talents:[
      {level:3, name:'Living Roots', desc:'Effect: Summoned creatures gain temporary HP equal to your Druid level, and add your Wisdom modifier to their damage rolls.', intent:'Creates stronger nature allies.'},
      {level:6, name:'Verdant Growth', desc:'Effect: Plant and terrain spells increase their radius by 10 feet and last 50% longer.', intent:'Enhances battlefield control.'},
      {level:9, name:'Forest Allies', desc:'Effect: When you summon a creature, it gains +2 AC, and the first attack it makes each turn deals +1d8 damage.', intent:'Creates a summon-focused build.'},
      {level:12, name:'Ancient Grove', desc:'Activation: Action. Limit: Once per short rest. Duration: 1 minute.\n\nEffect: Create a 20-foot healing grove. Allies inside regain 1d8 + Wisdom modifier HP at the start of their turn and gain half cover. Enemies inside treat the terrain as difficult terrain.', intent:'Creates a defensive battlefield.'},
      {level:15, name:'World Tree', desc:'Activation: Action. Limit: Once per long rest. Duration: 1 minute.\n\nEffect: Summon a spirit tree with a 30-foot area. Allies gain resistance to all damage and advantage on saving throws. Enemies have movement speed reduced by half and take 3d8 force damage when entering.', intent:'Creates a legendary nature domain.'}
    ]}
  }},
  Monk: { color:'#06b6d4', trees: {
    'Iron Fist': { icon:'✋', talents:[
      {level:3, name:'Flowing Strikes', desc:'Trigger: Use Flurry of Blows.\n\nEffect: If all attacks hit, gain +2 AC until the start of your next turn.', intent:'Rewards accuracy.'},
      {level:6, name:'Perfect Timing', desc:'Trigger: Miss an unarmed strike.\n\nEffect: Once per turn, you may reroll the attack. If the reroll hits, add +1 Martial Arts die of damage.', intent:'Creates reliable martial combat.'},
      {level:9, name:'Combo Master', desc:'Trigger: Hit the same creature multiple times.\n\nEffect: Each consecutive hit against the same target gains +1 damage, up to a maximum of +5. Resets at the start of your next turn.', intent:'Rewards sustained attacks.'},
      {level:12, name:'Hundred Blows', desc:'Effect: Flurry of Blows gains +1 additional attack at no additional Ki cost.', intent:'Creates a rapid striker.'},
      {level:15, name:'Grandmaster', desc:'Effect: Whenever you spend Ki, gain temporary HP equal to your Wisdom modifier + Monk level. Your unarmed strikes also count as one size larger.', intent:'Creates a master martial artist.'}
    ]},
    'Windwalker': { icon:'🌪️', talents:[
      {level:3, name:'Swift Step', desc:'Effect: Increase movement speed by +10 feet. Standing up from prone costs 0 movement.', intent:'Creates unmatched mobility.'},
      {level:6, name:'Air Runner', desc:'Effect: During your turn, you may move across liquids or vertical surfaces; if you end your turn there, you fall normally.', intent:'Creates cinematic movement.'},
      {level:9, name:'Wind Dash', desc:'Effect: Step of the Wind no longer costs Ki. After using it, your next attack deals +1d8 force damage.', intent:'Makes mobility offensive.'},
      {level:12, name:'Untouchable', desc:'Effect: Opportunity attacks against you have disadvantage and deal half damage if they hit.', intent:'Creates an evasive monk.'},
      {level:15, name:'Living Tempest', desc:'Activation: Bonus Action. Limit: Once per long rest. Duration: 1 minute.\n\nEffect: Gain a flying speed equal to your movement speed, your attacks deal +2d8 force damage, and moving past enemies deals your Martial Arts die of damage to them.', intent:'Creates a supernatural martial master.'}
    ]},
    'Inner Dragon': { icon:'🐉', talents:[
      {level:3, name:'Dragon Breath', desc:'Activation: Action. Cost: 1 Ki.\n\nEffect: Exhale elemental energy in a 15-foot cone. Creatures make a Dexterity saving throw (DC 8 + proficiency bonus + Wisdom modifier) or take 2d6 elemental damage (half on success). Damage increases to 3d6 at level 11 and 4d6 at level 17.', intent:'Adds a signature dragon ability.'},
      {level:6, name:'Draconic Ki', desc:'Effect: After a long rest, choose one resistance — Fire, Cold, Lightning, Acid, or Poison. Your attacks also deal +1d4 of that elemental damage.', intent:'Creates elemental monks.'},
      {level:9, name:'Scaled Spirit', desc:'Trigger: Spend Ki.\n\nEffect: Gain temporary HP equal to twice the Ki spent.', intent:'Turns Ki into survivability.'},
      {level:12, name:"Dragon's Fury", desc:'Trigger: Score a critical hit.\n\nEffect: Regain 1 Ki point.\n\nLimit: Once per round.', intent:'Rewards aggressive combat.'},
      {level:15, name:'Ascendant Dragon', desc:'Activation: Bonus Action. Limit: Once per long rest. Duration: 1 minute.\n\nEffect: Gain a flying speed of 40 feet, +2 AC, resistance to your chosen elemental damage, and your attacks deal +2d6 elemental damage.', intent:'Creates a dragon-like martial transformation.'}
    ]}
  }},
  Bard: { color:'#ec4899', trees: {
    'Virtuoso': { icon:'🎻', talents:[
      {level:3, name:'Enhanced Inspiration', desc:'Trigger: Grant Bardic Inspiration.\n\nEffect: Your Bardic Inspiration die increases by one size (d6→d8, d8→d10, d10→d12). Allies may also add your Charisma modifier when they roll it.', intent:'Creates the strongest support-focused Bard.'},
      {level:6, name:'Lingering Notes', desc:"Effect: Bardic Inspiration's duration increases from 10 minutes to 1 hour. If a creature uses it and fails the roll, the inspiration is not consumed.\n\nLimit: Once per short rest per ally.", intent:'Makes inspiration more reliable.'},
      {level:9, name:'Crescendo', desc:'Trigger: An ally successfully uses Bardic Inspiration.\n\nEffect: That ally gains temporary HP equal to the Bardic Inspiration roll + your Charisma modifier.', intent:'Turns support into additional durability.'},
      {level:12, name:'Master Performance', desc:'Trigger: Roll initiative.\n\nEffect: Regain 1 expended Bardic Inspiration. All allies within 30 feet also gain +2 initiative.\n\nLimit: Once per long rest.', intent:'Creates a Bard who controls the opening of combat.'},
      {level:15, name:'Symphony of Heroes', desc:'Activation: Action. Limit: Once per long rest. Duration: 1 minute.\n\nEffect: Allies within 60 feet gain advantage on saving throws, advantage against fear and charm, and may add your Charisma modifier to weapon damage once per turn.', intent:'Creates a legendary battlefield performance.'}
    ]},
    'Skald': { icon:'🪓', talents:[
      {level:3, name:'War Song', desc:'Effect: Once per turn when you hit with a weapon attack, deal +1d6 thunder damage (+2d6 at level 11).', intent:'Creates a melee-focused Bard.'},
      {level:6, name:'Inspiring Strike', desc:'Trigger: Deal weapon damage.\n\nEffect: Choose one ally within 30 feet — they gain temporary HP equal to your Charisma modifier + Bard level.\n\nLimit: Once per round.', intent:'Creates a battle-support playstyle.'},
      {level:9, name:'Heroic Ballad', desc:'Effect: While you have Bardic Inspiration remaining, allies within 10 feet gain +10 movement speed and ignore difficult terrain.', intent:'Creates a mobile warband.'},
      {level:12, name:'Battle Chorus', desc:'Trigger: Use Bardic Inspiration.\n\nEffect: The target may immediately move up to half their speed or make one weapon attack.\n\nLimit: Once per round.', intent:'Combines support and offense.'},
      {level:15, name:'Song of Legends', desc:'Activation: Action. Limit: Once per long rest.\n\nEffect: All allies within 60 feet gain Bardic Inspiration. You also gain one additional action this turn.', intent:'Creates a legendary war leader.'}
    ]},
    'Enchanter': { icon:'🌀', talents:[
      {level:3, name:'Charming Presence', desc:'Effect: Gain expertise in Persuasion or Deception. Your enchantment spells gain +1 to their spell save DC.', intent:'Creates a social and magical manipulator.'},
      {level:6, name:'Beguiling Magic', desc:'Trigger: A creature succeeds on a save against one of your enchantment spells.\n\nEffect: You may force it to reroll the saving throw.\n\nLimit: Once per short rest.', intent:'Makes control magic more reliable.'},
      {level:9, name:'Mesmerizing Words', desc:'Activation: Bonus Action. Target: One creature within 60 feet.\n\nEffect: Wisdom saving throw (DC 8 + proficiency bonus + Charisma modifier). Failure: for 1 minute, the target has disadvantage on attacks against you and cannot willingly move closer to you.', intent:'Creates a battlefield controller.'},
      {level:12, name:'Puppetmaster', desc:"Trigger: A creature fails a save against your charm effect.\n\nEffect: You may issue one simple command (drop weapon, move, defend an ally, stand still) that lasts until the end of the target's next turn.", intent:'Creates direct magical manipulation.'},
      {level:15, name:'Master Manipulator', desc:'Activation: Action. Target: One creature.\n\nEffect: Wisdom saving throw (DC 8 + proficiency bonus + Charisma modifier). Failure: the creature is charmed for 10 minutes and will not directly harm itself.\n\nLimit: Once per long rest.', intent:'Creates the ultimate enchanter.'}
    ]}
  }},
  Sorcerer: { color:'#d946ef', trees: {
    'Elementalist': { icon:'🌋', talents:[
      {level:3, name:'Elemental Affinity', desc:'Activation: Choose one — Fire, Cold, Lightning, Thunder, or Acid.\n\nEffect: Spells dealing that damage type gain +Charisma modifier damage.', intent:'Creates a dedicated elemental caster.'},
      {level:6, name:'Empowered Elements', desc:'Effect: Your chosen elemental spells ignore half resistance and treat immunity as resistance (e.g. fire immunity becomes fire resistance).', intent:'Allows elemental specialization against resistant enemies.'},
      {level:9, name:'Elemental Mastery', desc:'Effect: Gain resistance to your chosen element. When you take damage of that type, gain +2 bonus to your next spell damage roll.', intent:'Creates elemental synergy.'},
      {level:12, name:'Pure Energy', desc:"Effect: Your chosen element ignores resistance and damage reduction entirely. Your spells also deal +1 additional damage die (e.g. Fireball's 8d6 becomes 9d6).", intent:'Creates a true elemental master.'},
      {level:15, name:'Elemental Avatar', desc:'Activation: Bonus Action. Limit: Once per long rest. Duration: 1 minute.\n\nEffect: Gain immunity to your chosen element, a flying speed of 40 feet, and your spells deal +2d8 of that elemental damage.', intent:'Creates an elemental transformation.'}
    ]},
    'Chaos Mage': { icon:'🎲', talents:[
      {level:3, name:'Wild Flux', desc:'Trigger: Spend Sorcery Points.\n\nEffect: Roll 1d6 — on 1-2, gain advantage on your next spell attack; on 3-4, add +1d6 damage to your next spell; on 5-6, regain 1 Sorcery Point.\n\nLimit: Once per turn.', intent:'Creates controlled chaos.'},
      {level:6, name:'Unstable Casting', desc:"Trigger: Cast a spell using Metamagic.\n\nEffect: Roll 1d20 — on a 20, the spell is automatically empowered (maximum damage on one damage die) and doesn't consume the Metamagic cost.", intent:'Rewards risky casting.'},
      {level:9, name:'Chaotic Boon', desc:'Effect: When your Wild Flux triggers, roll its 1d6 twice and choose which result applies.', intent:'Deepens the chaos-magic identity from level 3 without depending on the Wild Magic subclass, so it works for any Sorcerer bloodline.'},
      {level:12, name:'Reality Distortion', desc:'Reaction: When a creature rolls an attack, saving throw, or damage roll, you may add or subtract 1d6.\n\nLimit: A number of times per long rest equal to your Charisma modifier.', intent:'Allows reality manipulation.'},
      {level:15, name:'Master of Chaos', desc:'Effect: Your Wild Flux now rolls its 1d6 three times instead of once, and you choose which result applies (still limited to once per turn, per Wild Flux). Additionally, you are never harmed by your own spells.', intent:'Creates the ultimate chaos caster, built entirely on the tree\'s own Sorcery Point hook rather than a specific subclass feature.'}
    ]}
  }},
  Warlock: { color:'#9333ea', trees: {
    'Soul Reaper': { icon:'💀', talents:[
      {level:3, name:'Soul Harvest', desc:"Trigger: A creature dies within 30 feet of you.\n\nEffect: Gain temporary HP equal to your Warlock level + Charisma modifier. If the creature's CR was equal to your level or higher, gain 1 additional temporary HP per hit die of the creature.\n\nLimit: Once per turn.", intent:'Creates a Warlock who feeds on defeated enemies.'},
      {level:6, name:'Draining Curse', desc:'Trigger: Apply a curse effect to a creature.\n\nEffect: While cursed, the target takes +1d6 necrotic damage the first time each turn you damage it, and you regain HP equal to half the necrotic damage dealt.', intent:'Creates a sustained damage and healing build.'},
      {level:9, name:'Consume Essence', desc:'Trigger: A cursed creature dies.\n\nEffect: Choose one — recover one expended Warlock spell slot of 1st or 2nd level, or gain 1d10 + Charisma modifier healing.\n\nLimit: Once per short rest.', intent:'Rewards maintaining curses.'},
      {level:12, name:'Feast on Souls', desc:'Effect: Your temporary HP from Soul Harvest may stack, up to a maximum of 3× your Warlock level. While above half your maximum temporary HP, your spells deal +1d8 necrotic damage.', intent:'Creates a snowballing dark caster.'},
      {level:15, name:'Reaper Incarnate', desc:"Activation: Bonus Action. Limit: Once per long rest. Duration: 1 minute.\n\nEffect: Gain resistance to necrotic damage, immunity to frightened, and your spells deal +2d8 necrotic damage. When a creature dies within 30 feet, regain 10 HP.\n\nCost: Gain one level of exhaustion after the effect ends.", intent:'Creates a terrifying death mage.'}
    ]},
    'Pact Master': { icon:'📜', talents:[
      {level:3, name:'Strengthened Pact', desc:'Effect: Your Pact Boon improves. Pact of the Blade: your weapon becomes a +1 magic weapon and deals +1d4 force damage. Pact of the Chain: your familiar gains +5 HP per Warlock level and its attacks add your proficiency bonus to damage. Pact of the Tome: gain two additional cantrips, and ritual spells can be cast without material components.', intent:'Makes the pact choice central to the build.'},
      {level:6, name:'Pact Synergy', desc:'Trigger: Use your Pact Boon.\n\nEffect: Gain temporary HP equal to your Charisma modifier + proficiency bonus.\n\nLimit: Once per turn.', intent:'Rewards using pact abilities.'},
      {level:9, name:"Patron's Favor", desc:'Trigger: Cast a Warlock spell.\n\nEffect: Once per short rest, cast a Warlock spell without expending a spell slot, up to a spell level equal to half your proficiency bonus (rounded up).', intent:'Adds resource flexibility.'},
      {level:12, name:'Greater Pact', desc:'Effect: Your Pact Boon gains an advanced upgrade. Pact of the Blade: gain Extra Attack. Pact of the Chain: your familiar can attack using your bonus action. Pact of the Tome: add your Charisma modifier to cantrip damage.', intent:'Creates a true pact specialist.'},
      {level:15, name:'Chosen of the Patron', desc:'Activation: Bonus Action. Limit: Once per long rest. Duration: 1 minute.\n\nEffect: Gain a patron manifestation based on your patron — Fiend: fire resistance and +2d8 fire damage. Archfey: teleport 30 feet and creatures have disadvantage attacking you. Great Old One: psychic resistance and spells ignore half cover.', intent:'Creates a patron-powered transformation.'}
    ]},
    'Voidcaller': { icon:'🌌', talents:[
      {level:3, name:'Void Bolt', desc:'Effect: Eldritch Blast gains +1d6 force damage per beam. Creatures hit cannot benefit from invisibility until your next turn.', intent:'Creates a stronger Eldritch Blast specialist.'},
      {level:6, name:'Cosmic Corruption', desc:'Trigger: Hit a creature with Eldritch Blast.\n\nEffect: The target suffers a -2 penalty to its next saving throw against your spells, until the end of your next turn.', intent:'Creates spell combo potential.'},
      {level:9, name:'Reality Tear', desc:"Trigger: Cast a spell.\n\nEffect: Teleport 10 feet. This teleport doesn't provoke opportunity attacks and can pass through occupied spaces.\n\nLimit: Once per turn.", intent:'Creates a mobile caster.'},
      {level:12, name:'Dark Horizon', desc:'Effect: Gain resistance to psychic and force damage. You cannot be magically frightened or charmed.', intent:'Creates an eldritch survivor.'},
      {level:15, name:'Herald of the Void', desc:'Activation: Action. Limit: Once per long rest. Duration: 1 minute.\n\nEffect: Create a 20-foot void zone. Enemies inside have movement speed reduced by half and take 3d8 force damage at the start of their turn. Allies inside gain advantage on concentration checks.', intent:'Creates a battlefield-controlling Warlock.'}
    ]}
  }},
  Wizard: { color:'#3b82f6', trees: {
    'Arcanist': { icon:'📖', talents:[
      {level:3, name:'Arcane Efficiency', desc:'Effect: Once per turn, reduce the spell slot level required for a spell by 1, to a minimum of a 1st-level slot. Spells cannot be reduced below their original level.', intent:'Creates a resource-efficient Wizard.'},
      {level:6, name:'Spell Echo', desc:'Trigger: Cast a spell that deals damage.\n\nEffect: Roll a d20 — on 15+, repeat one damage die (e.g. Fireball\'s 8d6 rolls one additional d6).', intent:'Creates unpredictable magical amplification.'},
      {level:9, name:'Improved Formula', desc:'Effect: Choose one prepared spell — it gains one modification of your choice: +50% range, +1 damage die, doubled duration, or one additional target. You may change the chosen spell after a long rest.', intent:'Creates signature spells.'},
      {level:12, name:'Arcane Overflow', desc:'Trigger: Reduce a creature to 0 HP with a spell.\n\nEffect: Regain one spell slot, up to 3rd level.\n\nLimit: Once per short rest.', intent:'Rewards powerful spellcasting.'},
      {level:15, name:'Archmage', desc:'Activation: Free Action. Limit: Once per long rest.\n\nEffect: Cast one prepared spell of up to 5th level without expending a spell slot or material components.', intent:'Creates a legendary spellcaster.'}
    ]},
    'Chronomancer': { icon:'⏳', talents:[
      {level:3, name:'Temporal Shift', desc:'Effect: Add your proficiency bonus to initiative rolls. You cannot be surprised.', intent:'Creates a prepared time mage.'},
      {level:6, name:'Haste Mind', desc:'Effect: Gain advantage on concentration checks. When your concentration would end, you may use your reaction and spend 1 spell slot to maintain it.', intent:'Creates stronger sustained magic.'},
      {level:9, name:'Delayed Spell', desc:'Activation: Bonus Action.\n\nEffect: Store one spell to activate at the start of your next turn, when a creature enters an area, or when a chosen condition is met.\n\nLimit: Once per short rest.', intent:'Creates tactical spell setups.'},
      {level:12, name:'Time Fracture', desc:'Reaction: When a creature rolls an attack, saving throw, or ability check, force it to reroll.\n\nLimit: A number of times per long rest equal to your Intelligence modifier.', intent:'Creates control over fate.'},
      {level:15, name:'Master of Time', desc:'Activation: Bonus Action. Limit: Once per long rest.\n\nEffect: Take an additional turn immediately after your current one. During the extra turn, you cannot cast more than one spell of 5th level or lower.', intent:'Creates a true time wizard.'}
    ]},
    'Spellblade': { icon:'✨', talents:[
      {level:3, name:'Arcane Weapon', desc:'Activation: Choose one weapon.\n\nEffect: It gains a +1 magical enhancement and deals +1d4 force damage.', intent:'Creates a weapon-focused Wizard.'},
      {level:6, name:'Mage Armor Mastery', desc:"Effect: Mage Armor's AC becomes 13 + Dexterity modifier + Intelligence modifier (maximum +5 Intelligence bonus).", intent:'Creates a durable battle mage.'},
      {level:9, name:'Arcane Riposte', desc:'Trigger: A creature misses you with a melee attack.\n\nReaction: Cast one cantrip against that creature.\n\nLimit: Once per round.', intent:'Creates magical counterattacks.'},
      {level:12, name:'Spellstrike', desc:"Effect: When making a weapon attack, you may replace its damage with a spell's damage (e.g. weapon hit + Shocking Grasp damage). The spell must have a casting time of one action and a range of touch.\n\nLimit: Once per turn.", intent:'Creates a true spellsword.'},
      {level:15, name:'Arcane Champion', desc:'Activation: Bonus Action. Limit: Once per long rest. Duration: 1 minute.\n\nEffect: Gain resistance to all damage, weapon attacks deal +2d8 force damage, and spell attacks gain advantage.', intent:'Creates the ultimate battle mage.'}
    ]}
  }}
};
