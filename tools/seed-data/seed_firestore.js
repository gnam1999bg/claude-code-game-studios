/**
 * Firestore Seed Data Script
 * Seeds card templates, packs, and items into Firestore
 *
 * Usage: node seed_firestore.js
 * Requires: GOOGLE_APPLICATION_CREDENTIALS env var pointing to service account key
 */

const admin = require('firebase-admin');
const path = require('path');

// Initialize Firebase Admin
admin.initializeApp();
const db = admin.firestore();

// ============================================================
// CARD TEMPLATES
// ============================================================
const cardTemplates = [
  {
    id: 'fire_dragon',
    name: 'Fire Dragon',
    description: 'An ancient dragon wreathed in flames, its scales glow with the heat of a thousand suns.',
    imageUrl: 'assets/art/cards/fire_dragon.png',
    baseRarity: 'legendary',
    basePower: 95,
    category: 'monster',
    lore: 'Born from the heart of a dying star, the Fire Dragon descends upon the mortal realm only when the balance of power shifts too far toward darkness.',
    origin: 'Infernal Peaks',
    artist: 'Gemini Imagen 4',
    isActive: true,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  },
  {
    id: 'ice_phoenix',
    name: 'Ice Phoenix',
    description: 'A majestic frost bird with crystalline feathers radiating icy blue light.',
    imageUrl: 'assets/art/cards/ice_phoenix.png',
    baseRarity: 'legendary',
    basePower: 92,
    category: 'monster',
    lore: 'When the last glacier begins to melt, the Ice Phoenix awakens, spreading its wings to restore the frozen balance of the world.',
    origin: 'Frozen Abyss',
    artist: 'Gemini Imagen 4',
    isActive: true,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  },
  {
    id: 'shadow_assassin',
    name: 'Shadow Assassin',
    description: 'A hooded rogue cloaked in swirling dark shadows and purple mist.',
    imageUrl: 'assets/art/cards/shadow_assassin.png',
    baseRarity: 'diamond',
    basePower: 78,
    category: 'hero',
    lore: 'They say the Shadow Assassin was once a noble knight, corrupted by the Void. Now, no shadow is safe—for each one might be watching.',
    origin: 'Umbral Citadel',
    artist: 'Gemini Imagen 4',
    isActive: true,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  },
  {
    id: 'crystal_golem',
    name: 'Crystal Golem',
    description: 'A massive stone guardian made of glowing crystals and ancient rock.',
    imageUrl: 'assets/art/cards/crystal_golem.png',
    baseRarity: 'diamond',
    basePower: 82,
    category: 'monster',
    lore: 'Carved by the first dwarven king from a mountain of pure amethyst, the Crystal Golem stands eternal watch over the forgotten mines.',
    origin: 'Amethyst Caverns',
    artist: 'Gemini Imagen 4',
    isActive: true,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  },
  {
    id: 'storm_wolf',
    name: 'Storm Wolf',
    description: 'A fierce electrified wolf crackling with blue lightning bolts.',
    imageUrl: 'assets/art/cards/storm_wolf.png',
    baseRarity: 'vip',
    basePower: 65,
    category: 'monster',
    lore: 'Pack alpha of the Thundercrag wolves, this beast channels the fury of the storm through its very bones.',
    origin: 'Thundercrag Peaks',
    artist: 'Gemini Imagen 4',
    isActive: true,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  },
  {
    id: 'nature_spirit',
    name: 'Nature Spirit',
    description: 'A graceful forest fairy made of living vines and flowers.',
    imageUrl: 'assets/art/cards/nature_spirit.png',
    baseRarity: 'vip',
    basePower: 58,
    category: 'spell',
    lore: 'The Nature Spirit is the living will of the Evergreen Forest, summoned when ancient trees are threatened.',
    origin: 'Evergreen Heart',
    artist: 'Gemini Imagen 4',
    isActive: true,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  },
  {
    id: 'thunder_knight',
    name: 'Thunder Knight',
    description: 'A warrior in golden armor wielding a lightning-charged warhammer.',
    imageUrl: 'assets/art/cards/thunder_knight.png',
    baseRarity: 'diamond',
    basePower: 85,
    category: 'hero',
    lore: 'Chosen by the Storm God to be his champion, the Thunder Knight channels divine lightning through his enchanted armor.',
    origin: 'Celestial Fortress',
    artist: 'Gemini Imagen 4',
    isActive: true,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  },
  {
    id: 'dark_sorcerer',
    name: 'Dark Sorcerer',
    description: 'A hooded necromancer with a skull staff and ancient grimoire.',
    imageUrl: 'assets/art/cards/dark_sorcerer.png',
    baseRarity: 'vip',
    basePower: 70,
    category: 'hero',
    lore: 'Once the greatest scholar of the Academy, the Dark Sorcerer turned to forbidden magic after losing everything he loved.',
    origin: 'Ruined Academy',
    artist: 'Gemini Imagen 4',
    isActive: true,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  },
  {
    id: 'holy_guardian',
    name: 'Holy Guardian',
    description: 'An angelic warrior in white and gold armor with radiant wings.',
    imageUrl: 'assets/art/cards/holy_guardian.png',
    baseRarity: 'legendary',
    basePower: 90,
    category: 'hero',
    lore: 'The Holy Guardian descends from the heavens only when the world faces its darkest hour, wielding a blade of pure light.',
    origin: 'Celestial Realm',
    artist: 'Gemini Imagen 4',
    isActive: true,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  },
  {
    id: 'void_serpent',
    name: 'Void Serpent',
    description: 'A cosmic serpent made of dark matter and starlight.',
    imageUrl: 'assets/art/cards/void_serpent.png',
    baseRarity: 'legendary',
    basePower: 98,
    category: 'monster',
    lore: 'The Void Serpent coils through the spaces between dimensions, its body containing entire galaxies within its translucent scales.',
    origin: 'The Void Between',
    artist: 'Gemini Imagen 4',
    isActive: true,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  },
];

