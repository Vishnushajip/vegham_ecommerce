import * as admin from 'firebase-admin';
import {
  AccountStatus,
  COLLECTIONS,
  ShopApprovalStatus,
  ShopPagePermission,
  STAFF_LOGIN_DOMAIN,
  UserRole,
} from '../common/constants/domain.constants';
import { buildDemoData, DemoProduct } from './demo-data';

const PROJECT_ID = process.env.FIREBASE_PROJECT_ID ?? 'vegham-904ee';
const USING_EMULATOR = Boolean(process.env.FIRESTORE_EMULATOR_HOST);
const ALLOW_PRODUCTION = process.argv.includes('--allow-production');
const SHOP_ARG_INDEX = process.argv.indexOf('--shop');
const ONLY_SHOP_ID = SHOP_ARG_INDEX >= 0 ? process.argv[SHOP_ARG_INDEX + 1] : undefined;
const STAFF_PASSWORD = process.env.SEED_STAFF_PASSWORD;
const BATCH_SIZE = 400;

interface DemoStaff {
  prefix: string;
  name: string;
  staffRole: string;
  mobileNumber: string;
  allowedPages: ShopPagePermission[];
}

const DEMO_STAFF: DemoStaff[] = [
  {
    prefix: 'manager',
    name: 'Suresh Babu',
    staffRole: 'Branch Manager',
    mobileNumber: '+919847200001',
    allowedPages: ['dashboard', 'orders', 'products', 'customers', 'analytics'],
  },
  {
    prefix: 'cashier',
    name: 'Reshma Nair',
    staffRole: 'Cashier',
    mobileNumber: '+919847200002',
    allowedPages: ['orders', 'analytics'],
  },
  {
    prefix: 'stock',
    name: 'Anwar Sadath',
    staffRole: 'Store Keeper',
    mobileNumber: '+919847200003',
    allowedPages: ['dashboard', 'products'],
  },
];

async function commitInChunks(
  db: admin.firestore.Firestore,
  operations: Array<(batch: admin.firestore.WriteBatch) => void>,
): Promise<void> {
  for (let i = 0; i < operations.length; i += BATCH_SIZE) {
    const batch = db.batch();
    operations.slice(i, i + BATCH_SIZE).forEach((apply) => apply(batch));
    await batch.commit();
  }
}

async function clearDemoDocuments(
  db: admin.firestore.Firestore,
  collection: string,
  shopId: string,
): Promise<void> {
  const snap = await db
    .collection(collection)
    .where('shopId', '==', shopId)
    .where('isDemo', '==', true)
    .get();
  await commitInChunks(
    db,
    snap.docs.map((doc) => (batch) => batch.delete(doc.ref)),
  );
}

async function seedStaff(
  auth: admin.auth.Auth,
  db: admin.firestore.Firestore,
  shopId: string,
  ownerId: string,
): Promise<string[]> {
  if (!STAFF_PASSWORD) {
    return [];
  }
  const shopSlug = shopId.replace(/^shop-/, '').split('-')[0].slice(0, 12);
  const created: string[] = [];
  const now = new Date().toISOString();

  for (const staff of DEMO_STAFF) {
    const username = `${staff.prefix}.${shopSlug}`;
    const email = `${username}@${STAFF_LOGIN_DOMAIN}`;
    let uid: string;
    try {
      uid = (await auth.getUserByEmail(email)).uid;
      await auth.updateUser(uid, { password: STAFF_PASSWORD, disabled: false });
    } catch {
      uid = (
        await auth.createUser({
          email,
          password: STAFF_PASSWORD,
          displayName: staff.name,
        })
      ).uid;
    }
    await auth.setCustomUserClaims(uid, { role: UserRole.SHOP_STAFF, shopId });
    await db.collection(COLLECTIONS.USERS).doc(uid).set(
      {
        id: uid,
        username,
        email,
        name: staff.name,
        mobileNumber: staff.mobileNumber,
        role: UserRole.SHOP_STAFF,
        staffRole: staff.staffRole,
        allowedPages: staff.allowedPages,
        shopId,
        accountStatus: AccountStatus.ACTIVE,
        createdBy: ownerId,
        createdAt: now,
        updatedAt: now,
        isDemo: true,
      },
      { merge: true },
    );
    created.push(`${staff.staffRole}: ${username}`);
  }
  return created;
}

async function seedShop(
  auth: admin.auth.Auth,
  db: admin.firestore.Firestore,
  shopId: string,
  ownerId: string,
): Promise<void> {
  const productsSnap = await db
    .collection(COLLECTIONS.PRODUCTS)
    .where('shopId', '==', shopId)
    .where('isDeleted', '==', false)
    .get();
  const products: DemoProduct[] = productsSnap.docs.map((doc) => {
    const data = doc.data();
    return {
      id: doc.id,
      name: data.name as string,
      unit: data.unit as string,
      unitPricePaise: Number(data.offerPricePaise ?? data.sellingPricePaise ?? 0),
    };
  });

  if (products.length === 0) {
    console.log(`Skipped ${shopId}: shop has no products to base sales data on.`);
    return;
  }

  const { customers, orders } = buildDemoData(shopId, products, Date.now());
  await clearDemoDocuments(db, COLLECTIONS.ORDERS, shopId);
  await clearDemoDocuments(db, COLLECTIONS.CUSTOMERS, shopId);

  await commitInChunks(db, [
    ...customers.map((customer) => (batch: admin.firestore.WriteBatch) =>
      batch.set(db.collection(COLLECTIONS.CUSTOMERS).doc(customer.id), {
        ...customer,
        shopId,
        isDemo: true,
      }),
    ),
    ...orders.map((order) => (batch: admin.firestore.WriteBatch) =>
      batch.set(db.collection(COLLECTIONS.ORDERS).doc(order.id), {
        ...order,
        shopId,
        isDemo: true,
      }),
    ),
  ]);

  const staff = await seedStaff(auth, db, shopId, ownerId);
  console.log(
    `${shopId}: ${customers.length} customers, ${orders.length} orders from ${products.length} products.`,
  );
  staff.forEach((line) => console.log(`  staff -> ${line}`));
}

async function run(): Promise<void> {
  if (!USING_EMULATOR && !ALLOW_PRODUCTION) {
    throw new Error(
      'Refusing to write to a live Firebase project. Use emulators, or pass --allow-production to confirm.',
    );
  }
  admin.initializeApp({ projectId: PROJECT_ID });
  const auth = admin.auth();
  const db = admin.firestore();

  const shopsSnap = ONLY_SHOP_ID
    ? await db.collection(COLLECTIONS.SHOPS).where(admin.firestore.FieldPath.documentId(), '==', ONLY_SHOP_ID).get()
    : await db
        .collection(COLLECTIONS.SHOPS)
        .where('approvalStatus', '==', ShopApprovalStatus.APPROVED)
        .get();

  if (shopsSnap.empty) {
    console.log('No matching approved shops found.');
    return;
  }
  for (const shop of shopsSnap.docs) {
    await seedShop(auth, db, shop.id, shop.data().ownerId as string);
  }
  if (!STAFF_PASSWORD) {
    console.log('Staff accounts skipped: set SEED_STAFF_PASSWORD to create demo staff logins.');
  }
}

run().catch((error: unknown) => {
  console.error('Demo data seed failed:', error);
  process.exit(1);
});
