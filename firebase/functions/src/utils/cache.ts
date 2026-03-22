import * as admin from "firebase-admin";

interface CacheEntry<T> {
  data: T;
  fetchedAt: number;
}

const CACHE_TTL_MS = 5 * 60 * 1000; // 5 minutes

let templateCache: CacheEntry<Array<{
  id: string;
  name: string;
  imageUrl: string;
  baseRarity: string;
  basePower: number;
  isActive: boolean;
}>> | null = null;

let packCache: CacheEntry<Map<string, FirebaseFirestore.DocumentData>> | null = null;

function isFresh<T>(entry: CacheEntry<T> | null): entry is CacheEntry<T> {
  if (!entry) return false;
  return Date.now() - entry.fetchedAt < CACHE_TTL_MS;
}

export async function getCachedTemplates(
  firestore: admin.firestore.Firestore
): Promise<Array<{
  id: string;
  name: string;
  imageUrl: string;
  baseRarity: string;
  basePower: number;
  isActive: boolean;
}>> {
  if (isFresh(templateCache)) {
    return templateCache.data;
  }

  const snap = await firestore
    .collection("cardTemplates")
    .where("isActive", "==", true)
    .get();

  const templates = snap.docs.map((doc) => {
    const d = doc.data();
    return {
      id: doc.id,
      name: d.name as string,
      imageUrl: d.imageUrl as string,
      baseRarity: d.baseRarity as string,
      basePower: d.basePower as number,
      isActive: d.isActive as boolean,
    };
  });

  templateCache = { data: templates, fetchedAt: Date.now() };
  return templates;
}

export async function getCachedPacks(
  firestore: admin.firestore.Firestore
): Promise<Map<string, FirebaseFirestore.DocumentData>> {
  if (isFresh(packCache)) {
    return packCache.data;
  }

  const snap = await firestore
    .collection("packs")
    .where("isActive", "==", true)
    .get();

  const packs = new Map<string, FirebaseFirestore.DocumentData>();
  snap.docs.forEach((doc) => {
    packs.set(doc.id, doc.data());
  });

  packCache = { data: packs, fetchedAt: Date.now() };
  return packs;
}
