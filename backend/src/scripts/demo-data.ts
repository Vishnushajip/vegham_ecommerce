export interface DemoProduct {
  id: string;
  name: string;
  unit: string;
  unitPricePaise: number;
}

export interface DemoOrderItem {
  productId: string;
  name: string;
  quantity: number;
  unit: string;
  unitPricePaise: number;
  linePaise: number;
}

export interface DemoCustomer {
  id: string;
  name: string;
  username: string;
  phone: string;
  email: string;
  isOnline: boolean;
  loyaltyPoints: number;
  totalSpentPaise: number;
  ordersCount: number;
  lastActiveAt: string;
  createdAt: string;
}

export interface DemoOrder {
  id: string;
  orderNumber: string;
  customerId: string;
  customerName: string;
  items: DemoOrderItem[];
  itemsSummary: string;
  totalPaise: number;
  pointsEarned: number;
  paymentMethod: 'UPI' | 'CASH' | 'CARD';
  status: 'COMPLETED';
  createdAt: string;
}

export interface DemoData {
  customers: DemoCustomer[];
  orders: DemoOrder[];
}

const HOUR_MS = 3_600_000;
const DAY_MS = 86_400_000;
const IST_OFFSET_MS = 330 * 60_000;
const HISTORY_DAYS = 60;
const ONLINE_CUSTOMER_COUNT = 6;
const POINTS_PER_PAISE = 1 / 1000;

const PEOPLE: Array<[string, string]> = [
  ['Anjali', 'Nair'],
  ['Faisal', 'Rahman'],
  ['Divya', 'Menon'],
  ['Sreejith', 'Kumar'],
  ['Meera', 'Krishnan'],
  ['Arjun', 'Pillai'],
  ['Fathima', 'Beevi'],
  ['Rahul', 'Varma'],
  ['Nisha', 'Thomas'],
  ['Shafeeq', 'Ali'],
  ['Lakshmi', 'Warrier'],
  ['Joseph', 'Mathew'],
  ['Aysha', 'Hameed'],
  ['Vishnu', 'Namboothiri'],
  ['Remya', 'Das'],
  ['Basheer', 'Koya'],
  ['Sneha', 'Mohan'],
  ['Abdul', 'Latheef'],
  ['Gayathri', 'Suresh'],
  ['Thomas', 'Kurian'],
  ['Hiba', 'Fathima'],
  ['Ramesh', 'Babu'],
  ['Neethu', 'George'],
  ['Mubarak', 'Ismail'],
];

const WEEKLY_DEMAND = [1.25, 0.85, 0.9, 0.95, 1.0, 1.1, 1.35];

function hashSeed(input: string): number {
  let h = 2166136261;
  for (let i = 0; i < input.length; i++) {
    h ^= input.charCodeAt(i);
    h = Math.imul(h, 16777619);
  }
  return h >>> 0;
}

