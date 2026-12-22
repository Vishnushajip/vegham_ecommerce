import * as admin from 'firebase-admin';
import { randomUUID } from 'crypto';
import { readFileSync } from 'fs';
import { join } from 'path';
import {
  AccountStatus,
  COLLECTIONS,
  DASHBOARD_SUMMARY_DOC,
  DeliveryZone,
  ProductUnit,
  ShopApprovalStatus,
  UserRole,
} from '../common/constants/domain.constants';
import { normalizeSearchText, toMinorUnits } from '../common/utils/helpers';

const PROJECT_ID = process.env.FIREBASE_PROJECT_ID ?? 'vegham-904ee';
const STORAGE_BUCKET =
  process.env.FIREBASE_STORAGE_BUCKET ?? 'vegham-904ee.firebasestorage.app';
const ADMIN_EMAIL = process.env.SEED_ADMIN_EMAIL;
const ADMIN_PASSWORD = process.env.SEED_ADMIN_PASSWORD;
const OWNER_EMAIL = process.env.SEED_OWNER_EMAIL;
const OWNER_PASSWORD = process.env.SEED_OWNER_PASSWORD;
if (!ADMIN_EMAIL || !ADMIN_PASSWORD || !OWNER_EMAIL || !OWNER_PASSWORD) {
  throw new Error(
    'SEED_ADMIN_EMAIL, SEED_ADMIN_PASSWORD, SEED_OWNER_EMAIL, and SEED_OWNER_PASSWORD environment variables are required.',
  );
}
const ASSET_DIR = join(__dirname, '..', '..', 'seed-assets');
const USING_EMULATOR = Boolean(process.env.FIRESTORE_EMULATOR_HOST);
const ALLOW_PRODUCTION = process.argv.includes('--allow-production');

const CATEGORIES = [
  { id: 'groceries', name: 'Groceries', type: 'BOTH', sortOrder: 1, isActive: true },
  { id: 'fruits-vegetables', name: 'Fruits & Vegetables', type: 'BOTH', sortOrder: 2, isActive: true },
  { id: 'dairy-bakery', name: 'Dairy & Bakery', type: 'BOTH', sortOrder: 3, isActive: true },
  { id: 'beverages', name: 'Beverages', type: 'PRODUCT', sortOrder: 4, isActive: true },
  { id: 'snacks', name: 'Snacks & Packaged', type: 'PRODUCT', sortOrder: 5, isActive: true },
  { id: 'meat-seafood', name: 'Meat & Seafood', type: 'BOTH', sortOrder: 6, isActive: true },
  { id: 'household', name: 'Household Essentials', type: 'BOTH', sortOrder: 7, isActive: true },
  { id: 'personal-care', name: 'Personal Care', type: 'PRODUCT', sortOrder: 8, isActive: true },
];

const SEED_PRODUCTS = [
  { name: 'Nendran Banana (Kerala)', cat: 'fruits-vegetables', price: 68, offer: 59, unit: ProductUnit.KILOGRAM, qty: 45, image: 'bananas.jpg', description: 'Farm-picked Nendran bananas from Wayanad, ideal for chips, steaming and payasam.' },
  { name: 'Alphonso Mangoes', cat: 'fruits-vegetables', price: 380, offer: 349, unit: ProductUnit.KILOGRAM, qty: 18, image: 'mangoes.jpg', description: 'Naturally ripened Alphonso mangoes, sweet and fibre-free. Sorted by hand.' },
  { name: 'Farm Fresh Tomatoes', cat: 'fruits-vegetables', price: 42, offer: 36, unit: ProductUnit.KILOGRAM, qty: 60, image: 'tomatoes.jpg', description: 'Firm, vine-ripened tomatoes delivered the same morning they are picked.' },
  { name: 'Kerala Matta Rice (Rosematta)', cat: 'groceries', price: 84, offer: 76, unit: ProductUnit.KILOGRAM, qty: 120, image: 'rice.jpg', description: 'Traditional red parboiled Palakkadan matta rice, rich in fibre and flavour.' },
  { name: 'Virgin Coconut Oil (Cold Pressed)', cat: 'groceries', price: 360, offer: 329, unit: ProductUnit.LITRE, qty: 30, image: 'coconut_oil.jpg', description: 'Cold-pressed from fresh Kozhikode coconuts. No additives, no refining.' },
  { name: 'Malabar Whole Spices Box', cat: 'groceries', price: 450, offer: 410, unit: ProductUnit.PACK, qty: 25, image: 'spices.jpg', description: 'Pepper, cardamom, cloves, cinnamon and bay leaf from Malabar spice farms.' },
  { name: 'Wayanad Filter Coffee Powder', cat: 'beverages', price: 320, offer: 295, unit: ProductUnit.PACK, qty: 40, image: 'coffee.jpg', description: 'Freshly roasted and ground Arabica-Robusta blend with a hint of chicory.' },
  { name: 'Fresh Toned Milk', cat: 'dairy-bakery', price: 56, offer: null, unit: ProductUnit.LITRE, qty: 80, image: 'milk.jpg', description: 'Pasteurised toned milk delivered chilled every morning.' },
];

async function wipeEverything(
  auth: admin.auth.Auth,
  db: admin.firestore.Firestore,
  bucket: ReturnType<admin.storage.Storage['bucket']>,
): Promise<void> {
  let pageToken: string | undefined;
  do {
    const page = await auth.listUsers(1000, pageToken);
    if (page.users.length > 0) {
      await auth.deleteUsers(page.users.map((u) => u.uid));
    }
    pageToken = page.pageToken;
  } while (pageToken);

  for (const collection of Object.values(COLLECTIONS)) {
    await db.recursiveDelete(db.collection(collection));
  }
  await bucket.deleteFiles({ prefix: 'shops/', force: true });
  await bucket.deleteFiles({ prefix: 'products/', force: true });
}

