import { buildDemoData, DemoProduct } from '../src/scripts/demo-data';

const products: DemoProduct[] = [
  { id: 'p1', name: 'Matta Rice', unit: 'kg', unitPricePaise: 7600 },
  { id: 'p2', name: 'Toned Milk', unit: 'litre', unitPricePaise: 5600 },
  { id: 'p3', name: 'Filter Coffee', unit: 'pack', unitPricePaise: 29500 },
  { id: 'p4', name: 'Tomatoes', unit: 'kg', unitPricePaise: 3600 },
];

describe('buildDemoData', () => {
  const now = Date.parse('2026-12-22T09:30:00.000Z');
  const data = buildDemoData('shop-demo', products, now);

  it('is deterministic for the same shop and time', () => {
    expect(buildDemoData('shop-demo', products, now)).toEqual(data);
  });

  it('returns nothing when a shop has no products', () => {
    expect(buildDemoData('shop-demo', [], now)).toEqual({
      customers: [],
      orders: [],
    });
  });

  it('keeps order totals equal to the sum of their lines', () => {
    for (const order of data.orders) {
      const lines = order.items.reduce((sum, item) => sum + item.linePaise, 0);
      expect(order.totalPaise).toBe(lines);
      expect(order.items.length).toBeGreaterThan(0);
    }
  });

  it('keeps customer aggregates consistent with their orders', () => {
    for (const customer of data.customers) {
      const own = data.orders.filter((o) => o.customerId === customer.id);
      expect(customer.ordersCount).toBe(own.length);
      expect(customer.totalSpentPaise).toBe(
        own.reduce((sum, o) => sum + o.totalPaise, 0),
      );
      expect(customer.loyaltyPoints).toBe(
        own.reduce((sum, o) => sum + o.pointsEarned, 0),
      );
    }
  });

  it('never creates orders in the future or before a customer joined', () => {
    const joined = new Map(data.customers.map((c) => [c.id, c.createdAt]));
    for (const order of data.orders) {
      expect(Date.parse(order.createdAt)).toBeLessThanOrEqual(now);
      expect(order.createdAt >= (joined.get(order.customerId) ?? '')).toBe(true);
    }
  });

  it('has unique order ids and numbers, some online and some offline customers', () => {
    expect(new Set(data.orders.map((o) => o.id)).size).toBe(data.orders.length);
    expect(new Set(data.orders.map((o) => o.orderNumber)).size).toBe(
      data.orders.length,
    );
    expect(data.customers.some((c) => c.isOnline)).toBe(true);
    expect(data.customers.some((c) => !c.isOnline)).toBe(true);
    expect(data.orders.length).toBeGreaterThan(200);
  });
});