function createRandom(seed: number): () => number {
  let state = seed;
  return () => {
    state = (state + 0x6d2b79f5) | 0;
    let t = Math.imul(state ^ (state >>> 15), 1 | state);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

function quantityFor(unit: string, random: () => number): number {
  if (unit === 'kg' || unit === 'litre') {
    return (1 + Math.floor(random() * 6)) / 2;
  }
  if (unit === 'gram' || unit === 'ml') {
    return 250 * (1 + Math.floor(random() * 4));
  }
  return 1 + Math.floor(random() * 3);
}

function formatQuantity(quantity: number, unit: string): string {
  const label = Number.isInteger(quantity) ? `${quantity}` : quantity.toFixed(1);
  return `${label} ${unit}`;
}

function paymentFor(random: () => number): DemoOrder['paymentMethod'] {
  const roll = random();
  if (roll < 0.55) return 'UPI';
  if (roll < 0.85) return 'CASH';
  return 'CARD';
}

export function buildDemoData(
  shopId: string,
  products: DemoProduct[],
  nowMs: number,
): DemoData {
  if (products.length === 0) {
    return { customers: [], orders: [] };
  }

  const random = createRandom(hashSeed(shopId));

  const customers: DemoCustomer[] = PEOPLE.map(([first, last], index) => {
    const id = `${shopId}-cust-${String(index + 1).padStart(2, '0')}`;
    const username = `${first}.${last}`.toLowerCase();
    const phoneTail = String(10_000_000 + Math.floor(random() * 89_999_999));
    return {
      id,
      name: `${first} ${last}`,
      username,
      phone: `+91 9${phoneTail.slice(0, 4)} ${phoneTail.slice(4, 8)}`.replace(
        /\s+/g,
        ' ',
      ),
      email: `${username}@example.com`,
      isOnline: false,
      loyaltyPoints: 0,
      totalSpentPaise: 0,
      ordersCount: 0,
      lastActiveAt: '',
      createdAt: '',
    };
  });

  const firstSeenDay = customers.map((_, index) =>
    Math.max(
      0,
      HISTORY_DAYS - 1 - Math.floor((index / customers.length) * HISTORY_DAYS * 0.9),
    ),
  );
  const loyalty = customers.map((_, index) => (index < 8 ? 4 : index < 16 ? 2 : 1));
  const loyaltyTotal = loyalty.reduce((sum, weight) => sum + weight, 0);

  const orders: DemoOrder[] = [];
  const lastOrderAt = new Map<string, number>();
  const firstOrderAt = new Map<string, number>();
  let sequence = 1000;

  for (let daysAgo = HISTORY_DAYS - 1; daysAgo >= 0; daysAgo--) {
    const dayStart = nowMs - daysAgo * DAY_MS;
    const weekday = new Date(dayStart + IST_OFFSET_MS).getUTCDay();
    const growth = 1 + ((HISTORY_DAYS - daysAgo) / HISTORY_DAYS) * 0.45;
    const orderCount = Math.round(
      (4 + random() * 5) * WEEKLY_DEMAND[weekday] * growth,
    );

    const slots: number[] = [];
    for (let i = 0; i < orderCount; i++) {
      const istHour = 8 + Math.floor(random() * 13);
      const minute = Math.floor(random() * 60);
      const dayMidnightIst =
        Math.floor((dayStart + IST_OFFSET_MS) / DAY_MS) * DAY_MS - IST_OFFSET_MS;
      slots.push(dayMidnightIst + istHour * HOUR_MS + minute * 60_000);
    }
    slots.sort((a, b) => a - b);

    for (const createdAtMs of slots) {
      if (createdAtMs > nowMs) continue;

      let pick = random() * loyaltyTotal;
      let customerIndex = 0;
      for (let i = 0; i < loyalty.length; i++) {
        pick -= loyalty[i];
        if (pick <= 0) {
          customerIndex = i;
          break;
        }
      }
      if (daysAgo > firstSeenDay[customerIndex]) {
        customerIndex = customerIndex % Math.max(1, Math.ceil(customers.length / 3));
      }
      const customer = customers[customerIndex];

      const lineCount = 1 + Math.floor(random() * Math.min(4, products.length));
      const chosen = new Set<number>();
      while (chosen.size < lineCount) {
        chosen.add(Math.floor(random() * products.length));
      }
      const items: DemoOrderItem[] = Array.from(chosen).map((productIndex) => {
        const product = products[productIndex];
        const quantity = quantityFor(product.unit, random);
        return {
          productId: product.id,
          name: product.name,
          quantity,
          unit: product.unit,
          unitPricePaise: product.unitPricePaise,
          linePaise: Math.round(quantity * product.unitPricePaise),
        };
      });
      const totalPaise = items.reduce((sum, item) => sum + item.linePaise, 0);
      sequence += 1;

      orders.push({
        id: `${shopId}-ord-${sequence}`,
        orderNumber: `ORD-${sequence}`,
        customerId: customer.id,
        customerName: customer.name,
        items,
        itemsSummary: items
          .map((item) => `${item.name} (${formatQuantity(item.quantity, item.unit)})`)
          .join(', '),
        totalPaise,
        pointsEarned: Math.floor(totalPaise * POINTS_PER_PAISE),
        paymentMethod: paymentFor(random),
        status: 'COMPLETED',
        createdAt: new Date(createdAtMs).toISOString(),
      });

      customer.ordersCount += 1;
      customer.totalSpentPaise += totalPaise;
      customer.loyaltyPoints += Math.floor(totalPaise * POINTS_PER_PAISE);
      lastOrderAt.set(customer.id, createdAtMs);
      if (!firstOrderAt.has(customer.id)) firstOrderAt.set(customer.id, createdAtMs);
    }
  }

  customers.forEach((customer, index) => {
    const firstSeenMs = nowMs - firstSeenDay[index] * DAY_MS;
    const joinedMs =
      (firstOrderAt.get(customer.id) ?? firstSeenMs) -
      (1 + Math.floor(random() * 47)) * HOUR_MS;
    customer.createdAt = new Date(joinedMs).toISOString();
    const lastOrder = lastOrderAt.get(customer.id) ?? joinedMs;
    customer.isOnline = index % Math.ceil(customers.length / ONLINE_CUSTOMER_COUNT) === 0;
    customer.lastActiveAt = new Date(
      customer.isOnline
        ? nowMs - Math.floor(random() * 4) * 60_000 - 30_000
        : Math.min(nowMs - 10 * 60_000, lastOrder + Math.floor(random() * 6) * HOUR_MS),
    ).toISOString();
  });

  return { customers, orders };
}