async function uploadSeedImage(
  bucket: ReturnType<admin.storage.Storage['bucket']>,
  folder: 'shops' | 'products',
  ownerSegment: string,
  fileName: string,
): Promise<string> {
  const storagePath = `${folder}/${ownerSegment}/${randomUUID()}.jpg`;
  await bucket.file(storagePath).save(readFileSync(join(ASSET_DIR, fileName)), {
    contentType: 'image/jpeg',
    resumable: false,
    metadata: { cacheControl: 'public, max-age=86400' },
  });
  return storagePath;
}

async function seed(): Promise<void> {
  if (!USING_EMULATOR && !ALLOW_PRODUCTION) {
    throw new Error(
      'Refusing to wipe a live Firebase project. Run against emulators, or pass --allow-production to confirm.',
    );
  }

  admin.initializeApp({ projectId: PROJECT_ID, storageBucket: STORAGE_BUCKET });
  const auth = admin.auth();
  const db = admin.firestore();
  const bucket = admin.storage().bucket();
  const now = new Date().toISOString();

  await wipeEverything(auth, db, bucket);

  for (const category of CATEGORIES) {
    await db.collection(COLLECTIONS.CATEGORIES).doc(category.id).set(category);
  }

  const adminUser = await auth.createUser({
    email: ADMIN_EMAIL,
    password: ADMIN_PASSWORD,
    displayName: 'Vegham Admin',
    emailVerified: true,
  });
  await db.collection(COLLECTIONS.USERS).doc(adminUser.uid).set({
    id: adminUser.uid,
    email: ADMIN_EMAIL,
    name: 'Vegham Admin',
    mobileNumber: '+919946000100',
    role: UserRole.ADMIN,
    shopId: null,
    accountStatus: AccountStatus.ACTIVE,
    createdAt: now,
    updatedAt: now,
  });

  const ownerName = 'Mohammed Rafi K';
  const ownerMobile = '+919847123456';
  const shopId = 'shop-malabar-fresh-mart';
  const owner = await auth.createUser({
    email: OWNER_EMAIL,
    password: OWNER_PASSWORD,
    displayName: ownerName,
    emailVerified: true,
  });
  await db.collection(COLLECTIONS.USERS).doc(owner.uid).set({
    id: owner.uid,
    email: OWNER_EMAIL,
    name: ownerName,
    mobileNumber: ownerMobile,
    role: UserRole.SHOP_OWNER,
    shopId,
    accountStatus: AccountStatus.ACTIVE,
    createdAt: now,
    updatedAt: now,
  });

  const shopPhoto = await uploadSeedImage(bucket, 'shops', owner.uid, 'calicut_shop.jpg');
  const shopName = 'Malabar Fresh Mart';
  await db.collection(COLLECTIONS.SHOPS).doc(shopId).set({
    ownerId: owner.uid,
    ownerName,
    shopName,
    shopNameNormalized: normalizeSearchText(shopName),
    mobileNumber: ownerMobile,
    email: OWNER_EMAIL,
    categoryId: 'fruits-vegetables',
    address: 'Mavoor Road, Arayidathupalam, Kozhikode (Calicut), Kerala 673004',
    deliveryZone: DeliveryZone.ZONE_1,
    photographPath: shopPhoto,
    latitude: 11.2588,
    longitude: 75.7804,
    approvalStatus: ShopApprovalStatus.APPROVED,
    isActive: true,
    rejectionReason: null,
    approvedBy: adminUser.uid,
    approvedAt: now,
    createdAt: now,
    updatedAt: now,
  });

  const createdBase = Date.now() - SEED_PRODUCTS.length * 60000;
  for (let i = 0; i < SEED_PRODUCTS.length; i++) {
    const product = SEED_PRODUCTS[i];
    const imagePath = await uploadSeedImage(bucket, 'products', shopId, product.image);
    const timestamp = new Date(createdBase + i * 60000).toISOString();
    await db
      .collection(COLLECTIONS.PRODUCTS)
      .doc(`prod-malabar-${String(i + 1).padStart(2, '0')}`)
      .set({
        shopId,
        name: product.name,
        nameNormalized: normalizeSearchText(product.name),
        categoryId: product.cat,
        imagePath,
        sellingPricePaise: toMinorUnits(product.price),
        offerPricePaise: product.offer !== null ? toMinorUnits(product.offer) : null,
        unit: product.unit,
        availableQuantity: product.qty,
        description: product.description,
        isAvailable: product.qty > 0,
        isDeleted: false,
        createdAt: timestamp,
        updatedAt: timestamp,
      });
  }

  await db.collection(COLLECTIONS.DASHBOARD_STATS).doc(DASHBOARD_SUMMARY_DOC).set({
    totalShops: 1,
    activeShops: 1,
    pendingShops: 0,
    rejectedShops: 0,
    totalProducts: SEED_PRODUCTS.length,
    updatedAt: now,
  });

  console.log(`Seed completed for project ${PROJECT_ID}${USING_EMULATOR ? ' (emulator)' : ''}.`);
  console.log(`Admin login: username "admin" (${ADMIN_EMAIL})`);
  console.log(`Shop owner login: ${OWNER_EMAIL}`);
}

seed().catch((error: unknown) => {
  console.error('Seed failed:', error);
  process.exit(1);
});
