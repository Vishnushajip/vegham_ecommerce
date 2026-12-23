export function storageOwnerSegment(owner: string): string {
  return owner.replace(/[^a-zA-Z0-9_-]/g, '');
}

export function isImagePathOwnedBy(
  path: string,
  folder: 'shops' | 'products',
  owner: string,
): boolean {
  return path.startsWith(`${folder}/${storageOwnerSegment(owner)}/`);
}

export function mobileNumberVariants(mobile: string): string[] {
  const digits = mobile.replace(/\D/g, '');
  const variants = new Set<string>([mobile]);
  if (digits.length === 10) {
    variants.add(digits);
    variants.add(`91${digits}`);
    variants.add(`+91${digits}`);
  } else if (digits.length === 12 && digits.startsWith('91')) {
    const local = digits.slice(2);
    variants.add(local);
    variants.add(digits);
    variants.add(`+${digits}`);
  } else {
    variants.add(digits);
    variants.add(`+${digits}`);
  }
  return [...variants].filter((value) => value.length > 0);
}

export function changedFields(
  current: object,
  updates: object,
  ignored: readonly string[] = [],
): string[] {
  const before = current as Record<string, unknown>;
  return Object.entries(updates as Record<string, unknown>)
    .filter(([key, value]) => !ignored.includes(key) && before[key] !== value)
    .map(([key]) => key);
}

export function matchesSearchTerm(
  term: string,
  textFields: Array<string | null | undefined>,
  phoneFields: Array<string | null | undefined> = [],
): boolean {
  if (textFields.some((field) => (field ?? '').toLowerCase().includes(term))) {
    return true;
  }
  const digits = term.replace(/\D/g, '');
  if (digits.length < 3) {
    return false;
  }
  return phoneFields.some((field) =>
    (field ?? '').replace(/\D/g, '').includes(digits),
  );
}
