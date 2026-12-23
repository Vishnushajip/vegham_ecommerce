import { assertSafeSeedTarget } from '../src/scripts/emulator-guard';

const VARIABLES = [
  'FIRESTORE_EMULATOR_HOST',
  'FIREBASE_AUTH_EMULATOR_HOST',
  'FIREBASE_STORAGE_EMULATOR_HOST',
];

describe('assertSafeSeedTarget', () => {
  const savedEnv = { ...process.env };
  const savedArgv = [...process.argv];

  beforeEach(() => {
    for (const name of VARIABLES) delete process.env[name];
    process.argv = savedArgv.filter((arg) => arg !== '--allow-production');
  });

  afterAll(() => {
    process.env = savedEnv;
    process.argv = savedArgv;
  });

  it('allows a run when every service it touches points at an emulator', () => {
    process.env.FIRESTORE_EMULATOR_HOST = 'localhost:8080';
    process.env.FIREBASE_AUTH_EMULATOR_HOST = 'localhost:9099';
    process.env.FIREBASE_STORAGE_EMULATOR_HOST = 'localhost:9199';
    expect(() => assertSafeSeedTarget('wipe', ['firestore', 'auth', 'storage'])).not.toThrow();
  });

  it('refuses a partial emulator setup even with the production override', () => {
    process.env.FIRESTORE_EMULATOR_HOST = 'localhost:8080';
    process.argv.push('--allow-production');
    expect(() => assertSafeSeedTarget('wipe', ['firestore', 'auth', 'storage'])).toThrow(
      /FIREBASE_AUTH_EMULATOR_HOST, FIREBASE_STORAGE_EMULATOR_HOST/,
    );
  });

  it('refuses the live project unless the override is passed', () => {
    expect(() => assertSafeSeedTarget('wipe', ['firestore', 'auth'])).toThrow(/Refusing to wipe/);
    process.argv.push('--allow-production');
    expect(() => assertSafeSeedTarget('wipe', ['firestore', 'auth'])).not.toThrow();
  });

  it('only checks the services the script uses', () => {
    process.env.FIRESTORE_EMULATOR_HOST = 'localhost:8080';
    process.env.FIREBASE_AUTH_EMULATOR_HOST = 'localhost:9099';
    expect(() => assertSafeSeedTarget('write to', ['firestore', 'auth'])).not.toThrow();
  });
});
