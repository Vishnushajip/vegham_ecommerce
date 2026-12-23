const EMULATOR_VARIABLES = {
  firestore: 'FIRESTORE_EMULATOR_HOST',
  auth: 'FIREBASE_AUTH_EMULATOR_HOST',
  storage: 'FIREBASE_STORAGE_EMULATOR_HOST',
} as const;

export type SeedService = keyof typeof EMULATOR_VARIABLES;

export function assertSafeSeedTarget(
  action: string,
  services: readonly SeedService[],
): void {
  const variables = services.map((service) => EMULATOR_VARIABLES[service]);
  const missing = variables.filter((name) => !process.env[name]);

  if (missing.length === 0) {
    return;
  }
  if (missing.length < variables.length) {
    throw new Error(
      `Partial emulator configuration: also set ${missing.join(', ')} so that no step reaches the live project.`,
    );
  }
  if (!process.argv.includes('--allow-production')) {
    throw new Error(
      `Refusing to ${action} a live Firebase project. Run against emulators, or pass --allow-production to confirm.`,
    );
  }
}
