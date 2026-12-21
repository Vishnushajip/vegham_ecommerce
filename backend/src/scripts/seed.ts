import * as admin from 'firebase-admin';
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
const ADMIN_EMAIL = process.env.SEED_ADMIN_EMAIL ?? 'admin@vegham.demo';
const ADMIN_PASSWORD = process.env.SEED_ADMIN_PASSWORD;
const OWNER_PASSWORD = process.env.SEED_OWNER_PASSWORD;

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

async function upsertAuthUser(
  auth: admin.auth.Auth,
  email: string,
  password: string,
  displayName: string,
): Promise<string> {
  try {
    const existing = await auth.getUserByEmail(email);
    await auth.updateUser(existing.uid, { displayName, password });
    return existing.uid;
  } catch {
    const created = await auth.createUser({
      email,
      password,
      displayName,
      emailVerified: true,
    });
    return created.uid;
  }
}

async function seed() {
  if (!ADMIN_PASSWORD || !OWNER_PASSWORD) {
    throw new Error(
      'Set SEED_ADMIN_PASSWORD and SEED_OWNER_PASSWORD before running the seed script.',
    );
  }

  if (admin.apps.length === 0) {
    admin.initializeApp({ projectId: PROJECT_ID });
  }

  const auth = admin.auth();
  const db = admin.firestore();
  const now = new Date().toISOString();

  for (const cat of CATEGORIES) {
    await db.collection(COLLECTIONS.CATEGORIES).doc(cat.id).set(cat, { merge: true });
  }

  const adminUid = await upsertAuthUser(auth, ADMIN_EMAIL, ADMIN_PASSWORD, 'Vegham Admin');
  await db.collection(COLLECTIONS.USERS).doc(adminUid).set(
    {
      id: adminUid,
      email: ADMIN_EMAIL,
      name: 'Vegham Admin',
      mobileNumber: '+919876500001',
      role: UserRole.ADMIN,
      shopId: null,
      accountStatus: AccountStatus.ACTIVE,
      createdAt: now,
      updatedAt: now,
    },
    { merge: true },
  );

  const ownerConfigs = [
    {
      key: 'owner1',
      email: 'arjun.freshmart@vegham.demo',
      name: 'Arjun Nair',
      mobile: '+919876500011',
      shopId: 'shop-freshmart-01',
      shopName: 'FreshMart Express',
      categoryId: 'groceries',
      zone: DeliveryZone.ZONE_1,
      address: '14 MG Road, Near Central Plaza, Kochi',
      lat: 9.9679,
      lng: 76.2886,
      approvalStatus: ShopApprovalStatus.APPROVED,
      isActive: true,
      rejectionReason: null,
    },
    {
      key: 'owner2',
      email: 'meera.greenbasket@vegham.demo',
      name: 'Meera Menon',
      mobile: '+919876500012',
      shopId: 'shop-greenbasket-02',
      shopName: 'GreenBasket Organics',
      categoryId: 'fruits-vegetables',
      zone: DeliveryZone.ZONE_2,
      address: '42 Panampilly Nagar, Kochi',
      lat: 9.9635,
      lng: 76.2994,
      approvalStatus: ShopApprovalStatus.APPROVED,
      isActive: true,
      rejectionReason: null,
    },
    {
      key: 'owner3',
      email: 'rahul.dairyhub@vegham.demo',
      name: 'Rahul Verma',
      mobile: '+919876500013',
      shopId: 'shop-dairyhub-03',
      shopName: 'DailyDairy Hub',
      categoryId: 'dairy-bakery',
      zone: DeliveryZone.ZONE_3,
      address: '8 Edappally Bypass, Kochi',
      lat: 10.0261,
      lng: 76.3125,
      approvalStatus: ShopApprovalStatus.PENDING,
      isActive: false,
      rejectionReason: null,
    },
    {
      key: 'owner4',
      email: 'fatima.coastal@vegham.demo',
      name: 'Fatima Salim',
      mobile: '+919876500014',
      shopId: 'shop-coastal-04',
      shopName: 'Coastal Catch Market',
      categoryId: 'meat-seafood',
      zone: DeliveryZone.ZONE_4,
      address: '21 Fort Kochi Harbour Road',
      lat: 9.9658,
      lng: 76.2421,
      approvalStatus: ShopApprovalStatus.REJECTED,
      isActive: false,
      rejectionReason: 'Shop photograph was blurry. Please resubmit with a clear storefront photo.',
    },
  ];

  for (const cfg of ownerConfigs) {
    const uid = await upsertAuthUser(auth, cfg.email, OWNER_PASSWORD, cfg.name);
    await db.collection(COLLECTIONS.USERS).doc(uid).set(
      {
        id: uid,
        email: cfg.email,
        name: cfg.name,
        mobileNumber: cfg.mobile,
        role: UserRole.SHOP_OWNER,
        shopId: cfg.shopId,
        accountStatus: AccountStatus.ACTIVE,
        createdAt: now,
        updatedAt: now,
      },
      { merge: true },
    );

    await db.collection(COLLECTIONS.SHOPS).doc(cfg.shopId).set(
      {
        ownerId: uid,
        ownerName: cfg.name,
        shopName: cfg.shopName,
        shopNameNormalized: normalizeSearchText(cfg.shopName),
        mobileNumber: cfg.mobile,
        email: cfg.email,
        categoryId: cfg.categoryId,
        address: cfg.address,
        deliveryZone: cfg.zone,
        photographPath: null,
        latitude: cfg.lat,
        longitude: cfg.lng,
        approvalStatus: cfg.approvalStatus,
        isActive: cfg.isActive,
        rejectionReason: cfg.rejectionReason,
        approvedBy: cfg.approvalStatus === ShopApprovalStatus.APPROVED ? adminUid : null,
        approvedAt: cfg.approvalStatus === ShopApprovalStatus.APPROVED ? now : null,
        createdAt: now,
        updatedAt: now,
      },
      { merge: true },
    );
  }

  const sampleProducts = [
    { name: 'Basmati Rice Premium', cat: 'groceries', price: 145, offer: 129, unit: ProductUnit.KILOGRAM, qty: 40 },
    { name: 'Organic Brown Sugar', cat: 'groceries', price: 95, offer: 85, unit: ProductUnit.KILOGRAM, qty: 25 },
    { name: 'Cold Pressed Coconut Oil', cat: 'groceries', price: 320, offer: 289, unit: ProductUnit.LITRE, qty: 18 },
    { name: 'Toor Dal Unpolished', cat: 'groceries', price: 165, offer: 149, unit: ProductUnit.KILOGRAM, qty: 30 },
    { name: 'Whole Wheat Atta', cat: 'groceries', price: 240, offer: 215, unit: ProductUnit.PACK, qty: 22 },
    { name: 'Farm Fresh Tomatoes', cat: 'fruits-vegetables', price: 48, offer: 39, unit: ProductUnit.KILOGRAM, qty: 50 },
    { name: 'Green Apples Imported', cat: 'fruits-vegetables', price: 210, offer: 185, unit: ProductUnit.KILOGRAM, qty: 15 },
    { name: 'Baby Spinach Bunch', cat: 'fruits-vegetables', price: 35, offer: null, unit: ProductUnit.PACK, qty: 40 },
    { name: 'Red Onions Nashik', cat: 'fruits-vegetables', price: 42, offer: 36, unit: ProductUnit.KILOGRAM, qty: 65 },
    { name: 'Ripe Robusta Bananas', cat: 'fruits-vegetables', price: 60, offer: 52, unit: ProductUnit.DOZEN, qty: 28 },
    { name: 'A2 Cow Milk Fresh', cat: 'dairy-bakery', price: 78, offer: 72, unit: ProductUnit.LITRE, qty: 35 },
    { name: 'Greek Yogurt Natural', cat: 'dairy-bakery', price: 120, offer: 99, unit: ProductUnit.PACK, qty: 20 },
    { name: 'Multigrain Sourdough Loaf', cat: 'dairy-bakery', price: 95, offer: null, unit: ProductUnit.PIECE, qty: 16 },
    { name: 'Filter Coffee Decoction', cat: 'beverages', price: 160, offer: 145, unit: ProductUnit.MILLILITRE, qty: 24 },
    { name: 'Cold Brew Orange Juice', cat: 'beverages', price: 110, offer: 95, unit: ProductUnit.LITRE, qty: 18 },
    { name: 'Roasted Almonds Salted', cat: 'snacks', price: 299, offer: 265, unit: ProductUnit.GRAM, qty: 22 },
    { name: 'Banana Chips Kerala Style', cat: 'snacks', price: 85, offer: 75, unit: ProductUnit.PACK, qty: 45 },
    { name: 'Dark Chocolate 70%', cat: 'snacks', price: 195, offer: 169, unit: ProductUnit.PIECE, qty: 0 },
    { name: 'Dishwash Lemon Gel', cat: 'household', price: 140, offer: 119, unit: ProductUnit.LITRE, qty: 26 },
    { name: 'Laundry Liquid Lavender', cat: 'household', price: 260, offer: 225, unit: ProductUnit.LITRE, qty: 14 },
    { name: 'Herbal Neem Soap Pack', cat: 'personal-care', price: 150, offer: 129, unit: ProductUnit.PACK, qty: 32 },
    { name: 'Aloe Vera Face Wash', cat: 'personal-care', price: 199, offer: 169, unit: ProductUnit.MILLILITRE, qty: 19 },
    { name: 'Green Tea Bags Classic', cat: 'beverages', price: 180, offer: 155, unit: ProductUnit.PACK, qty: 30 },
    { name: 'Extra Virgin Olive Oil', cat: 'groceries', price: 690, offer: 620, unit: ProductUnit.LITRE, qty: 12 },
    { name: 'Chia Seeds Organic', cat: 'groceries', price: 210, offer: 189, unit: ProductUnit.GRAM, qty: 27 },
  ];

  const createdBase = Date.now() - sampleProducts.length * 60000;
  for (let i = 0; i < sampleProducts.length; i++) {
    const p = sampleProducts[i];
    const shopId = i % 2 === 0 ? 'shop-freshmart-01' : 'shop-greenbasket-02';
    const ts = new Date(createdBase + i * 60000).toISOString();
    const docId = `prod-seed-${String(i + 1).padStart(2, '0')}`;
    await db.collection(COLLECTIONS.PRODUCTS).doc(docId).set(
      {
        shopId,
        name: p.name,
        nameNormalized: normalizeSearchText(p.name),
        categoryId: p.cat,
        imagePath: null,
        sellingPricePaise: toMinorUnits(p.price),
        offerPricePaise: p.offer !== null ? toMinorUnits(p.offer) : null,
        unit: p.unit,
        availableQuantity: p.qty,
        description: `Fresh quality ${p.name.toLowerCase()} delivered quickly by Vegham partners.`,
        isAvailable: p.qty > 0,
        isDeleted: false,
        createdAt: ts,
        updatedAt: ts,
      },
      { merge: true },
    );
  }

  await db
    .collection(COLLECTIONS.DASHBOARD_STATS)
    .doc(DASHBOARD_SUMMARY_DOC)
    .set({
      totalShops: ownerConfigs.length,
      activeShops: ownerConfigs.filter(
        (s) => s.approvalStatus === ShopApprovalStatus.APPROVED && s.isActive,
      ).length,
      pendingShops: ownerConfigs.filter(
        (s) => s.approvalStatus === ShopApprovalStatus.PENDING,
      ).length,
      rejectedShops: ownerConfigs.filter(
        (s) => s.approvalStatus === ShopApprovalStatus.REJECTED,
      ).length,
      totalProducts: sampleProducts.length,
      updatedAt: now,
    });

  console.log('Seed completed successfully for project:', PROJECT_ID);
}

seed().catch((err) => {
  console.error('Seed failed:', err);
  process.exit(1);
});