// ============================================================
// PACKS
// ============================================================
const packs = [
  {
    id: 'standard_pack',
    name: 'Novice Reliquary',
    type: 'standard',
    price: { coins: 1000, diamonds: 50 },
    cardsPerPack: 5,
    dropRates: { common: 0.72, vip: 0.225, diamond: 0.045, legendary: 0.01 },
    isActive: true,
    templatePool: cardTemplates.map(t => t.id),
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  },
  {
    id: 'premium_pack',
    name: 'Imperial Archive',
    type: 'premium',
    price: { coins: 0, diamonds: 150 },
    cardsPerPack: 5,
    dropRates: { common: 0.50, vip: 0.30, diamond: 0.15, legendary: 0.05 },
    isActive: true,
    templatePool: cardTemplates.map(t => t.id),
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  },
  {
    id: 'legendary_pack',
    name: 'Forbidden Grimoire',
    type: 'event',
    price: { coins: 0, diamonds: 500 },
    cardsPerPack: 5,
    dropRates: { common: 0.30, vip: 0.35, diamond: 0.25, legendary: 0.10 },
    isActive: true,
    availableFrom: admin.firestore.Timestamp.now(),
    availableUntil: admin.firestore.Timestamp.fromDate(
      new Date(Date.now() + 30 * 24 * 60 * 60 * 1000) // 30 days
    ),
    templatePool: cardTemplates.map(t => t.id),
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  },
];

// ============================================================
// ITEMS
// ============================================================
const items = [
  {
    id: 'shield',
    name: 'Protection Shield',
    description: 'Prevents card downgrade on failed upgrade.',
    type: 'boost',
    effect: 'downgrade_protection',
    price: { coins: 500, diamonds: 25 },
    icon: 'shield',
  },
  {
    id: 'lucky_charm',
    name: 'Lucky Charm',
    description: 'Increases upgrade success rate by 10%.',
    type: 'boost',
    effect: 'success_boost_10',
    price: { coins: 300, diamonds: 15 },
    icon: 'four_leaf_clover',
  },
  {
    id: 'super_charm',
    name: 'Super Charm',
    description: 'Increases upgrade success rate by 25%.',
    type: 'boost',
    effect: 'success_boost_25',
    price: { coins: 0, diamonds: 50 },
    icon: 'diamond',
  },
];

// ============================================================
// SEED FUNCTION
// ============================================================
async function seed() {
  console.log('🌱 Seeding Firestore...\n');

  // Seed card templates
  console.log('📇 Seeding card templates...');
  const templateBatch = db.batch();
  for (const template of cardTemplates) {
    const { id, ...data } = template;
    templateBatch.set(db.collection('cardTemplates').doc(id), data);
  }
  await templateBatch.commit();
  console.log(`   ✅ ${cardTemplates.length} card templates seeded`);

  // Seed packs
  console.log('📦 Seeding packs...');
  const packBatch = db.batch();
  for (const pack of packs) {
    const { id, ...data } = pack;
    packBatch.set(db.collection('packs').doc(id), data);
  }
  await packBatch.commit();
  console.log(`   ✅ ${packs.length} packs seeded`);

  // Seed items
  console.log('🧪 Seeding items...');
  const itemBatch = db.batch();
  for (const item of items) {
    const { id, ...data } = item;
    itemBatch.set(db.collection('items').doc(id), data);
  }
  await itemBatch.commit();
  console.log(`   ✅ ${items.length} items seeded`);

  console.log('\n🎉 Seeding complete!');
  console.log(`   Total: ${cardTemplates.length} templates, ${packs.length} packs, ${items.length} items`);
}

seed().catch(console.error);
